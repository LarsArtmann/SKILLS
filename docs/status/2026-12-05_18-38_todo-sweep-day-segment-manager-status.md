# Status — whole-TODO-list sweep, day segment (manager pass): 23 rows of work done, the dprint skip lifted, the report kit gains a title guard, and a purge that is still blocked

**Created:** 2026-12-05 18:38 CET (report written 18:38 to 19:10) · Crush agent
session · backlog basis: the 53 open rows of `TODO_LIST.md` at 13:56 plus the
owner's standing "get this all done! You are the manager, not a worker", then this
status request
**Report type:** point-in-time snapshot (goes stale; bring current via
docs-health → ANNOTATE)
**Pinned commit:** `f38c8ae` — HEAD at report time. One file was modified in
the working tree at that moment (`docs/status/2026-11-12_15-38_*`, the last
annotation of this segment), picked up by the auto-commit daemon. This session
made no git commit of its own; every edit rides daemon bundles (39 heuristic
commits between 13:56 and 18:41) per AGENTS §5.12.
**Relation to the earlier files:** continues
`docs/status/2026-12-04_20-06_*` (first sweep segment: verification, kit-drift
gate). That report's (f) rows 1 to 31 map onto the T157 to T207 rows this
segment worked through.

> **Correction 2026-12-06.** The title's "a purge that is still blocked" and
> every "blocked" wording below describe 19:10 on 2026-12-05. The purge landed
> on 2026-12-06 with 24 rows and nine reports were archived; the continuation
> section at the end of this file carries the current state.

## Scope line

**Verified in this segment (command → result, all run in this session):**

- `dprint check` → exit 20 at 14:00 (40 files), exit 0 at 14:10 after the
  formatting pass, exit 0 over the whole repo at 18:44.
- `buildflow -s dprint-format --fix` on a clone with the skip removed → exit 0,
  0 files changed (rehearsal for T205, 14:25).
- `bash scripts/check-skills.sh --root <copy of the check-20 fixture, formatted
  by dprint> check` → 1 FAIL where the unformatted fixture gives 2 (the proof
  behind `scripts/fixtures/**` in `dprint.json`).
- `bash html-report-kit/assets/splice-report.sh --self-test` → exit 0 (18:41);
  `--lint-report` on each of the six retitled consumer reports → exit 0.
- `docs-gates freshness . --pre-flight` → SAFE for T208 and T210 to T214
  (15:36) and for T215 to T218 (19:01); `--land-parity` → OK both times.
- Report-time battery, 18:41 to 18:43 on `0d9bb68`: `check-skills.sh` 0,
  `--selftest` 0 (9/9), `check-shell.sh` 0, `sync-html-kit.sh --check` 0,
  `check-skill-links.sh` 0, `check-agents-md.sh` 0, `check-snippets.sh` 0
  (61 OK, 2 skip), `census.sh selftest` 0, `run-trigger-eval.sh --self-test` 0,
  `ghr.sh --self-test` 0; `docs-gates run .` → exit 1 with 7 PASS
  (freshness, annotate, stub, citations, stamps, vocabulary, agents) and 3
  FAIL (audit-all, routing, cadence, numbers in section b).
- `gh repo view LarsArtmann/samber-do-auditlog --json visibility` → PUBLIC;
  `…/branching-flow` → PRIVATE; `…/SKILLS` → PUBLIC.
- `buildflow -s ruff-check-fix --format finding` → 5 findings, all in
  `gmail-drafts/scripts/gmail_drafts_backoff.py`.

**NOT verified in this segment:**

- No plain `buildflow` full run with `dprint-format` active. The step was
  proven alone on a clone; the whole pipeline was not re-run (load average
  about 50 all afternoon). The claim "exit 69 from the pinned findings only"
  in AGENTS §5.11 is therefore untested for today's tree.
- The five cross-repo working trees were tested only in the packages their
  subagents touched (one package each); no `./...`, no `nix flake check`, no
  whole-repo lint in project-meta, go-structure-linter, website-template,
  games/KeyCountdown or games/SwettySwipperWeb.
- The 23 "work done" rows in section a were NOT struck or purged. A clone
  rehearsal of the strike + purge was refused by the freshness pre-flight
  (4 historical items would flip to DRIFT); the fix is prepared, not applied.
- FEATURES.md was refreshed at 14:02 and not re-synced after six later edits
  (kit flags, code-quality-scan path and threshold, website-launch Phase 7,
  three consumer references, process lessons).
