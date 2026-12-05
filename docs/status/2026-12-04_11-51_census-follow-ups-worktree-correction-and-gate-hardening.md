# Status — census-digest follow-ups: the worktree correction, five gate hardenings, and one eval that did not finish

**Created:** 2026-12-04 11:52 CET · Crush agent session · backlog basis: the
§f rows of `2026-12-04_01-27_census-digest-integration-session-status.md`
(rows `T174`–`T193`), executed on the owner's "break this down, execute and
verify one step at a time, repeat until done", then this status request
**Report type:** point-in-time snapshot (goes stale; bring current via
docs-health → ANNOTATE)
**Pinned commit:** `8e6ddab` — HEAD at report time (working tree clean). This
session made no git commits of its own; every edit rides auto-commit daemon
bundles, mixed with two parallel sessions' hunks per AGENTS §5.12.
**Relation to the earlier file:** this continues the 01-27 report. It does not
repeat that report's content; it records what executing its rows did and what
that execution uncovered.

## TL;DR

- **The fleet numbers I handed to other skills yesterday were inflated, and
  the "duplicates are back" finding was wrong.** A fleet path is not a
  repository: `crm` plus six sibling directories are seven git worktrees of
  one repository. Six of the seven md5 groups were worktree copies; only the
  scaffold group spans repositories (13 copies in 10). `census.sh` now
  resolves every file to its repository and reports `repos`; `projects`
  stays for comparability. 239 "projects" are 232 repositories.
- **`census.sh` grew from four passes to a re-measure tool** (repository
  attribution, labelled duplicates, `--cross-repo`, `--since`, `history`,
  `evidence`; selftest 12 → 26 checks), with three dated evidence files
  under `census-digest/evals/`.
- **T176 is answered with dates, not by eye:** of 28 repositories carrying an
  anti-language header, 5 had it before the census (the baseline count was
  right), 19 added it on 2026-11-22, one on the census day, three were
  created with it afterwards.
- **T175 is closed NOT-DO** (the "five pairs" are worktrees; nothing to
  delete). **T174 is re-scoped**: the scaffold copies are May–June 2026
  boilerplate in nested modules, templates, an example module, a test
  fixture and two plain projects — not one bulk-fill job.
- **Five gate hardenings landed:** README inventory rows are gated in both
  directions (check 14), `--triggers` ends with an island advisory, the
  `annotate.go` row writer has an escaped-pipe fixture (46 → 56 assertions),
  AGENTS.md is under its budget (51,891 B), and `SESSION-START.md` has an
  ordered closing checklist.
- **Buildflow's documented green was stale.** A run now exits 69 from 4
  `file-size-check` and 3 `docs-gates` error findings only; the 4
  `binary-check` hits on the deliberately vendored dprint plugins are
  suppressed with their reason in `.binary-checker.json`; AGENTS §5.11 says
  so.
- **Not done, and it is the one proof still missing:** T179. Two eval
  attempts (six sessions, 105 minutes of arm time) produced no report
  artifact — the first ran into web search in a non-interactive session, the
  second into the provider's concurrency limit. The transcripts do show the
  handoff followed in 3 of 3 sessions, each quoting a `terms` row with its
  date.
- **Gates at 11:48–11:50:** `check-skills.sh` 0, `--selftest` 5/5,
  `check-shell.sh` 0, shfmt clean, `census.sh selftest` 26/26, annotate
  harness 56 assertions, `sync-html-kit.sh --check` 0 after one re-sync,
  `link-skills-to-agents.sh --check` 0, buildflow exit 69 (pinned findings
  only), docs-gates 7 PASS / 3 FAIL (older than this session).

## Scope line — verified vs. not

**Verified this session (command → result):**

