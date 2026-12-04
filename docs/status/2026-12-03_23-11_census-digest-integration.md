# Status — census-digest integrated: nine skills linked, one corpus script, a probe that never ran fixed

**Created:** 2026-12-03 23:11 CET · Crush agent session · backlog basis: this
session's own work (trigger: owner question "How can we better integrate
census-digest into all my other skills?", then "break this down, execute and
verify one step at a time")
**Report type:** point-in-time snapshot (goes stale; bring current via
docs-health → ANNOTATE)
**Pinned commit:** `ded4de0` — HEAD at report time. This session made no git
commits of its own; every edit below rides auto-commit daemon bundles
(`a8c7819`, `b5272a6`, `4975b2e`, `fe64f25`, `79fd636`, `9721ce6`, `fc55b77`,
`c9c9001`, `664193b`, `7139be7`, `18af819`), mixed with a parallel session's
hunks per AGENTS §5.12. That session's report
(`2026-12-03_22-21_skill-consolidation-assessment.md`) names this one as "a
second session … census-digest interlink pass".

## TL;DR

- **`census-digest` was an island.** No skill named it, it named no skill by
  name ("HARVEST", "the fleet's styled-report convention"), it had no
  `README.md` row, and its term probe could not run: `rg --include` is not a
  ripgrep flag (exit 2, verified).
- **It now has eleven edges to nine skills**, all by skill name (tier 1);
  nine are pinned in the `check-skills.sh` handoff guard (ten entries), the
  kit edge by the variant gate (check 17), the `collector-extraction` edge by
  nothing: two-way with
  `docs-health`, `stack-selection`, `naming-review`, `architecture-review`,
  `data-model-review`, `architecture-deepening`, `html-report-kit`; one-way
  out to `pareto-planning`; one-way in from `collector-extraction`.
- **One script owns the corpus.** `census-digest/scripts/census.sh`:
  `corpus`, `stats`, `duplicates`, `terms`, `selftest` (12 checks). The skill
  text had spelled the corpus three times, so two phases could count
  different file sets.
- **Gates green:** `check-skills.sh` exit 0, `--selftest` 3/3, `--triggers`
  census-digest 15 markers STRONG (description 965 chars), `sync-html-kit.sh
  --check` exit 0 (13 consumers), `check-shell.sh` exit 0, trigger battery
  12/12.
- **Fleet observation, not fixed here:** duplicates are back. The 2026-11-21
  census folded all 7 groups; today `census.sh duplicates` finds 6 groups /
  22 paths, and 16 files in 14 projects still carry the unfilled DDD scaffold
  marker (project name `.`).
- **Cost:** `AGENTS.md` grew by 404 bytes net and is now 643 bytes over its
  52,000 budget (it was 239 over before this session).
- **Harvested in-session:** nine rows `T174`–`T182` in `TODO_LIST.md`
  (docs-gates pre-flight SAFE on the second wording; daemon bundle `5705c7c`).

## Scope line — verified vs. not

**Verified this session (command → result):**

