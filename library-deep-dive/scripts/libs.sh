#!/usr/bin/env bash
#
# libs.sh: the mechanical passes of the library-deep-dive skill over ONE project.
# Every report under <project>/docs/review/libs follows references/report-contract.md
# (contract libs-report/v1): the model writes the judgment keys, this script stamps
# the evidence keys, validates them and builds the derived files.
#
# USAGE
#   libs.sh <subcommand> [options]       <project-dir> defaults to .
#     check  <project-dir> [--report <file>]... [--json]   validate report headers and ledgers
#     triage <project-dir> [--all] [--json]                (later worker)
#     stub   <project-dir> [--lib <name>]... [--write]     (later worker)
#     brief  <project-dir> [--lib <name>]...               (later worker)
#     fresh  <project-dir> (--plan | --stamp) [--report <file>] [--json]   (later worker)
#     index  <project-dir> [--write]                       (later worker)
#     rollup [--root <dir>] [--json] [--out <file>]        (later worker); --root defaults to ~/projects
#   Global: --help, --version (prints `libs.sh 1.0.0 (libs-report/v1)`), --self-test
#   Every write is a dry run until --write. Findings and the summary line go to
#   stdout; notices (warn:, legacy:, coverage: unverified) go to stderr.
#   check validates every report of the project; with --report only the named
#   files (their legacy count is 0). Problems read `FILE:LINE: message`.
# EXIT
#   0 ok, 1 invalid or stale, 2 usage
#
# CONTRACT FOR CONTRIBUTORS (binding names; one file, the split threshold is 800 lines)
#   Dispatch: the `case "$mode"` at the bottom; a later worker replaces its
#     `not_implemented` line with `cmd_<name>`.
#   parse_args fills mode project_dir json write all plan stamp reports libs
#     root_dir out_file; flag_ok FLAG exits 2 on a flag the sub-command does not take.
#   Messages: die_usage MSG (exit 2, never inside $(...)), warn MSG (stderr),
#     fail MSG (one problem line `FILE:LINE: message`, collected in PROBLEMS and
#     printed unless --json), ok MSG.
#   Reports: report_dir DIR, list_reports DIR, parse_header FILE (key<TAB>value),
#     header_lines FILE (line<TAB>key<TAB>value), header_get FILE KEY,
#     header_has FILE KEY, validate_report FILE, slug_of MODULE, library_of MODULE.
#   JSON: json_string TEXT, json_array ELEMENT...
#   Bash traps: IFS is newline and tab, so a space separated string does not split;
#     quote the dashed keys of an associative array literal (["NOT-ADOPTED"]), shfmt
#     rewrites an unquoted one into `[NOT - ADOPTED]`.
#   Self-tests: append self_test_<name> to SELF_TESTS; assert_eq, assert_has and
#     assert_exit print one ok line each; build reports with fixture_report, run the
#     script through fixture_run, under mktemp -d; never rm the fixture.
#   Dossier: ~/.cache/libs-dossier/<library>/<lib_tag>.md; its `## Exported symbols`
#     list has one `- <package>.<Name>` item per exported declaration.
#   Ledger: the `## Capability coverage` table, columns Symbol, Kind, Used, Evidence
#     or reason; Used is yes, no or n/a. exports_total counts the rows, exports_used
#     and score_leveraged the yes rows, score_applicable the yes plus no rows.

set -euo pipefail
IFS=$'\n\t'
export LC_ALL=C

