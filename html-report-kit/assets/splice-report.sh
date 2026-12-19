#!/usr/bin/env bash
#
# splice-report.sh — write kit report bodies without ever touching template CSS.
#
# WHY THIS EXISTS
#   ~830 of the ~1080 lines in each kit template are one <style> block the report
#   author must not modify. The splice workflow splits authorship at that seam:
#   the agent writes ONLY the body fragment, this script injects it into the
#   untouched template shell (head, CSS, scrollspy script, document close), and
#   transcription token-drift becomes structurally impossible. Successor to the
#   2026-11-22 go-legalparty splice_report.py prototype (removed 2026-11-24 —
#   this repo carries no Python script assets).
#
# SPAN CONTRACT (both template variants share the same body scaffold)
#   START anchor: the exact line '    <header class="top-bar">' (templates
#   since 2026-12-19; the earlier '    <div class="top-bar">' line is still
#   accepted so a report spliced from an older shell extracts. Exactly one of
#   the two may exist.)
#   END anchor:   the exact line '      </main>'
#   The fragment replaces the template span INCLUSIVE of both anchor lines, so
#   the fragment must open and close its own <main> (its last non-blank line
#   must be exactly '      </main>'). Dropping the optional top-bar inside the
#   fragment is allowed — anchors only have to exist in the TEMPLATE. The shell
#   still supplies everything around the span: the layout-closing </div>, the
#   scrollspy <script>, </body>, </html>.
#
# TITLE CONTRACT
#   Every kit template carries the placeholder line '<title>Report Title</title>'
#   in its head, above the span — the fragment can never reach it, so an untitled
#   splice leaves the browser tab reading "Report Title" (at least six shipped
#   reports did, 2026-11/12). The splice warns on stderr when the written output
#   still carries the placeholder; --title replaces it; --lint-report refuses it.
#
# USAGE
#   splice-report.sh --extract <template.html>
#       Print the template's current span to stdout — the starting fragment to
#       edit (scaffold: top-bar, sidebar TOC, <main>, footer).
#   splice-report.sh <template.html> <output.html> <body.html> [--title "<document title>"]
#       Write the spliced report to <output.html>. body.html is scratch input;
#       the spliced .html file is the artifact. Exactly 3 arguments, or exactly
#       5 with --title as the fourth (anything else is a usage error): the text
#       replaces the content of the output's single <title> element, with & < >
#       HTML-escaped. Any other number of <title> elements in the shell's head
#       exits 1; an SVG <title> in the body is a tooltip and is left alone.
#       Without --title the output keeps the shell's title and ONE WARNING goes to
#       stderr when that is still the placeholder — stdout and exit status are
#       unchanged.
#   splice-report.sh --lint-report <file.html>
#       Mechanical checks on a finished report — exit 0 when clean, otherwise
#       exit 1 with one "FAIL <file>: <finding>" line per finding: a placeholder
#       string (Report Title, YYYY, SUPERB_NAME, TODO:) outside the <style>
#       block, an href="#id" without id="id", not exactly one <style>/<main>
#       block, unbalanced <main>/<aside>/<nav> tags, an inline style attribute
#       or event handler (the stylesheet is the one place for presentation,
#       and a strict CSP blocks both), a <th> without scope, a heading level
#       that jumps by more than one, a duplicate id, or any finding of
#       scripts/check-contrast.sh (token contrast, fill/ink pairing, print
#       palette). Run it on every splice output before the report is saved.
#   splice-report.sh --self-test
#       Fixture tests plus a round-trip identity check against every shipped
#   template in this directory (extract the span, splice it back unmodified,
#   require byte-identical output), one planted mutant per --lint-report leg,
#       and scripts/check-contrast.sh --self-test. Run after any template,
#   anchor or lint change; scripts/check-skills.sh check 21 runs it.
#
# Fails loudly (exit 1) whenever an anchor is missing or non-unique, the span
# is inverted, the fragment violates the contract, or --title meets an output
# without exactly one <title> element in its head — never guess spans.
#
# Implementation note: anchor validation happens in resolve_span in the CALLER
# context, never inside a $(...) substitution — a die() inside command
# substitution only exits the subshell, and under an if-condition (errexit
# suspended) the caller would continue with empty line numbers (hit during
# self-test development 2026-11-24).

