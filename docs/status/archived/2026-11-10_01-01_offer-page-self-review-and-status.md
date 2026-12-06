# Status Report + Brutal Self-Review — offer-page session: what shipped, what I broke, what I missed

> **Archived 2026-12-06.** Sections a, b, c, f and g carry a verdict on every item; the open remainder lives in `TODO_LIST.md` T75 and T87 and in `ROADMAP.md` Open Questions.

**Session:** 2026-11-10, 23:45–01:01 CET (continuation of the offer-page skill session; second report — the build report is `2026-11-10_00-46_*`)
**Author:** Crush agent session
**Report type:** point-in-time snapshot + self-critique (goes stale; bring current via docs-health → ANNOTATE)

## Scope line — verified vs. not

**Verified this session (command → result):**

- `date` → Tue Nov 10 01:01:47 AM CET 2026 (report naming).
- `python3 -c "import textstat"` → **ModuleNotFoundError** — the tool named in
  `voice-and-gates.md` is NOT installed on this machine.
- `grep -rn -i "live chat" first-customers/ offer-page/ originals/` (no pipe)
  → exit 1, zero matches — the live-chat conversion guidance that existed in
  the old `sales-page-anatomy.md` is **gone from the entire repo**.
- `./scripts/check-skills.sh --triggers` → offer-page markers=15 STRONG,
  first-customers 18 STRONG, how-to-golang 19 STRONG (all touched
  descriptions healthy). This run was a MISS during the build session
  (only `--signal` was run; SESSION-START item 5 says run `--triggers` when
  descriptions are touched) — caught in this review.
- `git status` → clean; session commits verified by hash: 6 daemon bundles
  (0ef1523..4417e70, all files mine, nothing foreign) + 66db125 (docs) in
  SKILLS; 847df5b in the agent-skills aggregation repo.
- `git worktree list` → single worktree, clean.
- Trigger probe result (from the build session): fresh `crush run` printed
  `SKILLS-USED: offer-page` — PASSED, but see (d)1: the transcript is not on
  disk.

**NOT verified, and why:**

- **Probe transcript persistence** — the probe output exists only in the
  session transcript; nothing under `offer-page/evals/` holds it. The
  FEATURES row claims the pass on chat evidence alone (trophy-case-adjacent).
- **Research numbers** — taken from the three subagent reports on their
  provenance labels (primary-fetched / secondary / unverified); I did not
  independently re-fetch any of the ~15 pinned numbers myself.
- **Trigger-eval execution** — 20 queries authored, zero run.
- **Negative triggering** — never probed that first-customers still wins
  funnel-only queries after the split.

---

## a) FULLY DONE

| Item                                                                                                                                                                                               | Evidence                                                     |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------ |
| ~~`offer-page` skill: 108-line SKILL.md, 3 references, 1 asset, trigger-eval fixture~~ done at `5b8b4e5`                                                                                           | ~~gates green; tree committed~~                              |
| ~~Deep research, 3 streams (needs / cut-list / voice), per-claim provenance + unverified-ledgers~~ done at `5b8b4e5`                                                                               | ~~subagent reports; encoded in references with source URLs~~ |
| ~~Restructure without split brain: anatomy + copy-brief git-mv'd into offer-page; first-customers Step 4 + teardown hand off by skill name; two-way description disambiguation~~ done at `5b8b4e5` | ~~link-check green; no dangling intra-skill paths~~          |
| ~~CTA myth corrected repo-wide (+68% → +213.16%, archived primary; +38.26% identified as replication)~~ done at `5b8b4e5`                                                                          | ~~page-anatomy.md, voice-and-gates.md ledger~~               |
| ~~Full wiring: README row + count, FEATURES rows (both skills), CHANGELOG, AGENTS §5.5 graph entry, ROADMAP §8~~ done at `5b8b4e5`                                                                 | ~~files committed~~                                          |
| ~~Runtime: symlink linked + aggregation repo committed~~ done at `5b8b4e5`                                                                                                                         | ~~`link-skills-to-agents.sh --check` OK~~                    |
| ~~Pre-existing gate FAIL fixed en route (how-to-golang description 1242 → 955 chars, triggers preserved)~~ done at `5b8b4e5`                                                                       | ~~gate exit 0~~                                              |
| ~~Positive trigger probe PASSED in a fresh session~~ done at `5b8b4e5`                                                                                                                             | ~~`SKILLS-USED: offer-page` (transcript caveat above)~~      |
| ~~Build-session status report written + committed~~ done at `5b8b4e5`                                                                                                                              | ~~`2026-11-10_00-46_*`~~                                     |

