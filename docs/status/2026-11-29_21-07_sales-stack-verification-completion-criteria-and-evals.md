# Status — sales stack made verifiable: offer-page + first-customers (claims re-verified, completion criteria, evals half-run)

**Created:** 2026-11-29 21:07 CET · Crush agent session · backlog basis: this
session's own work (trigger: owner request "Make sure our SKILLS are superb!!",
following a chat walkthrough of the Growth & Sales stack)
**Report type:** point-in-time snapshot + self-critique (goes stale; bring
current via docs-health → ANNOTATE)
**Pinned commit:** `91d65e2` — HEAD at report time. Every skill edit below
already rides auto-commit daemon bundles (the session made no git commits of
its own); this report file is written after that commit.

## Scope line — verified vs. not

**Verified this session (command → result):**

| Claim                                                     | Evidence                                                                                                                                                                                                                               |
| --------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Structural gate green before and after                    | `scripts/check-skills.sh` → exit 0 (start, and again 21:07); `--selftest` → exit 0 (3/3, start only)                                                                                                                                   |
| Trigger reports healthy                                   | `--triggers`: offer-page 15 markers STRONG (desc 732), first-customers 18 markers STRONG (desc 973 after the boundary clause)                                                                                                          |
| offer-page trigger battery 20/20                          | 20 fresh `crush run -m zai/glm-5.3-flash` sessions, one per query; record with verbatim answers persisted at `offer-page/evals/trigger-eval-2026-11-29.md`                                                                             |
| first-customers trigger battery, three runs               | run 1 (old description) 17/20 strict; run 2 (boundary clause mid-description) 18/20; run 3 spot check after moving the clause last: 5/5 (q14, q20, q19, q01, q05). Runs 1–2 raw outputs and all of run 3 lived only in `/tmp` — see d2 |
| Pinned claims re-verified against raw page bytes          | 57 claim checks: three read-only subagents fetched raw HTML with python urllib and grepped it; every finding I encoded was re-grepped by me from their saved files before writing; Lindgaard DOI read from Crossref JSON directly      |
| Lemon Squeezy closed to new sign-ups                      | banner text on the live pricing page and 2026-update page: "no longer accepting new sign-ups and will shut down on March 31, 2027"; body: "we've closed new store sign-ups"                                                            |
| Lemon Squeezy MoR page is dead                            | `<title>Not Found…`, HTTP 404; absent from sitemap                                                                                                                                                                                     |
| Indie Hackers article does not say what the skill claimed | raw page: 0 hits for "warm network", "launch spike", "first 10 paying"; ranked list starts "1. SEO (After Succeeding With Another Acquisition Channel)"                                                                                |
| ProductLed benchmark page is a 2025 update                | meta description "The latest 2025 PLG benchmarks from 600+ SaaS companies", dateModified 2025-02-06; "average free-to-paid conversion across models is about 9%"                                                                       |
| 40-60% never-return figure source                         | Product-Led Playbook ch. 5: "Forty to 60% of users who sign up for your product never return."                                                                                                                                         |
| Onboarding page rewritten                                 | title "SaaS Onboarding Best Practices: Process + Checklist", dateModified 2026-11-17; 0 hits for "85%", 0 for "teardown"                                                                                                               |
| Stripe Managed Payments facts                             | docs.stripe.com: "Managed Payments is the Stripe merchant of record solution…"; "Stripe determines access to Managed Payments based on an eligibility review…"; all 27 EU codes present on the eligibility page; no fee published      |
| Paddle / Gumroad                                          | Paddle "5% + 50¢" per checkout transaction, self-serve signup; Gumroad "10% + 50¢ direct, 30% via Discover", merchant of record                                                                                                        |
| Doctrine-eval harness works                               | `scripts/run-eval.sh … --old-skill 226f1e1` → exit 0; offer-page eval-1 three paired runs on disk, all six arms exit 0 (207–373 s each)                                                                                                |
| ROADMAP bullets landed byte-exact                         | `docs-gates freshness . --pre-flight` SAFE; `--land-parity` OK (10 lines)                                                                                                                                                              |

**NOT verified, and why:**

- **No doctrine eval was graded.** offer-page eval-1 has three ungraded paired
  runs; eval-2 has only its new arm (the old arm and the cross-model arm never
  finished before the interruption); the first-customers doctrine evals
  (eval-2, eval-3) never started. The completion-criteria change in both
  SKILL.md files is therefore shipped unmeasured against `docs/doctrine-eval-protocol.md`.
- **first-customers full battery with the final description** — not persisted
  and not re-run after the scratch loss; only the 5-query spot check exists,
  in the session transcript.
- **dprint was not run** on any touched file; two tables in
  `metrics-and-payments.md` and `channels-and-launch.md` were hand-aligned.