set -euo pipefail

START_ANCHOR='    <header class="top-bar">'
LEGACY_START_ANCHOR='    <div class="top-bar">'
START_ANCHORS=("$START_ANCHOR" "$LEGACY_START_ANCHOR")
END_ANCHOR='      </main>'
PLACEHOLDER_TITLE='<title>Report Title</title>'
PLACEHOLDER_TOKENS=('Report Title' 'YYYY' 'SUPERB_NAME' 'TODO:')

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

die() {
	echo "ERROR: $*" >&2
	exit 1
}

require_file() {
	[[ -f "$1" ]] || die "not a file: $1"
}

# Resolve the span for $1 into globals span_start/span_end, validating anchors
# in caller context so die() terminates the script, not a subshell.
resolve_span() {
	local template="$1" anchor matches total=0
	span_start=""
	for anchor in "${START_ANCHORS[@]}"; do
		matches="$(grep -c -F -x -- "$anchor" "$template" || true)"
		total=$((total + ${matches:-0}))
		if [[ "${matches:-0}" -eq 1 ]]; then
			span_start="$(grep -n -F -x -- "$anchor" "$template" | cut -d: -f1)"
		fi
	done
	[[ "$total" -eq 1 ]] ||
		die "start anchor not unique/missing in $template (expected exactly one of [${START_ANCHORS[*]}], found $total)"
	matches="$(grep -c -F -x -- "$END_ANCHOR" "$template" || true)"
	[[ "$matches" == "1" ]] ||
		die "end anchor not unique/missing in $template (expected 1, found ${matches:-0}): [$END_ANCHOR]"
	span_start="$(grep -n -F -x -- "$START_ANCHOR" "$template" | cut -d: -f1)"
	span_end="$(grep -n -F -x -- "$END_ANCHOR" "$template" | cut -d: -f1)"
	[[ "$span_start" =~ ^[0-9]+$ && "$span_end" =~ ^[0-9]+$ ]] ||
		die "unresolvable span in $template"
	[[ "$span_start" -lt "$span_end" ]] ||
		die "inverted span in $template: start line $span_start >= end line $span_end"
}

# Print the spliced document for template $1 / fragment $2 to stdout: template
# head, fragment, template tail. span_start/span_end must be resolved already.
emit_splice() {
	head -n "$((span_start - 1))" "$1"
	cat "$2"
	tail -n "+$((span_end + 1))" "$1"
}

# Count every match of extended regex $1 in file $2 (not just matching lines).
count_occurrences() {
	grep -o -E -- "$1" "$2" | wc -l | tr -d ' ' || true
}

# Count the <title> elements of a spliced document's head: the shell lines
# above the span. An SVG <title> inside the body is a tooltip, not the
# document's title, so the body is never counted.
count_head_titles() {
	count_occurrences '<title([[:space:]>])' <(head -n "$((span_start - 1))" "$1")
}

