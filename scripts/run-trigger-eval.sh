#!/usr/bin/env bash
# run-trigger-eval.sh: the trigger-eval battery for one skill, in one command.
#
# WHY THIS EXISTS
#   A trigger eval asks whether the RIGHT skill loads for a user query: the
#   session answers from the installed descriptions alone, so it measures
#   routing, not procedure. Five batteries ran as hand-rolled per-session
#   loops with different layouts (prompts and verdicts in chat history, raw
#   answers wherever the loop saved them). One wrapper, one verdict rule and
#   one output layout make the battery a re-runnable command.
#
# METHOD
#   One fresh non-interactive session per query, strictly one at a time (concurrent
#   sessions fill the provider's concurrency queue), cwd = the repo root so the
#   installed skills are visible, stdin = /dev/null because `crush run` reads it
#   (2026-12-03: a session swallowed the query file):
#     timeout --signal=TERM --kill-after=10 SECS crush run --quiet [-m MODEL] "<wrapper + query>" </dev/null
#   The wrapper asks for exactly three lines: the ONE skill to load first, why, any
#   second skill. Verdict: the first non-empty line, normalised (norm()), must equal
#   the expected skill, or differ for a negative query (`!<skill>`). A timeout on
#   every attempt is a miss, recorded as `timeout`.
#
# Usage:
#   scripts/run-trigger-eval.sh <skill> <query-file> [--out DIR] [--model ID]
#                               [--timeout SECS] [--retry N] [--probe-timeout SECS] [--force]
#   scripts/run-trigger-eval.sh --self-test | -h    offline self-test | this header
#   <skill>        directory at the repo root with a SKILL.md: the expected skill
#                  of every JSON query, and the default --out.
#   <query-file>   JSON array of {"query": "...", "should_trigger": true|false} (ids
#                  P1.. / N1.., expect <skill> / !<skill>, in file order; needs jq),
#                  or a TSV: header `id<TAB>expect<TAB>query`; expect is the skill
#                  that must come first, or `!<skill>` for anything but that skill first.
#   Options: --out DIR (default <skill>/evals/trigger-eval-<YYYY-MM-DD>/),
#   --model ID (for `crush run -m`; default Crush's own), --timeout SECS (per
#   attempt, 240), --retry N (re-runs of a timed-out attempt, exit 124 only; 1),
#   --probe-timeout SECS (probe cap, 60), --force (overwrite existing raw files).
#
# Output (in --out; summary.md also goes to stdout, progress to stderr):
#   probe.raw.txt, probe.stderr.log, probe.meta.txt   the probe's stdout, stderr and `exit=N secs=M`
#   <id>.raw.txt, <id>.stderr.log, <id>.meta.txt      the last attempt's stdout, stderr,
#                                 `exit=N secs=M`, plus `retries=K` when it was re-run
#   queries.tsv   id, expect, query: the TSV input shape
#   summary.md    `| id | expect | first | second | verdict |` rows, then `trigger-eval: PASS <correct>/<total> correct`
#
# Exit codes: 0 all correct (self-test: all checks ok); 1 any miss, or a failed
#             self-test check (a timeout on every attempt is one); 2 usage error,
#             malformed query file, refused overwrite, failed probe

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
probe_prompt="Reply with the single word OK."
wrapper_prompt="You are in the repository $repo_root, which holds the installed agent skills. For the user request below, name the ONE skill you would load first (line 1: the skill name only), why (line 2), and any second skill (line 3, or \`none\`). Do not use any tools. Do not ask questions. Answer in exactly three lines.

