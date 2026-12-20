#!/usr/bin/env bash
#
# check-contrast.sh — measure the kit's token contrast and its fill/ink pairing.
#
# WHY THIS EXISTS
#   A contrast ratio is cheap to compute and expensive to notice by eye: the
#   templates shipped faint text below WCAG AA, paper-coloured text on three
#   light fills, and an unstyled in-content link for months, and every gate
#   was green (TODO T237, fixed 2026-12-19). This script turns the palette
#   into numbers a gate can read. It resolves the :root tokens of one finished
#   report and checks three things; any finding prints one
#   "FAIL <file>: <finding>" line and exits 1.
#
# WHAT IS CHECKED
#   1. Token matrix (WCAG 2.2 1.4.3 and 1.4.11): every foreground/background
#      pair the stylesheets actually paint is listed in the awk program below
#      with its floor and its consumers, measured once on screen and once with
#      the print palette. A pair that is not listed is not licensed: add the
#      row when a new rule paints text.
#   2. Fill/ink pairing: a rule whose background is exactly var(--problem),
#      var(--solution), var(--warning), var(--accent) or var(--text) must set
#      color: var(--on-<same>) in the same block. The token, not a colour
#      that happens to pass today, is what keeps the pair correct in the
#      other variant and in print. Two kinds of selector are exempt because
#      they never carry text: the decorative shapes under .hero-shapes and
#      ::before/::after bars.
#   3. Print palette: the @media print block must remap :root, including all
#      five --on-* inks. Without it a dark report prints as light text on
#      white paper, and a reader who forces background graphics gets screen
#      ink on a printed fill.
#
# WHAT IS NOT CHECKED
#   - The computed style of a real browser. A hand-written rule that paints
#     text in an unlisted pair is invisible here, and a token that a report
#     overrides in its own <style> block is judged by that override, which is
#     the point: re-theming is checked, never trusted.
#   - Decorative shapes and the neutral stat-card bar: no text depends on them.
#
# USAGE
#   check-contrast.sh <file.html>...                 check reports or templates
#   check-contrast.sh -                              check the document on stdin
#   check-contrast.sh --table <dark.html> <light.html>
#       print the measured matrix as a markdown table (screen and print
#       columns per file); always exits 0. Regenerates the table in
#       references/wcag-review.md.
#   check-contrast.sh --self-test
#       planted mutants against the shipped templates in ../assets/.
#
# Parser contract: the stylesheet is read as the kit templates are formatted.
#   Comments are stripped, every declaration ends on ; or }, and a colour is
#   #hex, rgb()/rgba(), transparent, var(--token) or
#   color-mix(in srgb, <colour> <pct>%, <colour>). Anything else is reported
#   as unresolvable instead of guessed.

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
label="stdin"

die() {
	echo "ERROR: $*" >&2
	exit 1
}