| Claim                                   | Evidence                                                                                                                                                                                                                                                                                                                                                                    |
| --------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Old term probe fails                    | `rg -li 'Finding' --include='DOMAIN_LANGUAGE.md' ~/projects` → exit 2, `rg: unrecognized flag --include`                                                                                                                                                                                                                                                                    |
| Corpus was spelled three ways           | Phase 1 `find -maxdepth 4` + five path excludes → 250 files; Phase 3 `rg -g` (no excludes, any depth) → different set; 9 glossaries sit deeper than depth 4                                                                                                                                                                                                                 |
| Script works on the fleet               | `census.sh stats` → `files=251 projects=236`; `duplicates` → 6 groups; `terms` rows in `census-digest/evals/remeasure-2026-12-03.txt`                                                                                                                                                                                                                                       |
| Script self-test                        | `census.sh selftest` → `PASS 12, FAIL 0`                                                                                                                                                                                                                                                                                                                                    |
| Script lint                             | `shfmt -l -d` → no diff; `scripts/check-shell.sh` → exit 0 (full severity)                                                                                                                                                                                                                                                                                                  |
| Handoff guard pin fires                 | removed the census → HARVEST sentence from a copy of the file → `check-skills.sh` exit 1 with the guard's FAIL line; restored, `cmp` identical                                                                                                                                                                                                                              |
| Structural gate before and after        | `scripts/check-skills.sh` → exit 0 (start, and after every step); `--selftest` → exit 0 (3/3)                                                                                                                                                                                                                                                                               |
| Kit consumer wired                      | `scripts/sync-html-kit.sh --list` → 13 consumers incl. census-digest; `--check` → exit 0; vendored `splice-report.sh --self-test` → OK                                                                                                                                                                                                                                      |
| Report series variant                   | 2026-11-21 report `<style>` header: "BAUHAUS LIGHT — Editorial template" → `editorial` row                                                                                                                                                                                                                                                                                  |
| Routing of requests to the census       | 12 queries, one fresh `crush run --quiet -m zai/glm-5.3-flash` session each → 12/12; record in `census-digest/evals/trigger-eval-2026-12-03.md`                                                                                                                                                                                                                             |
| `docs-health` description is at the cap | folded description = 1,023 chars; its side of the disambiguation lives in the body                                                                                                                                                                                                                                                                                          |
| `collector-extraction` claim was wrong  | census finds glossaries by path (`find -name`), reads no `meta` tag; the "census tooling only sees tagged repos" clause is removed                                                                                                                                                                                                                                          |
| Formatting                              | `dprint check` → exit 0 on every edited file except `AGENTS.md`                                                                                                                                                                                                                                                                                                             |
| docs-gates battery                      | `nix run github:Artmann-Technologies/docs-gates -- run .` → 7 PASS (freshness, annotate, stub, citations, stamps, vocabulary, agents) and 3 FAIL for reasons older than this session (`audit-all`: 85 unharvested items in older reports; `routing`: 2 unrouted rows in 2026-11-24 reports; `cadence`: 30 unarchived reports, oldest 30 days); no finding names this report |

**NOT verified, and why:**

- **No downstream skill has followed its new pointer yet.** Nothing here ran
  a real `naming-review`, `architecture-review`, `data-model-review`,
  `architecture-deepening`, or `stack-selection` session that ended in a
  cited `census.sh terms` row. The battery shows requests _route_ to the
  census; it does not show a review _stops there_. Row 6 in (f).
- **Trigger battery limits.** One model, one run per query, no skill loaded
  (no tools), and the queries were written by the session that wrote the
  description; P2, P5, P6 echo its phrases.
- **The anti-language delta is unexplained.** The 2026-11-21 baseline says 5
  header-explicit repos; the same header regex over today's corpus hits 33
  files. Either sections were added since, or the baseline counted with a
  narrower pattern. Row 3 in (f).
- **No re-census.** The 2026-11-21 numbers in `census-digest/SKILL.md` were
  not re-derived; today's rows are single-pattern probes with no reader pass.
- **`AGENTS.md` is not dprint-stable, and was not checked at HEAD.** The
  failure output listed untouched lines (3–9, 63, 428), which is why I treat
  the instability as pre-existing, but I did not prove it on the HEAD copy.
