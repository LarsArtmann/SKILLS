#!/usr/bin/env bash
#
# check-report-citations.sh — print every path:line citation in a report against the real files.
#
# WHY THIS EXISTS
#   Kit reports cite source locations as `path:line`. Lines drift when code
#   moves above the citation, and cited files get renamed or deleted. This
#   script re-reads each cited location and prints the cited line(s) verbatim,
#   so the author sees exactly what a reader will find — before the report is
#   called done.
#
# USAGE
#   check-report-citations.sh [--project DIR] [--root-base DIR] [--roots NAME=DIR[,NAME=DIR ...]] <report.md | report.html> [...]
#   check-report-citations.sh --self-test
#       Report paths are relative to the cwd. HTML reports have tags stripped
#       (sed) before extraction; Markdown is scanned as-is.
#       --project DIR     project root for bare paths (`cmd/bn/csvutil.go:207`).
#                         Use it for a library report of another project: without
#                         it, those paths resolve only when the cwd is the project.
#       --root-base DIR   directory of sibling repositories. Default: $HOME/projects
#                         when that directory exists. Library reports cite other
#                         repositories by a leading name (`go-daemon/sse.go:42`),
#                         which the report's own directory cannot resolve.
#       --roots NAME=DIR  a first path segment NAME resolves under DIR. Repeatable;
#                         a comma-separated list is accepted. Wins over the root base.
#       --self-test       hermetic probes on fixtures under mktemp -d: one `ok`
#                         line per probe, exit 0 only when all pass.
#
# CITATION FORMS
#   path:line   path:line-line   path:line–line   path:line..line   path:line,col
#   A range starts after a hyphen, an en dash (U+2013) or two dots. The path
#   must contain a slash or a dot, so times (10:30) and ratios (16:9) are not
#   matched; the line part must be digits.
#
# RESOLUTION (first existing file wins)
#   1. the report's directory
#   2. --project DIR: a bare path (no leading mapped name) resolves under DIR
#   3. the cwd
#   4. --roots: the first path segment is a mapped NAME
#   5. the root base: the first path segment is a directory under it
#      (`go-daemon/sse.go` resolves to $HOME/projects/go-daemon/sse.go)
#   6. the subject root: a report <lib>.md cites its own library with bare
#      paths (`stream.go:83`), resolved under the --roots entry named <lib>
#      or under <root-base>/<lib>/
#   A citation resolved through --project, --roots, the root base or the
#   subject root also prints `resolved: <file> (<step>)`, so the reader sees
#   which checkout was read.
#
# OUTPUT
#   stdout: per unique citation, the citation itself, then the cited line(s)
#           verbatim, each prefixed with its line number. Failures print
#           MISSING FILE or LINE OUT OF RANGE (file has N lines).
#   stderr: human counts only.
#   exit 0  every citation resolved (self-test: every probe passed)
#   exit 1  at least one citation did not resolve (self-test: a probe failed)
#   exit 2  usage error
#
# Implementation note: line numbers reach awk only after the anchored split
# regex and a ^[0-9]+$ re-check in parse_citation, so they are plain digits.

set -euo pipefail

# U+2013 EN DASH as raw UTF-8 bytes: the source stays ASCII, and the dash is
# data (a range separator in reports), never prose.
EN_DASH=$'\xe2\x80\x93'
# Extraction (grep -E): path, first line, an optional range, an optional column.
# The separators form an alternation, not a bracket, so the three bytes of the
# en dash also match in a C locale.
CITE_RE='[A-Za-z0-9_./-]+:[0-9]+((-|'"$EN_DASH"'|\.\.)[0-9]+)?(,[0-9]+)?'
# Split (bash =~): 1 path, 2 first line, 3 range with its separator, 4 column.
CITE_SPLIT_RE='^([^:]+):([0-9]+)((-|'"$EN_DASH"'|\.\.)[0-9]+)?(,[0-9]+)?$'

die_usage() {
	echo "ERROR: $*" >&2
	echo "usage: $0 [--project DIR] [--root-base DIR] [--roots NAME=DIR[,NAME=DIR ...]] <report.md | report.html> [...]" >&2
	echo "       $0 --self-test" >&2
	exit 2
}

