#!/usr/bin/env bash
# run-trigger-eval.sh: the trigger-eval battery for one skill, in one command.
#
# WHY THIS EXISTS
#   A trigger eval asks whether the RIGHT skill loads for a user query: the
#   session answers from the installed descriptions alone, so it measures
#   routing, not the procedure. Five batteries ran as hand-rolled per-session
#   loops with different output layouts: prompts and verdicts in chat history,
#   raw answers in whatever files the loop saved. One wrapper, one verdict
#   rule and one output layout make the battery a re-runnable command.
#
# METHOD
#   One fresh non-interactive session per query, strictly one at a time
#   (concurrent sessions fill the provider's concurrency queue), cwd = the
#   repo root so the installed skills are visible, stdin = /dev/null because
#   `crush run` reads it (2026-12-03: a session swallowed the query file):
#     timeout --signal=TERM --kill-after=10 SECS crush run --quiet [-m MODEL] "<wrapper + query>" </dev/null
#   The wrapper asks for exactly three lines: the ONE skill to load first,
#   why, any second skill. Verdict: the first non-empty line, normalised
#   (norm()), must equal the expected skill, or differ for a negative query
#   (`!<skill>`). A timeout on every attempt is a miss, recorded as `timeout`.
#
# Usage:
#   scripts/run-trigger-eval.sh <skill> <query-file> [--out DIR] [--model ID]
#                               [--timeout SECS] [--retry N] [--probe-timeout SECS] [--force]
#   scripts/run-trigger-eval.sh --self-test | -h    offline self-test | this header
#   <skill>        directory at the repo root with a SKILL.md: the expected
#                  skill of every JSON query, and the default --out.
#   <query-file>   JSON array of {"query": "...", "should_trigger": true|false}
#                  (ids P1.. for true, N1.. for false, in file order; needs jq)
#                  or a TSV with the header `id<TAB>expect<TAB>query`: expect
#                  is the skill that must come first, or `!<skill>` for
#                  anything but that skill first.
#   Options: --out DIR (default <skill>/evals/trigger-eval-<YYYY-MM-DD>/),
#   --model ID (for `crush run -m`; default Crush's own), --timeout SECS (per
#   attempt, 240), --retry N (re-runs of a timed-out attempt, exit 124 only; 1),
#   --probe-timeout SECS (probe cap, 60), --force (overwrite existing raw files).
#
# Output (in --out; summary.md also goes to stdout, progress to stderr):
#   probe.raw.txt, probe.meta.txt   the probe's answer and `exit=N secs=M`
#   <id>.raw.txt, <id>.stderr.log   stdout and stderr of the last attempt
#   <id>.meta.txt                   `exit=N secs=M`, plus `retries=K` when re-run
#   queries.tsv                     id, expect, query: the TSV input shape
#   summary.md                      `| id | expect | first | second | verdict |` rows,
#                                   then `trigger-eval: PASS <correct>/<total> correct`
#
# Exit codes: 0 all correct; 1 any miss (a timeout on every attempt is one);
#             2 usage error, malformed query file, refused overwrite, failed probe

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
probe_prompt="Reply with the single word OK."
wrapper_prompt="You are in the repository $repo_root, which holds the installed agent skills. For the user request below, name the ONE skill you would load first (line 1: the skill name only), why (line 2), and any second skill (line 3, or \`none\`). Do not use any tools. Do not ask questions. Answer in exactly three lines.

User request: "
skill_re='[A-Za-z0-9][A-Za-z0-9._-]*'
scratch=()
trap 'for d in "${scratch[@]}"; do trash "$d" 2>/dev/null || rm -rf -- "$d"; done' EXIT

usage_text() {
	sed -n '/^# Usage:/,/^# Exit codes:/p' "${BASH_SOURCE[0]}" |
		sed -e 's/^# \{0,1\}//' -e '/^Exit codes:/d'
}

usage() {
	usage_text >&2
	exit 2
}

die() {
	echo "error: $*" >&2
	exit 2
}

# norm TEXT: the skill name as the model wrote it, in comparable form
norm() {
	printf '%s\n' "$1" | tr -d '`*"' | sed -E \
		-e 's/^[[:space:]]*([-+>]|[0-9]+[.)])[[:space:]]+//' \
		-e 's/[[:space:]]+$//; s/\.$//; s/[[:space:]]+skill$//; s/[[:space:]]+$//' |
		tr '[:upper:]' '[:lower:]'
}