- **Recurrence gates not re-run.** Phase 4's "re-run docs-gates and `meta
  dupdocs` over the fleet" was out of scope for an integration pass.

## a) FULLY DONE

1. **`census-digest/scripts/census.sh`** — one corpus definition (`find`,
   five path prunes, `--max-depth` default 4 = the 2026-11-21 baseline, 0 =
   any depth) with four passes and a subprocess-driven selftest. `terms`
   takes ripgrep regexes, counts files and distinct top-level projects, sorts
   its `--list` output (ripgrep prints in worker order), treats zero as an
   answer. shfmt + shellcheck clean.
2. **`census-digest/SKILL.md` rewritten** around the script: the broken
   `rg --include` line is gone; every phase names its command; Phase 4 names
   its consumers (kit template + splice script, `pareto-planning`,
   `stack-selection`, `docs-health` HARVEST with the `docs/research/` vs
   `docs/status/` caveat); description 657 → 965 chars with the adjacent
   contexts ("which term do the other repos use", "shared vocabulary",
   "adoption map") and a two-way "Distinct from" clause.
3. **`html-report-kit` consumer** — `variant-assignments` row `census-digest |
   editorial`, kit vendored into `census-digest/assets/html-report-kit/`, 13th
   consumer, `--check` green. Also fixed the guide's stale "(check 16)" →
   "(check 17)".
4. **Inbound handoffs** — `naming-review` (Domain Alignment paragraph +
   Related Skills), `architecture-review` (review-methodology step 3 +
   Related Skills), `data-model-review` (Step 4: read the fleet report's
   matching sections before redesigning identity/money/time/deletion/errors),
   `architecture-deepening` (§0 glossary fallback, §6 term wording, §7
   hand-off row), `stack-selection` (Phase 1 third adoption signal),
   `docs-health` ("Which mode?" row routing fleet questions away; HARVEST
   step 1 accepts a producer-named report outside `docs/status/`),
   `collector-extraction` (false tag claim replaced by the path-based fact).
5. **Handoff guard** — 10 new entries in `scripts/check-skills.sh`
   `handoffs` (census ↔ docs-health, census ↔ stack-selection, four review
   skills → census, census → `pareto-planning`); negative probe proves the
   pin fails red; `--selftest` still 3/3.
6. **Repo-level docs** — `AGENTS.md` §5.5 graph entry (+ a compact pointer
   form for three sentences whose content `docs/skill-forks.md` already held
   verbatim), `docs/skill-forks.md` new section with the full edge table,
   evidence, re-measure, and the deliberately-unlinked list; `FEATURES.md`
   row extended; `README.md` inventory row added (it never had one).
7. **Evidence persisted** — `census-digest/evals/remeasure-2026-12-03.txt`
   (raw pass output, 22:55 CET), `census-digest/evals/trigger-eval-2026-12-03.md`
   - `trigger-eval-2026-12-03/` (12 raw answers, meta, queries).
8. **HARVEST ran on this report** — rows `T174`–`T182` in `TODO_LIST.md`
   (ledger below); `docs-health/references/harvest-guide.md` gained the
   pre-flight-ordering rule this harvest paid for.
9. **This report's ten §f rows are annotated in place** — nine `routed →
   T174…T182`, one `NOT-DO/DUPLICATE` (§f10); `annotate.go check-rows` →
   complete (strict mode flags only the scope evidence table, as it does for
   every live report).
10. **A bug in `docs-health/assets/annotate.go` fixed on sight.** `strikeRow`
    and `routeRow` split a table row's cell region with
    `strings.Split(cells, "|")`, so a
    task cell containing an escaped pipe (`(language\|patterns\|glossary)`
    in §f3 here) was cut at that pipe and the verdict landed mid-code-span —
    the dry-run showed it before anything was written. Both now use
    `splitCellsRaw` (one masking implementation, shared with `splitCells`).
    Two self-test checks added, red before the fix, green after; `go vet`,
    `gofmt`, self-test, and the 46-assertion fixture harness all pass.

## b) PARTIALLY DONE

1. **Integration is wired, not yet exercised.** Every pointer is in place;
   no downstream session has followed one end to end. _Open: row 6 in (f).
   Effort M._
2. **`AGENTS.md` budget.** Detail went to `docs/skill-forks.md` and three
   duplicate sentences became pointers (−242 B), but the graph entry added
   645 B: 52,239 → 52,643 bytes against a 52,000 budget. _Open: row 4 in (f).
   Effort S._
3. **README coverage.** The row exists; the gate does not check README (check
   14 gates `FEATURES.md` only), which is how the row went missing for twelve
   days. _Open: row 5 in (f). Effort S._
4. **Fleet duplicates measured, not folded.** 6 groups / 22 paths and 16
   scaffold-marker files are on record in this repo; the fixes belong to the
   `projects` repo. _Open: rows 1–3 in (f)._

## c) NOT STARTED

Everything in (f) except what (a) lists. Nothing started and abandoned.

## d) TOTALLY FUCKED UP

1. **Read through the fan-out path, wrote through the repo path.** I first
   read `census-digest/SKILL.md` via `~/.agents/skills/…`, then `write` via
   the repo path → "modified since last read". That is verbatim AGENTS §5.10
   rule 6, learned again. Cost: one wasted call.
2. **First selftest failed 2/12 — one bad expectation, one real defect.** My
   fixture arithmetic said 84 bytes (it is 82), and `terms --list` output came
   back in ripgrep's worker order, so an evidence list was not reproducible
   run to run. The script now sorts. The selftest paid for itself on its
   first run.
3. **Edited `scripts/check-skills.sh` while a background run of it was still
   executing.** Bash reads scripts incrementally; I discarded that run's
   result and re-ran.
4. **`dprint fmt AGENTS.md` without checking first.** dprint bailed
   ("formatting not stable") and wrote nothing; the diff it showed was in
   lines I never touched.
5. **`comm` without `LC_ALL=C`** on the first evidence capture → "not in
   sorted order" warnings; regenerated with the C locale and a header note.
6. **A blocked cleanup.** `rm -f` on two scratch files in `/tmp` was denied
   by the host hook; I re-ran the command without it. The scratch files stay.
7. **The harvest's first wording was UNSAFE, and its parity check DRIFTed.**
   Pre-flight rejected draft one (two historical items would have flipped:
   culprit tokens `fold`, `file`, `mention`, `covers`, `already`); the second
   wording was SAFE. I then ran `dprint fmt TODO_LIST.md` before
   `--land-parity`, the table re-padded, and parity reported DRIFT for nine
   rows whose words had not changed; the stamp is cleared (`--clear-stamp`).
   The ordering rule is now in the harvest guide. A `sed` address with an
   unescaped `\|` (GNU alternation) also fed 286 lines to one re-run.

## e) WHAT WE SHOULD IMPROVE

1. **Gate README inventory coverage.** Check 14 already enforces
   `FEATURES.md`; a second clause for the `README.md` `**<skill>**` row would
   have caught this on 2026-11-21.
2. **An "island" advisory in `check-skills.sh`.** A repo skill that no other
   `SKILL.md` names and that names none is undiscoverable by routing. A
   word-match scan today: `nix-review` is an island; `bdd-testing`,
   `collector-extraction`, `gmail-drafts`, `go-error-modernization` have zero
   inbound mentions. Advisory like `--triggers`, not a gate.
3. **A fleet recurrence check for duplicates.** `census.sh duplicates` takes
   under a second; next to `meta dupdocs --ci` in the projects overview it
   would have shown the 12-copy scaffold group the day it appeared.
4. **New-skill wiring is listed but not enforced.** SESSION-START step 6 names
   README row, two-way disambiguation, AGENTS §5.5 entry; none is gated except
   FEATURES. The island advisory (e2) plus README gate (e1) would close most
   of it.

## f) Up to 50 things to get done next

Impact: Critical / High / Medium / Low. Effort: S (<30 min) / M (30 min–2 h) /
L (>2 h).

| #      | Task                                                                                                                                                                                                                                                                                                                                                                                                                | Impact     | Effort | Category      |
| ------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- | ------ | ------------- |
| 1      | (repo: projects) Fold the unfilled DDD scaffold copies: `census.sh terms --list 'Unified Language\*\* for \x60\.\x60'` lists 16 files in 14 projects (project name still a lone dot); each gets one sentence of domain plus five real terms, or an explicit "no domain vocabulary" line — then the row count is 0 **→ T174**                                                                                        | High       | M      | Fleet docs    |
| 2      | (repo: projects) Fold the five identical glossary pairs (`GoReleaser-Wizard` + `-plan`, `cqrs-htmx` + `-w3`, `crm-stage-reasons` + `2`, `go-cqrs-lite` + `-issues`, `project-discovery-sdk` + `-rel`): `git log` each pair first to name the canonical copy, `git mv` where a directory fold is right; verify with `census.sh duplicates` showing no `2 copies` line for them **→ T175**                            | Medium     | M      | Fleet docs    |
| 3      | (repo: projects) Explain the anti-language header delta before the next census: 5 header-explicit repos on 2026-11-21 versus 33 files for `^#{2,3}.*anti[- ]?(language\|patterns\|glossary)` today — diff the 2026-11-21 digests (`~/projects/docs/status/evidence/2026-11-21_domain-language-census-digests.md`) against the current file list and record which explanation holds **→ T176**                       | Medium     | S      | Census        |
| 4      | Bring `AGENTS.md` under its 52,000-byte budget (52,643 at `ded4de0`): extract about 700 bytes to `docs/skill-forks.md` — candidate is the 2026-09-14 merge-assessment sentence in §5.5 (its three gaps are already recorded in full there); keep the pair relations, move the narrative **→ T177**                                                                                                                  | Medium     | S      | Documentation |
| 5      | Extend `scripts/check-skills.sh` check 14 to require a `**<skill>**` row in `README.md` for every skill directory (status parity is only checked when a row exists today); add pass and fail fixtures under `scripts/fixtures/check-skills/` so `--selftest` covers it **→ T178**                                                                                                                                   | Medium     | S      | Tooling       |
| 6      | Exercise one handoff end to end: run `naming-review` on a repo with a contested term, confirm the report cites a `census.sh terms` row with its date, and record the run under `naming-review/evals/` — the first evidence that a review stops at the census, not only that requests route to it **→ T179**                                                                                                         | High       | M      | Test          |
| 7      | Add the island advisory to `check-skills.sh` (`--islands` or a block in `--triggers`): skills with zero inbound mentions and zero outbound mentions fail soft; run it over the 38 skills and record the list in the report that ships it **→ T180**                                                                                                                                                                 | Low        | S      | Tooling       |
| 8      | (repo: projects-management-automation) Run `census.sh duplicates` next to the `meta dupdocs --ci` tile on the overview glossaries page; alert on any group larger than 2 **→ T181**                                                                                                                                                                                                                                 | Medium     | M      | Fleet tooling |
| 9      | Add a `--since <evidence-file>` mode to `census.sh duplicates` that prints only groups absent from a prior evidence file, so a re-census explains deltas mechanically instead of by eye **→ T182**                                                                                                                                                                                                                  | Low        | S      | Tooling       |
| ~~10~~ | ~~Update the 2026-11-21 `~/projects/docs/TODO_LIST.md` decision row "Monthly domain-language census cadence" with the script's cost: mechanical passes now take seconds, the reader pass (about 10 subagents for 251 files) is the only cost — so the owner decides on the right number~~ **NOT-DO — DUPLICATE of the open decision row "Monthly domain-language census cadence" in ~/projects/docs/TODO_LIST.md.** | ~~Medium~~ | ~~S~~  | ~~Census~~    |

