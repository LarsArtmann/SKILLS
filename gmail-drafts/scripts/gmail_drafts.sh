#!/usr/bin/env bash
# gmail_drafts.sh — create server-side Gmail drafts via InboxClean's stored
# OAuth grants. Bash port of gmail_drafts.py. Never sends mail. Must run as
# the `inboxclean` system user (token files are mode 600 under
# /var/lib/inboxclean); agent shells hand the one-liner to the user:
#
#   sudo -u inboxclean gmail_drafts.sh --account work --spec /tmp/spec.json
#
# Spec JSON: array of {"to", "cc"?, "bcc"?, "subject", "body",
# "from"?, "headers"?, "attachments"?} objects. "from" bakes a send-as alias
# into the draft; "headers" (object, single-line names/values) appends extra
# headers such as In-Reply-To/References for a threaded reply; "attachments"
# (array of {"path", "filename"?}, paths readable by inboxclean — stage files
# in /tmp) turns the draft into multipart/mixed (2026-12-31, #7).
# Creation is idempotent per subject (an existing draft with the same
# subject is skipped), headers are RFC 2047 B-encoded when non-ASCII (raw
# UTF-8 header bytes are read as Latin-1 by Gmail -> mojibake), and the
# token files are read-only: the refreshed access token lives in a shell
# variable only, never written back.
#
# Test override: GMAIL_STATE_DIR (default /var/lib/inboxclean).
# Requires: curl, jq, base64, awk (gawk), iconv, sha256sum.
# Self-test (no network): gmail_drafts.sh --self-test
set -euo pipefail

STATE_DIR=${GMAIL_STATE_DIR:-/var/lib/inboxclean}
API_BASE=https://gmail.googleapis.com/gmail/v1
# Gmail refuses oversized messages. The REST reference for users.drafts.create
# names no number; Google's product docs do — and the Workspace limit is
# defined on the message BEFORE encoding, which is why the guard measures the
# raw RFC 2822 message, not the base64url payload:
#   https://support.google.com/mail/answer/6584     (personal: 25 MB)
#   https://support.google.com/a/answer/166852     (Workspace: 25 MB standard)
MAX_MESSAGE_BYTES=${GMAIL_MAX_MESSAGE_BYTES:-$((25 * 1024 * 1024))}

usage() {
	echo "usage: gmail_drafts.sh --account main|work (--spec <json-file> | --list | --delete <draft-id>... | --probe)" >&2
	echo "       gmail_drafts.sh --self-test" >&2
	echo "       --probe: one token refresh + one profile GET, one verdict line, nothing staged —" >&2
	echo "                run it first, per account, before any export or staging (2026-12-31, #9)" >&2
	exit 2
}

die() {
	echo "ERROR: $*" >&2
	exit 1
}

# ---------- helpers ----------