## b) PARTIALLY DONE

1. ~~**Eval story** — trigger-eval.json authored (10 should / 10 should-not)~~ done — verified 2026-12-06: the battery ran on 2026-11-29 (offer-page/evals/trigger-eval-2026-11-29.md, 20/20)
   ~~but unexecuted; probe passed but unpersisted; no negative probes.~~
2. ~~**textstat path in voice-and-gates.md** — instruction shipped, tool absent~~ done — verified 2026-12-06: voice-and-gates.md marks textstat as not installed and promotes the hand count (2026-12-04)
   ~~locally; a hand-count fallback sentence exists, but the primary mechanical~~
   ~~path fails on this machine (verified ModuleNotFoundError).~~
3. ~~**docs/external-dependencies.md row** — offer-page now references external~~ done — verified 2026-12-06: docs/external-dependencies.md carries the offer-page row
   ~~tooling (textstat, Hemingway/readable as web tools); no row added per the~~
   ~~§10 convention.~~
4. ~~**first-customers evals drift** — its trigger-eval.json still contains~~ done — verified 2026-12-06: first-customers/evals/trigger-eval.json was reconciled with the offer-page split (CHANGELOG purge batch 2026-12-05)
   ~~page-build queries ("my landing page converts 0.8%, something is wrong~~
   ~~with the page") that my split routes to offer-page now; fixture not~~
   ~~reconciled with the new boundary.~~

## c) NOT STARTED

1. ~~`evals/evals.json` task prompts for offer-page (first-customers has one).~~ done — verified 2026-12-06: offer-page/evals/evals.json holds four task prompts with assertions
2. Two-arm behavioral eval (with/without skill) on a build prompt. **→ routed to TODO_LIST Open items T75 row**
3. ~~Audit-mode probe (teardown query against an existing page).~~ done — verified 2026-12-06: the audit-mode probes ran on 2026-11-29 and 2026-11-30 (offer-page/evals/iteration-2 runs on disk)
4. ~~HARVEST of this report's section (f) into TODO_LIST (held per "WAIT FOR~~ done — verified 2026-12-06: harvested 2026-11-10 as T71 to T121 (CHANGELOG purge batches)
   ~~INSTRUCTIONS").~~
5. ~~Independent spot-verification of the subagent-pinned numbers.~~ done — verified 2026-12-06: the five pinned numbers were re-verified 2026-11-23 (cut-list.md, page-anatomy.md)

## d) TOTALLY FUCKED UP

1. **Silently deleted useful content during a "move + enrich".** The old
   `sales-page-anatomy.md` carried the live-chat conversion block
   (live chat lifts conversion ~20%; chatters 2.8× more likely to buy; 50%
   abandon when they can't get a quick answer — Forrester/CampaignMonitor
   sourced). My wholesale rewrite of the file dropped it instead of
   relocating it to first-customers (it is funnel/solo-founder material, not
   page anatomy). Verified gone repo-wide. This is Verschlimmbesserung by
   rewrite — the guide's scripted-edit rule ("diff before/after and account
   for EVERY removed line") was applied to my surgical edits but not to my
   one full-file rewrite.
2. **Violated verify-external-claims with my own authoring.** I required
   source-tracing from the research agents, then shipped a tool instruction
   (`textstat.flesch_kincaid_grade()`) without checking availability — on a
   machine where it is not installed. Doctrine applied to others, not to me.
3. **Repeated the documented pipefail mistake twice during this very
   review** (`grep ... | head -5; echo $?` reports head's exit, not grep's) —
   the exact lesson written in how-to-write-skills.md Hard-Won Process
   Lessons. Third attempt (no pipe) produced the real exit 1.
4. **Let the daemon eat the milestone commits.** AGENTS §7 says the agent
   commits session artifacts with detailed messages; I left the tree dirty
   between milestones, so the actual skill content rides six heuristic
   "chore: auto-commit" bundles (0ef1523..4417e70) and only the final docs
   commit (66db125) carries a real message. Known §5.12 behavior — walked
   into it anyway.
5. **SESSION-START item 5 half-executed** — descriptions were touched in
   THREE skills (offer-page, first-customers, how-to-golang) but only
   `--signal` was run during the build; `--triggers` ran in this review
   (all STRONG — no damage, but the process step was late).

## e) WHAT WE SHOULD IMPROVE

- **Relocate, never delete, during restructures** — a full-file `write`
  bypasses the diff-accounting discipline that surgical edits get. Rule
  candidate: any `write` over an existing file must be followed by
  `git diff` on that file with every removed block consciously re-homed or
  explicitly disclaimed.
- **Availability-check tool instructions before shipping them** — one
  import/command probe per tool named in a skill; register in
  `docs/external-dependencies.md` at authoring time, not later.
- **Persist eval evidence at probe time** — "an eval is not done until it is
  on disk" is written doctrine; the probe transcript should have been
  tee'd into `offer-page/evals/iteration-1/` as it ran.
- **Stagger subagent cold starts** — three simultaneous starts on one
  provider triggered the rate limit that cost 3 failed dispatches across 2
  dead providers (gemini and huggingface both prepay-depleted; zai flash
  worked). Cheaper: start 1, then fan out; check provider health first.
- **Commit at milestones, not at session end** — the daemon window is
  minutes; a commit after each green gate keeps history readable.
- **Session-start item 6 checklist gap** — new-skill wiring should include:
  external-deps row, `--triggers` for touched descriptions, and negative
  probe against the sibling skill whose triggers were narrowed.

## f) Next tasks (impact-ordered; 30 real items — not padded to 50, per "no unrelated research")

1. ~~Restore the live-chat guidance into `first-customers/references/proof-and-trust.md` (or activation.md) with its sources — content loss fix.~~ done — verified 2026-12-06: first-customers/references/proof-and-trust.md:72 "Reachability" section with the Campaign Monitor live-chat source (line 128); T71 resolution recorded in docs/status/2026-11-29 §a11
2. ~~Fix `voice-and-gates.md`: textstat marked not-installed-locally; hand-count + Hemingway promoted to primary local path.~~ done — verified 2026-12-06: offer-page/references/voice-and-gates.md:46 "textstat (Python) is NOT installed locally"; Hemingway/hand-count primary path at :38-43 (FEATURES row dates the fix 2026-11-22)
3. ~~Add `textstat` row to `docs/external-dependencies.md` with verification note.~~ done — verified 2026-12-06: docs/external-dependencies.md:27 textstat row carries the not-installed verification note (fixed 2026-11-22, T72)
4. ~~Persist the trigger-probe transcript to `offer-page/evals/iteration-1/trigger-probe.md` (re-run if unrecoverable).~~ done — verified 2026-12-06: offer-page/evals/iteration-1/trigger-probe.md re-run 2026-11-22 with verbatim routing answers; points at the 2026-11-29 full battery (:41-43)
5. ~~Run `offer-page/evals/trigger-eval.json` (20 queries, fresh sessions).~~ done — verified 2026-12-06: offer-page/evals/trigger-eval-2026-11-29.md:12 — 20-query battery ran 2026-11-29, 20 fresh sessions, 20/20
6. ~~Negative probe: "get my first 10 paying customers, no page yet" must load first-customers, not offer-page.~~ done — verified 2026-12-06: offer-page/evals/trigger-eval-2026-11-29.md:47 — negative probe q11 ("first 10 paying customers, no page yet" → first-customers) ran in the battery
7. ~~Reconcile `first-customers/evals/trigger-eval.json` with the new boundary (queries 1, 4, 7 now page-build flavored).~~ done — verified 2026-12-06: first-customers/evals/trigger-eval.json — 20 queries now carry should_trigger flags; page-copy queries (q7 teardown URL :27, q11 hero :43, q12 headlines, q13 pricing buttons) marked false; re-edited 2026-11-22 (5d6740c) and batteries ran against it 2026-11-30 and 2026-12-05
8. ~~Audit-mode probe: teardown query against an existing page URL.~~ done — verified 2026-12-06: offer-page/evals/iteration-2/eval-4-audit-page-unreachable/prompt.txt tears down deployhub.example.com/pricing with runs/ on disk; probe-2026-11-29-deployhub-redirect/README.md records the 2026-11-29/30 teardown arms
9. ~~Author `offer-page/evals/evals.json` task prompts (2-3, per skill-creator flow).~~ done — verified 2026-12-06: offer-page/evals/evals.json holds 4 task prompts with assertion arrays; recorded in docs/status/2026-11-29 §a6/§a14 and the FEATURES offer-page row
10. Two-arm eval (with/without skill) on one build prompt. **→ routed to TODO_LIST Open items T75 row**
11. ~~Independent spot-fetch of 5 pinned numbers (Baymard 40%, NN/g 57%, DSA Art. 25, FTC rule page, J. Retailing DOI).~~ done — verified 2026-12-06: all five pinned numbers re-verified 2026-11-23 — cut-list.md:64 (Baymard 40%, raw HTML), :69 (DSA Art. 25, EUR-Lex), :70 (FTC 16 CFR 465, Federal Register API), page-anatomy.md:88-90 (NN/g 57%, raw article) and :165 (J. Retailing DOI, Crossref)
12. ~~Deduplicate the +213.16% correction (5 mentions today → 2 canonical + links).~~ done — verified 2026-12-06: grep 2026-12-06 leaves exactly one +213.16% mention (offer-page/references/page-anatomy.md:124, the canonical correction)
13. ~~first-customers worked-example Step 4: add one line "rules live in offer-page; this is the worked instance".~~ done — verified 2026-12-06: first-customers/references/worked-example.md:86-88 — Step 4 says the page rules live in the offer-page skill and this section is the worked instance
14. Decide + document: non-SaaS worked example for offer-page (course/service), or stay lean. **→ routed to ROADMAP Open Questions**
15. ~~Add a B2B/technical voice-gates micro-example (current one is freelancer invoicing).~~ done — verified 2026-12-06: offer-page/references/voice-and-gates.md:96 "### B2B / technical (on-call monitoring)" micro-example (FEATURES row dates it 2026-11-22)
16. ~~README "counts below are live-derived, never hardcoded" vs. the hardcoded name list — derive it or soften the claim.~~ done — verified 2026-12-06: README.md:11 counts live-derived via scripts/check-skills.sh; the checker now enforces the README inventory (check-skills.sh:587 count gate, :617-628 two-directional row guard, 2026-12-04)
17. ~~CHANGELOG: add Unreleased line for the how-to-golang description fix (it rode a heuristic daemon commit).~~ done — verified 2026-12-06: CHANGELOG.md:564 "### Fixed (2026-11-10…)" — how-to-golang description 1242→955 chars, rode daemon commit 0ef1523, recorded in CHANGELOG
18. ~~Cold-query probe variant ("nobody buys from my page") alongside the warm one.~~ done — verified 2026-12-06: offer-page/evals/trigger-eval-2026-11-29.md:48 — cold-query probe q04 ("visitors don"t buy" → offer-page) ran in the battery
19. ~~Check TODO_LIST/FEATURES/README (living docs only) for stale "sales-page-anatomy" references; leave docs/status archives alone.~~ done — verified 2026-12-06: grep 2026-12-06 for "sales-page" in TODO_LIST.md, FEATURES.md, README.md — 0 hits
20. ~~HARVEST this report's (f) into TODO_LIST once instructed. <!-- fresh:skip — harvest executed 2026-11-10; the §f items are rowed as TODO_LIST T71-T87 + ROADMAP Open Questions; every remaining token here is generic -->~~ done — verified 2026-12-06: harvest executed 2026-11-10 (inline record); CHANGELOG.md:579 "Harvested into TODO_LIST: rows T71–T121 (49 rows…)"
21. ~~Record the subagent provider lesson (stagger starts; credits deplete quarterly) — candidate for crush-config `references/lessons.md` (cross-project) vs. this repo's AGENTS (single-repo) — decide owner.~~ done — verified 2026-12-06: lesson recorded cross-project at /home/lars/projects/crush-config/references/lessons.md:2173 ("Subagent providers fail on COLD starts and quarterly-depleted prepaid credits — stagger starts…", citing the 2026-11-10 offer-page fan-out)
22. ~~Commit the aggregation repo on skill edits too (only the link-add was committed; content edits propagate via symlink anyway — document that).~~ done — verified 2026-12-06: AGENTS.md:260 — aggregation commits needed only for link/dir topology; "Content edits propagate instantly through the symlink; the aggregation repo versions the pointer, not the content" (2026-11-10)
23. ~~Re-read offer-page SKILL.md end-to-end for the condensing checklist step 4 (teaching weight survived?) — not done since writing.~~ done — verified 2026-12-06: T84 (re-read offer-page/SKILL.md end-to-end against the condensing checklist, defined in docs/status/2026-12-04 row 21) verified done 2026-12-05 — CHANGELOG.md:162 purge listing T84
24. ~~Voice-gate tooling fallback: decide whether a tiny syllable-count script belongs in `offer-page/scripts/` or hand-count suffices.~~ done — verified 2026-12-06: offer-page/references/voice-and-gates.md:43 "Decision 2026-11-22: hand-count suffices — no syllable script"; CHANGELOG.md:111 purge entry, done 2026-12-04
25. ~~Consider whether `website-launch`'s "sales-video expansion" sections reference page anatomy and should link offer-page by name.~~ done — verified 2026-12-06: website-launch/SKILL.md section 3.3 names the offer-page skill as the owner of the sales-page rules for a paid offer
26. ~~Offer-page audit mode: define what evidence output looks like on disk (fix list file? chat only?) — currently chat-only.~~ done — verified 2026-12-06: audit mode files a templated fix list — offer-page/assets/audit-fix-list-template.md exists and offer-page/SKILL.md:125 links it (docs/status/2026-11-29 §a2)
27. ~~Add offer-page to the check-skills `--signal` followup: confirm no throat-clearing survived (passed check 15; advisory pass not re-read).~~ done — verified 2026-12-06: scripts/check-skills.sh --signal on offer-page reads preamble=11 prose=2 filler=0 jargon=0 at 153 lines; the two prose hits are the handoff and the Done-when lines, both load-bearing
28. ~~Sync-html-kit N/A check: offer-page mentions no HTML report — confirm no vendoring expected (it doesn't produce reports — skip is correct; document the decision).~~ done — verified 2026-12-06: the header of scripts/sync-html-kit.sh records offer-page as a non-consumer by design
29. ~~Re-verify FEATURES count claims after any of the above edits (10 refs + 1 asset / 3 refs + 1 asset) — they drift with every file move.~~ done — verified 2026-12-06: FEATURES.md offer-page row says "3 refs + 3 assets"; the tree holds exactly 3 references (cut-list, page-anatomy, voice-and-gates) and 3 assets (counted 2026-12-06)
30. Age the skill: plan the first REAL page build through offer-page (the 🆕→🟢 aging rule requires real work, not probes). **→ routed to TODO_LIST Open items T87 row**

## g) Questions I cannot figure out myself

1. ~~**The live-chat deletion (d)1:** restore that guidance into first-customers,~~ done — verified 2026-12-06: the live-chat guidance was restored 2026-12-04 into the first-customers references (CHANGELOG purge bullet)
   ~~or do you consider it obsolete noise that was fair to cut? I deleted~~
   ~~content I didn't author during a move — your content, your call.~~
2. **Eval investment (f)4-10:** run the full battery now (trigger eval + **→ routed to TODO_LIST Open items T75 row**
   negative probes + two-arm build eval — several subagent sessions of
   spend), or age the skill on real page work first and only fix the
   transcript persistence? I cannot judge your spend appetite.
3. **Scope of offer-page (f)14:** keep it lean and SaaS-agnostic as built, or **→ routed to ROADMAP Open Questions**
   grow a non-SaaS worked example (course/service page) next? That is a
   product-direction call, not a discoverable fact.