- The Z.ai usage state was not measurable; no subagent was killed by the
  quota in this segment (15 dispatches and 2 follow-ups, all reported).

## TL;DR

The segment did the work of 23 TODO rows and closed 64 open report items
inline, but the bookkeeping that turns work into a shorter list is the part
that is missing: the strike + purge rehearsal is refused by four
coincidental token bindings, so `TODO_LIST.md` still shows 63 rows, 23 of
which are done. Every structural gate is green. Three findings need the owner:
a tracked Python script with a real recipient's name and address in a public
repo (T211), five uncommitted cross-repo trees (T218), and the standing
agent-commit contradiction (T212).

## a) FULLY DONE

1. **T205 — the `dprint-format` skip is lifted.** 40 dprint-dirty files
   formatted to 0 (13 vendored kit copies plus the canonical
   `wcag-review.md`, 5 live status reports, the routing-probe grading file,
   first-customers ×3, offer-page ×3, `how-to-golang/SKILL.md`,
   website-launch ×2, docs-health ×2). Four hand fixes where dprint would
   have changed meaning: wrapped lines starting with `+` or `>` in
   `website-launch/SKILL.md:505` and three 2026-11-23/24 reports. New exclude
   `scripts/fixtures/**` (proof in the scope line). Clone rehearsal: 0 files
   changed. `.buildflow.yml` rewritten (skip removed, rationale and the
   prettier mechanism corrected); AGENTS §5.11 rewritten to match.
2. **Kit title guard and report lint.** `splice-report.sh` gained `--title`
   (rewrites the single `<title>`, HTML-escaped) and `--lint-report`
   (placeholder strings, dangling `href="#id"`, single `<style>`/`<main>`,
   balanced `main`/`aside`/`nav`); self-test extended and exit 0; guide and
   `html-report-kit/SKILL.md` step 3 updated; re-vendored into 13 consumers
   (`sync-html-kit.sh --check` exit 0).
3. **Six shipped consumer reports had the placeholder browser-tab title**
   "Report Title". Fixed with their own `<h1>` text and linted clean:
   `/home/lars/projects/docs/research/2026-11-27_search-once-*` (1) and
   `games/SwettySwipperWeb/docs/{reviews,architecture-understanding,modularization}/2026-12-04_*`
   (5).
4. **Three consumer references stopped teaching copy-the-template** and now
   teach the splice with `--title` and `--lint-report`:
   `library-deep-dive/references/output-guide.md`,
   `architecture-deepening/references/candidate-report.md`,
   `go-modularize/references/phases.md` (`check-skills.sh` exit 0 after each).
5. **Harvest.** Six rows landed with a SAFE pre-flight (T208 first-customers
   over-trigger, T210 Python-era vocabulary decision, T211 the one-off Python
   script, T212 agent-commit ruling, T213 markdownlint fence rule, T214 routing
   owners), four more for this report (T215 to T218). `TODO_LIST.md` 53 → 63
   rows; 23 of them are done work awaiting the purge (section b).
6. **Two status reports resolved item by item.**
   `docs/status/2026-11-12_15-38_*` (gmail-drafts): every b, c, e, f and g
   item carries a verdict or a route marker except f7 (routed to T157);
   `docs/status/2026-11-24_09-09_*` (splice workflow): every item resolved
   except f5 (T157). `check-rows` exit 0 on both.
7. **Third report, appendices.** `docs/status/2026-12-03_22-21_*`: all 13
   appendix-C leads struck with file:line evidence; all 32 appendix-B labels
   re-read (24 hold, 7 content findings fixed, 1 label changed) in a new
   "Re-check 2026-12-05" subsection; the original table is byte-identical
   (T184).
8. **Stale tool claims corrected.** `samber-do-auditlog` is public
   (`samber-do-best-practices/SKILL.md` row now ✅ Verified from the README;
   `docs/external-dependencies.md` row plus a dated check of the private
   `branching-flow` row); samber/do v2 shuts dependents first in parallel
   waves (`scope.go:377-421`), not in reverse invocation order;
   `code-quality-scan` output path follows the kit convention and its `-t`
   bullet says "duplicated statements" (`art-dupl --help`);
   website-launch Phase 7 step 2 points at the shipped workflow (file stays
   860 lines).
