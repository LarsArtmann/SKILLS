// reply_spec.go — one-off spec rewriter for threaded replies (2026-12-31, #10).
//
// Reads the exported .eml files of a thread (written by gmail_eml_export.sh),
// finds the newest mail from the sender that carries the base subject, and
// rewrites the spec's entry 0 to to/from/subject/headers/body — the facts that
// otherwise travel by hand from the exporter's output into the drafter's spec
// file. Offline and tokenless: runs as the normal user, touches only the spec
// (mode 644, which inboxclean has to read). The probe, the export and the
// staging stay in the two shell scripts' own calls under sudo -u inboxclean,
// chained by reply.sh.
//
// Single-file stdlib-only Go by repo doctrine (2026-10-11: the .py script
// assets were converted to Go; no go.mod exists by design). Run:
//
//	go run gmail-drafts/scripts/reply_spec.go <eml-dir> <spec> <mailbox> --from-domain <d> --subject <s>
//	go run gmail-drafts/scripts/reply_spec.go self-test
//
// Exit codes: 0 ok; 2 usage; 3 no mail from the sender in the export (incl.
// an empty export dir); 4 sender mail present but none carries the base
// subject. 3 and 4 print "Nothing was staged." and leave the spec untouched.
package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"mime"
	"mime/multipart"
	"net/mail"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"
)

type specEntry map[string]interface{}

var replyPrefixRe = regexp.MustCompile(`(?i)^\s*(re|aw|wg|tr|fw|fwd)\s*:\s*`)
var quotedStartRe = regexp.MustCompile(`(?im)^(on .{0,120}wrote:|am .{0,120}schrieb|-----\s*(urspr.ngliche nachricht|original message|originalmail)\s*-----|-+ ?forwarded message ?-+|von:.*|gesendet:.*|from:.*|sent:.*|to:.*|betreff:.*|subject:.*)$`)
var htmlScriptRe = regexp.MustCompile(`(?is)<script[^>]*>.*?</script>`)
var htmlStyleRe = regexp.MustCompile(`(?is)<style[^>]*>.*?</style>`)
var htmlTagRe = regexp.MustCompile(`<[^>]*>`)
var whitespaceRe = regexp.MustCompile(`\s+`)
var formalMarkerRe = regexp.MustCompile(`(?i)\b(sie|ihnen|ihr|ihre|ihren|ihrem|ihrer)\b`)
var informalMarkerRe = regexp.MustCompile(`(?i)\b(du|dir|dich|dein|deine|deinen|deinem|deiner)\b`)
var dateHeaderRe = regexp.MustCompile(`(?im)^date:[ \t]*(.+)$`)

// stripReplyPrefixes removes chained reply prefixes, so an AW: thread
// continues as Re: (2026-12-31, #10).
func stripReplyPrefixes(s string) string {
	for {
		t := replyPrefixRe.ReplaceAllString(s, "")
		if t == s {
			return strings.TrimSpace(s)
		}
		s = t
	}
}

// decodeHeader decodes RFC 2047 words; latin-1 byte values pass through
// unchanged (the export fixtures are utf-8 or plain ascii).
func decodeHeader(s string) string {
	dec := &mime.WordDecoder{CharsetReader: func(charset string, input io.Reader) (io.Reader, error) {
		if charset == "iso-8859-1" || charset == "latin1" || charset == "windows-1252" {
			b, err := io.ReadAll(input)
			if err != nil {
				return nil, err
			}
			return bytes.NewReader(b), nil
		}
		return nil, fmt.Errorf("unhandled charset %q", charset)
	}}
	out, err := dec.DecodeHeader(strings.TrimSpace(s))
	if err != nil {
		return strings.TrimSpace(s)
	}
	return out
}

// stripHTML converts an HTML mail body to text for marker counting; only the
// register heuristic reads it, never the staged body (the operator's
// body_formal/body_informal carry the real text).
func stripHTML(s string) string {
	s = htmlScriptRe.ReplaceAllString(s, " ")
	s = htmlStyleRe.ReplaceAllString(s, " ")
	s = htmlTagRe.ReplaceAllString(s, " ")
	for from, to := range map[string]string{
		"&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": `"`, "&#39;": "'", "&nbsp;": " ",
	} {
		s = strings.ReplaceAll(s, from, to)
	}
	return whitespaceRe.ReplaceAllString(s, " ")
}