- **docs-gates battery** (`docs-gates run .`) not run.
- **`--selftest` leg** not re-run at session end.
- **Subagent raw page snapshots** (`/tmp/verify-claims-{a,b,c}/`) no longer
  exist; the quotes encoded in the skill are the surviving evidence.

---

## a) FULLY DONE

1. **offer-page: completion criterion per build step** (`SKILL.md`, steps 0–10,
   Pattern 12) — each step now states what makes it true; 113 → 143 lines.
2. **offer-page: audit mode produces a filed, templated fix list** — new
   `assets/audit-fix-list-template.md` (provenance header, findings table with
   one filled example row, ranked fix list, "cut on sight", "left alone on
   purpose", next step); audit mode closes with ONE question plus a
   recommendation.
3. **offer-page trigger battery** — 20/20, record persisted
   (`evals/trigger-eval-2026-11-29.md`); covers the T75 positive, negative
   (q11) and cold-query (q04) probes; iteration-1 probe file now points at it.
4. **first-customers: completion criterion per step** (steps 0–8) plus the
   teardown paragraph: the stage diagnosis now rides in the offer-page audit
   file's provenance header instead of a second fix list.
5. **first-customers: scope boundary in the description** — "Pre-traction
   products only: churn or retention at hundreds of customers, A/B testing at
   scale, and pitching services (agency client outreach) are out of scope",
   placed last (Pattern 11). Over-triggers on q19 fixed in run 2; q14 and q20
   fixed in the spot check after the move.
6. **Eval catalogs carry assertion arrays** — offer-page 11/8/6, first-customers
   6/9/6, keyed `id, prompt, expected_output, assertions, files`.
7. **first-customers eval catalog de-staled** — evals 2 and 3 expected outputs
   no longer credit first-customers with page assembly, `copy-brief.md`, or an
   inline page audit (stale since the 2026-11-10 split).
8. **Mis-sourced channel claim corrected** — `channels-and-launch.md` opening
   now reports what the 497-interview Indie Hackers article ranks (SEO first,
   as a second channel, then launch platforms, marketplaces, subreddits, cold
   email, "powered by", HN, SEO-from-day-one, word of mouth, directories,
   freelancing marketplaces) and labels the warm-network sequence as
   practitioner doctrine.
9. **Payments guidance rewritten to the 2026-11 market** — Lemon Squeezy
   closed to new sign-ups 2026-11-16, payments stop 2027-03-31; Paddle
   5% + 50¢ self-serve today; Stripe Managed Payments (eligibility-gated, no
   published fee, all 27 EU states supported); Gumroad for one-off digital
   products. Dead `/reporting/merchant-of-record` URL and the unverifiable
   Lemon Squeezy quote removed. Same fix in SKILL.md Step 5, the worked
   example, and the diagnosis-tree pointer to offer-page audit mode.
10. **Untraceable stats dropped or re-sourced** — "94% of first impressions
    design-related" (not on the pinned CXL page) replaced by the Lindgaard
    50 ms DOI; "150+ teardowns", "85% more loyal", "75% lost in week one"
    removed; 40-60% never-return re-pinned to Playbook ch. 5; ProductLed
    "2022 survey" → 2025 update and "9% median" → average; Tettra 2.5× shown
    as a chart reading; "email ≈ 19.3%" → "19.3% on average"; Walling quote
    and levels.io numbers labelled as reported.
11. **T71 resolved: deleted live-chat guidance restored** —
    `proof-and-trust.md` "Reachability" section with honest provenance (vendor
    page, live 403, 2026-11-01 archive snapshot; only the 50% figure is
    attributed there, to Forrester).
12. **comparator.md** — raw-transcript-at-dispatch rule and the
    independent-grader clause (the first-customers half of T162).
13. **Living docs touched** — `docs/external-dependencies.md` textstat row
    de-staled; `docs/skill-forks.md` records the verification pass and the
    decision not to install copywriting's six missing siblings; ROADMAP open
    questions g1 and g2 marked resolved (pre-flight SAFE, parity OK).
14. **Eval directories materialised** — `offer-page/evals/iteration-2/eval-{1,2}-*`
    and `first-customers/evals/iteration-2/eval-{2,3}-*` with `prompt.txt` +
    `assertions.json`.

## b) PARTIALLY DONE

1. **Doctrine evals (protocol: ≥3 paired runs, old arm from git, one
   cross-model arm, independent grader)** — offer-page eval-1: 3 paired runs
   on disk, 0 graded. offer-page eval-2: new arm only. Cross-model arm: none.
   first-customers: none. T75 is therefore two-thirds closed (trigger side
   done, build/audit side ungraded).
2. **first-customers trigger record** — no `evals/trigger-eval-2026-11-29.md`
   written; results exist only as described in the scope line.
3. **TODO bookkeeping** — rows T71, T72, T74–T78, T79–T81, T84–T86, T91, T92
   are verifiably done (T75 after grading) and still sit as open rows. The
   `docs-gates purge` flow was identified (`safe-strike.sh --apply --batch
   --purge`) but not executed.
4. **FEATURES.md** — neither row updated: offer-page still says "3 refs + 1
   asset" (now 3 assets); first-customers still says "LemonSqueezy 5%+50¢
   verified 2026-10".
5. **CHANGELOG** — no entry for this session.

## c) NOT STARTED

1. Independent grading of the three offer-page paired runs (anonymised
   arm-a/arm-b, grader sees assertions + output only).
2. Remaining eval invocations: offer-page eval-2 old arm, one cross-model arm
   (`zai/glm-5.3`); first-customers eval-2 ×3 paired, eval-3 ×1 paired, one
   cross-model arm.
3. `dprint fmt` over the touched files, then `git diff -w` check.
4. `docs-gates run .` battery and the `--selftest` leg at session end.
5. offer-page "Related skills": pointer to modern-web-guidance for the < 2 s
   load gate and to website-launch for hosting (deferred to keep the eval
   "new" arm at one version, then not done).
6. The other two thirds of T162 (architecture-deepening and html-report-kit
   assemble-then-verify rule) — outside this session's scope.

## d) TOTALLY FUCKED UP

1. **Blocked on a background job for about two hours.** I called
   `job_output` with `wait=true` twice on the eval stream; the second wait
   hung and the owner had to interrupt. Nothing else was advanced in that
   window. Correct move: keep working on independent items, or end the turn.
2. **Evidence lived only in `/tmp` and is gone.** The scratch root
   `/tmp/skills-eval-2026-11-29` and the three `/tmp/verify-claims-*` page
   snapshots no longer exist. Lost: raw outputs of the three first-customers
   battery runs, the eval stream logs. This is the "an eval is not done until
   it is on disk" failure the 2026-11-10 report already recorded once.
3. **A constructed URL.** I replaced a dead Lemon Squeezy source line with
   `https://www.paddle.com/resources` without checking it — the exact
   fabrication class `verify-external-claims` §0 names. Caught and removed one
   step later; the line now carries no URL.
4. **Shipped a doctrine change unmeasured.** The completion criteria landed in
   both SKILL.md files before the evals that justify them were graded.
5. **Flag semantics guessed.** First harness call used `-m`, the script takes
   `--model`; usage error, one retry.
6. **Crush's in-process jq re-sorted the eval catalogs** (keys alphabetical).
   Repaired with the real `jq-1.8.2` via `env jq`; diff re-checked as pure
   insertions.
7. **Two edit calls failed on parameter order** (`new_string` before
   `old_string`); retried.
8. **Session-end checklist not executed at the moment of interruption**:
   FEATURES/TODO/CHANGELOG inconsistent, no formatter pass, scratch not
   triaged before it vanished.

## e) WHAT WE SHOULD IMPROVE

- **Persist every eval artifact inside the repo at production time**, never in
  `/tmp`: the trigger-battery runner should write raw outputs under
  `<skill>/evals/` directly. Candidate rule for `how-to-write-skills`.
- **Never `wait=true` on a long background job.** Poll with `wait=false` while
  doing independent work; if nothing is left, end the turn.
- **Run the doctrine eval BEFORE or WITH the doctrine edit**, or mark the edit
  as provisional in the status report until graded.
- **Vendor pages move under pinned advice.** The payments block was "verified
  2026-10" and wrong five weeks later; a quarterly re-verify date in each
  payments reference would have caught the Lemon Squeezy closure.
- **Subagents do not have the `download`/`fetch` tools.** They fell back to
  python urllib; that worked, but the prompt should say so up front.
- **Subagent report strings are evidence only after my own grep** — that
  double check caught nothing wrong this time, but it is the step that makes
  a summarised quote trustworthy.

## f) Next tasks

1. Grade the three offer-page eval-1 paired runs with an independent,
   anonymised grader; write `grading.json` per arm.
2. Finish offer-page eval-2: old arm, then grade the pair.
3. Run one cross-model new-skill arm for offer-page eval-1 on `zai/glm-5.3`.
4. Run first-customers eval-2 paired ×3, eval-3 paired ×1, cross-model ×1.
5. ~~Re-run the first-customers trigger battery with the final description and~~ done — re-run 2026-11-30 with the report-time final description (boundary clause last, commit `f55133a`): raw record `first-customers/evals/trigger-eval-2026-11-30-battery-1-clause-v1.raw.txt`, 20 fresh sessions, 19/20 (q14 agency cold-email over-triggers). A second full run after a clause reword: `first-customers/evals/trigger-eval-2026-11-30-battery-2-final.raw.txt`, 19/20 (q19 over-triggers). The predicted `trigger-eval-2026-11-29.md` was never written. Caveat: the clause was reworded again on 2026-11-30 (commit `2e89d7b`, the wording at HEAD); it has only targeted probes (`first-customers/evals/trigger-probes-2026-11-30-*.raw.txt`, 5 queries, 14/15) and `first-customers/evals/trigger-eval-2026-11-30-battery-3-final.raw.txt` is a header-only stub.
   ~~write `first-customers/evals/trigger-eval-2026-11-29.md` from raw outputs.~~
6. Revert or keep the completion-criteria text per the grading verdict. **→ routed to TODO_LIST Open items T75 row (the offer-page eval battery and its grading)**
7. ~~Update the offer-page FEATURES row: 3 refs + 3 assets, battery result.~~ done — verified 2026-12-06: the offer-page FEATURES row reads 3 refs + 3 assets and carries the 2026-11-29 battery result
8. ~~Update the first-customers FEATURES row: MoR vendors re-verified 2026-11-29.~~ done — verified 2026-12-06: the first-customers FEATURES row cites the 2026-11-29 vendor re-verification (Paddle 5% + 50¢ self-serve; Lemon Squeezy closed to new sign-ups)
9. Purge TODO rows T71, T72, T74–T78, T79–T81, T84–T86, T91, T92 via
   `safe-strike.sh --apply --batch --purge`.
10. Close T75 once items 1–4 are graded. **→ routed to TODO_LIST Open items T75 row**
11. Add the CHANGELOG entry for this session under Unreleased.
12. ~~Run `dprint fmt` on the touched files and confirm with `git diff -w`.~~ **Won't implement — session-local wrap-up step, superseded. Checked 2026-12-04: `dprint check` (exit 20) over the 12 hand-edited skill files touched by the session commits (`5d5cf05` through `b86bd4d`, 2026-11-29 10:53 to 2026-11-30 04:04) finds 4 files still not dprint-clean, all mis-aligned markdown tables: `offer-page/assets/audit-fix-list-template.md`, `first-customers/references/channels-and-launch.md`, `first-customers/references/metrics-and-payments.md`, `first-customers/evals/comparator.md` (the other 8 are clean). No formatter pass ran in the session and these 4 are untouched since, so they still need `dprint fmt`.**
13. ~~Run `docs-gates run .` and quote the exit code.~~ done — verified 2026-12-06: SESSION-START.md step 5 runs the docs-gates battery and the 2026-12-06 runs quote the exit code (1, two red legs)
14. ~~Re-run `scripts/check-skills.sh --selftest`.~~ done — verified 2026-12-06: scripts/check-skills.sh --selftest exits 0 (9 of 9 legs, 2026-12-06)
15. Add the modern-web-guidance and website-launch pointers to offer-page
    "Related skills".
16. ~~Add a "persist eval artifacts in-repo" rule to how-to-write-skills.~~ done — verified 2026-12-06: how-to-write-skills/SKILL.md carries the persist-every-eval-run rule
17. Add a re-verify date line to the payments block in metrics-and-payments.
18. Add an offer-page `evals/iteration-2/README.md` once grading lands.
19. Verify and purge the other rows the 2026-11-23 sweep reports list as done
    (T60, T67, T69, T70, T83, T88–T90, T93, T94, T97–T99, T102, T104, T106,
    T108, T117, T148, T155) — each needs its own artifact check first.
20. T87: the first real offer-page build (owner picks the live offer). **→ routed to TODO_LIST Open items T87 row**
21. T162 remainder: the assemble-then-verify rule in architecture-deepening
    and the html-report-kit output guide.
22. Annotate this report's §f items once harvested (docs-health ANNOTATE).
23. The one external queue item seen at session start: **→ routed to TODO_LIST Open items T230 row**
    LarsArtmann/typespec-asyncapi#295 (PR "Fix conflicts", 6 days idle).

## g) Questions I cannot figure out myself

1. **Commits.** My session rules forbid committing without an explicit
   instruction, while AGENTS §7 says the agent commits session artifacts with
   detailed messages. Today the daemon bundled everything into heuristic
   commits. Which rule should future sessions follow here?
2. **Eval budget.** Finishing the protocol needs roughly nine more fresh
   sessions plus graders (about 60–80 minutes of background time on
   glm-5.3-flash). Run the full bar, or accept one graded paired run per skill?
3. **Stale TODO rows outside this session's scope** (item 19): verify and
   purge them in one dedicated pass, or leave them to the next sweep?