# b64url_decode <string>: URL-safe base64 -> raw bytes on stdout.
b64url_decode() {
	local s="$1" pad
	s=${s//-/+}
	s=${s//_//}
	pad=$(((4 - ${#s} % 4) % 4))
	printf '%s%.*s' "$s" "$pad" '==' | base64 -d
}

# rfc2047_encode <text>: B-encoded-words per RFC 2047, 11-rune chunks (each
# chunk is at most 44 UTF-8 bytes, so every encoded word stays under the
# 75-char limit and no character is ever split). ASCII text passes raw.
rfc2047_encode() {
	local text=$1 j chunk out="" word
	if ((${#text} == $(printf '%s' "$text" | wc -c))); then
		printf '%s' "$text"
		return
	fi
	for ((j = 0; j < ${#text}; j += 11)); do
		chunk=${text:j:11}
		word=$(printf '%s' "$chunk" | base64 -w0)
		out+="${out:+ }=?utf-8?B?${word}?="
	done
	printf '%s' "$out"
}

# q_decode <data>: RFC 2047 Q-form (underscore = space, =XX hex octets).
q_decode() {
	local s=$1 out="" c i=0
	while ((i < ${#s})); do
		c=${s:i:1}
		if [[ $c == "_" ]]; then
			out+=" "
		elif [[ $c == "=" ]]; then
			out+=$(printf '%b' "\\x${s:i+1:2}")
			((i += 3))
			continue
		else
			out+=$c
		fi
		((i++))
	done
	printf '%s' "$out"
}

# rfc2047_decode <header-value>: decode =?charset?B|Q?...?= words; whitespace
# between adjacent encoded words is dropped (RFC 2047 display rule, and the
# behavior of Python's decode_header that callers rely on for dedup keys).
rfc2047_decode() {
	local value=$1 out="" head charset enc data decoded
	while [[ -n $value ]]; do
		if [[ $value != *=\?* ]]; then
			out+="$value"
			break
		fi
		head=${value%%=\?*}
		if [[ $head =~ ^[[:space:]]+$ && $value == ${head}"=?"* ]]; then
			: # whitespace between two encoded words: drop
		else
			out+="$head"
		fi
		value=${value#*=\?}
		charset=${value%%\?*}
		value=${value#*\?}
		enc=${value%%\?*}
		value=${value#*\?}
		data=${value%%\?=*}
		value=${value#*\?=}
		charset=${charset%%\**}
		if [[ ${enc,,} == b ]]; then
			decoded=$(b64url_decode "$data")
		else
			decoded=$(q_decode "$data")
		fi
		decoded=$(printf '%s' "$decoded" | iconv -f "$charset" -t utf-8 2>/dev/null || printf '%s' "$decoded")
		out+="$decoded"
	done
	printf '%s' "$out"
}

# extract_header <file> <name>: unfolded header value (continuation lines
# joined), case-insensitive, header section only, CRLF-tolerant.
extract_header() {
	awk -v target="$2" '
		BEGIN { IGNORECASE = 1 }
		{ sub(/\r$/, "") }
		headerdone { next }
		$0 == "" { headerdone = 1; next }
		$0 ~ /^[ \t]/ { if (capture) { s = $0; sub(/^[ \t]+/, " ", s); buf = buf s } next }
		{
			if (capture) { print buf; capture = 0; buf = "" }
			idx = index($0, ":")
			if (idx > 0) {
				name = substr($0, 1, idx - 1)
				if (tolower(name) == tolower(target)) {
					capture = 1
					buf = substr($0, idx + 1)
					sub(/^ +/, "", buf)
				}
			}
		}
		END { if (capture) print buf }
	' "$1"
}

# retry_hint <code> <error-body>: a 429 body that names a retry timestamp
# renders it in LOCAL time — the correct behavior is wait-then-rerun-once,
# not a retry loop (2026-12-31, #6/#9: the raw UTC JSON left the operator
# converting by hand under a deadline).
retry_hint() {
	local code=$1 resp=$2 ts local_ts
	((code == 429)) || return 0
	ts=$(printf '%s' "$resp" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?Z' | head -n1) || true
	[[ -n $ts ]] || return 0
	local_ts=$(date -d "$ts" '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null) || local_ts=""
	if [[ -n $local_ts ]]; then
		printf ' — rate limited: wait until %s (local; %s UTC) and re-run ONCE — do not retry-loop' "$local_ts" "$ts"
	else
		printf ' — rate limited: wait until %s UTC and re-run ONCE — do not retry-loop' "$ts"
	fi
}

# http <method> <url> [json-body]: response body on stdout; exits 1 with the
# API error detail on 4xx/5xx. One attempt, no retries (unlike the
# github-voice collectors): a transient 5xx aborts the run, so re-run the
# command; staging is idempotent by subject. Transport failures (DNS, route,
# TLS) die with curl's own diagnostic line instead of a missing-field error
# (2026-12-31, #6), and the service label names the host — the token endpoint
# is not the Gmail API.
http() {
	local method=$1 url=$2 body=${3:-} resp code errf curlrc errline
	local svc="Gmail API"
	[[ $url == *oauth2.googleapis.com* ]] && svc="token endpoint"
	local -a args=(curl -sS --max-time 60 -X "$method" -H "Authorization: Bearer $TOKEN")
	if [[ -n $body ]]; then
		args+=(-H "Content-Type: application/json" -d "$body")
	fi
	errf=$(mktemp)
	curlrc=0
	resp=$("${args[@]}" -w $'\n%{http_code}' "$url" 2>"$errf") || curlrc=$?
	if ((curlrc != 0)); then
		errline=$(head -n1 "$errf")
		rm -f "$errf"
		die "$svc transport failure (curl exit $curlrc): ${errline:-no diagnostic} — fix the network and re-run; nothing was staged"
	fi
	rm -f "$errf"
	code=$(tail -n1 <<<"$resp")
	[[ $code =~ ^[0-9]+$ ]] || die "$svc: no HTTP status in response: ${resp:0:300}"
	resp=$(sed '$d' <<<"$resp")
	if ((code >= 400)); then
		die "$svc $code: ${resp:0:300}$(retry_hint "$code" "$resp")"
	fi
	printf '%s' "$resp"
}

account_files() {
	case $1 in
	main)
		CRED="credentials.json"
		TOK="token.json"
		;;
	work)
		CRED="credentials-work.json"
		TOK="token-work.json"
		;;
	*) usage ;;
	esac
}

get_access_token() {
	local creds token
	[[ -r $STATE_DIR/$CRED ]] || die "$STATE_DIR/$CRED not readable (run as inboxclean?)"
	[[ -r $STATE_DIR/$TOK ]] || die "$STATE_DIR/$TOK not readable (run as inboxclean?)"
	creds=$(jq -r '.installed // .web // empty' "$STATE_DIR/$CRED") || die "cannot parse $CRED"
	[[ -n $creds ]] || die "$CRED has neither installed nor web section"
	token=$(jq -r '.refresh_token // empty' "$STATE_DIR/$TOK") || die "cannot parse $TOK"
	[[ -n $token ]] || die "$TOK has no refresh_token (re-auth runbook)"
	local resp
	resp=$(http POST https://oauth2.googleapis.com/token \
		"$(jq -n --arg id "$(jq -r .client_id <<<"$creds")" --arg secret "$(jq -r .client_secret <<<"$creds")" --arg rt "$token" \
			'{client_id: $id, client_secret: $secret, refresh_token: $rt, grant_type: "refresh_token"}')")
	TOKEN=$(jq -r '.access_token // empty' <<<"$resp")
	[[ -n $TOKEN ]] || die "token refresh failed: no access_token in response — endpoint body: ${resp:0:200}"
}

# att_content_type <filename>: pdf -> application/pdf, else the generic type.
att_content_type() {
	case $1 in
	*.pdf) printf 'application/pdf' ;;
	*) printf 'application/octet-stream' ;;
	esac
}

# build_msg <to> <cc> <bcc> <subject> <bodyfile> [from] [hdrfile] [attfile]:
# RFC 2822 message on stdout. Without an (or with an empty) attfile the
# single-part text/plain form is byte-identical to the pre-attachment builder;
# with attachments it is multipart/mixed: part 1 is today's text block, every
# file one more part (2026-12-31, #7). The boundary carries '-' — standard
# base64 output never does, so it cannot collide with any part's body.
build_msg() {
	local to=$1 cc=$2 bcc=$3 subject=$4 bodyfile=$5 from=${6:-} hdrfile=${7:-} attfile=${8:-}
	if [[ -z $attfile || ! -s $attfile ]]; then
		{
			[[ -n $from ]] && printf 'From: %s\r\n' "$from"
			printf 'To: %s\r\n' "$to"
			[[ -n $cc ]] && printf 'Cc: %s\r\n' "$cc"
			[[ -n $bcc ]] && printf 'Bcc: %s\r\n' "$bcc"
			printf 'Subject: %s\r\n' "$(rfc2047_encode "$subject")"
			[[ -n $hdrfile && -s $hdrfile ]] && awk '{printf "%s\r\n", $0}' "$hdrfile"
			printf 'MIME-Version: 1.0\r\n'
			printf 'Content-Type: text/plain; charset=utf-8\r\n'
			printf 'Content-Transfer-Encoding: base64\r\n'
			printf '\r\n'
			base64 -w 76 "$bodyfile"
		}
		return
	fi
	local boundary apath afname
	boundary="gf-$(head -c16 /dev/urandom | od -An -tx1 | tr -d ' \n')"
	{
		[[ -n $from ]] && printf 'From: %s\r\n' "$from"
		printf 'To: %s\r\n' "$to"
		[[ -n $cc ]] && printf 'Cc: %s\r\n' "$cc"
		[[ -n $bcc ]] && printf 'Bcc: %s\r\n' "$bcc"
		printf 'Subject: %s\r\n' "$(rfc2047_encode "$subject")"
		[[ -n $hdrfile && -s $hdrfile ]] && awk '{printf "%s\r\n", $0}' "$hdrfile"
		printf 'MIME-Version: 1.0\r\n'
		printf 'Content-Type: multipart/mixed; boundary="%s"\r\n' "$boundary"
		printf '\r\n'
		printf 'This is a multi-part message in MIME format.\r\n'
		printf -- '--%s\r\n' "$boundary"
		printf 'Content-Type: text/plain; charset=utf-8\r\n'
		printf 'Content-Transfer-Encoding: base64\r\n'
		printf '\r\n'
		base64 -w 76 "$bodyfile"
		while IFS=$'\t' read -r apath afname; do
			[[ -n $apath ]] || continue
			printf -- '--%s\r\n' "$boundary"
			printf 'Content-Type: %s\r\n' "$(att_content_type "$afname")"
			printf 'Content-Transfer-Encoding: base64\r\n'
			printf 'Content-Disposition: attachment; filename="%s"\r\n' "$afname"
			printf '\r\n'
			base64 -w 76 "$apath"
		done <"$attfile"
		printf -- '--%s--\r\n' "$boundary"
	}
}

# build_raw <to> <cc> <bcc> <subject> <bodyfile> [from] [hdrfile] [attfile]:
# build_msg + base64url (Gmail drafts.create raw format).
build_raw() {
	build_msg "$@" | base64 -w0 | sed 's#+#-#g; s#/#_#g; s#=##g' | tr -d '\n'
}

# attachment_facts <msgfile>: one "filename<TAB>bytes" line per
# Content-Disposition: attachment part — the byte count is derived from the
# base64 block length minus its padding, so the readback proves what Gmail
# actually kept (2026-12-31, #7).
attachment_facts() {
	awk '
		BEGIN { IGNORECASE = 1 }
		{ sub(/\r$/, "") }
		/^Content-Disposition:[ \t]*attachment/ {
			if (match($0, /filename="[^"]*"/)) fname = substr($0, RSTART + 10, RLENGTH - 11); else fname = "?"
			inhdr = 1; inbody = 0; body = ""; pad = 0; next
		}
		inhdr && $0 == "" { inhdr = 0; inbody = 1; next }
		inhdr { next }
		inbody && /^--/ { printf "%s\t%d\n", fname, int(length(body) * 3 / 4) - pad; inbody = 0; next }
		inbody { pad += gsub(/=/, "&"); body = body $0 }
	' "$1"
}

# draft_subjects: prints "draft_id<TAB>decoded-subject" for every draft.
draft_subjects() {
	local listing drafts draft mid raw msgfile
	msgfile=$(mktemp)
	listing=$(http GET "$API_BASE/users/me/drafts?maxResults=100")
	drafts=$(jq -r '.drafts // [] | .[] | "\(.id)\t\(.message.id)"' <<<"$listing")
	while IFS=$'\t' read -r draft mid; do
		[[ -n $draft ]] || continue
		raw=$(http GET "$API_BASE/users/me/messages/$mid?format=raw" | jq -r '.raw // ""')
		b64url_decode "$raw" >"$msgfile"
		printf '%s\t%s\n' "$draft" "$(rfc2047_decode "$(extract_header "$msgfile" Subject)")"
	done <<<"$drafts"
	rm -f "$msgfile"
}

# ---------- self-test (no network) ----------

self_test() {
	local failures=0
	check() {
		if [[ $2 == "$3" ]]; then return; fi
		echo "SELF-TEST FAIL: $1" >&2
		echo "  want: $(printf '%q' "$3")" >&2
		echo "  got:  $(printf '%q' "$2")" >&2
		failures=1
	}
	check "ascii subject passes raw" "$(rfc2047_encode "plain subject")" "plain subject"
	local enc deg
	enc=$(rfc2047_encode "Héllo wörld")
	deg=$(rfc2047_decode "$enc")
	check "utf-8 round-trip" "$deg" "Héllo wörld"
	enc=$(rfc2047_encode "Grüße aus München, viele liebe Grüße und so weiter bis über die Grenze")
	deg=$(rfc2047_decode "$enc")
	check "chunked round-trip" "$deg" "Grüße aus München, viele liebe Grüße und so weiter bis über die Grenze"
	deg=$(rfc2047_decode "=?utf-8?Q?a_b=2Fc?=")
	check "Q-form decode" "$deg" "a b/c"
	local msgfile
	msgfile=$(mktemp)
	printf 'To: a@b.c\r\nSubject: folded\r\n subject line\r\nFrom: x@y.z\r\n\r\nbody here\r\n' >"$msgfile"
	check "unfolded subject" "$(extract_header "$msgfile" Subject)" "folded subject line"
	check "from header" "$(extract_header "$msgfile" From)" "x@y.z"
	check "b64url decode" "$(b64url_decode "$(printf 'Grü' | base64 -w0 | sed 's#+#-#g; s#/#_#g; s#=##g')")" "Grü"
	local raw bodyfile
	bodyfile=$(mktemp)
	printf 'Zeile eins\nZwei mit Ümläuten\n' >"$bodyfile"
	raw=$(build_raw "to@x" "cc@x" "" "Betreff Präzise" "$bodyfile")
	local decoded
	decoded=$(mktemp)
	local pad=$(((4 - ${#raw} % 4) % 4))
	{
		printf '%s' "$raw" | sed 's#-#+#g; s#_#/#g'
		printf '%.*s' "$pad" ''
	} | base64 -d >"$decoded"
	check "raw has To" "$(extract_header "$decoded" To)" "to@x"
	check "raw subject decodes" "$(rfc2047_decode "$(extract_header "$decoded" Subject)")" "Betreff Präzise"
	check "raw body intact" "$(awk '{ sub(/\r$/, "") } f {print} /^$/{f=1}' "$decoded" | base64 -d)" "$(cat "$bodyfile")"
	# Trailing-newline fixture: $( ) strips trailing newlines on BOTH sides
	# of the check above, so it cannot detect a lost final body newline.
	# Compare exact bytes instead (bodyfile ends with \n by construction).
	local exactbody
	exactbody=$(mktemp)
	awk '{ sub(/\r$/, "") } f {print} /^$/{f=1}' "$decoded" | base64 -d >"$exactbody"
	if ! cmp -s "$exactbody" "$bodyfile"; then
		echo "SELF-TEST FAIL: raw body byte-exact incl. trailing newline" >&2
		failures=1
	fi
	rm -f "$exactbody"
	hdrfile2=$(mktemp)
	printf 'In-Reply-To: <parent@x>\n' >"$hdrfile2"
	raw=$(build_raw "to@x" "" "" "Threaded" "$bodyfile" "from@x" "$hdrfile2")
	pad=$(((4 - ${#raw} % 4) % 4))
	{
		printf '%s' "$raw" | sed 's#-#+#g; s#_#/#g'
		printf '%.*s' "$pad" ''
	} | base64 -d >"$decoded"
	check "raw has From" "$(extract_header "$decoded" From)" "from@x"
	check "raw has In-Reply-To" "$(extract_header "$decoded" In-Reply-To)" "<parent@x>"
	rm -f "$hdrfile2"

	# attachments (2026-12-31, #7): with an attfile the message is
	# multipart/mixed, the attachment part carries the filename, its bytes
	# decode back byte-identical, and the text body stays intact. Without an
	# attfile the single-part form stays byte-identical (pinned above).
	local attfile attbody attgot
	attbody=$(mktemp)
	printf 'PDF-FAKE-\xC3\xA4-BYTES-\x01\x02\x03\n' >"$attbody"
	attfile=$(mktemp)
	printf '%s\t%s\n' "$attbody" "anhang.pdf" >"$attfile"
	raw=$(build_raw "to@x" "" "" "Mit Anhang" "$bodyfile" "" "" "$attfile")
	pad=$(((4 - ${#raw} % 4) % 4))
	{
		printf '%s' "$raw" | sed 's#-#+#g; s#_#/#g'
		printf '%.*s' "$pad" ''
	} | base64 -d >"$decoded"
	if [[ $(extract_header "$decoded" Content-Type) == multipart/mixed* ]]; then rc=0; else rc=1; fi
	check "multipart content-type present" "$rc" "0"
	check "attachment content-type by extension" "$(grep -B2 '^Content-Disposition: attachment' "$decoded" | head -n1 | tr -d '\r')" "Content-Type: application/pdf"
	if [[ $(<"$decoded") == *'Content-Disposition: attachment; filename="anhang.pdf"'* ]]; then rc=0; else rc=1; fi
	check "attachment disposition names the file" "$rc" "0"
	attgot=$(attachment_facts "$decoded")
	check "attachment_facts names file+bytes" "$attgot" "$(printf 'anhang.pdf\t%s' "$(wc -c <"$attbody")")"
	awk '{ sub(/\r$/, "") }
		/^Content-Disposition: attachment/{f = 1; next}
		f && h && /^--/{exit}
		f && !h && $0 == ""{h = 1; next}
		f && h && NF{print}' "$decoded" | base64 -d >"$attbody.got"
	if cmp -s "$attbody.got" "$attbody"; then rc=0; else rc=1; fi
	check "attachment bytes round-trip byte-identical" "$rc" "0"
	raw=$(build_raw "to@x" "" "" "Ohne Anhang" "$bodyfile")
	pad=$(((4 - ${#raw} % 4) % 4))
	{
		printf '%s' "$raw" | sed 's#-#+#g; s#_#/#g'
		printf '%.*s' "$pad" ''
	} | base64 -d >"$decoded"
	if [[ $(<"$decoded") == *'text/plain; charset=utf-8'* && $(<"$decoded") != *multipart* ]]; then rc=0; else rc=1; fi
	check "no-attachment form stays single-part" "$rc" "0"
	rm -f "$attfile" "$attbody" "$attbody.got" "$decoded"
	rm -f "$msgfile" "$bodyfile"

	# Offline run harness (2026-12-31, #6/#9): a stand-in curl answers from
	# canned files keyed by the URL tail, so the probe verdict lines and the
	# transport/429 diagnostics are pinned without a socket and without
	# touching the real grants (the harness the 2026-12-10 filing used).
	local rundir fakebin respdir state run_out rc
	rundir=$(mktemp -d)
	fakebin=$rundir/bin
	respdir=$rundir/resp
	state=$rundir/state
	mkdir -p "$fakebin" "$respdir" "$state"
	cat >"$fakebin/curl" <<'FAKE'
#!/usr/bin/env bash
case "${@: -1}" in
	*/token) cat "$FAKE_RESP_DIR/token" 2>/dev/null || { printf 'curl: (6) Could not resolve host: %s\n' "${@: -1}" >&2; exit 6; } ;;
	*/profile) cat "$FAKE_RESP_DIR/profile" 2>/dev/null || { printf 'curl: (6) Could not resolve host: %s\n' "${@: -1}" >&2; exit 6; } ;;
	*/drafts?maxResults=*) cat "$FAKE_RESP_DIR/drafts-listing" 2>/dev/null || { printf 'curl: (6) Could not resolve host: %s\n' "${@: -1}" >&2; exit 6; } ;;
	*/drafts) cat "$FAKE_RESP_DIR/draft-create" 2>/dev/null || { printf 'curl: (6) Could not resolve host: %s\n' "${@: -1}" >&2; exit 6; } ;;
	*/messages/*) cat "$FAKE_RESP_DIR/stored-message" 2>/dev/null || { printf 'curl: (6) Could not resolve host: %s\n' "${@: -1}" >&2; exit 6; } ;;
	*) printf 'curl: (6) Could not resolve host: %s\n' "${@: -1}" >&2; exit 6 ;;
esac
FAKE
	chmod +x "$fakebin/curl"
	printf '{"installed":{"client_id":"cid","client_secret":"sec"}}\n' >"$state/credentials.json"
	printf '{"refresh_token":"rt"}\n' >"$state/token.json"
	printf '{"access_token":"fake-token","expires_in":3600}\n200\n' >"$respdir/token"
	printf '{"emailAddress":"probe@x.z"}\n200\n' >"$respdir/profile"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" bash "$0" --account main --probe 2>&1) && rc=0 || rc=$?
	check "probe healthy exit" "$rc" "0"
	check "probe healthy verdict" "$(grep -o '^mailbox: probe@x.z' <<<"$run_out")" "mailbox: probe@x.z"

	printf '{"error":{"code":429,"message":"User-rate limit exceeded. Retry after 2026-12-10T11:04:50.638Z"}}\n429\n' >"$respdir/profile"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" bash "$0" --account main --probe 2>&1) && rc=0 || rc=$?
	check "probe 429 exit" "$rc" "1"
	if [[ $run_out == *"rate limited: wait until "*"(local; 2026-12-10T11:04:50.638Z UTC)"* ]]; then rc=0; else rc=1; fi
	check "probe 429 names the LOCAL retry time" "$rc" "0"

	printf '{"error":"invalid_grant","error_description":"Bad Request"}\n401\n' >"$respdir/token"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" bash "$0" --account main --probe 2>&1) && rc=0 || rc=$?
	check "probe refresh-refusal exit" "$rc" "1"
	if [[ $run_out == *"token endpoint 401"*"invalid_grant"* ]]; then rc=0; else rc=1; fi
	check "probe refresh refusal names the endpoint body" "$rc" "0"

	rm -f "$respdir/token"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" bash "$0" --account main --probe 2>&1) && rc=0 || rc=$?
	check "probe transport-failure exit" "$rc" "1"
	if [[ $run_out == *"token endpoint transport failure (curl exit 6): curl: (6) Could not resolve host"* ]]; then rc=0; else rc=1; fi
	check "probe transport failure carries curl's diagnostic" "$rc" "0"

	# Attachment staging through the whole script (2026-12-31, #7): the fake
	# curl answers the listing, the create and the stored-message readback;
	# the stored message is built with this script's own build_msg from the
	# same fixture, so the readback line is pinned end to end.
	printf '{"drafts":[]}\n200\n' >"$respdir/drafts-listing"
	printf '{"id":"d1","message":{"id":"m1"}}\n200\n' >"$respdir/draft-create"
	printf '{"access_token":"fake-token","expires_in":3600}\n200\n' >"$respdir/token"
	printf '{"emailAddress":"probe@x.z"}\n200\n' >"$respdir/profile"
	local attstage attspec
	attstage=$rundir/cv.pdf
	printf 'PDF-FAKE-\xC3\xA4-BYTES-\x01\x02\x03\n' >"$attstage"
	attspec=$rundir/spec.json
	printf '[{"to":"to@x","subject":"Mit Anhang","body":"Zeile eins\\n","attachments":[{"path":"%s","filename":"cv.pdf"}]}]\n' "$attstage" >"$attspec"
	local attfilefx attbodyfx
	attfilefx=$rundir/attfile.tsv
	attbodyfx=$rundir/body.txt
	printf 'Zeile eins\n' >"$attbodyfx"
	printf '%s\tcv.pdf\n' "$attstage" >"$attfilefx"
	{
		printf '{"id":"m1","raw":"'
		build_msg "to@x" "" "" "Mit Anhang" "$attbodyfx" "" "" "$attfilefx" |
			base64 -w0 | sed 's#+#-#g; s#/#_#g; s#=##g' | tr -d '\n'
		printf '"}\n'
	} >"$respdir/stored-message"
	printf '200\n' >>"$respdir/stored-message"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" bash "$0" --account main --spec "$attspec" 2>&1) && rc=0 || rc=$?
	check "attachment staging exit" "$rc" "0"
	if [[ $run_out == *'[OK] d1 -> to@x :: Mit Anhang'* ]]; then rc=0; else rc=1; fi
	check "attachment staging OK line" "$rc" "0"
	if [[ $run_out == *"attachments: 1 (cv.pdf, $(wc -c <"$attstage") bytes)"* ]]; then rc=0; else rc=1; fi
	check "attachment readback names file and byte count" "$rc" "0"

	# Refusals, all before any drafts.create (pass A): an unreadable path,
	# a non-ASCII filename, an over-limit message (env-pinned constant).
	printf '[{"to":"to@x","subject":"x","body":"b","attachments":[{"path":"/nonexistent/cv.pdf"}]}]\n' >"$attspec"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" bash "$0" --account main --spec "$attspec" 2>&1) && rc=0 || rc=$?
	check "unreadable attachment exit" "$rc" "1"
	if [[ $run_out == *"attachment not readable"*"stage the file in /tmp"* ]]; then rc=0; else rc=1; fi
	check "unreadable attachment carries the /tmp hint" "$rc" "0"

	printf '[{"to":"to@x","subject":"x","body":"b","attachments":[{"path":"%s","filename":"lebenslauf\u0142.pdf"}]}]\n' "$attstage" >"$attspec"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" bash "$0" --account main --spec "$attspec" 2>&1) && rc=0 || rc=$?
	check "non-ASCII filename exit" "$rc" "1"
	if [[ $run_out == *"must be plain ASCII"* ]]; then rc=0; else rc=1; fi
	check "non-ASCII filename refusal" "$rc" "0"

	printf '[{"to":"to@x","subject":"x","body":"b","attachments":[{"path":"%s"}]}]\n' "$attstage" >"$attspec"
	run_out=$(PATH="$fakebin:$PATH" GMAIL_STATE_DIR="$state" FAKE_RESP_DIR="$respdir" GMAIL_MAX_MESSAGE_BYTES=20 bash "$0" --account main --spec "$attspec" 2>&1) && rc=0 || rc=$?
	check "oversize message exit" "$rc" "1"
	if [[ $run_out == *"message too large"*"over the 20 limit"* ]]; then rc=0; else rc=1; fi
	check "oversize refusal names entry and size" "$rc" "0"

	# shellcheck disable=SC2115  # self-test scratch only, never repo state
	rm -rf "$rundir"
	if ((failures)); then exit 1; fi
	echo "gmail_drafts self-test: all passed"
}

# ---------- main ----------

TOKEN=""
ACCOUNT="" SPEC="" LIST=0 PROBE=0
DELETE=()
while (($#)); do
	case $1 in
	--account)
		[[ $# -ge 2 ]] || usage
		ACCOUNT=$2
		shift 2
		;;
	--spec)
		[[ $# -ge 2 ]] || usage
		SPEC=$2
		shift 2
		;;
	--list)
		LIST=1
		shift
		;;
	--probe)
		PROBE=1
		shift
		;;
	--delete)
		shift
		while (($#)) && [[ $1 != --* ]]; do
			DELETE+=("$1")
			shift
		done
		;;
	--self-test)
		self_test
		exit 0
		;;
	*) usage ;;
	esac
done
[[ -n $ACCOUNT ]] || usage
if ((LIST == 0)) && ((PROBE == 0)) && ((${#DELETE[@]} == 0)) && [[ -z $SPEC ]]; then
	usage
fi
command -v jq >/dev/null || die "jq is required"
account_files "$ACCOUNT"
get_access_token

if ((PROBE)); then
	# Verdict lines (2026-12-31, #9): a healthy account prints the mailbox and
	# exits 0; a 429 or a refresh failure dies above with the cause (the 429
	# carries the LOCAL retry time via retry_hint) and exits 1 — before any
	# export or staging call is made.
	mailbox=$(http GET "$API_BASE/users/me/profile" | jq -r '.emailAddress // "?"')
	echo "mailbox: $mailbox — probe OK (1 token refresh + 1 profile call; nothing staged or exported)"
	exit 0
fi

mailbox=$(http GET "$API_BASE/users/me/profile" | jq -r '.emailAddress // "?"')
echo "account mailbox: $mailbox"

if ((LIST)); then
	draft_subjects | sort | while IFS=$'\t' read -r draft subject; do
		printf '  %s  %s\n' "$draft" "$subject"
	done
fi

for draft_id in "${DELETE[@]:-}"; do
	[[ -n $draft_id ]] || continue
	http DELETE "$API_BASE/users/me/drafts/$draft_id" >/dev/null
	echo "deleted $draft_id"
done

[[ -n $SPEC ]] || exit 0
[[ -r $SPEC ]] || die "spec not readable: $SPEC"

existing=$(draft_subjects | sort)
n=$(jq 'length' "$SPEC")

# ---------- pass A: whole-spec attachment validation and message sizes
# BEFORE the first drafts.create (2026-12-31, #7): the create loop stages
# entry by entry, so a refusal at entry i would leave 0..i-1 already staged.
declare -a ATTFILES=()
for ((i = 0; i < n; i++)); do
	ftype=$(jq -r ".[$i].attachments? | type" "$SPEC")
	if [[ $ftype != array && $ftype != null ]]; then
		die "spec entry $i: 'attachments' must be an array (got $ftype), e.g. \"attachments\": [{\"path\": \"/tmp/cv.pdf\", \"filename\": \"cv.pdf\"}]"
	fi
	attfile=$(mktemp)
	attcount=$(jq -r ".[$i].attachments // [] | length" "$SPEC")
	for ((a = 0; a < attcount; a++)); do
		apath=$(jq -r ".[$i].attachments[$a].path // \"\"" "$SPEC")
		afname=$(jq -r ".[$i].attachments[$a].filename // \"\"" "$SPEC")
		if [[ -z $apath ]]; then
			die "spec entry $i: attachments[$a] missing \"path\""
		fi
		[[ -n $afname ]] || afname=$(basename "$apath")
		if [[ $apath == /home/lars || $apath == /home/lars/* ]]; then
			die "spec entry $i: attachment '$apath' — inboxclean cannot read under /home/lars; stage the file in /tmp next to the spec"
		fi
		[[ -r $apath ]] || die "spec entry $i: attachment not readable ($apath) — stage the file in /tmp next to the spec, mode 644"
		if [[ -n $(printf '%s' "$afname" | tr -d 'A-Za-z0-9._()+,-') ]]; then
			die "spec entry $i: attachment filename '$afname' must be plain ASCII (RFC 2231 filenames are not built) — rename the staged file"
		fi
		printf '%s\t%s\n' "$apath" "$afname" >>"$attfile"
	done
	ATTFILES+=("$attfile")
	msgsize=$(build_msg \
		"$(jq -r ".[$i].to // \"\"" "$SPEC")" \
		"$(jq -r ".[$i].cc // [] | join(\", \")" "$SPEC")" \
		"$(jq -r ".[$i].bcc // [] | join(\", \")" "$SPEC")" \
		"$(jq -r ".[$i].subject // \"\"" "$SPEC")" \
		<(jq -j ".[$i].body // \"\"" "$SPEC") \
		"$(jq -r ".[$i].from // \"\"" "$SPEC")" \
		<(jq -r ".[$i].headers // {} | to_entries[] | \"\\(.key): \\(.value | tostring)\"" "$SPEC") \
		"$attfile" | wc -c)
	if ((msgsize > MAX_MESSAGE_BYTES)); then
		die "spec entry $i: message too large — $msgsize bytes over the $MAX_MESSAGE_BYTES limit; Gmail counts the message BEFORE base64 encoding, so shrink an attachment (this script does not produce Drive links)"
	fi
done
for ((i = 0; i < n; i++)); do
	to=$(jq -r ".[$i].to // \"\"" "$SPEC")
	subject=$(jq -r ".[$i].subject // \"\"" "$SPEC")
	if [[ -z $to || -z $subject ]]; then
		die "spec entry $i missing to/subject"
	fi
	if cut -f2- <<<"$existing" | grep -qFx "$subject"; then
		match_id=$(awk -F'\t' -v s="$subject" '$2 == s { print $1; exit }' <<<"$existing")
		echo "SKIP (subject exists as draft $match_id): $subject"
		continue
	fi
	for field in cc bcc; do
		ftype=$(jq -r ".[$i].$field? | type" "$SPEC")
		if [[ $ftype != array && $ftype != null ]]; then
			die "spec entry $i: '$field' must be an array (got $ftype), e.g. \"$field\": [\"a@b.c\"]"
		fi
	done
	cc=$(jq -r ".[$i].cc // [] | join(\", \")" "$SPEC")
	bcc=$(jq -r ".[$i].bcc // [] | join(\", \")" "$SPEC")
	from=$(jq -r ".[$i].from // \"\"" "$SPEC")
	badhdr=$(jq -r ".[$i].headers? // {} | to_entries[] | select((.key + (.value | tostring)) | test(\"[\\r\\n]\")) | .key" "$SPEC" 2>/dev/null || true)
	if [[ -n $badhdr ]]; then
		die "spec entry $i: header names/values must be single-line (offending: $badhdr)"
	fi
	hdrfile=$(mktemp)
	jq -r ".[$i].headers // {} | to_entries[] | \"\(.key): \(.value | tostring)\"" "$SPEC" >"$hdrfile"
	bodyfile=$(mktemp)
	jq -j ".[$i].body // \"\"" "$SPEC" >"$bodyfile"
	raw=$(build_raw "$to" "$cc" "$bcc" "$subject" "$bodyfile" "$from" "$hdrfile" "${ATTFILES[$i]}")
	rm -f "$bodyfile" "$hdrfile"
	resp=$(http POST "$API_BASE/users/me/drafts" "{\"message\": {\"raw\": \"$raw\"}}")
	draft_id=$(jq -r '.id' <<<"$resp")
	mid=$(jq -r '.message.id' <<<"$resp")
	raw=$(http GET "$API_BASE/users/me/messages/$mid?format=raw" | jq -r '.raw')
	msgfile=$(mktemp)
	b64url_decode "$raw" >"$msgfile"
	rendered=$(rfc2047_decode "$(extract_header "$msgfile" Subject)")
	stored_from=$(extract_header "$msgfile" From)
	stored_irt=$(extract_header "$msgfile" In-Reply-To)
	atts=$(attachment_facts "$msgfile")
	rm -f "$msgfile"
	moji="[OK]"
	[[ $rendered == *"Ã"* || $rendered == *"Ä"* ]] && moji="[MOJIBAKE!]"
	echo "$moji $draft_id -> $to :: $rendered"
	if [[ -n ${from:-} ]]; then
		echo "  from: $stored_from$([[ $stored_from == "$from" ]] || echo '  [WARNING: Gmail stored a different From - check the alias]')"
	fi
	if [[ -n $stored_irt ]]; then
		echo "  in-reply-to: $stored_irt"
	fi
	if [[ -n $atts ]]; then
		echo "  attachments: $(wc -l <<<"$atts") ($(awk -F'\t' '{ printf "%s%s, %d bytes", (NR > 1 ? ", " : ""), $1, $2 }' <<<"$atts"))"
	fi
done