9. **Four process lessons recorded** in
   `how-to-write-skills/references/process-lessons.md` (46 → 50 entries):
   formatter-managed markdown, conversion checklists sweep the docs, grep for
   restatements before planning, never `git stash` next to a live daemon.
10. **AGENTS.md** is dprint-clean at 51,964 bytes with the two standing
    advisory WARNs only: §5.11 states the lifted skip, the true Python state
    (two `python3` heredocs, one tracked `.py`, 5 ruff findings), and §1
    carries the fence lesson (check 20).
11. **Cross-repo work, complete in each working tree, uncommitted:**
    project-meta `meta dupdocs` resolves git common dirs, labels checkout
    groups, skips hidden directories (fleet run 236 docs, 0 duplicates, 4
    checkout groups; T181 and the `meta` half of T206); go-structure-linter
    names the module instead of a dot in glossary and README stubs and adds
    the no-vocabulary template (T194, 15 new specs); website-template ships
    `.github/workflows/deploy-website.yml` (actionlint 0) and `websitelaunch
    init` refreshes the CSP (T163); `games/KeyCountdown/docs/DOMAIN_LANGUAGE.md`
    is a 33-term glossary and the scaffold marker probe no longer lists it
    (the glossary half of T174).
12. **Collected from the four subagents still running at 13:56:** FEATURES.md
    refreshed for every skill the sweep touched, with the website-launch
    length-allowlist reason (T200, T207); AGENTS.md history pass 2, three
    skill histories moved to `docs/skill-forks.md` (T198).
13. **Kit decision recorded:** reports inline SVG; the third-party
    `diagram-design` skill is not a kit dependency (guide, Inline Diagrams
    section; manager call, listed for ratification in section e).

Rows whose work is complete and that wait for the purge: T84, T158, T159,
T163, T174 (glossaries), T179, T181, T183, T184, T188, T194, T195, T198, T199,
T200, T201, T202, T203, T204, T205, T206, T207, and T156 (all but its last
step).

## b) PARTIALLY DONE

1. **T156, the wrap-up.** Missing: the strike + purge of the 23 rows; the
   CHANGELOG wave bullets for this segment; the reword of T157 to the archive
   remainder; the plain `buildflow` run. A clone rehearsal of the purge was
   refused: `docs-purge: REFUSED`, pre-flight UNSAFE, four historical items
   pass freshness only by coincidence and would flip to DRIFT (2026-11-03_20-39
   row 10, 2026-11-17_10-25 item 27, 2026-11-23_05-03 item 14, 2026-11-26_08-29
   row 12). The fixes are chosen (two strikes, two route markers, one row-text
   repair for T204 whose `\|` cell breaks `docs-gates strike`) and not applied.
   **→ T156**
2. **T157, the archive campaign.** Numbers at 18:43, before this report
   and its four rows existed: `audit-all` 70 UNHARVESTED lines over 25
   reports (top: 2026-11-26_08-29 with 10, 2026-11-17_10-25 with 8,
   2026-11-29_21-07 and 2026-11-24_08-57 with 6 each); `routing` 1 unrouted
   row (2026-11-24_06-24 line 93); `cadence` ARCHIVE-OVERDUE, 33 unarchived
   reports, oldest 32 days. Re-measured at 19:20 with T215 to T218 and this
   report landed: 67 lines (three of them now bound by T216, which is about
   those very rows) and 34 unarchived reports. Two of them are fully bare
   tables that must be resolved whole (T216). **→ T157**
3. **FEATURES.md** is 8 hours behind the tree for html-report-kit,
   code-quality-scan, website-launch, library-deep-dive, architecture-deepening,
   go-modularize and how-to-write-skills. **→ T156**
4. **The report kit's own contract is ahead of its consumers' evals:** no
   consumer has produced a report with `--title` yet; the six retitled reports
   were repaired by hand. First real spliced-and-titled report still to be
   seen. **→ T200**
5. **T174.** Both plain projects have real glossaries; the policy for the nine
   non-project copies is open and rowed. **→ T215**
6. **T163.** Template and skill sides are done; the template tree is
   uncommitted and two follow-ups are rowed. **→ T217**, **→ T218**

## c) NOT STARTED

1. The 16 rows that wait on an owner decision or an owner action: T30, T68,
   T75, T87, T122, T123, T124, T134, T150, T151, T208, T210, T211, T212, T213,
   T214, T215, T218 (the commit and publish of five trees).