## g) Questions I cannot answer myself

1. **Monthly census cadence — yes or no?** Already an open decision row in the
   `projects` TODO list. With the script, the mechanical passes are free; the
   reader pass is the cost.
2. **Should fleet usage become a gate or stay evidence?** Today a
   `naming-review` or `data-model-review` session is _told where the fleet
   evidence is_; a name that contradicts 54 glossaries is still not a failing
   finding. Promoting it is a doctrine change and needs the
   `docs/doctrine-eval-protocol.md` bar (≥3 runs per arm, old arm from git,
   cross-model arm, independent grader). I did not promote it.
3. **Was the `docs-health` HARVEST edit doctrine?** Step 1 now says a
   producer-named report is a source even outside `docs/status/`. I judged it
   a clarification — the "harvest a status report" trigger already implied it
   — and shipped it without the eval. Overrule me and I will run the protocol.
4. **Nested module glossaries: in or out of the default corpus?** 9 files sit
   deeper than depth 4 today (`census.sh corpus --max-depth 0` lists them). I
   kept depth 4 so re-censuses stay comparable with the 2026-11-21 baseline.
5. **Crush-level skill links.** Nine repo skills have no
   `~/.config/crush/skills/<name>` link (`architecture-deepening`, `buildflow`,
   `census-digest`, `design-to-code`, `first-customers`,
   `how-to-write-skills`, `jj-fork-pr-workflow`, `offer-page`,
   `stack-selection`); they load through `~/.agents/skills/` (this session's
   own skill list shows that path). Cosmetic today — add the links, or
   document one layer and stop making the other?