User request: "
skill_re='[A-Za-z0-9][A-Za-z0-9._-]*'
scratch=()
# A named cleanup gives the loop variable the scope a trap string lacks; the
# ${scratch[@]+...} expansion keeps `set -u` quiet while scratch is still empty.
cleanup() {
	local d
	for d in ${scratch[@]+"${scratch[@]}"}; do trash "$d" 2>/dev/null || rm -rf -- "$d"; done
}
trap cleanup EXIT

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
	printf '%s\n' "$1" | tr -d "\`*\"'" | sed -E \
		-e 's/^[[:space:]]*([-+>]|[0-9]+[.)])[[:space:]]+//; s/^[[:space:]]+//' \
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
	local first id expect query line n=0 p=0 seen='' err flag
	local json_check='type == "array" and length > 0 and all(.[]; type == "object" and (.query | type == "string") and (.should_trigger | type == "boolean") and (.query | test("[\t\n\r]") | not))'
	mapfile -t lines <"$query_file"
	if [[ ${#lines[@]} -eq 0 ]]; then die "query file is empty: $query_file"; fi
	first=${lines[0]#"${lines[0]%%[![:space:]]*}"}
	if [[ $first != '['* && $first != '{' ]]; then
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
		# should_trigger decides both the id prefix and the expectation.
		while IFS=$'\t' read -r flag query; do
			[[ $flag == true ]] && expect=$skill || expect="!$skill"
			[[ $flag == true ]] && id="P$((++p))" || id="N$((++n))"
			ids+=("$id") expects+=("$expect") queries+=("$query")
		done < <(jq -r '.[] | "\(.should_trigger)\t\(.query)"' "$query_file")
	fi
	[[ ${#ids[@]} -gt 0 ]] || die "query file has no queries: $query_file"
}

# self_test: 10 offline checks against a fake crush, under a temp repo root
self_test() {
	local t s tag what passed=0 failed=0
	t="$(mktemp -d)" && scratch+=("$t")
	s="$t/root/scripts/run-trigger-eval.sh"
	mkdir -p "$t/root/scripts" "$t/root/skill-name" "$t/bin"
	cp "${BASH_SOURCE[0]}" "$s" && chmod +x "$s" && echo '# skill-name' >"$t/root/skill-name/SKILL.md"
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
	printf 'id\texpect\tquery\nP1\tskill-name\tANSWER:%s\n' "\`skill-name\`." >"$t/ticks.tsv"
	printf 'id\texpect\tquery\nP1\tskill-name\tHANG\n' >"$t/hang.tsv"
	printf 'id\texpect\tquery\nN1\t!skill-name\tANSWER:other-skill\n' >"$t/neg.tsv"
	printf '[{"query":"ANSWER:other-skill","should_trigger":false}]\n' >"$t/neg.json"
	printf '[{"query":"ANSWER:skill-name","should_trigger":true},{"query":"ANSWER:other-skill","should_trigger":false}]\n' >"$t/both.json"
	pass() { echo "ok $1 - $2" && ((++passed)); }
	fail() { echo "FAIL $1 - $2" && ((++failed)); }
	# check N WANT "what" ARGS...: the copied script, run with ARGS, must exit WANT
	check() {
		local n=$1 want=$2 what=$3 got=0
		"$s" "${@:4}" >/dev/null 2>&1 || got=$?
		if [[ $got -eq $want ]]; then pass "$n" "$what"; else fail "$n" "$what (exit $got, want $want)"; fi
	}
	# The checks that also read the run's files assert inside the function: 0 means ok.
	hang_twice() {
		local rc=0
		: >"$FAKE_CRUSH_LOG"
		"$s" skill-name "$t/hang.tsv" --out "$t/o5" --timeout 1 --retry 1 >/dev/null 2>&1 || rc=$?
		[[ $rc -eq 1 && $(grep -c '' "$FAKE_CRUSH_LOG") -eq 2 ]] && grep -q '| timeout | none | MISS |' "$t/o5/summary.md" && grep -q 'retries=1$' "$t/o5/P1.meta.txt"
	}
	probe_hang() {
		local rc=0 f
		FAKE_CRUSH_PROBE_HANG=1 "$s" skill-name "$t/hang.tsv" --out "$t/o6" --probe-timeout 1 >/dev/null 2>&1 || rc=$?
		[[ $rc -eq 2 && -f "$t/o6/probe.meta.txt" ]] || return 1
		for f in "$t/o6"/*; do [[ ${f##*/} == probe.* ]] || return 1; done
	}
	json_ids() {
		local rc=0
		"$s" skill-name "$t/both.json" --out "$t/o7" >/dev/null 2>&1 || rc=$?
		[[ $rc -eq 0 && -f "$t/o7/P1.raw.txt" && -f "$t/o7/N1.raw.txt" ]] && grep -q '| N1 | !skill-name | other-skill | none | ok |' "$t/o7/summary.md" && grep -q 'PASS 2/2 correct' "$t/o7/summary.md"
	}
	check 1 0 "positive naming the skill passes" skill-name "$t/ok.tsv"
	check 2 1 "positive naming another skill fails" skill-name "$t/wrong.tsv" --out "$t/o2"
	check 3 0 "negative query naming another skill passes" skill-name "$t/neg.json" --out "$t/o3"
	check 4 0 "normalisation accepts a backticked name with a period" skill-name "$t/ticks.tsv" --out "$t/o4"
	what="a HANG answer with --retry 1 is re-run once (2 fake calls) and reported as timeout, exit 1"
	if hang_twice; then pass 5 "$what"; else fail 5 "$what"; fi
	what="a probe that never answers exits 2 and starts no query"
	if probe_hang; then pass 6 "$what"; else fail 6 "$what"; fi
	what="JSON input yields ids P1, N1 and verdicts from should_trigger"
	if json_ids; then pass 7 "$what"; else fail 7 "$what"; fi
	check 8 0 "TSV expect !skill passes on another skill" skill-name "$t/neg.tsv" --out "$t/o8"
	mkdir -p "$t/o9" && echo stale >"$t/o9/P1.raw.txt"
	check 9 2 "an existing raw file without --force exits 2" skill-name "$t/ok.tsv" --out "$t/o9"
	check 10 2 "a missing query file exits 2" skill-name "$t/nope.tsv"
	tag="PASS $passed"
	((failed == 0)) || tag="FAIL $failed of $((passed + failed))"
	echo "run-trigger-eval self-test: $tag checks"
	exit $((failed > 0))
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
		shift
		;;
	--force) force=true ;;
	--self-test) selftest=true ;;
	-h | --help) usage_text && exit 0 ;;
	-*) die "unknown option: $1 (try -h)" ;;
	*) positionals+=("$1") ;;
	esac
	shift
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

[[ $force == false ]] && for id in "${ids[@]}" probe; do [[ -e $out_dir/$id.raw.txt ]] && die "$out_dir/$id.raw.txt exists: pass --force to overwrite"; done

probe_dir="$(mktemp -d)" && scratch+=("$probe_dir")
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