2. The backlogs T109 to T116 and T118 to T121: untouched this segment.
3. T33 (site-repo video work), T125, T126, T136, T140 (the upstream comment
   is drafted, not posted), T161 (crush-config), T164.
4. The archive of the other 31 unarchived reports.
5. CHANGELOG entries inside the four cross-repo trees (only project-meta got
   them); the others rely on their owner's commit messages.

## d) TOTALLY FUCKED UP

1. **The list lies right now.** 23 done rows still read `🔴 TODO`. I spent
   the segment's quota on fix-on-sight work before landing the purge, and the
   purge then turned out to be blocked. Work first, bookkeeping last was the
   wrong order for a list whose whole point is to be truthful.
2. **A tracked one-off script with personal data in a public repo.**
   `gmail-drafts/scripts/gmail_drafts_backoff.py` (since 2026-11-12) hardcodes
   a real recipient's name and address, a subject and a draft body, and
   `gmail-drafts/SKILL.md` names it as the general backoff tool while it can
   only send that one draft. I did not delete it: the skill references it, so
   removal is the owner's call. It also brings ruff back (5 findings) and
   falsifies the old "No Python left" claim. **→ T211**
3. **My new rows silently "harvested" unrelated items.** The pre-flight
   reported that T208 and T211 coincidentally bind four open report items
   (2026-11-17_10-25 item 28, 2026-11-24_08-57 item 19, 2026-11-29_21-07 item
   4, and two gmail items that belong to T210 and T212). `audit-all` now
   undercounts. Recorded here, not repaired. **→ T157**
4. **I wrote `rm -rf` into my first rehearsal script.** The path did not exist
   and the script failed before touching anything, and the rewrite dropped it;
   the lesson in `process-lessons.md` says no path exceptions.
5. **I broke the byte budget and my own lesson.** The first AGENTS.md pass
   came out at 52,183 bytes (trimmed to 51,964), and dprint stripped the
   trailing spaces out of the inline-code span in the very sentence that
   records the inline-code whitespace lesson (caught on re-read, reworded
   without backticks).
6. **A sloppy brief, and three shell slips.** The kit brief named one
   evidence file wrongly (`search-on-once-…`); harmless because the
   subagent was told not to re-verify, still sloppy. Shell slips: a `sed`
   with an unescaped `|`; an ERE where `\|` meant alternation (the scratch
   file was garbage; nothing landed from it); and the same mistake again at
   19:15, where a `sed -E` rewrote the start of all 373 lines of the first
   saved copy of this report. It was restored from the daemon's clean 19:10
   commit `7a5f5b1` and re-verified (freshness FRESH, check-rows complete).
   Twice in one afternoon is a pattern: no `sed -i` on repo files, use the
   edit tool.
7. **Parallel sessions collided twice.** A foreign session extended
   `docs-health/assets/annotate.go` while my subagents ran; one saw a
   `check-skills` FAIL (subcommand map mismatch) that was not its fault. The
   same session committed an unformatted `docs-health/SKILL.md` at 14:51; with
   the skip lifted that turned the plain gate red until I formatted it at
   18:44. The unskipped gate works, and it will catch every session that
   skips `dprint fmt`.
8. **Manager calls made without asking** (ratify or revert, section e): the
   kit decision on `diagram-design`, the T213 and T214 rows written as
   BLOCKED instead of decided, and harvesting this report's own (f) into four
   new rows before the owner's go-ahead.

### Self-review (brutal-self-review questions)

1. **What did you forget?** The purge, the CHANGELOG bullets, the FEATURES
   re-sync, the CHANGELOG entries in three of the cross-repo trees, and the
   T204 row-text repair until the rehearsal exposed it. I also forgot that
   bjorn's FEATURES refresh would age within hours.
2. **Stupid that we do anyway:** the freshness gate binds items by token
   coincidence, so every purge of long rows reopens old reports; 70
   unharvested lines are mostly that class. The daemon commits every two
   minutes with a heuristic message while the harness forbids agents to
   commit: 39 bundles carry this segment's substance.
3. **Could have done better:** purge after every verified batch instead of at
   the end; run the purge rehearsal before harvesting rows; give the two
   bare-table reports to subagents instead of the fourth single-line fix.
4. **Could still improve:** land the prepared purge; resolve the two bare
   tables; make `docs-gates strike` accept an escaped pipe inside inline code
   (or keep pipes out of row text by a check).