# HTML-escape & < > in stdin — enough for element text content.
html_escape() {
	sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

# stdin -> stdout with the content of the first <title>...</title> element
# replaced by $1 (already HTML-escaped). Only a single-line element is
# rewritten; the caller verifies the result instead of guessing.
retitle() {
	SPLICE_TITLE="$1" awk '
		!done && match($0, /<title[^>]*>/) {
			close_at = index($0, "</title>")
			if (close_at > RSTART) {
				$0 = substr($0, 1, RSTART + RLENGTH - 1) ENVIRON["SPLICE_TITLE"] substr($0, close_at)
				done = 1
			}
		}
		{ print }
	'
}

splice() {
	local template="$1" output="$2" body="$3" title="${4-}"
	require_file "$template"
	require_file "$body"
	resolve_span "$template"

	local last_line
	last_line="$(grep -v '^[[:space:]]*$' "$body" | tail -n 1)"
	[[ "$last_line" == "$END_ANCHOR" ]] ||
		die "body fragment must end on a line exactly matching [$END_ANCHOR] (last non-blank line: [$last_line])"

	if [[ $# -ge 4 ]]; then
		splice_titled "$template" "$output" "$body" "$title"
	else
		emit_splice "$template" "$body" >"$output"
		if grep -q -F -- "$PLACEHOLDER_TITLE" "$output"; then
			echo "WARNING: $output keeps the placeholder $PLACEHOLDER_TITLE; pass --title \"<title>\"" >&2
		fi
	fi
	echo "spliced $template -> $output ($(wc -c <"$body" | tr -d ' ') body bytes; shell lines 1-$((span_start - 1)) and $((span_end + 1))-$(wc -l <"$template" | tr -d ' ') untouched)"
}

# Splice with the document title $4. The shell's <title> line sits above the
# span, so it is rewritten in the output as the document is written.
splice_titled() {
	local template="$1" output="$2" body="$3" title="$4" escaped titles
	[[ -n "$title" ]] || die "--title needs a non-empty document title"
	[[ "$title" != *$'\n'* ]] || die "--title must be a single line"
	escaped="$(html_escape <<<"$title")"
	emit_splice "$template" "$body" | retitle "$escaped" >"$output"
	titles="$(count_head_titles "$output")"
	[[ "$titles" == "1" ]] ||
		die "$output: expected exactly one <title> element in the head, found $titles"
	grep -q -F -- "<title>$escaped</title>" "$output" ||
		die "$output: <title> element not rewritten — it must be a single-line <title>...</title>"
}

# Dispatch the two splice call forms: exactly 3 arguments, or exactly 5 with
# --title as the fourth. Anything else is a usage error.
splice_cli() {
	if [[ $# -eq 3 ]]; then
		splice "$1" "$2" "$3"
	elif [[ $# -eq 5 && "$4" == "--title" ]]; then
		splice "$1" "$2" "$3" "$5"
	else
		die "usage: $0 <template.html> <output.html> <body.html> [--title \"<document title>\"]"
	fi
}

extract() {
	local template="$1"
	require_file "$template"
	resolve_span "$template"
	sed -n "${span_start},${span_end}p" "$template"
}

# Print file $1 with its <style>...</style> block blanked out — one output
# line per input line, so line numbers still address the original file.
strip_style_block() {
	awk '
		{
			line = $0
			if (in_style) {
				if (!match(line, /<\/style>/)) { print ""; next }
				line = substr(line, RSTART + RLENGTH)
				in_style = 0
			}
			if (match(line, /<style[^>]*>/)) {
				prefix = substr(line, 1, RSTART - 1)
				rest = substr(line, RSTART + RLENGTH)
				if (match(rest, /<\/style>/)) line = prefix substr(rest, RSTART + RLENGTH)
				else { line = prefix; in_style = 1 }
			}
			print line
		}
	' "$1"
}

lint_fail() {
	lint_findings=$((lint_findings + 1))
	echo "FAIL $lint_file: $*"
}

# lint_line_finding LINE:TEXT MESSAGE — one finding for a grep -n hit, with the
# offending text cut to 100 characters.
lint_line_finding() {
	local rest="${1#*:}"
	lint_fail "line ${1%%:*}: $2: ${rest:0:100}"
}

# Mechanical checks on the finished report $1. Prints one "FAIL <file>: <finding>"
# line per finding and returns 1; returns 0 when clean.
lint_report() {
	lint_file="$1"
	lint_findings=0
	require_file "$lint_file"

	# a. Placeholder strings outside the stylesheet.
	local token hit text
	for token in "${PLACEHOLDER_TOKENS[@]}"; do
		while IFS= read -r hit; do
			text="${hit#*:}"
			lint_fail "line ${hit%%:*}: placeholder '$token' outside the <style> block: ${text:0:100}"
		done < <(strip_style_block "$lint_file" | grep -n -F -- "$token")
	done

	# b. Every in-page anchor resolves to an id.
	local id
	while IFS= read -r id; do
		grep -q -F -e "id=\"$id\"" -e "id='$id'" "$lint_file" ||
			lint_fail "dangling anchor href=\"#$id\" — no id=\"$id\" in the file"
	done < <(grep -o -E 'href="#[^"]+"' "$lint_file" | sed -e 's/^href="#//' -e 's/"$//' | sort -u)

	# c. One stylesheet, one <main> landmark.
	local count
	count="$(count_occurrences '<style([[:space:]>])' "$lint_file")"
	[[ "$count" -eq 1 ]] || lint_fail "structure: expected exactly one <style> block, found $count"
	count="$(count_occurrences '<main([[:space:]>])' "$lint_file")"
	[[ "$count" -eq 1 ]] || lint_fail "structure: expected exactly one <main> opening tag, found $count"
	count="$(count_occurrences '</main>' "$lint_file")"
	[[ "$count" -eq 1 ]] || lint_fail "structure: expected exactly one </main> closing tag, found $count"

	# d. The report's own skeleton tags close as often as they open.
	local tag opens closes
	for tag in main aside nav; do
		opens="$(count_occurrences "<$tag([[:space:]>])" "$lint_file")"
		closes="$(count_occurrences "</$tag>" "$lint_file")"
		[[ "$opens" -eq "$closes" ]] ||
			lint_fail "unbalanced <$tag>: $opens opening tag(s) vs $closes closing tag(s)"
	done

	# e. No inline style attribute and no inline event handler: a strict CSP
	#    blocks both, and the stylesheet is the one place for presentation.
	local line_no tag level dup
	while IFS= read -r text; do
		lint_line_finding "$text" 'inline style attribute or event handler (move it into the <style> block)'
	done < <(strip_style_block "$lint_file" | grep -n -E '<[a-zA-Z][^>]*[[:space:]](style|on[a-z]+)[[:space:]]*=' || true)

	# f. Every table heading names its scope.
	while IFS= read -r text; do
		lint_line_finding "$text" '<th> without a scope attribute (scope="col" or scope="row")'
	done < <(strip_style_block "$lint_file" | grep -n -o -E '<th[^>]*>' | grep -v -E 'scope=' || true)

	# g. Heading levels never jump by more than one: a reader navigating by
	#    heading would never find the skipped level.
	local prev=0
	while IFS=: read -r line_no tag; do
		level="${tag#<h}"
		level="${level%%[!0-9]*}"
		if [[ "$prev" -eq 0 ]]; then
			[[ "$level" -eq 1 ]] || lint_fail "line $line_no: the first heading must be an <h1> (found h$level)"
		elif [[ "$level" -gt $((prev + 1)) ]]; then
			lint_fail "line $line_no: heading level jumps from h$prev to h$level (use h$((prev + 1)))"
		fi
		prev="$level"
	done < <(strip_style_block "$lint_file" | grep -n -o -E '<h[1-6]([[:space:]>])' || true)

	# h. Ids are unique: every anchor, label and scroll target resolves to the
	#    first one, so a duplicate silently points elsewhere.
	local second_line
	while IFS= read -r dup; do
		second_line="$(grep -n -F -e "id=\"$dup\"" "$lint_file" | sed -n 2p | cut -d: -f1)"
		lint_fail "line ${second_line:-?}: duplicate id=\"$dup\" (anchors and labels resolve to the first one)"
	done < <(grep -o -E 'id="[^"]+"' "$lint_file" | sed -e 's/^id="//' -e 's/"$//' | sort | uniq -d || true)

	# i. Token contrast, fill/ink pairing and the print palette.
	local contrast_sh="$script_dir/../scripts/check-contrast.sh" contrast_out
	[[ -f "$contrast_sh" ]] || die "missing $contrast_sh (it ships beside this script)"
	contrast_out="$(bash "$contrast_sh" "$lint_file" 2>&1 || true)"
	while IFS= read -r text; do
		[[ -n "$text" ]] || continue
		lint_fail "${text#FAIL $lint_file: }"
	done <<<"$contrast_out"

	[[ "$lint_findings" -eq 0 ]] || return 1
}

# lint must fail on $1 with exactly one finding that carries $2, else die with
# $3 (the self-test's planted mutants).
expect_lint_fail() {
	local mutant="$1" needle="$2" what="$3" log="$4"
	if lint_report "$mutant" >"$log"; then
		die "lint must fail on $what (${template##*/})"
	fi
	[[ "$(wc -l <"$log" | tr -d ' ')" -eq 1 && "$(cat "$log")" == *"$needle"* ]] ||
		die "lint must report exactly one finding naming '$needle' on $what: $(cat "$log")"
}

self_test() {
	local tmp fixture_tpl body out expected broken badbody stdout_log stderr_log
	tmp="$(mktemp -d)"
	trap 'rm -rf "$tmp"' RETURN

	bash "$script_dir/../scripts/check-contrast.sh" --self-test ||
		die "scripts/check-contrast.sh --self-test failed"

	fixture_tpl="$tmp/fixture.html"
	cat >"$fixture_tpl" <<EOF
<!doctype html>
<html>
  <head>
    <style>/* shell css */</style>
  </head>
  <body>
$START_ANCHOR
      <span>fixture scaffold</span>
$END_ANCHOR
    </div>
    <script>/* scrollspy */</script>
  </body>
</html>
EOF

	body="$tmp/body.html"
	{
		echo "$START_ANCHOR"
		echo "      <p>report content</p>"
		echo "$END_ANCHOR"
	} >"$body"

	stdout_log="$tmp/stdout.log"
	stderr_log="$tmp/stderr.log"
	out="$tmp/out.html"
	splice "$fixture_tpl" "$out" "$body" >"$stdout_log" 2>"$stderr_log"
	[[ ! -s "$stderr_log" ]] || die "fixture: a shell without a <title> element must not warn: $(cat "$stderr_log")"
	expected="$tmp/expected.html"
	cat >"$expected" <<EOF
<!doctype html>
<html>
  <head>
    <style>/* shell css */</style>
  </head>
  <body>
$START_ANCHOR
      <p>report content</p>
$END_ANCHOR
    </div>
    <script>/* scrollspy */</script>
  </body>
</html>
EOF
	cmp -s "$out" "$expected" || die "fixture: spliced output != expected head+body+tail concatenation"

	extract "$fixture_tpl" | cmp -s - <(sed -n '7,9p' "$fixture_tpl") ||
		die "fixture: --extract did not print exactly the span lines"

	# Failure paths run in subshells: a die() inside them must terminate only
	# the subshell, surfacing as a non-zero if-condition here.
	broken="$tmp/broken.html"
	sed 's/top-bar/no-bar/' "$fixture_tpl" >"$broken"
	if (splice "$broken" "$tmp/x.html" "$body") >/dev/null 2>&1; then
		die "fixture: splice must fail on missing start anchor"
	fi
	sed "s|$END_ANCHOR|      </main>\\n      </main>|" "$fixture_tpl" >"$broken"
	if (splice "$broken" "$tmp/x.html" "$body") >/dev/null 2>&1; then
		die "fixture: splice must fail on duplicate end anchor"
	fi
	badbody="$tmp/badbody.html"
	echo "      <p>fragment that never closes main</p>" >"$badbody"
	if (splice "$fixture_tpl" "$tmp/x.html" "$badbody") >/dev/null 2>&1; then
		die "fixture: splice must fail when fragment does not end on </main>"
	fi

	# The pre-2026-12-19 start anchor still extracts and splices; both forms in
	# one file are refused.
	local legacy_tpl="$tmp/legacy.html" legacy_body="$tmp/legacy-body.html"
	sed "s|$START_ANCHOR|$LEGACY_START_ANCHOR|" "$fixture_tpl" >"$legacy_tpl"
	sed "s|$START_ANCHOR|$LEGACY_START_ANCHOR|" "$body" >"$legacy_body"
	extract "$legacy_tpl" | cmp -s - <(sed "s|$START_ANCHOR|$LEGACY_START_ANCHOR|" <(sed -n '7,9p' "$fixture_tpl")) ||
		die "fixture: --extract must accept the legacy start anchor"
	splice "$legacy_tpl" "$out" "$legacy_body" >/dev/null 2>&1 ||
		die "fixture: splice must accept the legacy start anchor"
	sed "s|$START_ANCHOR|$START_ANCHOR\\n$LEGACY_START_ANCHOR|" "$fixture_tpl" >"$broken"
	if (splice "$broken" "$tmp/x.html" "$body") >/dev/null 2>&1; then
		die "fixture: splice must fail when both start anchor forms are present"
	fi

	# Titled shell: the kit templates carry <title>Report Title</title> on the
	# line before the <style> block, above the span.
	local titled_tpl="$tmp/titled.html" titled_expected="$tmp/titled-expected.html"
	{
		head -n 3 "$fixture_tpl"
		echo "    $PLACEHOLDER_TITLE"
		tail -n +4 "$fixture_tpl"
	} >"$titled_tpl"

	# Without --title the placeholder title survives: stdout and exit status
	# unchanged, exactly one WARNING on stderr.
	splice "$titled_tpl" "$out" "$body" >"$stdout_log" 2>"$stderr_log"
	grep -q -F "WARNING: $out keeps the placeholder $PLACEHOLDER_TITLE; pass --title \"<title>\"" "$stderr_log" ||
		die "fixture: splice without --title must warn about the placeholder title on stderr"
	[[ "$(wc -l <"$stderr_log" | tr -d ' ')" -eq 1 ]] ||
		die "fixture: the placeholder-title warning must be exactly one stderr line: $(cat "$stderr_log")"
	if grep -q -F 'WARNING' "$stdout_log"; then
		die "fixture: the placeholder-title warning must not go to stdout"
	fi
	{
		head -n 3 "$expected"
		echo "    $PLACEHOLDER_TITLE"
		tail -n +4 "$expected"
	} >"$titled_expected"
	cmp -s "$out" "$titled_expected" ||
		die "fixture: splice without --title must keep the shell's title line verbatim"

	# --title rewrites exactly the <title> line, HTML-escaping & < >.
	splice "$titled_tpl" "$out" "$body" "A & B <i>bold</i>" >"$stdout_log" 2>"$stderr_log"
	[[ ! -s "$stderr_log" ]] || die "fixture: --title must not warn: $(cat "$stderr_log")"
	{
		head -n 3 "$expected"
		echo "    <title>A &amp; B &lt;i&gt;bold&lt;/i&gt;</title>"
		tail -n +4 "$expected"
	} >"$titled_expected"
	cmp -s "$out" "$titled_expected" ||
		die "fixture: --title must rewrite exactly the <title> line (escaped), nothing else"

	# --title refuses an output without exactly one <title> element.
	sed "s|$PLACEHOLDER_TITLE|$PLACEHOLDER_TITLE\\n    $PLACEHOLDER_TITLE|" "$titled_tpl" >"$broken"
	if (splice "$broken" "$tmp/x.html" "$body" "T") >/dev/null 2>&1; then
		die "fixture: splice --title must fail on an output with two <title> elements"
	fi

	# --title tolerates SVG <title> tooltips in the body: only the shell's
	# head is counted, and the tooltip stays as written.
	local svgbody="$tmp/svgbody.html"
	{
		echo "$START_ANCHOR"
		echo '      <svg viewBox="0 0 10 10"><title>a tooltip</title><circle cx="5" cy="5" r="4"/></svg>'
		echo "$END_ANCHOR"
	} >"$svgbody"
	if ! (splice "$titled_tpl" "$out" "$svgbody" "A titled report") >"$stdout_log" 2>"$stderr_log"; then
		die "fixture: an SVG <title> tooltip must not trip --title: $(cat "$stderr_log")"
	fi
	[[ ! -s "$stderr_log" ]] ||
		die "fixture: an SVG <title> tooltip must not make --title warn: $(cat "$stderr_log")"
	grep -q -F "<title>A titled report</title>" "$out" ||
		die "fixture: --title must rewrite the document title beside an SVG <title>"
	grep -q -F "<title>a tooltip</title>" "$out" ||
		die "fixture: --title must leave an SVG <title> tooltip untouched"

	# Argument forms: exactly 3, or exactly 5 with --title fourth.
	if (splice_cli "$titled_tpl" "$tmp/x.html" "$body" --title "T" extra) >/dev/null 2>&1; then
		die "fixture: a sixth argument must be a usage error"
	fi
	if (splice_cli "$titled_tpl" "$tmp/x.html" "$body" --title) >/dev/null 2>&1; then
		die "fixture: --title without a title text must be a usage error"
	fi

	# Round-trip identity against every shipped template: extract the span,
	# splice it back unmodified, require byte-identical output. Guards the
	# anchors against template drift.
	local template roundtrip titled clean dangling lint_log checked=0 mutant
	for template in "$script_dir"/report-template*.html; do
		[[ -f "$template" ]] || continue
		roundtrip="$tmp/roundtrip.html"
		extract "$template" >"$body"
		splice "$template" "$roundtrip" "$body" >/dev/null 2>&1
		cmp -s "$template" "$roundtrip" ||
			die "round-trip not byte-identical for $template — anchors drifted from the template scaffold"

		# --title on a shipped shell changes exactly the <title> line.
		titled="$tmp/titled-roundtrip.html"
		splice "$template" "$titled" "$body" "Self-test ${template##*/}" >/dev/null
		grep -q -F "<title>Self-test ${template##*/}</title>" "$titled" ||
			die "--title did not rewrite the <title> line of $template"
		diff <(sed 's|<title>[^<]*</title>|<title>|' "$template") \
			<(sed 's|<title>[^<]*</title>|<title>|' "$titled") >/dev/null ||
			die "--title changed more than the <title> line in $template"

		# Lint. The scaffold's own fill-in slots (YYYY-MM-DD dates, the
		# <h1>Report Title</h1>) are placeholders by design — an author fills
		# them, so the clean-splice fixture does too before the lint judges it.
		clean="$tmp/clean.html"
		sed -e 's/YYYY/2026/g' -e 's/Report Title/Self-test report/g' "$titled" >"$clean"
		lint_report "$clean" || die "lint must pass on a clean splice of $template"

		lint_log="$tmp/lint.log"
		dangling="$tmp/dangling.html"
		sed "s|$END_ANCHOR|      <a href=\"#missing\">dangling</a>\\n$END_ANCHOR|" "$clean" >"$dangling"
		if lint_report "$dangling" >"$lint_log"; then
			die "lint must fail on a dangling href=\"#missing\" (${template##*/})"
		fi
		[[ "$(wc -l <"$lint_log" | tr -d ' ')" -eq 1 ]] ||
			die "lint must report exactly one finding for a dangling anchor: $(cat "$lint_log")"
		grep -q -F 'href="#missing"' "$lint_log" ||
			die "lint finding must name the dangling anchor: $(cat "$lint_log")"

		broken="$tmp/placeholder-title.html"
		sed 's|<title>[^<]*</title>|<title>Report Title</title>|' "$clean" >"$broken"
		if lint_report "$broken" >"$lint_log"; then
			die "lint must fail on a report whose title is still Report Title (${template##*/})"
		fi
		[[ "$(wc -l <"$lint_log" | tr -d ' ')" -eq 1 && "$(cat "$lint_log")" == *"'Report Title'"* ]] ||
			die "lint must report exactly one placeholder finding for the title: $(cat "$lint_log")"

		# One planted mutant per lint leg added 2026-12-19: each must yield
		# exactly one finding that names its defect.
		mutant="$tmp/inline-style.html"
		sed "s|$END_ANCHOR|      <p style=\"color: red\" onclick=\"go()\">styled</p>\\n$END_ANCHOR|" "$clean" >"$mutant"
		expect_lint_fail "$mutant" "inline style attribute or event handler" "an inline style attribute" "$lint_log"

		if grep -q -F '<th scope="col">' "$clean"; then
			mutant="$tmp/th-scope.html"
			sed '0,/<th scope="col">/s//<th>/' "$clean" >"$mutant"
			expect_lint_fail "$mutant" "<th> without a scope attribute" "a <th> without scope" "$lint_log"
		fi

		mutant="$tmp/heading-skip.html"
		sed "s|$END_ANCHOR|      <h1>level probe</h1><h6>skipped levels</h6>\\n$END_ANCHOR|" "$clean" >"$mutant"
		expect_lint_fail "$mutant" "heading level jumps from h1 to h6" "a heading level that skips" "$lint_log"

		mutant="$tmp/duplicate-id.html"
		sed "s|$END_ANCHOR|      <div id=\"summary\"></div>\\n$END_ANCHOR|" "$clean" >"$mutant"
		expect_lint_fail "$mutant" 'duplicate id="summary"' "a duplicate id" "$lint_log"

		mutant="$tmp/fill-without-ink.html"
		sed -E '0,/color: var\(--on-problem\);/s//color: var(--surface);/' "$clean" >"$mutant"
		if lint_report "$mutant" >"$lint_log"; then
			die "lint must fail on a fill whose --on-* ink was swapped for a colour (${template##*/})"
		fi
		grep -q -F 'fill without its ink' "$lint_log" ||
			die "the contrast gate must name the unpaired fill: $(cat "$lint_log")"

		mutant="$tmp/low-contrast.html"
		sed -E 's/--text-faint: rgba\([^)]*\)/--text-faint: rgba(244, 244, 240, 0.2)/' "$clean" >"$mutant"
		if lint_report "$mutant" >"$lint_log"; then
			die "lint must fail on a --text-faint below the contrast floor (${template##*/})"
		fi
		grep -q -F -- '--text-faint on --surface measures' "$lint_log" ||
			die "the contrast gate must name the failing pair: $(cat "$lint_log")"

		checked=$((checked + 1))
	done
	[[ "$checked" -gt 0 ]] ||
		die "no report-template*.html found in $script_dir — round-trip not verified"

	echo "self-test OK: fixture splice/extract/failure paths incl. the legacy anchor, --title rewrite/warning/argument forms/SVG-title tolerance, --lint-report pass/fail with one mutant per leg (placeholders, anchors, structure, inline style, th scope, heading order, ids, fill ink, contrast), contrast self-test, round-trip identity for $checked template(s)"
}

case "${1:-}" in
--extract)
	[[ $# -eq 2 ]] || die "usage: $0 --extract <template.html>"
	extract "$2"
	;;
--lint-report)
	[[ $# -eq 2 ]] || die "usage: $0 --lint-report <file.html>"
	lint_report "$2" || exit 1
	;;
--self-test)
	[[ $# -eq 1 ]] || die "usage: $0 --self-test"
	self_test
	;;
-h | --help | "")
	awk 'NR > 1 { if ($0 ~ /^#/) { sub(/^# ?/, ""); print } else exit }' "${BASH_SOURCE[0]}"
	;;
*)
	splice_cli "$@"
	;;
esac
