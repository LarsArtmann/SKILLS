# Status — skill consolidation assessment: no directory merge passes on evidence, one owner call, nine verified content-level split brains

**Created:** 2026-12-03 22:21 CET · Crush agent session · backlog basis: this
session's own work (trigger: owner question "Should we consolidate some
skills?")
**Report type:** point-in-time snapshot (goes stale; bring current via
docs-health → ANNOTATE)
**Pinned commit:** `18af819` — HEAD at report time. This session's three edits
ride auto-commit daemon bundle `a32beaa`. A second session (not this one) was
committing to this repo throughout (census-digest interlink pass, html-report-kit
sync: `a8c7819`, `4975b2e`, `fe64f25`, `79fd636`, `9721ce6`), so line numbers in
the skills it touched may have moved since they were read.

## TL;DR

- **No directory merge passes.** 32 pairs were re-assessed across 7 clusters
  (appendix B); none meets the bar. The 2026-09-14 assessment
  (`docs/status/archived/2026-09-14_11-25_skill-merge-assessment.md`) had
  closed its 10 pairs the same way, and its reasoning still holds.
- **Why merges are structurally hard here:** every skill's frontmatter
  description is trigger context and is always in an agent's context. The 38
  descriptions total 28,840 chars (average 759, maximum 1,023) under a 1,024
  cap, so most pairs cannot share one description without dropping triggers.
- **Trigger collisions are self-resolving on the probed model:** 21 requests
  from the collision zones, one fresh `crush run` session each, 21/21 named the
  intended owner first (appendix A).
- **The rot is content-level**, as AGENTS §5.5 predicts: nine places where a
  skill contradicts itself, its reference, or a sibling (§d). Three are
  dangerous when an agent follows the wrong side (gin required and banned;
  "amend, re-tag" in go-release; `erraudit fix --type-aware`).
- **One owner call remains:** `status-report` and `brutal-self-review` are
  already used as one ritual (92 of the fleet's 126 self-review artifacts dated
  2026-10/11 are status reports). Recommendation in (g): keep two directories,
  make the blend an explicit handoff.

## Scope line — verified vs. not

**Verified this session (command → result):**

| Claim                                             | Evidence                                                                                                                                                                                                                                                                 |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Structural gate green at session start            | `bash scripts/check-skills.sh` → exit 0 (38 skills); `--selftest` → exit 0 (3/3); `--triggers` → exit 0                                                                                                                                                                  |
| Prior verdict on record                           | `docs/status/archived/2026-09-14_11-25_skill-merge-assessment.md:15-26`: 10 pairs, every one closed "separation holds"                                                                                                                                                   |
| 32 pairs re-assessed across 7 clusters            | 7 read-only subagents (`zai/glm-5.3-flash`), one per cluster; verdicts in appendix B; every §d finding re-read by this session at the cited line                                                                                                                         |
| Cross-skill coupling                              | name-mention matrix over every skill pair (`rg -w` per pair); strongest pair `first-customers` ↔ `offer-page`: 13 + 8 mentions, all boundary notes, no restated doctrine                                                                                                 |
| Verbatim duplication across skills                | scan for identical lines of ≥ 100 chars in ≥ 2 skills: only vendored `html-report-kit` boilerplate, plus one git-clean line (`full-code-review/SKILL.md:32` ≡ `pareto-planning/SKILL.md:85`)                                                                             |
| Always-on description budget                      | `--triggers` report: 28,840 chars over 38 skills (average 759, max 1,023), about 7.2k tokens                                                                                                                                                                             |
| Routing resolves without merges                   | 21 collision-zone queries, one fresh `crush run --quiet -m zai/glm-5.3-flash` session each → 21/21 first pick = intended owner (appendix A)                                                                                                                              |
| Self-reviews are mostly written as status reports | fleet `find` (depth ≤ 6, excluding `archived/`, `.corpus-pins`, `.bf-*`): self-review artifacts dated 2026-10/11 → 92 under `docs/status/` (38 + 54) vs 34 under `docs/reviews/` (15 + 19); in this repo 10 of 27 unarchived reports carry "self-review" in the filename |
| Three stale lines fixed                           | daemon commit `a32beaa`: AGENTS §5.3, `status-report/SKILL.md` Process step 2, `docs-health/references/health-report-format.md`                                                                                                                                          |
| T106 artifact check reproduced                    | probe D1, D2 → `docs-health`; R3, R5 → `status-report`; `check-skills.sh` check 8 still pins the status-report → docs-health link; the row is already on the 2026-11-29 report's §f19 purge list (first verified 2026-11-23), so it is left to that purge                |

**NOT verified, and why:**

- **Subagent-only leads.** Each cluster report came from a subagent. This
  session re-read only the lines quoted in §d. The leads in appendix C are
  subagent-reported and unchecked unless marked ✓.
- **Routing probe limits.** One model, one run per query, self-reported
  routing: the sessions were told not to use tools, so no skill was actually
  loaded. Three queries (R2, R4, A2) timed out at 150 s and answered on retry
  at 240 s. The ROADMAP question about the mechanism (multi-load versus single
  pick) stays open.
- **The artifact census is filename-based.** A filename does not record which
  skill produced the file, and sibling repo clones (`crm-stage-*`) may be
  counted twice.
- **No eval was run** for the merge candidate. It is a decision, not a shipped
  change.
- **Raw probe output.** Only each session's first three non-empty lines were
  captured (reproduced verbatim in appendix A); Crush stores no transcripts
  locally (`~/.local/share/crush` holds no session files), so nothing else
  exists.
- **Parity stamp.** After the rows landed verbatim (`--land-parity` OK, 20
  lines), `dprint fmt` padded the eight new TODO rows. A whitespace-normalized
  comparison confirmed 8/8 identical, then the stamp was cleared with
  `--clear-stamp`; `docs-gates freshness .` reports FRESH (exit 0) on this
  report.
- **Skills outside the seven clusters** were not re-assessed: `first-customers`
  ↔ `offer-page` (checked by mention matrix and description budget only),
  `design-to-code` ↔ `website-launch`, `html-report-kit` consumers,
  `how-to-write-skills` ↔ the third-party `skill-creator`.

---

## a) FULLY DONE

1. **The question is answered with evidence** (TL;DR): no directory merge
   passes; one pair is an owner call (g); the real work is content-level.
2. **AGENTS §5.3 attribution corrected** (`a32beaa`). The "Use 1 Sub Agent per
   file. ONLY 1 at a time." rule was credited to `brutal-self-review`.
   `git log --all -S'Sub Agent'` shows it only ever lived in the initial
   raw-prompt file `15.md`, `todo-list-builder/SKILL.md`, AGENTS.md and the
   2026-05-03 audit (its item 9 misattributed it). Its real home is
   `docs-health` BUILD (`references/build-guide.md:194`).
