// annotate — docs-health annotation toolkit.
//
// Single Go program replacing the five Python assets (annotate-rows.py,
// annotate-prose.py, annotate-status-items.py, check-rows.py,
// annotate-markers.py): one build, one marker vocabulary — the importlib
// trick (hyphenated filenames) and the marker drift it existed to prevent
// both disappear.
//
// Run: go run annotate.go <subcommand> ...
//
//	rows [--dry-run] [--section <prefix>] <file> <row-id>:<kind>:<value>...
//	prose [--dry-run] <file> <section-prefix> <row-id>:<kind>:<value>...
//	status-items [--verify] <file> <specfile>          (spec lines: key<TAB>verdict;
//	                                                   a table row is struck cell by cell;
//	                                                   a key matching more than one item warns)
//	emit-keys <file> <lineno> [<lineno>...]            (paste-ready N@substring keys)
//	check-rows [--strict] [--normalize] <file>...     (exit 1 on PARTIAL rows;
//	                                                   wholly-unstruck tables are
//	                                                   flagged under --strict;
//	                                                   a <!-- check-rows:ledger -->
//	                                                   line above a table exempts it)
//	bare-rows <file>...                                (exit 1 lists BARE data rows
//	                                                   outside ledger tables — the
//	                                                   moved-file archive gate)
//	repair-mangle [--dry-run] <file>...                (repair the mechanical strike
//	                                                   mangles a formatter pass inflicts
//	                                                   on struck table rows; exit 1 when a
//	                                                   content-loss mangle needs hand repair)
//	repair-partial [--dry-run] <file>...             (strike the bare cells of partially-
//	                                                  struck rows)
//	remove-row -repo <dir> -id <row-id> [--dry-run]  (delete the ONE TODO_LIST.md row
//	                                                  whose first cell is the id; exit 1
//	                                                  when the file is missing or the id
//	                                                  is unknown or duplicated)
//	self-test
//
// Marker kinds (shared vocabulary, docs-health SKILL.md ANNOTATE):
// h = done at `hash`   v = done — <evidence>   p = done (docs-health pass <date>)
// w = **Won't implement — <reason>.**   n = **NOT-DO — <reason>.**
// r = **→ <verdict>** (routed, NO strike — 2026-09-29+ house grammar)
// s = **Superseded — <pointer>.** (this artifact/section is superseded by a
//
//	newer one; the value names the successor)
//
// Invariants carried over from the Python originals: all specs must match
// exactly once before anything is written (atomic); already-annotated guards
// ignore tildes inside inline code spans; annotate-rows reads the file back
// after writing and restores the original on any shape mismatch (the
// 2026-08-27 newline-collapse guard).
package main

import (
	"bytes"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"
)

