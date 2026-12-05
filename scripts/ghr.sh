#!/usr/bin/env bash
# ghr.sh: one gh command, retried only when gh failed BEFORE sending its request.
#
# WHY THIS EXISTS
#   On 2026-11-24 the local resolver (127.0.0.1) answered SERVFAIL for
#   api.github.com in waves: 9.9.9.9 timed out, 1.1.1.1 answered, TLS to the
#   resolved IP worked. The GitHub API took 2 of 4 calls, then 0 of 80, then
#   12 of 12, in one session. Two write commands (`gh pr ...`, `gh issue ...`)
#   stayed safe only because a helper retried them when, and only when, gh
#   had failed BEFORE sending the request. That helper lived in a scratch
#   directory and is gone; this script is its permanent home.
#
# DNS-FLAKE PLAYBOOK (by hand when gh starts failing; the probe below runs the same steps)
#   dig +short api.github.com @127.0.0.1   # local resolver: empty = SERVFAIL
#   dig +short api.github.com @1.1.1.1     # a public resolver: does it answer?
#   dig +short api.github.com @9.9.9.9     # the other public one
#   openssl s_client -connect <ip>:443 -servername api.github.com </dev/null
#   Local resolver silent, a public one answering, TLS to that IP working: a
#   DNS flake, not an outage. Run the gh command through this wrapper.
#
# Usage:
#   scripts/ghr.sh [--tries N] [--max-wait SECS] [--backoff SECS] [--] <gh arguments...>
#   scripts/ghr.sh -h | --help | --self-test
#     --tries N        total attempts, default 6; 1 = never retry
#     --max-wait SECS  give up this long after the first failure, default 180
#     --backoff SECS   wait between probe rounds, default 10 (never below 1s)
#     --               end of this script's options: put it before gh's flags
#   <gh arguments> go to ONE `gh` invocation unchanged; its stdout, stderr and
#   exit code are replayed from the final attempt only. stdin is inherited, not
#   replayed: never feed gh from stdin (`--body-file -`) through this wrapper.
#
# Exit codes: 0 gh succeeded; 2 usage error; 3 gh still could not connect
#   when the wrapper gave up (--tries reached, or --max-wait passed without a
#   healthy probe), last gh stderr printed first; gh's own code for any other
#   failure (authentication, HTTP 4xx/5xx such as HTTP 401, rate limit,
#   usage), which is never retried.
#
# RETRY RULE: never retries a request that may have reached GitHub. All of
#   these must hold: gh exited non-zero, its stderr holds the pre-request
#   text `error connecting to api.github.com`, and stdout is empty (nothing
#   came back, so no request completed). Each attempt is captured to files
#   so the decision is made before anything is printed, and only the final
#   attempt is replayed. A retry follows a successful probe, never a timer.

set -euo pipefail

usage() {
	echo "Usage: $0 [--tries N] [--max-wait SECS] [--backoff SECS] [--] <gh arguments...>" >&2
	echo "       $0 -h | --help | --self-test" >&2
	exit 2
}

note() {
	echo "ghr: $*" >&2
}

# run_gh ARGS: one attempt, both streams into files; leaves rc set
run_gh() {
	rc=0
	gh "$@" >"$out" 2>"$err" || rc=$?
}

# pre_request_connect_error: gh's text for a request it never sent and nothing received; the only retryable failure
pre_request_connect_error() {
	((rc != 0)) && [[ ! -s $out ]] && grep -q 'error connecting to api.github.com' "$err"
}

give_up() {
	note "giving up: $*; last gh stderr follows"
	cat "$err" >&2
	exit 3
}

# first_ipv4 CMD...: the first IPv4 address CMD prints (dig +short or getent hosts output); CNAME and AAAA lines are not addresses to probe
first_ipv4() {
	local ans
	ans="$("$@" 2>/dev/null || true)"
	grep -o -m1 -E '^[0-9]+([.][0-9]+){3}' <<<"$ans" || true
}

