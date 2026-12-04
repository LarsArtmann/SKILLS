#!/usr/bin/env bash
# run-trigger-eval.sh: the trigger-eval battery for one skill, in one command.
#
# WHY THIS EXISTS
#   A trigger eval asks whether the RIGHT skill loads for a user query. No
#   skill is loaded and no tool runs: the session answers from the installed
#   descriptions alone, so the eval measures routing, not the procedure.
#   Five batteries ran as hand-rolled per-session loops (2026-11-17,
#   2026-11-23, 2026-11-29, 2026-12-03, 2026-12-04), each with its own
#   output layout and verdict bookkeeping: queries and verdicts lived in
#   chat history, raw answers in whatever files the loop remembered to save,
#   and every battery re-typed the loop (2026-12-03: 21 queries queued, 1
#   answered, because `crush run` reads stdin and the first session
#   swallowed the query file). This makes the battery a one-command,
#   re-runnable operation: one prompt wrapper, one verdict rule, one output
#   layout, and a provider probe before the first query so a session that
#   cannot get a model slot does not burn the battery.
#
# METHOD (the established one, unchanged)
#   One fresh non-interactive session per query, strictly one at a time
#   (concurrent sessions fill the provider's concurrency queue):
#     timeout SECS crush run --quiet [-m MODEL] "<wrapper + query>" </dev/null
#   run with cwd = this repository root, so the installed skill list is
#   visible. The wrapper asks for exactly three lines: the ONE skill to load
#   first, why, any second skill. Verdict: the first non-empty line,
#   normalised (lowercase; backticks, quotes, surrounding whitespace, a
#   trailing period and a trailing word "skill" removed), must equal the
#   expected skill, or differ from it for a negative query. A query that
#   times out on every attempt is a miss, recorded as `timeout`.
#
# Usage:
#   scripts/run-trigger-eval.sh <skill> <query-file> [options]
#   scripts/run-trigger-eval.sh --self-test
#
#   <skill>        the skill under test: a directory at the repo root with a
#                  SKILL.md. It defaults --out and is the expected skill of
#                  every query from a JSON file.
#   <query-file>   one of two shapes (ids become file names):
#     JSON array of {"query": "...", "should_trigger": true|false}
#                  ids P1, P2, ... for should_trigger true and N1, N2, ... for
#                  false, both in file order. A positive query must name
#                  <skill> first, a negative one anything else. Needs jq.
#     TSV           header line `id<TAB>expect<TAB>query`; expect is the skill
#                  that must come first, or `!<skill>` for "anything but that
#                  skill first".
#
#   Options:
#     --out DIR             where to write (default
#                           <skill>/evals/trigger-eval-<YYYY-MM-DD>/); created
#                           if missing. An existing <id>.raw.txt or
#                           probe.raw.txt is refused unless --force.
#     --model ID            passed to `crush run -m` (default: Crush's
#                           configured default)
#     --timeout SECS        per query and attempt (default 240)
#     --retry N             re-runs of a query that timed out (default 1: on
#                           2026-12-03 three queries timed out at 150 s and
#                           passed at 240 s)
#     --probe-timeout SECS  cap on the provider probe (default 60)
#     --force               overwrite existing raw files
#     --self-test           offline self-test with a fake crush; takes no
#                           positional argument
#     -h, --help            print this header
#
#   Output (in --out):
#     probe.raw.txt, probe.meta.txt   the probe's answer and `exit=N secs=M`
#     <id>.raw.txt                    verbatim stdout of the last attempt
#     <id>.meta.txt                   `exit=N secs=M`, plus `retries=K` when
#                                     a timed-out query was re-run K times
#     <id>.stderr.log                 the session's stderr (empty if none)
#     queries.tsv                     id, expect, query: the TSV input shape,
#                                     written after the last query
#     summary.md                      the results table and the verdict line;
#                                     also printed to stdout
#   Progress goes to stderr, one line per query.
#
# EXIT CODES
#   0  every query correct
#   1  at least one miss (a timeout on every attempt counts as a miss)
#   2  usage error, missing files, a refused overwrite, or a failed probe
#
# Requirements: `crush` on PATH; `jq` for a JSON query file; `timeout`.

set -euo pipefail
shopt -s extglob

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
probe_prompt="Reply with the single word OK."
wrapper_prompt="You are in the repository $repo_root, which holds the installed agent skills. For the user request below, name the ONE skill you would load first (line 1: the skill name only), why (line 2), and any second skill (line 3, or \`none\`). Do not use any tools. Do not ask questions. Answer in exactly three lines.

User request: "

usage() {
	sed -n '/^# Usage:/,/^# EXIT CODES/p' "${BASH_SOURCE[0]}" |
		sed -e 's/^# \{0,1\}//' -e '/^EXIT CODES/d' >&2
	exit 2
}

die() {
	echo "error: $*" >&2
	exit 2
}