3. **`status-report/SKILL.md` Process step 2** still said `.html` while its own
   Output section and decision D.g4 (2026-10-27) say `.md`; all 27 unarchived
   reports are `.md`. Now `.md`, HTML only for dashboard-shaped content.
4. **`docs-health/references/health-report-format.md`** pointed at "AUDIT →
   step 6"; AUDIT has four steps and step 4 is the report. Now step 4.
5. **ROADMAP open question on skill disambiguation** carries the probe
   evidence (b1) and the merge question is recorded as a new open question (g).
6. **Harvest landed.** Rows T166–T173 in `TODO_LIST.md` and two ROADMAP Open
   Questions additions, pre-flighted SAFE (`docs-gates freshness .
   --pre-flight`, 20 candidate lines, no historical item flips), freshness
   check FRESH afterwards. Ledger below.

## b) PARTIALLY DONE

1. **ROADMAP: "How does Crush's skill-selection mechanism actually
   disambiguate?"** Evidence added (21/21 on one model, one run each). The
   mechanism itself is not proven.
2. **Content-level split brains verified but not fixed.** Nine findings in §d
   are rowed as T166–T173.
   They are not fixed here: each needs a doctrine decision (which side is
   right) or touches a skill with an eval harness.

## c) NOT STARTED

1. The merge decision (g).
2. **Placement of project-specific skills** (`collector-extraction`,
   `census-digest`, `gmail-drafts`). Subagent evidence: no AGENTS.md or
   README.md rule says where they belong, `gmail-drafts` serves case-repo
   sessions from any repo, and `ROADMAP.md:127` pulls project-specific skills
   INTO this repo. Not part of this question; recorded so it is not re-derived.
3. **A repeatable split-brain sweep** (e2). This session's scan was manual.

## d) TOTALLY FUCKED UP

Ranked by the damage when an agent follows the wrong side. Every line below
was re-read by this session.

1. **`how-to-golang` requires and bans gin.** `SKILL.md:114` says
   "gorilla/mux → gin" and `references/required-libraries.md:9` requires
   "Gin + Huma (via humagin)". But `references/banned-libraries.md:25-27`
   maps "gorilla/mux" to `net/http.ServeMux` and bans "echo, chi, fiber, gin,
   beego" in favour of "ServeMux + huma/v2". `SKILL.md:106` calls that file
   "the complete list". An agent that opens the reference will rip gin out of
   a required stack. → T166.
2. **`go-release` tells the reader to re-tag.** `references/multi-module.md:247`
   says "Fix it, amend, re-tag, re-push" for a post-push `unknown revision
   000000000000` failure, against `SKILL.md:93` ("never a re-tag") and
   `references/quick-reference.md:33` ("NEVER re-tag"). A moved tag is the
   module-proxy poisoning this skill exists to prevent. → T168.
3. **`go-error-modernization`'s reference teaches a command its own SKILL.md
   calls wrong.** `references/cli-and-flags.md:48,58` run
   `erraudit fix ./... --type-aware [--write]` and `:128` lists `--type-aware`
   for "both" subcommands; `SKILL.md:85,230` say `fix` takes NO `--type-aware`
   (verified there 2026-11-02). → T167.