## Self-review — the questions you asked, answered bluntly

**What did you forget?** To read through the repo path before the first
write (§d1). To check whether `dprint` is stable on `AGENTS.md` before
formatting it. That `comm` sorts by locale. That the fleet is live: the
corpus went from 250 to 251 files while I worked, which is why every count in
the skill now carries a time. To check `README.md` before assuming check 14
covered it — the skill had been invisible there for twelve days. That
`collector-extraction` made a claim about this skill that was not true.

**What is stubbed or unexercised?** The seven inbound handoffs: written,
pinned, routed to, never followed by a real review. Row 6 in (f) is the
proof that is missing.

**What did you do that was not asked?** Three `AGENTS.md` sentences became
pointers (they duplicated `docs/skill-forks.md` verbatim) — done for the
file's own budget rule, not for this task. The kit guide's "(check 16)"
became "(check 17)". Both are reversible in one edit each. And a bug in
`docs-health/assets/annotate.go` was fixed because its dry-run would have
corrupted §f3 of this report — (a) item 10.

**Did you make the numbers up?** Every count in this report is a command
output saved in `census-digest/evals/remeasure-2026-12-03.txt` or in the
scope table above. The 2026-11-21 baseline numbers are quoted from the
skill, not re-derived.

## Harvest ledger