| Claim                                | Evidence                                                                                                                                                                                                                                                                       |
| ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Five "duplicate pairs" are worktrees | `git -C <dir> rev-parse --path-format=absolute --git-common-dir` for each member → one `.git` per group; printed in `census-digest/evals/duplicates-delta-2026-12-04.txt`                                                                                                      |
| Repository attribution works         | `census.sh stats` → `files=254 projects=239 repos=232` (11:48; 231 at 04:39 — the fleet is live)                                                                                                                                                                               |
| Script self-test                     | `bash census-digest/scripts/census.sh selftest` → `PASS 26, FAIL 0` (11:48)                                                                                                                                                                                                    |
| Script lint                          | `shfmt -l -d` over every tracked `.sh` → no diff; `shellcheck -s bash` on the three edited scripts → clean                                                                                                                                                                     |
| Anti-language delta                  | `census.sh history` → 28 rows dated; counts derived by awk in `census-digest/evals/anti-language-delta-2026-12-04.txt`                                                                                                                                                         |
| Duplicate delta                      | `census.sh duplicates --since <2026-11-21 capture>` → 7 new groups, 5 gone; 6 of the 7 are `(same repository, …)`                                                                                                                                                              |
| Structural gate                      | `bash scripts/check-skills.sh` → exit 0 (38 skills); `--selftest` → 5/5; `--triggers` → 0 WEAK, 0 NEAR-MISS, 0 islands, 1 unreachable (`gmail-drafts`)                                                                                                                         |
| README gate fires                    | `--selftest` step 5/5: the `readme-drift` fixture tree yields exactly the missing-row and residue-row FAILs                                                                                                                                                                    |
| Island advisory fires                | `--selftest` step 4/5: the `islands` tree prints `ISLAND lone-isle`, `UNREACHABLE caller`, nothing for `sink` or `deep-sink` (named from a reference file)                                                                                                                     |
| Escaped-pipe fixture discriminates   | the old `strings.Split(m[4], "\|")` reintroduced in a scratch copy moved the verdict to ``probe `a\ **→ T176** \|b` today``; the fixed binary keeps the span                                                                                                                   |
| Annotate tooling                     | `go vet` 0; `gofmt -l` empty; `self-test` all passed; `annotate-status-items_test.sh` → 56 assertions                                                                                                                                                                          |
| AGENTS.md size                       | `wc -c` → 51,891 (budget 52,000; 52,298 at 03:12, 52,643 at the previous report)                                                                                                                                                                                               |
| HARVEST selection rule unchanged     | `git diff 6bde08c -- docs-health/SKILL.md` → only the "Which mode?" routing row added                                                                                                                                                                                          |
| Buildflow state                      | `BUILDFLOW_NO_RESULT_CACHE=1 buildflow` → exit 69; 191 steps success, 0 failed; error findings `file-size-check (4), docs-gates (3)`                                                                                                                                           |
| binary-check suppression             | `buildflow -s binary-check` → exit 0 after `.binary-checker.json`                                                                                                                                                                                                              |
| Kit vendoring                        | `sync-html-kit.sh --check` → exit 1 at 11:48 (9 consumers drifted after a canonical change at 06:14, commit `194994d`); re-sync → exit 0                                                                                                                                       |
| Links                                | `link-skills-to-agents.sh --check` → 0; `--selftest` → 8/8                                                                                                                                                                                                                     |
| docs-gates battery                   | `nix run github:Artmann-Technologies/docs-gates -- run .` → exit 1: 7 PASS, 3 FAIL (`audit-all` 83 unharvested open items over 132 replayed reports, `routing` 1 unrouted row, `cadence` ARCHIVE-OVERDUE 31 reports, oldest 31 days); the 01-27 report: 0 unharvested §f items |
| Eval attempts                        | six arm dirs with `meta.json` (`exit_code: 124` each) under `naming-review/evals/census-handoff-2026-12-04/`                                                                                                                                                                   |
| Provider cause of attempt 2          | Crush log 09:22:27: "zai is at its concurrency limit: ai-meter held this call for 270s without a slot (103 calls still waiting)", HTTP 429; a trivial `crush run` at 09:41 timed out at 170 s                                                                                  |

**NOT verified, and why:**

- **T179's written report.** No eval arm finished, so no `NAMING_REVIEW.md`
  exists, no assertion was graded, and no independent grader ran.
- **"The 19 sections were the writing wave."** The dates are from git; naming
  the cause "writing wave" is an inference from the previous census record.
  I read one of those commits' subject (`accounting-pitch-deck`, 2026-11-21:
  "replace bare-template DOMAIN_LANGUAGE stub with honest grounded glossary"),
  not all 19.
