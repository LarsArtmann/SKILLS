# shellcheck shell=bash
# check.sh: the `check` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/common.sh, which owns every helper and all the state used here.
declare -g -- reports project_dir json # shared state from common.sh, named so shellcheck reads this file alone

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

# self_test_check: the header parser and check against a fixture tree with six
# reports, three valid and three with one defect each, plus one legacy file.
self_test_check() {
	local fx good bad dossier
	fx="$(mktemp -d)"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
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
