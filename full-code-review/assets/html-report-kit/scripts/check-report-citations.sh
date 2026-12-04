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
#   check-report-citations.sh <report.md | report.html> [...]
#       Report paths are relative to the cwd. HTML reports have tags stripped
#       (sed) before extraction; Markdown is scanned as-is.
#
# CITATION FORMS
#   path:line   path:line-line   path:line,col
#   The path must contain a slash or a dot, so times (10:30) and ratios (16:9)
#   are not matched; the line part must be digits. Each path resolves against
#   the report's directory first, then the cwd — first existing file wins.
#
# OUTPUT
#   stdout: per unique citation, the citation itself, then the cited line(s)
#           verbatim, each prefixed with its line number. Failures print
#           MISSING FILE or LINE OUT OF RANGE (file has N lines).
#   stderr: human counts only.
#   exit 0  every citation resolved
#   exit 1  at least one citation did not resolve
#   exit 2  usage error
#
# Implementation note: line numbers reach sed/awk only after the extraction
# regex and a ^[0-9]+$ re-check in parse_citation, so they are plain digits.

set -euo pipefail

CITE_RE='[A-Za-z0-9_./-]+:[0-9]+(-[0-9]+)?(,[0-9]+)?'

die_usage() {
	echo "ERROR: $*" >&2
	echo "usage: $0 <report.md | report.html> [...]" >&2
	exit 2
}

# Print the report content to strip citations from: HTML gets its tags removed.
report_text() {
	local report="$1"
	if [[ $report == *.html || $report == *.htm ]]; then
		sed -e 's/<[^>]*>//g' -- "$report"
	else
		cat -- "$report"
	fi
}

# Split one citation into cite_path / cite_start / cite_end (globals).
parse_citation() {
	local cite="$1"
	cite_path="" cite_start="" cite_end=""
	[[ $cite =~ ^([^:]+):([0-9]+)(-([0-9]+))?(,[0-9]+)?$ ]] || return 1
	cite_path="${BASH_REMATCH[1]}"
	cite_start="${BASH_REMATCH[2]}"
	cite_end="${BASH_REMATCH[4]:-}"
	[[ $cite_path == */* || $cite_path == *.* ]] || return 1
	[[ $cite_path =~ [A-Za-z] ]] || return 1
	return 0
}

# Resolve cite_path against the report's directory, then the cwd; sets
# resolved_file (global), returns 1 when neither exists.
resolve_cited_file() {
	local report_dir="$1" candidate
	for candidate in "$report_dir/$cite_path" "$cite_path"; do
		if [[ -f $candidate ]]; then
			resolved_file="$candidate"
			return 0
		fi
	done
	return 1
}

total_occurrences=0
total_unique=0
total_resolved=0
total_failed=0

[[ $# -ge 1 ]] || die_usage "at least one report path is required"
for report in "$@"; do
	[[ -f $report ]] || die_usage "not a readable report file: $report"
done

for report in "$@"; do
	report_dir="$(cd "$(dirname "$report")" && pwd)"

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
		if ! resolve_cited_file "$report_dir"; then
			echo "MISSING FILE"
			failed=$((failed + 1))
			continue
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