- **Cross-repo facts were read, not changed or tested:** `project-meta`'s
  `cmd/meta/cmd_dupdocs.go` (it reports second checkouts as a duplicate class),
  `go-structure-linter`'s `internal/rules/templates/domain_language.md.tmpl`.
- **AGENTS.md is not dprint-stable** (pre-existing): `dprint check` exits 20
  on two table-row padding diffs I did not touch (lines 63 and 432), and
  `dprint fmt` reports "formatting not stable" and writes nothing.
- **Parallel sessions' work was not reviewed.** `projects-management-automation`
  carried another session's uncommitted `pma-daemon/buildgate.go` changes
  when I looked; I touched nothing there.
- **No eval, probe or `crush run` was started after 09:41**, so the provider
  queue may have cleared since; I did not check.

## a) FULLY DONE

1. **`census.sh` resolves repositories** — every pass maps a file to its git
   common dir (a directory outside git is its own repository); `stats` and
   `terms` report `repos` beside `projects`; `duplicates` labels each group
   `(same repository, K checkouts)` or `(R repositories)`; `--cross-repo`
   keeps only the second kind. Evidence: selftest 26/26 (the fixture now
   holds a git repository with a detached worktree); live output above.
2. **`census.sh duplicates --since FILE`** (T182) — prints only groups absent
   from a prior capture and says on stderr how many of its groups are gone;
   groups are matched by member paths, so the 2026-11-21 capture's old line
   format still reads.
3. **`census.sh history TERM`** — per repository, the author date of the
   first commit whose glossary matched (oldest first, one walk per
   repository). This is what answers T176.
4. **`census.sh evidence [TERM...]`** — the whole re-measure as one dated
   transcript with a paste-able reproduce line; `census-digest/evals/remeasure-2026-12-04.txt`
   is the first. The 2026-12-03 capture took three ad-hoc commands and two
   regenerations.
5. **Three evidence files** under `census-digest/evals/`: the re-measure,
   `anti-language-delta-2026-12-04.txt` (T176), `duplicates-delta-2026-12-04.txt`
   (T175, T174). Each block is the verbatim output of the command in its
   header.
6. **`census-digest/SKILL.md` rewritten around the new passes** — "cite
   `repos`, not `projects`" up front, Phase 1 step 3 (`--since`), Phase 3
   step 3 (`history`), standing numbers corrected and the 2026-12-03 reading
   withdrawn. `naming-review` (Domain Alignment) and `architecture-deepening`
   (§0) now quote `files=` and `repos=` and use `duplicates --cross-repo`.
   `docs/skill-forks.md` has a "2026-12-04 correction" section; the FEATURES
   row is updated.
7. **T176 closed** — 5 repositories carried an anti-language-class header
   before the census, which is the baseline's count, so the baseline pattern
   was not narrower; the delta is sections added on 2026-11-22 (19) plus
   glossaries created with the section (4).
8. **T175 closed NOT-DO** and **T174 re-scoped** with the classification:
   6 nested-module glossaries, 2 template sub-projects, 1 example module,
   1 test-fixture project, 2 plain projects (`complaints-mcp`,
   `games/KeyCountdown`, both untouched since 2026-05-18), 1 worktree copy;
   no copy carries the template-version marker the generator stamps since
   2026-11-21.
9. **T191** — an escaped-pipe row goes through `rows --dry-run`, `rows` with
   a routed verdict and `rows` with a strike; `check-rows` is asserted on
   both sides. Harness 46 → 56 assertions.
10. **T178** — check 14 requires a `**<skill>**` row in `README.md` for every
    skill and fails on a row with no skill directory; fixture trees `pass`,
    `fail`, `readme-drift`; selftest 3 → 5 legs.
11. **T180** — `--triggers` ends with the island advisory (word match over
    every `.md` an agent can load from a skill; vendored kits and evals
    excluded); fixture tree `islands`. Result on this repo: no island;
    `bdd-testing`, `nix-review` and `gmail-drafts` were named by no skill.
12. **Handoffs for the two real seams** — `how-to-golang` → `bdd-testing`;
    `nix-review` ↔ `nix-private-go-repos`; `nix-review` ↔ `buildflow` — five
    new entries in the handoff guard. Only `gmail-drafts` remains
    unreachable (an InboxClean-specific procedure; recorded in AGENTS §5.5).
