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
# reports, three valid and three with one defect each, plus one legacy file; then
# the coverage ledger format v2 against a dossier under the fixture HOME.
self_test_check() {
	local fx good bad dossier
	local bt=$'\x60'                                     # a backtick, kept out of the source so no lint takes it for code
	local one_invalid=$'valid: 0, invalid: 1, legacy: 0' # the summary line of one invalid report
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
	sed -i 's/^exports_total: 6$/exports_total: 7/' "$bad/cmdguard.md"     # 7 for 3 rows and 3 group names

	assert_has 'parse_header: a block list becomes item1,item2' "$(parse_header "$good/go-retry.md")" $'modules\tgithub.com/example/consumer,github.com/example/worker'
	assert_has 'parse_header: quotes and comment lines are dropped' "$(parse_header "$good/go-codec.md")" $'status\tcomplete'
	printf 'no header here\n' >"$fx/plain.md"
	assert_exit 'parse_header: a file whose line 1 is not --- exits 1' 1 parse_header "$fx/plain.md"
	assert_has 'parse_header: the error names the file and line 1' "$CAPTURED" "$fx/plain.md:1: no YAML frontmatter"
	assert_has 'header_get: the value of one key' "$(header_get "$good/go-retry.md" lib_tag)" 'v0.9.0'
	assert_has 'ledger_stats: 3 rows and 3 group names' "$(ledger_stats "$good/go-retry.md")" $'found\tnames\t3'

	assert_exit 'check: three valid reports and one legacy file exit 0' 0 fixture_run check "$fx/good"
	assert_eq 'check: the summary counts valid, invalid and legacy' 'valid: 3, invalid: 0, legacy: 1' "$CAPTURED"
	assert_has 'check: legacy files are counted on stderr' "$CAPTURED_ERR" 'legacy: 1 file(s) skipped'
	assert_has 'check: a tier A report without a dossier is unverified, on stderr' "$CAPTURED_ERR" 'coverage: unverified (no dossier for go-retry)'
	assert_exit 'check: three invalid reports exit 1' 1 fixture_run check "$fx/bad"
	assert_has 'check: the invalid summary' "$CAPTURED" 'valid: 0, invalid: 3, legacy: 0'
	assert_has 'check: a missing required key is named' "$CAPTURED" "$bad/go-retry.md:1: missing key verdict (required for tier A)"
	assert_has 'check: a hash of 63 characters fails' "$CAPTURED" "$bad/go-etag.md:11: lib_api_hash must be 64 lowercase hex characters"
	assert_has 'check: exports_total must equal the rows plus group names' "$CAPTURED" "$bad/cmdguard.md:9: exports_total must equal the rows plus group names of the coverage table: expected 6, found 7"
	assert_exit 'check --json: an invalid report exits 1' 1 fixture_run check "$fx/bad" --report "$bad/cmdguard.md" --json
	assert_eq 'check --json: one JSON object with the problems' '{"valid":0,"invalid":1,"legacy":0,"problems":["'"$bad"'/cmdguard.md:9: exports_total must equal the rows plus group names of the coverage table: expected 6, found 7"]}' "$CAPTURED"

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
- ${bt}retry.Wait${bt}
- func retry.OnError
- retry.HTTPClient: the project makes no HTTP calls
- retry.HTTPTransport
- retry.HTTPRoundTripper
- retry.Limit: not in the ledger
EOF
	assert_exit 'check: a dossier symbol missing from the ledger exits 1' 1 fixture_run check "$fx/good" --report "$good/go-retry.md"
	assert_has 'check: the missing symbol is named at the table' "$CAPTURED" "$good/go-retry.md:26: symbols missing from the coverage table: retry.Limit"
	sed -i '/retry.Limit/d' "$dossier"
	assert_exit 'check: every dossier symbol in the ledger exits 0' 0 fixture_run check "$fx/good" --report "$good/go-retry.md"

	# Ledger format v2: the group line, a duplicate, an n/a row and the partial waiver.
	# Every mutant is written as $fx/mut/go-retry.md, so the slug rule holds and the
	# captured output of each probe is one problem line and the summary.
	mkdir -p "$fx/mut"
	sed 's/^- n\/a (3): /- n\/a (4): /' "$good/go-retry.md" >"$fx/mut/go-retry.md"
	assert_exit 'check: a group line whose count is wrong exits 1' 1 fixture_run check "$fx/good" --report "$fx/mut/go-retry.md"
	assert_eq 'check: the group line count is named at its line' "$fx/mut/go-retry.md:34: n/a group line declares 4 symbols but lists 3"$'\n'"$one_invalid" "$CAPTURED"
	sed -e 's/^- n\/a (3): /- n\/a (4): /' -e 's/^exports_total: 6$/exports_total: 7/' -e "s/${bt}\$/${bt}, ${bt}retry.Do${bt}/" "$good/go-retry.md" >"$fx/mut/go-retry.md"
	assert_exit 'check: a symbol named twice exits 1' 1 fixture_run check "$fx/good" --report "$fx/mut/go-retry.md"
	assert_eq 'check: the duplicate symbol is named at its second line' "$fx/mut/go-retry.md:34: symbol Do appears twice in the coverage ledger"$'\n'"$one_invalid" "$CAPTURED"
	sed -e 's/| item 1 of Ranked opportunities |$/&\n| retry.Wait | func | no | not used |/' -e 's/^exports_total: 6$/exports_total: 7/' -e 's/^score_applicable: 3$/score_applicable: 4/' "$good/go-retry.md" >"$fx/mut/go-retry.md"
	assert_exit 'check: a symbol in two rows exits 1' 1 fixture_run check "$fx/good" --report "$fx/mut/go-retry.md"
	assert_eq 'check: the second row of a symbol is named' "$fx/mut/go-retry.md:33: symbol Wait appears twice in the coverage ledger"$'\n'"$one_invalid" "$CAPTURED"
	sed 's/| no | item 1 of Ranked opportunities |/| n\/a | item 1 of Ranked opportunities |/' "$good/go-retry.md" >"$fx/mut/go-retry.md"
	assert_exit 'check: a table row with n/a in the Used column exits 1' 1 fixture_run check "$fx/good" --report "$fx/mut/go-retry.md"
	assert_has 'check: the n/a row is named and sent to a group line' "$CAPTURED" "$fx/mut/go-retry.md:32: row 32 of the coverage table: Used must be yes or no, n/a symbols belong on a group line (got 'n/a')"
	sed 's/^status: "complete"$/status: "partial"/' "$good/go-retry.md" >"$fx/mut/go-retry.md"
	printf -- '- retry.Limit: not in the ledger\n' >>"$dossier"
	assert_exit 'check: status partial without coverage: partial keeps the symbol set' 1 fixture_run check "$fx/good" --report "$fx/mut/go-retry.md"
	assert_eq 'check: the missing symbol is named as without the waiver' "$fx/mut/go-retry.md:26: symbols missing from the coverage table: retry.Limit"$'\n'"$one_invalid" "$CAPTURED"
	sed -i 's/^## Capability coverage$/coverage: partial, the dossier is still being written\n\n## Capability coverage/' "$fx/mut/go-retry.md"
	assert_exit 'check: status partial with coverage: partial waives the symbol set' 0 fixture_run check "$fx/good" --report "$fx/mut/go-retry.md"
	sed -i 's/^exports_total: 6$/exports_total: 7/' "$fx/mut/go-retry.md"
	assert_exit 'check: coverage: partial never waives the counts' 1 fixture_run check "$fx/good" --report "$fx/mut/go-retry.md"
	assert_eq 'check: the count is still enforced under coverage: partial' "$fx/mut/go-retry.md:9: exports_total must equal the rows plus group names of the coverage table: expected 6, found 7"$'\n'"$one_invalid" "$CAPTURED"
	sed -i '/retry.Limit/d' "$dossier"
	sed -i '/retry.HTTPTransport/d' "$dossier"
	assert_exit 'check: a ledger name unknown to the dossier exits 1' 1 fixture_run check "$fx/good" --report "$good/go-retry.md"
	assert_eq 'check: the unknown ledger name is listed' "$good/go-retry.md:26: symbols unknown to the dossier: retry.HTTPTransport"$'\n'"$one_invalid" "$CAPTURED"
	printf -- '- retry.HTTPTransport\n' >>"$dossier"
	assert_exit 'check: the restored dossier passes again' 0 fixture_run check "$fx/good" --report "$good/go-retry.md"

	assert_exit 'an unknown sub-command exits 2' 2 fixture_run no-such-mode "$fx/good"
	assert_has 'the usage error names the sub-command, on stderr' "$CAPTURED_ERR" "unknown subcommand 'no-such-mode'"
	assert_exit '--help exits 0' 0 fixture_run --help
	assert_has '--help prints the grammar' "$CAPTURED" 'libs.sh <subcommand> [options]'
	assert_exit '--version exits 0' 0 fixture_run --version
	assert_eq '--version prints the version line' "libs.sh $VERSION ($CONTRACT)" "$CAPTURED"
	assert_exit 'an unknown sub-command is a usage error' 2 fixture_run wat "$fx/good"
	assert_exit 'a flag of another sub-command is a usage error' 2 fixture_run stub "$fx/good" --json
	assert_exit 'an unreadable --report file is a usage error' 2 fixture_run check "$fx/good" --report "$fx/missing.md"
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