4. **Nix cluster, two contradictions.** `nix-review/references/best-practices.md:93,99,169,626`
   set `GOPRIVATE = "github.com/larsartmann"` (one casing) while
   `nix-private-go-repos/SKILL.md:143,224` requires both casings or `go mod
   tidy` fails on mixed-case imports. And `buildflow/SKILL.md:116` ("Don't
   hand-fix vendorHash") is the opposite remedy from
   `nix-private-go-repos/SKILL.md:142,193,196` (fakeHash, then paste the hash),
   with zero cross-references between the two skills in either direction. →
   T169.
5. **`library-deep-dive` has two scoring models.** `SKILL.md:127-135` is a
   row-count rubric (bands ≥ 85, 70, 50); `references/research-methodology.md:311-339`
   is a weighted model (40/25/15/10/10; bands 90, 75, 60, 40). One report, two
   possible scores and two band vocabularies. → T170.
6. **The PR body is defined twice and `jj-fork-pr-workflow` never points at
   `github-voice`.** `jj-fork-pr-workflow/SKILL.md:160-164` and
   `references/charmbracelet.md:36` ("problem → fix → evidence") versus
   `github-voice/references/voice-profile.md:196` ("`## Why` + `## What
   changed`"). jj has 0 mentions of github-voice (`rg -w`, verified); github-voice
   never mentions Conventional Commits, which `charmbracelet.md:19,33` requires
   for titles. → T171.
7. **`go-ecosystem-upgrade` mirrors go-release's release gate.**
   `SKILL.md:300-307` ("For a library release (tagging), add:") restates six
   go-release checks. Phase 6 itself is a thin pointer, as `FEATURES.md:73`
   says; the mirror sits in the quick reference and (per the subagent) the
   F-catalog F7/F8/F15/F18. Not wrong today; it is the drift-prone shape. →
   cited on T168; belongs to the ROADMAP "Version-train triangle boundary"
   question.
8. **One-way routing holes** (the bodies point, the descriptions do not).
   `code-quality-scan/SKILL.md:20` prescribes `golangci-lint run ./...` with no
   BuildFlow carve-out; only `buildflow/SKILL.md:128` routes. The
   `architecture-review` description fences full-code-review,
   code-quality-scan and architecture-visualization, not architecture-deepening.
   `library-deep-dive` Phase 6 (`SKILL.md:156-163`) never routes samber/do
   findings to `samber-do-best-practices`. Routing still resolved 21/21, so
   this is hygiene. → T172.
9. **Smaller stale references**, added to existing rows:
   `data-model-review/references/output-guide.md:8` mandates "Dark theme" while
   `data-model-review/SKILL.md:113` assigns editorial-light (→ T173);
   `bdd-testing/references/spec-design.md:73` uses `errors.AsType(&dbErr)`, the
   pointer form, where the API is `errors.AsType[E](err) (E, bool)`
   (`go-error-modernization/SKILL.md:17`) (→ T173, with T113);
   `go-ecosystem-upgrade/references/failure-mode-catalog.md:557` restores a
   patch-level `go` directive against the major.minor-only rule at
   `go-ecosystem-upgrade/SKILL.md:290` (→ T173).

## e) WHAT WE SHOULD IMPROVE

1. **Re-assess when a skill lands next to an existing one, not on a
   calendar.** Eight skill directories first appeared after the 2026-09-14
   assessment (gmail-drafts, first-customers, stack-selection, design-to-code,
   offer-page, architecture-deepening, census-digest, how-to-write-skills;
   `git log --diff-filter=A` per `SKILL.md`) and none got a pair assessment.
   Suggested fix: the new-skill checklist in SESSION-START step 6 asks one
   question, "can the two descriptions tell the same request apart?", tested
   with two fresh-session probes in the appendix-A format. Impact: the
   one-way holes in d8 are exactly what that question catches. Effort S.
2. **Merge assessments are the wrong tool; contradiction sweeps are the right
   one.** Everything useful in this report came from reading pairs for shared
   commands, config values and band tables (d1–d9), none from asking "should
   these merge". Suggested fix: a per-cluster sweep that diffs every shared
   rule across the two skills, run after any SKILL.md correction. Impact: stops
   the "SKILL.md fixed, reference not" class (d3, d5, d9). Effort M.
3. **A corrected SKILL.md should trigger a grep of its references.** d3, d5
   and d9 are all "SKILL.md was corrected on a dated occasion, the reference
   kept the old wording". Suggested fix: add one line to the edit checklist in
   `how-to-write-skills` ("after correcting a dated claim, `rg` the skill's
   references for the superseded wording"). Impact: high, it is the cheapest
   gate in this report. Effort S.

## f) Next tasks

1. Fix the how-to-golang HTTP-stack contradiction: gin is required in
   `SKILL.md` and `required-libraries.md` but banned in
   `banned-libraries.md`; owner states the rule, then the stale side is fixed
   (T166).
2. Fix the go-release never-re-tag contradiction:
   `references/multi-module.md:247` says amend and re-tag against
   `SKILL.md:93` and `quick-reference.md:33`; rewrite the recovery step to the
   new-version rule, and note that go-ecosystem-upgrade mirrors the release
   gate (T168).
3. Align go-error-modernization `references/cli-and-flags.md` with its
   `SKILL.md`: `erraudit fix` takes no `--type-aware` (T167).
4. Fix the nix cluster contradictions: nix-review `best-practices.md`
   single-casing GOPRIVATE versus the two-casing rule in
   nix-private-go-repos, and the buildflow versus nix-private-go-repos
   opposite vendorHash remedies with zero cross-references (T169).
5. Pick one scoring model in library-deep-dive: the SKILL.md row-count rubric
   or the weighted research-methodology model, and add the missing
   samber-do-best-practices route to Phase 6 (T170).
6. Add the jj-fork-pr-workflow → github-voice handoff in Phase 3 and name one
   owner for the PR body skeleton (T171).
7. Add the missing description fences: the BuildFlow carve-out in
   code-quality-scan, architecture-deepening in the architecture-review
   description (T172).
8. Row the stale references that contradict their own SKILL.md: the Dark
   theme line in data-model-review output-guide, the `errors.AsType(&dbErr)`
   signature in bdd-testing spec-design, the patch-level `go` version fix in
   the go-ecosystem-upgrade failure-mode catalog (T173).
9. Add the 21-query routing probe evidence to the ROADMAP disambiguation
   question (ROADMAP Open Questions; done this session).

Not rowed, by choice: the merge decision (a question, so it lives in section g
and in ROADMAP Open Questions, not in this list), verifying the appendix-C
leads (they are pointers, not findings), and re-running the cluster sweep
from e2. The last two are re-derived from this report when T166–T173 close.

## g) Top question

**For `status-report` and `brutal-self-review`, do you want one skill or two
with an explicit handoff?**

What I tried: the 2026-09-14 assessment kept them separate ("state inventory
versus quality critique are different questions"). Since then practice moved:
of the fleet's 126 self-review artifacts dated 2026-10/11, 92 are status
reports carrying "self-review" in the name and 34 are the standalone
`docs/reviews/*.html` that `brutal-self-review` specifies. The probe shows why
both are true: "what did we get wrong this session" loads brutal-self-review
alone (R1), "status of the project" loads status-report alone (R2), and the
blended wrap-up loads status-report with brutal-self-review second (R3).

- **Merge:** 197 SKILL.md lines fits; the descriptions (815 + 529 chars) fit
  the 1,024 cap only after the mutual disambiguation clauses go. It buys one
  canonical retrospective document instead of today's ad-hoc blends. It
  costs: it reverses a recorded decision, it must clear
  `docs/doctrine-eval-protocol.md`, three repo `AGENTS.md` files name
  brutal-self-review, and brutal-self-review's Go-specific sections need a
  home.
- **Two skills, explicit handoff (my recommendation):** status-report gets an
  optional self-critique section that pulls brutal-self-review's twelve
  questions, and brutal-self-review's output contract gains the blended
  default (`.md` under `docs/status/` when a status inventory is in scope).
  This fixes the actual defect, a contract that practice ignores 73% of the
  time, without the migration.

---

## Harvest ledger

| Source (report §item)             | Disposition  | Destination / reason                                          |
| --------------------------------- | ------------ | ------------------------------------------------------------- |
| §f1 gin split brain               | new row      | T166, premise re-checked 2026-12-03 (lines re-read)           |
| §f2 go-release re-tag             | new row      | T168, premise re-checked 2026-12-03                           |
| §f3 erraudit fix flag             | new row      | T167, premise re-checked 2026-12-03                           |
| §f4 nix contradictions            | new row      | T169, premise re-checked 2026-12-03                           |
| §f5 scoring models                | new row      | T170, premise re-checked 2026-12-03                           |
| §f6 jj → github-voice handoff     | new row      | T171, premise re-checked 2026-12-03                           |
| §f7 description fences            | new row      | T172, premise re-checked 2026-12-03                           |
| §f8 three stale references        | new row      | T173, premise re-checked 2026-12-03 (lines re-read)           |
| (g) merge decision                | not a task   | a question: ROADMAP Open Questions (new bullet)               |
| §f9 probe evidence                | done in code | ROADMAP Open Questions bullet extended this session           |
| §f11 appendix-C leads (not rowed) | declined     | unchecked leads are not tasks; re-verify first                |
| §f12 re-run sweep (not rowed)     | declined     | depends on §f1–§f8; re-derive when those close                |
| T106 (2026-11-29 §f19 list)       | done in code | artifact check reproduced; row stays for the T156 purge entry |

## Appendix A — routing probe (2026-12-03, verbatim answers condensed)

Method: the 2026-11-29 trigger-battery format. One fresh
`crush run --quiet -m zai/glm-5.3-flash` session per query, cwd
`/home/lars/projects/SKILLS`, prompt: name the ONE skill you would load first
(line 1), why (line 2), any second skill (line 3); no tools. One run, one
model. R2, R4, A2 timed out at 150 s and passed on retry at 240 s.

| #  | Query                                                                     | First                      | Second                           |
| -- | ------------------------------------------------------------------------- | -------------------------- | -------------------------------- |
| R1 | what did we get wrong this session? be honest                             | brutal-self-review         | none                             |
| R2 | what's the status of the project?                                         | status-report              | none                             |
| R3 | write the session wrap-up: what's done, what's broken, what did we forget | status-report              | brutal-self-review               |
| R4 | are there ghost systems or split brains in this repo?                     | brutal-self-review         | none named                       |
| R5 | what's fucked up right now and what should we prioritize next?            | status-report              | next-queue                       |
| Q1 | find code duplication in this repo                                        | deduplicate-code           | none                             |
| Q2 | run the linters and tell me everything wrong with this codebase           | code-quality-scan          | buildflow (in a covered project) |
| Q3 | audit the identifiers in our codebase, the names are vague                | naming-review              | none named                       |
| A1 | review my architecture                                                    | architecture-review        | none                             |
| A2 | which modules are too shallow and should be refactored?                   | architecture-deepening     | none                             |
| A3 | draw the current architecture and the target architecture as diagrams     | architecture-visualization | diagram-design                   |
| G1 | open a PR upstream to charmbracelet fixing this bug                       | verify-before-filing       | jj-fork-pr-workflow              |
| G2 | file an issue on a library we depend on about this crash                  | verify-before-filing       | github-voice                     |
| G3 | check that this CLI really exists before I document it in the skill       | verify-external-claims     | how-to-write-skills              |
| H1 | should I use errors.As or errors.AsType here?                             | go-error-modernization     | none named                       |
| H3 | write BDD tests for the payment flow                                      | bdd-testing                | none                             |
| H4 | are we using samber/do correctly in this service?                         | samber-do-best-practices   | library-deep-dive                |
| H5 | review our Go stack decisions                                             | stack-selection            | how-to-golang                    |
| D1 | bring the old status reports up to date                                   | docs-health                | none                             |
| D2 | harvest the last status report into the TODO list                         | docs-health                | none                             |
| N1 | redesign our types so invalid states are unrepresentable                  | data-model-review          | naming-review                    |

Reading: 21/21 first picks are the intended owner. Two observations worth
keeping: the blended wrap-up (R3) is the only query that pulls the
status-report / brutal-self-review pair together, and "open a PR upstream"
(G1) routes to verify-before-filing first with jj-fork-pr-workflow second,
so the diagnosis gate outranks the VCS owner on the literal phrase.

### Verbatim answers

First three non-empty lines of each session output, unedited (a pipe inside
an answer would be shown escaped; none occurred).

| #  | Line 1                     | Line 2                                                                                                                                                                                         | Line 3                                                                                                                                                                |
| -- | -------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| R1 | brutal-self-review         | "what did we get wrong this session, be honest" is exactly its trigger — self-critique of recent work and current state, answered honestly.                                                    | none                                                                                                                                                                  |
| R2 | status-report              | Its description directly triggers on "what's the state of the project" and it generates the point-in-time snapshot of what's done, broken, and next.                                           | none                                                                                                                                                                  |
| R3 | status-report              | Its description matches the request's core triggers verbatim ("what's done, what's broken", session status snapshot).                                                                          | brutal-self-review                                                                                                                                                    |
| R4 | brutal-self-review         | Its description explicitly triggers on "ghost systems" and "split brains" as quality-critique terms.                                                                                           | full-code-review                                                                                                                                                      |
| R5 | status-report              | Its description literally fires on "what's fucked up" and "what to prioritize next" — a verbatim trigger match for both halves of the request.                                                 | next-queue                                                                                                                                                            |
| Q1 | deduplicate-code           | Its description explicitly triggers on "find duplication", "duplicates", "copy-paste code", and states it owns duplication as the sole focus (vs code-quality-scan's broad build/lint scan).   | none                                                                                                                                                                  |
| Q2 | code-quality-scan          | Its description triggers directly on "run the linters" + "tell me everything wrong with this codebase" — it runs build, lint, and duplication scans and returns a sorted list of all problems. | buildflow — in a project covered by `.buildflow.yml`, it is the canonical quality-gate runner that orchestrates the actual lint steps code-quality-scan would invoke. |
| Q3 | naming-review              | Its description directly matches: triggers on "audit names", "improve naming", "review naming", and vague-name anti-patterns (vague verbs, lying names).                                       | none                                                                                                                                                                  |
| A1 | architecture-review        | Its description directly matches the exact trigger phrase "review my architecture" and covers assessing structural health (modularity, coupling, cohesion).                                    | none                                                                                                                                                                  |
| A2 | architecture-deepening     | Its trigger list explicitly includes "shallow module" and refactor-candidate requests, and it scans for shallow modules/misplaced seams and ranks candidates to refactor.                      | none                                                                                                                                                                  |
| A3 | architecture-visualization | Its description explicitly triggers on "draw the current and target architecture" — it generates D2 diagrams of how the system IS vs how it SHOULD BE.                                         | diagram-design — as a fallback/companion if the output needs to be rendered as branded HTML/SVG/PNG rather than raw D2.                                               |
| G1 | verify-before-filing       | Its description triggers exactly on "open a PR upstream" and gates the diagnosis before proposing changes to a project you don't own.                                                          | jj-fork-pr-workflow                                                                                                                                                   |
| G2 | verify-before-filing       | It owns the outbound gate for "file an issue on an external project", requiring the crash diagnosis be verified at source level before drafting.                                               | github-voice                                                                                                                                                          |
| G3 | verify-external-claims     | It owns exactly this gate: verifying that an external CLI/library claim is real before encoding it into skill documentation, preventing hallucinated flags or fabricated tools.                | how-to-write-skills                                                                                                                                                   |
| H1 | go-error-modernization     | Its description owns exactly this decision: migrating/deciding between `errors.As` and the generic `errors.AsType[E]`, including keeping `errors.Is` where sentinel matching applies.          | none                                                                                                                                                                  |
| H3 | bdd-testing                | The request explicitly asks for BDD tests, which this skill owns (Ginkgo/Gomega Describe/It specs in Go).                                                                                      | none                                                                                                                                                                  |
| H4 | samber-do-best-practices   | It directly owns auditing samber/do DI usage against its DO-1→DO-6 anti-pattern rules, which is exactly what "using correctly in this service" asks.                                           | library-deep-dive                                                                                                                                                     |
| H5 | stack-selection            | It owns the whole dependency-foundation lifecycle (SELECT → POLICY → WIRE → …) and the STACK.md decision record for selecting or re-aligning a project's stack.                                | how-to-golang (the per-decision Go policy skill stack-selection consults).                                                                                            |
| D1 | docs-health                | Its description explicitly owns "update or annotate old status reports, mark old reports as done, bring old audits up to date" via its ANNOTATE mode.                                          | none                                                                                                                                                                  |
| D2 | docs-health                | Its HARVEST mode explicitly owns pulling items from a status report into TODO_LIST (the canonical "run HARVEST after a status report" rule lives only there).                                  | none                                                                                                                                                                  |
| N1 | data-model-review          | Its description directly triggers on "make impossible states unrepresentable", "review types", "redesign schema", and model shape/invariants — exactly this request.                           | naming-review (as a follow-up for renaming identifiers after the shape redesign)                                                                                      |

## Appendix B — cluster verdicts (32 pairs)

Verdict scale: "merge" evidence is strong, moderate or weak. "content" marks a
pair whose real finding is a contradiction or restated rule, not a merge case.

| Cluster      | Pair                                                | Merge evidence   | One-line reason                                                                              |
| ------------ | --------------------------------------------------- | ---------------- | -------------------------------------------------------------------------------------------- |
| reporting    | status-report ↔ brutal-self-review                  | weak to moderate | blended in practice; routing clean; owner call (g)                                           |
| reporting    | status-report ↔ docs-health                         | weak             | boundary pinned by check 8, exercised by every report                                        |
| reporting    | brutal-self-review ↔ docs-health                    | weak             | one one-way handoff, one shared term                                                         |
| architecture | architecture-review ↔ architecture-deepening        | moderate         | "improve the architecture" collides; description fence one-way; outputs disjoint             |
| architecture | architecture-review ↔ architecture-visualization    | weak             | documented companion pair, two-way disambiguation                                            |
| architecture | architecture-deepening ↔ architecture-visualization | weak             | clean cooperation boundary (candidate-report.md:73)                                          |
| architecture | architecture-deepening ↔ data-model-review          | weak             | one-way route, no shared passage                                                             |
| architecture | data-model-review ↔ naming-review                   | weak             | best-fenced pair (two-way, sequenced)                                                        |
| quality      | code-quality-scan ↔ deduplicate-code                | weak             | two-way disambiguation; content: same art-dupl command, threshold rule only in one           |
| quality      | code-quality-scan ↔ full-code-review                | weak             | tools versus manual reading; shared report block is kit boilerplate                          |
| quality      | code-quality-scan ↔ buildflow                       | moderate         | content: no BuildFlow carve-out in code-quality-scan (d8)                                    |
| quality      | linter-building ↔ code-quality-scan                 | weak             | eval-verified two-way disambiguation                                                         |
| quality      | full-code-review ↔ pareto-planning                  | moderate         | content: full-code-review restates pareto-planning's output spec; delegation already correct |
| quality      | deduplicate-code ↔ full-code-review                 | weak             | one-line handoff                                                                             |
| github       | jj-fork-pr-workflow ↔ verify-before-filing          | weak             | sequenced ownership; merged size 534 lines                                                   |
| github       | jj-fork-pr-workflow ↔ verify-external-claims        | weak             | only a linked template reuse                                                                 |
| github       | jj-fork-pr-workflow ↔ github-voice                  | moderate         | content: PR body defined twice, zero jj → voice pointers (d6)                                |
| github       | verify-before-filing ↔ verify-external-claims       | weak             | deliberate documented pair (AGENTS §5.5)                                                     |
| github       | verify-before-filing ↔ github-voice                 | weak to moderate | WHAT versus HOW sequencing is explicit two-way                                               |
| github       | verify-external-claims ↔ github-voice               | weak             | zero cross-references, overlap only inside one filing session                                |
| go           | how-to-golang ↔ samber-do-best-practices            | weak             | policy versus procedure; content: DI pattern restated                                        |
| go           | how-to-golang ↔ go-error-modernization              | weak             | distinct CLI procedure; description has no headroom (955 of 1,024)                           |
| go           | how-to-golang ↔ bdd-testing                         | moderate         | content: Ginkgo taught in both                                                               |
| go           | how-to-golang ↔ library-deep-dive                   | weak             | disjoint deliverables                                                                        |
| go           | samber-do-best-practices ↔ library-deep-dive        | weak             | content: deep-dive Phase 6 never routes to it                                                |
| nix          | nix-review ↔ nix-private-go-repos                   | moderate         | content: GOPRIVATE casing, go-standard, access-tokens (d4); merged size 541 lines            |
| nix          | buildflow ↔ nix-private-go-repos                    | moderate         | content: opposite vendorHash remedies, zero cross-references (d4)                            |
| lifecycle    | go-release ↔ go-ecosystem-upgrade                   | moderate         | content: release gate mirrored (d7); merged size 820 lines                                   |
| lifecycle    | go-release ↔ go-modularize                          | weak             | deliberate two-way deferral                                                                  |
| lifecycle    | go-ecosystem-upgrade ↔ go-modularize                | weak             | clean one-way deference                                                                      |
| lifecycle    | stack-selection ↔ go-ecosystem-upgrade              | weak             | stage split, one-way disambiguation                                                          |
| lifecycle    | stack-selection ↔ go-release                        | weak             | one chain-table pointer                                                                      |

Not re-assessed: `first-customers` ↔ `offer-page` (13 + 8 boundary mentions,
descriptions 997 + 732 chars, so a shared description cannot fit; the split
is three weeks old and eval-verified), `design-to-code` ↔ `website-launch`,
`html-report-kit` and its 12 consumers (vendored by design, gated by
`sync-html-kit.sh --check`).

### Re-check 2026-12-05 (T184)

Every row of the table above was re-read against the tree at `5935e26`
(2026-12-05). Cross-mentions were counted with `grep -rw` over each skill's
`SKILL.md` and `references/`; "size" is the sum of `wc -l` of the two
`SKILL.md` files at the pinned commit `18af819`; description lengths come from
`bash scripts/check-skills.sh --triggers`. The table above is not edited.

| Pair                                                | Label then         | Re-checked    | Evidence                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| --------------------------------------------------- | ------------------ | ------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| status-report ↔ brutal-self-review                  | weak to moderate   | holds         | Two-way (`status-report/SKILL.md:3,107`; `brutal-self-review/SKILL.md:3,78`); owner call still open at `ROADMAP.md:275`; second probe arm R1-R5 all on owner (`docs/status/routing-probe-2026-12-05/grading.md:19-23`).                                                                                                                                                                                                                                                                                                 |
| status-report ↔ docs-health                         | weak               | holds         | `scripts/check-skills.sh:920-921` pins the `status-report/SKILL.md` → HARVEST link; two-way (`status-report/SKILL.md:44-46,93-102`; `docs-health/SKILL.md:15`, `docs-health/references/harvest-guide.md:11-13`).                                                                                                                                                                                                                                                                                                        |
| brutal-self-review ↔ docs-health                    | weak               | holds         | One-way handoff at `brutal-self-review/SKILL.md:66`; `grep -rw brutal-self-review docs-health/` = 0 hits; shared term "split brains" (`brutal-self-review/SKILL.md:66`, `docs-health/SKILL.md:5`).                                                                                                                                                                                                                                                                                                                      |
| architecture-review ↔ architecture-deepening        | moderate           | label changed | "Description fence one-way" is stale since T172 (2026-12-04): `architecture-review/SKILL.md:3` now names architecture-deepening, `architecture-deepening/SKILL.md:3` named architecture-review already; bodies cross at `architecture-review/SKILL.md:78` and `architecture-deepening/SKILL.md:10,89,103`. Remaining reason: phrase collision plus disjoint outputs.                                                                                                                                                    |
| architecture-review ↔ architecture-visualization    | weak               | holds         | Two-way in description and body (`architecture-review/SKILL.md:3,74`; `architecture-visualization/SKILL.md:3,50`).                                                                                                                                                                                                                                                                                                                                                                                                      |
| architecture-deepening ↔ architecture-visualization | weak               | holds         | `architecture-deepening/references/candidate-report.md:73` still hands graph-shaped diagrams over; route table `architecture-deepening/SKILL.md:90`; back-pointer `architecture-visualization/SKILL.md:55`.                                                                                                                                                                                                                                                                                                             |
| architecture-deepening ↔ data-model-review          | weak               | holds         | One-way (`architecture-deepening/SKILL.md:3,92`); `grep -rw architecture-deepening data-model-review/` = 0 hits.                                                                                                                                                                                                                                                                                                                                                                                                        |
| data-model-review ↔ naming-review                   | weak               | holds         | Two-way and sequenced (`data-model-review/SKILL.md:3,148`; `naming-review/SKILL.md:3,267`: redesign the model first, then name it).                                                                                                                                                                                                                                                                                                                                                                                     |
| code-quality-scan ↔ deduplicate-code                | weak (content)     | holds         | Two-way (`code-quality-scan/SKILL.md:3`; `deduplicate-code/SKILL.md:10`). Content still holds: same command at `code-quality-scan/SKILL.md:22` and `deduplicate-code/SKILL.md:21`, threshold rule only at `deduplicate-code/SKILL.md:24-28`. New residue: `code-quality-scan/references/tool-guidance.md:58` calls `-t` a token count; `art-dupl --help` says statements.                                                                                                                                               |
| code-quality-scan ↔ full-code-review                | weak               | holds         | Two-way descriptions (`code-quality-scan/SKILL.md:3`; `full-code-review/SKILL.md:3`); the shared block is the kit's splice contract (`code-quality-scan/SKILL.md:39-43`, `full-code-review/SKILL.md:57-61`, owner `html-report-kit/references/html-output-guide.md`, "Splice Workflow" section).                                                                                                                                                                                                                        |
| code-quality-scan ↔ buildflow                       | moderate (content) | content fixed | T172 (2026-12-04): BuildFlow carve-out at `code-quality-scan/SKILL.md:19`; back-pointer `buildflow/SKILL.md:128`; cache step aligned at `code-quality-scan/SKILL.md:28-33`.                                                                                                                                                                                                                                                                                                                                             |
| linter-building ↔ code-quality-scan                 | weak               | holds         | Two-way (`linter-building/SKILL.md:16`, `linter-building/references/ecosystem.md:72`; `code-quality-scan/SKILL.md:3`); eval pass at `linter-building/evals/iteration-2/grading.json:19-27` ("Lint my project." does not activate linter-building).                                                                                                                                                                                                                                                                      |
| full-code-review ↔ pareto-planning                  | moderate (content) | content fixed | Fixed 2026-12-05: `full-code-review/SKILL.md:38-42` now says the plan artifact's name, shape and location are specified in pareto-planning (the styled-HTML spec it restated at `18af819` is gone); 0 mentions back.                                                                                                                                                                                                                                                                                                    |
| deduplicate-code ↔ full-code-review                 | weak               | holds         | One-way (`full-code-review/SKILL.md:68-69`); `grep -rw full-code-review deduplicate-code/` = 0 hits.                                                                                                                                                                                                                                                                                                                                                                                                                    |
| jj-fork-pr-workflow ↔ verify-before-filing          | weak               | holds         | One-way sequence (`jj-fork-pr-workflow/SKILL.md:168,316`); `grep -w jj verify-before-filing/SKILL.md` = 0 hits; size 316 + 218 = 534 lines at `18af819`. Note: the 2026-12-05 probe routes G1 to jj first on both models (`docs/status/routing-probe-2026-12-05/grading.md:30`).                                                                                                                                                                                                                                        |
| jj-fork-pr-workflow ↔ verify-external-claims        | weak               | holds         | Template reuse only (`jj-fork-pr-workflow/SKILL.md:281`, handoff `:318`); 0 mentions back.                                                                                                                                                                                                                                                                                                                                                                                                                              |
| jj-fork-pr-workflow ↔ github-voice                  | moderate (content) | content fixed | T171 (2026-12-04): skeleton owner named at `jj-fork-pr-workflow/SKILL.md:160-163` and `jj-fork-pr-workflow/references/charmbracelet.md:36-37`; back-pointer `github-voice/references/voice-profile.md:200-201`, `github-voice/SKILL.md:13,15`.                                                                                                                                                                                                                                                                          |
| verify-before-filing ↔ verify-external-claims       | weak               | holds         | Two-way (`verify-before-filing/SKILL.md:4,182-184`; `verify-external-claims/SKILL.md:4,13`); documented at `AGENTS.md:165`.                                                                                                                                                                                                                                                                                                                                                                                             |
| verify-before-filing ↔ github-voice                 | weak to moderate   | holds         | WHAT/HOW two-way (`verify-before-filing/SKILL.md:4`; `github-voice/SKILL.md:13,58`, `github-voice/references/voice-profile.md:164`).                                                                                                                                                                                                                                                                                                                                                                                    |
| verify-external-claims ↔ github-voice               | weak               | holds         | Zero cross-references (`grep -rw` each direction = 0 hits).                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| how-to-golang ↔ samber-do-best-practices            | weak (content)     | holds         | DI snippet still restated at `how-to-golang/references/key-patterns.md:3-19` (no diff since `18af819`), pointer to the owner at `:21`; same patterns at `samber-do-best-practices/SKILL.md:38-56`; 0 mentions back.                                                                                                                                                                                                                                                                                                     |
| how-to-golang ↔ go-error-modernization              | weak               | holds         | `check-skills.sh --triggers`: how-to-golang description 955 chars, go-error-modernization 739 (1,694 against the 1,024 cap); two-way pointers (`how-to-golang/references/key-patterns.md:40`; `go-error-modernization/SKILL.md:352`).                                                                                                                                                                                                                                                                                   |
| how-to-golang ↔ bdd-testing                         | moderate (content) | content fixed | Fixed 2026-12-05: procedure owner named at `how-to-golang/SKILL.md:90`, `how-to-golang/references/testing-strategy.md:22`, `how-to-golang/references/key-patterns.md:82`; the Ginkgo snippets remain as minimal examples; back-pointer `bdd-testing/SKILL.md:54`.                                                                                                                                                                                                                                                       |
| how-to-golang ↔ library-deep-dive                   | weak               | holds         | Zero cross-mentions either way (`grep -rw`); descriptions share no trigger.                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| samber-do-best-practices ↔ library-deep-dive        | weak (content)     | content fixed | T170 (2026-12-04): `library-deep-dive/SKILL.md:161` routes samber/do to samber-do-best-practices.                                                                                                                                                                                                                                                                                                                                                                                                                       |
| nix-review ↔ nix-private-go-repos                   | moderate (content) | content fixed | T169 (2026-12-04): both casings at `nix-review/references/best-practices.md:93-94,100,170,627`; hand-offs two-way (`nix-review/SKILL.md:271-274`; `nix-private-go-repos/SKILL.md:251`); access-tokens is one rule again (`nix-review/references/common-problems.md:64`; `nix-private-go-repos/references/migration-checklist.md:68`); no go-standard contradiction on re-read (`nix-review/SKILL.md:64,134`; `nix-private-go-repos/references/implementation-guide.md:14-16`); size 294 + 247 = 541 lines at `18af819`. |
| buildflow ↔ nix-private-go-repos                    | moderate (content) | content fixed | T169 (2026-12-04): `buildflow/SKILL.md:116` points uncovered projects to nix-private-go-repos; `nix-private-go-repos/SKILL.md:139` opens with the BuildFlow-covered carve-out.                                                                                                                                                                                                                                                                                                                                          |
| go-release ↔ go-ecosystem-upgrade                   | moderate (content) | holds         | Mirror unchanged: `go-ecosystem-upgrade/SKILL.md` has no diff since `18af819` (gate at `:300-307`, Phase 6 pointer at `:220-222`); go-release names it back at `go-release/SKILL.md:68-69,466`; size 498 + 322 = 820 lines at `18af819`; parked on `ROADMAP.md:378`.                                                                                                                                                                                                                                                    |
| go-release ↔ go-modularize                          | weak               | holds         | Two-way deferral (`go-release/SKILL.md:193` added 2026-12-04, `go-release/references/multi-module.md:331`; `go-modularize/references/real-world-patterns.md:232`).                                                                                                                                                                                                                                                                                                                                                      |
| go-ecosystem-upgrade ↔ go-modularize                | weak               | holds         | One-way (`go-ecosystem-upgrade/references/failure-mode-catalog.md:528`); `grep -rw go-ecosystem-upgrade go-modularize/` = 0 hits.                                                                                                                                                                                                                                                                                                                                                                                       |
| stack-selection ↔ go-ecosystem-upgrade              | weak               | holds         | One-way (`stack-selection/SKILL.md:17` description, `:203` chain table UPGRADE); 0 mentions back.                                                                                                                                                                                                                                                                                                                                                                                                                       |
| stack-selection ↔ go-release                        | weak               | holds         | One pointer (`stack-selection/SKILL.md:204`, chain table RELEASE); 0 mentions back.                                                                                                                                                                                                                                                                                                                                                                                                                                     |

Result: 24 of the 32 labels hold as written, 7 content findings are fixed (T169, T170, T171 and T172 on 2026-12-04; the Ginkgo and pareto-spec restatements on 2026-12-05), 1 label changed and none is unverified. Appendix B carries ten `content:` rows, not nine; the three not fixed (art-dupl threshold rule, DI snippet, release-gate mirror) are small and still true.

Labels I would change now, each `moderate` to `weak` because the finding that carried the rating is resolved and the pair points both ways: architecture-review ↔ architecture-deepening (fence two-way since T172), code-quality-scan ↔ buildflow (carve-out at `code-quality-scan/SKILL.md:19`), full-code-review ↔ pareto-planning (restated spec removed at `full-code-review/SKILL.md:38-42`) and jj-fork-pr-workflow ↔ github-voice (one skeleton owner, T171).

Also `moderate` to `weak`: how-to-golang ↔ bdd-testing (procedure owner named, minimal snippets remain), nix-review ↔ nix-private-go-repos (casing fixed, hand-offs two-way; its descriptions, 556 + 472 = 1,028 chars, sit closest to the 1,024 cap) and buildflow ↔ nix-private-go-repos (vendorHash carve-out both ways).

Left as rated: go-release ↔ go-ecosystem-upgrade (the gate mirror at `go-ecosystem-upgrade/SKILL.md:300-307` is byte-identical since `18af819`) and jj-fork-pr-workflow ↔ verify-before-filing (`weak`, still one-way: `verify-before-filing/SKILL.md` never names jj, and the 2026-12-05 probe sends "open a PR upstream" to jj first, `docs/status/routing-probe-2026-12-05/grading.md:30`). One new residue, not rowed: `code-quality-scan/references/tool-guidance.md:58` calls `-t` a token count where `art-dupl --help` says "minimum number of duplicated statements" (`deduplicate-code/SKILL.md:26` is right).

## Appendix C — unchecked leads (subagent-reported)

None of these was re-read by this session. Treat each as a pointer, not a
finding.

~~- `samber-do-best-practices`: DO-6 rationale "non-deterministic shutdown ordering (issue #219)" (`references/anti-pattern-examples.md:131`) versus "dependency-aware DAG-wave shutdown" (`references/quick-reference.md:37`).~~ done — fixed 2026-12-04: `references/anti-pattern-examples.md:131` now dates the change (ordering was non-deterministic in earlier versions; v2.1.0 shuts dependents down first, probe-dated) and agrees with `references/quick-reference.md:37`

~~- `go-modularize`: worked examples carry patch-floor `go 1.26.4` directives (`references/example.md:86,103,111`; `real-world-patterns.md:484`) against go-ecosystem-upgrade's major.minor-only rule.~~ done — fixed 2026-12-04: all four directives read `go 1.26` (`references/example.md:86,103,111`, `real-world-patterns.md:484`)

~~- `go-release` `SKILL.md:190-192` ("use go.work instead of replace") versus `go-modularize` `SKILL.md:296` (app monorepos need both).~~ done — fixed 2026-12-04: `go-release/SKILL.md:190-193` scopes the rule (a tagged module must not carry `replace`) and names the exception owner, `go-modularize` (its `SKILL.md:296` keeps both)

~~- `go-release` `SKILL.md:461-463` (a checksum mismatch means a moved tag) versus go-ecosystem-upgrade F15 (three causes).~~ done — fixed 2026-12-04: `go-release/SKILL.md:463-466` says three causes and defers to F15 (`go-ecosystem-upgrade/references/failure-mode-catalog.md:441`); same sentence in `references/failure-modes.md:384`

~~- `how-to-golang` teaches Ginkgo twice outside `bdd-testing` (`references/testing-strategy.md:20-42`, `key-patterns.md:80-90`).~~ done — fixed 2026-12-05: `bdd-testing` is named as the procedure owner at `SKILL.md:90`, `references/testing-strategy.md:22` and `references/key-patterns.md:82`; both snippets stay, scoped as minimal examples

~~- `full-code-review` `SKILL.md:38-39` restates pareto-planning's output spec; filename placeholders already differ (`SKILL.md:64` in each).~~ done — fixed 2026-12-05: `SKILL.md:38-42` delegates and says the plan artifact's name, shape and location live in pareto-planning; the placeholders differ (`SKILL.md:51` vs `pareto-planning/SKILL.md:64`)

~~- `github-voice` `references/voice-profile.md:147,160-161` mandates file:line cites while `verify-before-filing` `SKILL.md:135-142` warns they go stale.~~ done — fixed 2026-12-05: `references/voice-profile.md:146,159-162` re-derives line numbers at the commit filed from (hash pinned or lines quoted verbatim) and names `verify-before-filing` (`SKILL.md:137-140`) as the owner of the freshness rule

~~- `nix-private-go-repos` `references/migration-checklist.md:69-70` offers CI options its `ci-auth.md:60-61` labels legacy; `FEATURES.md:135` and `docs/external-dependencies.md:19` still say go-nix-helpers is `git+ssh`.~~ done — fixed 2026-12-05: `references/migration-checklist.md:68` gives the PAT + `access-tokens` rule and labels deploy keys legacy, as `ci-auth.md:60-61` does; `FEATURES.md:135,141` and `docs/external-dependencies.md:19` say public, fetched with `github:`

~~- `data-model-review` Step 7 (`SKILL.md:154-162`) is the only skill in its cluster that auto-stages and commits.~~ done — fixed 2026-12-05: `SKILL.md:156` defers to the repo's commit policy, as do full-code-review (`SKILL.md:31-35`), pareto-planning (`SKILL.md:85-86`), library-deep-dive (`SKILL.md:169`) and go-modularize (`SKILL.md:383-391`)

~~- `naming-review` `references/common-naming-problems.md:316` contains stray non-English text.~~ done — fixed 2026-12-05: `references/common-naming-problems.md:316` reads "garbage bins"; no CJK or Latin-ext letters remain in the file

~~- ✓ `allowed-tools` frontmatter is inconsistent across skills: linter-building lists `bash view grep`; pareto-planning, architecture-visualization and go-modularize list `d2` only (`rg '^allowed-tools:'`, verified).~~ done — fixed 2026-12-05: the built-in tool names are gone from every `allowed-tools` line; the 10 real lines list external executables only (`d2`, `go`, `gh`, `goreleaser gh`, `jj gh`, two `mcp_*` names), the rule at `how-to-write-skills/SKILL.md:69`

~~- ✓ `architecture-deepening` honours `ARCH_REVIEW_OUT` (`SKILL.md:49`), a variable `architecture-review` never mentions (`rg`, verified).~~ done — fixed 2026-12-05: the `ARCH_REVIEW_OUT` alias is removed; `SKILL.md:50` names `ARCH_DEEPENING_OUT` only (`grep -rn ARCH_REVIEW_OUT architecture-deepening/` returns nothing; `FEATURES.md:34` records the removal)

~~- `code-quality-scan` `SKILL.md:29` versus `buildflow` `references/failure-triage.md:33-38` on whether a tool upgrade can survive the result cache.~~ done — fixed 2026-12-05: `SKILL.md:28-33` and `buildflow/references/failure-triage.md:33` now agree that a tool upgrade invalidates the result cache (binary name, path, size and mtime are in the key)

---

## Corrections (appended 2026-12-03 by the session's self-review; the text above is untouched)

| # | Where above                                                 | Correction                                                                                                                                                                                                                                                                                                                           |
| - | ----------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1 | Scope line, NOT verified                                    | A skipped gate was not named: the full docs-gates battery (`docs-gates run .`) was not run; only the freshness sub-gate (`docs-gates freshness .`, exit 0).                                                                                                                                                                          |
| 2 | Scope line, NOT verified, "Raw probe output"                | "Crush stores no transcripts locally" is an overclaim. Verified only: `~/.local/share/crush` holds no `*.jsonl` and no `sessions/` directory. Other data locations were not checked.                                                                                                                                                 |
| 3 | Title and TL;DR, "nine verified content-level split brains" | Overcounts. §d1 to §d6 and §d9 are contradictions or double definitions (seven); §d7 is a mirror that is correct today and §d8 is one-way description fencing (two weak spots).                                                                                                                                                      |
| 4 | Scope line and (g), "92 ... vs 34"                          | The count is right but concentrated: 36 of the 92 blended artifacts come from one repo (SystemNix); without it 56 of 90 (62%). By repo breadth the split is even: 30 repos have a blended artifact, 27 have a standalone review. The conclusion (the blend is the majority path) stands; the raw ratio overstated how uniform it is. |
| 5 | Appendix A, "21/21"                                         | The probe was self-graded: this session wrote the queries, the expected owner per query and the pass verdict. One model, not the working model; no independent grader.                                                                                                                                                               |
| 6 | Scope line, "Parity stamp"                                  | The root cause was order of operations, not the gate: `dprint fmt` ran after landing. Formatting the candidate rows before the pre-flight keeps `--land-parity` green without `--clear-stamp`.                                                                                                                                       |