# probe: the playbook, one stderr line per step; 0 only when a resolver answered and TLS to that IP succeeded
probe() {
	local ip="" r tls
	if command -v dig >/dev/null 2>&1; then
		for r in 127.0.0.1 1.1.1.1 9.9.9.9; do
			ip="$(first_ipv4 timeout 5 dig +short api.github.com "@$r")"
			note "probe: dig +short api.github.com @$r -> ${ip:-(no answer)}"
			[[ -n $ip ]] && break
		done
	else
		note "probe: dig not found, falling back to getent hosts api.github.com"
		ip="$(first_ipv4 timeout 5 getent hosts api.github.com)"
		note "probe: getent hosts api.github.com -> ${ip:-(no answer)}"
	fi
	[[ -n $ip ]] || return 1
	if ! command -v openssl >/dev/null 2>&1; then
		note "probe: openssl not found: the DNS answer is all that can be probed"
		return 0
	fi
	tls=FAILED
	timeout 5 openssl s_client -connect "$ip:443" -servername api.github.com </dev/null >/dev/null 2>&1 && tls=ok
	note "probe: openssl s_client -connect $ip:443 -servername api.github.com -> $tls"
	[[ $tls == ok ]]
}

# self_test: 8 offline checks with fake gh, dig and openssl first on PATH.
# Every fake appends one line to $GHR_TEST_DIR/calls, so that file is both
# the gh call counter and the record of what ran between two gh calls.
self_test() {
	[[ $# -eq 0 ]] || usage
	local s d rc mode passed=0 failed=0
	s="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
	t="$(mktemp -d)"
	trap 'trash "$t" 2>/dev/null || rm -rf -- "$t"' EXIT
	export PATH="$t:$PATH"
	cat >"$t/gh" <<'EOF'
#!/usr/bin/env bash
# Fake gh for --self-test: the mode file picks the behaviour; CONN-ONCE
# fails until its marker file exists.
echo gh >>"$GHR_TEST_DIR/calls"
conn() { echo 'error connecting to api.github.com' >&2; exit 1; }
case "$(cat "$GHR_TEST_DIR/mode")" in
OK) echo done ;;
CONN-ONCE) if [[ -e $GHR_TEST_DIR/seen ]]; then echo done; else touch "$GHR_TEST_DIR/seen"; conn; fi ;;
CONN-ALWAYS) conn ;;
HTTP401) echo 'gh: HTTP 401: Bad credentials' >&2; exit 1 ;;
CONN-OUTPUT) echo partial; conn ;;
esac
EOF
	cat >"$t/dig" <<'EOF'
#!/usr/bin/env bash
# Fake dig for --self-test: only 1.1.1.1 answers, as on 2026-11-24; the others fail like a timeout.
echo "dig $*" >>"$GHR_TEST_DIR/calls"
[[ $* == *@1.1.1.1 ]] || exit 9
echo 140.82.112.6
EOF
	cat >"$t/openssl" <<'EOF'