5. **Did you lie?** No. Two claims were imprecise and are corrected above:
   "no consumer cites diagram-design" was checked only by a grep over
   `SKILL.md` files, and "the plain gate is green" was never run in full.
6. **Less stupid:** the manager rule that worked was one file per subagent
   with an exact verify command (15 of 15 reports usable); what did not work
   was letting verification evidence accumulate unlanded.
7. **Ghost systems:** `splice-report.sh --lint-report` exists and no consumer
   SKILL.md step names it except through the vendored guide (by design, but
   untested in the wild); `docs-gates archive` has never run on this repo
   (33 reports unarchived).
8. **Scope creep:** yes, small: the kit title guard grew from "fix six titles"
   into a script feature, and the website-template work into a dependabot
   entry. Both were the root-cause fix of a real defect.
9. **Removed something useful?** No. The skip entries for tailwind and
   prettier stay; the dprint skip went with a rehearsal behind it.
10. **Split brains created?** Two candidates: the splice command now appears
    in the kit guide, in `html-report-kit/SKILL.md` and in three consumer
    references (the guide is canonical, the others link it; still four places
    that name `--title`), and AGENTS.md §5.11 plus `.buildflow.yml` both
    state the skip history.
11. **Tests:** every script change carries a self-test leg (splice 0,
    check-skills 9/9, run-trigger-eval 10/10, ghr 8/8); the gap is the report
    corpus: nothing tests that a spliced consumer report carries a real title
    except the lint a human must remember to run.
12. **Inherited claims re-verified?** Yes where it mattered: bjorn's
    "samber-do-auditlog is private" surprise was re-checked with `gh repo
    view` before the fix; the shutdown order was read from `scope.go`; the
    BuildFlow staging claim was proven by the clone rehearsal. Not
    re-verified: the subagent reports from the cross-repo trees beyond their
    quoted exit codes.

## e) WHAT WE SHOULD IMPROVE

1. **Purge in small batches, inside the script that verified them.** The
   pre-flight refusals are cheaper to resolve for five rows than for 23.
2. **Keep pipes out of TODO row text.** A file name containing a pipe
   (`T204`) makes the row unparseable for `docs-gates strike`; a check-skills
   rule or an annotate-tool escape would have caught it at write time.
3. **A routed marker is the only safe single-row annotation in a bare table**
   (proved on a scratch copy: a routed row passes `check-rows`, a struck row
   fails it with "CLEAN row in a struck table"). Write this into the
   docs-health build guide so the next session does not learn it again.
4. **Every session that edits markdown runs `dprint fmt` on its files.** With
   the skip lifted this is no longer optional; the 14:51 commit shows what
   happens otherwise.
5. **Ratify or revert the manager calls:** `diagram-design` is not a kit
   dependency (guide sentence); T213 and T214 are owner decisions, not work;
   T215 to T218 were harvested before the owner's go-ahead.
6. **Give the freshness gate an explicit "closed" marker** so a done item in
   a bare table can be closed honestly without a strike (upstream docs-gates).
7. **Stop committing one-off case scripts into skill directories**; the
   gmail script shows the daemon will publish whatever sits in the tree.

## f) Top next tasks

Ranked by impact. Every row is routed to a living row of `TODO_LIST.md`.