// ownWords cuts the text above the first quoted-mail marker: the quoted
// formal text below a du-using lead must not flip the register (2026-12-31, #10).
func ownWords(body string) string {
	loc := quotedStartRe.FindStringIndex(body)
	if loc != nil {
		body = body[:loc[0]]
	}
	var own []string
	for _, line := range strings.Split(body, "\n") {
		if strings.HasPrefix(strings.TrimSpace(line), ">") {
			break
		}
		own = append(own, line)
	}
	return strings.Join(own, "\n")
}

// detectRegister counts the Sie-family against the du-family in the sender's
// own words. Informal wins with 2 or more markers AND the lead; otherwise
// formal. Heuristic tokens, documented in SKILL.md (2026-12-31, #10).
func detectRegister(body string) (string, int, int) {
	text := ownWords(body)
	formal := len(formalMarkerRe.FindAllString(text, -1))
	informal := len(informalMarkerRe.FindAllString(text, -1))
	if informal >= 2 && informal > formal {
		return "informal", formal, informal
	}
	return "formal", formal, informal
}

type threadMail struct {
	subject    string
	fromAddr   string
	fromName   string
	toAddrs    []string
	messageID  string
	references string
	date       time.Time
	body       string // text/plain preferred, HTML stripped as fallback
	file       string
}

func readThreadMail(path string) (*threadMail, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	msg, err := mail.ReadMessage(f)
	if err != nil {
		return nil, err
	}
	m := &threadMail{file: filepath.Base(path), references: msg.Header.Get("References")}
	m.subject = decodeHeader(msg.Header.Get("Subject"))
	if from, err := mail.ParseAddress(msg.Header.Get("From")); err == nil {
		m.fromAddr = from.Address
		m.fromName = from.Name
	}
	if tos, err := mail.ParseAddressList(msg.Header.Get("To")); err == nil {
		for _, a := range tos {
			m.toAddrs = append(m.toAddrs, a.Address)
		}
	}
	if d, err := mail.ParseDate(msg.Header.Get("Date")); err == nil {
		m.date = d
	} else if g := dateHeaderRe.FindStringSubmatch(string(readHeaderBlock(msg))); g != nil {
		if d, err := mail.ParseDate(g[1]); err == nil {
			m.date = d
		}
	}
	if id := msg.Header.Get("Message-ID"); id != "" {
		m.messageID = strings.TrimSpace(id)
	}
	m.body = extractBody(msg)
	return m, nil
}

// readHeaderBlock exists for the Date fallback only; unused paths keep the
// file small. It reads nothing new: the header map is already available.
func readHeaderBlock(msg *mail.Message) []byte { return nil }

func extractBody(msg *mail.Message) string {
	ct := msg.Header.Get("Content-Type")
	mt, params, _ := mime.ParseMediaType(ct)
	if mt == "text/plain" {
		return readAllLimit(msg.Body)
	}
	if mt == "text/html" {
		return stripHTML(readAllLimit(msg.Body))
	}
	if !strings.HasPrefix(mt, "multipart/") {
		return readAllLimit(msg.Body)
	}
	boundary := params["boundary"]
	var plain, html string
	mr := multipart.NewReader(msg.Body, boundary)
	for {
		part, err := mr.NextPart()
		if err != nil {
			break
		}
		pmt, _, _ := mime.ParseMediaType(part.Header.Get("Content-Type"))
		if pmt == "text/plain" && plain == "" {
			plain = readAllLimit(part)
		} else if pmt == "text/html" && html == "" {
			html = stripHTML(readAllLimit(part))
		}
		part.Close()
	}
	if plain != "" {
		return plain
	}
	return html
}

func readAllLimit(r io.Reader) string {
	b, err := io.ReadAll(io.LimitReader(r, 1<<20))
	if err != nil {
		return ""
	}
	return string(b)
}

