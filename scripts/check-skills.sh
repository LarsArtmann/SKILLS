#!/usr/bin/env bash
#
# check-skills.sh — Validate skill directories and guard against known regressions.
#
# WHY THIS EXISTS
#   This is a content repository: the markdown IS the product. There is no build
#   system or test suite. This script fills that gap with structural validation:
#     1. Every <skill>/SKILL.md has valid YAML frontmatter (name + description).
#     2. Every frontmatter `name:` matches its directory (Crush matches them).
#     3. The `git commit <--` / bare `<--` prompt artifact never returns in a
#        SKILL.md (see AGENTS.md §5.2). originals/ is exempt — frozen source.
#     4. Surface "thin" skills (<35 lines) so they get attention.
#     5. Description field stays under 1024 chars (Crush refuses to load skills
#        that exceed this limit — the skill silently never triggers).
#     6. SKILL.md length gate at 500 lines (push detail to references/; see
#        AGENTS.md §3.2). Allowlisted skills warn instead of fail.
#     7. Feedback-loop staleness: docs/feedback/new/ files older than 30 days
#        fail (the feedback loop is broken again — see AGENTS.md §11).
#     8. Cross-skill handoff guard: known handoff links (e.g. status-report →
#        docs-health HARVEST) must exist, or the loop reopens (AGENTS.md §5.5).
#     9. TOC-integrity guard: any .md with a Contents section must have every
#        ## heading accounted for in the TOC (AGENTS.md §5.4 thin-skills).
#    10. Marker-vocabulary guard: docs-health ANNOTATE/HARVEST must share the
#        resolution-marker vocabulary (done at, Won't implement, NOT-DO).
#    11. Trigger-first guard: every description must open with trigger
#        context. Hard-fails the pre-2026-08-11 style ("Reviews...",
#        "Generates...") and any opening sentence with no trigger word;
#        warns on valid-but-non-canonical openings (AGENTS.md §3.1).
#    12. Internal-link integrity across ALL skill .md files via the dedicated
#        scripts/check-skill-links.sh (file links + in-file anchors).
#    13. Verification-status canon guard (warn): block-shaped verification
#        signals (blockquotes, wrong-shape headings, compound claims) without
#        the canonical `## Verification status` table (verify-external-claims
#        §5; the T28 wave eliminated the three-shapes drift).
#    14. Inventory coverage guard: every skill directory must have a first-
#        column table row in FEATURES.md AND a `**<skill>**` row in README.md
#        (row-level, not any-mention), and no row in either file may name a
#        skill directory that no longer exists — bidirectional, both
#        directions gate (2026-09-16: five skills shipped 09-08..09-14 with
#        no FEATURES row; 2026-12-03: census-digest sat twelve days with a
#        FEATURES row and no README row, and only the status-parity check —
#        which runs only when the row exists — could have noticed).
#        Line counts are deliberately NOT gated: they are derivable from this
#        script's output — gate what is load-bearing, derive what is
#        incidental (the wise-go doc-verify lesson, transplanted).
#    15. Signal-density guard: hard-fail pure throat-clearing ("it is important
#        to note") that can never change an agent action; everything else is
#        the advisory --signal report (long code-free prose blocks, undefined
#        house jargon). Rule: how-to-write-skills/SKILL.md Principle 7.
#        Fence- and quote-aware (T42): quotes inside fences/blockquotes pass;
#        behavior pinned by --selftest fixtures.
#    16. Runtime link integrity: every repo skill must be correctly symlinked
#        into ~/.agents/skills (AGENTS.md §5.10) — a wrong link means agents
#        silently run a stale or absent skill. Skipped with a NOTE when the
#        runtime dir doesn't exist (portable checkouts); gated when it does.
#    17. Kit-variant guard: every html-report-kit consumer must link the
#        template variant assigned to it in the kit guide's table, must have
#        that template vendored under assets/, and no skill may name a kit
#        template file that does not exist. A link checker cannot see a
#        wrong-but-existing variant (2026-11-15: architecture-review shipped
#        pointing at the dark dashboard while the kit assigns editorial).
#    18. Kit-artifact HTML sanity: any HTML in a skill directory that carries
#        the kit's token vocabulary must be self-contained (no network
#        references), have balanced block tags, and resolve its in-page
#        anchors. Report artifacts are read offline and sometimes years later.
#        Scoped to skill dirs; the frozen reports under docs/ are historical.
#    19. Kit-vendor drift: runs scripts/sync-html-kit.sh --check, so a
#        canonical html-report-kit edit without the re-vendor fails the plain
#        gate (drifted twice on 2026-12-04, caught only by hand-run checks).
#    20. Markdown fence structure: every authored .md in a skill directory
#        must have balanced fences (CommonMark pairing: same character, at
#        least as long, no info string on the closer), and no ATX heading may
#        sit inside a bare (unlabeled) fence. A stray four-backtick line in
#        website-launch rendered "## Deployment Issues" and dozens of pitfalls
#        as code from 2026-07-14 to 2026-12-05 with every gate green.
#    21. Kit self-test: runs html-report-kit/assets/splice-report.sh
#        --self-test, the kit's own gate — round-trip identity of both
#        templates, one planted mutant per --lint-report leg, and
#        scripts/check-contrast.sh --self-test (token contrast, fill/ink
#        pairing, print palette). Until 2026-12-19 no repo gate ran it, so a
#        template edit could ship text below WCAG AA with every check green.
#        Since 2026-12-23 also scripts/check-report-citations.sh --self-test
#        (its probes: path:line ranges, line,col, cross-repo, usage errors).
#
# DELIBERATE NON-FIX (recorded 2026-11-22, was TODO T93): this script does
# NOT structurally validate `.go` script assets (gofmt/vet presence,
# one-main-per-dir). Go quality is already owned by two layers: AGENTS.md §1
# (gofmt + `go vet <file.go>` + embedded self-test subcommands per file) and
# buildflow's per-file Go quality legs (go vet runs in the pipeline). A third
# structural gate here would duplicate both with no new failure mode caught.
#
# USAGE
#   scripts/check-skills.sh            # run all checks, exit 1 on any failure
#   scripts/check-skills.sh --thin     # list thin skills only (always exit 0)
#   scripts/check-skills.sh --triggers # trigger-density report + island
#                                      # advisory, informational (near-misses
#                                      # do NOT gate; always exit 0; prints
#                                      # WHICH phrases matched per skill)
#   scripts/check-skills.sh --signal   # signal-density report, informational
#                                      # (always exit 0; prints line numbers so
#                                      #  an editor can judge each candidate)
#   scripts/check-skills.sh --selftest # fixture-test this gate itself against
#                                      # scripts/fixtures/check-skills/ (pass tree must exit 0 AND print the OK
#                                      # line; fail tree must yield one check-15 FAIL with remediation;
#                                      # --signal counters must match pinned counts; the islands tree must
#                                      # print the pinned advisory lines; the readme-drift tree must yield
#                                      # exactly the two README FAILs; the kit-drift tree must yield exactly
#                                      # the kit-drift FAIL naming the stale file, and turn green after a sync;
#                                      # the fences/fail tree must yield exactly the unclosed-fence and
#                                      # heading-in-code FAILs; the fences/pass tree must exit 0 with the OK
#                                      # line; a scratch tree carrying the canonical kit must print the kit
#                                      # self-test line, and turn red with exactly that FAIL once a token is
#                                      # lowered below the contrast floor)
#   scripts/check-skills.sh --root DIR # run against DIR instead of the repo
#                                      # (selftest plumbing; combinable with
#                                      #  any mode)

set -euo pipefail

thin_only=0
triggers_only=0
signal_only=0
selftest=0
fixture_root=""
while [[ $# -gt 0 ]]; do
	case "$1" in
	--thin) thin_only=1 ;;
	--triggers) triggers_only=1 ;;
	--signal) signal_only=1 ;;
	--selftest) selftest=1 ;;
	--root)
		if [[ $# -lt 2 ]]; then
			echo "Usage: $0 --root DIR" >&2
			exit 2
		fi
		fixture_root="$2"
		shift
		;;
	check) ;;
	*)
		echo "Usage: $0 [--thin|--triggers|--signal|--selftest] [--root DIR]" >&2
		exit 2
		;;
	esac
	shift
done

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
self_path="$script_dir/$(basename "${BASH_SOURCE[0]}")"
repo_root="$(cd "$script_dir/.." && pwd)"
if [[ -n "$fixture_root" ]]; then
	repo_root="$(cd "$fixture_root" && pwd)"
fi
cd "$repo_root"