AWK_PROGRAM=$(
	cat <<'AWK'
function trim(s) {
	gsub(/^[ \t\r]+|[ \t\r]+$/, "", s)
	return s
}
function fail(msg) {
	fails++
	if (mode == "check") print "FAIL " label ": " msg
}
# theme: "all", or the one variant that paints the pair ("dark" or "light").
function add_row(fg, bg, min, tag, theme, where) {
	nrow++
	Rfg[nrow] = fg
	Rbg[nrow] = bg
	Rmin[nrow] = min
	Rtag[nrow] = tag
	Rtheme[nrow] = theme
	Rwhere[nrow] = where
}

# ---- colours travel as "r,g,b,a" -------------------------------------------
function hd(c) {
	return index("0123456789abcdef", tolower(c)) - 1
}
function hexb(h) {
	return hd(substr(h, 1, 1)) * 16 + hd(substr(h, 2, 1))
}
function hex(e) {
	return hexb(substr(e, 2, 2)) "," hexb(substr(e, 4, 2)) "," hexb(substr(e, 6, 2)) ",1"
}
function hex3(e) {
	return hd(substr(e, 2, 1)) * 17 "," hd(substr(e, 3, 1)) * 17 "," hd(substr(e, 4, 1)) * 17 ",1"
}
function rgba_(e, p, n, i) {
	sub(/^rgba?\(/, "", e)
	sub(/\)$/, "", e)
	n = split(e, p, ",")
	for (i = 1; i <= n; i++) p[i] = trim(p[i])
	if (n == 3) p[4] = 1
	if (p[1] !~ /^[0-9.]+$/ || p[2] !~ /^[0-9.]+$/ || p[3] !~ /^[0-9.]+$/ || p[4] !~ /^[0-9.]+$/) return "ERR"
	return p[1] "," p[2] "," p[3] "," p[4]
}
function match_paren(s, d, i) {
	d = 0
	for (i = 1; i <= length(s); i++) {
		if (substr(s, i, 1) == "(") d++
		if (substr(s, i, 1) == ")") {
			d--
			if (d == 0) return substr(s, 1, i)
		}
	}
	return s
}
function parse_part(s, rest, pct) {
	s = trim(s)
	if (s ~ /^(var|color-mix)\(/) {
		PEXPR = match_paren(s)
		rest = trim(substr(s, length(PEXPR) + 1))
	} else {
		PEXPR = s
		rest = ""
		sub(/[ \t].*$/, "", PEXPR)
		rest = trim(substr(s, length(PEXPR) + 1))
	}
	pct = rest
	sub(/%$/, "", pct)
	return (pct ~ /^[0-9.]+$/) ? pct / 100 : 0.5
}
function mixc(ca, cb, pa, A, B, pb, oa) {
	split(ca, A, ",")
	split(cb, B, ",")
	pb = 1 - pa
	oa = pa * A[4] + pb * B[4]
	if (oa <= 0) return "0,0,0,0"
	return (pa * A[4] * A[1] + pb * B[4] * B[1]) / oa "," (pa * A[4] * A[2] + pb * B[4] * B[2]) / oa "," (pa * A[4] * A[3] + pb * B[4] * B[3]) / oa "," oa
}
function split_top(s, parts, i, c, d, cur, n) {
	d = 0
	cur = ""
	n = 0
	for (i = 1; i <= length(s); i++) {
		c = substr(s, i, 1)
		if (c == "(") d++
		if (c == ")") d--
		if (c == "," && d == 0) {
			parts[++n] = cur
			cur = ""
		} else cur = cur c
	}
	if (trim(cur) != "") parts[++n] = cur
	return n
}
function cmix(e, up, depth, body, a, b, pa, pb) {
	body = trim(e)
	sub(/^color-mix\(/, "", body)
	sub(/\)$/, "", body)
	sub(/^[^,]*,/, "", body)
	if (split_top(body, PARTS) != 2) return "ERR"
	pa = parse_part(PARTS[1])
	a = resolve(PEXPR, up, depth + 1)
	pb = parse_part(PARTS[2])
	b = resolve(PEXPR, up, depth + 1)
	if (a == "ERR" || b == "ERR" || pa + pb <= 0) return "ERR"
	return mixc(a, b, pa / (pa + pb))
}
function val(name, up, key) {
	key = (name ~ /^--/) ? name : "--" name
	if (up && (key in ptok)) return ptok[key]
	if (key in tok) return tok[key]
	return ""
}
function resolve(e, up, depth, inner) {
	e = trim(e)
	if (depth > 16) return "ERR"
	if (e ~ /^var\(--[a-zA-Z0-9-]+\)$/) {
		inner = e
		sub(/^var\(/, "", inner)
		sub(/\)$/, "", inner)
		if (val(inner, up) == "") return "ERR"
		return resolve(val(inner, up), up, depth + 1)
	}
	if (e ~ /^#[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]$/) return hex(e)
	if (e ~ /^#[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]$/) return hex3(e)
	if (e ~ /^rgba?\(/) return rgba_(e)
	if (e == "transparent") return "0,0,0,0"
	if (e ~ /^color-mix\(/) return cmix(e, up, depth)
	return "ERR"
}
function resolve_tok(name, up, side, v, c) {
	v = val(name, up)
	if (v == "") {
		fail("token --" name " is not defined (" side " palette)")
		return "ERR"
	}
	c = resolve(v, up, 0)
	if (c == "ERR") {
		fail("token --" name " cannot be resolved from [" v "] (" side " palette)")
		return "ERR"
	}
	return c
}
function code_ground(up) {
	if (up || prebg == "") return "var(--surface)"
	return prebg
}
function resolve_bg(spec, up, side, parts, n) {
	if (spec == "codebg") return resolve(code_ground(up), up, 0)
	if (spec ~ /^mix\(/) {
		sub(/^mix\(/, "", spec)
		sub(/\)$/, "", spec)
		n = split(spec, parts, ",")
		if (n != 3 || parts[2] !~ /^[0-9]+$/) return "ERR"
		if (resolve_tok(parts[1], up, side) == "ERR" || resolve_tok(parts[3], up, side) == "ERR") return "ERR"
		return mixc(resolve_tok(parts[1], up, side), resolve_tok(parts[3], up, side), parts[2] / 100)
	}
	return resolve_tok(spec, up, side)
}
function over(fg, bg, F, B) {
	split(fg, F, ",")
	split(bg, B, ",")
	return F[4] * F[1] + (1 - F[4]) * B[1] "," F[4] * F[2] + (1 - F[4]) * B[2] "," F[4] * F[3] + (1 - F[4]) * B[3] ",1"
}
function lum(c, A, i, v, s) {
	split(c, A, ",")
	s = 0
	for (i = 1; i <= 3; i++) {
		v = A[i] / 255
		v = (v <= 0.03928) ? v / 12.92 : ((v + 0.055) / 1.055) ^ 2.4
		s += W[i] * v
	}
	return s
}
function ratio(fg, bg, l1, l2) {
	l1 = lum(fg) + 0.05
	l2 = lum(bg) + 0.05
	return (l1 > l2) ? l1 / l2 : l2 / l1
}
function bglabel(spec, parts) {
	if (spec == "codebg") return "the code ground"
	if (spec ~ /^mix\(/) {
		sub(/^mix\(/, "", spec)
		split(spec, parts, ",")
		return "mix(--" parts[1] " " parts[2] "%, --" parts[3] ")"
	}
	return "--" spec
}
function eval_row(i, up, side, fgc, bgc, r) {
	side = up ? "print" : "screen"
	fgc = resolve_tok(Rfg[i], up, side)
	bgc = resolve_bg(Rbg[i], up, side)
	if (fgc == "ERR" || bgc == "ERR") return "ERR"
	r = ratio(over(fgc, bgc), bgc)
	if (r + 0.005 < Rmin[i]) fail("--" Rfg[i] " on " bglabel(Rbg[i]) " measures " sprintf("%.2f", r) ":1 in " side ", below the " Rmin[i] ":1 floor (" Rwhere[i] ")")
	return sprintf("%.2f", r)
}

# ---- stylesheet tokenizer ----------------------------------------------------
function classify(text, t) {
	t = trim(text)
	if (t ~ /^@media/) return "media"
	if (t == ":root" || t == "html") return "root"
	return "rule"
}
function record_token(text, p, v) {
	p = text
	sub(/:.*$/, "", p)
	v = text
	sub(/^[^:]*:/, "", v)
	p = trim(p)
	v = trim(v)
	if (p !~ /^--/) return
	if (ctx_print) ptok[p] = v
	else {
		tok[p] = v
		order[++ntok] = p
	}
}
function decl(text) {
	text = trim(text)
	if (text == "") return
	if (in_rule) {
		rcount++
		rprop[rcount] = tolower(substr(text, 1, index(text, ":") - 1))
		rval[rcount] = trim(substr(text, index(text, ":") + 1))
		sub(/!important$/, "", rval[rcount])
	} else if (depth > 0 && kind[depth] == "root") record_token(text)
}
function flush_rule(i, fill, want) {
	if (ctx_print) return
	if (rsel == "pre") {
		for (i = 1; i <= rcount; i++) if (rprop[i] == "background") prebg = rval[i]
	}
	fill = ""
	for (i = 1; i <= rcount; i++) if (rprop[i] == "background" && rval[i] ~ /^var\(--(problem|solution|warning|accent|text)\)$/) fill = rval[i]
	if (fill == "" || rsel ~ /\.hero-shapes|::(before|after|marker)/) return
	sub(/^var\(--/, "", fill)
	sub(/\)$/, "", fill)
	want = "var(--on-" fill ")"
	for (i = 1; i <= rcount; i++) if (rprop[i] == "color" && rval[i] == want) return
	fillmsg[++nfill] = "fill without its ink: \"" rsel "\" fills with var(--" fill ") but does not set color: " want " in the same block"
}
function recompute_print(d) {
	ctx_print = 0
	for (d = 1; d <= depth; d++) if (media_print[d]) ctx_print = 1
}
{
	line = $0
	n = length(line)
	for (i = 1; i <= n; i++) {
		c = substr(line, i, 1)
		if (c == "{") {
			depth++
			kind[depth] = classify(buf)
			media_print[depth] = (kind[depth] == "media" && buf ~ /print/) ? 1 : 0
			recompute_print()
			if (kind[depth] == "rule") {
				in_rule = 1
				rsel = buf
				gsub(/[ \t\r]+/, " ", rsel)
				rsel = trim(rsel)
				rcount = 0
			}
			buf = ""
		} else if (c == "}") {
			decl(buf)
			if (in_rule) {
				flush_rule()
				in_rule = 0
			}
			delete media_print[depth]
			delete kind[depth]
			depth--
			recompute_print()
			buf = ""
		} else if (c == ";") {
			decl(buf)
			buf = ""
		} else buf = buf c
	}
	buf = buf " "
}

BEGIN {
	split("0.2126 0.7152 0.0722", W, " ")
	fails = 0
	ntok = 0
	nfill = 0
	nrow = 0
	depth = 0
	in_rule = 0
	prebg = ""
	add_row("text", "surface", 4.5, "b", "all", "body copy, table cells")
	add_row("text", "surface-raised", 4.5, "b", "all", "cards, issue cards, callouts")
	add_row("text", "surface-sunken", 4.5, "b", "all", "inline code, neutral tags")
	add_row("text-muted", "surface", 4.5, "b", "all", "secondary prose, sidebar links")
	add_row("text-muted", "surface-raised", 4.5, "b", "all", "card prose, neutral badges")
	add_row("text-faint", "surface", 4.5, "b", "all", "footer, arrows, meta lines")
	add_row("text-faint", "surface-raised", 4.5, "b", "all", "table headings, stat labels, issue locations")
	add_row("accent", "surface", 4.5, "b", "all", "in-content links, section numerals, eyebrow")
	add_row("accent", "surface-raised", 4.5, "b", "all", "links inside cards")
	add_row("accent", "surface-sunken", 4.5, "s", "all", "diagram root node")
	add_row("problem", "surface", 4.5, "b", "all", "outlined badges, negative verdicts")
	add_row("problem", "surface-raised", 4.5, "b", "all", "outlined badges inside cards")
	add_row("problem", "surface-sunken", 4.5, "s", "all", "unwanted dependency, zebra rows")
	add_row("solution", "surface", 4.5, "b", "all", "strength checks, positive verdicts")
	add_row("solution", "surface-raised", 4.5, "b", "all", "outlined badges inside cards")
	add_row("solution", "surface-sunken", 4.5, "s", "all", "wanted dependency, zebra rows")
	add_row("warning-ink", "surface", 4.5, "b", "all", "warning stripes, warning badge text")
	add_row("warning-ink", "surface-raised", 4.5, "b", "all", "warning card and callout stripes")
	add_row("border-strong", "surface", 3, "b", "all", "heading rules, card stripes, stat bars")
	add_row("border-strong", "surface-raised", 3, "b", "all", "card stripes, table heading rule")
	add_row("on-problem", "problem", 4.5, "s", "all", "severity chips, badges, nodes, score tiles")
	add_row("on-solution", "solution", 4.5, "s", "all", "severity chips, badges, nodes, score tiles")
	add_row("on-warning", "warning", 4.5, "s", "all", "severity chips, badges, score tiles")
	add_row("on-accent", "accent", 4.5, "s", "all", "hero badge, core node, text selection")
	add_row("on-text", "text", 4.5, "s", "all", "top bar, light code blocks and table heads")
	add_row("warning", "codebg", 4.5, "b", "all", "links inside code blocks")
	add_row("text-faint", "mix(problem,8,surface-raised)", 4.5, "s", "dark", "locations inside problem cards")
	add_row("text-faint", "mix(solution,8,surface-raised)", 4.5, "s", "dark", "locations inside solution cards")
	add_row("text-faint", "mix(warning,8,surface-raised)", 4.5, "s", "dark", "locations inside warning cards")
	add_row("text-faint", "mix(solution,10,surface-raised)", 4.5, "s", "all", "teal callout")
	add_row("text-faint", "mix(warning,10,surface-raised)", 4.5, "s", "dark", "amber callout")
	add_row("text-faint", "mix(warning,18,surface-raised)", 4.5, "s", "light", "amber callout")
}
END {
	if (ntok == 0) fail("no kit tokens: the <style> block defines no :root custom properties")
	for (i = 1; i <= nfill; i++) fail(fillmsg[i])
	if (ntok == 0 || ("--surface" in ptok) == 0) fail("no print palette: the @media print block must remap :root (a dark report would print light text on white paper)")
	nprint = split("surface text text-muted text-faint on-problem on-solution on-warning on-accent on-text", need_print, " ")
	for (i = 1; i <= nprint; i++) if (ntok && ("--" need_print[i] in ptok) == 0) fail("print palette does not remap --" need_print[i])
	for (i = 1; i <= ntok; i++) if (order[i] ~ /^--code-/) add_row(substr(order[i], 3), "codebg", 4.5, "b", "all", "syntax highlighting")
	theme = ("--color-paper" in tok) ? "light" : "dark"
	for (i = 1; i <= nrow; i++) {
		if (Rtheme[i] != "all" && Rtheme[i] != theme) continue
		screen = (Rtag[i] == "p") ? "-" : eval_row(i, 0)
		printed = (Rtag[i] == "s") ? "-" : eval_row(i, 1)
		if (mode == "table") print "ROW\t" Rfg[i] " on " Rbg[i] "\t" Rmin[i] "\t" Rwhere[i] "\t" screen "\t" printed
	}
	if (fails && mode == "check") exit 1
}
AWK
)

# measure MODE — read one HTML document on stdin and run the two passes: the
# first extracts the <style> content without comments, the second measures.
measure() {
	awk '
		BEGIN { instyle = 0; incomment = 0 }
		{
			line = $0
			if (!instyle) {
				if (line !~ /<style/) next
				instyle = 1
				sub(/^.*<style[^>]*>/, "", line)
			}
			if (incomment) {
				if (line !~ /\*\//) next
				line = substr(line, index(line, "*/") + 2)
				incomment = 0
			}
			while (match(line, /\/\*/)) {
				prefix = substr(line, 1, RSTART - 1)
				rest = substr(line, RSTART + RLENGTH)
				if (rest ~ /\*\//) line = prefix substr(rest, index(rest, "*/") + 2)
				else {
					line = prefix
					incomment = 1
					break
				}
			}
			if (line ~ /<\/style>/) {
				sub(/<\/style>.*/, "", line)
				instyle = 0
			}
			print line
		}
	' | awk -v mode="$1" -v label="$label" "$AWK_PROGRAM"
}

# expect_fail NEEDLE WHAT — the document on stdin must fail with a finding
# that carries NEEDLE.
expect_fail() {
	local needle="$1" what="$2" out
	label="mutant"
	out="$(measure check || true)"
	[[ "$out" == *"FAIL mutant: "* ]] || die "self-test: $what must fail"
	[[ "$out" == *"$needle"* ]] || die "self-test: $what must be named in the finding: $out"
}

self_test() {
	local assets="$script_dir/../assets" dark light f
	dark="$assets/report-template.html"
	light="$assets/report-template-editorial.html"
	for f in "$dark" "$light"; do
		[[ -f "$f" ]] || die "self-test: shipped template not found: $f"
		label="${f##*/}"
		measure check <"$f" >/dev/null || die "self-test: shipped template must pass: $f"
	done
	expect_fail "--text-faint on --surface measures" "a lowered --text-faint" < <(sed -E 's/--text-faint: rgba\([^)]*\)/--text-faint: rgba(244, 244, 240, 0.2)/' "$dark")
	expect_fail "fill without its ink" "a fill whose ink was reverted" < <(sed 's/color: var(--on-problem);/color: var(--surface);/' "$light")
	expect_fail "no print palette" "a removed print block" < <(awk '/@media print/ { skip = 1; next } skip && /^      }$/ { skip = 0; next } !skip' "$light")
	expect_fail "token --warning-ink is not defined" "a removed token" < <(sed '/^[[:space:]]*--warning-ink: /d' "$dark")
	expect_fail "token --surface-sunken cannot be resolved" "an unresolvable colour" < <(sed 's/--color-graphite-3: #16161a;/--color-graphite-3: hsl(240, 10%, 8%);/' "$dark")
	# --table: the second screen/print column pair appears only with a second
	# file, and both files report the same pairs. A single file crashed on an
	# unbound variable until 2026-12-19.
	table_one="$(table "$dark")" || die "self-test: --table with one file must exit 0"
	[[ "$(awk -F'|' 'NR == 1 { print NF - 2 }' <<<"$table_one")" == "5" ]] ||
		die "self-test: --table with one file must print five columns"
	table_two="$(table "$dark" "$light")" || die "self-test: --table with two files must exit 0"
	[[ "$(awk -F'|' 'NR == 1 { print NF - 2 }' <<<"$table_two")" == "7" ]] ||
		die "self-test: --table with two files must print seven columns"
	[[ "$(grep -c '^| `' <<<"$table_one")" -gt 0 && "$(grep -c '^| `' <<<"$table_one")" -eq "$(grep -c '^| `' <<<"$table_two")" ]] ||
		die "self-test: --table must print the same number of pairs for one and two files"
	echo "self-test OK: both shipped templates pass; lowered --text-faint, reverted fill ink, missing print palette, missing token and unresolvable colour each fail by name; --table prints five columns for one file and seven for two"
}

# table FILE... — one row per matrix line, one screen and one print column
# per file.
table() {
	local first second
	label="${1##*/}"
	first="$(measure table <"$1")"
	second=""
	if [[ $# -ge 2 ]]; then
		label="${2##*/}"
		second="$(measure table <"$2")"
	fi
	# The second screen/print pair of columns appears only with a second file.
	awk -F'\t' -v n="${1##*/}" -v m="${2:-one file}" -v two="$([[ $# -ge 2 ]] && echo 1 || echo 0)" '
		NR == FNR {
			if (NF == 6) { s1[$2] = $5; p1[$2] = $6; order[++c] = $2; MIN[$2] = $3; WHERE[$2] = $4 }
			next
		}
		{ if (NF == 6) { s2[$2] = $5; p2[$2] = $6 } }
		END {
			line = "| Pair | Floor | Consumers | " n " screen | " n " print |"
			if (two) line = line " " m " screen | " m " print |"
			print line
			line = "| ---- | ----- | --------- | --- | --- |"
			if (two) line = line " --- | --- |"
			print line
			for (i = 1; i <= c; i++) {
				k = order[i]
				line = "| `" k "` | " MIN[k] " | " WHERE[k] " | " s1[k] " | " p1[k] " |"
				if (two) line = line " " ((k in s2) ? s2[k] : "-") " | " ((k in p2) ? p2[k] : "-") " |"
				print line
			}
		}
	' <(printf '%s\n' "$first") <(printf '%s\n' "$second")
}

case "${1:-}" in
--self-test)
	[[ $# -eq 1 ]] || die "usage: $0 --self-test"
	self_test
	;;
--table)
	[[ $# -ge 2 && $# -le 3 ]] || die "usage: $0 --table <dark.html> [light.html]"
	shift
	table "$@"
	;;
-h | --help | "")
	awk 'NR > 1 { if ($0 ~ /^#/) { sub(/^# ?/, ""); print } else exit }' "${BASH_SOURCE[0]}"
	;;
*)
	status=0
	for f in "$@"; do
		if [[ "$f" == "-" ]]; then
			label="stdin"
			measure check || status=1
		elif [[ -f "$f" ]]; then
			label="$f"
			measure check <"$f" || status=1
		else
			echo "FAIL $f: not a file" >&2
			status=1
		fi
	done
	exit "$status"
	;;
esac