readonly VERSION=1.0.0
readonly CONTRACT=libs-report/v1
readonly DOSSIER_ROOT="${HOME}/.cache/libs-dossier"
# Header keys of the contract: every tier, tier A only, tier B only, optional.
readonly KEYS_ALL=$'contract\nmodule\nslug\ntier\nlib_tag\nreviewed_at\nstatus'
readonly KEYS_A=$'verdict\nscore_leveraged\nscore_applicable\nexports_total\nexports_used\nlib_api_hash\nconsumer_imports_hash\nconsumer_files_hash\nconsumer_head\nmodules\nissues'
readonly KEYS_B=$'verdict\nscore_leveraged\nscore_applicable\nissues'
readonly KEYS_OPT=$'review_of\nsupersedes'
readonly KEYS_SCHEMA="${KEYS_ALL}"$'\n'"${KEYS_A}"$'\n'"${KEYS_B}"$'\n'"${KEYS_OPT}"
readonly EVIDENCE_KEYS=$'lib_tag\nlib_api_hash\nconsumer_imports_hash\nconsumer_files_hash\nconsumer_head\nreviewed_at'
# Format rules, one row per check: keys, value regex, message with {key} and {value}.
KEY_RULES=''
KEY_RULES+=$'contract\t^libs-report/v1$\tcontract must be libs-report/v1 (got \'{value}\')\n'
KEY_RULES+=$'tier\t^[ABC]$\ttier must be A, B or C (got \'{value}\')\n'
KEY_RULES+=$'verdict\t^(USED|ADOPTED|UNDERUSED|NOT-ADOPTED|NOT-APPLICABLE|CANDIDATE)$\tverdict \'{value}\' is not one of USED, ADOPTED, UNDERUSED, NOT-ADOPTED, NOT-APPLICABLE, CANDIDATE\n'
KEY_RULES+=$'lib_api_hash,consumer_imports_hash,consumer_files_hash\t^[0-9a-f]{64}$\t{key} must be 64 lowercase hex characters (got \'{value}\')\n'
KEY_RULES+=$'consumer_head,supersedes\t^[0-9a-f]{40}$\t{key} must be 40 lowercase hex characters (got \'{value}\')\n'
KEY_RULES+=$'reviewed_at\t^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$\treviewed_at must be an RFC 3339 timestamp such as 2026-12-22T14:31:05+01:00 (got \'{value}\')\n'
KEY_RULES+=$'score_leveraged,score_applicable,exports_total,exports_used\t^[0-9]+$\t{key} must be a non-negative integer (got \'{value}\')\n'
KEY_RULES+=$'lib_tag\t^(none|v(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\\.[0-9A-Za-z-]+)*)?(\\+[0-9A-Za-z-]+(\\.[0-9A-Za-z-]+)*)?)$\tlib_tag must be a semver tag such as v0.9.0, or none (got \'{value}\')\n'
KEY_RULES+=$'status\t^(complete|partial)$\tstatus must be complete or partial (got \'{value}\')\n'
KEY_RULES+=$'module\t^github\\.com/[^[:space:]]*$\tmodule must start with github.com/ and contain no space (got \'{value}\')'
readonly KEY_RULES
# The tiers a verdict is allowed for.
readonly -A VERDICT_TIERS=([USED]=A [ADOPTED]=A [UNDERUSED]=A ["NOT-ADOPTED"]=AB ["NOT-APPLICABLE"]=B [CANDIDATE]=B)
# Every self-test, run by --self-test; later workers append theirs.
SELF_TESTS=(self_test_check)
script_file="${BASH_SOURCE[0]}"
# The options, filled by parse_args.
mode='' project_dir='.' json=0 write=0 all=0 plan=0 stamp=0 root_dir="$HOME/projects" out_file=''
reports=() libs=()
PROBLEMS=() # the problem lines of validate_report
# Self-test state: the last captured exit code and output, the failure count, the logs.
ASSERT_FAILED=0 STATUS=0 CAPTURED='' CAPTURED_ERR='' SELF_TEST_LOG='' FIXTURE_HOME="$HOME"

# usage: the USAGE and EXIT blocks of the header comment, on stderr.
usage() {
	awk '/^# USAGE/ { on = 1 } /^# CONTRACT/ { on = 0 } on { sub(/^# ?/, ""); print }' "$script_file" >&2
}

# help_text: the whole header comment, on stdout.
help_text() {
	awk 'NR > 1 { if ($0 ~ /^#/) { sub(/^# ?/, ""); print } else exit }' "$script_file"
}

# die_usage MSG: exit 2 with the usage; never call it inside $(...).
die_usage() {
	printf 'usage error: %s\n' "$1" >&2
	usage
	exit 2
}

warn() {
	printf 'warn: %s\n' "$1" >&2
}

# fail MSG: one problem line `FILE:LINE: message`; JSON mode only collects it.
fail() {
	PROBLEMS+=("$1")
	[[ "$json" -eq 1 ]] || printf '%s\n' "$1"
}

ok() {
	printf 'ok: %s\n' "$1"
}

# has_line TEXT LINE: exit 0 when the newline separated TEXT contains LINE.
has_line() {
	[[ $'\n'"$1"$'\n' == *$'\n'"$2"$'\n'* ]]
}

# flag_ok FLAG: exit 2 unless the sub-command takes FLAG.
flag_ok() {
	local -A allowed=([check]='--report --json' [triage]='--all --json' [stub]='--lib --write' [brief]='--lib' [fresh]='--plan --stamp --report --json' [index]='--write' [rollup]='--root --json --out')
	[[ " ${allowed[$mode]} " == *" $1 "* ]] || die_usage "$1 is not an option of $mode"
}