| #  | Task                                                                                                                                                                                                                    | Impact | Effort | Category                                                                                                                   |
| -- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ | ------ | -------------------------------------------------------------------------------------------------------------------------- |
| 1  | Land the prepared purge: repair the T204 row text (the pipe inside inline code), annotate the four coincidental items, strike the 23 done rows, purge, write the CHANGELOG wave bullets, re-sync FEATURES.md **→ T156** | High   | S      | Documentation **→ done 2026-12-06 (the purge landed with 24 rows, the CHANGELOG bullets and the FEATURES re-sync are in)** |
| 2  | Review, commit and publish the five cross-repo working trees (project-meta, go-structure-linter, website-template, games/KeyCountdown, games/SwettySwipperWeb) **→ T218**                                               | High   | S      | Decision                                                                                                                   |
| 3  | Decide the fate of `gmail-drafts/scripts/gmail_drafts_backoff.py`, a one-off with a real recipient's name and address in a public repo **→ T211**                                                                       | High   | S      | Decision                                                                                                                   |
| 4  | Rule on the agent-commit policy and encode it in AGENTS.md §7 and SESSION-START.md **→ T212**                                                                                                                           | High   | S      | Decision                                                                                                                   |
| 5  | Resolve the two bare-table reports row by row (40 and 30 rows), then archive both **→ T216**                                                                                                                            | Medium | M      | Documentation                                                                                                              |
| 6  | Run the first plain `buildflow` with `dprint-format` active and confirm the pinned findings are the only red **→ T156**                                                                                                 | Medium | M      | Quality **→ done 2026-12-06 (plain buildflow on a clone: exit 69 from 6 pinned error findings)**                           |
| 7  | Archive campaign remainder: 34 unarchived reports, 67 unharvested lines, one unrouted row, the four false binds **→ T157**                                                                                              | Medium | L      | Documentation                                                                                                              |
| 8  | Decide the policy for the nine non-project scaffold glossaries (15 stubs remain in the fleet) **→ T215**                                                                                                                | Medium | S      | Decision                                                                                                                   |
| 9  | T68: decide the `agent-skills` branch policy (the MWG inventory commit sits on a feature branch) **→ T68**                                                                                                              | High   | S      | Decision                                                                                                                   |
| 10 | T122: re-adjudicate the CV root module under two-currency gate 2 once the owner rules on the root-slim policy **→ T122**                                                                                                | High   | M      | Quality                                                                                                                    |
| 11 | T123: CV breadcrumb, one TODO row in CV's TODO_LIST (owner consent pending) **→ T123**                                                                                                                                  | High   | S      | Documentation                                                                                                              |
| 12 | T75: offer-page eval battery, 20 queries plus the negative and audit probes (spend decision pending) **→ T75**                                                                                                          | High   | M      | Test                                                                                                                       |
| 13 | website-template follow-ups: `init --branch` must rewrite the workflow branch; stop copying the 4 MB binary into scaffolds **→ T217**                                                                                   | Low    | M      | Bug                                                                                                                        |
| 14 | T87: age offer-page on real work: plan the first REAL page build through the skill (the NEW-to-GREEN aging rule requires a real triggered run, not probes) **→ T87**                                                    | Medium | M      | Quality                                                                                                                    |
| 15 | T136: first real triggered run of architecture-deepening against a repo **→ T136**                                                                                                                                      | Medium | M      | Quality **→ done 2026-12-06 (T136 purged as done)**                                                                        |
| 16 | T140: post the drafted comment on mattpocock/skills#1437 (draft with github-voice) **→ T140**                                                                                                                           | Medium | S      | Documentation                                                                                                              |
| 17 | T208: first-customers over-triggers on churn and A/B questions (18/20); fix one side, repeat the probe **→ T208**                                                                                                       | Low    | S      | Skill                                                                                                                      |
| 18 | T214: ratify the routing owners for "open a PR upstream" and "review our Go stack decisions" **→ T214**                                                                                                                 | Low    | S      | Decision                                                                                                                   |
| 19 | T210: keep or scrub the two Python-era rows in gmail-drafts **→ T210**                                                                                                                                                  | Low    | S      | Decision                                                                                                                   |
| 20 | T213: decide whether a markdownlint fence-consistency advisory is wanted next to check 20 **→ T213**                                                                                                                    | Low    | S      | Decision                                                                                                                   |
| 21 | T150 and T151: decide whether the architecture-deepening fork tracks upstream and whether the removed third-party skill returns **→ T150**                                                                              | Low    | S      | Decision                                                                                                                   |
| 22 | T134: close T69 with a deliberate-non-fix note if exit 69 counts as green **→ T134**                                                                                                                                    | Low    | S      | Documentation                                                                                                              |
| 23 | T124: record in CV docs which metric the root-slim policy uses **→ T124**                                                                                                                                               | Medium | S      | Documentation                                                                                                              |
| 24 | T126: watch the first production run of two-currency gate 2 in a real CV session **→ T126**                                                                                                                             | High   | S      | Quality                                                                                                                    |
| 25 | T125: add the library-monorepo and over-modularized eval shapes to go-modularize **→ T125**                                                                                                                             | Medium | M      | Test **→ done 2026-12-06 (evals 6 and 7 exist; T125 now names the owner-gated battery)**                                   |
| 26 | T161: measure the subagent concurrency ceiling and correct the crush-config lessons note **→ T161**                                                                                                                     | Low    | S      | Documentation                                                                                                              |
| 27 | T164: evaluate conditional AGENTS.md blocks with a with/without eval before any adoption **→ T164**                                                                                                                     | Low    | M      | Quality                                                                                                                    |
| 28 | T33: site-repo video work (emeet composition from the MP4, first product video, og:image) **→ T33**                                                                                                                     | Medium | M      | Feature                                                                                                                    |
| 29 | T30: flip the README status after the first real upstream PR kept green **→ T30**                                                                                                                                       | Low    | S      | Documentation                                                                                                              |
| 30 | Backlogs T109 to T116 and T118 to T121: process rules, depth items, repo hygiene **→ T109**                                                                                                                             | Low    | M      | Quality                                                                                                                    |