project_dir=""
root_base=""
root_names=()
root_dirs=()

# add_roots LIST: record NAME=DIR pairs (one, or comma-separated) in
# root_names / root_dirs (globals). A directory that does not exist is a usage
# error: a typo would otherwise turn every citation of that root into MISSING FILE.
add_roots() {
	local list="$1" item name dir
	local -a items
	[[ -n $list ]] || die_usage "--roots needs NAME=DIR"
	IFS=',' read -r -a items <<<"$list"
	for item in "${items[@]}"; do
		[[ $item == *=* ]] || die_usage "--roots needs NAME=DIR, got: $item"
		name="${item%%=*}"
		dir="${item#*=}"
		[[ $name =~ ^[^/=]+$ && -n $dir ]] || die_usage "--roots needs NAME=DIR, got: $item"
		[[ -d $dir ]] || die_usage "--roots directory does not exist: $dir"
		root_names+=("$name")
		root_dirs+=("$(cd "$dir" && pwd)")
	done
}

# Print the report content to strip citations from: HTML gets its tags removed
# and its en-dash entities decoded, so a range written as 3&ndash;6 or 3&#8211;6
# in HTML is found like 3–6 in Markdown.
report_text() {
	local report="$1"
	if [[ $report == *.html || $report == *.htm ]]; then
		sed -e 's/<[^>]*>//g' -e "s/&ndash;/$EN_DASH/g" -e "s/&#8211;/$EN_DASH/g" -e "s/&#x2013;/$EN_DASH/g" -- "$report"
	else
		cat -- "$report"
	fi
}