13. **T177** — AGENTS.md at 51,891 B: the 2026-09-14 assessment paragraph,
    the first-customers history and the github-voice corpus detail became
    pointers; the stack-selection maintenance and traps moved to
    `docs/skill-forks.md`.
14. **T190** — buildflow run twice; `.binary-checker.json` suppresses BC001
    on `.dprint-plugins/*.wasm` with the T132 reason; AGENTS §5.11 names the
    pinned findings.
15. **T192, plus T187 and T189** (the other session's rows, same file) —
    `SESSION-START.md` step 5 runs the docs-gates battery and the island
    advisory, step 6 asks the pairing question, and the closing list is an
    ordered E1–E5: gates, fix-or-row, write the report once, harvest and
    annotate it, leave the tree clean.
16. **`how-to-write-skills/SKILL.md` gained "Wiring a New Skill Into This
    Repo"** — step 6 of `SESSION-START.md` pointed at a checklist that did
    not exist in that file.
17. **T193, documentation half** — AGENTS §5.10 rule 3 now says the
    `~/.config/crush/skills/` layer is unmanaged history and is not to be
    extended. No link was added (AGENTS §5.10 rule 1 forbids edits there).
18. **Question 3 of the previous report resolved by narrowing** — the
    HARVEST step-1 clause is gone; the producer side (`census-digest`
    Phase 4) names the report, which is where Pattern 8 puts a handoff.
19. **Eval scaffold for T179** — `naming-review/evals/census-handoff-2026-12-04/`
    with fixture, prompt, six assertions, a README, and the six timed-out
    arm directories kept as the record.
20. **Kit re-vendor** after another session's canonical change at 06:14.

## b) PARTIALLY DONE

1. **T179 — handoff shown, report missing.** 3 of 3 attempt-1 transcripts
   ran `terms` through the naming-review skill and quoted the row with its
   date; no arm reached `NAMING_REVIEW.md`. _Open: one sequential arm plus a
   cross-model arm, then an independent grader. Blocker: provider
   concurrency at the time. Effort S once a slot is free._
2. **Island advisory coverage.** One skill stays unreachable by design. _No
   open work._
3. **AGENTS.md budget.** Under it by 109 bytes; the file is dprint-unstable
   and cannot take another entry without a cut. _Open: row 9 in (f). Effort
   S._
4. **docs-gates battery.** 7 of 10 gates pass; the three red legs are older
   than this session and now decide buildflow's exit too. _Open: existing
   `T157`. Effort L._
5. **Fleet stubs (T174) and `meta dupdocs` (T181).** Both re-scoped with
   evidence, neither started; both need a decision or a cross-repo change.
   _Open: rows 2 and 3 in (f) and questions 1 and 2._
6. **Corpus depth (previous question 2b).** The default stays at depth 4;
   `evidence` now prints the any-depth line beside it (263 files against
   254), so the blind spot is in every capture. _The default itself is still
   the owner's call._

## c) NOT STARTED

- T174's two plain-project glossaries and the policy for the other nine
  copies; T181's change to `meta dupdocs`; the generator fix in
  `go-structure-linter` (row 4 in (f)).
- `T157`, the archive campaign (31 unarchived reports).
- Rows `T183`–`T186` and `T188` of the parallel session: untouched.
- The previous report's question 1 (fleet usage as evidence or as a failing
  finding): untouched; no doctrine was changed.
- `T69` looks complete to me (AGENTS §5.11 records the triage it asks for,
  including the new `binary-check` entry), but it is not my row and I did
  not close it.

Nothing here was started and abandoned except the eval arms, which are in
(d).

## d) TOTALLY FUCKED UP

Most expensive first. None lost data.

1. **I shipped a wrong fleet finding and inflated numbers.** Two reports and
   the skill text said "duplicates are back: 6 groups / 22 paths, plus five
   pairs", and every `terms` row told other skills to cite a `projects`
   count that treats each worktree as a project (the anti-language header is
   in 35 files but 28 repositories). Root cause: I defined the unit as a
   top-level directory and never looked at what the sibling directories
   were. Fixed in the script and withdrawn in the skill, `docs/skill-forks.md`
   and here. The earlier reports stay as written; they are point-in-time.