# --- Selftest: fixture-test the gate itself -------------------------------------
# The 2026-09-09 silent-exit incident (a zero-count grep abort under pipefail)
# proved a gate can die while looking green. This mode runs the gate against
# fixture mini-repos and asserts BEHAVIOR, not vibes: the pass tree must exit 0
# AND print the final OK line; the fail tree must exit 1 with exactly one
# check-15 FAIL plus its remediation line; the --signal counters must reproduce
# the signal-fixture pins exactly. Any drift = broken gate, loud exit 1.
if [[ "$selftest" -eq 1 ]]; then
	fix="$script_dir/fixtures/check-skills"
	st=0
	pass_out="$(bash "$self_path" --root "$fix/pass" check 2>&1)" || st=1
	if [[ "$st" -ne 0 ]] || ! grep -q '^OK: all 2 skills pass structural checks\.$' <<<"$pass_out"; then
		echo "SELFTEST FAIL: pass tree must exit 0 AND print the final OK line (the 2026-09-09 silent-exit class)" >&2
		printf '%s\n' "$pass_out" >&2
		exit 1
	fi
	echo "selftest 1/10 green: pass tree exits 0 with the OK line"
	st=0
	fail_out="$(bash "$self_path" --root "$fix/fail" check 2>&1)" || st=1
	n_fail="$(grep '^FAIL' <<<"$fail_out" | grep -vc '^FAIL: one or more' || true)"
	if [[ "$st" -eq 0 ]] || [[ "$n_fail" -ne 1 ]] || ! grep -q '^FAIL throat-clearer: throat-clearing prose' <<<"$fail_out" || ! grep -q '^  Fix: delete the sentence' <<<"$fail_out"; then
		echo "SELFTEST FAIL: throat-clearer must yield exactly one check-15 FAIL with its remediation line (got $n_fail FAIL lines)" >&2
		printf '%s\n' "$fail_out" >&2
		exit 1
	fi
	echo "selftest 2/10 green: fail tree yields exactly one check-15 FAIL + remediation"
	sig_out="$(bash "$self_path" --root "$fix/pass" --signal 2>&1)"
	if ! grep -Eq '^  signal-fixture +preamble=6 +prose=1 +filler=0 +jargon=1 *$' <<<"$sig_out"; then
		echo "SELFTEST FAIL: --signal counters drifted from the signal-fixture pins (expected preamble=6 prose=1 filler=0 jargon=1)" >&2
		printf '%s\n' "$sig_out" >&2
		exit 1
	fi
	echo "selftest 3/10 green: --signal fixture counts exact"
	st=0
	island_out="$(bash "$self_path" --root "$fix/islands" --triggers 2>&1)" || st=1
	if [[ "$st" -ne 0 ]] || ! grep -q '^  ISLAND        lone-isle$' <<<"$island_out" || ! grep -q '^  UNREACHABLE   caller$' <<<"$island_out" || grep -qE '^  (ISLAND|UNREACHABLE) +(sink|deep-sink)$' <<<"$island_out"; then
		echo "SELFTEST FAIL: islands tree must print ISLAND lone-isle and UNREACHABLE caller, and nothing for sink or deep-sink (named from a reference file)" >&2
		printf '%s\n' "$island_out" >&2
		exit 1
	fi
	echo "selftest 4/10 green: islands tree prints the pinned island advisory lines"
	st=0
	drift_out="$(bash "$self_path" --root "$fix/readme-drift" check 2>&1)" || st=1
	drift_fails="$(grep '^FAIL' <<<"$drift_out" | grep -v '^FAIL: one or more' || true)"
	if [[ "$st" -eq 0 ]] || [[ "$(grep -c . <<<"$drift_fails")" -ne 2 ]] || ! grep -q "^FAIL: README.md has no '\*\*rowless\*\*' row" <<<"$drift_fails" || ! grep -q "^FAIL: README.md has row 'ghost-skill' but no such skill directory exists" <<<"$drift_fails"; then
		echo "SELFTEST FAIL: readme-drift tree must yield exactly two FAILs — the missing row and the residue row (got: $(grep -c . <<<"$drift_fails"))" >&2
		printf '%s\n' "$drift_out" >&2
		exit 1
	fi
	echo "selftest 5/10 green: readme-drift tree yields exactly the missing-row and residue-row FAILs"
	st=0
	kit_out="$(bash "$self_path" --root "$fix/kit-drift" check 2>&1)" || st=1
	kit_fails="$(grep '^FAIL' <<<"$kit_out" | grep -v '^FAIL: one or more' || true)"
	if [[ "$st" -eq 0 ]] || [[ "$(grep -c . <<<"$kit_fails")" -ne 1 ]] || ! grep -q '^FAIL: a vendored html-report-kit copy drifted' <<<"$kit_fails" || ! grep -q '^  DRIFT  kit-user/assets/html-report-kit/references/guide.md$' <<<"$kit_out"; then
		echo "SELFTEST FAIL: kit-drift tree must yield exactly one FAIL (kit drift) naming the stale file (got: $(grep -c . <<<"$kit_fails"))" >&2
		printf '%s\n' "$kit_out" >&2
		exit 1
	fi
	echo "selftest 6/10 green: kit-drift tree yields exactly the kit-drift FAIL naming the stale file"
	# The remediation must work too (validate the validator): on a scratch copy
	# of the same tree, a real sync has to make the gate pass again. The
	# committed fixture is never written to.
	kit_tmp="$(mktemp -d)"
	cp -r "$fix/kit-drift/." "$kit_tmp/"
	st=0
	bash "$script_dir/sync-html-kit.sh" --root "$kit_tmp" >/dev/null 2>&1 || st=1
	fixed_out="$(bash "$self_path" --root "$kit_tmp" check 2>&1)" || st=1
	if [[ "$st" -ne 0 ]] || ! grep -q '^OK: all 2 skills pass structural checks\.$' <<<"$fixed_out"; then
		rm -rf "$kit_tmp"
		echo "SELFTEST FAIL: after scripts/sync-html-kit.sh runs on the kit-drift tree, the gate must pass (got exit $st)" >&2
		printf '%s\n' "$fixed_out" >&2
		exit 1
	fi
	rm -rf "$kit_tmp"
	echo "selftest 7/10 green: sync-html-kit.sh repairs the drifted copy and the gate turns green"
	st=0
	fences_out="$(bash "$self_path" --root "$fix/fences/fail" check 2>&1)" || st=1
	fences_fails="$(grep '^FAIL' <<<"$fences_out" | grep -v '^FAIL: one or more' || true)"
	if [[ "$st" -eq 0 ]] || [[ "$(grep -c . <<<"$fences_fails")" -ne 2 ]] || ! grep -q '^FAIL stray-fence/references/notes.md:58: unclosed fence' <<<"$fences_fails" || ! grep -q '^FAIL stray-fence/references/notes.md:60: heading inside code block' <<<"$fences_fails" || [[ "$(grep -c '^  Fix: ' <<<"$fences_out")" -ne 1 ]]; then
		echo "SELFTEST FAIL: fences fail tree must yield exactly two FAILs (the unclosed fence and the swallowed heading, at the pinned lines) plus one Fix line (got: $(grep -c . <<<"$fences_fails"))" >&2
		printf '%s\n' "$fences_out" >&2
		exit 1
	fi
	echo "selftest 8/10 green: fences fail tree yields exactly the unclosed-fence and heading-in-code FAILs at the pinned lines"
	st=0
	fences_pass_out="$(bash "$self_path" --root "$fix/fences/pass" check 2>&1)" || st=1
	if [[ "$st" -ne 0 ]] || ! grep -q '^OK: all 1 skills pass structural checks\.$' <<<"$fences_pass_out" || ! grep -q '^Fence structure: 2 markdown files scanned; 0 unclosed' <<<"$fences_pass_out"; then
		echo "SELFTEST FAIL: fences pass tree (the fail tree minus its stray fence line) must exit 0 with the OK line and a zero-finding fence summary (got exit $st)" >&2
		printf '%s\n' "$fences_pass_out" >&2
		exit 1
	fi
	echo "selftest 9/10 green: fences pass tree passes with its labeled example blocks and bash comment blocks intact"
	# Check 21 validates itself (validate the validator): on a scratch copy of
	# the pass tree plus the canonical kit's assets/ and scripts/, the gate
	# must print the kit self-test line and stay green; lowering one token
	# below the contrast floor in that copy must turn it red with exactly
	# the kit self-test FAIL. Only assets/ and scripts/ are copied: with
	# references/ present, check 17 would look for the consumer skills the
	# guide assigns, none of which exist in the pass tree.
	real_kit="$script_dir/../html-report-kit"
	kit_tmp="$(mktemp -d)"
	cp -r "$fix/pass/." "$kit_tmp/"
	mkdir -p "$kit_tmp/html-report-kit"
	cp -r "$real_kit/assets" "$real_kit/scripts" "$kit_tmp/html-report-kit/"
	st=0
	kit_clean_out="$(bash "$self_path" --root "$kit_tmp" check 2>&1)" || st=1
	if [[ "$st" -ne 0 ]] || ! grep -q '^OK: all 2 skills pass structural checks\.$' <<<"$kit_clean_out" || ! grep -q '^Kit self-test: .* green for 2 template(s)\.$' <<<"$kit_clean_out"; then
		rm -rf "$kit_tmp"
		echo "SELFTEST FAIL: the pass tree plus the canonical kit must exit 0 with the OK line and the kit self-test line (got exit $st)" >&2
		printf '%s\n' "$kit_clean_out" >&2
		exit 1
	fi
	sed -E -i 's/--text-faint: rgba\([^)]*\)/--text-faint: rgba(244, 244, 240, 0.2)/' "$kit_tmp/html-report-kit/assets/report-template.html"
	st=0
	kit_bad_out="$(bash "$self_path" --root "$kit_tmp" check 2>&1)" || st=1
	kit_bad_fails="$(grep '^FAIL' <<<"$kit_bad_out" | grep -v '^FAIL: one or more' || true)"
	if [[ "$st" -eq 0 ]] || [[ "$(grep -c . <<<"$kit_bad_fails")" -ne 1 ]] || ! grep -q '^FAIL: html-report-kit self-test failed' <<<"$kit_bad_fails"; then
		rm -rf "$kit_tmp"
		echo "SELFTEST FAIL: a lowered --text-faint in the canonical kit copy must yield exactly one FAIL, the kit self-test (got: $(grep -c . <<<"$kit_bad_fails"))" >&2
		printf '%s\n' "$kit_bad_out" >&2
		exit 1
	fi
	rm -rf "$kit_tmp"
	echo "selftest 10/10 green: the pass tree plus the canonical kit passes check 21, and a token below the contrast floor fails it by name"
	echo "OK: check-skills.sh selftest passed (10/10)."
	exit 0