`docs-health` HARVEST, run on this file in the same session. Every premise
was re-checked against this session's command output (scope table above), so
each row carries `premise re-checked 2026-12-03`.

<!-- check-rows:ledger -->

| Source (report §item) | Disposition          | Destination / reason                                                                                                                                   |
| --------------------- | -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| §f1 scaffold copies   | new row              | `T174` (repo: projects); premise re-checked 2026-12-03                                                                                                 |
| §f2 five pairs        | new row              | `T175` (repo: projects); premise re-checked 2026-12-03                                                                                                 |
| §f3 anti-language     | new row              | `T176` (repo: projects); premise re-checked 2026-12-03                                                                                                 |
| §f4 AGENTS budget     | new row              | `T177`; premise re-checked 2026-12-03 (52,643 bytes at `ded4de0`)                                                                                      |
| §f5 README gate       | new row              | `T178`; premise re-checked 2026-12-03 (`check-skills.sh` compares README parity only when a row exists)                                                |
| §f6 exercise handoff  | new row              | `T179`; premise re-checked 2026-12-03 (no `naming-review/evals/` run cites a `terms` row)                                                              |
| §f7 island advisory   | new row              | `T180`; premise re-checked 2026-12-03 (word-match scan in §e2)                                                                                         |
| §f8 dupdocs tile      | new row              | `T181` (repo: projects-management-automation); premise re-checked 2026-12-03                                                                           |
| §f9 `--since` mode    | new row              | `T182`; premise re-checked 2026-12-03                                                                                                                  |
| §f10 cadence cost     | existing row         | the decision row "Monthly domain-language census cadence" already sits in `~/projects/docs/TODO_LIST.md`; the cost note was not written into that repo |
| §g1–§g5               | question, not a task | put to the owner in the session's final message; not rowed                                                                                             |
| §e1–§e4               | merged               | e1 → `T178`, e2 → `T180`, e3 → `T181`; e4 is closed by e1 + e2                                                                                         |

Pre-flight record: `docs-gates freshness . --pre-flight` → UNSAFE on the
first wording (`WOULD-DRIFT` on the 2026-11-17 architecture-deepening item
26 and the 2026-09-13 sync-layer item 21), SAFE on the second; one
coincidental bind noted (the 2026-11-12 gmail-drafts README re-confirm item
reads as landed via `T178`). `--land-parity` after `dprint fmt` → DRIFT
(padding only), stamp cleared — §d7.

## Handoff

- **No manual commit.** The harness forbids committing without an explicit
  request; the auto-commit daemon picked up every edit (bundles listed under
  the pinned commit; the TODO rows in `5705c7c`).
- **HARVEST and ANNOTATE are done** for this report (ledger above; the ten
  §f rows carry their routing verdict in place); nothing in (f) waits on a
  later session.
- Files touched: `census-digest/` (SKILL.md, `scripts/census.sh`,
  `assets/html-report-kit/`, `evals/`), `naming-review/SKILL.md`,
  `architecture-review/SKILL.md` +
  `references/review-methodology.md`, `data-model-review/SKILL.md`,
  `architecture-deepening/SKILL.md`, `stack-selection/SKILL.md`,
  `docs-health/SKILL.md`, `collector-extraction/SKILL.md`,
  `scripts/check-skills.sh`, `html-report-kit/references/html-output-guide.md`
  (+ the 12 other consumers' vendored copies, regenerated by the sync script),
  `AGENTS.md`, `docs/skill-forks.md`, `FEATURES.md`, `README.md`,
  `TODO_LIST.md` (rows `T174`–`T182`),
  `docs-health/references/harvest-guide.md` (one rule),
  `docs-health/assets/annotate.go` (escaped-pipe fix + two self-test checks),
  this file.
- **Not touched:** `originals/`, the parallel session's report and its
  `TODO_LIST.md` rows `T166`–`T173`, anything under `~/.agents/skills/` or
  `~/.config/crush/skills/`, the `projects` repo.
