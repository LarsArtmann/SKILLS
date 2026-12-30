# shellcheck shell=bash
# common.sh: the shared constants, state and helpers of scripts/libs.sh, which
# sources this file right after `set -euo pipefail`, `IFS=$'\n\t'` and
# `LC_ALL=C`. Every function and variable here is binding for the sub-command
# files of this directory. scripts/check-shell.sh lints this file on its own,
# so every variable is assigned and read here.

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
declare -g script_file # the entry point sets its own path after it sources this file
# The options, filled by parse_args (issues belongs to stub, refresh to brief).
# shellcheck disable=SC2034  # each option is read by the sourced lib/<command>.sh files, not in this one
mode='' project_dir='.' json=0 write=0 all=0 plan=0 stamp=0 issues=0 refresh=0 root_dir="$HOME/projects" out_file=''
# shellcheck disable=SC2034  # the two lists are read by the sourced lib/<command>.sh files, not in this one
reports=() libs=()
PROBLEMS=() # the problem lines of validate_report
# Self-test state: the last captured exit code and output, the failure count, the logs.
ASSERT_FAILED=0 STATUS=0 CAPTURED='' CAPTURED_ERR='' SELF_TEST_LOG='' FIXTURE_HOME="$HOME"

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
	local -A allowed=([check]='--report --json' [triage]='--all --json --root' [stub]='--lib --write --issues' [brief]='--lib --refresh --root' [fresh]='--plan --stamp --report --json --root' [index]='--write --json' [rollup]='--root --json --out')
	[[ " ${allowed[$mode]} " == *" $1 "* ]] || die_usage "$1 is not an option of $mode"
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
	m="${m//_/-}"
	printf '%s\n' "${m//\//-}"
}

# library_of MODULE: the first path segment after the owner (httputil for
# github.com/larsartmann/httputil/server_timing), the name of the library checkout.
library_of() {
	local m="${1#github.com/*/}"
	printf '%s\n' "${m%%/*}"
}