## g) Questions only the owner can answer

1. **May a session in this repo commit?** AGENTS.md §7 says agent commits with
   detailed messages are the ceiling; the harness says never commit without the
   word "commit"; this sweep ran under "never". The cost is measured: 39
   heuristic bundles since 13:56 and five cross-repo trees that nobody may
   save. I could not find a ruling in AGENTS.md, SESSION-START.md or the
   process-lessons catalog. **→ T212**
2. **Delete `gmail-drafts/scripts/gmail_drafts_backoff.py`?** It is a one-off
   that can only stage one specific draft, it carries a real person's name and
   address in a public repository, and the skill cites it as a general tool. I
   did not remove it because `gmail-drafts/SKILL.md` depends on it; whether the
   published history should also be rewritten is the owner's decision. **→ T211**
3. **Go ahead with the prepared purge and the five cross-repo trees?** Both are
   ready and need no further decision: say "go" and the 23 rows are struck,
   purged and logged, and the trees are committed on their branches (publishing
   stays a separate word). **→ T218**

---

_Point-in-time snapshot written 2026-12-05 19:10. The agent then WAITED for
instructions per the owner's directive; the continuation below starts with
the owner's next message._

---

## Continuation 2026-12-06 — the purge landed, nine reports archived, the annotate campaign started

**Created:** 2026-12-06 12:55 CET · the same manager session, resumed twice on
the owner's "resume" after the Z.ai five-hour quota stopped every running
worker (2026-12-05 21:50, reset 06:34; 2026-12-06 09:45, reset 17:01). Between
the resets the work ran solo in the main session. The helper scripts and the
per-report verdict files live under `~/.cache/skills-sweep/` (not `/tmp`,
which was wiped overnight).

### What landed

- **Purge (the blocked step of 2026-12-05).** The T204 row repaired, the four
  coincidental binds annotated, T157 and T125 reworded, six would-drift items
  resolved (rows T219 and T220 created for them), clone rehearsal SAFE, then
  24 rows struck and purged in one script: T84, T136, T156, T158, T159, T163,
  T174, T179, T181, T183, T184, T188, T194, T195, T198 to T207. CHANGELOG: the
  lead-in paragraph of the second batch, the wave bullets of the evening
  segment, the go-modularize entry of 2026-11-24 that had been missing, and a
  dated correction of the 2026-11-03 entry (the lockfile sentence).
- **Living-doc sync.** FEATURES.md: html-report-kit (splice title and lint),
  offer-page (3 assets), library-deep-dive (splice), first-customers (the
  2026-11-29 MoR re-verification). go-modularize: the layer-shaped row in the
  When NOT to Consolidate table and the owned-types row in the example (owed
  since 2026-11-18). website-launch §3.3 names `offer-page` as the owner of
  the sales-page rules (still 860 lines). `scripts/sync-html-kit.sh` records
  offer-page as a non-consumer by design. ROADMAP: three raw-idea bullets and
  one title-based anchor. `process-lessons.md`: 50 to 56 entries.
- **Cross-repo (still uncommitted, T218).** CHANGELOG entries written for
  go-structure-linter and games/KeyCountdown (website-template has no
  CHANGELOG file); the KeyCountdown glossary header no longer reads like an
  instruction. The touched test packages pass in project-meta,
  go-structure-linter and website-template.
- **Rows.** New: T219, T220, T221 (annotate ratchet drain), T222 to T225
  (design-to-code owner calls, aging, tooling, third-party freshness guard),
  T226 (report etiquette ruling), T228 (DNS resolver fix on the owner
  machine), T229 (gate and checklist ideas), T230 (repo: typespec-asyncapi).
  Reworded: T125 (the owner-gated R16 battery; evals 6 and 7 exist) and T216
  (one bare table left). `TODO_LIST.md` holds 50 rows (65 before the purge).