# parse_args SUBCOMMAND [options] [project-dir]: fills the option variables.
parse_args() {
	local positionals=()
	local -A target=(["--out"]=out_file ["--root"]=root_dir ["--json"]=json ["--write"]=write ["--all"]=all ["--plan"]=plan ["--stamp"]=stamp)
	mode="$1"
	case "$mode" in
	check | triage | stub | brief | fresh | index | rollup) ;;
	*) die_usage "unknown subcommand '${mode}'" ;;
	esac
	shift
	while [[ $# -gt 0 ]]; do
		case "$1" in
		--report | --lib | --out | --root)
			[[ $# -ge 2 ]] || die_usage "$1 needs a value"
			flag_ok "$1"
			case "$1" in
			--report) reports+=("$2") ;;
			--lib) libs+=("$2") ;;
			*) printf -v "${target[$1]}" '%s' "$2" ;;
			esac
			shift 2
			;;
		--json | --write | --all | --plan | --stamp)
			flag_ok "$1"
			printf -v "${target[$1]}" '%s' 1
			shift
			;;
		-*) die_usage "unknown option '$1'" ;;
		*)
			positionals+=("$1")
			shift
			;;
		esac
	done
	[[ ${#positionals[@]} -le 1 ]] || die_usage "one <project-dir> at most (got ${#positionals[@]})"
	if [[ ${#positionals[@]} -eq 1 ]]; then
		[[ "$mode" != rollup ]] || die_usage 'rollup takes no <project-dir>; use --root <dir>'
		project_dir="${positionals[0]}"
	fi
}

# report_dir DIR: the report directory of a project.
report_dir() {
	local p="${1%/}"
	printf '%s/docs/review/libs\n' "${p:-/}"
}

# list_reports DIR: the *.md files of the report directory, sorted, that carry a
# `contract: libs-report/` line (the first key of every report); the files without
# it are legacy and are counted on stderr. A bare `contract:` is not enough: the
# free-text dnsblockd/docs/review/libs/go-appkit.md wraps a sentence onto such a line.
list_reports() {
	local dir f n=0
	local -a files
	dir="$(report_dir "$1")"
	files=("$dir"/*.md)
	[[ -e "${files[0]}" ]] || return 0
	for f in "${files[@]}"; do
		if [[ $'\n'"$(<"$f")" == *$'\ncontract: libs-report/'* ]]; then printf '%s\n' "$f"; else n=$((n + 1)); fi
	done
	[[ "$n" -eq 0 ]] || printf 'legacy: %d file(s) skipped\n' "$n" >&2
}

# header_lines FILE: one `line<TAB>key<TAB>value` per key of the YAML frontmatter
# between the first two `---` lines, in file order. Single or double quotes are
# stripped, `#` lines and blank lines are ignored, a block list becomes
# `key item1,item2`. Exit 1 with `FILE:1: no YAML frontmatter` when line 1 is not
# `---`, or with `FILE:1: no closing --- line` when the header never ends.
header_lines() {
	awk -v q="'" '
		function clean() {
			if (v ~ /^"/ && match(v, /^"[^"]*"/)) v = substr(v, 2, RLENGTH - 2)
			else if (v ~ ("^" q) && match(v, "^" q "[^" q "]*" q)) v = substr(v, 2, RLENGTH - 2)
			else sub(/[ \t]+#.*$/, "", v)
			sub(/[ \t]+$/, "", v)
		}
		NR == 1 { first = $0 }
		NR > 1 && /^---[ \t\r]*$/ { closed = 1; exit }
		{
			sub(/\r$/, "")
			if ($0 ~ /^[ \t]*(#.*)?$/) next
			if ($0 ~ /^[ \t]+-[ \t]*/) {
				if (list != "") {
					v = $0
					sub(/^[ \t]+-[ \t]*/, "", v)
					clean()
					V[list] = (V[list] == "" ? "" : V[list] ",") v
				}
				next
			}
			if (!match($0, /^[A-Za-z_][A-Za-z0-9_]*:/)) { list = ""; next }
			key = substr($0, 1, RLENGTH - 1)
			v = substr($0, RLENGTH + 1)
			sub(/^[ \t]+/, "", v)
			list = (v == "" ? key : "")
			clean()
			n++
			K[n] = key
			L[n] = NR
			V[key] = v
		}
		END {
			if (first !~ /^---[ \t\r]*$/) { print FILENAME ":1: no YAML frontmatter"; exit 1 }
			if (!closed) { print FILENAME ":1: no closing --- line"; exit 1 }
			for (i = 1; i <= n; i++) print L[i] "\t" K[i] "\t" V[K[i]]
		}
	' "$1"
}

# parse_header FILE: header_lines without the line column (`key<TAB>value`).
parse_header() {
	header_lines "$1" | cut -f 2,3
}

# header_get FILE KEY: the value of KEY, or nothing.
header_get() {
	local lines
	lines="$(header_lines "$1")" || return 0
	awk -F '\t' -v key="$2" '$2 == key { print $3; exit }' <<<"$lines"
}

# header_has FILE KEY: exit 0 when the header carries KEY.
header_has() {
	header_lines "$1" | awk -F '\t' -v key="$2" '$2 == key { found = 1; exit } END { exit found ? 0 : 1 }'
}

# json_string TEXT: TEXT as a JSON string literal.
json_string() {
	local s="$1"
	s="${s//\\/\\\\}"
	s="${s//\"/\\\"}"
	s="${s//$'\n'/\\n}"
	printf '"%s"' "${s//$'\t'/\\t}"
}

# json_array ELEMENT...: the elements as a JSON array of strings.
json_array() {
	local s='' e
	for e in "$@"; do s+="${s:+,}$(json_string "$e")"; done
	printf '[%s]' "$s"
}

# slug_of MODULE: the module under the slug rule of the contract (drop the host
# and the owner whatever their case, drop a trailing /v<digits>, turn / into -).
slug_of() {
	local m="${1,,}"
	m="${m#github.com/*/}"
	if [[ "$m" =~ ^(.*)/v[0-9]+$ ]]; then m="${BASH_REMATCH[1]}"; fi
	printf '%s\n' "${m//\//-}"
}

# library_of MODULE: the first path segment after the owner (httputil for
# github.com/larsartmann/httputil/server_timing), the name of the library checkout.
library_of() {
	local m="${1#github.com/*/}"
	printf '%s\n' "${m%%/*}"
}

# ledger_stats FILE: the `## Capability coverage` table of a tier A report: one
# `found<TAB>name<TAB>value` line per number (rows, yes, no, na, the line of the
# heading, declared: 1 when the body says `coverage: partial`), one `sym<TAB>cell`
# line per row, one `bad<TAB>line<TAB>cell` line per row whose Used cell is neither
# yes, no nor n/a, or `none` when the report has no such table.
ledger_stats() {
	awk -F '|' '
		function cell(c) { gsub(/^[ \t`]+|[ \t`]+$/, "", c); return c }
		index($0, "coverage: partial") { declared = 1 }
		/^## Capability coverage[ \t\r]*$/ { want = NR; next }
		want && !seen && /^#/ { exit }
		want && seen && !done && !/^[ \t]*\|/ { done = 1; next }
		want && !done && /^[ \t]*\|/ {
			if (!seen) { seen = 1; next }
			if (!sep) { sep = 1; next }
			rows++
			print "sym\t" $2
			used = cell($4)
			if (used == "yes") yes++
			else if (used == "no") no++
			else if (used == "n/a") na++
			else print "bad\t" NR "\t" used
			next
		}
		END {
			if (!seen) { print "none"; exit }
			print "found\tyes\t" yes
			print "found\tno\t" no
			print "found\tna\t" na
			print "found\trows\t" rows
			print "found\tline\t" want
			print "found\tdeclared\t" declared
		}
	' "$1"
}

# dossier_symbols FILE: one `<package>.<Name>` per item of the `## Exported symbols`
# list (a leading func, type, const or var and a trailing description are dropped).
dossier_symbols() {
	awk '
		/^## Exported symbols[ \t\r]*$/ { want = 1; next }
		want && /^#/ { exit }
		want && /^[ \t]*[-*][ \t]+/ {
			s = $0
			sub(/^[ \t]*[-*][ \t]+/, "", s)
			sub(/^(func|type|const|var)[ \t]+/, "", s)
			sub(/^[ \t`]+/, "", s)
			sub(/[^A-Za-z0-9_.].*$/, "", s)
			print s
		}
	' "$1"
}

# symbol_name TEXT: the exported name at the start of a Symbol cell or a dossier
# list item (`retry.Do`, retry.Do: retries, gives Do).
symbol_name() {
	local s="${1//\`/}"
	s="${s#"${s%%[![:space:]]*}"}" # the leading whitespace
	s="${s%%[!A-Za-z0-9_./]*}"     # the rest of the cell, or the description
	printf '%s\n' "${s##*.}"
}

# check_value FILE KEY VALUE TIER LINE: fails when VALUE breaks the format rule
# of KEY (a row of KEY_RULES), or when a verdict is not allowed for the tier.
check_value() {
	local file="$1" key="$2" value="$3" tier="$4" ln="$5" keys re msg needs
	while IFS=$'\t' read -r keys re msg; do
		[[ ",$keys," == *",$key,"* ]] || continue
		if [[ "$value" =~ $re ]]; then break; fi
		msg="${msg//\{key\}/$key}"
		fail "$file:$ln: ${msg//\{value\}/$value}"
		break
	done <<<"$KEY_RULES"
	if [[ "$key" == verdict && "$tier" =~ ^[ABC]$ && -n "${VERDICT_TIERS[$value]:-}" && "${VERDICT_TIERS[$value]}" != *"$tier"* ]]; then
		needs="${VERDICT_TIERS[$value]}"
		[[ ${#needs} -eq 1 ]] || needs="${needs:0:1} or ${needs:1}"
		fail "$file:$ln: verdict $value is not allowed for tier $tier (needs tier $needs)"
	fi
}

# validate_report FILE: prints every problem as `FILE:LINE: message` (the line of
# the key, 1 for a structural error) through fail; exit 0 when the report follows
# every rule of the contract, else 1.
validate_report() {
	local file="$1" parsed ln key value k tier module required allowed dossier item name pair found what
	local found_rows=-1 found_yes=0 found_no=0 found_line=1 found_declared=0 strict=1 symbols='' missing=''
	local re_int='^[0-9]+$'
	local -A val=() at=()
	local before=${#PROBLEMS[@]}
	if [[ ! -f "$file" || ! -r "$file" ]]; then
		fail "$file:1: not a readable file"
		return 1
	fi
	if ! parsed="$(header_lines "$file")"; then
		fail "$parsed"
		return 1
	fi
	while IFS=$'\t' read -r ln key value; do
		val[$key]="$value"
		at[$key]="$ln"
	done <<<"$parsed"
	tier="${val[tier]:-}"
	module="${val[module]:-}"
	# Rule 2: every key the tier requires is present and not empty.
	required="$KEYS_ALL"
	case "$tier" in
	A) required+=$'\n'"$KEYS_A" ;;
	B) required+=$'\n'"$KEYS_B" ;;
	esac
	allowed="$required"$'\n'"$KEYS_OPT"
	while IFS= read -r k; do
		[[ -n "${val[$k]:-}" ]] || fail "$file:${at[$k]:-1}: missing key $k (required for tier ${tier:-?})"
	done <<<"$required"
	# Rules 2, 3 and 8: no key of another tier or outside the schema, every value
	# in its format, no unstamped evidence key.
	while IFS=$'\t' read -r ln key value; do
		[[ -n "$key" ]] || continue
		if ! has_line "$allowed" "$key"; then
			if has_line "$KEYS_SCHEMA" "$key"; then fail "$file:$ln: key $key is not allowed for tier ${tier:-?}"; else fail "$file:$ln: unknown key $key (not in $CONTRACT)"; fi
		elif has_line "$EVIDENCE_KEYS" "$key" && [[ "$value" == SCRIPT ]]; then
			fail "$file:$ln: $key: evidence key not stamped, run: libs.sh fresh --stamp"
		else
			check_value "$file" "$key" "$value" "$tier" "$ln"
		fi
	done <<<"$parsed"
	# Rule 4: the slug is the file name and the module under the slug rule.
	k="${file##*/}"
	[[ "${val[slug]:-}" == "${k%.md}" ]] || fail "$file:${at[slug]:-1}: slug '${val[slug]:-}' does not equal the file name '${k%.md}'"
	[[ "${val[slug]:-}" == "$(slug_of "$module")" ]] || fail "$file:${at[slug]:-1}: slug '${val[slug]:-}' does not equal the slug of module '$module' ('$(slug_of "$module")')"
	# Rule 5: the scores are consistent; tier B leverages nothing.
	if [[ "${val[score_leveraged]:-}" =~ $re_int && "${val[score_applicable]:-}" =~ $re_int ]] && ((10#${val[score_applicable]} < 10#${val[score_leveraged]})); then
		fail "$file:${at[score_applicable]}: score_applicable (${val[score_applicable]}) is below score_leveraged (${val[score_leveraged]})"
	fi
	if [[ "$tier" == B && "${val[score_leveraged]:-}" != 0 ]]; then
		fail "$file:${at[score_leveraged]:-1}: a tier B report carries score_leveraged: 0 (got '${val[score_leveraged]:-}')"
	fi
	# The computed verdicts must agree with the scores: USED leverages every
	# applicable row, above 0; ADOPTED leaves at least one open.
	if [[ "${val[verdict]:-}" == USED && ("${val[score_leveraged]:-}" != "${val[score_applicable]:-}" || "${val[score_leveraged]:-}" == 0) ]]; then
		fail "$file:${at[verdict]}: verdict USED needs score_leveraged equal to score_applicable, above 0 (got ${val[score_leveraged]:-} of ${val[score_applicable]:-})"
	fi
	if [[ "${val[verdict]:-}" == ADOPTED && "${val[score_leveraged]:-}" == "${val[score_applicable]:-}" ]]; then
		fail "$file:${at[verdict]}: verdict ADOPTED needs a score_leveraged below score_applicable (got ${val[score_leveraged]:-} of ${val[score_applicable]:-})"
	fi
	# Rules 6 and 7: the coverage ledger of a tier A report.
	if [[ "$tier" == A ]]; then
		while IFS=$'\t' read -r k value item; do
			case "$k" in
			found) printf -v "found_$value" '%s' "$item" ;;
			sym) symbols+="$(symbol_name "$value")"$'\n' ;;
			bad) fail "$file:$value: row $value of the coverage table: Used must be yes, no or n/a (got '$item')" ;;
			esac
		done < <(ledger_stats "$file")
		if [[ "$found_rows" -lt 0 ]]; then
			fail "$file:1: tier A report has no ## Capability coverage table"
		else
			# A partial report may deviate only when its body declares it.
			if [[ "$found_declared" == 1 && "${val[status]:-}" == partial ]]; then strict=0; fi
			if [[ "$strict" -eq 1 ]]; then
				for pair in "exports_total:$found_rows:the rows of the coverage table" "exports_used:$found_yes:its yes rows" "score_leveraged:$found_yes:its yes rows" "score_applicable:$((found_yes + found_no)):its yes plus no rows"; do
					IFS=: read -r key found what <<<"$pair"
					[[ "${val[$key]:-}" == "$found" ]] || fail "$file:${at[$key]:-1}: $key must equal $what: expected $found, found ${val[$key]:-}"
				done
			fi
			# Rule 7: every exported symbol of the dossier is a row.
			dossier="$DOSSIER_ROOT/$(library_of "$module")/${val[lib_tag]:-}.md"
			if [[ -f "$dossier" ]]; then
				while IFS= read -r item; do
					name="$(symbol_name "$item")"
					[[ -z "$name" ]] || has_line "$symbols" "$name" || missing+="$item, "
				done < <(dossier_symbols "$dossier")
				[[ -z "$missing" ]] || fail "$file:$found_line: symbols missing from the coverage table: ${missing%, }"
			else
				printf 'coverage: unverified (no dossier for %s)\n' "$(library_of "$module")" >&2
			fi
		fi
	fi
	((${#PROBLEMS[@]} == before))
}

# cmd_check: validates every report of the project, or only the --report files.
cmd_check() {
	local dir f valid=0 invalid=0 legacy=0
	local -a files=() every=()
	PROBLEMS=()
	if [[ ${#reports[@]} -gt 0 ]]; then
		files=("${reports[@]}")
	else
		dir="$(report_dir "$project_dir")"
		[[ -d "$dir" ]] || warn "no report directory: $dir"
		mapfile -t files < <(list_reports "$project_dir")
		every=("$dir"/*.md)
		[[ -e "${every[0]}" ]] || every=()
		legacy=$((${#every[@]} - ${#files[@]}))
	fi
	for f in "${files[@]}"; do
		[[ -f "$f" && -r "$f" ]] || die_usage "not a readable report file: $f"
		if validate_report "$f"; then valid=$((valid + 1)); else invalid=$((invalid + 1)); fi
	done
	if [[ "$json" -eq 1 ]]; then
		printf '{"valid":%d,"invalid":%d,"legacy":%d,"problems":' "$valid" "$invalid" "$legacy"
		json_array "${PROBLEMS[@]}"
		printf '}\n'
	else
		printf 'valid: %d, invalid: %d, legacy: %d\n' "$valid" "$invalid" "$legacy"
	fi
	[[ "$invalid" -eq 0 ]]
}

# not_implemented NAME: a sub-command of a later worker. Reading the option
# variables keeps them defined (and shellcheck's unused-variable warning quiet).
not_implemented() {
	: "${all}" "${plan}" "${stamp}" "${write}" "${root_dir}" "${out_file}" "${libs[@]}" "${reports[@]}"
	printf 'not implemented yet: %s\n' "$1" >&2
	exit 2
}

# run_capture CMD...: runs CMD with stdout and stderr captured into CAPTURED and
# CAPTURED_ERR and its exit code into STATUS; a non-zero code never aborts the caller.
run_capture() {
	STATUS=0
	[[ -n "$SELF_TEST_LOG" ]] || SELF_TEST_LOG="$(mktemp)"
	"$@" >"$SELF_TEST_LOG.out" 2>"$SELF_TEST_LOG.err" || STATUS=$?
	CAPTURED="$(<"$SELF_TEST_LOG.out")"
	CAPTURED_ERR="$(<"$SELF_TEST_LOG.err")"
}

assert_fail() {
	ASSERT_FAILED=$((ASSERT_FAILED + 1))
	printf 'FAIL %s\n  expected: %s\n  found:    %s\n' "$1" "$2" "$3" >&2
}

# assert_eq LABEL EXPECTED ACTUAL: the two strings must be equal.
assert_eq() {
	if [[ "$2" == "$3" ]]; then ok "$1"; else assert_fail "$1" "$2" "$3"; fi
}

# assert_has LABEL TEXT NEEDLE: TEXT must contain NEEDLE.
assert_has() {
	if [[ "$2" == *"$3"* ]]; then ok "$1"; else assert_fail "$1: missing '$3'" '(somewhere in the text)' "$2"; fi
}

# assert_exit LABEL CODE CMD...: CMD must exit with CODE; its output stays in
# CAPTURED and CAPTURED_ERR for the next assert_has.
assert_exit() {
	local label="$1" code="$2"
	shift 2
	run_capture "$@"
	assert_eq "$label" "$code" "$STATUS"
}

# fixture_run ARGS...: this script as a subprocess, with HOME inside the fixture
# ($FIXTURE_HOME), so no real dossier or cache interferes.
fixture_run() {
	env HOME="$FIXTURE_HOME" bash "$script_file" "$@"
}

# fixture_report FILE TIER MODULE: a valid report of the tier, for the self-tests.
# The tier A ledger has 4 rows (2 yes, 1 no, 1 n/a), so its counts are 4/2/2/3.
fixture_report() {
	local file="$1" tier="$2" module="$3"
	local h64=020188226a201959bd0c2cd73445ffc3cc784e41742d3b373ac04e9b0ff77dec
	local h40=49967dae6f8cd264dadf883d0a74014bc85bff7c
	local bt=$'\x60' # a backtick, kept out of the source so no lint takes it for code
	{
		printf -- '---\ncontract: %s\nmodule: %s\nslug: %s\ntier: %s\n' "$CONTRACT" "$module" "$(slug_of "$module")" "$tier"
		case "$tier" in
		A)
			printf 'verdict: ADOPTED\nscore_leveraged: 2\nscore_applicable: 3\nexports_total: 4\nexports_used: 2\nlib_api_hash: %s\nconsumer_imports_hash: %s\nconsumer_files_hash: %s\nconsumer_head: %s\nlib_tag: v0.9.0\nreviewed_at: 2026-12-22T14:31:05+01:00\nmodules:\n  - github.com/example/consumer\n  - github.com/example/worker\n# a comment line\nissues: []\n' "$h64" "$h64" "$h64" "$h40"
			;;
		B) printf 'verdict: CANDIDATE\nscore_leveraged: 0\nscore_applicable: 3\nlib_tag: v0.9.0\nreviewed_at: 2026-12-22T14:31:05+01:00\nissues: []\n' ;;
		C) printf 'lib_tag: v0.9.0\nreviewed_at: 2026-12-22T14:31:05+01:00\n' ;;
		esac
		# The quoted value exercises the quote stripping; the line after the
		# closing --- must never be read (it would break the tier).
		printf 'status: "complete"\n---\ntier: not read after the closing line\n'
		if [[ "$tier" == A ]]; then
			printf '%s\n' '' '## Capability coverage' '' '| Symbol | Kind | Used | Evidence or reason |' '| --- | --- | --- | --- |' \
				"| ${bt}retry.Do${bt} | func | yes | ${bt}cmd/app/main.go:12${bt} |" "| retry.Wait | func | yes | ${bt}cmd/app/main.go:40${bt} |" \
				"| ${bt}retry.OnError${bt} | func | no | item 1 of Ranked opportunities |" "| ${bt}retry.HTTPClient${bt} | type | n/a | the project makes no HTTP calls |"
		fi
	} >"$file"
}

# self_test_check: the header parser and check against a fixture tree with six
# reports, three valid and three with one defect each, plus one legacy file.
self_test_check() {
	local fx good bad dossier
	fx="$(mktemp -d)"
	SELF_TEST_LOG="$fx/run"
	FIXTURE_HOME="$fx/home"
	good="$fx/good/docs/review/libs"
	bad="$fx/bad/docs/review/libs"
	dossier="$fx/home/.cache/libs-dossier/go-retry/v0.9.0.md"
	mkdir -p "$good" "$bad" "$(dirname "$dossier")"
	fixture_report "$good/go-retry.md" A github.com/larsartmann/go-retry
	fixture_report "$good/go-business-rules.md" B github.com/LarsArtmann/go-business-rules/v2
	fixture_report "$good/go-codec.md" C github.com/larsartmann/go-codec
	# The legacy file wraps a sentence onto a line that starts with `contract:`.
	printf '# Legacy\n\nThe nonce has a\ncontract: 16 random bytes, as the OWASP minimum asks.\n' >"$good/old-notes.md"
	fixture_report "$bad/go-retry.md" A github.com/larsartmann/go-retry
	fixture_report "$bad/go-etag.md" A github.com/larsartmann/go-etag
	fixture_report "$bad/cmdguard.md" A github.com/larsartmann/cmdguard/v5
	awk '!/^verdict: /' "$good/go-retry.md" >"$bad/go-retry.md"            # no verdict
	sed -i 's/^\(lib_api_hash: [0-9a-f]*\)[0-9a-f]$/\1/' "$bad/go-etag.md" # 63 hex characters
	sed -i 's/^exports_total: 4$/exports_total: 5/' "$bad/cmdguard.md"     # 5 for 4 rows

	assert_has 'parse_header: a block list becomes item1,item2' "$(parse_header "$good/go-retry.md")" $'modules\tgithub.com/example/consumer,github.com/example/worker'
	assert_has 'parse_header: quotes and comment lines are dropped' "$(parse_header "$good/go-codec.md")" $'status\tcomplete'
	printf 'no header here\n' >"$fx/plain.md"
	assert_exit 'parse_header: a file whose line 1 is not --- exits 1' 1 parse_header "$fx/plain.md"
	assert_has 'parse_header: the error names the file and line 1' "$CAPTURED" "$fx/plain.md:1: no YAML frontmatter"
	assert_has 'header_get: the value of one key' "$(header_get "$good/go-retry.md" lib_tag)" 'v0.9.0'

	assert_exit 'check: three valid reports and one legacy file exit 0' 0 fixture_run check "$fx/good"
	assert_eq 'check: the summary counts valid, invalid and legacy' 'valid: 3, invalid: 0, legacy: 1' "$CAPTURED"
	assert_has 'check: legacy files are counted on stderr' "$CAPTURED_ERR" 'legacy: 1 file(s) skipped'
	assert_has 'check: a tier A report without a dossier is unverified, on stderr' "$CAPTURED_ERR" 'coverage: unverified (no dossier for go-retry)'
	assert_exit 'check: three invalid reports exit 1' 1 fixture_run check "$fx/bad"
	assert_has 'check: the invalid summary' "$CAPTURED" 'valid: 0, invalid: 3, legacy: 0'
	assert_has 'check: a missing required key is named' "$CAPTURED" "$bad/go-retry.md:1: missing key verdict (required for tier A)"
	assert_has 'check: a hash of 63 characters fails' "$CAPTURED" "$bad/go-etag.md:11: lib_api_hash must be 64 lowercase hex characters"
	assert_has 'check: exports_total must equal the ledger rows' "$CAPTURED" "$bad/cmdguard.md:9: exports_total must equal the rows of the coverage table: expected 4, found 5"
	assert_exit 'check --json: an invalid report exits 1' 1 fixture_run check "$fx/bad" --report "$bad/cmdguard.md" --json
	assert_eq 'check --json: one JSON object with the problems' '{"valid":0,"invalid":1,"legacy":0,"problems":["'"$bad"'/cmdguard.md:9: exports_total must equal the rows of the coverage table: expected 4, found 5"]}' "$CAPTURED"

	# A computed verdict must agree with the scores of its header.
	sed 's/^verdict: ADOPTED$/verdict: USED/' "$good/go-retry.md" >"$fx/used.md"
	assert_exit 'check: verdict USED above an open row exits 1' 1 fixture_run check "$fx/good" --report "$fx/used.md"
	assert_has 'check: the verdict must agree with the scores' "$CAPTURED" "$fx/used.md:6: verdict USED needs score_leveraged equal to score_applicable, above 0 (got 2 of 3)"
	sed 's/^verdict: ADOPTED$/verdict: NOT-APPLICABLE/' "$good/go-retry.md" >"$fx/na.md"
	assert_exit 'check: a verdict of another tier exits 1' 1 fixture_run check "$fx/good" --report "$fx/na.md"
	assert_has 'check: the verdict names the tier it needs' "$CAPTURED" "$fx/na.md:6: verdict NOT-APPLICABLE is not allowed for tier A (needs tier B)"

	# A dossier of the library completes the check of the symbol set.
	cat >"$dossier" <<EOF
## Exported symbols

- retry.Do
- \`retry.Wait\`
- func retry.OnError
- retry.HTTPClient: the project makes no HTTP calls
- retry.Limit: not in the ledger
EOF
	assert_exit 'check: a dossier symbol missing from the ledger exits 1' 1 fixture_run check "$fx/good" --report "$good/go-retry.md"
	assert_has 'check: the missing symbol is named at the table' "$CAPTURED" "$good/go-retry.md:26: symbols missing from the coverage table: retry.Limit"
	sed -i '/retry.Limit/d' "$dossier"
	assert_exit 'check: every dossier symbol in the ledger exits 0' 0 fixture_run check "$fx/good" --report "$good/go-retry.md"

	assert_exit 'a later sub-command exits 2' 2 fixture_run triage "$fx/good"
	assert_has 'not implemented names the sub-command, on stderr' "$CAPTURED_ERR" 'not implemented yet: triage'
	assert_exit '--help exits 0' 0 fixture_run --help
	assert_has '--help prints the grammar' "$CAPTURED" 'libs.sh <subcommand> [options]'
	assert_exit '--version exits 0' 0 fixture_run --version
	assert_eq '--version prints the version line' "libs.sh $VERSION ($CONTRACT)" "$CAPTURED"
	assert_exit 'an unknown sub-command is a usage error' 2 fixture_run wat "$fx/good"
	assert_exit 'a flag of another sub-command is a usage error' 2 fixture_run stub "$fx/good" --json
	assert_exit 'an unreadable --report file is a usage error' 2 fixture_run check "$fx/good" --report "$fx/missing.md"
	[[ "$ASSERT_FAILED" -eq 0 ]]
}

# run_self_tests: every function in SELF_TESTS, each as a background job so that
# errexit stays strict inside it while the runner goes on to the next test.
run_self_tests() {
	local t failed=0 pid
	for t in "${SELF_TESTS[@]}"; do
		ASSERT_FAILED=0
		"$t" &
		pid=$!
		wait "$pid" || failed=1
	done
	[[ "$failed" -eq 0 ]]
}

case "${1:-}" in
'') die_usage 'a subcommand is required' ;;
-h | --help) help_text ;;
--version) printf 'libs.sh %s (%s)\n' "$VERSION" "$CONTRACT" ;;
--self-test)
	[[ $# -eq 1 ]] || die_usage '--self-test takes no argument'
	run_self_tests
	;;
*)
	parse_args "$@"
	case "$mode" in
	check) cmd_check ;;
	triage | stub | brief | fresh | index | rollup) not_implemented "$mode" ;;
	esac
	;;
esac