2. **Two eval attempts, six sessions, 105 minutes of arm time, no artifact.**
   Attempt 1 (three arms, cap 1200 s): the sessions reached the census, then
   went on to verify "ecosystem precedents" through web search, which blocks
   in a non-interactive run. Attempt 2 (three arms, cap 900 s, prompt amended
   to forbid web, fetch and questions): one byte of output each. The Crush
   log names the cause: the provider was at its concurrency limit with 103
   calls waiting. My three concurrent arms were part of that queue, and my
   own turns slowed to three or four minutes per tool call between 09:20 and
   09:50. Mitigation: arms one at a time, and row 5 in (f).
3. **I corrupted `scripts/check-skills.sh` with a misused `sed` range
   trick** (a `r` command inside a line range appends its file once per
   line): 35 copies of the island block. Caught by the line count in the
   same command, rebuilt with `awk`, and no commit carries more than one
   copy (checked with `git show` on the eight commits that touch the file).
4. **I left a doctrine question open that I could have avoided.** The
   previous phase added a clause to HARVEST's selection rule and asked
   whether it was doctrine. By the protocol's own scope line it was (it
   changes which sources HARVEST selects). It is now reverted; the
   behavior it wanted was already on the producer's side.
5. **I wrote "decided for the record" into AGENTS.md for an owner-call
   row.** T193 offered two options; a session cannot take the first
   (adding links under `~/.config/crush/skills/` breaks AGENTS §5.10 rule
   1), so I documented the second. That is the true state of the machine,
   but the word "decided" is yours to keep or strike.
6. **I let two living docs sit unformatted all session** (`FEATURES.md`,
   `docs/skill-forks.md`) and formatted them at the end; and I never found a
   way to make AGENTS.md dprint-stable.
7. **The buildflow pin in AGENTS §5.11 had been stale for days** (two new
   error classes) and I had reported "BuildFlow was not run" without running
   it. It is run now.

## e) WHAT WE SHOULD IMPROVE

1. **Gate the kit vendoring.** Vendored copies drifted twice in two days
   because another session edited the canonical kit without a re-sync, and
   only a hand-run `--check` sees it. Make it a structural check (row 7).
2. **Fail fast in the eval harness.** `scripts/run-eval.sh` burns its whole
   arm timeout when the provider returns 429; a 60-second probe before the
   first arm would have saved 45 minutes (row 5).
3. **Stop non-interactive reviews at local evidence.** `naming-review` sends
   sessions to Sourcegraph and web search for precedents; in `crush run`
   that hangs (row 6).
4. **Count repositories, not directories, everywhere.** `meta dupdocs` has
   the same blind spot my script had (row 2).
5. **Fix stubs at the generator.** A scaffold whose project name renders as
   `.` is a generator defect, not a documentation task (row 4).
6. **Keep AGENTS.md small by moving history, not rules** — the three
   compressions this session each kept the rule and moved the story; do the
   same for the offer-page and design-to-code paragraphs before the next
   addition (row 9).
7. **One report per session, written last, then harvested from** — now the
   closing checklist; this report is the first written under it.

## f) Up to 50 things we should get done next

Impact: Critical / High / Medium / Low. Effort: S (<30 min) / M (30 min–2 h) /
L (>2 h). Nine rows; four extend existing rows.