#!/usr/bin/env bash
echo "openssl $*" >>"$GHR_TEST_DIR/calls"
EOF
	chmod +x "$t/gh" "$t/dig" "$t/openssl"

	verdict() { # N "what" DIR: scores and prints the check; ok when rc, the gh call count and the want_* match
		local tag=ok
		[[ -z ${want_rc:-} || $rc -eq $want_rc ]] || tag=FAIL
		[[ -z ${want_calls:-} || $(grep -c '^gh$' "$3/calls") -eq $want_calls ]] || tag=FAIL
		[[ -z ${want_out:-} ]] || printf '%s\n' "$want_out" | cmp -s - "$3/out" || tag=FAIL
		[[ -z ${want_err:-} || $(<"$3/err") == "$want_err" ]] || tag=FAIL
		[[ -z ${want_err_has:-} || $(<"$3/err") == *"$want_err_has"* ]] || tag=FAIL
		[[ -z ${want_log:-} || $(paste -sd'|' "$3/calls") == "$want_log" ]] || tag=FAIL
		[[ $tag == ok ]] && passed=$((passed + 1)) || failed=$((failed + 1))
		echo "$tag $1 - $2"
	}
	check() { # N "what" RC CALLS [ghr args...]: ghr runs in the fresh dir $t/N with the fake mode $mode
		local what=$2 want_rc=$3 want_calls=$4
		d="$t/$1"
		shift 4
		mkdir -p "$d"
		echo "$mode" >"$d/mode"
		: >"$d/calls"
		export GHR_TEST_DIR="$d"
		rc=0
		bash "$s" "$@" >"$d/out" 2>"$d/err" || rc=$?
		want_rc=$want_rc want_calls=$want_calls verdict "${d##*/}" "$what" "$d"
	}

	mode=OK check 1 "OK: exit 0, gh called once" 0 1 -- pr list
	mode=CONN-ONCE check 2 "CONN-ONCE --backoff 0: exit 0, gh called exactly twice" 0 2 --backoff 0 -- pr create --title t
	mode=HTTP401 want_err='gh: HTTP 401: Bad credentials' check 3 "HTTP401: exit 1, gh called exactly once" 1 1 -- pr list
	mode=CONN-OUTPUT want_out=partial check 4 "CONN-OUTPUT: exit 1, gh called exactly once (stdout non-empty is never retried)" 1 1 --backoff 0 -- pr create
	mode=CONN-ALWAYS want_err_has='error connecting to api.github.com' check 5 "CONN-ALWAYS --tries 2 --max-wait 1 --backoff 0: exit 3, gh called exactly twice" 3 2 --tries 2 --max-wait 1 --backoff 0 -- pr create
	want_err_has=1.1.1.1 want_log='gh|dig +short api.github.com @127.0.0.1|dig +short api.github.com @1.1.1.1|openssl s_client -connect 140.82.112.6:443 -servername api.github.com|gh' verdict 6 "probe lines reach stderr before the retry of check 2 (1.1.1.1)" "$t/2"
	mode=OK check 7 "no arguments: exit 2" 2 0
	want_out='done' verdict 8 "stdout passthrough: check 1 printed exactly done" "$t/1"
	[[ $failed -eq 0 ]] && tag="PASS $passed" || tag="FAIL $failed of $((passed + failed))"
	echo "ghr self-test: $tag checks"
	exit $((failed > 0 ? 1 : 0))
}

tries=6 max_wait=180 backoff=10
num_opt() { # NAME VALUE: usage unless VALUE is a decimal integer; NAME (dashes to underscores) gets it
	[[ $2 =~ ^[0-9]+$ ]] || usage
	printf -v "${1//-/_}" '%s' "$((10#$2))" || usage
}
while [[ $# -gt 0 ]]; do
	case $1 in
	-h | --help) exec awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "${BASH_SOURCE[0]}" ;;
	--self-test) self_test "${@:2}" ;;
	--tries | --max-wait | --backoff) num_opt "${1#--}" "${2:-}" && shift 2 ;;
	--) shift && break ;;
	-*) usage ;;
	*) break ;;
	esac
done
[[ $# -gt 0 ]] || usage
((tries >= 1)) || usage

tmp="$(mktemp -d)"
trap 'trash "$tmp" 2>/dev/null || rm -rf -- "$tmp"' EXIT
out="$tmp/stdout" err="$tmp/stderr"

attempt=1
run_gh "$@"
failed_at=$SECONDS
while pre_request_connect_error; do
	((attempt < tries)) || give_up "--tries $tries reached"
	((SECONDS - failed_at < max_wait)) || give_up "--max-wait ${max_wait}s passed"
	if probe; then
		attempt=$((attempt + 1))
		run_gh "$@"
		continue
	fi
	left=$((max_wait - (SECONDS - failed_at)))
	((left > 0)) || give_up "--max-wait ${max_wait}s passed"
	poll=$((backoff < 1 ? 1 : backoff))
	sleep "$((left < poll ? left : poll))"
done
cat "$out"
cat "$err" >&2
exit "$rc"
