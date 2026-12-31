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
#     triage <project-dir> [--all] [--json] [--root <dir>]   tiers of the sweep set; --all: every project of the fleet
#     stub   <project-dir> [--lib <name>]... [--issues] [--write]   script-written tier C stubs
#     brief  <project-dir> [--lib <name>]... [--refresh]   dossier per library and tag, one brief per report to write
#     fresh  <project-dir> (--plan | --stamp) [--report <file>] [--json]   freshness states, or the six evidence keys
#     index  <project-dir> [--write] [--json]                generates docs/review/libs/index.html
#     rollup [--root <dir>] [--json] [--out <file>]        fleet roll-up; --root defaults to ~/projects
#   Global: --help, --version (prints `libs.sh 1.0.0 (libs-report/v1)`), --self-test
#   Every write is a dry run until --write. Findings and the summary line go to
#   stdout; notices (warn:, legacy:, coverage: unverified) go to stderr.
#   check validates every report of the project; with --report only the named
#   files (their legacy count is 0). Problems read `FILE:LINE: message`.
# EXIT
#   0 ok, 1 invalid or stale, 2 usage
#
# CONTRACT FOR CONTRIBUTORS (binding names; every file stays under 800 lines)
#   Files: this entry point holds usage, help_text, parse_args, the dispatch and
#     the --self-test runner only. lib/common.sh holds every shared helper and all
#     shared state; lib/<name>.sh holds cmd_<name> and self_test_<name> of one
#     sub-command (fresh has two: lib/fresh.sh holds the facts and the stamp,
#     lib/fresh_plan.sh holds --plan). The entry point sources common.sh, then
#     the nine lib files in dependency order (a file uses only files sourced
#     before it).
#   parse_args fills mode project_dir json write all plan stamp issues refresh reports
#     libs root_dir out_file (issues for stub, refresh for brief); flag_ok FLAG exits 2
#     on a flag the sub-command does not take.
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
#   Lint: scripts/check-shell.sh runs shellcheck on every .sh file on its own, so a
#     lib file that reads a lowercase variable owned by another file names it in a
#     `declare -g` line (see lib/check.sh); uppercase names need none.
#   Self-tests: self_test_<name> lives in lib/<name>.sh; assert_eq, assert_has and
#     assert_exit print one ok line each; build reports with fixture_report, run the
#     script through fixture_run, under mktemp -d; never rm the fixture.
#   Dossier: ~/.cache/libs-dossier/<library>/<lib_tag>.md; its `## Exported symbols`
#     list has one `- <package>.<Name>` item per exported declaration.
#   Ledger: the `## Capability coverage` section: table rows (Symbol, Kind, Used,
#     Evidence or reason) for yes and no symbols only, and group lines
#     `- n/a (<count>): <reason>: names in backticks` for the rest. exports_total
#     counts rows plus group names, exports_used and score_leveraged the yes rows,
#     score_applicable the yes plus no rows.

set -euo pipefail
IFS=$'\n\t'
export LC_ALL=C
readonly VERSION=1.0.0
LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/lib" && pwd)"
# The library, common.sh first. Each source line names its file for `shellcheck -x`
# and silences SC1091 because scripts/check-shell.sh lints the lib files one by one.
# shellcheck source=lib/common.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/common.sh"
script_file="${BASH_SOURCE[0]}"
# Every self-test, run by --self-test in grammar order.
SELF_TESTS=(self_test_check self_test_triage self_test_stub self_test_brief self_test_fresh self_test_index self_test_rollup)
# shellcheck source=lib/check.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/check.sh"
# shellcheck source=lib/triage.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/triage.sh"
# shellcheck source=lib/triage_fleet.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/triage_fleet.sh"
# shellcheck source=lib/stub.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/stub.sh"
# shellcheck source=lib/brief.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/brief.sh"
# shellcheck source=lib/fresh.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/fresh.sh"
# shellcheck source=lib/fresh_plan.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/fresh_plan.sh"
# shellcheck source=lib/index.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/index.sh"
# shellcheck source=lib/rollup.sh disable=SC1091  # linted alone, as every lib file
source "$LIB_DIR/rollup.sh"

# usage: the USAGE and EXIT blocks of the header comment, on stderr.
usage() {
	awk '/^# USAGE/ { on = 1 } /^# CONTRACT/ { on = 0 } on { sub(/^# ?/, ""); print }' "$script_file" >&2
}

# help_text: the whole header comment, on stdout.
help_text() {
	awk 'NR > 1 { if ($0 ~ /^#/) { sub(/^# ?/, ""); print } else exit }' "$script_file"
}

# parse_args SUBCOMMAND [options] [project-dir]: fills the option variables.
parse_args() {
	local positionals=()
	local -A target=(
		["--out"]=out_file ["--root"]=root_dir ["--json"]=json ["--write"]=write ["--all"]=all ["--plan"]=plan ["--stamp"]=stamp
		["--issues"]=issues ["--refresh"]=refresh
	)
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
		--json | --write | --all | --plan | --stamp | --issues | --refresh)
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
		# shellcheck disable=SC2034  # read by the sub-command files
		project_dir="${positionals[0]}"
	fi
}

# run_self_tests: every function in SELF_TESTS, each as a background job so that
# errexit stays strict inside it while the runner goes on to the next test.
run_self_tests() {
	local t failed=0 pid
	for t in "${SELF_TESTS[@]}"; do
		# shellcheck disable=SC2034  # raised by assert_fail in common.sh, reset here for each test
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
	triage) cmd_triage ;;
	stub) cmd_stub ;;
	brief) cmd_brief ;;
	fresh) cmd_fresh ;;
	index) cmd_index ;;
	rollup) cmd_rollup ;;
	esac
	;;
esac