need_value() {
	if [[ $# -lt 2 ]]; then
		die "$1 needs a value"
	fi
}

cleanup_dirs=()
cleanup() {
	local d
	for d in "${cleanup_dirs[@]}"; do
		if [[ -d "$d" && "$d" == "${TMPDIR:-/tmp}"/* ]]; then
			trash "$d" >/dev/null 2>&1 || rm -rf "$d"
		fi
	done
}
trap cleanup EXIT

skill=""
query_file=""
out_dir=""
model=""
timeout_secs=240
retry=1
probe_timeout=60
force=false
want_selftest=false

while [[ $# -gt 0 ]]; do
	case "$1" in
	--out)
		need_value "$@"
		out_dir="$2"
		shift 2
		;;
	--model)
		need_value "$@"
		model="$2"
		shift 2
		;;
	--timeout)
		need_value "$@"
		timeout_secs="$2"
		shift 2
		;;
	--retry)
		need_value "$@"
		retry="$2"
		shift 2
		;;
	--probe-timeout)
		need_value "$@"
		probe_timeout="$2"
		shift 2
		;;
	--force)
		force=true
		shift
		;;
	--self-test)
		want_selftest=true
		shift
		;;
	-h | --help)
		awk 'NR > 1 && /^#/ { print; next } NR > 1 { exit }' "$0"
		exit 0
		;;
	-*)
		echo "error: unknown option '$1'" >&2
		usage
		;;
	*)
		if [[ -z "$skill" ]]; then
			skill="$1"
		elif [[ -z "$query_file" ]]; then
			query_file="$1"
		else
			echo "error: unexpected argument '$1' (expected <skill> and <query-file>)" >&2
			usage
		fi
		shift
		;;
	esac
done

trim() {
	local s="$1"
	s="${s##+([[:space:]])}"
	s="${s%%+([[:space:]])}"
	printf '%s' "$s"
}

normalise() {
	local s="$1"
	s="${s//\`/}"
	s="${s//\'/}"
	s="${s//\"/}"
	s="${s,,}"
	s="$(trim "$s")"
	if [[ $s =~ ^(.*)\.+$ ]]; then
		s="${BASH_REMATCH[1]}"
	fi
	s="${s% skill}"
	printf '%s' "$(trim "$s")"
}

# run_session PROMPT CAP RAW LOG: one fresh non-interactive session under
# `timeout`, leaving exit code and wall seconds in session_exit / session_secs.
# stdin is /dev/null because `crush run` reads it: without the redirect a
# session swallows a `while read` loop's query file (2026-12-03: 21 queued,
# 1 answered).
run_session() {
	local prompt="$1" cap="$2" raw="$3" log="$4" start
	local cmd=(crush run --quiet)
	if [[ -n "$model" ]]; then
		cmd+=(-m "$model")
	fi
	start=$(date +%s)
	set +e
	(
		cd "$repo_root" || exit 1
		timeout --signal=TERM --kill-after=30 "$cap" "${cmd[@]}" "$prompt" </dev/null >"$raw" 2>"$log"
	)
	session_exit=$?
	set -e
	session_secs=$(( $(date +%s) - start))
}

is_timeout() {
	[[ "$1" == 124 || "$1" == 137 ]]
}

# run_query INDEX ID EXPECT QUERY: the session (re-run after a timeout, up to
# $retry times), the verdict, and the per-query files.
run_query() {
	local index="$1" id="$2" expect="$3" query="$4"
	local raw="$out_dir/$id.raw.txt" log="$out_dir/$id.stderr.log"
	local attempts=0 retries=0 first third verdict preview line n=0
	preview="${query:0:60}"
	if ((${#query} > 60)); then
		preview+="..."
	fi
	printf '[%d/%d] %s %s ... ' "$index" "${#ids[@]}" "$id" "$preview" >&2
	while true; do
		run_session "$wrapper_prompt$query" "$timeout_secs" "$raw" "$log"
		attempts=$((attempts + 1))
		if is_timeout "$session_exit" && ((attempts <= retry)); then
			printf 'retry %d/%d ... ' "$attempts" "$retry" >&2
			continue
		fi
		break
	done
	retries=$((attempts - 1))
	{
		printf 'exit=%d secs=%d\n' "$session_exit" "$session_secs"
		if ((retries > 0)); then
			printf 'retries=%d\n' "$retries"
		fi
	} >"$out_dir/$id.meta.txt"

	# An empty answer (no non-empty line) is a miss like a timeout: a
	# negative query did not route anywhere just because nothing came back.
	first=timeout
	third=timeout
	if ! is_timeout "$session_exit"; then
		first=""
		third=""
		while IFS= read -r line || [[ -n "$line" ]]; do
			if [[ -z "${line//[[:space:]]/}" ]]; then
				continue
			fi
			n=$((n + 1))
			case $n in
			1) first="$line" ;;
			3)
				third="$line"
				break
				;;
			esac
		done <"$raw"
		first="$(normalise "$first")"
		third="$(normalise "$third")"
		if [[ -z "$first" ]]; then
			first=empty
		fi
		if [[ -z "$third" ]]; then
			third=-
		fi
	fi
	verdict=MISS
	if [[ "$first" != timeout && "$first" != empty ]]; then
		if [[ "$expect" == '!'* ]]; then
			if [[ "$first" != "${expect#!}" ]]; then
				verdict=PASS
			fi
		elif [[ "$first" == "$expect" ]]; then
			verdict=PASS
		fi
	fi
	printf 'exit=%d secs=%d %s first=%s\n' "$session_exit" "$session_secs" "$verdict" "$first" >&2
	if ((session_exit != 0)) && ! is_timeout "$session_exit"; then
		printf 'note: %s session exit=%d, its stderr is in %s\n' "$id" "$session_exit" "$log" >&2
	fi
	firsts+=("$first")
	seconds+=("$third")
	verdicts+=("$verdict")
}

parse_json_queries() {
	local rows trigger query p=0 n=0
	if ! command -v jq >/dev/null 2>&1; then
		die "jq is required for a JSON query file (or pass a TSV)"
	fi
	if ! rows="$(jq -r '
			if type != "array" or length == 0 then
				error("must be a non-empty JSON array")
			else . end
			| .[]
			| if type == "object" and (.query | type) == "string" and (.query | length) > 0
				and (.query | test("[\t\n\r]") | not)
				and (.should_trigger | type) == "boolean" then
				.
			else
				error("every entry must be an object with a non-empty single-line string \"query\" and a boolean \"should_trigger\"")
			end
			| [(.should_trigger | tostring), .query] | @tsv' "$query_file" 2>&1)"; then
		die "$query_file is not a valid query file: $rows"
	fi
	while IFS=$'\t' read -r trigger query; do
		if [[ "$trigger" == true ]]; then
			p=$((p + 1))
			ids+=("P$p")
			expects+=("$skill")
		else
			n=$((n + 1))
			ids+=("N$n")
			expects+=("!$skill")
		fi
		queries+=("$query")
	done <<<"$rows"
}

parse_tsv_queries() {
	local line id expect query existing ln=0 header_seen=false
	local fields=()
	while IFS= read -r line || [[ -n "$line" ]]; do
		ln=$((ln + 1))
		line="${line%$'\r'}"
		if [[ -z "${line//[[:space:]]/}" ]]; then
			continue
		fi
		if [[ "$header_seen" == false ]]; then
			header_seen=true
			continue
		fi
		IFS=$'\t' read -r -a fields <<<"$line"
		if [[ ${#fields[@]} -ne 3 ]]; then
			die "$query_file line $ln: expected exactly 3 tab-separated fields (id, expect, query), got ${#fields[@]}"
		fi
		id="${fields[0]}"
		expect="${fields[1]}"
		query="${fields[2]}"
		if [[ ! "$id" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
			die "$query_file line $ln: id '$id' must be a file-safe name (letters, digits, '.', '_', '-')"
		fi
		if [[ "$id" == probe ]]; then
			die "$query_file line $ln: id 'probe' is reserved for probe.raw.txt"
		fi
		for existing in "${ids[@]}"; do
			if [[ "$existing" == "$id" ]]; then
				die "$query_file line $ln: duplicate id '$id'"
			fi
		done
		if [[ ! "$expect" =~ ^!?[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
			die "$query_file line $ln: expect '$expect' must be a skill name or '!<skill>'"
		fi
		if [[ -z "${query//[[:space:]]/}" ]]; then
			die "$query_file line $ln: empty query"
		fi
		ids+=("$id")
		expects+=("$expect")
		queries+=("$query")
	done <"$query_file"
	if [[ ${#ids[@]} -eq 0 ]]; then
		die "$query_file has no query rows under the header line"
	fi
}

run_selftest() {
	local self fx repo self_copy pass fail today before
	local q_alpha="route this to alpha" q_beta="route this to beta"
	local q_ticks="answer with ticks" q_hang="this one hangs"
	self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
	fx="$(cd "$(mktemp -d)" && pwd)"
	cleanup_dirs+=("$fx")
	repo="$fx/repo"
	pass=0
	fail=0
	case_env=()
	today="$(date +%F)"

	# A copy of this script inside a fixture repository, so the fake repo
	# root, the skills under test, and the default --out stay under $fx.
	mkdir -p "$repo/scripts" "$repo/alpha" "$repo/beta" "$fx/bin"
	self_copy="$repo/scripts/$(basename "$self")"
	cp "$self" "$self_copy"
	touch "$repo/alpha/SKILL.md" "$repo/beta/SKILL.md"
	self=(bash "$self_copy")
	: >"$fx/empty.txt"

	printf 'SHOULD-NOT-BE-READ: the row a while-read loop would have fed to the next session\n' >"$fx/stdin.txt"
	: >"$fx/crush.log"
	export PATH="$fx/bin:$PATH" FAKE_CRUSH_LOG="$fx/crush.log"

	# The fake answers from the query text alone. It logs cwd, model, stdin
	# state and the wrapper check per call, hangs (exec sleep, so TERM from
	# timeout reaches it) for one designated query, and can hang or answer
	# nothing to the probe.
	cat >"$fx/bin/crush" <<'FAKE_CRUSH'
#!/usr/bin/env bash
set -uo pipefail
model=default prompt="" stdin_state=closed line wrapper=no
while [[ $# -gt 0 ]]; do
	case "$1" in
	-m)
		model="$2"
		shift 2
		;;
	run | --quiet | -*) shift ;;
	*)
		prompt="$1"
		shift
		;;
	esac
done
if IFS= read -r line; then
	stdin_state="OPEN:$line"
fi
case "$prompt" in
*"Answer in exactly three lines."*) wrapper=yes ;;
esac
printf 'cwd=%s\tmodel=%s\tstdin=%s\twrapper=%s\trequest=%s\n' "$PWD" "$model" "$stdin_state" "$wrapper" "${prompt##*User request: }" >>"${FAKE_CRUSH_LOG:?}"
if [[ "$stdin_state" != closed ]]; then
	exit 9
fi
case "$prompt" in
*"Reply with the single word OK."*)
	if [[ -n "${FAKE_CRUSH_HANG_PROBE:-}" ]]; then
		exec sleep 60
	fi
	if [[ -n "${FAKE_CRUSH_EMPTY_PROBE:-}" ]]; then
		exit 0
	fi
	echo OK
	;;
*"this one hangs"*) exec sleep 60 ;;
*"route this to alpha"*) printf 'alpha\nIt owns the request.\nnone\n' ;;
*"route this to beta"*) printf 'beta\nIt owns the request instead.\nnone\n' ;;
*"answer with ticks"*) printf '`Alpha`.\nIt matches the request.\nnone\n' ;;
*)
	echo "fake crush: no canned answer" >&2
	exit 9
	;;
esac
FAKE_CRUSH
	chmod +x "$fx/bin/crush"

	# check LABEL EXPECTED ACTUAL: string equality, a mismatch prints both.
	check() {
		if [[ "$2" == "$3" ]]; then
			pass=$((pass + 1))
		else
			fail=$((fail + 1))
			printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$1" "$2" "$3" >&2
		fi
	}

	# check_re LABEL ERE TEXT: the extended regex matches some line of TEXT.
	check_re() {
		if grep -Eq -- "$2" <<<"$3"; then
			pass=$((pass + 1))
		else
			fail=$((fail + 1))
			printf 'FAIL %s\n  expected a line matching: %s\n  actual:   %s\n' "$1" "$2" "$3" >&2
		fi
	}

	# run_case ARGS...: run the copy with fake-crush PATH first; leaves exit
	# code, stdout and stderr in case_code / case_out / case_err.
	run_case() {
		case_code=0
		case_out="$("${case_env[@]}" "${self[@]}" "$@" <"$fx/stdin.txt" 2>"$fx/stderr.log")" || case_code=$?
		case_err="$(cat "$fx/stderr.log")"
		case_env=()
	}

	# expect_exit LABEL CODE ARGS...: run the copy and compare only the exit code.
	expect_exit() {
		local label="$1" want="$2" got=0
		shift 2
		"${case_env[@]}" "${self[@]}" "$@" <"$fx/stdin.txt" >/dev/null 2>"$fx/stderr.log" || got=$?
		case_env=()
		check "$label (stderr: $(head -n 1 "$fx/stderr.log"))" "$want" "$got"
	}

	exists() {
		if [[ -e "$1" ]]; then
			printf 'present\n'
		else
			printf 'absent\n'
		fi
	}

	lines_in() {
		awk 'END { print NR }' "$1"
	}

	last_line() {
		printf '%s\n' "$1" | tail -n 1
	}

	check "normalise: backticks, case, trailing period" "skill-name" "$(normalise "\`Skill-Name\`.")"
	check "normalise: trailing word skill and period" "census-digest" "$(normalise 'Census-Digest skill.')"
	check "normalise: double quotes" "stack-selection" "$(normalise '"stack-selection"')"
	check "normalise: single quotes and surrounding whitespace" "go-release" "$(normalise \"  'Go-Release'  \")"
	check "normalise: none stays none" "none" "$(normalise 'None.')"
	check "normalise: a why-sentence is not a skill name" "it owns the fleet survey" "$(normalise 'It owns the fleet survey.')"

	printf 'id\texpect\tquery\nS1\talpha\t%s\nS2\talpha\t%s\nS3\t!alpha\t%s\nS4\t!alpha\t%s\nS5\talpha\t%s\nS6\talpha\t%s\n' \
		"$q_alpha" "$q_beta" "$q_beta" "$q_alpha" "$q_ticks" "$q_hang" >"$fx/battery.tsv"
	run_case alpha "$fx/battery.tsv" --out "$fx/out-a" --model test/model --timeout 2
	check "TSV battery with misses: exit 1" 1 "$case_code"
	check "TSV battery: verdict line counts 3 of 6" "trigger-eval: PASS 3/6 correct" "$(last_line "$case_out")"
	check "TSV battery: results table" \
		"$(printf '%s\n' '| S1 | alpha | alpha | none | PASS |' '| S2 | alpha | beta | none | MISS |' '| S3 | !alpha | beta | none | PASS |' '| S4 | !alpha | alpha | none | MISS |' '| S5 | alpha | alpha | none | PASS |' '| S6 | alpha | timeout | timeout | MISS |')" \
		"$(printf '%s\n' "$case_out" | grep '^|')"
	check "TSV battery: the table is the last block, the verdict line the last line" \
		"$(printf '%s\n' '| S6 | alpha | timeout | timeout | MISS |' 'trigger-eval: PASS 3/6 correct')" \
		"$(printf '%s\n' "$case_out" | tail -n 2)"
	check "TSV battery: summary.md is the stdout text" "$case_out" "$(cat "$fx/out-a/summary.md")"
	check_re "progress line of an answered query" '^\[1/6\] S1 route this to alpha \.\.\. exit=0 secs=[0-9]+ PASS first=alpha$' "$case_err"
	check_re "a timeout is re-run once, then reported" '^\[6/6\] S6 this one hangs \.\.\. exit=124 secs=[0-9]+ retry 1/1 \.\.\. exit=124 secs=[0-9]+ MISS first=timeout$' "$case_err"
	check "raw answer is verbatim" "$(printf 'alpha\nIt owns the request.\nnone')" "$(cat "$fx/out-a/S1.raw.txt")"
	check_re "meta of an answered query: one line, no retries" '^exit=0 secs=[0-9]+$' "$(cat "$fx/out-a/S1.meta.txt")"
	check "meta of an answered query has exactly one line" 1 "$(lines_in "$fx/out-a/S1.meta.txt")"
	check_re "meta of a timed-out query: exit, secs, retries" '^exit=124 secs=[0-9]+ retries=1 $' "$(tr '\n' ' ' <"$fx/out-a/S6.meta.txt")"
	check "a killed session printed nothing to stdout" 0 "$(lines_in "$fx/out-a/S6.raw.txt")"
	check "probe answer" "OK" "$(cat "$fx/out-a/probe.raw.txt")"
	check_re "probe meta" '^exit=0 secs=[0-9]+$' "$(cat "$fx/out-a/probe.meta.txt")"
	check "queries.tsv carries id, expect, query" \
		"$(printf 'id\texpect\tquery\nS1\talpha\t%s\nS2\talpha\t%s\nS3\t!alpha\t%s\nS4\t!alpha\t%s\nS5\talpha\t%s\nS6\talpha\t%s' "$q_alpha" "$q_beta" "$q_beta" "$q_alpha" "$q_ticks" "$q_hang")" \
		"$(cat "$fx/out-a/queries.tsv")"
	check "sessions started: probe, six queries, one retry" 8 "$(lines_in "$fx/crush.log")"
	check "every session: cwd is the repo root, model passed through, stdin closed" \
		"cwd=$repo model=test/model stdin=closed" "$(cut -f1-3 "$fx/crush.log" | sort -u)"
	check "every query prompt carries the three-line wrapper" "yes" "$(tail -n +2 "$fx/crush.log" | cut -f4 | sort -u)"
	check "queries ran strictly in file order, the timeout once more" \
		"$(printf '%s\n' "$q_alpha" "$q_beta" "$q_beta" "$q_alpha" "$q_ticks" "$q_hang" "$q_hang")" \
		"$(tail -n +2 "$fx/crush.log" | cut -f5 | sed 's/^request=//')"
	check "probe prompt is the fixed one" "request=Reply with the single word OK." "$(head -n 1 "$fx/crush.log" | cut -f5)"

	run_case alpha "$fx/battery.tsv" --out "$fx/out-a" --model test/model --timeout 2
	check "existing raw file without --force: exit 2" 2 "$case_code"
	check_re "refusal names the file and --force" "error: [.]*/out-a/S1[.]raw[.]txt exists.*--force" "$case_err"
	check "refusal started no session" 8 "$(lines_in "$fx/crush.log")"

	printf 'id\texpect\tquery\nS1\talpha\t%s\nS2\t!alpha\t%s\n' "$q_alpha" "$q_beta" >"$fx/clean.tsv"
	run_case alpha "$fx/clean.tsv" --out "$fx/out-c" --retry 0
	check "all correct: exit 0" 0 "$case_code"
	check "all correct: verdict line" "trigger-eval: PASS 2/2 correct" "$(last_line "$case_out")"
	check "all correct: table" \
		"$(printf '%s\n' '| S1 | alpha | alpha | none | PASS |' '| S2 | !alpha | beta | none | PASS |')" \
		"$(printf '%s\n' "$case_out" | grep '^|')"
	check_re "no --model: the summary names Crush's default" 'Model: .Crush.s configured default.' "$case_out"
	check "no --model: crush run got no -m" "model=default" "$(tail -n 3 "$fx/crush.log" | cut -f2 | sort -u)"
	before="$(lines_in "$fx/crush.log")"
	run_case alpha "$fx/clean.tsv" --out "$fx/out-c" --retry 0
	check "rerun into the same dir without --force: exit 2" 2 "$case_code"
	check "rerun refused: no session started" "$before" "$(lines_in "$fx/crush.log")"
	run_case alpha "$fx/clean.tsv" --out "$fx/out-c" --retry 0 --force
	check "rerun with --force: exit 0" 0 "$case_code"
	check "rerun with --force: sessions started again" "$((before + 3))" "$(lines_in "$fx/crush.log")"

	printf '[\n  {"query": "%s", "should_trigger": true},\n  {"query": "%s", "should_trigger": false},\n  {"query": "%s", "should_trigger": true},\n  {"query": "%s", "should_trigger": false}\n]\n' \
		"$q_alpha" "$q_beta" "$q_ticks" "$q_alpha" >"$fx/battery.json"
	run_case alpha "$fx/battery.json" --out "$fx/out-j" --model test/model
	check "JSON battery: a negative query naming the skill is a miss, exit 1" 1 "$case_code"
	check "JSON battery: verdict line counts 3 of 4" "trigger-eval: PASS 3/4 correct" "$(last_line "$case_out")"
	check "JSON battery: ids P, N in file order, expect is the skill or !skill" \
		"$(printf 'id\texpect\tquery\nP1\talpha\t%s\nN1\t!alpha\t%s\nP2\talpha\t%s\nN2\t!alpha\t%s' "$q_alpha" "$q_beta" "$q_ticks" "$q_alpha")" \
		"$(cat "$fx/out-j/queries.tsv")"
	check "JSON battery: table" \
		"$(printf '%s\n' '| P1 | alpha | alpha | none | PASS |' '| N1 | !alpha | beta | none | PASS |' '| P2 | alpha | alpha | none | PASS |' '| N2 | !alpha | alpha | none | MISS |')" \
		"$(printf '%s\n' "$case_out" | grep '^|')"
	for f in P1 N1 P2 N2; do
		check "JSON battery: $f.raw.txt written" "present" "$(exists "$fx/out-j/$f.raw.txt")"
	done

	run_case alpha "$fx/clean.tsv"
	check "default --out: exit 0" 0 "$case_code"
	check "default --out is <skill>/evals/trigger-eval-<date>" "present" "$(exists "$repo/alpha/evals/trigger-eval-$today/summary.md")"

	printf 'id\texpect\tquery\nS6\talpha\t%s\n' "$q_hang" >"$fx/hang.tsv"
	run_case alpha "$fx/hang.tsv" --out "$fx/out-h" --model test/model --timeout 2 --retry 0
	check "--retry 0: a timeout is a miss, exit 1" 1 "$case_code"
	check "--retry 0: verdict line counts 0 of 1" "trigger-eval: PASS 0/1 correct" "$(last_line "$case_out")"
	check_re "--retry 0: meta without a retries line" '^exit=124 secs=[0-9]+$' "$(cat "$fx/out-h/S6.meta.txt")"
	check "--retry 0: the query ran once" "request=$q_hang" "$(tail -n 1 "$fx/crush.log" | cut -f5)"

	before="$(lines_in "$fx/crush.log")"
	case_env=(env FAKE_CRUSH_HANG_PROBE=1)
	run_case alpha "$fx/clean.tsv" --out "$fx/out-p" --model test/model --probe-timeout 2
	check "probe that never answers: exit 2" 2 "$case_code"
	check_re "probe failure names the model, the timeout, and the likely cause" "error: .*model .test/model..*--probe-timeout 2.*quota or concurrency" "$case_err"
	check "probe failure: probe.raw.txt kept" "present" "$(exists "$fx/out-p/probe.raw.txt")"
	check "probe failure: no query ran" "absent" "$(exists "$fx/out-p/S1.raw.txt")"
	check "probe failure: no stdout" "" "$case_out"
	check "probe failure: only the probe was started" "$((before + 1))" "$(lines_in "$fx/crush.log")"
	case_env=(env FAKE_CRUSH_EMPTY_PROBE=1)
	run_case alpha "$fx/clean.tsv" --out "$fx/out-q" --model test/model
	check "probe with an empty answer: exit 2" 2 "$case_code"

	expect_exit "no arguments" 2
	expect_exit "only the skill" 2 alpha
	expect_exit "unknown skill" 2 no-such-skill "$fx/clean.tsv"
	expect_exit "skill name with a path" 2 ../alpha "$fx/clean.tsv"
	expect_exit "missing query file" 2 alpha "$fx/missing.tsv"
	expect_exit "three positionals" 2 alpha "$fx/clean.tsv" extra
	expect_exit "unknown option" 2 alpha "$fx/clean.tsv" --bogus
	expect_exit "--timeout without a value" 2 alpha "$fx/clean.tsv" --timeout
	expect_exit "non-numeric --timeout" 2 alpha "$fx/clean.tsv" --timeout x
	expect_exit "zero --timeout" 2 alpha "$fx/clean.tsv" --timeout 0
	expect_exit "non-numeric --retry" 2 alpha "$fx/clean.tsv" --retry x
	expect_exit "non-numeric --probe-timeout" 2 alpha "$fx/clean.tsv" --probe-timeout x
	expect_exit "--self-test with a positional" 2 alpha --self-test
	expect_exit "empty query file" 2 alpha "$fx/empty.txt"
	expect_exit "unrecognised query file" 2 alpha "$fx/stdin.txt"
	printf 'id\tquery\nS1\troute this to alpha\n' >"$fx/bad-header.tsv"
	expect_exit "TSV without the expect column" 2 alpha "$fx/bad-header.tsv"
	printf 'id\texpect\tquery\nS1\talpha\n' >"$fx/bad-row.tsv"
	expect_exit "TSV row with two fields" 2 alpha "$fx/bad-row.tsv"
	printf 'id\texpect\tquery\nS1\talpha\ta\nS1\t!alpha\tb\n' >"$fx/dup-id.tsv"
	expect_exit "TSV with a duplicate id" 2 alpha "$fx/dup-id.tsv"
	printf 'id\texpect\tquery\nS1\t!!alpha\ta\n' >"$fx/bad-expect.tsv"
	expect_exit "TSV with a malformed expect" 2 alpha "$fx/bad-expect.tsv"
	printf 'id\texpect\tquery\na/b\talpha\ta\n' >"$fx/bad-id.tsv"
	expect_exit "TSV with an id that is not file-safe" 2 alpha "$fx/bad-id.tsv"
	printf 'id\texpect\tquery\nprobe\talpha\ta\n' >"$fx/reserved-id.tsv"
	expect_exit "TSV with the reserved id probe" 2 alpha "$fx/reserved-id.tsv"
	printf 'id\texpect\tquery\n' >"$fx/no-rows.tsv"
	expect_exit "TSV without rows" 2 alpha "$fx/no-rows.tsv"
	printf '[{"query": "a", "should_trigger": "yes"}]' >"$fx/bad-json.json"
	expect_exit "JSON with a string should_trigger" 2 alpha "$fx/bad-json.json"
	printf '[{"query": 1, "should_trigger": true}]' >"$fx/bad-json2.json"
	expect_exit "JSON with a numeric query" 2 alpha "$fx/bad-json2.json"
	printf '[{"query": "a"}]' >"$fx/bad-json3.json"
	expect_exit "JSON entry without should_trigger" 2 alpha "$fx/bad-json3.json"
	printf '{"query": "a", "should_trigger": true}' >"$fx/bad-json4.json"
	expect_exit "JSON object instead of an array" 2 alpha "$fx/bad-json4.json"
	printf '[{"query": "a", "should_trigger": true},' >"$fx/bad-json5.json"
	expect_exit "JSON with a syntax error" 2 alpha "$fx/bad-json5.json"
	run_case --help
	check "--help: exit 0" 0 "$case_code"
	check_re "--help prints the header" '^run-trigger-eval[.]sh: ' "$case_out"
	check_re "--help carries the usage line" '^Usage:' "$case_out"
	run_case
	check_re "no arguments: usage on stderr, exit 2" '^Usage: .*<skill> <query-file> \[--out DIR\].*--self-test' "$case_err"
	printf 'total %d checks\n' "$((pass + fail))" >&2
	if ((fail > 0)); then
		printf 'run-trigger-eval self-test: FAIL (%d of %d checks failed)\n' "$fail" "$((pass + fail))"
		exit 1
	fi
	printf 'run-trigger-eval self-test: PASS %d checks\n' "$pass"
}

if [[ "$want_selftest" == true ]]; then
	if [[ -n "$skill" || -n "$query_file" ]]; then
		die "--self-test takes no <skill> or <query-file>"
	fi
	run_selftest
	exit 0
fi

if [[ -z "$skill" || -z "$query_file" ]]; then
	usage
fi
if [[ ! "$skill" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
	die "'$skill' is not a skill directory name"
fi
if [[ ! -f "$repo_root/$skill/SKILL.md" ]]; then
	die "$skill/SKILL.md not found under $repo_root ($skill must be a skill directory at the repo root)"
fi
if [[ ! -f "$query_file" ]]; then
	die "query file not found: $query_file"
fi
query_file="$(cd "$(dirname "$query_file")" && pwd)/$(basename "$query_file")"

for spec in "timeout:$timeout_secs" "probe-timeout:$probe_timeout" "retry:$retry"; do
	if [[ ! "${spec#*:}" =~ ^[0-9]+$ ]]; then
		die "--${spec%%:*} needs a whole number (got '${spec#*:}')"
	fi
done
if ((timeout_secs < 1 || probe_timeout < 1)); then
	die "--timeout and --probe-timeout must be at least 1"
fi

ids=()
expects=()
queries=()
first_line="$(grep -m1 -v '^[[:space:]]*$' "$query_file" || true)"
first_line="${first_line%$'\r'}"
case "$first_line" in
'['*) parse_json_queries ;;
$'id\texpect\tquery') parse_tsv_queries ;;
*)
	die "unrecognised query file $query_file: expected a JSON array of {query, should_trigger} objects or a TSV with the header line id<TAB>expect<TAB>query"
	;;
esac

if [[ -z "$out_dir" ]]; then
	out_dir="$repo_root/$skill/evals/trigger-eval-$(date +%F)"
fi
mkdir -p "$out_dir"
out_dir="$(cd "$out_dir" && pwd)"
for id in probe "${ids[@]}"; do
	if [[ -e "$out_dir/$id.raw.txt" && "$force" != true ]]; then
		die "$out_dir/$id.raw.txt exists from an earlier run; pass --force to overwrite it, or --out a new directory"
	fi
done
if ! command -v crush >/dev/null 2>&1; then
	die "crush not on PATH"
fi

if [[ -n "$model" ]]; then
	model_label="$model"
else
	model_label="Crush's configured default"
fi
echo "skill:   $skill" >&2
echo "queries: ${#ids[@]} from $query_file" >&2
echo "out:     $out_dir" >&2
echo "model:   $model_label" >&2

printf 'probe ... ' >&2
run_session "$probe_prompt" "$probe_timeout" "$out_dir/probe.raw.txt" "$out_dir/probe.stderr.log"
printf 'exit=%d secs=%d\n' "$session_exit" "$session_secs" >"$out_dir/probe.meta.txt"
printf 'exit=%d secs=%d\n' "$session_exit" "$session_secs" >&2
if ((session_exit != 0)) || ! grep -q '[^[:space:]]' "$out_dir/probe.raw.txt"; then
	die "provider probe failed: model '$model_label' did not answer (exit=$session_exit after ${session_secs}s, --probe-timeout $probe_timeout); check the provider's quota or concurrency, then re-run. Answer so far: $out_dir/probe.raw.txt"
fi

firsts=()
seconds=()
verdicts=()
for i in "${!ids[@]}"; do
	run_query "$((i + 1))" "${ids[$i]}" "${expects[$i]}" "${queries[$i]}"
done

{
	printf 'id\texpect\tquery\n'
	for i in "${!ids[@]}"; do
		printf '%s\t%s\t%s\n' "${ids[$i]}" "${expects[$i]}" "${queries[$i]}"
	done
} >"$out_dir/queries.tsv"

correct=0
for v in "${verdicts[@]}"; do
	if [[ "$v" == PASS ]]; then
		correct=$((correct + 1))
	fi
done

{
	printf '# Trigger-eval battery: %s, %s\n\n' "$skill" "$(date +%F)"
	# The backticks are markdown code spans; the text goes into summary.md as is.
	printf 'One fresh \`crush run --quiet\` session per query, run one at a time with cwd \`%s\` (the installed skill list is visible), no tools, exactly three lines: the skill to load first, why, any second skill. Model: \`%s\`. Cap per attempt: %d s; a timed-out query was re-run at most %d time(s). Verdict rule: the first non-empty line, normalised (lowercase; backticks, quotes, surrounding whitespace, a trailing period and a trailing word "skill" removed), must equal \`expect\`, or differ from it when expect is \`!%s\`; a query that timed out on every attempt is a miss, recorded as \`timeout\` (an empty answer as \`empty\`). Queries as run: \`queries.tsv\`; raw answers \`<id>.raw.txt\`; timings \`<id>.meta.txt\`.\n\n' \
		"$repo_root" "$model_label" "$timeout_secs" "$retry" '<skill>'
	printf '## Results: %d/%d correct\n\n' "$correct" "${#ids[@]}"
	printf '| id | expect | first | second | verdict |\n'
	printf '| --- | --- | --- | --- | --- |\n'
	for i in "${!ids[@]}"; do
		printf '| %s | %s | %s | %s | %s |\n' "${ids[$i]}" "${expects[$i]}" "${firsts[$i]//|/\\|}" "${seconds[$i]//|/\\|}" "${verdicts[$i]}"
	done
	printf '\n'
	printf 'trigger-eval: PASS %d/%d correct\n' "$correct" "${#ids[@]}"
} >"$out_dir/summary.md"
cat "$out_dir/summary.md"

if ((correct < ${#ids[@]})); then
	exit 1
fi
exit 0