# run_prompt LIMIT KILL_AFTER PROMPT RAW ERR: one attempt; leaves rc and secs
run_prompt() {
	local limit=$1 kill_after=$2 prompt=$3 raw=$4 err=$5 start=$SECONDS
	rc=0
	timeout --signal=TERM --kill-after="$kill_after" "$limit" "${cmd[@]}" "$prompt" </dev/null >"$raw" 2>"$err" || rc=$?
	secs=$((SECONDS - start))
}

# load_queries: fills ids, expects, queries from the JSON or the TSV shape
load_queries() {
	local first id expect query n=1 seen='' err
	local json_check='type == "array" and length > 0 and all(.[]; type == "object" and (.query | type == "string") and (.should_trigger | type == "boolean") and (.query | test("[\t\n\r]") | not))'
	local json_rows='reduce .[] as $q ({p: 0, n: 0, rows: []}; if $q.should_trigger then .p += 1 | .rows += ["P\(.p)\t\($q.query)"] else .n += 1 | .rows += ["N\(.n)\t\($q.query)"] end) | .rows[]'
	mapfile -t lines <"$query_file"
	if [[ ${#lines[@]} -eq 0 ]]; then die "query file is empty: $query_file"; fi
	first=${lines[0]#"${lines[0]%%[![:space:]]*}"}
	if [[ $first != '[' && $first != '{' ]]; then
		IFS=$'\t' read -r id expect query <<<"${lines[0]}"
		if [[ $id != id || $expect != expect || $query != query ]]; then die "malformed TSV query file $query_file: line 1 must be the header id<TAB>expect<TAB>query"; fi
		for line in "${lines[@]:1}"; do
			n=$((n + 1))
			IFS=$'\t' read -r id expect query <<<"$line"
			[[ -z $id ]] && continue
			[[ $id =~ ^$skill_re$ ]] || die "$query_file line $n: id '$id' must be a plain name (letters, digits, dot, underscore, dash)"
			[[ $expect =~ ^!?$skill_re$ ]] || die "$query_file line $n: expect '$expect' must be a skill name or !<skill>"
			[[ -n $query ]] || die "$query_file line $n: query is empty"
			[[ $seen == *" $id "* ]] && die "$query_file line $n: duplicate id $id"
			seen+=" $id"
			ids+=("$id") expects+=("$expect") queries+=("$query")
		done
	else
		command -v jq >/dev/null 2>&1 || die "a JSON query file needs jq on PATH"
		err=$(jq -e "$json_check" "$query_file" 2>&1 >/dev/null) || die "malformed JSON query file $query_file: expect a non-empty array of {\"query\": string, \"should_trigger\": boolean} objects ($err)"
		while IFS=$'\t' read -r id query; do ids+=("$id") expects+=("$skill") queries+=("$query"); done < <(jq -r "$json_rows" "$query_file")
	fi
	[[ ${#ids[@]} -gt 0 ]] || die "query file has no queries: $query_file"
}

# self_test: 10 offline checks against a fake crush, under a temp repo root
self_test() {
	local t s rc got tag passed=0 failed=0
	t="$(mktemp -d)"
	scratch+=("$t")
	s="$t/root/scripts/run-trigger-eval.sh"
	mkdir -p "$t/root/scripts" "$t/root/skill-name" "$t/bin"
	cp "${BASH_SOURCE[0]}" "$s" && chmod +x "$s"
	echo '# skill-name' >"$t/root/skill-name/SKILL.md"
	export PATH="$t/bin:$PATH" FAKE_CRUSH_LOG="$t/calls"
	cat >"$t/bin/crush" <<'EOF'
#!/usr/bin/env bash
# Fake crush for --self-test: the probe gets OK; a query answers from a marker
# in its text: ANSWER:<name> (three lines), HANG (sleep 30), EMPTY (nothing).
prompt=${!#}
if [[ $prompt == *"Reply with the single word OK."* ]]; then
	[[ ${FAKE_CRUSH_PROBE_HANG:-} == 1 ]] && exec sleep 30
	echo OK
	exit 0
fi
echo call >>"$FAKE_CRUSH_LOG"
case $prompt in
*HANG*) exec sleep 30 ;;
*EMPTY*) exit 0 ;;
*) name=${prompt##*ANSWER:}; printf '%s\n' "${name%%[[:space:]]*}" because none ;;
esac
EOF
	chmod +x "$t/bin/crush"
	printf 'id\texpect\tquery\nP1\tskill-name\tANSWER:skill-name\n' >"$t/ok.tsv"
	printf 'id\texpect\tquery\nP1\tskill-name\tANSWER:other-skill\nP2\tskill-name\tEMPTY\n' >"$t/wrong.tsv"
	printf 'id\texpect\tquery\nP1\tskill-name\tANSWER:`skill-name`.\n' >"$t/ticks.tsv"
	printf 'id\texpect\tquery\nP1\tskill-name\tHANG\n' >"$t/hang.tsv"
	printf 'id\texpect\tquery\nN1\t!skill-name\tANSWER:other-skill\n' >"$t/neg.tsv"
	printf '[{"query":"ANSWER:other-skill","should_trigger":false}]\n' >"$t/neg.json"
	printf '[{"query":"ANSWER:skill-name","should_trigger":true},{"query":"ANSWER:other-skill","should_trigger":false}]\n' >"$t/both.json"
	check() {	# N WANT "what" CMD...: CMD must exit WANT
		local n=$1 want=$2 what=$3 got=0 tag=FAIL
		shift 3
		"$@" >/dev/null 2>&1 || got=$?
		if [[ $got -eq $want ]]; then tag=ok; passed=$((passed + 1)); else what+=" (exit $got, want $want)"; failed=$((failed + 1)); fi
		echo "$tag $n - $what"
	}
	# three checks read the run's files too, not only the exit status
	hang_twice() {
		local rc=0
		: >"$FAKE_CRUSH_LOG"
		"$s" skill-name "$t/hang.tsv" --out "$t/o5" --timeout 2 --retry 1 || rc=$?
		[[ $rc -eq 1 && $(grep -c '' "$FAKE_CRUSH_LOG") -eq 2 ]] && grep -q '| timeout | none | MISS |' "$t/o5/summary.md" && grep -q 'retries=1$' "$t/o5/P1.meta.txt"
	}
	probe_hang() {
		local rc=0
		FAKE_CRUSH_PROBE_HANG=1 "$s" skill-name "$t/hang.tsv" --out "$t/o6" --probe-timeout 2 || rc=$?
		[[ $rc -eq 2 && -f "$t/o6/probe.meta.txt" && -z $(ls "$t/o6" | grep -v '^probe[.]') ]]
	}
	json_ids() {
		local rc=0
		"$s" skill-name "$t/both.json" --out "$t/o7" || rc=$?
		[[ $rc -eq 0 && -f "$t/o7/P1.raw.txt" && -f "$t/o7/N1.raw.txt" ]] && grep -q 'PASS 2/2 correct' "$t/o7/summary.md"
	}
	check 1 0 "positive naming the skill passes" "$s" skill-name "$t/ok.tsv"
	check 2 1 "positive naming another skill fails" "$s" skill-name "$t/wrong.tsv" --out "$t/o2"
	check 3 0 "negative query naming another skill passes" "$s" skill-name "$t/neg.json" --out "$t/o3"
	check 4 0 "normalisation accepts a backticked name with a period" "$s" skill-name "$t/ticks.tsv" --out "$t/o4"
	check 5 1 "HANG with --retry 1 runs twice and is reported as timeout" hang_twice
	check 6 2 "a probe that never answers exits 2 and starts no query" probe_hang
	check 7 0 "JSON input yields ids P1, N1 and verdicts from should_trigger" json_ids
	check 8 0 "TSV expect !skill passes on another skill" "$s" skill-name "$t/neg.tsv" --out "$t/o8"
	mkdir -p "$t/o9" && echo stale >"$t/o9/P1.raw.txt"
	check 9 2 "an existing raw file without --force exits 2" "$s" skill-name "$t/ok.tsv" --out "$t/o9"
	check 10 2 "a missing query file exits 2" "$s" skill-name "$t/nope.tsv"
	tag=PASS
	if ((failed > 0)); then tag="FAIL $failed of $((passed + failed))"; fi
	echo "run-trigger-eval self-test: $tag checks"
	((failed == 0)) || exit 1
	exit 0
}

skill="" query_file="" out_dir="" model="" timeout_secs=240 retry=1 probe_timeout=60
force=false selftest=false positionals=()
while [[ $# -gt 0 ]]; do
	case "$1" in
	--out | --model | --timeout | --retry | --probe-timeout)
		[[ $# -ge 2 ]] || die "$1 needs a value"
		case "$1" in
		--out) out_dir=$2 ;;
		--model) model=$2 ;;
		--timeout) timeout_secs=$2 ;;
		--retry) retry=$2 ;;
		--probe-timeout) probe_timeout=$2 ;;
		esac
		shift 2
		;;
	--force) force=true; shift ;;
	--self-test) selftest=true; shift ;;
	-h | --help) usage_text; exit 0 ;;
	-*) die "unknown option: $1 (try -h)" ;;
	*) positionals+=("$1"); shift ;;
	esac