### Archive manifest (2026-12-06)

Every file passed `check-rows --strict` and `bare-rows` before its `git mv`
and carries an archive banner under its title. Paths are relative to
`docs/status/archived/`.

| File                 | Classification     | Deciding reason                                                                                                                 |
| -------------------- | ------------------ | ------------------------------------------------------------------------------------------------------------------------------- |
| `2026-11-03_20-39_*` | ANNOTATE + ARCHIVE | 28 of 30 rows verified done or routed (T30, T33, T68, T222 to T225, ROADMAP themes 1 and 4); the summary table is ledger-marked |
| `2026-11-03_21-35_*` | ANNOTATE + ARCHIVE | 30 of 30 rows resolved; its harvest ran on 2026-12-06 (rows T222 to T225)                                                       |
| `2026-11-10_01-01_*` | ANNOTATE + ARCHIVE | sections a, b, c, f and g resolved (24 done with evidence, 3 routed to T75, T87 and the ROADMAP)                                |
| `2026-11-12_15-38_*` | ANNOTATE + ARCHIVE | resolved 2026-12-05, gates green 2026-12-06                                                                                     |
| `2026-11-12_22-47_*` | ANNOTATE + ARCHIVE | 8 done, 2 routed, 1 recorded NOT-DO, 6 closed by row T221 and four on-sight fixes                                               |
| `2026-11-15_13-12_*` | ANNOTATE + ARCHIVE | both items resolved (evals 4 and 5 ran; T122)                                                                                   |
| `2026-11-15_13-22_*` | ANNOTATE + ARCHIVE | 12 items resolved, remainder T122 to T126                                                                                       |
| `2026-11-15_14-20_*` | ANNOTATE + ARCHIVE | 5 items resolved, remainder T111 and T122 to T126                                                                               |
| `2026-11-15_15-10_*` | ANNOTATE + ARCHIVE | sections b, c, f and g resolved by the T129 to T133 fixes, the eval protocol and the 2026-12-06 buildflow run                   |

Rows that cite these reports now point at `docs/status/archived/`.

### Gates (2026-12-06, exit codes from redirected runs)

- `scripts/check-skills.sh` 0 (one WARN: website-launch 860 lines, allowlisted),
  `--selftest` 0 (9 of 9), `check-shell` 0, `sync-html-kit.sh --check` 0,
  `check-skill-links` 0, `check-agents-md` 0, `check-snippets` 0, the census,
  run-trigger-eval, ghr and splice self-tests 0, `dprint check` 0.
- `docs-gates run .` exit 1: 8 PASS, 2 FAIL. `routing` turned green (its one
  row carries an inline resolution); `audit-all` went from 55 open items at
  06:47 to 20 at 12:53; `cadence` from 34 to 25 reports, the oldest from 33
  to 20 days. `annotate` 368 tolerated (pin 372).
- Plain `buildflow` 478945b on a clone: exit 69 from 6 error findings (the 4
  pinned `file-size-check` ones and the 2 red docs-gates legs); the tree was
  unchanged; the 5 ruff findings in `gmail_drafts_backoff.py` sit below error
  severity.

### Harvest ledger

- This report's (f) rows 1, 6, 15 and 25 are closed inline; the other 26 stay
  routed to their rows.
- The campaign remainder is T157 and T216: 16 reports still carry open items
  (2026-11-16_00-38, 2026-11-17_08-33, 2026-11-17_10-25, 2026-11-18_07-31,
  2026-11-18_17-50, 2026-11-22_20-35, the four 2026-11-23 sweep reports, the
  five 2026-11-24 reports, 2026-11-26_08-29, 2026-11-29_21-07 and
  2026-12-03_23-25), about 330 items. The worker instructions and the
  per-report verdict files are in `~/.cache/skills-sweep/t157/`; the next
  batch needs the provider quota (reset 17:01:55) or a solo session.
- Four archived-corpus items that only passed the freshness gate by token
  coincidence were pointed at their backlog row T120.

### Lessons recorded

`how-to-write-skills/references/process-lessons.md` gained six entries on
2026-12-06: `audit-all` counts tokens, not markers; pre-flight every
living-doc line; `docs-gates strike` splits at every pipe; a table report is
all-or-nothing for `check-rows`; a provider quota stops every running
subagent at once; a mechanism lesson cites its source.