# Split one citation into cite_path / cite_start / cite_end (globals).
parse_citation() {
	local cite="$1" range
	cite_path="" cite_start="" cite_end=""
	[[ $cite =~ $CITE_SPLIT_RE ]] || return 1
	cite_path="${BASH_REMATCH[1]}"
	cite_start="${BASH_REMATCH[2]}"
	range="${BASH_REMATCH[3]}"
	# Strip the separator (-, en dash or ..) in front of the last line number.
	cite_end="${range//[^0-9]/}"
	[[ $cite_start =~ ^[0-9]+$ ]] || return 1
	[[ -z $range || $cite_end =~ ^[0-9]+$ ]] || return 1
	[[ $cite_path == */* || $cite_path == *.* ]] || return 1
	[[ $cite_path =~ [A-Za-z] ]] || return 1
	return 0
}

# Resolve cite_path against the report's directory, --project, the cwd,
# --roots, the root base and the subject root (in that order); sets
# resolved_file and resolved_step (globals; resolved_step is empty for the
# report directory and the cwd), returns 1 when no candidate exists.
resolve_cited_file() {
	local report_dir="$1" report_stem="$2" head rest i candidate
	resolved_step=""
	if [[ -f "$report_dir/$cite_path" ]]; then
		resolved_file="$report_dir/$cite_path"
		return 0
	fi
	if [[ -n $project_dir && -f "$project_dir/$cite_path" ]]; then
		resolved_file="$project_dir/$cite_path"
		resolved_step="--project"
		return 0
	fi
	if [[ -f $cite_path ]]; then
		resolved_file="$cite_path"
		return 0
	fi
	head="${cite_path%%/*}"
	rest="${cite_path#"$head"/}"
	# --roots: NAME=DIR. The explicit mapping wins over the root base.
	for i in "${!root_names[@]}"; do
		if [[ $cite_path == */* && $head == "${root_names[$i]}" && -f "${root_dirs[$i]}/$rest" ]]; then
			resolved_file="${root_dirs[$i]}/$rest"
			resolved_step="--roots $head"
			return 0
		fi
	done
	# Root base: the first path segment names a directory under it.
	if [[ -n $root_base && $cite_path == */* && -f "$root_base/$cite_path" ]]; then
		resolved_file="$root_base/$cite_path"
		resolved_step="root base"
		return 0
	fi
	# Subject root: a report <lib>.md cites its own library by bare paths.
	for i in "${!root_names[@]}"; do
		if [[ $report_stem == "${root_names[$i]}" && -f "${root_dirs[$i]}/$cite_path" ]]; then
			resolved_file="${root_dirs[$i]}/$cite_path"
			resolved_step="--roots $report_stem, subject root"
			return 0
		fi
	done
	if [[ -n $root_base && -f "$root_base/$report_stem/$cite_path" ]]; then
		resolved_file="$root_base/$report_stem/$cite_path"
		resolved_step="root base, subject root $report_stem"
		return 0
	fi
	return 1
}

# self_test SCRIPT: hermetic probes against fixtures under mktemp -d. Every
# run gets a fixture HOME, so the real $HOME/projects never leaks in; the one
# probe of the default sets a fixture HOME that does carry projects/. Prints
# one `ok` line per probe; returns 1 when any probe fails. Fixtures go to
# `trash` when it exists, else stay where mktemp put them (never rm).
self_test() {
	local self="$1"
	local tmp reports_dir probe_home probes_passed=0 probes_failed=0
	local got_exit got_stdout got_stderr probe_ok
	tmp="$(mktemp -d)" || return 1
	tmp="$(cd "$tmp" && pwd)"
	reports_dir="$tmp/repo/docs/review"
	probe_home="$tmp/home"

	# Fixture tree: repo/ is the cwd and holds the reports under docs/review/;
	# projects/ is the root base (libx, and subj for the subject-root probes);
	# elsewhere/ holds the --roots targets; else-proj/ is the --project target
	# with its report in else-docs/ (a third directory, and the cwd holds no
	# src/); home-default/projects/ serves the default-root-base probe.
	mkdir -p "$tmp/home" "$tmp/home-default/projects/libx/pkg" \
		"$tmp/projects/libx/pkg" "$tmp/projects/subj" "$tmp/empty" \
		"$tmp/elsewhere/libx/pkg" "$tmp/elsewhere/other/pkg" \
		"$reports_dir" "$tmp/repo/pkg" "$tmp/else-proj/src" "$tmp/else-docs"
	for word in one two three four five; do
		echo "line $word"
	done >"$tmp/repo/pkg/x.go"
	printf 'old one\nold two\nold three\n' >"$tmp/projects/libx/pkg/old.go"
	printf 'new one\nnew two\n' >"$tmp/elsewhere/libx/pkg/old.go"
	for n in 1 2 3 4 5 6 7 8 9 10 11 12; do
		echo "lib line $n"
	done >"$tmp/elsewhere/libx/pkg/x.go"
	printf 'other line 1\nother line 2\n' >"$tmp/elsewhere/other/pkg/x.go"
	printf 'default line 1\ndefault line 2\n' >"$tmp/home-default/projects/libx/pkg/x.go"
	for n in 1 2 3 4 5; do
		echo "subject line $n"
	done >"$tmp/projects/subj/bare.go"
	printf 'main one\nmain two\nmain three\n' >"$tmp/else-proj/src/main.go"

	# report NAME TEXT: write one fixture report.
	report() {
		printf '%s' "$2" >"$reports_dir/$1"
	}

	# check LABEL WANT_EXIT WANT_STDERR WANT_STDOUT -- [SCRIPT_ARGS...]: run
	# the script from the fixture repo with the fixture HOME. WANT_STDERR is a
	# fragment of the stderr count line; WANT_STDOUT is the whole of stdout.
	check() {
		local label="$1" want_exit="$2" want_stderr="$3" want_stdout="$4"
		shift 4
		[[ ${1:-} == -- ]] && shift
		got_exit=0
		(
			cd "$tmp/repo" && HOME="$probe_home" bash "$self" "$@" >"$tmp/stdout" 2>"$tmp/stderr"
		) || got_exit=$?
		probe_ok=true
		if [[ $got_exit -ne $want_exit ]]; then
			echo "  probe $label: exit $got_exit, want $want_exit"
			probe_ok=false
		fi
		got_stdout="$(cat "$tmp/stdout")"
		if [[ $got_stdout != "$want_stdout" ]]; then
			echo "  probe $label: stdout differs (< expected, > got)"
			diff <(printf '%s\n' "$want_stdout") "$tmp/stdout" | sed 's/^/    /' || true
			probe_ok=false
		fi
		got_stderr="$(cat "$tmp/stderr")"
		if [[ $got_stderr != *"$want_stderr"* ]]; then
			echo "  probe $label: stderr lacks [$want_stderr], got: $got_stderr"
			probe_ok=false
		fi
		if [[ $probe_ok == true ]]; then
			echo "ok $label"
			probes_passed=$((probes_passed + 1))
		else
			echo "FAIL $label"
			probes_failed=$((probes_failed + 1))
		fi
	}

	local five_lines='2: line two
3: line three
4: line four'

	report r.md $'see pkg/x.go:3\n'
	check "existing file in range" 0 "1 unique, 1 resolved, 0 failed" $'pkg/x.go:3\n3: line three' -- docs/review/r.md

	report r.md $'see pkg/nope.go:1\n'
	check "missing file" 1 "1 unique, 0 resolved, 1 failed" $'pkg/nope.go:1\nMISSING FILE' -- docs/review/r.md

	report r.md $'see pkg/x.go:9\n'
	check "line out of range" 1 "1 unique, 0 resolved, 1 failed" $'pkg/x.go:9\nLINE OUT OF RANGE (file has 5 lines)' -- docs/review/r.md

	report r.md $'see pkg/x.go:4-9\n'
	check "range end out of range" 1 "1 unique, 0 resolved, 1 failed" $'pkg/x.go:4-9\nLINE OUT OF RANGE (file has 5 lines)' -- docs/review/r.md

	report r.md $'see pkg/x.go:2-4\n'
	check "range with hyphen" 0 "1 unique, 1 resolved, 0 failed" $'pkg/x.go:2-4\n'"$five_lines" -- docs/review/r.md

	report r.md "see pkg/x.go:2${EN_DASH}4"$'\n'
	check "range with en dash" 0 "1 unique, 1 resolved, 0 failed" "pkg/x.go:2${EN_DASH}4"$'\n'"$five_lines" -- docs/review/r.md

	report r.md $'see pkg/x.go:2..4\n'
	check "range with two dots" 0 "1 unique, 1 resolved, 0 failed" $'pkg/x.go:2..4\n'"$five_lines" -- docs/review/r.md

	report r.md $'see pkg/x.go:3,7\n'
	check "line,col form" 0 "1 unique, 1 resolved, 0 failed" $'pkg/x.go:3,7\n3: line three' -- docs/review/r.md

	report r.md $'see libx/pkg/old.go:2\n'
	check "cross-repo citation through the root base" 0 "1 unique, 1 resolved, 0 failed" \
		$'libx/pkg/old.go:2\nresolved: '"$tmp"$'/projects/libx/pkg/old.go (root base)\n2: old two' \
		-- --root-base "$tmp/projects" docs/review/r.md

	probe_home="$tmp/home-default"
	report r.md $'see libx/pkg/x.go:1\n'
	check "cross-repo citation through the default root base (\$HOME/projects)" 0 "1 unique, 1 resolved, 0 failed" \
		$'libx/pkg/x.go:1\nresolved: '"$tmp"$'/home-default/projects/libx/pkg/x.go (root base)\n1: default line 1' \
		-- docs/review/r.md
	probe_home="$tmp/home"

	report r.md $'see libx/pkg/old.go:1 and libx/pkg/x.go:12\n'
	check "cross-repo citation through --roots (comma list, wins over the root base)" 0 "2 unique, 2 resolved, 0 failed" \
		$'libx/pkg/old.go:1\nresolved: '"$tmp"$'/elsewhere/libx/pkg/old.go (--roots libx)\n1: new one\nlibx/pkg/x.go:12\nresolved: '"$tmp"$'/elsewhere/libx/pkg/x.go (--roots libx)\n12: lib line 12' \
		-- --root-base "$tmp/projects" --roots "libx=$tmp/elsewhere/libx,other=$tmp/elsewhere/other" docs/review/r.md

	report r.md $'see other/pkg/x.go:2\n'
	check "cross-repo citation through --roots (repeatable)" 0 "1 unique, 1 resolved, 0 failed" \
		$'other/pkg/x.go:2\nresolved: '"$tmp"$'/elsewhere/other/pkg/x.go (--roots other)\n2: other line 2' \
		-- --root-base "$tmp/projects" --roots "libx=$tmp/elsewhere/libx" --roots "other=$tmp/elsewhere/other" docs/review/r.md

	report subj.md $'see bare.go:4\n'
	check "subject library bare path through the root base" 0 "1 unique, 1 resolved, 0 failed" \
		$'bare.go:4\nresolved: '"$tmp"$'/projects/subj/bare.go (root base, subject root subj)\n4: subject line 4' \
		-- --root-base "$tmp/projects" docs/review/subj.md

	report subj.md $'see bare.go:3\n'
	check "subject library bare path through --roots" 0 "1 unique, 1 resolved, 0 failed" \
		$'bare.go:3\nresolved: '"$tmp"$'/projects/subj/bare.go (--roots subj, subject root)\n3: subject line 3' \
		-- --root-base "$tmp/empty" --roots "subj=$tmp/projects/subj" docs/review/subj.md

	# --project: a bare path from a report kept in a third directory resolves
	# under the given project root, though the cwd ($tmp/repo) holds no src/;
	# without --project the same citation fails off the project's cwd.
	printf '%s' $'see src/main.go:2\n' >"$tmp/else-docs/r.md"
	check "bare path through --project from another cwd" 0 "1 unique, 1 resolved, 0 failed" \
		$'src/main.go:2\nresolved: '"$tmp"$'/else-proj/src/main.go (--project)\n2: main two' \
		-- --root-base "$tmp/empty" --project "$tmp/else-proj" "$tmp/else-docs/r.md"
	check "bare path without --project fails off the project cwd" 1 "1 unique, 0 resolved, 1 failed" \
		$'src/main.go:2\nMISSING FILE' \
		-- --root-base "$tmp/empty" "$tmp/else-docs/r.md"

	report r.html "<html><body><p>hub at <code>pkg/x.go:2</code>; range <b>pkg/x.go:3${EN_DASH}5</b>; entity <i>pkg/x.go:1&ndash;2</i>; numeric <i>pkg/x.go:4&#8211;5</i></p></body></html>"
	check "HTML input with tags stripped" 0 "4 unique, 4 resolved, 0 failed" \
		$'pkg/x.go:2\n2: line two\npkg/x.go:3'"$EN_DASH"$'5\n3: line three\n4: line four\n5: line five\npkg/x.go:1'"$EN_DASH"$'2\n1: line one\n2: line two\npkg/x.go:4'"$EN_DASH"$'5\n4: line four\n5: line five' \
		-- --root-base "$tmp/empty" docs/review/r.html

	report r.md $'at 10:30 the ratio 16:9 and 5.7:1 are not citations\n'
	check "times and ratios are not citations" 0 "0 citation(s) found, 0 unique, 0 resolved, 0 failed" "" -- --root-base "$tmp/empty" docs/review/r.md
	check "usage error: no report" 2 "usage:" "" --
	check "usage error: unknown option" 2 "unknown option" "" -- --bogus docs/review/r.md
	check "usage error: --roots without a directory" 2 "--roots needs NAME=DIR" "" -- --roots libx docs/review/r.md
	check "usage error: --roots directory missing" 2 "does not exist" "" -- --roots "libx=$tmp/nowhere" docs/review/r.md
	check "usage error: --root-base not a directory" 2 "not a directory" "" -- --root-base "$tmp/nowhere" docs/review/r.md

	if [[ $probes_failed -eq 0 ]]; then
		echo "self-test: $probes_passed probes passed" >&2
		if command -v trash >/dev/null 2>&1; then
			trash "$tmp" >/dev/null 2>&1 || true
		else
			echo "self-test: no trash command, fixtures left in $tmp" >&2
		fi
		return 0
	fi
	echo "SELF-TEST FAILED: $probes_failed of $((probes_passed + probes_failed)) probes failed; fixtures left in $tmp" >&2
	return 1
}

reports=()
run_self_test=false
while [[ $# -gt 0 ]]; do
	case "$1" in
	--self-test) run_self_test=true ;;
	--project)
		[[ $# -ge 2 ]] || die_usage "--project needs a directory"
		[[ -d $2 ]] || die_usage "--project is not a directory: $2"
		project_dir="$(cd "$2" && pwd)"
		shift
		;;
	--root-base)
		[[ $# -ge 2 ]] || die_usage "--root-base needs a directory"
		[[ -d $2 ]] || die_usage "--root-base is not a directory: $2"
		root_base="$(cd "$2" && pwd)"
		shift
		;;
	--roots)
		[[ $# -ge 2 ]] || die_usage "--roots needs NAME=DIR"
		add_roots "$2"
		shift
		;;
	--)
		shift
		while [[ $# -gt 0 ]]; do
			reports+=("$1")
			shift
		done
		break
		;;
	-*) die_usage "unknown option: $1" ;;
	*) reports+=("$1") ;;
	esac
	shift
done

if [[ $run_self_test == true ]]; then
	[[ ${#reports[@]} -eq 0 ]] || die_usage "--self-test takes no report paths"
	self_path="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
	if self_test "$self_path"; then
		exit 0
	fi
	exit 1
fi

if [[ -z $root_base && -d ${HOME:-}/projects ]]; then
	root_base="$(cd "$HOME/projects" && pwd)"
fi

[[ ${#reports[@]} -ge 1 ]] || die_usage "at least one report path is required"
for report in "${reports[@]}"; do
	[[ -f $report ]] || die_usage "not a readable report file: $report"
done

total_occurrences=0
total_unique=0
total_resolved=0
total_failed=0

for report in "${reports[@]}"; do
	report_dir="$(cd "$(dirname "$report")" && pwd)"
	report_stem="$(basename "$report")"
	report_stem="${report_stem%.*}"

	# Candidates in report order, keeping only valid citation forms (the path
	# must contain a slash or a dot, and a letter, so a decimal ratio such as
	# 5.7:1 is not a path); then deduplicate, first occurrence wins.
	mapfile -t candidates < <(
		report_text "$report" | grep -oE -- "$CITE_RE" | awk -F: '$1 ~ /[\/.]/ && $1 ~ /[A-Za-z]/' || true
	)
	mapfile -t citations < <(
		if [[ ${#candidates[@]} -gt 0 ]]; then
			printf '%s\n' "${candidates[@]}" | awk '!seen[$0]++'
		fi
	)

	occurrences=${#candidates[@]}
	unique=${#citations[@]}
	resolved=0
	failed=0
	total_occurrences=$((total_occurrences + occurrences))
	total_unique=$((total_unique + unique))

	for cite in "${citations[@]}"; do
		echo "$cite"
		if ! parse_citation "$cite"; then
			echo "MISSING FILE"
			failed=$((failed + 1))
			continue
		fi
		if ! resolve_cited_file "$report_dir" "$report_stem"; then
			echo "MISSING FILE"
			failed=$((failed + 1))
			continue
		fi
		if [[ -n $resolved_step ]]; then
			echo "resolved: $resolved_file ($resolved_step)"
		fi
		file_lines="$(awk 'END { print NR }' "$resolved_file")"
		end_line="${cite_end:-$cite_start}"
		if [[ $cite_start -lt 1 || $cite_start -gt $file_lines || $end_line -gt $file_lines || $cite_start -gt $end_line ]]; then
			echo "LINE OUT OF RANGE (file has $file_lines lines)"
			failed=$((failed + 1))
			continue
		fi
		awk -v first="$cite_start" -v last="$end_line" \
			'NR >= first && NR <= last { printf "%d: %s\n", NR, $0 }' "$resolved_file"
		resolved=$((resolved + 1))
	done

	total_resolved=$((total_resolved + resolved))
	total_failed=$((total_failed + failed))
	echo "$report: $occurrences citation(s) found, $unique unique, $resolved resolved, $failed failed" >&2
done

echo "total: $total_occurrences citation(s) found, $total_unique unique, $total_resolved resolved, $total_failed failed" >&2
if [[ $total_failed -gt 0 ]]; then
	exit 1
fi
exit 0