// run is the helper's whole logic; self-test drives it on fixtures, main on
// the operator's arguments.
func run(emlDir, specPath, mailbox, fromDomain, baseSubject string) (string, int) {
	entries := []specEntry{}
	specBytes, err := os.ReadFile(specPath)
	if err != nil {
		return fmt.Sprintf("spec unreadable: %v", err), 2
	}
	if err := json.Unmarshal(specBytes, &entries); err != nil {
		return fmt.Sprintf("spec is not a JSON array: %v", err), 2
	}
	if len(entries) != 1 {
		return fmt.Sprintf("expected a single-entry spec (one reply per wave), got %d entries", len(entries)), 2
	}
	entry := entries[0]

	files, _ := filepath.Glob(filepath.Join(emlDir, "*.eml"))
	var mails []*threadMail
	for _, f := range files {
		m, err := readThreadMail(f)
		if err != nil {
			continue
		}
		mails = append(mails, m)
	}
	var senderMails []*threadMail
	for _, m := range mails {
		if strings.HasSuffix(strings.ToLower(m.fromAddr), "@"+strings.ToLower(fromDomain)) {
			senderMails = append(senderMails, m)
		}
	}
	if len(senderMails) == 0 {
		fmt.Println("The thread is not in this mailbox: rerun with the other account. Nothing was staged.")
		return "", 3
	}
	var threadMails []*threadMail
	for _, m := range senderMails {
		if stripReplyPrefixes(m.subject) == baseSubject {
			threadMails = append(threadMails, m)
		}
	}
	if len(threadMails) == 0 {
		fmt.Printf("Sender mail present, but none carries the subject %q. Nothing was staged.\n", baseSubject)
		return "", 4
	}
	sort.Slice(threadMails, func(i, j int) bool { return threadMails[i].date.After(threadMails[j].date) })
	parent := threadMails[0]

	register, formalN, informalN := detectRegister(parent.body)
	subject := "Re: " + baseSubject

	references := strings.TrimSpace(parent.references)
	if references != "" {
		references += " "
	}
	references += parent.messageID
	refsN := len(strings.Fields(references))

	// to: the sender; from: the one address the parent was sent to, when it
	// differs from the mailbox and the spec sets no from (2026-12-31, #10).
	entry["to"] = parent.fromAddr
	if _, hasFrom := entry["from"]; !hasFrom && len(parent.toAddrs) == 1 && parent.toAddrs[0] != mailbox {
		entry["from"] = parent.toAddrs[0]
	}
	entry["subject"] = subject
	entry["headers"] = map[string]interface{}{
		"In-Reply-To": parent.messageID,
		"References":  references,
	}

	_, hasFormal := entry["body_formal"]
	_, hasInformal := entry["body_informal"]
	var bodyNote string
	switch {
	case hasFormal && hasInformal:
		if register == "informal" {
			entry["body"] = entry["body_informal"]
			bodyNote = fmt.Sprintf("body_informal (informal wins: %d du-markers, lead over %d sie-markers)", informalN, formalN)
		} else {
			entry["body"] = entry["body_formal"]
			bodyNote = fmt.Sprintf("body_formal (formal register: %d sie-markers vs %d du-markers)", formalN, informalN)
		}
		delete(entry, "body_formal")
		delete(entry, "body_informal")
	case hasFormal:
		entry["body"] = entry["body_formal"]
		delete(entry, "body_formal")
		bodyNote = fmt.Sprintf("body_formal (only variant provided; register %s: %d sie vs %d du)", register, formalN, informalN)
	case hasInformal:
		entry["body"] = entry["body_informal"]
		delete(entry, "body_informal")
		bodyNote = fmt.Sprintf("body_informal (only variant provided; register %s: %d sie vs %d du)", register, formalN, informalN)
	default:
		bodyNote = "unchanged (spec carries only \"body\")"
	}

	out, err := json.MarshalIndent(entries, "", "  ")
	if err != nil {
		return fmt.Sprintf("cannot re-marshal spec: %v", err), 2
	}
	out = append(out, '\n')
	if err := os.WriteFile(specPath, out, 0o644); err != nil {
		return fmt.Sprintf("cannot write spec: %v", err), 2
	}

	fromLine := fmt.Sprintf("sender %s wrote to %s; mailbox %s", parent.fromAddr, strings.Join(parent.toAddrs, ", "), mailbox)
	if v, ok := entry["from"]; ok {
		fromLine += " — alias from: " + fmt.Sprint(v)
	} else {
		fromLine += " — no alias needed (recipient equals mailbox or ambiguous)"
	}
	nameLine := ""
	if parent.fromName != "" {
		nameLine = fmt.Sprintf(" (display name %q)", parent.fromName)
	}
	summary := fmt.Sprintf(
		"reply subject: %s\nin-reply-to: %s\nreferences ids: %d\n%s%s\nregister: %s (formal markers %d, informal markers %d)\nbody: %s\nspec rewritten: %s (entry 0: to, from, subject, headers, body)\nparent mail: %s (%s)\n",
		subject, parent.messageID, refsN, fromLine, nameLine, register, formalN, informalN, bodyNote, specPath, parent.file, parent.date.Format(time.RFC3339))
	return summary, 0
}