# ledger_stats FILE: the `## Capability coverage` ledger of a tier A report, from
# that heading to the next heading: the table data rows and the `- n/a (N): ...`
# group lines. One `found<TAB>name<TAB>value` line per number (rows, yes, no, names,
# line of the heading, declared: 1 when the body says `coverage: partial`), one
# `sym<TAB>line<TAB>name<TAB>text` line per ledger name (bare, after the last dot,
# and as written), one `bad<TAB>line<TAB>cell` line per row whose Used cell is
# neither yes nor no, one `grp<TAB>line<TAB>said<TAB>listed` line per group line
# whose count differs from its names, one `dup<TAB>line<TAB>name` line per second
# occurrence of a name, or `none` when the report has no such table.
ledger_stats() {
	awk -F '|' '
		function cell(c) { gsub(/^[ \t`]+|[ \t`]+$/, "", c); return c }
		function bare(tok) { sub(/[^A-Za-z0-9_.\/].*/, "", tok); sub(/.*\./, "", tok); return tok }
		function note(n, t) {
			if (n == "") return
			if (n in at) print "dup\t" NR "\t" n
			else at[n] = NR
			print "sym\t" NR "\t" n "\t" t
		}
		BEGIN { yes = no = rows = names = declared = 0 }
		{ sub(/\r$/, "") }
		index($0, "coverage: partial") { declared = 1 }
		/^## Capability coverage[ \t]*$/ { want = NR; next }
		want && /^#/ { exit }
		want && /^[ \t]*\|/ {
			if (!seen) { seen = 1; next }
			if (!sep) { sep = 1; next }
			rows++
			used = cell($4)
			if (used == "yes") yes++
			else if (used == "no") no++
			else print "bad\t" NR "\t" used
			text = cell($2)
			note(bare(text), text)
			next
		}
		want && /^[ \t]*- n\/a \([0-9]+\): / {
			match($0, /\([0-9]+\)/)
			said = substr($0, RSTART + 1, RLENGTH - 2) + 0
			listed = 0
			rest = $0
			while (match(rest, /`[^`]+`/)) {
				listed++
				text = substr(rest, RSTART + 1, RLENGTH - 2)
				note(bare(text), text)
				rest = substr(rest, RSTART + RLENGTH)
			}
			names += listed
			if (listed != said) print "grp\t" NR "\t" said "\t" listed
		}
		END {
			if (!seen) { print "none"; exit }
			print "found\tyes\t" yes
			print "found\tno\t" no
			print "found\trows\t" rows
			print "found\tnames\t" names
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

# symbol_name TEXT: the bare name (after the last dot) at the start of a dossier
# list item (`retry.Do`, retry.Do: retries, both give Do).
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

# report_dossier MODULE TAG: the dossier file of the train that owns MODULE, for
# a tag two trains share (the copy <lib>/<tag>.md holds only one of them), else
# the contract copy <lib>/<tag>.md. Falls back to the contract copy without a
# checkout or a train dossier (the self-test fixtures).
report_dossier() {
	local module="$1" tag="$2" lib base train='' dossier='' checkout=''
	lib="$(library_of "$module")"
	base="$DOSSIER_ROOT/$lib"
	if declare -F brief_checkout >/dev/null 2>&1 && declare -F brief_modules >/dev/null 2>&1 && declare -F brief_train_of >/dev/null 2>&1 && declare -F brief_train_name >/dev/null 2>&1; then
		checkout="$(brief_checkout "$lib")"
		if [[ -n "$checkout" ]]; then
			brief_modules "$checkout"
			train="$(brief_train_name "$(brief_train_of "$module")")"
			train="${train:-root}"
			dossier="$base/${train}--${tag}.md"
			if [[ -f "$dossier" ]]; then
				printf '%s\n' "$dossier"
				return 0
			fi
		fi
	fi
	printf '%s\n' "$base/${tag}.md"
}

# validate_report FILE: prints every problem as `FILE:LINE: message` (the line of
# the key, 1 for a structural error) through fail; exit 0 when the report follows
# every rule of the contract, else 1.
validate_report() {
	local file="$1" parsed ln key value k tier module required allowed dossier item name text pair found what
	local found_rows=-1 found_yes=0 found_no=0 found_names=0 found_line=1 found_declared=0 symbols='' missing='' unknown=''
	local re_int='^[0-9]+$'
	local -a ledger=()
	local -A val=() at=() exported=()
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
		while IFS=$'\t' read -r k a b c; do
			case "$k" in
			found) printf -v "found_$a" '%s' "$b" ;;
			sym)
				symbols+="$b"$'\n'
				ledger+=("$b"$'\t'"$c")
				;;
			bad) fail "$file:$a: row $a of the coverage table: Used must be yes or no, n/a symbols belong on a group line (got '$b')" ;;
			grp) fail "$file:$a: n/a group line declares $b symbols but lists $c" ;;
			dup) fail "$file:$a: symbol $b appears twice in the coverage ledger" ;;
			esac
		done < <(ledger_stats "$file")
		if [[ "$found_rows" -lt 0 ]]; then
			fail "$file:1: tier A report has no ## Capability coverage table"
		else
			# Rule 6: the counts follow the ledger, whatever the status says.
			for pair in "exports_total:$((found_rows + found_names)):the rows plus group names of the coverage table" "exports_used:$found_yes:its yes rows" "score_leveraged:$found_yes:its yes rows" "score_applicable:$((found_yes + found_no)):its yes plus no rows"; do
				IFS=: read -r key found what <<<"$pair"
				[[ "${val[$key]:-}" == "$found" ]] || fail "$file:${at[$key]:-1}: $key must equal $what: expected $found, found ${val[$key]:-}"
			done
			# Rule 7: every exported symbol of the dossier is in the ledger once and
			# every ledger name is exported. `status: partial` with the text
			# `coverage: partial` in the body waives this set, never the counts.
			dossier="$(report_dossier "$module" "${val[lib_tag]:-}")"
			if [[ "$found_declared" == 1 && "${val[status]:-}" == partial ]]; then
				: # a partial report may deviate from the symbol set
			elif [[ -f "$dossier" ]]; then
				while IFS= read -r item; do
					name="$(symbol_name "$item")"
					[[ -z "$name" ]] && continue
					exported[$name]=1
					has_line "$symbols" "$name" || missing+="$item, "
				done < <(dossier_symbols "$dossier")
				for pair in "${ledger[@]}"; do
					IFS=$'\t' read -r name text <<<"$pair"
					[[ -n "$name" && -z "${exported[$name]:-}" ]] && unknown+="$text, "
				done
				[[ -z "$missing" ]] || fail "$file:$found_line: symbols missing from the coverage table: ${missing%, }"
				[[ -z "$unknown" ]] || fail "$file:$found_line: symbols unknown to the dossier: ${unknown%, }"
			else
				printf 'coverage: unverified (no dossier for %s)\n' "$(library_of "$module")" >&2
			fi
		fi
	fi
	((${#PROBLEMS[@]} == before))
}

# run_capture CMD...: runs CMD with stdout and stderr captured into CAPTURED and
# CAPTURED_ERR and its exit code into STATUS; a non-zero code never aborts the caller.
run_capture() {
	STATUS=0
	[[ -n "$SELF_TEST_LOG" ]] || SELF_TEST_LOG="$(mktemp)"
	"$@" >"$SELF_TEST_LOG.out" 2>"$SELF_TEST_LOG.err" || STATUS=$?
	# shellcheck disable=SC2034  # read by the self-test functions, in the lib files
	CAPTURED="$(<"$SELF_TEST_LOG.out")"
	# shellcheck disable=SC2034  # same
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
# The tier A ledger has 3 rows (2 yes, 1 no) and one n/a group line with 3 names,
# so its counts are exports_total 6, exports_used 2, score_leveraged 2, score_applicable 3.
fixture_report() {
	local file="$1" tier="$2" module="$3"
	local h64=020188226a201959bd0c2cd73445ffc3cc784e41742d3b373ac04e9b0ff77dec
	local h40=49967dae6f8cd264dadf883d0a74014bc85bff7c
	local bt=$'\x60' # a backtick, kept out of the source so no lint takes it for code
	{
		printf -- '---\ncontract: %s\nmodule: %s\nslug: %s\ntier: %s\n' "$CONTRACT" "$module" "$(slug_of "$module")" "$tier"
		case "$tier" in
		A)
			printf 'verdict: ADOPTED\nscore_leveraged: 2\nscore_applicable: 3\nexports_total: 6\nexports_used: 2\nlib_api_hash: %s\nconsumer_imports_hash: %s\nconsumer_files_hash: %s\nconsumer_head: %s\nlib_tag: v0.9.0\nreviewed_at: 2026-12-22T14:31:05+01:00\nmodules:\n  - github.com/example/consumer\n  - github.com/example/worker\n# a comment line\nissues: []\n' "$h64" "$h64" "$h64" "$h40"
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
				"| ${bt}retry.OnError${bt} | func | no | item 1 of Ranked opportunities |" '' \
				"- n/a (3): the project makes no HTTP calls: ${bt}retry.HTTPClient${bt}, ${bt}retry.HTTPTransport${bt}, ${bt}retry.HTTPRoundTripper${bt}"
		fi
	} >"$file"
}
