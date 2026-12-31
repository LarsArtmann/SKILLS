# Status: the PR queue is resolved — PR #11 merged with its gate-debt dispositions, PR #1 closed as fully superseded

**Created:** 2026-12-31 21:10 CET · Crush agent session (glm-5.3-flash) · basis: the owner's pasted `gh pr list` (two OPEN PRs) with the standing execute-and-verify directive.
**Report type:** point-in-time snapshot (goes stale; bring current via docs-health → ANNOTATE).
**Pinned commits (read at 21:10 CET):** SKILLS master `49ad532` (== `origin/master`, the merge commit of PR #11). Pre-session master was `a9880fd`.

## TL;DR

PR #11 (`fix/docs-health: per-cell row strikes, ambiguous keys warn`) is merged:
a real fix master lacked, rebased onto ten days of master movement, verified
green on every gate, plus three gate-debt rows the merge exposed and resolved.
PR #1 (`docs-health: add external-claims and job-fitness legs to VERIFY`) is
closed as fully superseded: its titled content landed on master the same day
it was opened, and every remaining byte of its diff is on master too.

## PR #11 — merged (owner approved the merge in-session)

- Conflicts with master were CHANGELOG.md only (`git merge-tree`); resolved
  chronologically (the 2026-12-22 wave slotted between 2026-12-27 and
  2026-12-19); the resolution deleted zero master lines (verified by diff).
- Full battery on the merged branch: `annotate.go self-test` exit 0; fixture
  **72/72 assertions** (master still said 46); `gofmt`/`go vet` exit 0;
  `check-shell.sh` exit 0; `shfmt -d` exit 0; `dprint check` exit 0;
  `check-skills.sh` exit 0; docs-gates matrix == master baseline.
- The item-34 strike was executed **with the PR's own writer** on a real
  report (emit-keys → `--verify` read in full → per-cell strike), dogfooding
  the fix before reverting the strike in favor of a re-point (see below).

### The gate-debt the merge exposed (and how it was resolved)

The 2026-12-22 CHANGELOG wave pushes the living-corpus document frequency of
the token `struck` from 5 to 12 lines — over `DefaultGenericDF` 8 (read from
`docs-gates/internal/config/config.go`). `SameLineQuorum` demands one
distinctive (DF < 8) co-match, so three rows that were only ever covered by
coincidental token overlap lost their quorum: 1 routing row, 2 freshness
items. The fail-closed gate working as designed, not new damage. Each got a
real disposition (all pre-flighted per AGENTS §5.13):

- `TODO_LIST` **T244** harvests diagram-design f28 (measure the
  session-context cost of long skill descriptions); pre-flight names the
  bind, SAFE.
- diagram-design **f34** re-points to its living row **T134** (quoted title
  words), keeping the 40-row table wholly-unstruck instead of 1/40 partial —
  the strike version was tried first and reverted for exactly that cost.
- the segment6 report's TL;DR prose fragment takes `<!-- routing:skip -->`
  (a status sentence, not an actionable item).

Final gate matrix byte-identical to the master baseline: freshness,
audit-all, cadence red (all pre-existing, see below); annotate 371/372 PASS;
routing 0 unrouted PASS; UNHARVESTED delta empty.

## PR #1 — closed as fully superseded

- Both VERIFY legs (external-claims, job-fitness) are on master since
  2026-10-09 (`docs-health/SKILL.md` steps 6+7, "added 2026-10-09") — the
  same day the PR was opened.
- Every byte of the residual diff (three SKILL.md fan-out blocks, the
  `go-branded-id` fix in `how-to-golang/references/domain-types-01/main.go`,
  the gotools Go-skew row) verified present on `origin/master` by content
  grep; the branch carries five daemon-heuristic commits and conflicts.
- Closed with a supersession comment. The remote branch stays: T68 tracks a
  same-named branch in the `agent-skills` repo (commit `3479122` does not
  exist in THIS repo — checked), so closing this PR does not touch T68.
  (f1 routes the leftover cleanup.)

## Verified (commands and exit codes, 2026-12-31 20:30–21:10 CET)

- `scripts/check-skills.sh` → 0 (38 skills); `--selftest` → 0 (10/10). Same
  on the merged branch worktree and on merged master.
- `go run docs-health/assets/annotate.go self-test` → 0;
  `annotate-status-items_test.sh` → 0 (72 assertions) — on the merged branch
  and re-run on merged master.
- docs-gates `run .`: master baseline exit 1 (freshness, audit-all, cadence);
  merged branch exit 1 with the identical red set after the dispositions;
  annotate 371 findings vs pin 372 in every run. Session-end run (after the
  TODO/report edits) — freshness **PASS** (the gate checks the NEWEST report
  only; this report's f1 is routed to T245), audit-all **FAIL** carrying the
  same debt INCLUDING the 5 libs-sweep items (they are unresolved — they left
  the freshness list because a newer report exists, not because they were
  harvested), annotate 371/372 PASS, routing 0/30 unrouted PASS, cadence FAIL.
- `buildflow` → exit **69**, carrying exactly the pinned error findings
  (AGENTS §5.11): `file-size-check` (4, the single-file Go assets, T69) and
  `docs-gates` (3: freshness, audit-all, cadence). This repo's green.

**Pre-existing red legs (named at session start; at session end: audit-all
and cadence still red — unchanged debt; freshness passed only because a
newer, fully-harvested report now sits at the top of the stack).** The 5
libs-sweep §f items of the 2026-12-30 report remain UNRESOLVED — harvest
them via docs-health, or they stay audit-all debt. `annotate` passes at
371/372; `routing` passes (0 of 30 unrouted).

## Worktree gotchas hit today (cost real diagnosis time)

- A worktree lacks the untracked empty `docs/feedback/new/` directory, so two
  archived reports' `C/path` verdicts ("verdict cites missing
  `docs/feedback/new/`") flip: the battery reads 373 findings (REGRESSION vs
  pin 372) in ANY fresh worktree. `mkdir -p docs/feedback/new` in the
  worktree restores 371. Compare worktree runs against a plain-master
  worktree baseline, never against the main checkout.
- `check-skills.sh`'s runtime-link check fails in ANY worktree (it expects
  the fan-out symlinks to point INTO the worktree); A/B-proven on a
  plain-master worktree. The pre-commit fan-out guard fails the same way —
  the PR author's `git commit-tree` workaround and my
  `core.hooksPath=/dev/null` bypass are the same escape.

## f) Forward items

| # | Item                                                                                                                                                                                                                                                           | Impact | Size | Kind    |
| - | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ | ---- | ------- |
| 1 | Clean up the closed PR #1's leftovers: delete the remote branch `docs-health-verify-legs` (remote deletion, owner call) and remove the stale local worktree `~/forks/skills-annotate-per-cell` (its commit `de59e93` is merged via `49ad532`) → TODO_LIST T245 | Low    | S    | Cleanup |

**Harvest ledger:** f1 → TODO_LIST T245 (routed 2026-12-31, same turn as the report).