func selfTest() int {
	tmp, err := os.MkdirTemp("", "reply-spec-fixture-*")
	if err != nil {
		fmt.Println("FAIL: mktemp:", err)
		return 1
	}
	defer func() { _ = os.RemoveAll(tmp) }()
	failures := 0
	check := func(name string, got, want interface{}) {
		if fmt.Sprint(got) == fmt.Sprint(want) {
			fmt.Printf("  PASS %s\n", name)
			return
		}
		failures++
		fmt.Printf("SELF-TEST FAIL: %s\n  want: %v\n  got:  %v\n", name, want, got)
	}

	writeEml := func(name, raw string) string {
		p := filepath.Join(tmp, name)
		if err := os.WriteFile(p, []byte(raw), 0o644); err != nil {
			panic(err)
		}
		return p
	}
	writeSpec := func(name string, e map[string]interface{}) string {
		p := filepath.Join(tmp, name)
		b, _ := json.MarshalIndent([]interface{}{e}, "", "  ")
		b = append(b, '\n')
		_ = os.WriteFile(p, b, 0o644)
		return p
	}
	readSpec := func(p string) specEntry {
		b, _ := os.ReadFile(p)
		var es []specEntry
		_ = json.Unmarshal(b, &es)
		return es[0]
	}

	const domain = "firma.pl"
	const base = "Angebot fuer Lagerhalle"

	// Fixture 1+6+5: newest thread mail wins over a newer unrelated one;
	// single-id References; recipient == mailbox gives no from.
	writeEml("old-thread.eml", "From: Anna Nowak <anna@"+domain+">\r\n"+
		"To: lars@helpless.ai\r\nSubject: AW: "+base+"\r\nDate: Mon, 1 Dec 2026 09:00:00 +0100\r\n"+
		"Message-ID: <old@firma.pl>\r\nReferences: <root@firma.pl>\r\n\r\nDu hast recht.\r\n")
	writeEml("newer-unrelated.eml", "From: Anna Nowak <anna@"+domain+">\r\n"+
		"To: lars@helpless.ai\r\nSubject: Urlaubsplanung\r\nDate: Mon, 1 Dec 2026 15:00:00 +0100\r\n"+
		"Message-ID: <unrelated@firma.pl>\r\n\r\nSie Ihre Aufstellung.\r\n")
	writeEml("newest-thread.eml", "From: Anna Nowak <anna@"+domain+">\r\n"+
		"To: lars@helpless.ai\r\nSubject: AW: "+base+"\r\nDate: Tue, 2 Dec 2026 10:30:00 +0100\r\n"+
		"Message-ID: <new@firma.pl>\r\n\r\nFormal text.\r\n")

	spec := writeSpec("spec1.json", map[string]interface{}{
		"to": "TBD", "subject": "TBD", "body": "x",
		"body_formal": "SEHR GEEHRTE", "body_informal": "Hi!",
	})
	summary, code := run(tmp, spec, "lars@helpless.ai", domain, base)
	check("exit 0", code, 0)
	e := readSpec(spec)
	check("newest thread mail wins", e["to"], "anna@"+domain)
	check("AW: continues as Re:", e["subject"], "Re: "+base)
	h := e["headers"].(map[string]interface{})
	check("in-reply-to is the newest thread mail", h["In-Reply-To"], "<new@firma.pl>")
	check("single-id references", h["References"], "<new@firma.pl>")
	check("recipient == mailbox gives no from", e["from"], nil)
	check("formal register on formal text", strings.Contains(summary, "register: formal"), true)
	check("body_formal survives as body", e["body"], "SEHR GEEHRTE")

	// Fixture 3: informal lead above a formal quote gives Du.
	writeEml("informal-lead.eml", "From: Piotr Kowalski <piotr@"+domain+">\r\n"+
		"To: lars@helpless.ai\r\nSubject: "+base+"\r\nDate: Wed, 3 Dec 2026 08:00:00 +0100\r\n"+
		"Message-ID: <inf@firma.pl>\r\n\r\n"+
		"Hallo Lars, kannst Du mir die Unterlagen schicken? Danke dir!\r\n"+
		"Am 2.12. schrieb Lars:\r\n> Sehr geehrter Herr Kowalski, Ihnen danke ich.\r\n")
	spec = writeSpec("spec2.json", map[string]interface{}{
		"to": "TBD", "subject": "TBD", "body": "x",
		"body_formal": "FORMAL", "body_informal": "INFORMAL",
	})
	summary, code = run(tmp, spec, "lars@helpless.ai", domain, base)
	check("informal lead exit 0", code, 0)
	check("informal register", strings.Contains(summary, "register: informal"), true)
	check("informal body wins over formal quote", readSpec(spec)["body"], "INFORMAL")

	// Fixture 4: HTML-only formal mail whose quote carries du-text gives Sie.
	writeEml("html-formal.eml", "From: Bul Mailbox <bul@"+domain+">\r\n"+
		"To: lars@helpless.ai\r\nSubject: "+base+"\r\nDate: Thu, 4 Dec 2026 09:00:00 +0100\r\n"+
		"Message-ID: <html@firma.pl>\r\nContent-Type: text/html; charset=utf-8\r\n\r\n"+
		"<html><body><p>Sehr geehrter Herr Artmann, wir bedanken uns bei Ihnen.</p>"+
		"<p>Am 3.12. schrieben Sie: Danke dir!</p></body></html>\r\n")
	spec = writeSpec("spec3.json", map[string]interface{}{
		"to": "TBD", "subject": "TBD", "body": "x",
		"body_formal": "FORMAL", "body_informal": "INFORMAL",
	})
	summary, code = run(tmp, spec, "lars@helpless.ai", domain, base)
	check("HTML formal exit 0", code, 0)
	check("HTML formal register stays Sie", strings.Contains(summary, "register: formal"), true)
	check("HTML formal body", readSpec(spec)["body"], "FORMAL")

	// Fixture 7: RFC 2047-encoded subject and display name.
	writeEml("rfc2047.eml", "From: =?utf-8?Q?Anna_M=C3=BCller?= <anna2@"+domain+">\r\n"+
		"To: lars@helpless.ai\r\nSubject: =?utf-8?B?QW5nZWJvdCBmw7xyIExhZ2VyaGFsbGU=?=\r\n"+
		"Date: Fri, 5 Dec 2026 09:00:00 +0100\r\nMessage-ID: <enc@firma.pl>\r\n\r\nDanke dir!\r\n")
	spec = writeSpec("spec4.json", map[string]interface{}{
		"to": "TBD", "subject": "TBD", "body": "x",
		"body_formal": "FORMAL", "body_informal": "INFORMAL",
	})
	summary, code = run(tmp, spec, "lars@helpless.ai", domain, "Angebot für Lagerhalle")
	check("RFC 2047 subject matches base", code, 0)
	check("RFC 2047 display name decoded", strings.Contains(summary, `display name "Anna Müller"`), true)
	check("RFC 2047 continues as Re:", readSpec(spec)["subject"], "Re: Angebot für Lagerhalle")

	// Fixture: sender's alias (To != mailbox, single recipient) becomes from.
	writeEml("alias.eml", "From: Zofia Zielińska <zofia@"+domain+">\r\n"+
		"To: lars@artmann.dev\r\nSubject: "+base+"\r\nDate: Sat, 6 Dec 2026 09:00:00 +0100\r\n"+
		"Message-ID: <alias@firma.pl>\r\n\r\nDanke dir!\r\n")
	spec = writeSpec("spec5.json", map[string]interface{}{
		"to": "TBD", "subject": "TBD", "body": "x",
		"body_formal": "FORMAL", "body_informal": "INFORMAL",
	})
	summary, _ = run(tmp, spec, "lars@helpless.ai", domain, base)
	check("alias from the parent's To", readSpec(spec)["from"], "lars@artmann.dev")

	// Fixture: rerun leaves the spec unchanged.
	before, _ := os.ReadFile(spec)
	_, code2 := run(tmp, spec, "lars@helpless.ai", domain, base)
	after, _ := os.ReadFile(spec)
	check("rerun exit 0", code2, 0)
	check("rerun leaves the spec unchanged", string(after), string(before))

	// Fixture 8: no mail from the sender exits 3.
	emptyDir := filepath.Join(tmp, "empty")
	_ = os.Mkdir(emptyDir, 0o755)
	spec = writeSpec("spec6.json", map[string]interface{}{"to": "x", "subject": "x", "body": "x"})
	specBefore, _ := os.ReadFile(spec)
	_, code = run(emptyDir, spec, "lars@helpless.ai", "other.com", base)
	check("empty export exits 3", code, 3)
	specAfter, _ := os.ReadFile(spec)
	check("exit 3 leaves spec untouched", string(specAfter), string(specBefore))

	// Fixture 9: sender mail, other subject only, exits 4.
	otherDir := filepath.Join(tmp, "other")
	_ = os.Mkdir(otherDir, 0o755)
	writeEml(filepath.Join("other", "unrelated.eml"),
		"From: X <x@"+domain+">\r\nTo: lars@helpless.ai\r\nSubject: Anders\r\n"+
			"Date: Sun, 7 Dec 2026 09:00:00 +0100\r\nMessage-ID: <o@firma.pl>\r\n\r\nSie.\r\n")
	_, code = run(otherDir, spec, "lars@helpless.ai", domain, base)
	check("sender with other subject exits 4", code, 4)

	// Fixture: only body (no body_formal/body_informal) stays untouched.
	writeEml("plainbody.eml", "From: B <b@"+domain+">\r\nTo: lars@helpless.ai\r\nSubject: "+
		base+"\r\nDate: Mon, 8 Dec 2026 09:00:00 +0100\r\nMessage-ID: <pb@firma.pl>\r\n\r\nDanke dir!\r\n")
	spec = writeSpec("spec7.json", map[string]interface{}{"to": "TBD", "subject": "TBD", "body": "KEEP"})
	_, code = run(tmp, spec, "lars@helpless.ai", domain, base)
	check("body-only spec exit 0", code, 0)
	check("body-only stays", readSpec(spec)["body"], "KEEP")

	if failures > 0 {
		fmt.Printf("reply_spec self-test: %d failure(s)\n", failures)
		return 1
	}
	fmt.Println("reply_spec self-test: all passed")
	return 0
}

func usage() {
	fmt.Fprintln(os.Stderr, "usage: go run reply_spec.go <eml-dir> <spec> <mailbox> --from-domain <d> --subject <s>")
	fmt.Fprintln(os.Stderr, "       go run reply_spec.go self-test")
	os.Exit(2)
}

func main() {
	args := os.Args[1:]
	if len(args) == 1 && args[0] == "self-test" {
		os.Exit(selfTest())
	}
	if len(args) != 7 || args[3] != "--from-domain" || args[5] != "--subject" {
		usage()
	}
	emlDir, specPath, mailbox := args[0], args[1], args[2]
	fromDomain, baseSubject := args[4], args[6]
	if baseSubject == "" {
		usage()
	}
	summary, code := run(emlDir, specPath, mailbox, fromDomain, baseSubject)
	if code != 0 {
		fmt.Fprintf(os.Stderr, "ERROR: %s\n", summary)
		os.Exit(code)
	}
	fmt.Print(summary)
}