fi

# extract_desc FILE — print the description text (single-line or YAML block
# scalar) with newlines folded to spaces. Shared by check 6 and the
# trigger-density report.
extract_desc() {
	awk '
    BEGIN { block=0; done=0; desc="" }
    !done && /^description:[[:space:]]*[>|]/ {
      line=$0; sub(/^description:[[:space:]]*[>|]-?[[:space:]]*/, "", line)
      desc=line; block=1; next
    }
    !done && /^description:/ {
      line=$0; sub(/^description:[[:space:]]*/, "", line)
      sub(/[[:space:]]+$/, "", line)
      desc=line; done=1; next
    }
    block && !done {
      if ($0 !~ /^[[:space:]]/) { done=1; next }
      line=$0; sub(/^[[:space:]]+/, "", line)
      sub(/[[:space:]]+$/, "", line)
      if (desc != "") desc = desc " " line; else desc = line
    }
    END {
      # Strip one pair of surrounding quotes: single-line YAML scalars may be
      # quoted, and the quotes are YAML syntax, not content — leaving them on
      # breaks the canonical-opening match. \x27 keeps the single quote
      # escaped so the shell quoting of this awk program survives.
      sub(/^[\x27"]/, "", desc)
      sub(/[\x27"]$/, "", desc)
      print desc
    }
  ' "$1"
}

# Collect skill directories (any dir containing SKILL.md, excluding vendored kits
# nested under assets/ and the originals/ legacy folder).
mapfile -t skill_dirs < <(
	find . -name SKILL.md -type f \
		! -path "*/assets/*" \
		! -path "*/originals/*" \
		! -path "./scripts/fixtures/*" \
		-exec dirname {} \; | sort -u
)

# --- Thin-skill report (informational) -----------------------------------------
echo "Skill inventory (${#skill_dirs[@]} skills):"
thin_count=0
for d in "${skill_dirs[@]}"; do
	lines=$(wc -l <"$d/SKILL.md")
	flag=""
	if [[ "$lines" -lt 35 ]]; then
		flag="  [THIN]"
		thin_count=$((thin_count + 1))
	fi
	printf "  %-28s %4s lines%s\n" "${d#./}" "$lines" "$flag"
done
echo "Thin skills (<35 lines): $thin_count"
echo

if [[ "$thin_only" -eq 1 ]]; then exit 0; fi

# --- Trigger-density report (informational) -------------------------------------
# The structural trigger-first guard (check 6) hard-fails only the worst
# anti-patterns. This report — requested as a follow-up to that guard
# (docs/status/2026-08-21_21-57 e5) — scores every description's trigger
# DENSITY so near-misses surface without gating. A description that carries
# trigger context but scores low under-triggers: the agent never loads the
# skill. Metrics: trigger-marker phrases (use when / says / asks / ...) plus
# quoted trigger phrases ("..."). Advisory only; always exits 0. Re-run after
# editing any description.
# desc_marker_report LC_TEXT TEXT — print "<count>\t<matched phrases, comma-joined>".
# Counted: trigger-marker phrases plus quoted trigger phrases ("..."). The
# matched list makes the score actionable: it shows WHICH phrases carry the
# trigger weight, so an editor knows what to keep when rewriting.
desc_marker_report() {
	local lc="$1" text="$2" n=0 matched="" m q
	for m in \
		"use when" "use this" "use before" "use after" "whenever" \
		"when the user" "if the user" "when working" "or when" \
		"also trigger" "triggers on" "fires when" \
		"the user says" "the user asks" "the user wants"; do
		if [[ "$lc" == *"$m"* ]]; then
			n=$((n + 1))
			matched+=",$m"
		fi
	done
	q=$(grep -oE '"[^"]+"' <<<"$text" | sed 's/"//g' | paste -sd ',' -)
	if [[ -n "$q" ]]; then
		n=$((n + $(grep -oE '"[^"]+"' <<<"$text" | wc -l)))
		matched+=",$q"
	fi
	printf '%s\t%s\n' "$n" "${matched#,}"
}

if [[ "$triggers_only" -eq 1 ]]; then
	echo
	echo "Trigger-density report (informational — near-misses do not gate):"
	results=""
	for d in "${skill_dirs[@]}"; do
		skill="${d#./}"
		desc_text="$(extract_desc "$d/SKILL.md")"
		lc="$(printf '%s' "$desc_text" | tr '[:upper:]' '[:lower:]')"
		IFS=$'\t' read -r markers matched <<<"$(desc_marker_report "$lc" "$desc_text")"
		if [[ "$markers" -ge 5 ]]; then
			verdict="STRONG"
		elif [[ "$markers" -ge 3 ]]; then
			verdict="OK"
		elif [[ "$markers" -ge 1 ]]; then
			verdict="NEAR-MISS"
		else
			verdict="WEAK"
		fi
		results+="${markers}|${verdict}|${skill}|${#desc_text}|${matched}"$'\n'
	done
	while IFS='|' read -r markers verdict skill dlen matched; do
		[[ -z "$skill" ]] && continue
		printf "  %-28s markers=%-3s %-9s desc=%-5s %s\n" "$skill" "$markers" "$verdict" "$dlen" "${matched:0:72}"
	done < <(sort -t'|' -k1,1n <<<"$results")
	# Island advisory (2026-12-04): a skill that no other skill's files name
	# is reachable only through its own description; one that also names no
	# skill is an island — neither is found by following a handoff. Word-match
	# over every .md an agent can load from a skill (SKILL.md plus references/
	# and rules/; vendored kits under assets/ and evals/ are excluded), so a
	# tool named like a skill counts as naming it.
	echo
	echo "Island advisory (informational — nothing gates; a skill no other skill's files name is reachable only through its description):"
	mapfile -t skill_md_files < <(find "${skill_dirs[@]}" -name '*.md' -type f -not -path '*/assets/*' -not -path '*/evals/*' | LC_ALL=C sort)
	island_lines=""
	island_count=0
	unreachable_count=0
	for i in "${!skill_dirs[@]}"; do
		skill="${skill_dirs[$i]#./}"
		named_by="$(grep -rlwF -- "$skill" "${skill_md_files[@]}" | cut -d/ -f2 | LC_ALL=C sort -u | grep -vxF -- "$skill" | grep -c . || true)"
		name_opts=()
		own_files=()
		for j in "${!skill_dirs[@]}"; do
			[[ "$j" -eq "$i" ]] && continue
			name_opts+=(-e "${skill_dirs[$j]#./}")
		done
		for f in "${skill_md_files[@]}"; do
			[[ "$f" == "./$skill/"* ]] && own_files+=("$f")
		done
		names="$(grep -rohwF "${name_opts[@]}" "${own_files[@]}" | cut -d: -f2- | LC_ALL=C sort -u | grep -c . || true)"
		if [[ "$named_by" -eq 0 && "$names" -eq 0 ]]; then
			island_lines+="$(printf '  ISLAND        %s' "$skill")"$'\n'
			island_count=$((island_count + 1))
		elif [[ "$named_by" -eq 0 ]]; then
			island_lines+="$(printf '  UNREACHABLE   %s' "$skill")"$'\n'
			unreachable_count=$((unreachable_count + 1))
		fi
	done
	if [[ -n "$island_lines" ]]; then
		printf '%s' "$island_lines" | LC_ALL=C sort
	else
		echo "  none: every skill is named by at least one other skill's files"
	fi
	echo "ISLAND = names no skill and is named by none ($island_count); UNREACHABLE = is named by none ($unreachable_count) — add the handoff from the skill that owns the adjacent step, by skill name (AGENTS.md §5.5)."
	echo "WEAK/NEAR-MISS descriptions under-trigger — strengthen 'Use when...' phrasing (AGENTS.md §3.1)."
	exit 0
fi

# --- Signal-density report (informational) --------------------------------------
# Principle 7 of how-to-write-skills/SKILL.md: every line of a SKILL.md must map to a
# tool call, file read, command, or decision branch. This report surfaces the
# three mechanical candidates so an editor can judge them — it cannot decide,
# because a "why" paragraph that flips a decision is signal and a proud
# paragraph that does not is noise (the Pattern 10 boundary). Advisory only:
# always exits 0, like --triggers. Signals printed per skill:
#   preamble  — non-heading lines before the first '##' (is the entry point on
#               the first screen, or is it self-narration?)
#   prose     — paragraphs >=35 words with no inline code (candidate essays)
#   filler    — throat-clearing phrases (the hard-gated set, check 15)
#   jargon    — house terms that need a plain gloss on first use
signal_awk() {
	awk '
    BEGIN { c=0; body=0; start=0; words=0; codes=0; fence=0; sindent=0 }
    /^---[[:space:]]*$/ { c++; if (c==2) { body=1; next } }
    !body { next }
    function flush() {
      if (words >= 35 && codes == 0 && sindent < 2)
        printf "    prose  %d-%d (%d words, no code): %.70s\n", start, NR-1, words, snippet
      words=0; codes=0; start=0; snippet=""; sindent=0
    }
    /^[[:space:]]*```/ { flush(); fence=!fence; next }
    fence { next }
    /^[[:space:]]*$/ { flush(); next }
    /^[[:space:]]*(#|[-*] |[0-9]+[.)] |\||>)/ { flush(); next }
    {
      if (start == 0) { start=NR; match($0, /^[[:space:]]*/); sindent=RLENGTH }
      words += split($0, tmp, " ")
      if (index($0, "`") > 0) codes++
      if (snippet == "") snippet=$0
    }
    END { flush() }
  ' "$1"
}
preamble_lines() {
	awk '
    BEGIN { c=0; body=0; n=0 }
    /^---[[:space:]]*$/ { c++; if (c==2) { body=1; next } }
    !body { next }
    /^## / { print n; exit }
    { n++ }
  ' "$1"
}
# filler_scan FILE — print FILE with fenced blocks and blockquote lines blanked
# (blank lines keep line numbers stable, so reported hit lines match the file).
# Check 15 must not hard-fail a skill that TEACHES against throat-clearing by
# quoting the exact phrases inside a fence or blockquote — only bare prose
# fails. Negative fixture: scripts/fixtures/check-skills/pass/fenced-filler.
filler_scan() {
	awk '
    BEGIN { fence = 0 }
    /^[[:space:]]*```/ { fence = !fence; print ""; next }
    fence { print ""; next }
    /^[[:space:]]*>/ { print ""; next }
    { print }
  ' "$1"
}
filler_re="^(It is|It's|It’s) (important|worth) (to note|noting)|^[[:space:]]*(Please note|Needless to say|As we all know|In conclusion)[, ]"
jargon_re='split[- ]brain|ghost system|trophy-case|cargo-cult|Verschlimmbesserung|entombed|epistemic|false green'
if [[ "$signal_only" -eq 1 ]]; then
	echo "Signal-density report (advisory — Principle 7, how-to-write-skills/SKILL.md):"
	for d in "${skill_dirs[@]}"; do
		skill="${d#./}"
		f="$d/SKILL.md"
		pre="$(preamble_lines "$f")"
		fill="$(filler_scan "$f" | grep -icE "$filler_re" || true)"
		jarg="$(grep -icE "$jargon_re" "$f" || true)"
		prose_n="$(grep -c 'prose ' <(signal_awk "$f") || true)"
		printf "  %-28s preamble=%-3s prose=%-3s filler=%-2s jargon=%-3s\n" \
			"$skill" "$pre" "${prose_n:-0}" "${fill:-0}" "${jarg:-0}"
		[[ "${prose_n:-0}" -gt 0 ]] && signal_awk "$f"
		[[ "${fill:-0}" -gt 0 ]] && filler_scan "$f" | grep -inE "$filler_re" | sed 's/^/    filler /'
		[[ "${jarg:-0}" -gt 0 ]] && grep -inEo "$jargon_re" "$f" | sort -t: -k1,1n -u | sed 's/^/    jargon /'
	done
	echo
	echo "Judgment call: delete self-narration and decoration; keep the why that flips a decision (Pattern 10)."
	echo "Gloss every jargon hit at first use using the table in how-to-write-skills/SKILL.md Principle 7."
	exit 0
fi

# --- Structural checks ---------------------------------------------------------
failed=0

for d in "${skill_dirs[@]}"; do
	skill="${d#./}"
	f="$d/SKILL.md"

	# Check 1: frontmatter delimiters
	if ! head -1 "$f" | grep -q '^---$'; then
		echo "FAIL $skill: SKILL.md must start with a '---' frontmatter delimiter"
		failed=1
	fi
	# Check 2: name field present and matches directory
	# (|| true: grep exits 1 on no match — under pipefail a bare pipeline aborts
	# the whole script instead of reaching the FAIL message below)
	name=$(grep -m1 '^name:' "$f" | sed -E 's/^name:[[:space:]]*//;s/[[:space:]]*$//' || true)
	if [[ -z "$name" ]]; then
		echo "FAIL $skill: missing 'name:' in frontmatter"
		failed=1
	elif [[ "$name" != "$skill" ]]; then
		echo "FAIL $skill: frontmatter name '$name' != directory '$skill'"
		failed=1
	fi
	# Check 3: description field present
	if ! grep -q '^description:' "$f"; then
		echo "FAIL $skill: missing 'description:' in frontmatter"
		failed=1
	fi
	# Check 4: no `git commit <--` / bare `<-- ` artifact (see AGENTS.md §5.2)
	if grep -q 'git commit <--' "$f" || grep -qE 'commit[[:space:]]+<--[[:space:]]' "$f"; then
		echo "FAIL $skill: contains the 'git commit <--' prompt artifact — rewrite as clear prose (AGENTS.md §5.2)"
		failed=1
	fi
	# Check 5: description does not exceed 1024 characters (Crush validation limit)
	# Handles both single-line and YAML folded (>) / literal (|) block scalars.
	desc_len=$(awk '
    BEGIN { block=0; done=0; desc="" }
    /^description:[[:space:]]*[>|]/ { block=1; next }
    /^description:/ && !block {
      sub(/^description:[[:space:]]*/, "")
      sub(/[[:space:]]+$/, "")
      print length($0); done=1; exit
    }
    block {
      if (/^[^[:space:]]/) { print length(desc); done=1; exit }
      line=$0; sub(/^[[:space:]]+/, "", line)
      if (desc != "") desc = desc " " line; else desc = line
    }
    END { if (block && !done) print length(desc) }
  ' "$f")
	if [[ -n "$desc_len" ]] && [[ "$desc_len" -gt 1024 ]]; then
		echo "FAIL $skill: description is $desc_len chars (limit 1024) — Crush will refuse to load this skill"
		failed=1
	fi
	# Check 6: trigger-first guard — description must open with trigger context
	# (AGENTS.md §3.1). The 2026-08-11 migration rewrote 18 description-first
	# skills because "Reviews X" describes the skill instead of telling the
	# agent WHEN to use it, and such skills never activate. Strictness (per
	# 08-11 report g2): hard-fail the known 3rd-person-verb anti-pattern and
	# any trigger-less opening; accept-but-warn other phrasings so future
	# valid openings are not blocked. If a new style is adopted on purpose,
	# extend the patterns below — do not silence the guard.
	desc_text="$(extract_desc "$f")"
	first_sentence="${desc_text%%.*}"
	first_sentence="${first_sentence#"${first_sentence%%[![:space:]]*}"}"
	[[ ${#first_sentence} -gt 200 ]] && first_sentence="${first_sentence:0:200}"
	anti_re='^(Reviews|Generates|Creates|Implements|Performs|Runs|Triggers|Finds|Launches|Audits|Scans|Builds|Produces|Provides|Converts|Analyzes|Validates|Maintains|Updates|Writes|Migrates|Renames|Refactors|Splits|Merges|Displays|Shows|Lists|Reads|Parses|Fetches|Downloads|Installs|Configures|Helps|Allows|Enables)[[:space:]]'
	if [[ -z "$desc_text" ]]; then
		: # missing description already flagged by check 3
	elif [[ "$desc_text" == "Use "* ]]; then
		: # canonical trigger-first opening (all current skills)
	elif [[ "$first_sentence" =~ $anti_re ]]; then
		echo "FAIL $skill: description opens with a 3rd-person verb ('$first_sentence...') — rewrite to open with trigger context, 'Use when...' (AGENTS.md §3.1)"
		failed=1
	elif [[ ! "$first_sentence" =~ ([Ww]hen|before|after|while|during|whenever|any[[:space:]]time|anytime) ]]; then
		echo "FAIL $skill: description opening has no trigger context (no when/before/after/... in first sentence) — say WHEN the skill applies, not what it is (AGENTS.md §3.1)"
		failed=1
	else
		echo "WARN $skill: description carries trigger context but does not open with the canonical 'Use ...' form — consider aligning (AGENTS.md §3.1)"
	fi
	# Check 15: signal-density hard gate — pure throat-clearing only. This is
	# the unambiguous subset of Principle 7: a sentence whose only function is
	# to announce that a sentence is coming can never change an agent action.
	# Everything judgment-dependent (long prose, house jargon) is the advisory
	# --signal report instead, because a "why" paragraph is often load-bearing
	# and must not be deleted by a grep (Pattern 10).
	# Fence- and quote-aware: filler_scan blanks fenced blocks and `>` quotes
	# first, so a skill quoting the phrases to teach against them passes.
	filler_hits="$(filler_scan "$f" | grep -inE "$filler_re" || true)"
	if [[ -n "$filler_hits" ]]; then
		echo "FAIL $skill: throat-clearing prose (delete it — it changes no action):"
		while IFS= read -r hit; do echo "  $hit"; done <<<"$filler_hits"
		echo "  Fix: delete the sentence, or fold its content into the sentence it announces (how-to-write-skills/SKILL.md Principle 7)."
		failed=1
	fi
done

# --- Hardcoded-count guard -----------------------------------------------------
# Fail if README.md or AGENTS.md hardcode a skill count that disagrees with the
# discovered count. Hardcoded counts rot; this catches the "N total" / "N skills"
# drift automatically (see AGENTS.md docs-health lesson: never hardcode counts).
# A bare "N skills" is allowed ONLY when it matches the real count.
real_count="${#skill_dirs[@]}"
count_re='([0-9]+)[[:space:]]+(skills|total)'
while IFS= read -r line; do
	if [[ "$line" =~ $count_re ]]; then
		hard="${BASH_REMATCH[1]}"
		if [[ "$hard" != "$real_count" ]]; then
			echo "FAIL: hardcoded skill count '$hard' disagrees with real count '$real_count' — use a pointer to $0 instead (line: $line)"
			failed=1
		fi
	fi
done < <(grep -rnE '[0-9]+[[:space:]]+(skills|total)' README.md AGENTS.md 2>/dev/null)

# marker_class LINE — map a README row's status emoji to the canonical state
# class shared with FEATURES.md: 🟢→green 🟡→yellow 🔴→red 🆕→new ("" if none).
marker_class() {
	if grep -q "🟢" <<<"${1:-}"; then
		echo green
	elif grep -q "🟡" <<<"${1:-}"; then
		echo yellow
	elif grep -q "🔴" <<<"${1:-}"; then
		echo red
	elif grep -q "🆕" <<<"${1:-}"; then
		echo new
	fi
}

# --- Inventory coverage guard (FEATURES.md, then README.md) ----------------------
# FEATURES.md is the honest skill inventory; skills that ship without their row
# rot there silently. Coverage is a load-bearing claim ("every skill is
# inventoried"), so it gates; per-skill line counts are incidental and
# derivable from this script, so they do NOT — maintaining the same numbers in
# two places is a drift factory.
# Bidirectional + row-level: (a) the skill must appear as a TABLE ROW's first
# column — a prose mention used to satisfy the check with no row behind it;
# (b) the reverse — a row naming a skill directory that no longer exists is
# deleted-skill residue and fails, the mirror image of the forward drift.
# README.md gets the same two directions on its `**<skill>**` rows (2026-12-04):
# the README table is where a reader first looks, and census-digest sat twelve
# days with a FEATURES row and no README row — the parity check below runs only
# when the row exists, so nothing could notice.
feat="FEATURES.md"
if [[ -f "$feat" ]]; then
	# First-column cells of every markdown table row (trimmed; separators and
	# known header words excluded) — the inventory's claimed skills.
	feat_rows="$(awk -F'|' '/^\|/ { c=$2; gsub(/^[[:space:]]+|[[:space:]]+$/, "", c); if (c != "" && c !~ /^-+$/ && c != "Skill" && c != "Status" && c != "Feature") print c }' "$feat")"
	for d in "${skill_dirs[@]}"; do
		skill="${d#./}"
		if ! grep -qE "^[[:space:]]*\\|[[:space:]]*${skill}[[:space:]]*\\|" "$feat"; then
			echo "FAIL: $feat has no first-column row for '$skill' — an undocumented skill is a drift seed (AGENTS.md §4 step 4)"
			failed=1
		fi
	done
	# Reverse: a kebab-case first-column cell that names no skill directory is
	# residue. Status-emoji cells, script names (*.sh), and .md filenames can't
	# match the kebab pattern and are ignored by design.
	while IFS= read -r c; do
		[[ "$c" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || continue
		known=0
		for d in "${skill_dirs[@]}"; do
			[[ "${d#./}" == "$c" ]] && {
				known=1
				break
			}
		done
		if [[ "$known" -eq 0 ]]; then
			echo "FAIL: $feat has row '$c' but no such skill directory exists — deleted-skill residue; remove or update the row"
			failed=1
		fi
	done < <(printf '%s\n' "$feat_rows" | sort -u)
	# README↔FEATURES status parity: the two inventories use different
	# vocabularies (README: Solid/Comprehensive/Thin/Functional/New;
	# FEATURES: FULLY_FUNCTIONAL/…) for the same four states. Drift between
	# them is exactly the silent-rot class this guard exists for — found live:
	# collector-extraction was 🟢 in README but 🆕 in FEATURES for two weeks.
	# Compare only when both sides carry a classifiable marker.
	for d in "${skill_dirs[@]}"; do
		skill="${d#./}"
		feat_status="$(grep -E "^[[:space:]]*\\|[[:space:]]*${skill}[[:space:]]*\\|" "$feat" | grep -oE 'FULLY_FUNCTIONAL|PARTIALLY_FUNCTIONAL|NEW|PLANNED' | head -1 || true)"
		readme_line="$(grep -E "^[[:space:]]*\\|[[:space:]]*\\*\\*${skill}\\*\\*[[:space:]]*\\|" README.md 2>/dev/null | head -1 || true)"
		fc=""
		case "$feat_status" in
		FULLY_FUNCTIONAL) fc=green ;;
		PARTIALLY_FUNCTIONAL) fc=yellow ;;
		NEW) fc=new ;;
		PLANNED) fc=red ;;
		esac
		rc="$(marker_class "$readme_line")"
		if [[ -n "$fc" && -n "$rc" && "$fc" != "$rc" ]]; then
			echo "FAIL: status drift for '$skill' — README says $rc, FEATURES.md says $fc — align the two inventories"
			failed=1
		fi
	done
else
	echo "FAIL: FEATURES.md missing from repo root — the honest inventory is required"
	failed=1
fi

readme="README.md"
if [[ -f "$readme" ]]; then
	for d in "${skill_dirs[@]}"; do
		skill="${d#./}"
		if ! grep -qE "^[[:space:]]*\\|[[:space:]]*\\*\\*${skill}\\*\\*[[:space:]]*\\|" "$readme"; then
			echo "FAIL: $readme has no '**${skill}**' row — README.md and FEATURES.md are the two inventories; add the row (AGENTS.md §4 step 4)"
			failed=1
		fi
	done
	# Reverse: a bolded kebab-case first cell naming no skill directory is
	# residue from a removed or renamed skill.
	while IFS= read -r c; do
		known=0
		for d in "${skill_dirs[@]}"; do
			[[ "${d#./}" == "$c" ]] && {
				known=1
				break
			}
		done
		if [[ "$known" -eq 0 ]]; then
			echo "FAIL: $readme has row '$c' but no such skill directory exists — deleted-skill residue; remove or update the row"
			failed=1
		fi
	done < <(grep -oE '^[[:space:]]*\|[[:space:]]*\*\*[a-z0-9]+(-[a-z0-9]+)*\*\*' "$readme" | sed -E 's/.*\*\*([a-z0-9-]+)\*\*/\1/' | sort -u)
else
	echo "FAIL: README.md missing from repo root — the skill table is required"
	failed=1
fi

# --- Line-count gate ------------------------------------------------------------
# SKILL.md files should stay under ~500 lines (AGENTS.md §3.2): push detail to
# references/. The allowlist holds skills where long-form is temporarily
# justified — each entry should carry a trim plan and be revisited.
long_allowlist=(website-launch)
for d in "${skill_dirs[@]}"; do
	skill="${d#./}"
	lines=$(wc -l <"$d/SKILL.md")
	if [[ "$lines" -gt 500 ]]; then
		allowed=0
		for a in "${long_allowlist[@]}"; do [[ "$skill" == "$a" ]] && allowed=1; done
		if [[ "$allowed" -eq 0 ]]; then
			echo "FAIL $skill: SKILL.md is $lines lines (limit 500) — push detail to references/ (AGENTS.md §3.2)"
			failed=1
		else
			echo "WARN $skill: SKILL.md is $lines lines (allowlisted, but should be trimmed)"
		fi
	fi
done

# --- Backlink integrity --------------------------------------------------------
# Verify every markdown relative link of the form ](./path) or ](../path) inside
# a SKILL.md resolves to a real file. Dangling sibling links silently break
# skill discovery. Links inside fenced code blocks are skipped.
for d in "${skill_dirs[@]}"; do
	f="$d/SKILL.md"
	# Use awk to strip fenced code blocks, then grep for relative markdown links
	while IFS= read -r link; do
		[[ -z "$link" ]] && continue
		# Strip #anchor suffixes before resolving: links like ](./x.md#section)
		# target a real file plus a heading; only the file part must exist.
		# (check-skill-links.sh validates heading existence; this loop only
		# checks that the target file is present.)
		resolved="$(realpath -m --relative-to=. "${d}/${link%\#*}" 2>/dev/null)"
		if [[ -n "$resolved" && ! -e "$resolved" ]]; then
			echo "FAIL ${d#./}: dangling reference '$link' -> '$resolved'"
			failed=1
		fi
	done < <(
		awk 'BEGIN{f=0} /```/{f=!f; next} !f' "$f" |
			grep -oE '\]\((\.+/[^)]+)\)' |
			sed -E 's/^\]\(//; s/\)$//'
	)
done

# --- Kit-variant guard (2026-11-15) ---------------------------------------------
# The html-report-kit ships two templates sharing one token vocabulary. Which
# consumer gets which is a DECISION, recorded once in the guide's
# variant-assignments table rather than re-guessed per report. Three failures
# this catches, none visible to an existence-only link checker:
#   * a skill links the wrong variant (architecture-review pointed at the dark
#     dashboard while the kit assigns editorial to judged assessments);
#   * a skill never vendors the template it is assigned (a per-skill install
#     would then dangle);
#   * a skill names a kit template file that does not exist at all.
kit_guide="html-report-kit/references/html-output-guide.md"
if [[ -f "$kit_guide" ]]; then
	variant_rows=$(sed -n '/<!-- variant-assignments:start -->/,/<!-- variant-assignments:end -->/p' "$kit_guide" |
		awk -F'|' '/^\|/ {
			for (i = 2; i <= 3; i++) { gsub(/^[ \t]+/, "", $i); gsub(/[ \t]+$/, "", $i) }
			if ($2 != "" && $2 != "Skill" && $2 !~ /^-+$/) print $2 "|" $3
		}')
	if [[ -z "$variant_rows" ]]; then
		echo "FAIL: kit variant-assignments table is empty or unparsable in $kit_guide" >&2
		failed=1
	else
		while IFS='|' read -r sk variant; do
			[[ -z "$sk" ]] && continue
			if [[ "$variant" == "n/a" ]]; then
				continue
			fi
			case "$variant" in
			dark) expect="report-template.html" ;;
			editorial) expect="report-template-editorial.html" ;;
			*)
				echo "FAIL kit-variant: '$sk' has unknown variant '$variant' — use dark, editorial, or n/a" >&2
				failed=1
				continue
				;;
			esac
			if [[ ! -d "$sk" ]]; then
				echo "FAIL kit-variant: '$sk' is assigned a variant but no such skill directory exists" >&2
				failed=1
				continue
			fi
			if [[ ! -f "$sk/assets/html-report-kit/assets/$expect" ]]; then
				echo "FAIL kit-variant: $sk does not vendor $expect (assigned $variant) — run scripts/sync-html-kit.sh" >&2
				failed=1
			fi
			# Collect template filenames the skill's OWN docs mention (linked or
			# inline-coded: both are instructions an agent will follow). The
			# vendored kit under assets/ is excluded — it mentions both variants
			# by design and would make every skill look correct.
			skill_md=()
			while IFS= read -r -d '' mdf; do skill_md+=("$mdf"); done < <(
				find "$sk" -type f -name '*.md' -not -path '*/assets/*' -print0 2>/dev/null
			)
			linked=""
			if [[ ${#skill_md[@]} -gt 0 ]]; then
				linked=$(grep -hoE '[a-z-]*report-template(-editorial)?\.html' "${skill_md[@]}" 2>/dev/null | sort -u | tr '\n' ' ' || true)
			fi
			if [[ -z "$linked" ]]; then
				echo "FAIL kit-variant: $sk is assigned '$variant' but names no kit template" >&2
				failed=1
			elif [[ " $linked " != *" $expect "* ]]; then
				echo "FAIL kit-variant: $sk names '${linked% }' but is assigned $variant ($expect) — see $kit_guide" >&2
				failed=1
			fi
		done <<<"$variant_rows"
	fi
fi

# Every kit template filename any skill names must exist in the canonical kit,
# or the skill is teaching an agent to copy a file that is not there.
for d in "${skill_dirs[@]}"; do
	while IFS= read -r tpl; do
		[[ -z "$tpl" ]] && continue
		if [[ ! -f "html-report-kit/assets/$tpl" ]]; then
			echo "FAIL ${d#./}: names kit template '$tpl', which does not exist in html-report-kit/assets/" >&2
			failed=1
		fi
	done < <(grep -rhoE '[a-z-]*report-template(-editorial)?\.html' "$d" --include='*.md' 2>/dev/null | grep -v '^assets/' | sort -u || true)
done

# --- Kit-artifact HTML sanity (2026-11-17) --------------------------------------
# Report artifacts must stay readable with no network and no server: they are
# opened years later, sometimes from an archive. Three mechanical properties
# cover the failures actually seen — CDN tags (the reason this repo forked its
# architecture skill), a hand-spliced body that lost a closing tag, and a TOC
# anchor pointing at an id that was renamed. Scoped to HTML inside skill
# directories that carries the kit's token vocabulary; reports under docs/ are
# frozen history and are never edited, so they are out of scope by design.
for d in "${skill_dirs[@]}"; do
	while IFS= read -r -d '' hf; do
		grep -q -- '--surface' "$hf" || continue
		ext=$(grep -oE '(src|href)="https?://[^"]*"' "$hf" | wc -l || true)
		if [[ "$ext" -gt 0 ]]; then
			echo "FAIL ${hf#./}: $ext network reference(s) — kit artifacts must read offline" >&2
			failed=1
		fi
		# `|| true` matters: with pipefail, a template with no anchors would make
		# the substitution exit non-zero and abort the whole script silently.
		anchors=$(grep -o 'href="#[^"]*"' "$hf" | sed 's/href="#//; s/"$//' || true)
		for anchor in $anchors; do
			grep -q "id=\"$anchor\"" "$hf" || {
				echo "FAIL ${hf#./}: anchor #$anchor has no target id" >&2
				failed=1
			}
		done
		for tag in section article main aside script; do
			opened=$(grep -o "<${tag}[ >]" "$hf" | wc -l || true)
			closed=$(grep -o "</$tag>" "$hf" | wc -l || true)
			if [[ "$opened" -ne "$closed" ]]; then
				echo "FAIL ${hf#./}: unbalanced <$tag> ($opened open, $closed close)" >&2
				failed=1
			fi
		done
	done < <(find "$d" -type f -name '*.html' -print0 2>/dev/null)
done

# --- Kit-vendor drift (2026-12-04) ------------------------------------------------
# <consumer>/assets/html-report-kit/ is a build artifact of
# scripts/sync-html-kit.sh. A canonical kit edit without the re-vendor leaves
# every consumer teaching last week's kit, and on 2026-12-04 that state lived
# twice (00:47 and 06:14), both times caught only by a hand-run --check. The
# gate now runs that same check through the one implementation of "in sync"
# (--root is passed so this also works on --selftest fixture trees). Skipped
# where no canonical kit exists: fixture trees that do not model the kit, and
# per-skill installs.
if [[ -d html-report-kit ]]; then
	kit_st=0
	kit_out="$(bash "$script_dir/sync-html-kit.sh" --root "$repo_root" --check 2>&1)" || kit_st=1
	if [[ "$kit_st" -ne 0 ]]; then
		echo "FAIL: a vendored html-report-kit copy drifted from html-report-kit/ — run scripts/sync-html-kit.sh (AGENTS.md §5.9)" >&2
		printf '%s\n' "$kit_out" | grep -E '^  (MISSING|DRIFT|EXTRA|SKIP) ' >&2 || true
		failed=1
	fi
fi

# --- Feedback-loop staleness ----------------------------------------------------
# docs/feedback/new/ holds unprocessed feedback (AGENTS.md §11). It should move
# to processed/ once converted into a skill. Stale files there mean the feedback
# loop is broken again. Warn on any present; fail if older than 30 days.
if [[ -d docs/feedback/new ]]; then
	while IFS= read -r -d '' fb; do
		[[ -z "$fb" ]] && continue
		age=$((($(date +%s) - $(stat -c %Y "$fb")) / 86400))
		if [[ "$age" -ge 30 ]]; then
			echo "FAIL: unprocessed feedback older than 30 days: ${fb#./} (${age}d) — convert to a skill or move to processed/ (AGENTS.md §11)"
			failed=1
		else
			echo "WARN: unprocessed feedback in docs/feedback/new/: ${fb#./} (${age}d)"
		fi
	done < <(find docs/feedback/new -type f -name '*.md' -print0 2>/dev/null)
fi

# --- Cross-skill handoff guard --------------------------------------------------
# Assert that known cross-skill handoff links exist (regression guard). A
# handoff is the contract that skill A's output feeds skill B. If the link is
# removed, the loop reopens (see AGENTS.md §5.5). Entries are "file|needle".
# If a handoff is intentionally removed/renamed, update this list — do not
# silence the guard by deleting it.
handoffs=(
	"status-report/SKILL.md|HARVEST"
	"docs-health/SKILL.md|## HARVEST — pull forward"
	"full-code-review/SKILL.md|HARVEST"
	"architecture-review/SKILL.md|HARVEST"
	"pareto-planning/SKILL.md|HARVEST"
	"verify-external-claims/SKILL.md|verify-before-filing"
	"verify-before-filing/SKILL.md|verify-external-claims"
	# census-digest integration (2026-12-03), pinned both ways: the fleet
	# census's forward items reach TODO_LIST only through HARVEST, and the
	# single-repo skills reach fleet evidence only through the census probe.
	"census-digest/SKILL.md|docs-health"
	"census-digest/SKILL.md|HARVEST"
	"docs-health/SKILL.md|census-digest"
	"census-digest/SKILL.md|pareto-planning"
	"census-digest/SKILL.md|stack-selection"
	"stack-selection/SKILL.md|census-digest"
	"naming-review/SKILL.md|census-digest"
	"architecture-review/SKILL.md|census-digest"
	"data-model-review/SKILL.md|census-digest"
	"architecture-deepening/SKILL.md|census-digest"
	# Island advisory follow-ups (2026-12-04): --triggers showed bdd-testing and
	# nix-review named by no skill, so each got its handoff from the skill that
	# owns the adjacent step. Pinned both ways where both sides have a step.
	"how-to-golang/SKILL.md|bdd-testing"
	"nix-private-go-repos/SKILL.md|nix-review"
	"nix-review/SKILL.md|nix-private-go-repos"
	"nix-review/SKILL.md|buildflow"
	"buildflow/SKILL.md|nix-review"
)
for h in "${handoffs[@]}"; do
	file="${h%%|*}"
	needle="${h##*|}"
	if [[ -f "$file" ]] && ! grep -qF "$needle" "$file"; then
		echo "FAIL: cross-skill handoff guard — '$file' no longer contains '$needle' (intentional? update the guard list in $0)"
		failed=1
	fi
done

# --- TOC-integrity guard --------------------------------------------------------
# For any .md file (SKILL.md or references/*.md) that has a "## Contents" or
# "## Table of Contents" section, verify every ## heading outside code blocks
# is accounted for in the TOC. The failure mode: an agent adds a ## heading but
# forgets to update the TOC, silently breaking navigation. This guard catches
# that drift. It checks: headings <= toc_entries (extra TOC entries for ###
# subsections are fine; missing headings from the TOC is a FAIL).
while IFS= read -r -d '' f; do
	heading_count=$(awk '
		BEGIN { in_code = 0 }
		/^```/ { in_code = !in_code; next }
		!in_code && /^## / {
			line = tolower($0)
			if (line !~ /^## (contents|table of contents)/) c++
		}
		END { print c + 0 }
	' "$f")
	# (|| true not || echo 0: grep -c already prints 0 before exiting 1, so
	# "|| echo 0" would append a second line and corrupt the count)
	toc_count=$(grep -cE '^\s*[-0-9].*\[.+\]\(#[^)]+\)' "$f" 2>/dev/null || true)
	if [[ "$heading_count" -gt "$toc_count" ]]; then
		echo "FAIL ${f#./}: TOC drift — $heading_count ## headings but only $toc_count TOC entries. Add missing headings to the TOC."
		failed=1
	fi
done < <(find "${skill_dirs[@]}" -name '*.md' -type f \
	-exec grep -qiE '^## (Contents|Table of [Cc]ontents)' {} \; -print0)

# --- Marker-vocabulary guard ----------------------------------------------------
# docs-health ANNOTATE owns the resolution-marker vocabulary (done at, Won't
# implement, NOT-DO/DUPLICATE); HARVEST must reference those markers in its own
# section — that is the contract that harvested TODO_LISTs never re-harvest
# closed items (AGENTS.md §5.5). Structural, not string-global: each marker is
# checked INSIDE the section that owns or consumes it, so deleting the section
# or moving the prose elsewhere fails loudly (was: a whole-file grep that any
# stray mention anywhere could satisfy).
dh="docs-health/SKILL.md"
if [[ -f "$dh" ]]; then
	section() {
		awk -v sec="$1" '
			$0 ~ "^## " sec { in_sec = 1; next }
			in_sec && /^## / { exit }
			in_sec { print }
		' "$dh"
	}
	annotate_body="$(section "ANNOTATE")"
	harvest_body="$(section "HARVEST")"
	if [[ -z "$annotate_body" ]]; then
		echo "FAIL docs-health: no '## ANNOTATE' section — the marker-vocabulary owner is missing (AGENTS.md §5.5)"
		failed=1
	else
		for marker in "done at" "Won't implement" "NOT-DO"; do
			if ! grep -qF "$marker" <<<"$annotate_body"; then
				echo "FAIL docs-health: ANNOTATE section no longer defines marker '$marker' — ANNOTATE owns the vocabulary (AGENTS.md §5.5)"
				failed=1
			fi
		done
	fi
	if [[ -z "$harvest_body" ]]; then
		echo "FAIL docs-health: no '## HARVEST' section — the harvest skip-contract section is missing (AGENTS.md §5.5)"
		failed=1
	else
		for marker in "done at" "Won't implement"; do
			if ! grep -qF "$marker" <<<"$harvest_body"; then
				echo "FAIL docs-health: HARVEST section no longer references ANNOTATE marker '$marker' — the skip-closed-items contract broke (AGENTS.md §5.5)"
				failed=1
			fi
		done
	fi
fi

# --- Verification-status canon guard (advisory) ---------------------------------
# verify-external-claims §5 owns the only sanctioned verification-block format:
# a `## Verification status` heading with a Claim/Status/Source table. The T28
# wave converted three skills out of three different shapes; this guard warns
# when the drift regrows (blockquote notes, stray headings, compound claims in
# prose without the table). Warn-only: a genuine claim outside the canon needs
# human judgment, not a hard gate.
for d in "${skill_dirs[@]}"; do
	skill="${d#./}"
	f="$d/SKILL.md"
	# grep -c/-vc exit 1 on zero matches; under `set -euo pipefail` a bare
	# $(grep -c ...) assignment would abort the whole script the first time
	# a skill has no verification signals (silently, mid-guard — the 2026-09-09
	# session caught check-skills.sh exiting 1 with no FAIL output). `|| true`
	# keeps the zero count.
	has_canon=$(grep -c '^## Verification status' "$f" || true)
	bad_heading=$(grep -E '^#{1,6} *[Vv]erification' "$f" | grep -vc '^## Verification status' || true)
	blockquote=$(grep -cE '^>[^ ]* ?\*?\*?(Verification|Verified)' "$f" || true)
	compound=$(grep -icE 'execution-verified|compile-checked|render-verified|verified [0-9]{4}-[0-9]{2}' "$f" || true)
	if [[ "$has_canon" -eq 0 ]] && [[ "$bad_heading" -gt 0 || "$blockquote" -gt 0 || "$compound" -ge 2 ]]; then
		echo "WARN $skill: verification signals (headings=$bad_heading blockquotes=$blockquote claims=$compound) but no canonical '## Verification status' table — convert per verify-external-claims §5"
	fi
done

# --- Shell gate (bash -n always; shellcheck when available) ----------------------
# The scripts surface keeps growing (website-launch/social-preview generate.sh
# alone is ~440 lines). bash -n catches syntax errors; shellcheck catches the
# quoting/pipefail classes that already bit twice (grep -q SIGPIPE under
# `set -o pipefail`; API JSON with no space after the colon). shellcheck is
# WARN-only so the gate stays green on machines without it installed.
sh_failed=0
while IFS= read -r script; do
	if ! bash -n "$script" 2>/tmp/check-skills-bashn.$$; then
		echo "FAIL $script: bash -n syntax error"
		cat /tmp/check-skills-bashn.$$ >&2
		sh_failed=1
	fi
	if command -v shellcheck >/dev/null 2>&1; then
		if ! shellcheck --severity=warning "$script" 2>/dev/null; then
			echo "WARN $script: shellcheck findings above (advisory)"
		fi
	fi
done < <(find . -name "*.sh" -not -path "./originals/*" -not -path "./.git/*")
rm -f /tmp/check-skills-bashn.$$
if [[ "$sh_failed" -ne 0 ]]; then
	failed=1
fi
if ! command -v shellcheck >/dev/null 2>&1; then
	echo "NOTE: shellcheck not on PATH — shell gate ran bash -n only (install shellcheck for the advisory pass)"
fi

# --- Internal-link integrity (delegated) -----------------------------------------
# The dedicated checker covers ALL skill .md files (SKILL.md + references/),
# file links AND in-file anchors, with GitHub-style slug rules. It supersedes
# the SKILL.md-only backlink loop above (kept as a belt-and-braces subset).
link_args=()
if [[ -n "$fixture_root" ]]; then link_args=(--root "$fixture_root"); fi
if ! "$script_dir/check-skill-links.sh" ${link_args[@]+"${link_args[@]}"}; then
	failed=1
fi

# --- Runtime link integrity (own skills ↔ ~/.agents/skills) ---------------------
# One gate covers structure + links: --check is cheap, idempotent, and its
# behavior is pinned by link-skills-to-agents.sh --selftest. Skipped under
# --root (fixtures have no runtime links) and when the runtime dir is absent.
if [[ -z "$fixture_root" ]]; then
	if [[ -d "${AGENTS_DIR:-$HOME/.agents/skills}" ]]; then
		if ! "$script_dir/link-skills-to-agents.sh" --check; then
			echo "FAIL: runtime link drift — run scripts/link-skills-to-agents.sh to repair (AGENTS.md §5.10)" >&2
			failed=1
		fi
	else
		echo "NOTE: ${AGENTS_DIR:-$HOME/.agents/skills} not found — runtime link check skipped"
	fi
fi

# --- docs-health subcommand map pin (2026-11-15) ---------------------------------
# SKILL.md's writer subcommand table and annotate.go's dispatch switch are two
# hand-maintained lists of the same vocabulary. Extract both and compare: a
# subcommand present in one but not the other is drift, whether it was added
# to the tool or dropped from the docs. The map lives between HTML sentinels
# so unrelated tables cannot be mistaken for it.
map_file="docs-health/SKILL.md"
tool_file="docs-health/assets/annotate.go"
if [[ -f "$map_file" && -f "$tool_file" ]]; then
	tool_cases=$(sed -n 's/^[[:space:]]*case "\([a-z][a-z-][a-z-]*\)":$/\1/p' "$tool_file" | sort -u)
	# shellcheck disable=SC2016  # \1 is sed's backreference, intentional single quotes
	map_rows=$(sed -n '/<!-- subcommand-map:start -->/,/<!-- subcommand-map:end -->/s/^| `\([a-z][a-z-]*\)`.*/\1/p' "$map_file" | sort -u)
	if [[ -z "$tool_cases" || -z "$map_rows" ]]; then
		echo "FAIL docs-health: subcommand map is empty or annotate.go's dispatch switch could not be parsed." >&2
		failed=1
	else
		drift=$(comm -3 <(printf '%s\n' "$tool_cases") <(printf '%s\n' "$map_rows"))
		if [[ -n "$drift" ]]; then
			echo "FAIL docs-health: SKILL.md subcommand map and annotate.go dispatch disagree (left = tool, right = docs):" >&2
			printf '%s\n' "$drift" >&2
			failed=1
		fi
	fi
fi

# --- docs-health tooling artifact gate (2026-11-15) ------------------------------
# docs-health ships a SINGLE-FILE Go tool, run as `go run annotate.go`. Built
# binaries here are drift by definition: nothing keeps them in step and every
# caller already uses `go run`. Found twice — assets/annotate (12 days stale,
# 2026-11-15) and docs-health/annotate (37 days stale, one directory above the
# source, 2026-11-21, survived the first cleanup because the gate watched one
# path) — so the gate scans the whole skill directory for compiled artifacts
# instead of watching known paths. The self-test leg keeps the source honest.
if [[ -d docs-health ]]; then
	while IFS= read -r -d '' bin; do
		echo "FAIL docs-health: compiled binary '$bin' must not live in the skill — callers run 'go run annotate.go' (policy 2026-11-15)." >&2
		failed=1
	done < <(find docs-health -type f \( -name 'annotate' -o -name 'annotate.exe' \) -print0)

	while IFS= read -r -d '' blob; do
		echo "FAIL docs-health: oversized artifact '$blob' — no legitimate file in a markdown+Go skill exceeds half a megabyte." >&2
		failed=1
	done < <(find docs-health -type f -size +512k -print0)

	while IFS= read -r -d '' cachedir; do
		echo "FAIL docs-health: stale Python cache '$cachedir' in a stdlib-Go tool directory." >&2
		failed=1
	done < <(find docs-health -type d -name '.ruff_cache' -print0)
fi
if [[ ! -d docs-health/assets ]]; then
	# Fixture trees (--selftest) and partial checkouts carry no tooling; the
	# artifact gates above are inert there, and an unconditional `cd` made
	# the whole gate fail its own selftest (found 2026-11-15).
	echo "NOTE: docs-health/assets not present — annotate tooling gates skipped"
elif command -v go >/dev/null 2>&1; then
	if ! (cd docs-health/assets && go run annotate.go self-test >/dev/null 2>&1); then
		echo "FAIL docs-health/assets/annotate.go: self-test failed — the annotation tooling is broken." >&2
		failed=1
	fi
else
	echo "NOTE: go not on PATH — docs-health annotate self-test skipped"
fi

# --- Markdown fence structure (2026-12-05) ---------------------------------------
# A stray four-backtick line at website-launch/references/common-pitfalls.md:178
# rendered "## Deployment Issues" and dozens of pitfalls as code from
# 2026-07-14 to 2026-12-05 while every gate stayed green: the frontmatter,
# link and TOC checks never look at fence pairing and markdownlint is advisory
# only. Pairing follows CommonMark rather than counting lines: a fence closes
# only on the same character, at least as long, with nothing but whitespace
# after it, so a ``` inside a ```` block is content. The heading rule fires
# only inside a bare fence (the incident class: the stray fence had no info
# string); headings in a labeled block are nearly always example content (a
# SKILL.md template in a yaml fence, a console block that cats a markdown file,
# a tag message inside a bash block). Vendored assets/html-report-kit/ copies
# are skipped: byte-identical build artifacts of the canonical kit, which is
# scanned itself (13 copies would only multiply a finding). evals/ outputs
# are skipped too: frozen session evidence, not authored skill text.
# fence_scan FILE: print one FAIL line per finding, then one Fix line; empty
# output means the file is clean. Findings: a fence still open at end of file
# (reported at its opening line) and an ATX heading inside a bare fence
# (reported at the heading, naming the fence).
fence_scan() {
	awk '
		function report(at, text) {
			name = FILENAME
			sub(/^\.\//, "", name)
			printf "FAIL %s:%d: %s\n", name, at, text
			found = 1
		}
		{
			line = $0
			sub(/\r$/, "", line)
			match(line, /^ */)
			indent = RLENGTH
			body = substr(line, indent + 1)
			ch = substr(body, 1, 1)
			run = 0
			if (ch == "`" || ch == "~") {
				run = 1
				while (substr(body, run + 1, 1) == ch) run++
			}
			if (open) {
				if (indent <= 3 && ch == och && run >= olen && substr(body, run + 1) ~ /^[ \t]*$/) {
					open = 0
					next
				}
				# Column 0 and two or more "#": a lone "# " is a comment in
				# every shell, YAML and Python block; an indented "#" line is
				# ordinary content.
				if (oinfo == "" && substr(line, 1, 1) == "#") {
					match(line, /^#*/)
					n = RLENGTH
					after = substr(line, n + 1, 1)
					if (n >= 2 && n <= 6 && (after == " " || after == "\t" || after == ""))
						report(FNR, "heading inside code block: \"" line "\" is inside the bare fence opened at line " oline)
				}
				next
			}
			if (indent > 3 || run < 3) next
			info = substr(body, run + 1)
			gsub(/^[ \t]+/, "", info)
			gsub(/[ \t]+$/, "", info)
			if (ch == "`" && index(info, "`") > 0) next
			open = 1
			och = ch
			olen = run
			oline = FNR
			oinfo = info
		}
		END {
			if (open)
				report(oline, "unclosed fence: opened here with " olen " " (och == "`" ? "backticks" : "tildes") " and never closed; " (NR > oline ? "the " (NR - oline) " lines after it render as code" : "nothing follows it"))
			if (found)
				printf "  Fix: a fence closes only with the same character, at least as long, alone on its line. Close or delete the stray fence; a block whose headings are example content needs an info string (for example markdown).\n"
		}
	' "$1"
}
fence_files=0
fence_unclosed=0
fence_headings=0
while IFS= read -r -d '' f; do
	fence_files=$((fence_files + 1))
	fence_out="$(fence_scan "$f")" || {
		echo "FAIL ${f#./}: fence scan did not run" >&2
		failed=1
		continue
	}
	[[ -z "$fence_out" ]] && continue
	printf '%s\n' "$fence_out"
	failed=1
	fence_unclosed=$((fence_unclosed + $(grep -c '^FAIL [^:]*:[0-9]*: unclosed fence: ' <<<"$fence_out" || true)))
	fence_headings=$((fence_headings + $(grep -c '^FAIL [^:]*:[0-9]*: heading inside code block: ' <<<"$fence_out" || true)))
done < <(find "${skill_dirs[@]}" -name '*.md' -type f -not -path '*/assets/html-report-kit/*' -not -path '*/evals/*' -print0 | LC_ALL=C sort -z)
echo "Fence structure: $fence_files markdown files scanned; $fence_unclosed unclosed fence(s), $fence_headings heading(s) inside code blocks."

# --- Kit self-test (2026-12-19) ---------------------------------------------------
# html-report-kit/assets/splice-report.sh --self-test is the kit's own gate:
# byte-identical round-trip of every shipped template, a clean lint of each,
# one planted mutant per --lint-report leg, and scripts/check-contrast.sh
# --self-test (token contrast, fill/ink pairing, print palette). Until today
# no repo gate ran it, so the 2026-12-19 accessibility repair of both
# templates (on-* inks, faint text raised to 3:1, print palette) had no
# regression guard: an edit could put text below WCAG AA back with every
# check here green. Skipped with a NOTE where the kit's scripts are absent:
# fixture trees that do not model the kit, and per-skill installs.
# Second kit self-test (2026-12-23): scripts/check-report-citations.sh
# --self-test, its probes: path:line ranges, line,col, cross-repo, usage errors.
if [[ -f html-report-kit/assets/splice-report.sh && -f html-report-kit/assets/report-template.html && -f html-report-kit/scripts/check-contrast.sh ]]; then
	kit_templates="$(find html-report-kit/assets -maxdepth 1 -name 'report-template*.html' -type f | wc -l | tr -d ' ')"
	if kit_self_out="$(bash html-report-kit/assets/splice-report.sh --self-test 2>&1)"; then
		echo "Kit self-test: splice round-trip, one lint mutant per leg and the contrast gate green for $kit_templates template(s)."
	else
		echo "FAIL: html-report-kit self-test failed (splice round-trip, lint mutant or contrast gate) — run bash html-report-kit/assets/splice-report.sh --self-test" >&2
		printf '%s\n' "$kit_self_out" | grep -E '^(ERROR|FAIL)' | head -n 10 >&2 || true
		failed=1
	fi
	if [[ -f html-report-kit/scripts/check-report-citations.sh ]]; then
		if kit_cite_out="$(bash html-report-kit/scripts/check-report-citations.sh --self-test 2>&1)"; then
			kit_cite_probes="$(grep -c '^ok ' <<<"$kit_cite_out" || true)"
			echo "Kit self-test: citation checker green ($kit_cite_probes probes)."
		else
			echo "FAIL: html-report-kit self-test failed (citation checker): run bash html-report-kit/scripts/check-report-citations.sh --self-test" >&2
			printf '%s\n' "$kit_cite_out" | grep -E '^(ERROR|FAIL|SELF-TEST FAILED)' | head -n 10 >&2 || true
			failed=1
		fi
	fi
elif [[ -d html-report-kit ]]; then
	echo "NOTE: html-report-kit self-test skipped (kit scripts not present in this tree)" >&2
fi

if [[ "$failed" -ne 0 ]]; then
	echo
	echo "FAIL: one or more skill checks failed." >&2
	exit 1
fi

echo "OK: all ${#skill_dirs[@]} skills pass structural checks."