func main() {
	if len(os.Args) < 2 {
		usage()
		os.Exit(2)
	}
	var err error
	switch os.Args[1] {
	case "rows":
		err = cmdRows(os.Args[2:])
	case "prose":
		err = cmdProse(os.Args[2:])
	case "status-items":
		err = cmdStatusItems(os.Args[2:])
	case "emit-keys":
		err = cmdEmitKeys(os.Args[2:])
	case "check-rows":
		err = cmdCheckRows(os.Args[2:])
	case "bare-rows":
		err = cmdBareRows(os.Args[2:])
	case "prose-items":
		err = cmdProseItems(os.Args[2:])
	case "repair":
		err = cmdRepair(os.Args[2:])
	case "unwrap":
		err = cmdUnwrap(os.Args[2:])
	case "repair-mangle":
		err = cmdRepairMangle(os.Args[2:])
	case "repair-partial":
		err = cmdRepairPartial(os.Args[2:])
	case "remove-row":
		err = cmdRemoveRow(os.Args[2:])
	case "self-test":
		err = selfTest()
	case "-h", "--help", "help":
		usage()
	default:
		fmt.Fprintf(os.Stderr, "unknown subcommand %q\n", os.Args[1])
		usage()
		os.Exit(2)
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func usage() {
	fmt.Fprint(os.Stderr, `annotate — docs-health annotation toolkit
usage: go run annotate.go <subcommand> ...
  rows [--dry-run] [--section <prefix>] <file> <row-id>:<kind>:<value>...
  prose [--dry-run] <file> <section-prefix> <row-id>:<kind>:<value>...
                                      (numbered items AND dash/star bullets, quoted '>' included;
                                       a wrapped item is struck as ONE span, verdict after its last line)
  status-items [--verify] <file> <specfile>
  emit-keys <file> <lineno> [<lineno>...]
  check-rows [--strict] [--normalize] <file>...  (<!-- check-rows:ledger --> above a table exempts it;
                                                 --strict flags wholly-unstruck UNTOUCHED tables)
  bare-rows <file>...                 (exit 1 lists bare data rows outside ledger tables)
  prose-items <file>...               (list bare numbered/checkbox PROSE lines — the
                                       narrative-vs-item classification scanner)
  repair [--dry-run] [--assert-aligned] <specfile>        (spec: path<TAB>lines<TAB>kind[<TAB>value])
  unwrap [--dry-run] <file>:<lines>...  (rebuild formatter-wrapped struck rows)
  repair-partial [--dry-run] <file>... (strike bare cells of partially-struck rows)
  remove-row -repo <dir> -id <row-id> [--dry-run]  (delete the ONE TODO_LIST.md row whose
                                                    first cell is the id; exit 1 when the
                                                    file is missing or the id is unknown
                                                    or duplicated)
  self-test
kinds: h hashes | v evidence | p pass-date ('-' = today) | w wont-implement
       | n NOT-DO | r routed verdict (no strike) | s superseded-by <pointer>
`)
}

func fail(format string, args ...any) error {
	return fmt.Errorf(format, args...)
}

// ---------- shared helpers ----------

var splitKeepEnds = func(s string) []string {
	if s == "" {
		return nil
	}
	return strings.SplitAfter(s, "\n")
}

func readLines(path string) (string, []string, error) {
	raw, err := os.ReadFile(path)
	if err != nil {
		return "", nil, err
	}
	return string(raw), splitKeepEnds(string(raw)), nil
}

func withNewline(new, orig string) string {
	if strings.HasSuffix(orig, "\n") {
		return new + "\n"
	}
	return new
}

// ---------- marker vocabulary (annotate-markers.py) ----------

var reStripDone = regexp.MustCompile(`^done\b[\s:—-]*`)
var reStripArrow = regexp.MustCompile(`^→\s*`)
var reStripCloseBold = regexp.MustCompile(`\.\*\*$`)

// stripRenderedWrapper removes a marker a spec author pasted back in
// pre-rendered (the 2026-11-20 double-wrap: value "**Won't implement — x.**"
// rendered as "**Won't implement — **Won't implement — x.**.**"). Kind v has
// stripped its pasted prefix since inception; w/n/r/s get the same tolerance.
func stripRenderedWrapper(kind, value string) string {
	v := strings.TrimSpace(value)
	switch kind {
	case "w":
		v = strings.TrimPrefix(v, "**Won't implement — ")
	case "n":
		v = strings.TrimPrefix(v, "**NOT-DO — ")
	case "s":
		v = strings.TrimPrefix(v, "**Superseded — ")
	case "r":
		v = strings.TrimPrefix(v, "**")
		v = strings.TrimSuffix(v, "**")
	}
	v = reStripCloseBold.ReplaceAllString(v, "")
	return strings.TrimSpace(v)
}

func markerFor(kind, value string) (string, error) {
	switch kind {
	case "h":
		parts := strings.Split(value, ",")
		for i, h := range parts {
			parts[i] = "`" + h + "`"
		}
		return "done at " + strings.Join(parts, ", "), nil
	case "v":
		evidence := reStripDone.ReplaceAllString(strings.TrimSpace(value), "")
		if evidence == "" {
			return "done", nil
		}
		return "done — " + evidence, nil
	case "p":
		date := value
		if date == "-" {
			date = time.Now().UTC().Format("2006-01-02")
		}
		return "done (docs-health pass " + date + ")", nil
	case "w":
		return "**Won't implement — " + stripRenderedWrapper("w", value) + ".**", nil
	case "n":
		return "**NOT-DO — " + stripRenderedWrapper("n", value) + ".**", nil
	case "r":
		verdict := reStripArrow.ReplaceAllString(stripRenderedWrapper("r", value), "")
		if verdict == "" {
			return "**→ resolved**", nil
		}
		return "**→ " + verdict + "**", nil
	case "s":
		pointer := stripRenderedWrapper("s", value)
		if pointer == "" {
			return "", fail("superseded kind requires the successor pointer (path or id)")
		}
		return "**Superseded — " + pointer + ".**", nil
	default:
		return "", fail("bad kind %q (use h/v/p/w/n/r/s)", kind)
	}
}

// ---------- annotate-rows ----------

var (
	reDoubledSpanRows  = regexp.MustCompile("``.+?``")
	reSingleSpan       = regexp.MustCompile("`[^`]*`")
	reTableRowShape    = regexp.MustCompile(`^(\|\s*)([A-Za-z]?[A-Za-z0-9.]*)(\s*\|)(.*)(\|)\s*$`)
	reRowID            = regexp.MustCompile(`^[A-Za-z]?[A-Za-z0-9.]*$`)
	reHeading          = regexp.MustCompile(`^(#{1,6})\s`)
	reOccurrenceSuffix = regexp.MustCompile(`#(\d+)$`)
	reProseItemHead    = regexp.MustCompile(`^(\s*)(?:\d+\.|\*\*\d+\.\*\*)\s`)
	reProseItemBody    = regexp.MustCompile(`^(\s*)((?:\*\*)?\d+\.(?:\*\*)?\s*)(.*)$`)
	// Id shapes verified against the 2026-10-30 go-credentials-store corpus
	// sweep: range ids ("5-7. text") and missing-space ids ("9.text") both
	// occur in real reports; a bare digit after the dot still never counts
	// (version numbers like "3.5" must not parse as item 3).
	reNumItem          = regexp.MustCompile(`^(\s*)(?:[-*]\s*)?([A-Za-z]{0,3}\d{1,3}(?:-\d{1,3})?[a-z]?|[A-Za-z]+#\d+|\d+(?:-\d{1,3})?)\.(?:\s+|[A-Za-z])`)
	reTableRowKey      = regexp.MustCompile(`^\|\s*\*{0,2}([A-Za-z]{0,3}\d{1,3}[a-z]?)\*{0,2}\s*\|`)
	reCheckbox         = regexp.MustCompile(`^(\s*)- \[ \] (.*)$`)
	reOrderedMarker    = regexp.MustCompile(`^(\s*)(\d+[.)]\s+)(.*)$`)
	reTableSepCell     = regexp.MustCompile(`^:?-+:?$`)
	reDoubledSpanCheck = regexp.MustCompile("``[^`]+``")
	reIndentRest       = regexp.MustCompile(`^(\s*)(.*)$`)

	// Bullet support (2026-12-31, issue #12): a `-`/`*` mark line, with or
	// without `>` quote prefixes. reBulletMark is the raw SHAPE — it ends
	// spans and chains runs; isProseBullet excludes the shapes prose must
	// never strike (task checkboxes, thematic breaks). reContLead keeps a
	// continuation line's quote prefixes and indent outside the strike, and
	// reQuoteEmpty recognizes an empty quote line (`>`) as a span boundary.
	reBulletMark    = regexp.MustCompile(`^((?:[ \t]*>[ \t]?)*)([ \t]*)([-*])([ \t]+)(\S.*)`)
	reContLead      = regexp.MustCompile(`^((?:[ \t]*>[ \t]?)*[ \t]*)(.*)$`)
	reQuoteEmpty    = regexp.MustCompile(`^(?:[ \t]*>[ \t]?)*$`)
	reThematicBreak = regexp.MustCompile(`^[-*_](?:[ \t]*[-*_])*$`)
	reCheckboxRest  = regexp.MustCompile(`^\[[ xX]\](?:\s|$)`)
)

// outsideCodeSpansRows is the annotate-rows variant (“.+?“); check-rows
// uses the “[^`]+“ variant below — kept byte-faithful to both originals.
func outsideCodeSpansRows(line string) string {
	return reSingleSpan.ReplaceAllString(reDoubledSpanRows.ReplaceAllString(line, ""), "")
}

func outsideCodeSpansCheck(text string) string {
	return reSingleSpan.ReplaceAllString(reDoubledSpanCheck.ReplaceAllString(text, ""), "")
}

func alreadyAnnotated(line string) bool {
	bare := outsideCodeSpansRows(line)
	return strings.Contains(bare, "~~") || strings.Contains(bare, "**→")
}

func strikeRow(line, row, marker string) (string, error) {
	m := reTableRowShape.FindStringSubmatch(line)
	if m == nil || m[2] != row {
		return "", fail("row %s: line does not match table-row shape: %.80q", row, line)
	}
	cells := splitCellsRaw(m[4])
	for i, c := range cells {
		cells[i] = " ~~" + strings.TrimSpace(c) + "~~ "
	}
	cells[0] = strings.TrimRight(cells[0], " ") + " " + marker + " "
	return m[1] + "~~" + m[2] + "~~" + m[3] + strings.Join(cells, "|") + m[5], nil
}

func routeRow(line, row, marker string) (string, error) {
	m := reTableRowShape.FindStringSubmatch(line)
	if m == nil || m[2] != row {
		return "", fail("row %s: line does not match table-row shape: %.80q", row, line)
	}
	cells := splitCellsRaw(m[4])
	cells[0] = strings.TrimRight(cells[0], " ") + " " + marker + " "
	return m[1] + m[2] + m[3] + strings.Join(cells, "|") + m[5], nil
}

func headingLevel(line string) int {
	if m := reHeading.FindStringSubmatch(line); m != nil {
		return len(m[1])
	}
	return 0
}

// scopedLines returns the [start, end) index range for a section heading.
// Level-aware: the section ends at the next heading of the same or higher
// level (upstreamed 2026-09-14). An occurrence suffix ("### a)#2") picks
// among repeated headings.
func scopedLines(lines []string, section *string) (int, int, error) {
	auto := "## f)"
	var prefix string
	if section == nil {
		found := false
		for _, l := range lines {
			if strings.HasPrefix(l, auto) {
				found = true
				break
			}
		}
		if !found {
			return 0, len(lines), nil
		}
		prefix = auto
	} else {
		prefix = *section
	}

	occurrence := 1
	if m := reOccurrenceSuffix.FindStringSubmatchIndex(prefix); m != nil {
		occurrence, _ = strconv.Atoi(prefix[m[2]:m[3]])
		prefix = prefix[:m[0]]
	}

	var matches []int
	for i, l := range lines {
		if strings.HasPrefix(l, prefix) {
			matches = append(matches, i)
		}
	}
	if len(matches) < occurrence {
		return 0, 0, fail("section %q occurrence %d not found (found %d)", prefix, occurrence, len(matches))
	}
	start := matches[occurrence-1]
	level := headingLevel(lines[start])
	if level == 0 {
		return 0, 0, fail("section start %q is not a heading", lines[start])
	}
	for i := start + 1; i < len(lines); i++ {
		if lv := headingLevel(lines[i]); lv > 0 && lv <= level {
			return start, i, nil
		}
	}
	return start, len(lines), nil
}

type rowEdit struct {
	lineNo int
	new    string
}

func cmdRows(argv []string) error {
	dryRun := false
	var section *string
	var rest []string
	for i := 0; i < len(argv); i++ {
		switch argv[i] {
		case "--dry-run":
			dryRun = true
		case "--section":
			if i+1 >= len(argv) {
				return fail("--section needs a heading-prefix argument")
			}
			i++
			s := argv[i]
			section = &s
		default:
			rest = append(rest, argv[i])
		}
	}
	if len(rest) < 2 {
		usage()
		os.Exit(2)
	}
	targetPath := rest[0]
	original, lines, err := readLines(targetPath)
	if err != nil {
		return err
	}
	target := baseName(targetPath)
	start, end, err := scopedLines(lines, section)
	if err != nil {
		return err
	}
	edits := map[int]string{}
	var order []int
	for _, spec := range rest[1:] {
		parts := strings.SplitN(spec, ":", 3)
		if len(parts) != 3 {
			return fail("bad spec %q — expected <row-id>:<kind>:<value>; quote values containing spaces", spec)
		}
		row, kind, value := parts[0], parts[1], parts[2]
		if !reRowID.MatchString(row) {
			return fail("bad row id %q (digits, M1/B1-style, or dotted F1.1-style)", row)
		}
		marker, err := markerFor(kind, value)
		if err != nil {
			return err
		}
		rowPat := regexp.MustCompile(`^\|\s*` + regexp.QuoteMeta(row) + `\s*\|`)
		var hits []int
		for i := start; i < end; i++ {
			if rowPat.MatchString(lines[i]) {
				hits = append(hits, i)
			}
		}
		if len(hits) != 1 {
			where := ""
			if section != nil {
				where = fmt.Sprintf(" in section %q", *section)
			}
			return fail("row %s: expected 1 match%s, found %d", row, where, len(hits))
		}
		i := hits[0]
		if alreadyAnnotated(lines[i]) {
			return fail("row %s: already annotated", row)
		}
		transform := strikeRow
		if kind == "r" {
			transform = routeRow
		}
		new, err := transform(strings.TrimRight(lines[i], "\n"), row, marker)
		if err != nil {
			return err
		}
		new = withNewline(new, lines[i])
		if dryRun {
			fmt.Printf("DRY %s row %s:\n  - %s\n  + %s\n", target, row, strings.TrimRight(lines[i], "\n"), strings.TrimRight(new, "\n"))
		}
		if _, seen := edits[i]; !seen {
			order = append(order, i)
		}
		edits[i] = new
	}
	if dryRun {
		sort.Ints(order)
		fmt.Printf("%s: would annotate %d rows -> %v\n", target, len(edits), order)
		return nil
	}
	for i, new := range edits {
		lines[i] = new
	}
	if err := os.WriteFile(rest[0], []byte(strings.Join(lines, "")), 0o644); err != nil {
		return err
	}

	// Shape check: read back, same line count, every annotated row present.
	reread := splitKeepEnds(mustRead(rest[0]))
	origCount := len(splitKeepEnds(original))
	var problems []string
	if len(reread) != origCount {
		problems = append(problems, fmt.Sprintf("line count changed: %d -> %d", origCount, len(reread)))
	}
	for _, i := range order {
		if i >= len(reread) || !strings.Contains(reread[i], strings.TrimSpace(edits[i])) {
			problems = append(problems, fmt.Sprintf("line %d: annotated row missing or mangled after write", i+1))
		}
	}
	if len(problems) > 0 {
		if err := os.WriteFile(rest[0], []byte(original), 0o644); err != nil {
			problems = append(problems, "restore failed: "+err.Error())
		}
		return fail("SHAPE CHECK FAILED (original restored):\n  %s", strings.Join(problems, "\n  "))
	}
	sort.Ints(order)
	fmt.Printf("%s: annotated %d rows -> %v (shape verified)\n", target, len(edits), order)
	return nil
}

func mustRead(path string) string {
	raw, err := os.ReadFile(path)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	return string(raw)
}

// ---------- annotate-prose ----------

func cmdProse(argv []string) error {
	dryRun := false
	var rest []string
	for _, a := range argv {
		if a == "--dry-run" {
			dryRun = true
			continue
		}
		rest = append(rest, a)
	}
	if len(rest) < 3 {
		usage()
		os.Exit(2)
	}
	return proseRun(rest[0], rest[1], rest[2:], dryRun, os.Stdout)
}

func proseRun(targetPath, prefix string, specs []string, dryRun bool, out io.Writer) error {
	_, lines, err := readLines(targetPath)
	if err != nil {
		return err
	}
	targetName := baseName(targetPath)
	start, end := 0, len(lines)
	if prefix != "" {
		found := -1
		for i, l := range lines {
			if strings.HasPrefix(l, prefix) {
				found = i
				break
			}
		}
		if found < 0 {
			return fail("section %q not found", prefix)
		}
		start = found
		end = len(lines)
		for i := found + 1; i < len(lines); i++ {
			if strings.HasPrefix(lines[i], "## ") {
				end = i
				break
			}
		}
	}
	bullets := scanBullets(lines, start, end)
	var done []int
	for _, spec := range specs {
		parts := strings.SplitN(spec, ":", 3)
		if len(parts) != 3 {
			return fail("bad spec %q — expected <number>:<kind>:<value>; quote values containing spaces", spec)
		}
		key := parts[0]
		keyTok, sub, hasSub := strings.Cut(key, "@")
		num, err := strconv.Atoi(keyTok)
		if err != nil {
			return fail("bad item number %q in spec %q", keyTok, spec)
		}
		kind, value := parts[1], parts[2]
		marker, err := markerFor(kind, value)
		if err != nil {
			return err
		}
		numPat := regexp.MustCompile(`^\s*(?:\*\*)?` + strconv.Itoa(num) + `\.(?:\*\*)?\s`)
		var numHits []int
		for i := start; i < end; i++ {
			if reProseItemHead.MatchString(lines[i]) && numPat.MatchString(lines[i]) {
				if hasSub && !strings.Contains(lines[i], sub) {
					continue
				}
				numHits = append(numHits, i)
			}
		}
		bulHits := bulletCandidates(bullets, lines, num, sub, hasSub)
		var edits []rowEdit
		var spanEnd int
		switch {
		case len(numHits) == 1 && len(bulHits) == 0:
			spanEnd, edits, err = numberedEdits(lines, numHits[0], end, kind, marker)
		case len(numHits) == 0 && len(bulHits) == 1:
			spanEnd, edits, err = bulletEdits(lines, bullets[bulHits[0]], end, kind, marker)
		case len(numHits) == 0 && len(bulHits) == 0:
			return fail("item %s: expected 1 match in section, found 0 (numbered items and bullets both tried)", key)
		case len(numHits) > 0 && len(bulHits) > 0:
			return fail("item %s matches a numbered item (line %d) and %d bullet(s) (lines %s) — disambiguate with `@<text of the target>`",
				key, numHits[0]+1, len(bulHits), bulletLineList(bullets, bulHits))
		case len(numHits) > 1:
			return fail("item %s: expected 1 match in section, found %d numbered", key, len(numHits))
		default:
			return fail("item %s: matches %d bullets (lines %s) — a list restarts in the section; pick with `@<text of the item>`",
				key, len(bulHits), bulletLineList(bullets, bulHits))
		}
		if err != nil {
			return err
		}
		if dryRun {
			fmt.Fprintf(out, "DRY %s item %s (lines %d-%d):\n", targetName, key, edits[0].lineNo+1, spanEnd)
			for _, e := range edits {
				fmt.Fprintf(out, "  - %s\n  + %s\n", strings.TrimRight(lines[e.lineNo], "\n"), e.new)
			}
		} else {
			for _, e := range edits {
				lines[e.lineNo] = withNewline(e.new, lines[e.lineNo])
			}
		}
		done = append(done, num)
	}
	if !dryRun {
		if err := os.WriteFile(targetPath, []byte(strings.Join(lines, "")), 0o644); err != nil {
			return err
		}
	}
	verb := "annotated"
	if dryRun {
		verb = "would annotate"
	}
	sort.Ints(done)
	fmt.Fprintf(out, "%s: %s %d items -> %v\n", targetName, verb, len(done), done)
	return nil
}

// ---------- prose items: numbered and bullet (2026-12-31, issues #12/#13) ----------

// bulletHead is a parsed `-`/`*` mark line: everything the rebuild needs is
// kept verbatim so the untouched part of the line survives byte-identical.
type bulletHead struct {
	quote, indent, mk, gap, rest string
}

// bulletItem is a resolvable bullet: its head line plus where it sits. A
// run is a chain of bullet marks connected directly (each next mark is the
// previous item's span end), so a blank line, a numbered item or an empty
// quote line (`>`) starts a new run and a bare key then matches every
// run's Nth bullet — the restart ambiguity `@substring` exists for. A `- [
// ]` checkbox mark chains through but never consumes an ordinal: it is a
// mark, not a prose item (status-items owns checkboxes).
type bulletItem struct {
	line int // 0-based head line
	run  int // 1-based run index in scan order
	ord  int // 1-based ordinal within the run
}

// parseBulletMark parses a bullet MARK line (`-`/`*` after optional `>`
// quote prefixes and indent).
func parseBulletMark(line string) (bulletHead, bool) {
	m := reBulletMark.FindStringSubmatch(line)
	if m == nil {
		return bulletHead{}, false
	}
	return bulletHead{quote: m[1], indent: m[2], mk: m[3], gap: m[4], rest: m[5]}, true
}

// isProseBullet excludes the mark shapes prose must never strike: a task
// checkbox (`- [ ] ...` — checkboxes belong to status-items) and a
// thematic break (`* * *`, `- - -`).
func isProseBullet(h bulletHead) bool {
	if reCheckboxRest.MatchString(h.rest) {
		return false
	}
	return !reThematicBreak.MatchString(h.rest)
}

// bulletSpanEnd returns the line index one past a bullet item's span: the
// head plus its wrapped continuation lines. The span stops at a blank
// line, a numbered item, an empty quote line, or the next bullet mark —
// a sub-bullet is an item of its own, never a continuation.
func bulletSpanEnd(lines []string, i, end int) int {
	j := i + 1
	for j < end {
		line := lines[j]
		if strings.TrimSpace(line) == "" {
			break
		}
		if reProseItemHead.MatchString(line) {
			break
		}
		if _, isMark := parseBulletMark(line); isMark {
			break
		}
		if reQuoteEmpty.MatchString(strings.TrimSpace(line)) {
			break
		}
		j++
	}
	return j
}

// scanBullets collects the prose-resolvable bullets in [start, end) with
// their run and ordinal. Struck bullets still scan (their head still
// carries the mark), so ordinals stay stable while earlier specs of one
// call are applied.
func scanBullets(lines []string, start, end int) []bulletItem {
	var items []bulletItem
	run, ord := 0, 0
	lastEnd := -1
	for i := start; i < end; i++ {
		h, ok := parseBulletMark(lines[i])
		if !ok {
			continue
		}
		if lastEnd != i {
			run++
			ord = 0
		}
		lastEnd = bulletSpanEnd(lines, i, end)
		if !isProseBullet(h) {
			continue
		}
		ord++
		items = append(items, bulletItem{line: i, run: run, ord: ord})
	}
	return items
}

// bulletCandidates returns the indexes into bullets one spec key resolves
// to. A bare key is the Nth bullet inside its run; `N@sub` is the Nth
// bullet in file order whose line carries the substring, which is how a
// restart is crossed.
func bulletCandidates(bullets []bulletItem, lines []string, n int, sub string, hasSub bool) []int {
	var cands []int
	if !hasSub {
		for idx, b := range bullets {
			if b.ord == n {
				cands = append(cands, idx)
			}
		}
		return cands
	}
	var matches []int
	for idx, b := range bullets {
		if strings.Contains(lines[b.line], sub) {
			matches = append(matches, idx)
		}
	}
	if n >= 1 && n <= len(matches) {
		cands = append(cands, matches[n-1])
	}
	return cands
}

// bulletLineList renders candidate indexes as the head lines they name.
func bulletLineList(bullets []bulletItem, idxs []int) string {
	lines := make([]int, 0, len(idxs))
	for _, idx := range idxs {
		lines = append(lines, bullets[idx].line)
	}
	return joinLineNumbers(lines)
}

// contentLine reports whether a span line carries strikeable content: an
// empty line or an empty quote line must not carry the closing `~~`.
func contentLine(line string) bool {
	t := strings.TrimSpace(line)
	return t != "" && !reQuoteEmpty.MatchString(t)
}

// numberedEdits builds the line edits that resolve one numbered prose item.
// The strike opens on the item's head and closes on its last content line,
// the marker printed once after the close (the 2026-12-31 shape; the old
// per-line strike printed the verdict mid-sentence on wrapped items). A
// routed item keeps its marker on the head line and touches nothing else,
// and a single-line item keeps the one-line shape `1. ~~text~~ marker`.
// A bullet mark (a sub-bullet, a checkbox) ends the span: it is an item of
// its own in the gate's eyes, never part of the parent's strike.
func numberedEdits(lines []string, i, end int, kind, marker string) (int, []rowEdit, error) {
	spanEnd := i + 1
	for spanEnd < end {
		line := lines[spanEnd]
		if reProseItemHead.MatchString(line) || strings.TrimSpace(line) == "" {
			break
		}
		if _, isMark := parseBulletMark(line); isMark {
			break
		}
		spanEnd++
	}
	outsideCode := reSingleSpan.ReplaceAllString(lines[i], "")
	if strings.Contains(outsideCode, "~~") || strings.Contains(outsideCode, "**→") {
		return 0, nil, fail("item already annotated: %.80q", lines[i])
	}
	raw := strings.TrimRight(lines[i], "\n")
	m := reProseItemBody.FindStringSubmatch(raw)
	if m == nil {
		return 0, nil, fail("line does not match numbered-item shape: %.80q", raw)
	}
	switch {
	case kind == "r":
		return spanEnd, []rowEdit{{i, m[1] + m[2] + m[3] + " " + marker}}, nil
	case spanEnd == i+1:
		return spanEnd, []rowEdit{{i, m[1] + m[2] + "~~" + m[3] + "~~ " + marker}}, nil
	}
	for j := i + 1; j < spanEnd; j++ {
		if strings.Contains(lines[j], "~~") {
			return 0, nil, fail("continuation line %d already annotated: %.80q", j+1, lines[j])
		}
	}
	closeJ := -1
	for j := spanEnd - 1; j > i; j-- {
		if contentLine(lines[j]) {
			closeJ = j
			break
		}
	}
	if closeJ < 0 {
		return 0, nil, fail("item has a span but no content line to close the strike")
	}
	cj := strings.TrimRight(lines[closeJ], "\n")
	cm := reIndentRest.FindStringSubmatch(cj)
	return spanEnd, []rowEdit{
		{i, m[1] + m[2] + "~~" + m[3]},
		{closeJ, cm[1] + cm[2] + "~~ " + marker},
	}, nil
}

// bulletEdits builds the line edits that resolve one `-`/`*` bullet item,
// optionally inside a `>` quote. Same strike grammar as numberedEdits: the
// span opens on the head and closes once, on the span's last content line,
// with the marker after the close.
func bulletEdits(lines []string, b bulletItem, end int, kind, marker string) (int, []rowEdit, error) {
	h, ok := parseBulletMark(lines[b.line])
	if !ok {
		return 0, nil, fail("bullet at line %d no longer parses", b.line+1)
	}
	spanEnd := bulletSpanEnd(lines, b.line, end)
	outsideCode := reSingleSpan.ReplaceAllString(lines[b.line], "")
	if strings.Contains(outsideCode, "~~") || strings.Contains(outsideCode, "**→") {
		return 0, nil, fail("bullet at line %d already annotated: %.80q", b.line+1, lines[b.line])
	}
	prefix := h.quote + h.indent + h.mk + h.gap
	switch {
	case kind == "r":
		return spanEnd, []rowEdit{{b.line, prefix + h.rest + " " + marker}}, nil
	case spanEnd == b.line+1:
		return spanEnd, []rowEdit{{b.line, prefix + "~~" + h.rest + "~~ " + marker}}, nil
	}
	for j := b.line + 1; j < spanEnd; j++ {
		if strings.Contains(lines[j], "~~") {
			return 0, nil, fail("continuation line %d already annotated: %.80q", j+1, lines[j])
		}
	}
	closeJ := -1
	for j := spanEnd - 1; j > b.line; j-- {
		if contentLine(lines[j]) {
			closeJ = j
			break
		}
	}
	if closeJ < 0 {
		return 0, nil, fail("bullet at line %d has a span but no content line to close the strike", b.line+1)
	}
	cj := strings.TrimRight(lines[closeJ], "\n")
	cm := reContLead.FindStringSubmatch(cj)
	return spanEnd, []rowEdit{
		{b.line, prefix + "~~" + h.rest},
		{closeJ, cm[1] + cm[2] + "~~ " + marker},
	}, nil
}

func baseName(path string) string {
	if i := strings.LastIndexByte(path, '/'); i >= 0 {
		return path[i+1:]
	}
	return path
}

// ---------- annotate-status-items ----------

var bannedVerdicts = map[string]bool{
	"open": true, "todo": true, "pending": true, "later": true, "tbd": true,
}

type specSet struct {
	verdicts map[string]string
	order    []string
	lines    map[string]int
}

func loadSpecs(specPath string) (*specSet, error) {
	specs := &specSet{verdicts: map[string]string{}, lines: map[string]int{}}
	raw, err := os.ReadFile(specPath)
	if err != nil {
		return nil, err
	}
	for lineno, line := range strings.Split(strings.TrimRight(string(raw), "\n"), "\n") {
		trimmed := strings.TrimSpace(line)
		if trimmed == "" || strings.HasPrefix(line, "#") {
			continue
		}
		parts := strings.SplitN(line, "\t", 2)
		key := strings.TrimSpace(parts[0])
		verdict := ""
		if len(parts) == 2 {
			verdict = strings.TrimSpace(parts[1])
		}
		if prev, dup := specs.lines[key]; dup {
			return nil, fail("%s:%d: duplicate spec key %q (first defined at line %d); a repeated key silently overwrites in dict-based specs — disambiguate with `@substring` or merge the verdicts",
				baseName(specPath), lineno+1, key, prev)
		}
		if bannedVerdicts[strings.ToLower(strings.Trim(verdict, " ."))] {
			return nil, fail("%s: spec %q has verdict %q; open items stay BARE (absence is the open signal) — omit the key instead",
				baseName(specPath), key, verdict)
		}
		specs.verdicts[key] = verdict
		specs.order = append(specs.order, key)
		specs.lines[key] = lineno + 1
	}
	if len(specs.verdicts) == 0 {
		return nil, fail("%s: specfile has no key lines", baseName(specPath))
	}
	return specs, nil
}

// tokMatchesKey reports whether a scanned line token resolves a spec key:
// exact match, or a numeric key inside a range token ("12-14" covers "13").
// Ranges were the 2026-10-30 sweep's loudest silent skip — a third of a
// corpus can hide behind a parser that only knows single ids.
func tokMatchesKey(tok, key string) bool {
	if tok == key {
		return true
	}

	lo, hi, ranged := strings.Cut(tok, "-")
	if !ranged {
		return false
	}

	loN, err1 := strconv.Atoi(lo)

	hiN, err2 := strconv.Atoi(hi)
	if err1 != nil || err2 != nil || hiN < loN {
		return false
	}

	keyN, err := strconv.Atoi(key)

	return err == nil && keyN >= loN && keyN <= hiN
}

// ambiguousKey is a spec key that matched more than one unstruck line. The
// indexes are 0-based and in file order; the first is the line used.
type ambiguousKey struct {
	key   string
	lines []int
}

// resolve maps every spec key to its line index (first-unstruck-match-wins)
// and reports the keys that matched nothing and the keys that matched more
// than one line. An ambiguous key still resolves to its first match; the
// caller warns, because a number that appears twice (a list that restarts, a
// table beside a list) otherwise decides in silence which item is struck.
func resolve(lines []string, specs *specSet) (map[string]int, []string, []ambiguousKey) {
	hits := map[string]int{}
	matches := map[string][]int{}

	// record counts the match and resolves the key when it is new; it reports
	// whether the key was new, so a later match of a resolved key leaves the
	// line to the next key, as before.
	record := func(key string, i int) bool {
		_, seen := hits[key]
		matches[key] = append(matches[key], i)
		if seen {
			return false
		}

		hits[key] = i

		return true
	}

	for i, rawLine := range lines {
		if strings.Contains(rawLine, "~~") {
			continue
		}

		line := strings.TrimSuffix(rawLine, "\n")
		tok := ""
		if m := reNumItem.FindStringSubmatch(line); m != nil {
			tok = m[2]
		} else if m := reTableRowKey.FindStringSubmatch(line); m != nil {
			tok = m[1]
		}

		matched := false
		if tok != "" {
			for _, key := range specs.order {
				if !tokenMatchesKey(key, tok, line) {
					continue
				}

				if record(key, i) {
					matched = true

					break
				}
			}
		}

		if matched {
			continue
		}

		if m := reCheckbox.FindStringSubmatch(line); m != nil {
			for _, key := range specs.order {
				if !strings.Contains(m[2], key) {
					continue
				}

				if record(key, i) {
					matched = true

					break
				}
			}
		}

		if matched {
			continue
		}

		for _, key := range specs.order {
			if rest, isAny := strings.CutPrefix(key, "any:"); isAny && strings.Contains(line, rest) {
				if record(key, i) {
					break
				}
			}
		}
	}

	var missing []string
	var ambiguous []ambiguousKey
	for _, key := range specs.order {
		found := matches[key]
		switch {
		case len(found) == 0:
			missing = append(missing, key)
		case len(found) > 1:
			ambiguous = append(ambiguous, ambiguousKey{key: key, lines: found})
		}
	}

	return hits, missing, ambiguous
}

// tokenMatchesKey reports whether a line's item token resolves a spec key:
// an anchored key needs the same token and its text in the line; a bare key
// is the token or lies inside a range token ("12-14" covers "13").
func tokenMatchesKey(key, tok, line string) bool {
	if tokReq, substr, anchored := strings.Cut(key, "@"); anchored {
		return tok == tokReq && strings.Contains(line, substr)
	}

	return tokMatchesKey(tok, key)
}

// maxListedAmbiguousLines caps the line numbers one warning names.
const maxListedAmbiguousLines = 12

// warnAmbiguous writes one line per spec key that matched more than one
// unstruck line: which lines, and which of them is used. Nothing is refused;
// the first match is struck, as it always was.
func warnAmbiguous(w io.Writer, path string, ambiguous []ambiguousKey) {
	for _, a := range ambiguous {
		fmt.Fprintf(w, "WARN %s: spec key %q matches %d items (lines %s); line %d is struck, the others stay open. "+
			"Disambiguate: a numbered or table key takes `@<text of the item>`, a checkbox or `any:` key a longer text.\n",
			baseName(path), a.key, len(a.lines), joinLineNumbers(a.lines), a.lines[0]+1)
	}
}

// joinLineNumbers renders 0-based line indexes as 1-based numbers for a
// warning, naming at most maxListedAmbiguousLines of them.
func joinLineNumbers(indexes []int) string {
	numbers := make([]string, 0, min(len(indexes), maxListedAmbiguousLines))
	for _, i := range indexes {
		if len(numbers) == maxListedAmbiguousLines {
			numbers = append(numbers, fmt.Sprintf("and %d more", len(indexes)-maxListedAmbiguousLines))

			break
		}

		numbers = append(numbers, strconv.Itoa(i+1))
	}

	return strings.Join(numbers, ", ")
}

// isTableRow reports whether a line is a table row: it starts with a pipe
// and has at least two cells.
func isTableRow(line string) bool {
	return strings.HasPrefix(strings.TrimSpace(line), "|") && len(splitCells(line)) >= 2
}

// strikeStatusRow strikes a table row for `status-items` cell by cell:
// `| ~~3~~ verdict | ~~cell~~ | ~~open~~ |`. One span around the whole row,
// the form until 2026-12-22, took the row out of `check-rows`'s view: the
// line no longer starts with a pipe, scanTables ends the table's block
// there, and the gate reported the table as complete while its other rows
// were still open. A formatter's re-padding also broke the span into bare
// `~~` cells. Here the pipes stay bare and every cell carries its own span.
// An empty cell is struck as `~~ ~~`, the form a formatter leaves alone.
func strikeStatusRow(line, verdict string) string {
	cells := splitCells(line)
	for i, c := range cells {
		if c == "" {
			c = " "
		}

		cells[i] = "~~" + c + "~~"
	}

	if verdict != "" {
		cells[0] += " " + verdict
	}

	return "| " + strings.Join(cells, " | ") + " |"
}

func cmdStatusItems(argv []string) error {
	verify := false
	if len(argv) > 0 && argv[0] == "--verify" {
		verify = true
		argv = argv[1:]
	}
	if len(argv) != 2 {
		usage()
		os.Exit(2)
	}
	path := argv[0]
	specs, err := loadSpecs(argv[1])
	if err != nil {
		return err
	}
	_, lines, err := readLines(path)
	if err != nil {
		return err
	}
	hits, missing, ambiguous := resolve(lines, specs)
	if len(missing) > 0 {
		return fail("%s: unmatched specs: %v", baseName(path), missing)
	}
	warnAmbiguous(os.Stderr, path, ambiguous)
	if verify {
		type kv struct {
			key string
			idx int
		}
		var sorted []kv
		for k, i := range hits {
			sorted = append(sorted, kv{k, i})
		}
		sort.Slice(sorted, func(a, b int) bool { return sorted[a].idx < sorted[b].idx })
		for _, e := range sorted {
			fmt.Printf("%d: %s\n", e.idx+1, strings.TrimRight(lines[e.idx], "\n"))
		}
		fmt.Printf("VERIFY OK %s: %d keys resolved (nothing written)\n", baseName(path), len(hits))
		return nil
	}
	for key, idx := range hits {
		stripped := strings.TrimRight(lines[idx], "\n")
		verdict := specs.verdicts[key]
		var struck string
		if isTableRow(stripped) {
			struck = strikeStatusRow(stripped, verdict)
		} else {
			lead, body := "", stripped
			if m := reOrderedMarker.FindStringSubmatch(stripped); m != nil {
				lead, body = m[1]+m[2], m[3]
			}

			struck = lead + "~~" + body + "~~ " + verdict
		}

		lines[idx] = withNewline(strings.TrimRight(struck, " \t"), lines[idx])
	}
	if err := os.WriteFile(path, []byte(strings.Join(lines, "")), 0o644); err != nil {
		return err
	}
	fmt.Printf("OK %s: annotated %d items\n", baseName(path), len(hits))
	return nil
}

func cmdEmitKeys(argv []string) error {
	if len(argv) < 2 {
		return fail("usage: --emit-keys <file> <lineno> [<lineno> ...]")
	}
	path := argv[0]
	_, lines, err := readLines(path)
	if err != nil {
		return err
	}
	for _, arg := range argv[1:] {
		no, err := strconv.Atoi(arg)
		if err != nil {
			return fail("--emit-keys: line number %q is not an integer", arg)
		}
		if no < 1 || no > len(lines) {
			return fail("--emit-keys: line %d out of range (file has %d lines)", no, len(lines))
		}
		line := strings.TrimSuffix(lines[no-1], "\n")

		key, ok, kerr := emitKeyFor(line)
		if kerr != nil {
			return fail("--emit-keys: line %d: %v", no, kerr)
		}

		if !ok {
			fmt.Fprintf(os.Stderr, "--emit-keys: line %d is not a numbered row, table row, or checkbox; use an `any:` key manually if warranted\n", no)

			continue
		}

		fmt.Println(key)
		fmt.Fprintf(os.Stderr, "%d: %.100s\n", no, strings.TrimSpace(line))
	}

	return nil
}

// emitKeyFor builds one paste-ready key from a line: "<tok>@<substr>" (or a
// bare substr). ok=false when the line is not a numbered row, table row, or
// checkbox. Extracted so the self-test can pin the 2026-10-15 07-21 lesson
// (spec line numbers must come from emit-keys, never from a hand-typed
// view): every emitted key must match back into the EXACT line it was
// emitted from.
func emitKeyFor(line string) (string, bool, error) {
	var tok, rest string

	switch {
	case reNumItem.MatchString(line):
		m := reNumItem.FindStringSubmatchIndex(line)
		tok = line[m[4]:m[5]]
		// Restart after the DOT (m[5] is the token's end), not after the
		// whole match: the missing-space id shape ("9.text") consumes its
		// first letter as the dot-terminator, and m[1] would chop it off
		// ("issing" instead of "Missing").
		rest = strings.TrimSpace(line[m[5]+1:])
	case reTableRowKey.MatchString(line):
		m := reTableRowKey.FindStringSubmatchIndex(line)
		tok = line[m[2]:m[3]]
		rest = strings.TrimSpace(line[m[1]:])
	case reCheckbox.MatchString(line):
		m := reCheckbox.FindStringSubmatch(line)
		rest = strings.TrimSpace(m[2])
	default:
		return "", false, nil
	}

	rest = strings.TrimSpace(strings.SplitN(rest, "\t", 2)[0])

	runes := []rune(rest)
	if len(runes) > 32 {
		runes = runes[:32]
	}

	substr := strings.TrimSpace(string(runes))
	if substr == "" {
		return "", true, fail("line has no text after its marker")
	}

	if tok == "" {
		return substr, true, nil
	}

	return tok + "@" + substr, true, nil
}

// ---------- check-rows ----------

// ledgerMarker exempts exactly the NEXT table from the completeness gate.
// A ledger table intentionally mixes struck-resolved and open rows
// (per-row inline verdicts are the point of a ledger — the 2026-10-14
// go-credentials-store decision). The marker line sits above the table;
// blank lines in between are allowed; any other non-blank non-table line
// cancels it.
const ledgerMarker = "<!-- check-rows:ledger -->"

// splitCells splits a table row into cells on UNESCAPED pipes: `\|` inside
// a cell (escaped-pipe code spans showing table syntax — the 2026-10-13
// 20-17 report carried one) must not become a cell boundary. The sentinel
// is restored after the split so cell text stays byte-faithful.
// escapedPipeSentinel stands in for `\|` while a row is being split, so an
// escaped pipe inside a cell never reads as a cell boundary.
const escapedPipeSentinel = "\x00"

// splitCellsRaw splits a table row's cell region on UNESCAPED pipes and
// keeps every cell byte-faithful, padding included, so a writer can re-join
// with "|" and change only the cell it touches. `\|` inside a cell is not a
// boundary: strikeRow and routeRow used strings.Split and cut a task cell at
// its first escaped pipe (2026-12-03).
func splitCellsRaw(region string) []string {
	parts := strings.Split(strings.ReplaceAll(region, "\\|", escapedPipeSentinel), "|")

	for i, p := range parts {
		parts[i] = strings.ReplaceAll(p, escapedPipeSentinel, "\\|")
	}

	return parts
}

func splitCells(line string) []string {
	masked := strings.ReplaceAll(strings.TrimSpace(line), "\\|", escapedPipeSentinel)
	parts := splitCellsRaw(strings.Trim(masked, "|"))

	for i, p := range parts {
		parts[i] = strings.TrimSpace(p)
	}

	return parts
}

func isSeparator(line string) bool {
	for _, c := range splitCells(line) {
		if !reTableSepCell.MatchString(c) {
			return false
		}
	}

	return true
}

// reRoutedArrow matches the routed-verdict convention: the tool's own
// r-marker renders `**→ verdict**`, and hand-routed rows carry a plain
// `→ routed` arrow (2026-10-13 20-17 §f18). A routed row is INTENTIONALLY
// unstruck — a completeness gate must count it as resolved.
var reRoutedArrow = regexp.MustCompile(`\*\*→[^*]+\*\*`)

func isRouted(line string) bool {
	stripped := outsideCodeSpansCheck(strings.TrimSpace(line))

	return strings.Contains(stripped, "→ routed") || reRoutedArrow.MatchString(stripped)
}

func classifyRow(line string) string {
	cells := splitCells(line)
	states := make([]bool, len(cells))
	for i, c := range cells {
		states[i] = strings.Contains(outsideCodeSpansCheck(c), "~~")
	}
	all := true
	any := false
	for _, s := range states {
		all = all && s
		any = any || s
	}
	switch {
	case all:
		return "STRUCK"
	case isRouted(line):
		return "ROUTED"
	case !any:
		return "CLEAN"
	default:
		return "PARTIAL"
	}
}

// scanTable is one markdown table found by scanTables: the header line's
// number, whether a check-rows:ledger marker exempted it, and every data
// row with its classification. Separator rows are excluded.
type scanTable struct {
	headerNo int
	ledger   bool
	rows     []scanRow
}

// scanRow is one data row of a scanned table.
type scanRow struct {
	no    int
	str   string
	state string
}

// scanTables walks a file's markdown tables with the exact block/ledger
// adjacency semantics check-rows has always used: a
// <!-- check-rows:ledger --> line exempts the NEXT table only, blank lines
// between marker and table are allowed, and any other non-blank line resets
// the pending exemption. Both gates (check-rows, bare-rows) consume this so
// their ledger semantics cannot drift apart.
func scanTables(path string) ([]scanTable, error) {
	_, lines, err := readLines(path)
	if err != nil {
		return nil, err
	}

	var (
		tables        []scanTable
		pendingLedger bool
		blockLedger   bool
		block         []struct {
			no  int
			str string
		}
	)

	flush := func() {
		if len(block) == 0 {
			return
		}

		wasLedger := blockLedger
		blockLedger = false

		var data []struct {
			no  int
			str string
		}
		for _, e := range block {
			if !isSeparator(e.str) {
				data = append(data, e)
			}
		}

		block = nil

		if len(data) < 2 {
			return
		}

		t := scanTable{headerNo: data[0].no, ledger: wasLedger}
		for _, e := range data[1:] {
			t.rows = append(t.rows, scanRow{no: e.no, str: e.str, state: classifyRow(e.str)})
		}

		tables = append(tables, t)
	}

	for i, line := range lines {
		if strings.HasPrefix(strings.TrimLeft(line, " \t"), "|") {
			if len(block) == 0 && pendingLedger {
				blockLedger = true
				pendingLedger = false
			}

			block = append(block, struct {
				no  int
				str string
			}{i + 1, strings.TrimRight(line, "\n")})

			continue
		}

		flush()

		switch t := strings.TrimSpace(line); {
		case t == ledgerMarker:
			pendingLedger = true
		case t != "":
			pendingLedger = false
		}
	}

	flush()

	return tables, nil
}

func checkFile(path string, strict bool) (int, error) {
	tables, err := scanTables(path)
	if err != nil {
		return 1, err
	}

	name := baseName(path)
	var problems []string
	var notes []string

	for _, t := range tables {
		if t.ledger {
			notes = append(notes, fmt.Sprintf(
				"%s: table at line %d LEDGER-EXEMPT (check-rows:ledger marker)",
				name, t.headerNo))

			continue
		}

		struckRows := 0
		routedRows := 0
		var partial []scanRow

		for _, r := range t.rows {
			switch r.state {
			case "STRUCK":
				struckRows++
			case "ROUTED":
				routedRows++
			case "PARTIAL":
				partial = append(partial, r)
			}
		}

		mixedTable := struckRows > 0 && struckRows+routedRows < len(t.rows)

		// --strict: a table with NOT ONE struck or routed row was never
		// inventoried (the wholly-unstruck class check-rows silently passed
		// because bare rows in struck tables are OPEN by design — the
		// 2026-11-04 corpus sweep's blind-spot lesson). Default mode keeps
		// passing such tables; only the archive decision flips on --strict.
		if strict && struckRows == 0 && routedRows == 0 {
			problems = append(problems, fmt.Sprintf(
				"%s: table at line %d UNTOUCHED (0/%d rows struck)",
				name, t.headerNo, len(t.rows)))
		}

		if len(partial) > 0 || mixedTable {
			problems = append(problems, fmt.Sprintf("%s: table at line %d INCOMPLETE (%d/%d rows struck)",
				name, t.headerNo, struckRows, len(t.rows)))
			for _, r := range partial {
				snippet := r.str
				if len(snippet) > 100 {
					snippet = snippet[:100]
				}
				problems = append(problems, fmt.Sprintf("  line %d: PARTIAL row: %s", r.no, snippet))
			}

			if mixedTable && len(partial) == 0 {
				for _, r := range t.rows {
					if r.state != "STRUCK" && r.state != "ROUTED" {
						problems = append(problems, fmt.Sprintf("  line %d: %s row in a struck table", r.no, r.state))
					}
				}
			}
		}
	}

	for _, n := range notes {
		fmt.Println(n)
	}
	for _, p := range problems {
		fmt.Println(p)
	}

	if len(problems) > 0 {
		return 1, nil
	}

	return 0, nil
}

func cmdCheckRows(argv []string) error {
	normalize := false
	strict := false

	var files []string

	for _, a := range argv {
		switch a {
		case "--normalize":
			normalize = true

			continue
		case "--strict":
			strict = true

			continue
		}

		files = append(files, a)
	}

	if len(files) < 1 {
		usage()
		os.Exit(2)
	}

	failures := 0
	incomplete := 0
	for _, arg := range files {
		if normalize {
			if err := normalizeFile(arg); err != nil {
				return err
			}
		}

		f, err := checkFile(arg, strict)
		if err != nil {
			return err
		}

		failures |= f
		if f != 0 {
			incomplete++
		}
	}

	if failures != 0 {
		// The documented contract is "exit 1 on PARTIAL table rows" — the
		// problems were already printed by checkFile; carry the verdict to
		// the exit code so gate callers can rely on it (silent-exit-0 was
		// the 2026-10-13 sweep-wiring discovery: consumers archived files
		// the tool had just flagged).
		return fmt.Errorf("check-rows: %d/%d file(s) incomplete", incomplete, len(files))
	}

	fmt.Printf("check-rows: %d file(s) complete\n", len(files))

	return nil
}

// bareRowsRun lists every BARE (CLEAN, non-ledger) data row of every table
// so an operator sees exactly which lines still need a verdict. Where
// check-rows judges table-level completeness, bare-rows is the row-level
// moved-file gate: an archived file must carry ZERO bare rows outside
// ledger-marked tables (whose open rows are the point). PARTIAL rows are
// check-rows' jurisdiction and are not repeated here.
func bareRowsRun(argv []string, w io.Writer) error {
	if len(argv) < 1 {
		usage()
		os.Exit(2)
	}

	dirty := 0
	for _, path := range argv {
		tables, err := scanTables(path)
		if err != nil {
			return err
		}

		name := baseName(path)
		for _, t := range tables {
			if t.ledger {
				continue
			}

			for _, r := range t.rows {
				if r.state != "CLEAN" {
					continue
				}

				snippet := r.str
				if len(snippet) > 100 {
					snippet = snippet[:100]
				}

				fmt.Fprintf(w, "%s:%d: BARE row: %s\n", name, r.no, snippet)
				dirty++
			}
		}
	}

	if dirty > 0 {
		return fmt.Errorf("bare-rows: %d bare row(s) across %d file(s) — annotate or ledger-mark before archiving", dirty, len(argv))
	}

	fmt.Fprintf(w, "bare-rows: %d file(s) clean\n", len(argv))

	return nil
}

func cmdBareRows(argv []string) error {
	return bareRowsRun(argv, os.Stdout)
}

// reProseItem matches a bare prose ITEM line: a numbered list entry (`1.`,
// `12)`) or an open checkbox (`- [ ]`), with non-empty text. Struck lines
// (`~~`), routed verdicts (`**→`), inline `done —` records, table rows, and
// anything inside a code fence are not items — the corpus verdict grammar
// annotates in exactly those shapes, so what remains bare is either
// accomplishment narrative or a genuinely unresolved item.
var reProseItem = regexp.MustCompile(`^\s*(?:\d+[.)]\s+|[-*+]\s+\[ \]\s+)\S`)

// proseItemsRun lists bare prose item lines per file — the classification
// scanner behind the archived-corpus prose ledger (plan M3, 2026-11-04).
// A file whose hits are accomplishment narrative gets one ledger line in
// the corpus report; hits that look like genuinely unresolved items are
// annotated (prose/repair) or routed to TODO_LIST. Exit code stays 0: this
// is a measurement pass, not a gate — the tables have check-rows/bare-rows.
func proseItemsRun(argv []string, w io.Writer) error {
	if len(argv) < 1 {
		usage()
		os.Exit(2)
	}

	for _, path := range argv {
		_, lines, err := readLines(path)
		if err != nil {
			return err
		}

		name := baseName(path)
		fenced := false
		count := 0

		for i, line := range lines {
			bare := strings.TrimRight(line, "\n")

			if strings.HasPrefix(strings.TrimSpace(bare), "```") {
				fenced = !fenced

				continue
			}

			if fenced || strings.HasPrefix(strings.TrimLeft(bare, " \t"), "|") {
				continue
			}

			if !reProseItem.MatchString(bare) {
				continue
			}

			stripped := outsideCodeSpansCheck(bare)
			if strings.Contains(stripped, "~~") || strings.Contains(stripped, "**→") ||
				strings.Contains(stripped, "done —") || strings.Contains(stripped, "**Won't implement") ||
				strings.Contains(stripped, "**NOT-DO") || strings.Contains(stripped, "**Superseded") {
				continue
			}

			snippet := bare
			if len(snippet) > 120 {
				snippet = snippet[:120]
			}

			fmt.Fprintf(w, "%s:%d: PROSE item: %s\n", name, i+1, snippet)
			count++
		}

		fmt.Fprintf(w, "%s: %d bare prose item(s)\n", name, count)
	}

	return nil
}

func cmdProseItems(argv []string) error {
	return proseItemsRun(argv, os.Stdout)
}

// normalizeFile repairs the formatter-damage class that made check-rows and
// `dprint`-style formatters fight (2026-10-15 go-aichat discovery): the
// formatter re-aligns a struck table and APPENDS empty cells to some rows,
// so those rows carry more cells than the table's separator and classify
// PARTIAL (an empty trailing cell has no strike). The repair is
// conservative — trailing empty cells beyond the separator's column count
// are dropped; nothing else is touched. Atomic; no-op when clean.
func normalizeFile(path string) error {
	_, lines, err := readLines(path)
	if err != nil {
		return err
	}

	type block struct {
		start int
		rows  []int
	}

	var (
		blocks  []block
		inBlock bool
		changed int
	)

	for i, line := range lines {
		bare := strings.TrimRight(line, "\n")
		if strings.HasPrefix(strings.TrimLeft(bare, " \t"), "|") {
			if !inBlock {
				blocks = append(blocks, block{start: i + 1})
				inBlock = true
			}

			blocks[len(blocks)-1].rows = append(blocks[len(blocks)-1].rows, i)

			continue
		}

		inBlock = false
	}

	for _, b := range blocks {
		cols := -1

		for _, ri := range b.rows {
			if isSeparator(strings.TrimRight(lines[ri], "\n")) {
				cols = len(splitCells(strings.TrimRight(lines[ri], "\n")))

				break
			}
		}

		if cols < 1 {
			continue
		}

		for _, ri := range b.rows {
			bare := strings.TrimRight(lines[ri], "\n")
			if isSeparator(bare) {
				continue
			}

			cs := splitCells(bare)
			if len(cs) <= cols {
				continue
			}

			excess := cs[cols:]
			extraEmpty := true
			for _, c := range excess {
				if strings.TrimSpace(c) != "" {
					extraEmpty = false

					break
				}
			}

			if !extraEmpty {
				continue
			}

			trimmed := cs[:cols]
			out := "| " + strings.Join(trimmed, " | ") + " |"
			lines[ri] = withNewline(out, lines[ri])
			changed++

			fmt.Printf("normalize: %s:%d dropped %d trailing empty cell(s)\n", path, ri+1, len(excess))
		}
	}

	if changed == 0 {
		return nil
	}

	tmp := path + ".normalize-tmp"
	if err := os.WriteFile(tmp, []byte(strings.Join(lines, "")), 0o644); err != nil {
		return err
	}

	if err := os.Rename(tmp, path); err != nil {
		return err
	}

	fmt.Printf("normalize: %s: %d row(s) repaired\n", path, changed)

	return nil
}

// ---------- repair (spec-driven batch annotate) ----------

// repairSpec is one line of a repair spec file:
//
//	<path><TAB><linespec><TAB><kind>[<TAB><value>]
//
// linespec is "18" or "18-27". Kinds share the marker vocabulary (h/v/p/w/n/r
// via markerFor), so the batch pass cannot drift from the single-line
// commands. Ranges annotate every action line inside them; a later spec for
// the same line overrides earlier ones (specific lines override ranges).
// Table rows get per-cell strikes; a malformed "| ~~ |" placeholder first
// cell (the 2026-10-15 go-aichat corpus had them) is dropped, not struck.
// Prose action lines are wrapped whole: ~~line~~ verdict.
//
// The command exists because per-line `rows`/`prose` invocations don't scale
// to a 26-file corpus pass, and hand-rolled session scripts (the
// 2026-10-15 /tmp/docrepair throwaway) don't survive reboot or review.
func cmdRepair(argv []string) error {
	return repairRun(argv, os.Stdout)
}

// repairRun applies a repair spec file. Spec line: path<TAB>lines<TAB>kind[<TAB>value];
// --dry-run inside argv reports without writing. out receives the per-file
// report (self-test passes a buffer).
func repairRun(argv []string, out io.Writer) error {
	dry := false
	assertAligned := false

	var files []string

	for _, a := range argv {
		if a == "--dry-run" {
			dry = true

			continue
		}

		if a == "--assert-aligned" {
			assertAligned = true

			continue
		}

		files = append(files, a)
	}

	if len(files) != 1 {
		return fail("usage: repair [--dry-run] <specfile>")
	}

	raw, err := os.ReadFile(files[0])
	if err != nil {
		return err
	}

	byFile := map[string][]repairSpec{}

	for i, ln := range strings.Split(strings.TrimSpace(string(raw)), "\n") {
		lineNo := i + 1

		if strings.TrimSpace(ln) == "" || strings.HasPrefix(ln, "#") {
			continue
		}

		parts := strings.Split(ln, "\t")
		if len(parts) < 3 {
			return fail("repair: bad spec line %d %q (want path\\tlines\\tkind[\\tvalue])", lineNo, ln)
		}

		spec := repairSpec{path: parts[0], kind: parts[2]}
		if len(parts) > 3 {
			spec.value = parts[3]
		}

		if err := validateRepairSpec(lineNo, spec); err != nil {
			return err
		}

		if strings.Contains(parts[1], "-") {
			if _, err := fmt.Sscanf(parts[1], "%d-%d", &spec.lo, &spec.hi); err != nil {
				return fail("repair: spec line %d: bad linespec %q", lineNo, parts[1])
			}
		} else {
			if _, err := fmt.Sscanf(parts[1], "%d", &spec.lo); err != nil {
				return fail("repair: spec line %d: bad linespec %q", lineNo, parts[1])
			}

			spec.hi = spec.lo
		}

		if spec.lo < 1 || spec.hi < spec.lo {
			return fail("repair: spec line %d: linespec %q out of range", lineNo, parts[1])
		}

		byFile[spec.path] = append(byFile[spec.path], spec)
	}

	names := make([]string, 0, len(byFile))
	for p := range byFile {
		names = append(names, p)
	}

	sort.Strings(names)

	total := 0

	for _, p := range names {
		n, err := repairFile(p, byFile[p], dry, assertAligned)
		if err != nil {
			return err
		}

		total += n

		verb := "annotated"
		if dry {
			verb = "would annotate"
		}

		fmt.Fprintf(out, "repair: %s: %s %d action line(s)\n", p, verb, n)
	}

	return nil
}

type repairSpec struct {
	path   string
	lo, hi int
	kind   string
	value  string
}

// repairKinds is the marker vocabulary a repair spec may name, shared with
// markerFor so the batch pass cannot drift from the single-line commands.
const repairKinds = "hvpwnrs"

// validateRepairSpec checks one spec row before anything is applied: the
// kind must be a single letter of the marker vocabulary, and the raw value
// must satisfy the kind's requirement (h/p/w/n/s render nothing usable from
// an empty column; v and r legitimately allow one). Errors carry the
// spec-file line number so a corpus pass fails at the offending ROW during
// parse — before any target file is touched — instead of full-file and late
// (the 2026-11-20 §f5 shape: a kind of "done" surfaced only when its file
// was already being mutated).
func validateRepairSpec(lineNo int, spec repairSpec) error {
	if len(spec.kind) != 1 || !strings.ContainsRune(repairKinds, rune(spec.kind[0])) {
		return fail("repair: spec line %d: bad kind %q (use h/v/p/w/n/r/s)", lineNo, spec.kind)
	}

	switch spec.kind {
	case "h", "p", "w", "n", "s":
		if strings.TrimSpace(spec.value) == "" {
			return fail("repair: spec line %d: kind %q requires a non-empty value column", lineNo, spec.kind)
		}
	}

	return nil
}

// repairFile applies one file's specs. Returns the number of lines changed
// (or that would change). Atomic per file: write to a temp sibling, rename.
func repairFile(path string, specs []repairSpec, dry, assertAligned bool) (int, error) {
	abs := path

	if !filepath.IsAbs(abs) {
		abs = filepath.Join(cwdOrDot(), path)
	}

	_, lines, err := readLines(abs)
	if err != nil {
		return 0, err
	}

	if assertAligned {
		if err := assertTableAlignment(lines, specs); err != nil {
			return 0, err
		}
	}

	apply := map[int]repairSpec{}
	for _, s := range specs {
		for i := s.lo; i <= s.hi; i++ {
			apply[i] = s
		}
	}

	changed := 0

	for i, l := range lines {
		s, ok := apply[i+1]
		if !ok || !repairActionLine(l) || repairAlreadyDone(l) {
			continue
		}

		verdict, err := markerFor(s.kind, s.value)
		if err != nil {
			return 0, fail("repair %s line %d: %v", path, i+1, err)
		}

		bare := strings.TrimRight(l, "\n")
		strike := s.kind != "r"

		var out string
		if strings.HasPrefix(strings.TrimSpace(bare), "|") {
			out = strikeRepairRow(bare, verdict, strike)
		} else {
			out = repairProse(bare, verdict, strike)
		}

		out = withNewline(out, l)
		if out != l {
			lines[i] = out
			changed++
		}
	}

	if dry || changed == 0 {
		return changed, nil
	}

	out := strings.Join(lines, "")

	tmp := abs + ".repair-tmp"
	if err := os.WriteFile(tmp, []byte(out), 0o644); err != nil {
		return 0, err
	}

	written, writtenLines, err := readLines(tmp)
	if err != nil {
		return 0, err
	}

	// Like-for-like counting: both sides are splitKeepEnds (the raw-content
	// Split(TrimSuffix(...)) variant counts one fewer on files ending in a
	// newline — the 2026-10-15 self-test finding).
	if len(writtenLines) != len(lines) {
		return 0, fail("repair %s: read-back line count mismatch (newline-collapse guard): wrote %d bytes, read back %d", path, len(out), len(written))
	}

	if err := os.Rename(tmp, abs); err != nil {
		return 0, err
	}

	return changed, nil
}

// assertTableAlignment rejects multi-line table ranges that start AFTER a
// table's first data row — the 2026-11-24 auditlog off-by-one signature,
// where every verdict shifted one row and needed surgical correction. The
// boundary is derived from the contiguous |-block containing the spec's
// first line and its separator, the same derivation check-rows uses.
// Single-line specs and prose ranges carry their alignment in the spec
// itself and are not guarded.
func assertTableAlignment(lines []string, specs []repairSpec) error {
	for _, s := range specs {
		if s.hi <= s.lo || s.lo > len(lines) || !strings.HasPrefix(strings.TrimSpace(lines[s.lo-1]), "|") {
			continue
		}

		header := s.lo
		for header > 1 && strings.HasPrefix(strings.TrimSpace(lines[header-2]), "|") {
			header--
		}

		if header >= len(lines) || !isSeparator(strings.TrimSpace(lines[header])) {
			continue
		}

		if first := header + 2; s.lo > first {
			return fail("repair: spec %s lines %d-%d starts mid-table: header is line %d, first data row is line %d — re-derive the range from check-rows output before applying",
				s.path, s.lo, s.hi, header, first)
		}
	}

	return nil
}

func cwdOrDot() string {
	cwd, err := os.Getwd()
	if err != nil {
		return "."
	}

	return cwd
}

// strikeRepairRow per-cell strikes a table row and appends the verdict in
// the first cell. A malformed placeholder first cell ("~~" alone — the
// pre-repair corpus shape) is dropped: striking it would produce the
// "| ~~~~ |" noise check-rows then flags as PARTIAL. With strike=false
// (the routed kind) the verdict is appended and no cell is struck —
// routed rows are INTENTIONALLY unstruck (the house ROUTED grammar).
func strikeRepairRow(line, verdict string, strike bool) string {
	cs := splitCells(line)
	if strings.TrimSpace(cs[0]) == "~~" {
		cs = cs[1:]
	}

	if !strike {
		cs[0] = strings.TrimSpace(cs[0]) + " " + verdict

		return "| " + strings.Join(cs, " | ") + " |"
	}

	for i := range cs {
		cs[i] = "~~" + strings.TrimSpace(cs[i]) + "~~"
	}

	cs[0] = cs[0] + " " + verdict

	return "| " + strings.Join(cs, " | ") + " |"
}

// repairProse wraps a whole prose line: ~~line~~ verdict. With strike=false
// (routed) the verdict is appended, nothing is struck.
func repairProse(line, verdict string, strike bool) string {
	if !strike {
		return strings.TrimRight(line, " ") + " " + verdict
	}

	return "~~" + strings.TrimRight(line, " ") + "~~ " + verdict
}

// repairActionLine decides which lines a repair spec may touch: table data
// rows (never the header or separator) and numbered/bulleted list items.
// Header-shape first cells (#, ID, B#, Item, Task) are never action lines.
func repairActionLine(l string) bool {
	t := strings.TrimSpace(l)
	if t == "" {
		return false
	}

	if strings.HasPrefix(t, "|") {
		if isSeparator(t) {
			return false
		}

		first := strings.Trim(strings.TrimPrefix(strings.TrimSpace(splitCells(t)[0]), "~~"), "~~")
		first = strings.TrimSpace(first)

		switch first {
		case "#", "ID", "B#", "T#", "Item", "Task", "ID  ", "Task  ":
			return false
		}

		return true
	}

	return reNumItem.MatchString(l)
}

// repairAlreadyDone skips lines the pass must not re-annotate. It defers
// to the house alreadyAnnotated guard (~~ or **→ outside code spans) —
// EXCEPT for the malformed "| ~~ |" placeholder row, whose only tildes are
// the placeholder itself and which the pass exists to strike (the
// 2026-10-15 corpus shape). Without the exception the pass would skip its
// own target; without the deferral a second pass double-strikes (the
// self-test caught exactly that).
func repairAlreadyDone(l string) bool {
	t := strings.TrimSpace(l)
	if strings.HasPrefix(t, "|") && strings.TrimSpace(splitCells(t)[0]) == "~~" {
		return false
	}

	return alreadyAnnotated(l)
}

// ---------- unwrap (formatter-damage repair) ----------

// cmdUnwrap repairs struck table rows that a formatter re-wrapped: the
// verdict text spilled from the first cell into following cells, so
// check-rows classifies the row PARTIAL (unstruck fragment cells). For
// each flagged line, rebuild: cell 1 carries "~~N~~ <verdict...>";
// subsequent cells that do NOT start with ~~ are wrap fragments of the
// verdict; the first ~~-starting cell begins the struck content cells
// (kept as-is); empty cells are dropped.
//
// Args are path:lines pairs, lines comma-separated: report.md:14,15 other.md:3
func cmdUnwrap(argv []string) error {
	return unwrapRun(argv, os.Stdout)
}

// unwrapRun repairs formatter-wrapped struck rows; out receives the
// per-file report (self-test passes a buffer).
func unwrapRun(argv []string, out io.Writer) error {
	dry := false

	var targets []string

	for _, a := range argv {
		if a == "--dry-run" {
			dry = true

			continue
		}

		targets = append(targets, a)
	}

	if len(targets) == 0 {
		return fail("usage: unwrap [--dry-run] <file>:<lines>... (lines comma-separated)")
	}

	for _, arg := range targets {
		i := strings.LastIndex(arg, ":")

		path := arg
		lineList := ""

		if i >= 0 {
			path, lineList = arg[:i], arg[i+1:]
		}

		var lns []int

		for _, n := range strings.Split(lineList, ",") {
			v, err := strconv.Atoi(strings.TrimSpace(n))
			if err != nil {
				return fail("unwrap: bad line %q in %q", n, arg)
			}

			lns = append(lns, v)
		}

		n, err := unwrapFile(path, lns, dry)
		if err != nil {
			return err
		}

		verb := "rebuilt"
		if dry {
			verb = "would rebuild"
		}

		fmt.Fprintf(out, "unwrap: %s: %s %d row(s)\n", path, verb, n)
	}

	return nil
}

func unwrapFile(path string, lns []int, dry bool) (int, error) {
	_, lines, err := readLines(path)
	if err != nil {
		return 0, err
	}

	rebuilt := 0

	for _, ln := range lns {
		if ln < 1 || ln > len(lines) {
			return 0, fail("unwrap %s: line %d out of range (file has %d lines)", path, ln, len(lines))
		}

		out, ok := unwrapRow(strings.TrimRight(lines[ln-1], "\n"))
		if !ok {
			fmt.Printf("unwrap: %s:%d: not a wrapped struck row, skip\n", path, ln)

			continue
		}

		lines[ln-1] = withNewline(out, lines[ln-1])
		rebuilt++
	}

	if dry || rebuilt == 0 {
		return rebuilt, nil
	}

	tmp := path + ".unwrap-tmp"
	if err := os.WriteFile(tmp, []byte(strings.Join(lines, "")), 0o644); err != nil {
		return 0, err
	}

	if err := os.Rename(tmp, path); err != nil {
		return 0, err
	}

	return rebuilt, nil
}

// unwrapRow rebuilds one wrapped struck row; ok=false when the line is not
// a table row or cell 1 carries no strike to rebuild around.
func unwrapRow(line string) (string, bool) {
	t := strings.TrimSpace(line)
	if !strings.HasPrefix(t, "|") {
		return "", false
	}

	cs := splitCells(t)
	c1 := cs[0]

	end := strings.Index(c1[2:], "~~")
	if !strings.HasPrefix(c1, "~~") || end < 0 {
		return "", false
	}

	rowid := c1[:end+4]

	verdict := strings.TrimSpace(c1[end+4:])

	var content []string

	for _, c := range cs[1:] {
		switch {
		case c == "" || strings.Trim(c, " ") == "" || c == "~~~~":
			continue
		case strings.HasPrefix(c, "~~"):
			content = append(content, c)
		default:
			verdict = strings.TrimSpace(verdict + " " + c)
		}
	}

	nb := "| " + rowid + " " + verdict + " "
	for _, c := range content {
		nb += "| " + c + " "
	}

	return nb + "|", true
}

// ---------- self-test (ports of annotate-rows_test.py + annotate-prose_test.py) ----------

// ---------- repair-mangle: mechanical strike-mangle repair ----------
//
// Damage class (2026-10-15 corpus: a dprint format pass over
// docs/{status,planning,reviews} mangled 7 archived files): struck table
// rows came out with doubled strikes, lone tildes, and collapsed cells.
// Shapes and rules:
//
//	quad around text   ~~done~~~~x~~~~ ok    → ~~done~~x~~ ok (paired quads
//	                   lose one pair per match)
//	glued quads        x~~~~y                → x~~ ~~y (single space inserted)
//	lone strike cell   | ~~ |                → | ~~ ~~ | (the formatter-stable form)
//	empty struck cell  | ~~x~~ ||            → | ~~x~~ | ~~ ~~ |
//	lone quad cell     | ~~~~ |              → | ~~ ~~ | (a struck EMPTY cell the
//	                   formatter collapsed — 2026-10-15 corpus: the T7/T9 rows of
//	                   the chatstore plan; a cell that was empty cannot have lost
//	                   content, so the repair is safe)
//	boundary quad      gosec ~~~~ |          → NOT repaired: the tildes swallowed
//	                   cell content (the 21:00 pass recovered `+ ` by hand from
//	                   context a tool does not have) — reported, exit 1.
//
// Only table rows containing ~~ are touched; header separators never carry
// ~~ and are structurally excluded. Writes are atomic (tmp + rename).

var (
	quadAroundText = regexp.MustCompile(`~~~~([^~|]+?)~~~~`)
	cellBoundary   = regexp.MustCompile(`~~~~[ \t]*\||\|[ \t]*~~~~`)
	loneStrikeCell = regexp.MustCompile(`(\|)[ \t]*~~[ \t]*(\|)`)
	emptyStruckCel = regexp.MustCompile(`(\|)[ \t]*(\|)`)
	gluedQuads     = regexp.MustCompile(`~~~~`)
	loneQuadCell   = regexp.MustCompile(`(\|)[ \t]*~~~~[ \t]*(\|)`)
)

// repairMangleLine returns the repaired line, whether it changed, and
// whether it carries a content-loss mangle (boundary quad) that only a
// human can repair.
func repairMangleLine(line string) (string, bool, bool) {
	t := strings.TrimSpace(line)
	if !strings.HasPrefix(t, "|") || !strings.Contains(t, "~~") {
		return line, false, false
	}

	// A cell containing ONLY the quad is a collapsed empty struck cell —
	// repair it first so it cannot read as a boundary quad below.
	out := loneQuadCell.ReplaceAllString(t, "$1 ~~ ~~ $2")

	if cellBoundary.MatchString(out) {
		return line, false, true
	}

	out = quadAroundText.ReplaceAllString(out, "~~$1~~")
	out = gluedQuads.ReplaceAllString(out, "~~ ~~")
	out = loneStrikeCell.ReplaceAllString(out, "$1 ~~ ~~ $2")
	out = emptyStruckCel.ReplaceAllString(out, "$1 ~~ ~~ $2")

	return out, out != t, false
}

func cmdRepairMangle(argv []string) error {
	return repairMangleRun(argv, os.Stdout)
}

func repairMangleRun(argv []string, out io.Writer) error {
	dry := false

	var targets []string

	for _, a := range argv {
		if a == "--dry-run" {
			dry = true

			continue
		}

		targets = append(targets, a)
	}

	if len(targets) == 0 {
		return fail("usage: repair-mangle [--dry-run] <file>...")
	}

	totalManual := 0

	for _, path := range targets {
		repaired, manual, err := repairMangleFile(path, dry)
		if err != nil {
			return err
		}

		totalManual += manual

		verb := "repaired"
		if dry {
			verb = "would repair"
		}

		fmt.Fprintf(out, "repair-mangle: %s: %s %d row(s), %d manual finding(s)\n", path, verb, repaired, manual)
	}

	if totalManual > 0 {
		return fail("repair-mangle: %d content-loss mangle(s) (tilde quad at a cell boundary) need hand repair — the swallowed text is not recoverable mechanically", totalManual)
	}

	return nil
}

// repairMangleFile applies repairMangleLine to every line; writes are
// atomic and skipped entirely under dry-run.
func repairMangleFile(path string, dry bool) (int, int, error) {
	_, lines, err := readLines(path)
	if err != nil {
		return 0, 0, err
	}

	repaired := 0
	manual := 0

	for i, ln := range lines {
		fixed, changed, needsHand := repairMangleLine(strings.TrimRight(ln, "\n"))
		if needsHand {
			manual++
			fmt.Printf("repair-mangle: %s:%d: content-loss mangle (boundary quad) — hand repair required\n", path, i+1)

			continue
		}

		if !changed {
			continue
		}

		lines[i] = withNewline(fixed, ln)
		repaired++
	}

	if dry || repaired == 0 {
		return repaired, manual, nil
	}

	tmp := path + ".repair-mangle-tmp"
	if err := os.WriteFile(tmp, []byte(strings.Join(lines, "")), 0o644); err != nil {
		return 0, 0, err
	}

	if err := os.Rename(tmp, path); err != nil {
		return 0, 0, err
	}

	return repaired, manual, nil
}

// ---------- repair-partial: strike the bare cells of partially-struck rows ----------

func cmdRepairPartial(argv []string) error {
	return repairPartialRun(argv, os.Stdout)
}

func repairPartialRun(argv []string, out io.Writer) error {
	dry := false

	var targets []string

	for _, a := range argv {
		if a == "--dry-run" {
			dry = true

			continue
		}

		targets = append(targets, a)
	}

	if len(targets) == 0 {
		return fail("usage: repair-partial [--dry-run] <file>...")
	}

	total := 0

	for _, path := range targets {
		repaired, err := repairPartialFile(path, dry)
		if err != nil {
			return err
		}

		total += repaired

		verb := "repaired"
		if dry {
			verb = "would repair"
		}

		fmt.Fprintf(out, "repair-partial: %s: %s %d row(s)\n", path, verb, repaired)
	}

	return nil
}

// repairPartialRow wraps every bare cell of a PARTIAL table row (some cells
// struck, some not — the pre-canon cell-strike debt) in ~~...~~ so
// classifyRow sees STRUCK. Cells already carrying a strike — and their
// embedded verdicts — are untouched; empty cells get the canonical
// formatter-stable `~~ ~~` form. CLEAN/STRUCK/ROUTED rows and non-table
// lines are returned unchanged, so re-runs are no-ops.
func repairPartialRow(line string) (string, bool) {
	t := strings.TrimSpace(line)
	if !strings.HasPrefix(t, "|") || isSeparator(t) {
		return line, false
	}

	if classifyRow(line) != "PARTIAL" {
		return line, false
	}

	cs := splitCells(line)
	changed := false

	for i, c := range cs {
		if strings.Contains(outsideCodeSpansCheck(c), "~~") {
			continue
		}

		trimmed := strings.TrimSpace(c)
		if trimmed == "" {
			cs[i] = "~~ ~~"
		} else {
			cs[i] = "~~" + trimmed + "~~"
		}

		changed = true
	}

	if !changed {
		return line, false
	}

	return "| " + strings.Join(cs, " | ") + " |", true
}

// repairPartialFile applies repairPartialRow to every line; writes are
// atomic and skipped entirely under dry-run.
func repairPartialFile(path string, dry bool) (int, error) {
	_, lines, err := readLines(path)
	if err != nil {
		return 0, err
	}

	repaired := 0

	for i, ln := range lines {
		fixed, changed := repairPartialRow(strings.TrimRight(ln, "\n"))
		if !changed {
			continue
		}

		lines[i] = withNewline(fixed, ln)
		repaired++
	}

	if dry || repaired == 0 {
		return repaired, nil
	}

	tmp := path + ".repair-partial-tmp"
	if err := os.WriteFile(tmp, []byte(strings.Join(lines, "")), 0o644); err != nil {
		return 0, err
	}

	if err := os.Rename(tmp, path); err != nil {
		return 0, err
	}

	return repaired, nil
}

// ---------- remove-row (close one TODO row by id) ----------

// removeRowRun deletes exactly one table row from <repo>/TODO_LIST.md: the
// row whose first cell equals the id. Row location rides the scanTables
// scanner check-rows and bare-rows already share (one table grammar; no
// second parser to drift), so a padded or escaped-pipe row is split by the
// same splitCells rules the gates use. The write re-joins the splitKeepEnds
// lines minus the one entry — every other byte, padding included, is
// untouched — through repairFile's tmp + read-back path. The removed row is
// printed on errOut; the summary note goes to out. Refusals (missing file,
// unknown id, id matching more than one row) return an error and write
// nothing: closing a TODO row by hand with sed against a padded table is
// the edit class that broke rows into five cells instead of six
// (2026-12-03/04), and TODO_LIST.md itself pins the ritual ("a finished row
// is removed and logged in CHANGELOG.md, never kept").
func removeRowRun(argv []string, out, errOut io.Writer) error {
	repo := ""
	id := ""
	dry := false

	for i := 0; i < len(argv); i++ {
		switch argv[i] {
		case "-repo", "--repo":
			if i+1 >= len(argv) {
				return fail("remove-row: -repo needs a repository directory argument")
			}

			i++
			repo = argv[i]
		case "-id", "--id":
			if i+1 >= len(argv) {
				return fail("remove-row: -id needs a row-id argument")
			}

			i++
			id = argv[i]
		case "--dry-run":
			dry = true
		default:
			return fail("remove-row: unknown argument %q", argv[i])
		}
	}

	if repo == "" || id == "" {
		return fail("usage: remove-row -repo <dir> -id <row-id> [--dry-run]")
	}

	path := filepath.Join(repo, "TODO_LIST.md")

	tables, err := scanTables(path)
	if err != nil {
		return err
	}

	var hits []scanRow
	for _, t := range tables {
		for _, r := range t.rows {
			if cells := splitCells(r.str); len(cells) > 0 && cells[0] == id {
				hits = append(hits, r)
			}
		}
	}

	if len(hits) == 0 {
		return fail("remove-row: %s: row id %q not found in any table", path, id)
	}

	if len(hits) > 1 {
		at := make([]string, 0, len(hits))
		for _, h := range hits {
			at = append(at, strconv.Itoa(h.no))
		}

		return fail("remove-row: %s: row id %q matches %d rows (lines %s), refusing — ids must be unique",
			path, id, len(hits), strings.Join(at, ", "))
	}

	hit := hits[0]

	if dry {
		fmt.Fprintf(out, "remove-row: %s: DRY would remove line %d: %s\n", path, hit.no, hit.str)

		return nil
	}

	// scanTables read the file once; re-read and re-check the hit line so a
	// file that changed between the two reads fails loudly instead of
	// deleting whatever now sits at that line number.
	_, lines, err := readLines(path)
	if err != nil {
		return err
	}

	if hit.no < 1 || hit.no > len(lines) || splitCells(strings.TrimRight(lines[hit.no-1], "\n"))[0] != id {
		return fail("remove-row: %s: row %s moved between scan and read (line %d no longer matches), refusing",
			path, id, hit.no)
	}

	removed := strings.TrimRight(lines[hit.no-1], "\n")
	next := strings.Join(append(append([]string{}, lines[:hit.no-1]...), lines[hit.no:]...), "")

	tmp := path + ".remove-row-tmp"
	if err := os.WriteFile(tmp, []byte(next), 0o644); err != nil {
		return err
	}

	_, writtenLines, err := readLines(tmp)
	if err != nil {
		return err
	}

	// Read-back guard (repairFile's newline-collapse shape): what comes off
	// disk must be exactly the original minus the removed line, or the
	// target stays untouched.
	if strings.Join(writtenLines, "") != next {
		return fail("remove-row: %s: read-back mismatch (newline-collapse guard); %s left untouched", tmp, path)
	}

	if err := os.Rename(tmp, path); err != nil {
		return err
	}

	fmt.Fprintln(errOut, removed)
	fmt.Fprintf(out, "remove-row: %s: removed row %s (line %d)\n", path, id, hit.no)

	return nil
}

func cmdRemoveRow(argv []string) error {
	return removeRowRun(argv, os.Stdout, os.Stderr)
}

func selfTest() error {
	failures := []string{}
	check := func(name string, got, want any) {
		if got != want {
			failures = append(failures, fmt.Sprintf("%s: got %q, want %q", name, got, want))
		}
	}
	mustMarker := func(kind, value string) string {
		m, err := markerFor(kind, value)
		if err != nil {
			failures = append(failures, fmt.Sprintf("marker(%s,%q): unexpected error %v", kind, value, err))
		}
		return m
	}

	// outside-code-span stripping (rows variant)
	check("code-span tildes stripped",
		outsideCodeSpansRows("| x | skip guard when `~~...~~` occurs |"),
		"| x | skip guard when  occurs |")
	check("plain text kept", outsideCodeSpansRows("a ~~b~~ c"), "a ~~b~~ c")
	check("doubled-backtick span stripped", outsideCodeSpansRows("x ``a`b`` y"), "x  y")

	// already_annotated: quoted marker syntax must not trip; real markers must
	check("code-span tildes are not annotation",
		alreadyAnnotated("| F12.1 | skip already-annotated guard when `~~` occurs in code spans | High |"), false)
	check("struck row trips", alreadyAnnotated("| M1 | ~~task~~ done at `abc` |"), true)
	check("clean row passes", alreadyAnnotated("| M1 | task | High |"), false)
	check("routed row trips", alreadyAnnotated("| M1 | task **→ open — owner lane** | High |"), true)
	check("prose arrow passes", alreadyAnnotated("| M19 | rewrite `x` → new `--flag` arg | High |"), false)

	// repair-mangle: the 2026-10-15 corpus damage shapes (synthetic
	// fixtures; the real corpus is repaired and stays repaired)
	mangle := func(in string) (string, bool, bool) { return repairMangleLine(in) }
	got, changed, manual := mangle("| ~~done~~~~x~~~~ ok |")
	check("mangle paired quads", got, "| ~~done~~x~~ ok |")
	check("mangle paired quads changed", changed, true)
	check("mangle paired quads not manual", manual, false)

	got, _, _ = mangle("| x~~~~y |")
	check("mangle glued quads", got, "| x~~ ~~y |")

	got, _, _ = mangle("| ~~a~~ | ~~ |")
	check("mangle lone strike cell", got, "| ~~a~~ | ~~ ~~ |")

	got, _, _ = mangle("| ~~a~~ || ~~b~~ |")
	check("mangle empty struck cell", got, "| ~~a~~ | ~~ ~~ | ~~b~~ |")

	got, changed, manual = mangle("| ~~T7~~ done — shipped | ~~text~~ | ~~ ~~ | ~~~~ |")
	check("mangle lone quad cell", got, "| ~~T7~~ done — shipped | ~~text~~ | ~~ ~~ | ~~ ~~ |")
	check("mangle lone quad cell changed", changed, true)
	check("mangle lone quad cell not manual", manual, false)

	got, changed, manual = mangle("| ~~T21~~ done — gosec ~~~~ | govulncheck |")
	check("mangle boundary quad untouched", got, "| ~~T21~~ done — gosec ~~~~ | govulncheck |")
	check("mangle boundary quad unchanged", changed, false)
	check("mangle boundary quad is manual", manual, true)

	got, changed, manual = mangle("| a | b |")
	check("mangle clean row untouched", changed, false)

	// repair-partial: strike only the BARE cells of a partially-struck row
	// (the pre-canon cell-strike debt class); struck cells and their verdicts
	// are preserved byte-for-byte, empty cells get the canonical `~~ ~~`.
	partial := func(in string) (string, bool) { return repairPartialRow(in) }
	got, changed = partial("| F62 | ~~Update `Size`~~ done at `094de50` | 5m |")
	check("partial strikes bare cells", got, "| ~~F62~~ | ~~Update `Size`~~ done at `094de50` | ~~5m~~ |")
	check("partial strikes bare cells changed", changed, true)

	got, changed = partial("| F62 | ~~a~~ done | |")
	check("partial empty cell canonical form", got, "| ~~F62~~ | ~~a~~ done | ~~ ~~ |")
	check("partial empty cell changed", changed, true)

	got, changed = partial("| F65 | ~~Add `SizeResult` example~~ **still open — routed to TODO_LIST** |")
	check("partial strikes id cell keeps routed verdict", got, "| ~~F65~~ | ~~Add `SizeResult` example~~ **still open — routed to TODO_LIST** |")
	check("partial id-cell strike changed", changed, true)

	got, changed = partial("| a | b |")
	check("partial clean row untouched", changed, false)

	got, changed = partial("| a | b |")
	check("partial clean row value", got, "| a | b |")

	got, changed = partial("| ~~a~~ | ~~b~~ |")
	check("partial struck row untouched", changed, false)

	got, changed = partial("| a | → routed to ROADMAP |")
	check("partial routed row untouched", changed, false)

	got, changed = partial("not a table")
	check("partial prose untouched", changed, false)

	got, changed = partial("| --- | --- |")
	check("partial separator untouched", changed, false)
	check("mangle clean row not manual", manual, false)

	got, _, manual = mangle("prose with ~~ emphasis and a separator | here")
	check("mangle non-table line untouched", got, "prose with ~~ emphasis and a separator | here")
	check("mangle non-table line not manual", manual, false)

	got, _, _ = mangle("| ~~a~~ | ~~ ~~ |")
	check("mangle canonical form idempotent", got, "| ~~a~~ | ~~ ~~ |")

	// marker vocabulary
	check("v plain", mustMarker("v", "verified live 2026-08-29"), "done — verified live 2026-08-29")
	check("v strips leading done", mustMarker("v", "done — some evidence"), "done — some evidence")
	check("v strips 'done:'", mustMarker("v", "done: x"), "done — x")
	check("v strips 'done '", mustMarker("v", "done at the site"), "done — at the site")
	check("v empty", mustMarker("v", ""), "done")
	check("v bare", mustMarker("v", "done"), "done")
	check("v evidence", mustMarker("v", "live curl check"), "done — live curl check")
	check("h", mustMarker("h", "abc123"), "done at `abc123`")
	check("h single", mustMarker("h", "abc1234"), "done at `abc1234`")
	check("h multi", mustMarker("h", "a1,b2"), "done at `a1`, `b2`")
	check("p explicit date", mustMarker("p", "2026-09-24"), "done (docs-health pass 2026-09-24)")
	check("p UTC default", mustMarker("p", "-"), "done (docs-health pass "+time.Now().UTC().Format("2006-01-02")+")")
	check("w", mustMarker("w", "gated upstream"), "**Won't implement — gated upstream.**")
	check("w user decision", mustMarker("w", "user decision"), "**Won't implement — user decision.**")
	check("w strips pasted wrapper", mustMarker("w", "**Won't implement — gated upstream.**"), "**Won't implement — gated upstream.**")
	check("n strips pasted wrapper", mustMarker("n", "**NOT-DO — duplicate row.**"), "**NOT-DO — duplicate row.**")
	check("s strips pasted wrapper", mustMarker("s", "**Superseded — successor.md.**"), "**Superseded — successor.md.**")
	check("r strips pasted wrapper", mustMarker("r", "**→ routed to ROADMAP**"), "**→ routed to ROADMAP**")
	check("r open", mustMarker("r", "open — owner lane (TODO_LIST row)"), "**→ open — owner lane (TODO_LIST row)**")
	check("r done", mustMarker("r", "done — landed at 4cea337"), "**→ done — landed at 4cea337**")
	check("r strips leading arrow", mustMarker("r", "→ routed to ROADMAP"), "**→ routed to ROADMAP**")
	check("r empty", mustMarker("r", ""), "**→ resolved**")
	check("s pointer", mustMarker("s", "2026-11-01_go-cqrs-lite-deep-dive.html"), "**Superseded — 2026-11-01_go-cqrs-lite-deep-dive.html.**")
	if _, err := markerFor("s", ""); err == nil {
		failures = append(failures, "marker(s, empty): expected error for missing successor pointer")
	}
	if _, err := markerFor("x", "y"); err == nil {
		failures = append(failures, "bad kind: no error raised")
	}

	// row transforms
	got, err := routeRow("| M02 | host check | Critical |", "M02", "**→ done — live**")
	check("route_row err", err, nil)
	check("route_row appends in task cell", got, "| M02 | host check **→ done — live** | Critical |")
	got, err = strikeRow("| 3 | tail | S |", "3", "done at `a1b2c3`")
	check("strike_row err", err, nil)
	check("strike_row still strikes", got, "| ~~3~~ | ~~tail~~ done at `a1b2c3` | ~~S~~ |")

	// An escaped pipe inside a code span is not a cell boundary for the row
	// writers either. Found 2026-12-03 on the census-digest report: a §f row
	// carrying the regex `(language\|patterns\|glossary)` was cut at its
	// first `\|` and the routed verdict landed mid-span.
	pipeRow := "| 3 | probe `a\\|b` today | Medium | S |"
	got, err = routeRow(pipeRow, "3", "**→ T176**")
	check("route_row err (escaped pipe)", err, nil)
	check("route_row keeps an escaped pipe inside the task cell", got,
		"| 3 | probe `a\\|b` today **→ T176** | Medium | S |")
	got, err = strikeRow(pipeRow, "3", "done at `a1b2c3`")
	check("strike_row err (escaped pipe)", err, nil)
	check("strike_row keeps an escaped pipe inside the task cell", got,
		"| ~~3~~ | ~~probe `a\\|b` today~~ done at `a1b2c3` | ~~Medium~~ | ~~S~~ |")

	// prose annotation: end-to-end on a scratch file
	dir, err := os.MkdirTemp("", "annotate-selftest")
	if err != nil {
		return err
	}
	defer os.RemoveAll(dir)
	target := dir + "/sample.md"
	sample := "# Report\n\n## f) Next\n\n1. First item\n   continued line\n   more tail\n2. Second item\n\n3. After a blank line (own item)\n\n## g) Tail\n\n1. Different section, same number\n"
	if err := os.WriteFile(target, []byte(sample), 0o644); err != nil {
		return err
	}
	err = proseRun(target, "## f)", []string{
		"1:h:abc1234",
		"2:w:never wanted",
		"3:r:open — owner lane (TODO_LIST row)",
	}, false, io.Discard)
	check("prose run err", err, nil)
	outBytes, _ := os.ReadFile(target)
	out := string(outBytes)
	check("item 1 span strike opens on the head, closes on the last line",
		strings.Contains(out, "1. ~~First item\n   continued line\n   more tail~~ done at `abc1234`"), true)
	check("item 1 middle line untouched",
		strings.Contains(out, "\n   continued line\n   more tail~~"), true)
	check("item 2 struck (single-line shape kept)", strings.Contains(out, "~~Second item~~ **Won't implement — never wanted.**"), true)
	check("blank line not struck", strings.Contains(out, "\n\n3. After a blank line"), true)
	check("routed item NOT struck",
		strings.Contains(out, "3. After a blank line (own item) **→ open — owner lane (TODO_LIST row)**"), true)
	check("section g untouched", strings.Contains(out, "1. Different section, same number"), true)

	// guards: re-running a struck item and a routed item must fail loudly
	err = proseRun(target, "## f)", []string{"1:v:again"}, false, io.Discard)
	if err == nil {
		failures = append(failures, "already-annotated guard: no error raised")
	}
	err = proseRun(target, "## f)", []string{"3:r:again"}, false, io.Discard)
	if err == nil {
		failures = append(failures, "routed already-annotated guard: no error raised")
	}

	// dry-run writes nothing
	dir2, _ := os.MkdirTemp("", "annotate-selftest-dry")
	defer os.RemoveAll(dir2)
	dry := dir2 + "/dry.md"
	_ = os.WriteFile(dry, []byte(sample), 0o644)
	var buf bytes.Buffer
	if err := proseRun(dry, "## f)", []string{"1:h:deadbee"}, true, &buf); err != nil {
		failures = append(failures, "dry-run: unexpected error "+err.Error())
	}
	dryOut, _ := os.ReadFile(dry)
	check("dry-run wrote nothing", string(dryOut), sample)
	check("dry-run reported", strings.Contains(buf.String(), "would annotate 1 items"), true)

	// bullets (2026-12-31, issues #12/#13): `-`/`*` items resolve by list
	// order per run, `@substring` crosses a restart, and the strike opens
	// on the head and closes on the last line of the item's span.
	bdir, bdErr := os.MkdirTemp("", "annotate-selftest-bullets")
	if bdErr != nil {
		return bdErr
	}
	defer os.RemoveAll(bdir)
	btarget := bdir + "/bullets.md"
	bsample := "# Report\n\n## b) Findings\n\n- First bullet finding\n  wrapped tail one\n  wrapped tail two\n- Second bullet finding\n\n## c) After\n\n- [ ] Checkbox stays open\n* Star bullet single line\n\n## d) Mixed\n\n1. Numbered tail item\n\n- Run A bullet one\n- Run A bullet two\n\n* * *\n\n> - Quoted finding\n>   - Quoted sub-finding\n\n* Run B bullet after blank\n"
	if err := os.WriteFile(btarget, []byte(bsample), 0o644); err != nil {
		return err
	}
	if err := proseRun(btarget, "## b)", []string{"1:v:evidence A", "2:v:evidence B"}, false, io.Discard); err != nil {
		failures = append(failures, "bullet run: unexpected error "+err.Error())
	}
	bOut, _ := os.ReadFile(btarget)
	bout := string(bOut)
	check("bullet 1 span strike", strings.Contains(bout,
		"- ~~First bullet finding\n  wrapped tail one\n  wrapped tail two~~ done — evidence A"), true)
	check("bullet 1 middle untouched", strings.Contains(bout,
		"\n  wrapped tail one\n  wrapped tail two~~"), true)
	check("bullet 2 single-line strike", strings.Contains(bout,
		"- ~~Second bullet finding~~ done — evidence B"), true)
	if err := proseRun(btarget, "## c)", []string{"1:v:starred"}, false, io.Discard); err != nil {
		failures = append(failures, "checkbox run: unexpected error "+err.Error())
	}
	bOut, _ = os.ReadFile(btarget)
	bout = string(bOut)
	check("checkbox untouched by bullet keys", strings.Contains(bout, "- [ ] Checkbox stays open"), true)
	check("star bullet struck after a checkbox", strings.Contains(bout,
		"* ~~Star bullet single line~~ done — starred"), true)
	err = proseRun(btarget, "## d)", []string{"1:v:x"}, false, io.Discard)
	if err == nil {
		failures = append(failures, "mixed-section bare key: no conflict error raised")
	}
	err = proseRun(btarget, "## d)", []string{"2:v:x"}, false, io.Discard)
	if err == nil {
		failures = append(failures, "restart bare key: no ambiguity error raised")
	}
	if err := proseRun(btarget, "## d)", []string{"1@Run B:v:x"}, false, io.Discard); err != nil {
		failures = append(failures, "@ restart crossing: unexpected error "+err.Error())
	}
	if err := proseRun(btarget, "## d)", []string{"2@Quoted:v:x"}, false, io.Discard); err != nil {
		failures = append(failures, "quoted sub: unexpected error "+err.Error())
	}
	if err := proseRun(btarget, "## d)", []string{"1@Quoted finding:v:x"}, false, io.Discard); err != nil {
		failures = append(failures, "quoted head: unexpected error "+err.Error())
	}
	if err := proseRun(btarget, "## d)", []string{"1@Numbered:v:x"}, false, io.Discard); err != nil {
		failures = append(failures, "numbered @: unexpected error "+err.Error())
	}
	bOut, _ = os.ReadFile(btarget)
	bout = string(bOut)
	check("@ crosses a list restart", strings.Contains(bout,
		"* ~~Run B bullet after blank~~ done — x"), true)
	check("quoted sub-bullet struck with quote prefix kept", strings.Contains(bout,
		">   - ~~Quoted sub-finding~~ done — x"), true)
	check("quoted bullet struck", strings.Contains(bout,
		"> - ~~Quoted finding~~ done — x"), true)
	check("@ keeps the numbered path", strings.Contains(bout,
		"1. ~~Numbered tail item~~ done — x"), true)
	check("thematic break never a bullet", strings.Contains(bout, "\n* * *\n"), true)
	check("run A bullets stay bare", !strings.Contains(bout, "~~Run A"), true)
	err = proseRun(btarget, "## b)", []string{"1:v:again"}, false, io.Discard)
	if err == nil {
		failures = append(failures, "bullet re-annotate guard: no error raised")
	}

	// check-rows conventions (2026-10-14 fixes, both found on the
	// go-credentials-store archived set): escaped pipes stay INSIDE one
	// cell, and a routed row counts as resolved in a struck table.
	check("escaped pipe keeps one cell",
		len(splitCells("| x | example: `\\| - \\| --- \\|` inline |")), 2)
	check("plain separator still detected", isSeparator("| --- | --- |"), true)
	check("routed row is ROUTED", classifyRow("| ~~2~~ | **→ routed** to TODO | `x.md` |"), "ROUTED")
	check("plain routed arrow is ROUTED", classifyRow("| 3 | item — → routed | `x.md` |"), "ROUTED")
	check("open row stays CLEAN", classifyRow("| 4 | still open | `x.md` |"), "CLEAN")
	check("partial row stays PARTIAL", classifyRow("| 5 | ~~half~~ rest open | `x.md` |"), "PARTIAL")
	check("single-dash separator recognized", isSeparator("| - | --- | :---: |"), true)
	check("multi-dash separator recognized", isSeparator("| --- | --- |"), true)
	check("data row not separator", isSeparator("| 1 | x |"), false)

	// ----- check-rows ledger exemption (2026-10-15): a
	// <!-- check-rows:ledger --> line above a table exempts exactly that
	// table — blank lines between marker and table are allowed, and the
	// exemption never leaks to a following table. -----
	ledDir, mkErr := os.MkdirTemp("", "annotate-ledger")
	if mkErr != nil {
		return mkErr
	}
	defer os.RemoveAll(ledDir)

	ledFile := ledDir + "/ledger.md"
	ledSample := "# R\n\n" +
		"<!-- check-rows:ledger -->\n\n" +
		"| ID | Verdict |\n| --- | --- |\n" +
		"| ~~1~~ | ~~resolved~~ |\n| 2 | open ledger row |\n\n" +
		"| ID | Verdict |\n| --- | --- |\n" +
		"| ~~3~~ | ~~resolved~~ |\n| 4 | open in a plain table |\n"
	if err := os.WriteFile(ledFile, []byte(ledSample), 0o644); err != nil {
		return err
	}

	ledCode, ledErr := checkFile(ledFile, false)
	if ledErr != nil {
		return ledErr
	}
	check("ledger table exempt, following mixed table still flagged", ledCode, 1)

	ledOnly := ledDir + "/ledger-only.md"
	ledOnlySample := "<!-- check-rows:ledger -->\n\n" +
		"| ID | Verdict |\n| --- | --- |\n" +
		"| ~~1~~ | ~~resolved~~ |\n| 2 | open ledger row |\n"
	if err := os.WriteFile(ledOnly, []byte(ledOnlySample), 0o644); err != nil {
		return err
	}

	ledOnlyCode, ledOnlyErr := checkFile(ledOnly, false)
	if ledOnlyErr != nil {
		return ledOnlyErr
	}
	check("sole ledger-marked table passes", ledOnlyCode, 0)

	// ----- check-rows --strict: a table with NOT ONE struck or routed row
	// is UNTOUCHED (never inventoried) under --strict; default mode keeps
	// passing it (bare rows in struck tables are OPEN by design), and a
	// ledger-marked untouched table is exempt even under --strict. -----
	untouchedFile := ledDir + "/untouched.md"
	untouchedSample := "| ID | Task |\n| --- | --- |\n| 1 | open item one |\n| 2 | open item two |\n"
	if err := os.WriteFile(untouchedFile, []byte(untouchedSample), 0o644); err != nil {
		return err
	}

	untouchedDefault, untouchedDefaultErr := checkFile(untouchedFile, false)
	if untouchedDefaultErr != nil {
		return untouchedDefaultErr
	}
	check("untouched table passes in default mode", untouchedDefault, 0)

	untouchedStrict, untouchedStrictErr := checkFile(untouchedFile, true)
	if untouchedStrictErr != nil {
		return untouchedStrictErr
	}
	check("untouched table flagged under --strict", untouchedStrict, 1)

	struckFile := ledDir + "/struck.md"
	struckSample := "| ID | Task |\n| --- | --- |\n| ~~1~~ | ~~done~~ |\n"
	if err := os.WriteFile(struckFile, []byte(struckSample), 0o644); err != nil {
		return err
	}

	struckStrict, struckStrictErr := checkFile(struckFile, true)
	if struckStrictErr != nil {
		return struckStrictErr
	}
	check("struck table passes under --strict", struckStrict, 0)

	ledUntouchedFile := ledDir + "/ledger-untouched.md"
	ledUntouchedSample := "<!-- check-rows:ledger -->\n\n| ID | Note |\n| --- | --- |\n| 1 | narrative open row |\n"
	if err := os.WriteFile(ledUntouchedFile, []byte(ledUntouchedSample), 0o644); err != nil {
		return err
	}

	ledUntouchedStrict, ledUntouchedStrictErr := checkFile(ledUntouchedFile, true)
	if ledUntouchedStrictErr != nil {
		return ledUntouchedStrictErr
	}
	check("ledger table exempt from --strict", ledUntouchedStrict, 0)

	// ----- bare-rows: the row-level moved-file gate. Bare (CLEAN) rows
	// outside ledger tables are listed with line numbers; struck files and
	// ledger tables come back clean. -----
	var bbuf bytes.Buffer
	bareErr := bareRowsRun([]string{untouchedFile, struckFile, ledUntouchedFile}, &bbuf)
	if bareErr == nil {
		failures = append(failures, "bare-rows: expected error for bare rows in untouched.md")
	} else {
		check("bare-rows names untouched.md", strings.Contains(bareErr.Error(), "2 bare row(s)"), true)
	}
	check("bare-rows lists line 3", strings.Contains(bbuf.String(), "untouched.md:3: BARE row:"), true)
	check("bare-rows lists line 4", strings.Contains(bbuf.String(), "untouched.md:4: BARE row:"), true)
	check("bare-rows skips struck file", strings.Contains(bbuf.String(), "struck.md:"), false)
	check("bare-rows skips ledger table", strings.Contains(bbuf.String(), "ledger-untouched.md:"), false)

	var cbuf bytes.Buffer
	if cleanErr := bareRowsRun([]string{struckFile}, &cbuf); cleanErr != nil {
		failures = append(failures, "bare-rows: struck file reported dirty: "+cleanErr.Error())
	}
	check("bare-rows clean summary", strings.Contains(cbuf.String(), "1 file(s) clean"), true)

	// ----- prose-items: the narrative-vs-item classification scanner.
	// Bare numbered/checkbox lines are listed; struck, routed, inline-done,
	// table, and code-fenced lines are not. -----
	piFile := ledDir + "/prose.md"
	piSample := "1. bare item one\n" +
		"2. ~~struck item~~ done at `abc`\n" +
		"3. routed item **→ open — owner lane**\n" +
		"- [ ] bare checkbox\n" +
		"- [x] ~~done checkbox~~\n" +
		"| 5 | table row not prose | x |\n" +
		"```go\n1. fenced not prose\n```\n" +
		"4. done — inline evidence record\n"
	if err := os.WriteFile(piFile, []byte(piSample), 0o644); err != nil {
		return err
	}

	var pbuf bytes.Buffer
	if piErr := proseItemsRun([]string{piFile}, &pbuf); piErr != nil {
		failures = append(failures, "prose-items: unexpected error "+piErr.Error())
	}
	check("prose-items lists bare item", strings.Contains(pbuf.String(), "prose.md:1: PROSE item: 1. bare item one"), true)
	check("prose-items lists bare checkbox", strings.Contains(pbuf.String(), "prose.md:4: PROSE item: - [ ] bare checkbox"), true)
	check("prose-items skips struck", strings.Contains(pbuf.String(), ":2: PROSE"), false)
	check("prose-items skips routed", strings.Contains(pbuf.String(), ":3: PROSE"), false)
	check("prose-items skips done checkbox", strings.Contains(pbuf.String(), ":5: PROSE"), false)
	check("prose-items skips table row", strings.Contains(pbuf.String(), ":6: PROSE"), false)
	check("prose-items skips fenced", strings.Contains(pbuf.String(), ":8: PROSE"), false)
	check("prose-items skips inline-done", strings.Contains(pbuf.String(), ":9: PROSE"), false)
	check("prose-items per-file count", strings.Contains(pbuf.String(), "prose.md: 2 bare prose item(s)"), true)

	// ----- repair: spec-driven batch pass (2026-10-15 corpus class) -----
	repairDir, err := os.MkdirTemp("", "annotate-repair")
	if err != nil {
		return err
	}
	defer os.RemoveAll(repairDir)

	rTarget := repairDir + "/report.md"
	rSample := "# Report\n\n## f) Next\n\n| ID | Task | Prio |\n| --- | --- | --- |\n| F1 | ship the thing | High |\n| ~~ | malformed placeholder | Low |\n\n1. prose item one\n2. prose item two\n"
	if err := os.WriteFile(rTarget, []byte(rSample), 0o644); err != nil {
		return err
	}

	specFile := repairDir + "/specs.tsv"
	specContent := strings.Join([]string{
		"# path\tlines\tkind\tvalue",
		rTarget + "\t7-7\th\tabc1234",
		rTarget + "\t8-8\tn\tnever wanted",
		rTarget + "\t10-10\tr\towner lane",
		rTarget + "\t11-11\tv\tshipped",
	}, "\n")
	if err := os.WriteFile(specFile, []byte(specContent), 0o644); err != nil {
		return err
	}

	var rbuf bytes.Buffer
	if err := repairRun([]string{specFile, "--dry-run"}, &rbuf); err != nil {
		failures = append(failures, "repair dry-run: unexpected error "+err.Error())
	}

	rDry, _ := os.ReadFile(rTarget)
	check("repair dry-run wrote nothing", string(rDry), rSample)

	if err := repairRun([]string{specFile}, io.Discard); err != nil {
		failures = append(failures, "repair run: unexpected error "+err.Error())
	}

	rOut, _ := os.ReadFile(rTarget)
	rOutS := string(rOut)
	check("repair struck table row", strings.Contains(rOutS, "| ~~F1~~ done at `abc1234` | ~~ship the thing~~ | ~~High~~ |"), true)
	check("repair dropped placeholder cell", strings.Contains(rOutS, "| ~~malformed placeholder~~ **NOT-DO — never wanted.** | ~~Low~~ |"), true)
	check("repair routed prose unstruck", strings.Contains(rOutS, "1. prose item one **→ owner lane**"), true)
	check("repair struck prose", strings.Contains(rOutS, "~~2. prose item two~~ done — shipped"), true)

	rAgain, _ := os.ReadFile(rTarget)
	if err := repairRun([]string{specFile}, io.Discard); err != nil {
		failures = append(failures, "repair re-run: unexpected error "+err.Error())
	}

	rAfter, _ := os.ReadFile(rTarget)
	check("repair re-run is a no-op (already-done guard)", string(rAfter), string(rAgain))

	// ----- repair: per-row spec validation (the 2026-11-20 §f5 shape) -----
	// A spec whose kind is outside the vocabulary used to fail full-file and
	// late: parsing accepted it, and the error surfaced only when the apply
	// loop reached the file — after earlier files in the same pass had
	// already been mutated. Validation now fires per row at parse time with
	// the spec line number, before any target is touched.
	badTarget := repairDir + "/badkind.md"
	if err := os.WriteFile(badTarget, []byte(rSample), 0o644); err != nil {
		return err
	}

	badSpec := repairDir + "/bad.tsv"
	// The bad kind sits on content line 4 (after the header comment), past a
	// valid row — the failure must name LINE 4, not the file as a whole.
	badContent := strings.Join([]string{
		"# path\tlines\tkind\tvalue",
		badTarget + "\t7-7\th\tabc1234",
		badTarget + "\t8-8\tw\tnever wanted",
		badTarget + "\t10-10\tdone\tshipped",
	}, "\n")
	if err := os.WriteFile(badSpec, []byte(badContent), 0o644); err != nil {
		return err
	}

	badErr := repairRun([]string{badSpec, "--dry-run"}, io.Discard)
	check("repair bad kind errors", badErr != nil, true)
	if badErr != nil {
		check("repair bad kind names the row",
			strings.Contains(badErr.Error(), `spec line 4: bad kind "done"`), true)
	}

	// ----- repair: --assert-aligned (the 2026-11-24 auditlog off-by-one) -----
	// A multi-line table range must start at (or before) the table's first
	// data row; the guard derives the boundary from the contiguous |-block
	// and its separator, so a check-rows-derived off-by-one fails loudly
	// before any line is touched.
	guardTarget := repairDir + "/guard.md"
	if err := os.WriteFile(guardTarget, []byte(rSample), 0o644); err != nil {
		return err
	}

	alignSpec := repairDir + "/align.tsv"
	aligned := strings.Join([]string{
		"# path\tlines\tkind\tvalue",
		guardTarget + "\t7-8\tv\taligned strike",
	}, "\n")
	if err := os.WriteFile(alignSpec, []byte(aligned), 0o644); err != nil {
		return err
	}

	check("guard: aligned range passes",
		repairRun([]string{alignSpec, "--assert-aligned", "--dry-run"}, io.Discard) == nil, true)

	misaligned := strings.Join([]string{
		"# path\tlines\tkind\tvalue",
		guardTarget + "\t8-9\tv\tmid-table strike",
	}, "\n")
	if err := os.WriteFile(alignSpec, []byte(misaligned), 0o644); err != nil {
		return err
	}

	misErr := repairRun([]string{alignSpec, "--assert-aligned", "--dry-run"}, io.Discard)
	check("guard: mid-table range fails", misErr != nil, true)
	if misErr != nil {
		check("guard: names the first data row",
			strings.Contains(misErr.Error(), "first data row is line 7"), true)
	}

	guardAfter, _ := os.ReadFile(guardTarget)
	check("guard: dry-run wrote nothing", string(guardAfter), rSample)

	single := strings.Join([]string{
		"# path\tlines\tkind\tvalue",
		guardTarget + "\t8-8\tv\trow verdict",
	}, "\n")
	if err := os.WriteFile(alignSpec, []byte(single), 0o644); err != nil {
		return err
	}

	check("guard: single-line spec skips the guard",
		repairRun([]string{alignSpec, "--assert-aligned", "--dry-run"}, io.Discard) == nil, true)

	withoutFlag := repairRun([]string{alignSpec}, io.Discard)
	check("guard: without the flag mid-table applies", withoutFlag == nil, true)

	badAfter, _ := os.ReadFile(badTarget)
	check("repair bad spec mutates nothing", string(badAfter), rSample)

	emptyErr := validateRepairSpec(2, repairSpec{path: "x", lo: 1, hi: 1, kind: "w", value: "   "})
	check("repair empty w value rejected", emptyErr != nil &&
		strings.Contains(emptyErr.Error(), `spec line 2: kind "w" requires a non-empty value column`), true)

	check("repair empty v value allowed",
		validateRepairSpec(3, repairSpec{path: "x", lo: 1, hi: 1, kind: "v"}) == nil, true)
	check("repair empty r value allowed",
		validateRepairSpec(3, repairSpec{path: "x", lo: 1, hi: 1, kind: "r"}) == nil, true)
	check("repair multi-letter kind rejected",
		validateRepairSpec(5, repairSpec{path: "x", lo: 1, hi: 1, kind: "hh", value: "a"}) != nil, true)

	// ----- unwrap: formatter-wrapped struck rows -----
	uTarget := repairDir + "/wrapped.md"
	uSample := "| ~~M7~~ | done — evidence spilled | into this cell | ~~task~~ | ~~High~~ |\n"
	if err := os.WriteFile(uTarget, []byte(uSample), 0o644); err != nil {
		return err
	}

	if err := unwrapRun([]string{uTarget + ":1"}, io.Discard); err != nil {
		failures = append(failures, "unwrap run: unexpected error "+err.Error())
	}

	uOut, _ := os.ReadFile(uTarget)
	check("unwrap rebuilt the wrapped row",
		string(uOut), "| ~~M7~~ done — evidence spilled into this cell | ~~task~~ | ~~High~~ |\n")

	// ----- check-rows --normalize: trailing empty cells from formatter alignment -----
	nTarget := repairDir + "/padded.md"
	nSample := "| A | B |\n| --- | --- |\n| ~~x~~ | ~~y~~ | | |\n| ~~keep~~ | ~~me~~ | |\n"
	if err := os.WriteFile(nTarget, []byte(nSample), 0o644); err != nil {
		return err
	}

	if err := normalizeFile(nTarget); err != nil {
		failures = append(failures, "normalize: unexpected error "+err.Error())
	}

	nOut, _ := os.ReadFile(nTarget)
	check("normalize trimmed padded struck rows",
		string(nOut), "| A | B |\n| --- | --- |\n| ~~x~~ | ~~y~~ |\n| ~~keep~~ | ~~me~~ |\n")

	// ----- emit-keys: every emitted key must match back into its own line
	// (the 2026-10-15 07-21 off-by-one lesson, as a regression pin) -----
	kFixture := []string{
		"1. first prose item",
		"",
		"| T3 | table row text | Low |",
		"",
		"- [ ] checkbox item here",
		// The 2026-10-30 go-credentials-store sweep's two silent-skip
		// shapes: a range id and a missing-space id. Both must parse AND
		// round-trip into their exact line.
		"5-7. A range item spanning three numbers",
		"9.Missing space after the dot",
	}
	for i, l := range kFixture {
		key, ok, kerr := emitKeyFor(l)
		if kerr != nil {
			failures = append(failures, fmt.Sprintf("emitKeyFor(%d): unexpected error %v", i+1, kerr))

			continue
		}

		if !ok {
			continue
		}

		tok := key
		substr := key

		if at := strings.Index(key, "@"); at >= 0 {
			tok, substr = key[:at], key[at+1:]
		}

		if !strings.Contains(l, tok) || !strings.Contains(l, substr) {
			failures = append(failures, fmt.Sprintf("emitKeyFor line %d: key %q does not round-trip into %q", i+1, key, l))
		}
	}

	if _, ok, _ := emitKeyFor("plain paragraph line"); ok {
		failures = append(failures, "emitKeyFor: plain paragraph reported ok")
	}

	// A version number must never parse as an item id ("3.5" is not item 3).
	if _, ok, _ := emitKeyFor("3.5 pinned version note"); ok {
		failures = append(failures, "emitKeyFor: version number parsed as an item id")
	}

	// A numeric key inside a range token resolves: "12" must hit "12-14."
	// (the resolve-side range semantics, tokMatchesKey).
	if !tokMatchesKey("12-14", "12") || !tokMatchesKey("12-14", "14") ||
		tokMatchesKey("12-14", "15") || !tokMatchesKey("12-14", "12-14") ||
		tokMatchesKey("7", "7-9") {
		failures = append(failures, "tokMatchesKey: range semantics broken")
	}

	// ----- remove-row: close one TODO row by id. The sed-against-a-padded-
	// table edit class that broke rows (five cells instead of six) on
	// 2026-12-03/04. Pins: middle row out with table and alignment untouched,
	// last row of a table out, unknown id refused, duplicated id refused, and
	// a second-table (Low Impact) row out without touching the same-looking
	// row in the first table. -----
	rrSample := `# TODO_LIST

## a) High Impact

| ID  | Task           | Priority |
| --- | -------------- | -------- |
| T1  | first open row | High     |
| T23 | the middle row | High     |
| T2  | the middle row | High     |
| T3  | the last row   | High     |

## b) Low Impact

| ID  | Task           | Priority |
| --- | -------------- | -------- |
| T29 | the middle row | Low      |
| T4  | a low row      | Low      |
`
	rrDir, err := os.MkdirTemp("", "annotate-remove-row")
	if err != nil {
		return err
	}
	defer os.RemoveAll(rrDir)

	rrTarget := rrDir + "/TODO_LIST.md"
	rrWrite := func(content string) {
		if wErr := os.WriteFile(rrTarget, []byte(content), 0o644); wErr != nil {
			failures = append(failures, "remove-row fixture: "+wErr.Error())
		}
	}

	// middle row: every other byte, padding included, must be identical
	rrWrite(rrSample)
	var rrStdout, rrStderr bytes.Buffer
	if runErr := removeRowRun([]string{"-repo", rrDir, "-id", "T23"}, &rrStdout, &rrStderr); runErr != nil {
		failures = append(failures, "remove-row middle: unexpected error "+runErr.Error())
	}

	rrGot, _ := os.ReadFile(rrTarget)
	check("remove-row middle row out, table+alignment untouched",
		string(rrGot), strings.Replace(rrSample, "| T23 | the middle row | High     |\n", "", 1))
	check("remove-row prints the removed row to stderr",
		strings.Contains(rrStderr.String(), "| T23 | the middle row | High     |"), true)
	check("remove-row notes the removal",
		strings.Contains(rrStdout.String(), "removed row T23"), true)

	// last row of a table: the blank line and the section after it survive
	rrWrite(rrSample)
	rrStdout.Reset()
	rrStderr.Reset()
	if runErr := removeRowRun([]string{"-repo", rrDir, "--id", "T3"}, &rrStdout, &rrStderr); runErr != nil {
		failures = append(failures, "remove-row last: unexpected error "+runErr.Error())
	}

	rrGot, _ = os.ReadFile(rrTarget)
	check("remove-row last row of a table out",
		string(rrGot), strings.Replace(rrSample, "| T3  | the last row   | High     |\n", "", 1))

	// unknown id: refused, nothing written
	rrWrite(rrSample)
	rrStdout.Reset()
	rrStderr.Reset()
	missRun := removeRowRun([]string{"-repo", rrDir, "-id", "T99"}, &rrStdout, &rrStderr)
	check("remove-row unknown id refuses", missRun != nil, true)
	if missRun != nil {
		check("remove-row unknown id names the miss",
			strings.Contains(missRun.Error(), `row id "T99" not found`), true)
	}

	rrGot, _ = os.ReadFile(rrTarget)
	check("remove-row unknown id writes nothing", string(rrGot), rrSample)

	// duplicated id: refused, nothing written (ids must be unique file-wide)
	rrDup := strings.Replace(rrSample,
		"| T29 | the middle row | Low      |\n",
		"| T7  | duplicate one  | Low      |\n| T7  | duplicate two  | Low      |\n", 1)
	rrWrite(rrDup)
	rrStdout.Reset()
	rrStderr.Reset()
	dupRun := removeRowRun([]string{"-repo", rrDir, "-id", "T7"}, &rrStdout, &rrStderr)
	check("remove-row duplicate id refuses", dupRun != nil, true)
	if dupRun != nil {
		check("remove-row duplicate id names both lines",
			strings.Contains(dupRun.Error(), "matches 2 rows"), true)
	}

	rrGot, _ = os.ReadFile(rrTarget)
	check("remove-row duplicate id writes nothing", string(rrGot), rrDup)

	// second table: the Low Impact row goes, the same-looking (same task
	// text) first-table row and everything else stay
	rrWrite(rrSample)
	rrStdout.Reset()
	rrStderr.Reset()
	if runErr := removeRowRun([]string{"-repo", rrDir, "-id", "T29"}, &rrStdout, &rrStderr); runErr != nil {
		failures = append(failures, "remove-row second table: unexpected error "+runErr.Error())
	}

	rrGot, _ = os.ReadFile(rrTarget)
	check("remove-row second-table row out, first table untouched",
		string(rrGot), strings.Replace(rrSample, "| T29 | the middle row | Low      |\n", "", 1))
	check("remove-row keeps the same-looking row elsewhere",
		strings.Contains(string(rrGot), "| T2  | the middle row | High     |"), true)

	// dry-run: reports the row, writes nothing
	rrWrite(rrSample)
	rrStdout.Reset()
	if dryRunErr := removeRowRun([]string{"-repo", rrDir, "-id", "T23", "--dry-run"}, &rrStdout, &rrStderr); dryRunErr != nil {
		failures = append(failures, "remove-row dry-run: unexpected error "+dryRunErr.Error())
	}

	rrGot, _ = os.ReadFile(rrTarget)
	check("remove-row dry-run writes nothing", string(rrGot), rrSample)
	check("remove-row dry-run reports the row", strings.Contains(rrStdout.String(), "would remove"), true)

	// missing TODO_LIST.md: refused with nothing written
	rrEmpty, err := os.MkdirTemp("", "annotate-remove-row-empty")
	if err != nil {
		return err
	}
	defer os.RemoveAll(rrEmpty)

	noFileRun := removeRowRun([]string{"-repo", rrEmpty, "-id", "T1"}, &rrStdout, &rrStderr)
	check("remove-row missing file refuses", noFileRun != nil, true)
	if noFileRun != nil {
		check("remove-row missing file names TODO_LIST.md",
			strings.Contains(noFileRun.Error(), "TODO_LIST.md"), true)
	}

	// status-items strikes a table row cell by cell (2026-12-22). The whole-row
	// span it wrote before took its row out of the tables check-rows scans
	// (the line starts with the span, not with a pipe) and fragmented under a
	// table realignment.
	check("status row: a table row is one", isTableRow("| 3 | Table row three | open |"), true)
	check("status row: a list item is not one", isTableRow("3. Table row three"), false)
	check("status row: struck", strikeStatusRow("| 3 | Table row three | open |", "done — table verdict"),
		"| ~~3~~ done — table verdict | ~~Table row three~~ | ~~open~~ |")
	check("status row: bold key cell", strikeStatusRow("| **C34** | batch (R1-R6) | open |", "DONE — via bold cell"),
		"| ~~**C34**~~ DONE — via bold cell | ~~batch (R1-R6)~~ | ~~open~~ |")
	check("status row: empty verdict", strikeStatusRow("| 3 | tail | S |", ""), "| ~~3~~ | ~~tail~~ | ~~S~~ |")
	check("status row: empty cell in the formatter-stable form", strikeStatusRow("| 3 | tail |  |", "v"),
		"| ~~3~~ v | ~~tail~~ | ~~ ~~ |")
	check("status row: escaped pipe stays in its cell", strikeStatusRow("| 3 | probe `a\\|b` today | Medium |", "v"),
		"| ~~3~~ v | ~~probe `a\\|b` today~~ | ~~Medium~~ |")
	check("status row: check-rows reads a struck row as struck",
		classifyRow(strikeStatusRow("| 3 | Table row three | open |", "done")), "STRUCK")
	check("status row: check-rows reads a re-padded struck row as struck",
		classifyRow("| ~~3~~ done | ~~Table row three~~        | ~~open~~ |"), "STRUCK")
	check("status row: the old whole-row span classifies as partial",
		classifyRow("~~| 3 | Table row three | open |~~ done"), "PARTIAL")

	// …and the table scanner sees the new form where it lost the old one.
	rowDir, err := os.MkdirTemp("", "annotate-selftest-status-rows")
	if err != nil {
		return err
	}

	defer os.RemoveAll(rowDir)

	writeRows := func(name, row string) string {
		path := filepath.Join(rowDir, name)
		body := "| # | Task | Status |\n| --- | --- | --- |\n" + row + "\n| 4 | Table row four | open |\n"
		if err := os.WriteFile(path, []byte(body), 0o644); err != nil {
			failures = append(failures, "status row scratch file: "+err.Error())
		}

		return path
	}

	oldTables, oldErr := scanTables(writeRows("old.md", "~~| 3 | Table row three | open |~~ done"))
	check("status row: scanning the old form (err)", oldErr, nil)
	check("status row: the old whole-row span takes its table out of the scan", len(oldTables), 0)

	newTables, newErr := scanTables(writeRows("new.md", strikeStatusRow("| 3 | Table row three | open |", "done")))
	check("status row: scanning the per-cell form (err)", newErr, nil)
	if len(newTables) != 1 {
		failures = append(failures, fmt.Sprintf("status row: the per-cell form is scanned: got %d tables, want 1", len(newTables)))
	} else {
		if len(newTables[0].rows) != 2 {
			failures = append(failures, fmt.Sprintf("status row: the per-cell form scans two rows: got %d", len(newTables[0].rows)))
		} else {
			check("status row: the struck row's state", newTables[0].rows[0].state, "STRUCK")
			check("status row: the bare row's state", newTables[0].rows[1].state, "CLEAN")
		}
	}

	// resolve: a key that matches two unstruck lines takes the first, as
	// before, and is reported; a later match of a resolved key leaves its line
	// to the next key.
	ambLines := []string{"1. one\n", "1. one again\n", "2. two\n"}
	ambSpecs := &specSet{
		verdicts: map[string]string{"1": "done", "2": "done"},
		order:    []string{"1", "2"},
		lines:    map[string]int{"1": 1, "2": 2},
	}
	ambHits, ambMissing, ambAmbiguous := resolve(ambLines, ambSpecs)
	check("ambiguous key takes the first match", ambHits["1"], 0)
	check("ambiguous key: nothing missing", fmt.Sprint(ambMissing), "[]")
	check("ambiguous key is reported once", fmt.Sprint(ambAmbiguous), "[{1 [0 1]}]")
	_, _, uniqueAmbiguous := resolve([]string{"1. one\n", "2. two\n"}, ambSpecs)
	check("unique keys are not ambiguous", fmt.Sprint(uniqueAmbiguous), "[]")

	stealSpecs := &specSet{
		verdicts: map[string]string{"1": "a", "1@again": "b"},
		order:    []string{"1", "1@again"},
		lines:    map[string]int{"1": 1, "1@again": 2},
	}
	stealHits, stealMissing, _ := resolve(ambLines, stealSpecs)
	check("a later match of a resolved key leaves the line to the anchored key", stealHits["1@again"], 1)
	check("a later match of a resolved key: nothing missing", fmt.Sprint(stealMissing), "[]")

	var warn bytes.Buffer
	warnAmbiguous(&warn, "doc.md", ambAmbiguous)
	check("ambiguous warning names key, lines and the one struck", warn.String(),
		"WARN doc.md: spec key \"1\" matches 2 items (lines 1, 2); line 1 is struck, the others stay open. "+
			"Disambiguate: a numbered or table key takes `@<text of the item>`, a checkbox or `any:` key a longer text.\n")
	check("line numbers are 1-based and joined", joinLineNumbers([]int{0, 1, 41}), "1, 2, 42")

	if len(failures) > 0 {
		return fail("self-test FAILED (%d):\n  %s", len(failures), strings.Join(failures, "\n  "))
	}
	fmt.Println("self-tests: all passed (markers + rows guards + prose strikes + atomic dry-run + strict/bare-rows gates + remove-row + status-items rows and ambiguous keys)")
	return nil
}