done

if [[ $selftest == true ]]; then
	[[ ${#positionals[@]} -eq 0 ]] || die "--self-test takes no <skill> or <query-file>"
	self_test
fi
[[ ${#positionals[@]} -eq 2 ]] || usage
skill=${positionals[0]} query_file=${positionals[1]}
[[ $skill =~ ^$skill_re$ ]] || die "skill must be a directory name at the repo root, got '$skill'"
[[ -f $repo_root/$skill/SKILL.md ]] || die "not a skill: $repo_root/$skill/SKILL.md is missing"
[[ -f $query_file ]] || die "query file not found: $query_file"
command -v crush >/dev/null 2>&1 || die "crush is not on PATH"
[[ $timeout_secs =~ ^[1-9][0-9]*$ ]] || die "--timeout needs a positive integer of seconds, got '$timeout_secs'"
[[ $probe_timeout =~ ^[1-9][0-9]*$ ]] || die "--probe-timeout needs a positive integer of seconds, got '$probe_timeout'"
[[ $retry =~ ^(0|[1-9][0-9]*)$ ]] || die "--retry needs a non-negative integer, got '$retry'"
[[ -n $out_dir ]] || out_dir="$repo_root/$skill/evals/trigger-eval-$(date +%F)"
[[ $out_dir == /* ]] || out_dir="$PWD/$out_dir"
mkdir -p "$out_dir"
cmd=(crush run --quiet)
if [[ -n $model ]]; then cmd+=(-m "$model"); fi
ids=() expects=() queries=()
load_queries

if [[ $force == false ]]; then
	for id in "${ids[@]}" probe; do [[ -e $out_dir/$id.raw.txt ]] && die "$out_dir/$id.raw.txt exists: pass --force to overwrite"; done
fi

probe_dir="$(mktemp -d)"
scratch+=("$probe_dir")
cd "$probe_dir"
run_prompt "$probe_timeout" 5 "$probe_prompt" "$out_dir/probe.raw.txt" "$out_dir/probe.stderr.log"
cd "$repo_root"
echo "exit=$rc secs=$secs" >"$out_dir/probe.meta.txt"
if [[ $rc -ne 0 ]] || ! grep -q '[^[:space:]]' "$out_dir/probe.raw.txt"; then die "provider probe failed (exit=$rc after ${secs}s, --probe-timeout $probe_timeout, model ${model:-default}): provider quota or concurrency, no query was started; see $out_dir/probe.raw.txt"; fi
echo "probe: exit=$rc secs=$secs" >&2

rows=() correct=0
for i in "${!ids[@]}"; do
	id=${ids[i]} expect=${expects[i]}
	attempts=0
	while :; do
		attempts=$((attempts + 1))
		run_prompt "$timeout_secs" 10 "$wrapper_prompt${queries[i]}" "$out_dir/$id.raw.txt" "$out_dir/$id.stderr.log"
		[[ $rc -eq 124 && $attempts -le $retry ]] || break
	done
	meta="exit=$rc secs=$secs"
	[[ $attempts -gt 1 ]] && meta+=" retries=$((attempts - 1))"
	echo "$meta" >"$out_dir/$id.meta.txt"
	first=timeout second=none verdict=MISS
	if [[ $rc -ne 124 ]]; then
		mapfile -t answer < <(grep -v '^[[:space:]]*$' "$out_dir/$id.raw.txt")
		first=$(norm "${answer[0]:--}") second=$(norm "${answer[2]:-none}")
		if [[ $expect == '!'* && $first != "${expect#!}" && $first != - ]] || [[ $expect != '!'* && $first == "$expect" ]]; then verdict=ok; fi
	fi
	[[ $verdict == ok ]] && correct=$((correct + 1))
	rows+=("| $id | $expect | $first | $second | $verdict |")
	echo "[$((i + 1))/${#ids[@]}] $id $meta first=$first second=$second $verdict" >&2
done
{
	printf 'id\texpect\tquery\n'
	for i in "${!ids[@]}"; do printf '%s\t%s\t%s\n' "${ids[i]}" "${expects[i]}" "${queries[i]}"; done
} >"$out_dir/queries.tsv"
{
	echo '| id | expect | first | second | verdict |'
	echo '|---|---|---|---|---|'
	printf '%s\n' "${rows[@]}"
	echo "trigger-eval: PASS $correct/${#ids[@]} correct"
} | tee "$out_dir/summary.md"
((correct == ${#ids[@]}))