| # | Task                                                                                                                                                                                                                                                                                                             | Impact | Effort | Category      |
| - | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ | ------ | ------------- |
| 1 | Finish T179: run `naming-review/evals/census-handoff-2026-12-04` one arm at a time (default model, then `--model zai/glm-5.3-flash`) when the provider has slots, grade with an independent session, fill `grading.json` and the README **→ T179**                                                               | High   | S      | Test          |
| 2 | (repo: project-meta) Make `meta dupdocs` repository-aware the way `census.sh` is: resolve each directory to its git common dir, label a group that lives in one repository as checkouts, fail `--ci` only on cross-repository groups; then the overview tile is right without a second command (T181) **→ T181** | Medium | M      | Fleet tooling |
| 3 | (repo: projects) Scaffold glossaries (T174): decide the policy for the nine nested-module, template, example and test-fixture copies, then write real glossaries for the two plain projects `complaints-mcp` and `games/KeyCountdown`; verify with the scaffold-marker probe **→ T174**                          | Medium | M      | Fleet docs    |
| 4 | (repo: go-structure-linter) The scaffold template renders its project name as `.` when the fixer runs inside a sub-module; render the module or repository name, and offer an explicit "no domain vocabulary" scaffold for template, example and fixture modules **→ T194**                                      | Medium | M      | Tooling       |
| 5 | `scripts/run-eval.sh`: probe the provider before the first arm (a 60 s `crush run` that must answer; exit 2 when it does not) and append the non-interactive constraint (no web search, no fetch, no questions) to prompts in doctrine-eval mode **→ T195**                                                      | Medium | S      | Tooling       |
| 6 | `naming-review/SKILL.md`: mark the ecosystem-precedent step (Sourcegraph, web search) as optional and interactive-only, so a non-interactive review ends on local and fleet evidence **→ T196**                                                                                                                  | Low    | S      | Skill         |
| 7 | Make kit drift a structural failure: `check-skills.sh` runs `scripts/sync-html-kit.sh --check`, so a canonical kit edit without a re-vendor fails the plain gate **→ T197**                                                                                                                                      | Medium | S      | Tooling       |
| 8 | Archive campaign (existing T157): `audit-all` 83 unharvested items, `routing` 1 unrouted row, `cadence` 31 reports — it is now the only reason buildflow's exit 69 carries more than the four file-size findings **→ T157**                                                                                      | High   | L      | Documentation |
| 9 | AGENTS.md headroom: move the offer-page and design-to-code history (about 600 bytes) to `docs/skill-forks.md` before the next graph entry; the file is 109 bytes under its budget **→ T198**                                                                                                                     | Low    | S      | Documentation |

## g) Questions I cannot answer myself

1. **Scaffold policy (T174).** Nine of the thirteen identical scaffold copies
   sit in nested modules, template sub-projects, an example module and a
   test-fixture project. Should each get an explicit "no domain vocabulary"
   line (which stops the stub probe and the docs-gates stub gate from
   counting it), or should they stay as they are? And do you want
   `complaints-mcp` and `games/KeyCountdown` filled by a session? Why I
   cannot decide it: it is content policy across ten repositories, and an
   invented glossary would be wrong in a template and in a test fixture.
2. **Cross-repo changes on a generic "continue".** May a session edit
   `project-meta` (row 2) and `go-structure-linter` (row 4) and start their
   release trains, or do you want to green-light each repository first? Why
   I cannot decide it: both are fleet-wide tools, a fix reaches the fleet
   only after a tag, and I held both back.
3. **Fleet usage: evidence or failing finding?** Unchanged from the previous
   report. The transcripts show sessions treat the census row as evidence
   and still spend time on ecosystem verification. Promoting it to a failing
   finding in `naming-review` and `data-model-review` is a doctrine change
   (I would run the protocol first). Why I cannot decide it: it changes
   review verdicts in every repository.

## Self-review — the three questions at the top of this request

**What did you forget?** That a fleet path is not a repository — I counted
directories for two reports before looking at one. That a non-interactive
session must be told to stay offline. That three concurrent eval arms are
three entries in a queue everyone on this machine shares. That the
`SESSION-START.md` pointer to a "new-skill wiring checklist" pointed at
nothing. That `dprint fmt` and the land-parity check do not compose, and
then, that leaving two living docs unformatted all session is not a fix
either. That buildflow had two error classes I had never seen because I had
never run it.

**What could you have done better?** Checked what the sibling directories
were before writing "duplicates are back". Run one eval arm before three.
Read the provider's state before spending an hour of other sessions' queue.
Used `awk` for a range replacement instead of a `sed` trick I had only ever
used on a single line. Asked the T193 question as a statement of fact
instead of writing "decided".

**What could you still improve?** Everything in (e): the kit gate, the
eval-harness probe, the offline rule for non-interactive reviews, a
repository-aware `meta dupdocs`, the generator fix, and the archive campaign
that stands between this repo and a four-finding buildflow.

## Harvest ledger

`docs-health` HARVEST, run on this file in the same session. Every premise
was re-checked against this session's command output.

<!-- check-rows:ledger -->

| Source (report §item)        | Disposition          | Destination / reason                                                                                                       |
| ---------------------------- | -------------------- | -------------------------------------------------------------------------------------------------------------------------- |
| §f1 finish T179              | existing row         | `T179`, re-scoped to the missing report artifact; premise re-checked 2026-12-04 (six arms, all exit 124)                   |
| §f2 meta dupdocs             | existing row         | `T181`, re-scoped to project-meta and to the repository attribution; premise re-checked 2026-12-04 (`cmd_dupdocs.go` read) |
| §f3 scaffold glossaries      | existing row         | `T174`, re-scoped by class; premise re-checked 2026-12-04 (`duplicates-delta-2026-12-04.txt`)                              |
| §f4 scaffold generator       | new row              | `T194`; premise re-checked 2026-12-04 (template read, `{{.ProjectName}}` is `.` in sub-modules)                            |
| §f5 eval-harness probe       | new row              | `T195`; premise re-checked 2026-12-04 (Crush log 09:22:27, six arms at exit 124)                                           |
| §f6 offline rule for reviews | new row              | `T196`; premise re-checked 2026-12-04 (attempt-1 transcript, run 1)                                                        |
| §f7 kit drift gate           | new row              | `T197`; premise re-checked 2026-12-04 (`--check` exit 1 at 11:48)                                                          |
| §f8 archive campaign         | existing row         | `T157`; premise re-checked 2026-12-04 (docs-gates `run .` at 11:49)                                                        |
| §f9 AGENTS.md headroom       | new row              | `T198`; premise re-checked 2026-12-04 (`wc -c` → 51,891)                                                                   |
| §g1–§g3                      | question, not a task | put to the owner in the session's final message; not rowed                                                                 |
| §e1–§e7                      | merged               | e1 → `T197`, e2 → `T195`, e3 → `T196`, e4 → `T181`, e5 → `T194`, e6 → `T198`, e7 is `SESSION-START.md` E3–E4               |

Pre-flight and landing: `docs-gates freshness . --pre-flight` on the eight
candidate lines (three rewritten rows, five new) → UNSAFE on the first
wording (`class`, `file`, and `fold` inside the word "scaffold" would have
flipped one 2026-09-13 item to DRIFT), SAFE on the second; landed verbatim;
`--land-parity` → OK (8 lines). The nine §f rows above carry their row ids
(`annotate.go check-rows` → complete; `docs-gates freshness .` → this file:
0 unharvested open §f items).

## Handoff

- **No manual commit.** The harness forbids committing without an explicit
  request; the auto-commit daemon picks up every edit.
- **Rows closed and removed from `TODO_LIST.md` this session:** `T175`
  (NOT-DO), `T176`, `T177`, `T178`, `T180`, `T182`, `T187`, `T189`, `T190`,
  `T191`, `T192`, `T193`; logged in `CHANGELOG.md`.
- **Files touched this session:** `census-digest/` (SKILL.md,
  `scripts/census.sh`, `evals/`), `naming-review/` (SKILL.md, `evals/`),
  `architecture-deepening/SKILL.md`, `docs-health/SKILL.md`,
  `docs-health/assets/annotate-status-items_test.sh`, `how-to-golang/SKILL.md`,
  `nix-review/SKILL.md`, `nix-private-go-repos/SKILL.md`,
  `buildflow/SKILL.md`, `how-to-write-skills/SKILL.md`,
  `scripts/check-skills.sh`, `scripts/fixtures/check-skills/`, the 13
  vendored kit copies, `.binary-checker.json`, `AGENTS.md`, `SESSION-START.md`,
  `FEATURES.md`, `docs/skill-forks.md`, `TODO_LIST.md`, `CHANGELOG.md`, and
  this report.
- **Not touched:** `originals/`, the parallel sessions' reports and their
  rows (except `T187` and `T189`, which live in the same checklist file),
  anything under `~/.agents/skills/` or `~/.config/crush/skills/`, the
  `projects`, `project-meta`, `go-structure-linter` and
  `projects-management-automation` repositories.
- **Waiting for instructions.**
