# SUPERB Pareto Plan: libs sweep v2 (triage, report contract, library-policy slice)

> 2026-12-22 15:26, revised the same day (v2) after the owner's challenge to
> make it better. Input: this session's research on the pasted "Do we
> use/leverage ... SUPERBLY" sweep prompt; `TODO_LIST.md` (no row for this
> initiative before v1; rows T240 to T242 now carry it); `ROADMAP.md` (no
> related line); the prior plans `2026-10-27_21-56_*` and `2026-10-17_00-44_*`
> (format only). Format: `.md` with a mermaid graph per the dispatching prompt
> (overrides the pareto-planning skill's HTML default: the explicit user path
> wins, flagged per the same rule the 2026-10-17, 2026-10-24 and 2026-10-27
> plans record). Fine-granularity cap: 12 min (user demand, stricter than the
> skill's 15).

**Created:** 2026-12-22 15:26 CET · **Revised:** 2026-12-22 (v2, same session; ten defects of v1 fixed, each with a measurement; v1 stays readable at commit `08d91d7`) · Crush agent session (glm-5.4) · backlog basis: session research of 2026-12-22.

## Summary

- v1 was not the best plan. A second review found ten defects; v2 fixes each
  one and says what was measured.
- A sweep becomes: `triage` (mechanical) → `stub` (script-written for unused
  libraries) → `brief` → sub-agent groups on the imported libraries only →
  `check`, citation gate, `stamp`, `index`.
- A justified "no" now has a source: an adopt-when table with a tested search
  pattern per library, distilled from the 546 reports that already carry a
  flip trigger.
- Freshness follows content (newest tag, API surface, the lines that call the
  library), not commits: the auto-commit daemon moved go-retry 119 times and
  nextd 164 times in 30 days while neither gained a tag.
- One script with seven subcommands replaces eight scripts.
- "Use it to the max" becomes countable: every full report accounts for every
  exported symbol of the imported packages, and `check` enforces it.
- First value after 5.6 hours (P1 to P5). Whole plan: 27 tasks, 145 sub-tasks,
  1,740 minutes (29.0 h).

## Why v2 replaces v1

| #  | Defect in v1                                                                                                                                 | v2 change                                                                                                                | Measurement behind it                                                                                                                                                     |
| -- | -------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | A library that is not imported became an adoption case only on a "signal", but the signal had no source until library-policy's gating landed | Adopt-when table (P2): concern, search pattern, adopt when, never when, covered by; `stub` refuses on a hit              | 21 directories serve `text/event-stream` without go-sse; nextd is one of them and its own report calls go-sse "the strongest adoption candidate"                          |
| 2  | Freshness compared commit SHAs; in this fleet every HEAD moves every few minutes                                                             | Newest tag and API hash on the library side, import lines and usage-relevant diff lines on the consumer side (P1.3, P10) | go-retry 119 and nextd 164 commits in 30 days, business-networking 77 in 7 days, 0 tags in all three                                                                      |
| 3  | Briefs were written under `docs/review/libs/.briefs/` inside every project                                                                   | Briefs live under `~/.cache/libs-sweep/<project>/` (P9.4)                                                                | The daemon commits every dirty file (this repo's AGENTS.md section 5.12)                                                                                                  |
| 4  | Eight scripts with a "shared header parser" means either copied code or a sourced file                                                       | One `scripts/libs.sh` with seven subcommands (P6 to P12); a split at 800 lines is the named threshold                    | House precedents for one multi-mode file: `census.sh` 616 lines, `splice-report.sh` 618 lines; a Go file would add a fifth `file-size-check` finding (350-line rule, T69) |
| 5  | The roll-up needed new headers in 60 projects, so the fleet list waited for the last task                                                    | `rollup` reads old free-text reports too (P12)                                                                           | 644 of 1,156 reports name a clear verdict in their first 60 lines today                                                                                                   |
| 6  | "Use it to the max" stayed a prose claim                                                                                                     | Capability coverage ledger per full report, enforced by `check` (P5.1, P6.4)                                             | `go doc -all` counts 20 exported top-level declarations for go-retry, 11 for go-atomic-write, 27 for the go-sse root                                                      |
| 7  | `STACK.md` was never read                                                                                                                    | Declared but not imported is listed as drift and never becomes a stub (P7.3)                                             | 33 projects carry a `STACK.md`                                                                                                                                            |
| 8  | One audit type had two output paths (deep-dive HTML, sweep Markdown) with no rule                                                            | Output-path rule in the skill (P3.5)                                                                                     | Skill text read                                                                                                                                                           |
| 9  | "Retire the per-project copies" had no owner and no row                                                                                      | One cross-repo row with the inventory (P16.2)                                                                            | 21 private `citation-sweep.py` copies, three private index builders                                                                                                       |
| 10 | The pilot measured, but nothing had to pass                                                                                                  | Acceptance numbers and two injection tests (P15); a 90-minute budget per sweep with `status: partial`                    | Plan decision                                                                                                                                                             |

Also new in v2: `triage --all` ranks every project before any audit (P7.6).
Dropped as not needed: the unattended refresh chain script (the work list of
`fresh --plan` plus the headless mode of the runbook replaces it) and the
screenshot guard script (Phase 8 stays manual; `index` prints the SHA-256).

## The outcome this plan buys

Any project runs the sweep from one command, the deep work goes to the
libraries that project imports, an unchanged project re-checks in seconds
without a model call, and every library gap lands as a ranked issue.

| Result | Measure                                                           | Today (2026-12-22)                   | Target                                                              |
| ------ | ----------------------------------------------------------------- | ------------------------------------ | ------------------------------------------------------------------- |
| R1     | Model-written full reports per project                            | About 22 to 29                       | Equal to the imported libraries (5 to 17 in the 7 sampled projects) |
| R2     | Share of full reports about libraries the project does not import | 63% of files, 57% of lines           | 0                                                                   |
| R3     | Cost of re-checking an unchanged project                          | A model re-review                    | Under 1 minute, scripts only                                        |
| R4     | Starting the sweep                                                | A 35-line paste with a drifting list | `/user:library-deep-dive`, list from `meta`                         |
| R5     | Where "should we use X" is answered                               | Inside each sweep                    | In the standard scan, plus a ranked issue list                      |
| R6     | "Use it to the max"                                               | A prose score                        | A coverage ledger: used, not applicable, recommended, per symbol    |
| R7     | Knowing which project needs a sweep                               | Not available                        | `triage --all`: one ranked row per project                          |

Target date: owner's call. The plan holds 29.0 hours of work; at about 2 hours
a day it lands by 2027-01-12. Track A alone (17.4 h) is about nine working days.

## Facts this plan rests on

Every fact was checked in this session on 2026-12-22. Evidence of the v2
measurements: `~/.cache/libs-sweep-plan/v2/` (`measure.sh`, `measure.log`).

| Fact                                                                                                                                                                                                                                                                                                                                                 | Checked how                                                                                                                                                      |
| ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 60 projects under `~/projects` carry `docs/review/libs`: 1,156 Markdown reports, 131,117 lines, 56 `index.html` files                                                                                                                                                                                                                                | `ls -d */docs/review/libs`, `ls */docs/review/libs/*.md`, `wc -l`                                                                                                |
| 644 reports name a clear verdict in their first 60 lines: 263 NOT-ADOPTED (119 lines on average), 145 NOT-APPLICABLE (101), 177 ADOPTED (131), 59 UNDERUSED (202); 45,956 of their 81,084 lines sit in the first two groups                                                                                                                          | First verdict token per file, `wc -l`                                                                                                                            |
| At least 12 libraries have 48 to 52 reports each (go-error-family 52, httputil, go-sse, go-retry, go-output, go-idempotency, go-etag and go-codec 51)                                                                                                                                                                                                | File-name count over all reports                                                                                                                                 |
| 546 reports carry a flip-trigger or RECONSIDER-WHEN line                                                                                                                                                                                                                                                                                             | `rg -c -i "flip trigger\|reconsider-when"`, file count                                                                                                           |
| 26 reports cite an issue as `lib#N` or `issues/N`; 21 distinct `lib#N`                                                                                                                                                                                                                                                                               | `rg -o` over all reports, `sort -u`                                                                                                                              |
| 222 directories under `~/projects` have a root `go.mod`                                                                                                                                                                                                                                                                                              | `ls -d */go.mod`                                                                                                                                                 |
| Hand-rolled without the library (pattern hit, library not imported): `text/event-stream` 21 of 83, `fsnotify` 12 of 32, `text/tabwriter` 8 of 78, an ETag literal 11 of 91, direct cobra 47 of 101, a health route literal 51 of 81, `os.Rename(` 54 of 106, `backoff` 88 of 112; nextd, datastar-research and desire-secrets are among the SSE hits | `measure.sh`, two `rg -l` passes per signal, vendor and test files excluded; patterns not calibrated yet, the lists still contain forks and archived directories |
| nextd serves `text/event-stream` in `daemon.go` and `watch.go`, imports no first-party SSE module, and its go-sse report (line 5) says "NOT-ADOPTED (justified) ... strongest adoption candidate"                                                                                                                                                    | `rg -l -F`, `rg -n` in the report                                                                                                                                |
| Commits in 30 days: go-retry 119, nextd 164; business-networking 77 in 7 days; tags in 30 days: 0 in all three                                                                                                                                                                                                                                       | `git log --since`, `git log --tags --since`                                                                                                                      |
| Exported top-level declarations (`go doc -all`, root package): go-retry 20, go-atomic-write 11, go-sse 27 (3 packages)                                                                                                                                                                                                                               | `go list ./...`, `go doc -all .` piped to `rg -c`                                                                                                                |
| 33 projects carry a `STACK.md`                                                                                                                                                                                                                                                                                                                       | `ls */STACK.md`                                                                                                                                                  |
| Projects import 5 to 17 of the 32 prompt libraries: nextd 14, crm 17, invoices 7, pim-sync 8, webphone 15, business-networking 5, dnsblockd 15                                                                                                                                                                                                       | `rg -q -F "github.com/larsartmann/<lib>"` over `*.go` and `go.mod`, per library                                                                                  |
| 21 projects carry a private `scripts/citation-sweep.py` (5 to 26 KB); three private index builders exist                                                                                                                                                                                                                                             | `ls */scripts/`                                                                                                                                                  |
| One module has four report names: `httputil-server-timing.md` (26), `httputil-server_timing.md` (9), `server_timing.md` (4), `server-timing.md` (1)                                                                                                                                                                                                  | Slug count over all reports                                                                                                                                      |
| `crm` was swept in four extra workspace copies, about 105 duplicate reports                                                                                                                                                                                                                                                                          | Directory listing of `crm-*`                                                                                                                                     |
| `library-deep-dive/SKILL.md` has 373 lines, no `scripts/` directory, two reference files; runbook item 8 says "ship a `scripts/citation-sweep.py` with the run", although the kit ships `check-report-citations.sh` since 2026-12-04 (`be8ada5`)                                                                                                     | `wc -l`, `ls`, `git log --diff-filter=A`                                                                                                                         |
| The kit's variant table gives library-deep-dive `editorial` only (line 84); a generated sweep index is a dashboard, so the row needs a second assignment or check 17 fails                                                                                                                                                                           | `html-report-kit/references/html-output-guide.md`                                                                                                                |
| buildflow `file-size-check` validates `.go` files under 350 lines; the four existing single-file Go assets are 551 to 3,133 lines (pinned findings, T69)                                                                                                                                                                                             | `buildflow list providers`, `wc -l`                                                                                                                              |
| House precedents for one multi-mode shell file: `census-digest/scripts/census.sh` 616 lines, `html-report-kit/assets/splice-report.sh` 618 lines                                                                                                                                                                                                     | `wc -l`                                                                                                                                                          |
| `meta` tags 80 projects `lib`; the prompt names 32                                                                                                                                                                                                                                                                                                   | `meta list --format json`                                                                                                                                        |
| library-policy `--suggest-missing` on business-networking: "68 total recommendations, 66 missing", `crypto/rand` among them "HIGHLY RECOMMENDED"                                                                                                                                                                                                     | Live run                                                                                                                                                         |
| library-policy names 24 of the 32 libraries; go-business-rules, go-codec, go-htmx, go-daemon, go-aichat, go-rating, go-birthday, go-credentials-store are missing                                                                                                                                                                                    | `rg -l -F "larsartmann/<lib>"` over its sources                                                                                                                  |
| library-policy `--output json` is clean only with `--quiet`                                                                                                                                                                                                                                                                                          | Live runs on nextd and business-networking                                                                                                                       |
| library-policy is not a BuildFlow provider; only go-output and webphone mention it in `.buildflow.yml`                                                                                                                                                                                                                                               | `buildflow list providers`, `rg -l -F library-policy --glob '.buildflow.yml'`                                                                                    |
| `library-policy fleet` runs from `fleet-evidence.service` on a 6-hour timer over 208 repos (per its AGENTS.md) and writes `~/.local/state/overview/compliance.json`                                                                                                                                                                                  | `systemctl list-timers`, the unit file                                                                                                                           |
| crush has no MCP server configured, so the skill's `mcp_context7_*` step cannot run                                                                                                                                                                                                                                                                  | `crush_info`                                                                                                                                                     |
| crush supports `user-invocable: true`; no skill of this repo uses it                                                                                                                                                                                                                                                                                 | `internal/skills/skills.go:42` in the crush checkout, `rg` over `SKILL.md` files                                                                                 |
| Sub-agents fire no tool hooks; headless `crush run` has no `agent_dispatch`                                                                                                                                                                                                                                                                          | Global AGENTS.md, proven live on v1.0.0                                                                                                                          |
| `overview` builds a cross-project dependency graph including sub-modules (not run in this session)                                                                                                                                                                                                                                                   | `overview/FEATURES.md` lines 53 to 63                                                                                                                            |
| The Indexer links `docs/review/libs/index.html` into `LIB_REVIEWS_SUMMARY.md` (not run in this session)                                                                                                                                                                                                                                              | `index/README.md`                                                                                                                                                |
| The pilot, business-networking, holds 23 reports with 2,010 lines for 5 imported libraries (its 2026-12-22 sweep)                                                                                                                                                                                                                                    | `ls`, `wc -l` on its `docs/review/libs`                                                                                                                          |
| Baseline gates before any edit: `scripts/check-skills.sh` 0, `--selftest` 0 (10 of 10), `scripts/check-shell.sh` 0, `docs-gates run .` 1 (`audit-all` and `cadence` red)                                                                                                                                                                             | Run in this session, exit codes quoted                                                                                                                           |

## Step-0 verification and errata

- Read: `TODO_LIST.md` (60 open rows; the only rows for this initiative are T240 to T242), `ROADMAP.md` (no related line), the two prior plans (format; their items belong to other initiatives), the newest status report `2026-12-21_14-07_*`.
- **v1 claims corrected in v2.** (1) "About two thirds of the model-written volume" is now measured: 63% of the files with a clear verdict, 57% of their lines. (2) "The roll-up turns report headers into which library issue blocks how many projects" overstated the old corpus: only 26 old reports cite an issue, so that table fills as reports cite issues; the library side of the roll-up reads the libraries' open issue lists. (3) The v1 freshness design (HEAD comparison) would have reported every report stale within hours.
- **Errata to this session's earlier answers.** (1) `library-policy --output json` is clean with `--quiet`. (2) The import fact stays an `rg` check inside `triage` until the import table lands (P19 to P21). (3) The session's skill list named `outcome-based-engineering` at an `~/.agents/skills/` path that does not exist; only its habit is used here: every fact carries its source.
- **Pre-existing red legs, not touched by this plan:** `docs-gates run .` exits 1 from `audit-all` and from `cadence` (T157).
- **Not measured anywhere:** the wall time of an old sweep. Every cost claim in this plan is a volume proxy (files, lines); P15 measures time once.
- **Errata from execution (2026-12-23 and 2026-12-24), each verified by a command of the new script:**
  (1) "Imported" counts a `.go` import line or a direct `require` line only. An indirect `require` is graph bookkeeping: nextd requires go-sse through cqrs-htmx and imports none of its packages. With that rule nextd imports 7 of the 32 named libraries (httputil, go-daemon, go-output, cmdguard, templ-components, go-appkit, cqrs-htmx); the 14 in the facts table counted indirect requires.
  (2) business-networking triages as `A=3 B=4 C=25 outside=49 drift=3 weak=1` (the facts table said 5 and 4).
  (3) A stub that carries the previous verdict has at most 44 filled lines (two extra lines for the old verdict and its reason); the contract says so since 2026-12-24.
  (4) The legacy verdict words of row 82 are not reproduced by the first whole word in the first 60 lines: `rollup` counts USED 153, ADOPTED 135, UNDERUSED 20, NOT-ADOPTED 231, NOT-APPLICABLE 114 over 1,156 files; 503 carry no whole word there and 84 carry a suffixed one (UNDERUSED-MODERATE, NOT-ADOPTED-JUSTIFIED, UNDERUSED-SEVERE), which `rollup` counts under its base word.
  (5) A signal fires at 2 or more matching files or 5 or more matching lines; a weaker hit stays tier C and is recorded in the stub (`weak=<n>` in the triage summary).
  (6) pim-sync hand-writes retry code in 6 files (37 lines), so go-retry is an adoption case there; the stub example is go-rating in pim-sync.
  (7) Measured runtimes: triage 1.2 s per project and 64 s for 222 projects; rollup 0.35 s for 60 projects and 1,156 reports; index 1.8 s for 23 legacy reports.

## The data model (decided before any task)

A report is a header plus a model-written body that follows a template. The
model fills the judgment keys (tier, verdict, scores, coverage counts,
issues); the script writes the evidence keys (hashes, tag, `reviewed_at`) and
validates all of them.

- **Tier.** A = imported (full report). B = not imported, but a signal fires or
  `STACK.md` declares it (adoption case). C = not imported, no signal, not
  declared (stub, 40 lines filled at most). "Imported" means an import path or
  a require line in any nested `go.mod`.
- **Sweep set.** The 32 libraries the prompt names, plus every `meta`-tagged
  first-party library with a signal, plus the `STACK.md` entries. The other
  tagged libraries appear in the index as one line, not as 48 stubs a project.
- **Verdicts.** USED, ADOPTED, UNDERUSED, NOT-ADOPTED, NOT-APPLICABLE, and
  CANDIDATE for tier B.
- **Header keys.** `contract: libs-report/v1`, `module` (sub-module precise),
  `slug` (module path without the host, `/` becomes `-`), `tier`, `verdict`,
  `score_leveraged`, `score_applicable`, `exports_total`, `exports_used`,
  `lib_tag`, `lib_api_hash`, `consumer_imports_hash`, `consumer_files_hash`,
  `consumer_head`,
  `reviewed_at`, `modules` (the consumer modules that import it), `issues`,
  `review_of` (a deeper HTML report), `supersedes` (the commit that last
  changed a replaced body), `status` (complete or partial).
- **Freshness.** Library side: the newest tag and the hash of the `go doc -all`
  surface of the imported packages. Consumer side: the sorted import lines, and
  the diff since `consumer_head` filtered to lines that call the library's
  package qualifiers (`consumer_files_hash`, the hash of the importing files at
  stamp time, is the fallback when that commit is gone). States:
  FRESH, STALE-LIB, STALE-IMPORTS, STALE-USAGE, UNREACHABLE-BASE. Commit SHAs
  are provenance only.
- **Coverage ledger.** Every full report lists every exported top-level
  declaration of the imported packages as used, not applicable (with a reason)
  or recommended. `check` fails a tier A report that does not account for all
  of them and does not declare `coverage: partial`.
- **Nothing leaves history.** When a stub replaces a long report, `supersedes`
  names the commit of the old body; the body itself stays recoverable in git.

## Pareto Breakdown

### The 1% → 51%: a contract, a table, the skill, the runbook, the templates (5.6 h, P1 to P5)

**P1 to P5.** After these five tasks the skill behaves differently in every
project, without any script: full reports only for imported libraries, a
justified stub for the rest, written from the adopt-when table, with a coverage
ledger in every full report. One owner decision sits here: the stub becomes the
default for an unused library without a signal.

### The 4% → 64%: one tool makes the sweep mechanical (7.0 h, P6 to P11)

**P6 to P11.** `libs.sh` validates headers, triages a project or the whole
fleet, writes stubs, builds the dossier and the briefs, decides freshness in
seconds and generates the index. The index is never hand-built again.

### The 20% → 80%: proven and wired (4.8 h, P12 to P16)

**P12 to P16.** The roll-up reads old and new reports. The citation gate ships
once. Evals prove the triage gate changes behavior. A measured pilot with
acceptance numbers runs before the fleet adopts it. Wiring makes it findable.

### The other 20% → 100%: library-policy slice and Indexer (11.6 h, P17 to P27)

**P17 to P26** move detection and policy into library-policy, in a parallel
session on another repository: clean machine output, the inventory from `meta`,
the import table with newest tag and lag, relevance-gated recommendations built
from the adopt-when table, rules for the 8 missing libraries, a toolsdk
provider, release and rollout. **P27** lets the Indexer aggregate verdicts.

## Comprehensive Plan: Level 1 (30 to 100 min each, ALL TODOs, sorted)

Sorted by importance, impact, effort and customer value. "Gate" names the task
whose outcome must exist first. Track A is this repo (T240); Track B is the
library-policy repo (T241) and runs beside it; Track C is the `index` repo
(T242).

| #   | Task                                                                                                                                             | TODO ref | Impact | Effort   | Customer value (Lars using his skills)                                                       | Gate                |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------ | -------- | ------ | -------- | -------------------------------------------------------------------------------------------- | ------------------- |
| P1  | Contract and data model: tier rule, sweep set, verdicts, header schema with hashes, freshness rule, slug rule                                    | T240     | ★★★★★  | S (48m)  | Every later task builds on one contract; it ends four file names per module                  | owner: stub default |
| P2  | `references/adopt-when.md`: 32 rows with concern, search pattern, adopt when, never when, covered by                                             | T240     | ★★★★★  | M (72m)  | A "no" is justified by a tested pattern instead of a fresh guess in every project            | P1                  |
| P3  | `library-deep-dive/SKILL.md` rewrite: triggers, `user-invocable`, first-party branch, triage step, output-path rule                              | T240     | ★★★★★  | M (84m)  | One command replaces the 35-line paste in every project                                      | P1, P2              |
| P4  | `references/fleet-run.md`: step list, budget rule, sub-agent protocol, issue loop with fleet dedup, re-sweep mode                                | T240     | ★★★★☆  | M (84m)  | The 17 runbook lessons become steps a session executes in order                              | P3                  |
| P5  | Report templates in `assets/`: full (with coverage ledger), adoption case, stub, plus three filled examples                                      | T240     | ★★★★★  | S (48m)  | The same shape in every project; "to the max" becomes a count                                | P1, P2              |
| P6  | `scripts/libs.sh` skeleton and `check`: header parser, validation, coverage accounting, `--self-test`                                            | T240     | ★★★★★  | M (72m)  | An invalid report fails a command instead of a review                                        | P5                  |
| P7  | `triage`: sweep set, import fact per nested `go.mod`, STACK.md drift, signals, tag and lag; `--all` ranks the fleet                              | T240     | ★★★★★  | M (72m)  | The first step of every sweep is one command; the fleet shows which project needs work       | P2, P6              |
| P8  | `stub`: script-written stubs with evidence, carry-forward of an older verdict, refusal on any signal                                             | T240     | ★★★★★  | M (72m)  | Most of the 32 reports per project cost no model time (27 of 32 on the pilot)                | P5, P7              |
| P9  | `brief` with the dossier: library facts once per tag, cached; briefs outside the repository                                                      | T240     | ★★★★☆  | M (84m)  | A library is researched once per version, not 51 times; sub-agents get facts, not arithmetic | P2                  |
| P10 | `fresh` with `--stamp` and `--plan`: content hashes and usage-line diff decide; the work list for the model                                      | T240     | ★★★★★  | M (84m)  | Re-checking an unchanged project costs seconds and stays quiet under the daemon              | P6, P9              |
| P11 | `index`: the generated `docs/review/libs/index.html` from the headers, spliced into the dashboard template                                       | T240     | ★★★★★  | S (36m)  | The index is never hand-built; the kit row matches what is generated                         | P6, P10             |
| P12 | `rollup`: library by projects and verdict, least-used capabilities, open issue by citing reports; old and new reports                            | T240     | ★★★★★  | S (48m)  | The collective-improvement list exists after the first run                                   | P6                  |
| P13 | Citation gate once: extend the kit's `check-report-citations.sh` (cross-repo roots, en-dash, self-test), re-vendor                               | T240     | ★★★☆☆  | S (48m)  | Ends the 21-copies class at its source (runbook item 8)                                      | none                |
| P14 | Evals: trigger set with near-misses, pairing probes, with and without run, doctrine protocol, stub truthfulness                                  | T240     | ★★★★★  | M (84m)  | The triage gate is proven to change behavior, not assumed                                    | P3, P5, P7 to P11   |
| P15 | Measured pilot on business-networking (5 of 32 imported): full run, gates, injection tests, before and after numbers                             | T240     | ★★★★★  | M (72m)  | The plan's claims are measured once before the fleet adopts them                             | P13, P14            |
| P16 | Wiring: README, FEATURES, CHANGELOG, AGENTS §5.5, TODO rows, one cross-repo row for the private copies                                           | T240     | ★★★☆☆  | XS (36m) | A fresh session can find and trigger the new mode                                            | P15                 |
| P17 | library-policy: machine outputs carry no banner on stdout without `--quiet`; BDD spec                                                            | T241     | ★★★☆☆  | XS (36m) | Every `--output json` consumer can pipe straight into a parser                               | none                |
| P18 | library-policy: first-party inventory from `meta` (`lib` tag to module roots), compiled-in fallback                                              | T241     | ★★★★☆  | XS (36m) | The library list has one source; the paste cannot drift again                                | none                |
| P19 | library-policy: import table per nested `go.mod` (requires, imported packages) as go-finding findings                                            | T241     | ★★★★★  | M (84m)  | "Do we use X?" becomes a 30 ms fact for all 208 repos                                        | P18                 |
| P20 | library-policy: newest tag per module (semver, per train), lag, unused sibling sub-modules as candidates                                         | T241     | ★★★★☆  | M (84m)  | Version lag shows in the standard scan instead of a hand-written table                       | P19                 |
| P21 | library-policy: the single scan (`--adoption`) and the all-projects run emit the table                                                           | T241     | ★★★★☆  | S (48m)  | The 6-hour timer keeps the matrix current with no agent                                      | P20                 |
| P22 | library-policy: relevance-gated first-party recommendations built from the adopt-when table, Info findings                                       | T241     | ★★★★☆  | M (84m)  | "66 of 68 missing" becomes the handful of real candidates                                    | P2, P18             |
| P23 | library-policy: rules for the 8 uncovered prompt libraries, Because texts with cited evidence                                                    | T241     | ★★★☆☆  | M (72m)  | The gap between the prompt (32) and the policies (24) closes                                 | P18                 |
| P24 | library-policy: toolsdk provider registration and the BuildFlow blank import                                                                     | T241     | ★★★★☆  | M (96m)  | The policies reach the standard gate of every BuildFlow-covered repo                         | P20                 |
| P25 | library-policy: release (go-release) once P22 and P23 have landed too, module proxy check, SystemNix input bump, host verification, skill switch | T241     | ★★★★☆  | M (72m)  | The host binary and the skill agree on one version                                           | P22, P23, P24       |
| P26 | library-policy: README, FEATURES, TODO_LIST, AGENTS code map                                                                                     | T241     | ★★☆☆☆  | XS (36m) | The next session there finds the new surface without archaeology                             | P25                 |
| P27 | (repo: index) Indexer aggregates verdicts from the headers into `LIB_REVIEWS_SUMMARY.md`                                                         | T242     | ★★☆☆☆  | S (48m)  | One page shows every project's verdicts and stale counts                                     | P6                  |

27 tasks, 1,740 minutes (29.0 h): 1,044 minutes in Track A (336 in the 1% tier,
420 in the 4% tier, 288 in the 20% tier), 696 in the last tier. Estimates are
caps. P7, P10, P22 and P23 are the least certain (plus or minus half): each
pattern and each hash rule needs a calibration pass on real projects.

## Fine Breakdown: Level 2 (at most 12 min each, ALL tasks, sorted by parent priority)

Subtask ids are `P#.step`. Execute in table order inside a parent; parents in
P1 to P27 order, except where the Gate column of Level 1 holds a parent back.

| ID    | Subtask                                                                                                                                                                                                                                                                                                             | Est | Output or done-criterion                        |
| ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --- | ----------------------------------------------- |
| P1.1  | Write the tier rule (A imported, B not imported with a signal or a STACK.md entry, C otherwise) and the sweep-set rule (32 named libraries, `meta`-tagged libraries with a signal, STACK.md entries)                                                                                                                | 12m | Rule text in the contract                       |
| P1.2  | Define the verdict vocabulary and the header schema (`contract`, `module`, `slug`, `tier`, `verdict`, scores, `exports_total`, `exports_used`, `lib_tag`, `lib_api_hash`, `consumer_imports_hash`, `consumer_files_hash`, `consumer_head`, `reviewed_at`, `modules`, `issues`, `review_of`, `supersedes`, `status`) | 12m | One YAML example                                |
| P1.3  | Write the freshness rule: newest tag and API hash on the library side, import lines and usage-relevant diff lines on the consumer side, SHAs as provenance only; cite the cadence numbers                                                                                                                           | 12m | Rule text                                       |
| P1.4  | Define the slug rule (module path without the host, `/` becomes `-`) and map it over the 35 prompt entries, including the four names `httputil/server_timing` has today                                                                                                                                             | 12m | Slug table, one name per module                 |
| P2.1  | Collect the flip-trigger and RECONSIDER-WHEN lines per library from the existing reports into `~/.cache/libs-sweep-plan/v2/flip-triggers.txt`                                                                                                                                                                       | 12m | File with line counts per library               |
| P2.2  | Rows for the 12 libraries with 48 or more reports: concern, what it replaces, adopt when, never when, covered by (another first-party module that provides the concern)                                                                                                                                             | 12m | 12 rows                                         |
| P2.3  | Rows for the other 20 prompt libraries from each README, `go.mod` and flip-trigger lines                                                                                                                                                                                                                            | 12m | 32 rows in total                                |
| P2.4  | Signals as `rg` patterns with a false-positive note and an exclusion class (own repo, forks, archived, workspace copies, libraries that implement the concern); run each over `~/projects` and record the counts per row                                                                                            | 12m | 32 patterns with counts                         |
| P2.5  | Provenance column (reports and README versions each row rests on); pointer to stack-selection by skill name for the declared-but-not-imported case                                                                                                                                                                  | 12m | Provenance filled                               |
| P2.6  | `dprint fmt`; `bash scripts/check-skills.sh`; file at most 300 lines                                                                                                                                                                                                                                                | 12m | Exit 0                                          |
| P3.1  | Map the current file: keep Phases 0 to 8, move lines 212 to 373 (Fleet Runs) to the runbook (P4, same sitting); record `wc -l` = 373                                                                                                                                                                                | 12m | Section map                                     |
| P3.2  | Frontmatter: trigger phrases ("libs sweep", "use my SDKs and libraries to the max", "docs/review/libs", "SUPERBLY"), `user-invocable: true`; drop the context7 entries from `allowed-tools`                                                                                                                         | 12m | New frontmatter                                 |
| P3.3  | Add the branch: a first-party library (checkout under `~/projects`) reads its dossier; a third-party library keeps the web research path; the Context7 step runs only when an MCP docs server is configured                                                                                                         | 12m | Branch section                                  |
| P3.4  | Add the triage step: `bash scripts/libs.sh triage` (the `rg` fact until library-policy ships the table) decides tier and template; a signal hit or a STACK.md entry never yields a stub                                                                                                                             | 12m | Triage section                                  |
| P3.5  | Output-path rule: one library asked for by name keeps the deep-dive HTML under `docs/research`; a sweep writes `docs/review/libs/<slug>.md` and links a deeper report instead of copying it                                                                                                                         | 12m | Rule in the skill                               |
| P3.6  | Replace the Fleet Runs block with a pointer to `references/fleet-run.md`; at most 300 lines                                                                                                                                                                                                                         | 12m | `wc -l` at most 300                             |
| P3.7  | Run `bash scripts/check-skills.sh`, then `--signal` and `--triggers`; quote the exit codes; fix what they name                                                                                                                                                                                                      | 12m | Exit 0                                          |
| P4.1  | Create `references/fleet-run.md` with a table of contents; carry the 17 runbook lessons from the P3.1 snapshot                                                                                                                                                                                                      | 12m | File exists, 17 lessons present                 |
| P4.2  | Step list: triage, stubs, briefs, sequential groups, orchestrator-stamped facts, `check`, citation gate, `stamp`, index, issue loop; each step names its command                                                                                                                                                    | 12m | Numbered steps                                  |
| P4.3  | Budget rule: 90 minutes of orchestrator time per project sweep; unfinished reports carry `status: partial` and the index shows them; sub-agent groups of at most 3, one group at a time                                                                                                                             | 12m | Budget section                                  |
| P4.4  | crush sub-agent protocol: `agent_send` to resume, the brief path as the prompt body, stop and ask at the first provider failure                                                                                                                                                                                     | 12m | Protocol section                                |
| P4.5  | Lesson-to-mechanism map: each of the 17 lessons names the subcommand or check that enforces it, or "manual" with the reason; lesson 8 names the kit's citation script                                                                                                                                               | 12m | 17-row table                                    |
| P4.6  | Issue loop with fleet dedup: open issues come from the dossier, cite before filing, verify-before-filing and github-voice, `issues:` in the header                                                                                                                                                                  | 12m | Issue loop section                              |
| P4.7  | Re-sweep and headless mode (`fresh --plan` work list; `crush run` without `agent_dispatch`), main-workspace rule, retirement rule for private copies; `dprint fmt`; `bash scripts/check-skills.sh`                                                                                                                  | 12m | Exit 0, file at most 300 lines                  |
| P5.1  | `assets/libs-report-full.md`: header and sections (bottom line, sub-modules, usage today, capability coverage table keyed by the dossier's exported symbols, gaps, version currency, fleet argument, ranked opportunities, verify block, re-review history)                                                         | 12m | Template file                                   |
| P5.2  | `assets/libs-report-candidate.md` (tier B) and `assets/libs-report-stub.md` (tier C: absence evidence with command and result, signals checked, reason, covered by, flip trigger, open issues line, `supersedes`; 40 lines filled at most)                                                                          | 12m | Two template files                              |
| P5.3  | Three filled examples under `assets/examples/` from existing reports (pim-sync `go-retry` as stub, nextd `go-sse` as candidate, nextd `cmdguard` as full)                                                                                                                                                           | 12m | Three examples that fit the templates           |
| P5.4  | `contract: libs-report/v1` and the "header keys are written by the script" note in each template; `dprint fmt`; `bash scripts/check-skills.sh` (check 20)                                                                                                                                                           | 12m | Exit 0                                          |
| P6.1  | Script header contract: subcommands `triage`, `stub`, `brief`, `fresh`, `check`, `index`, `rollup`; flags `--all`, `--dry-run` (default for any write), `--write`, `--self-test`; exit 0 ok, 1 invalid or stale, 2 usage                                                                                            | 12m | Header written                                  |
| P6.2  | Header parser (awk, no jq): quoted values, lists, missing keys                                                                                                                                                                                                                                                      | 12m | Parser runs on the P5 examples                  |
| P6.3  | `check`: every missing or invalid key with `file:line`; slug equals the file name; verdict in the vocabulary; tier C without scores; tier A with coverage counts                                                                                                                                                    | 12m | `--check` passes on the P5 examples             |
| P6.4  | Coverage accounting: a tier A report's capability table accounts for every exported symbol of the imported packages, or declares `coverage: partial` with a reason                                                                                                                                                  | 12m | A short table fails with the missing names      |
| P6.5  | Fixture tree and `--self-test`: three valid and three invalid reports, exit codes asserted                                                                                                                                                                                                                          | 12m | Self-test exit 0                                |
| P6.6  | shfmt, shellcheck, bash-tool compliance pass (`rg -n` only, no `xargs`, here-strings instead of a pipe into `grep -q`, inherited `out` unset)                                                                                                                                                                       | 12m | All exit 0                                      |
| P7.1  | Sweep set: the 32 named libraries, plus `meta list --format json` names tagged `lib` with a signal (fallback `~/projects/*/go.mod`), plus the STACK.md entries                                                                                                                                                      | 12m | Set printed for one project                     |
| P7.2  | Import fact per nested `go.mod` (depth at most 2): module path, require version, imported packages, import sites with `file:line`; a project without a `go.mod` prints one line and exits 0                                                                                                                         | 12m | Table matches an rg check on nextd              |
| P7.3  | STACK.md: entries read from "Chosen foundation"; declared but not imported is listed as drift, never tier C                                                                                                                                                                                                         | 12m | Drift row on a project with STACK.md            |
| P7.4  | Signals from the adopt-when table; tier proposal with its reason per library                                                                                                                                                                                                                                        | 12m | Tier column filled                              |
| P7.5  | Library tag: newest tag in the library checkout (semver, per train) and the pinned version; lag                                                                                                                                                                                                                     | 12m | Lag printed for go-retry                        |
| P7.6  | `--all`: one row per project (imported, declared, signal counts, reports, stale when known), ranked; `--self-test` on fixtures                                                                                                                                                                                      | 12m | Fleet table saved under the cache directory     |
| P8.1  | Generate from the table: header, absence evidence (command and result), signals checked (pattern and no hit), reason, covered by, flip trigger, open issues line                                                                                                                                                    | 12m | Stub printed for one library                    |
| P8.2  | Carry forward: an existing report's verdict, reason and issue references; `supersedes` holds the commit that last changed the replaced body; a report with a non-canonical file name is renamed with `git mv` first, so its history stays                                                                           | 12m | Stub replaces a copied long report in a fixture |
| P8.3  | Refusal: a signal hit or a STACK.md entry returns exit 1 with the tier B hint; no stub is written                                                                                                                                                                                                                   | 12m | Exit 1 on the nextd go-sse case                 |
| P8.4  | `--dry-run` prints the file; `--write` only inside the named project; no other repository is touched                                                                                                                                                                                                                | 12m | Write outside a project is refused              |
| P8.5  | `--self-test`: fresh project, existing long report, signal hit                                                                                                                                                                                                                                                      | 12m | Self-test exit 0                                |
| P8.6  | shfmt, shellcheck; dry run on business-networking; stub count recorded                                                                                                                                                                                                                                              | 12m | Count in the plan's errata                      |
| P9.1  | Dossier contract: `~/.cache/libs-dossier/<lib>/<tag>.md`, facts-only banner, one `go doc -all` per exported package, regenerated only when the tag changes                                                                                                                                                          | 12m | Dossier for go-retry                            |
| P9.2  | Sub-modules (nested `go.mod`), exported packages, exported top-level declarations counted, `lib_api_hash`                                                                                                                                                                                                           | 12m | Counts match the plan's three numbers           |
| P9.3  | README headings, CHANGELOG `[Unreleased]`, open TODO headings, open issues (`gh issue list --json` through a retrying wrapper)                                                                                                                                                                                      | 12m | Sections rendered                               |
| P9.4  | Brief: dossier plus the consumer's import sites, the previous report's open gaps and the issues to cite; written under `~/.cache/libs-sweep/<project>/briefs/`, never inside the repository                                                                                                                         | 12m | Brief for nextd cmdguard                        |
| P9.5  | Dispatch line printed: label, provider `zai`, model `glm-5.3-flash`, brief path                                                                                                                                                                                                                                     | 12m | Dispatch line printed                           |
| P9.6  | `--self-test` on a fixture repository; timing on go-retry and go-cqrs-lite (targets 5 s and 30 s)                                                                                                                                                                                                                   | 12m | Times recorded                                  |
| P9.7  | shfmt, shellcheck                                                                                                                                                                                                                                                                                                   | 12m | Exit 0                                          |
| P10.1 | Contract and states: FRESH, STALE-LIB, STALE-IMPORTS, STALE-USAGE, UNREACHABLE-BASE                                                                                                                                                                                                                                 | 12m | Header written                                  |
| P10.2 | Library side: dossier of the newest tag; when HEAD differs from the tag, the working-tree API hash is reported as "unreleased", not as stale                                                                                                                                                                        | 12m | Unreleased note on go-retry                     |
| P10.3 | Consumer side: import-line hash; diff from `consumer_head` filtered to lines that call the library's package qualifiers; file-hash fallback when that commit is gone                                                                                                                                                | 12m | A changed call is detected                      |
| P10.4 | `--plan`: the ordered work list for the model (stale reports, reasons, changed files, brief paths)                                                                                                                                                                                                                  | 12m | List printed                                    |
| P10.5 | `--stamp`: dated re-verification line in errata style; the header's hashes and `reviewed_at` rewritten; the reviewed text untouched                                                                                                                                                                                 | 12m | Stamp written once                              |
| P10.6 | `--self-test` on a temporary library and consumer pair: unrelated edit stays FRESH; a changed call is STALE-USAGE and names the file; a new import is STALE-IMPORTS; an API change is STALE-LIB                                                                                                                     | 12m | Self-test exit 0                                |
| P10.7 | shfmt, shellcheck                                                                                                                                                                                                                                                                                                   | 12m | Exit 0                                          |
| P11.1 | Rows: slug, library, tier, verdict, coverage, tag, lag, reviewed date, freshness; stat cards; one line for first-party libraries outside the sweep set                                                                                                                                                              | 12m | Table and cards render                          |
| P11.2 | Splice into the vendored dashboard template; the kit's variant-assignments row gains the generated index; re-vendor; write only on change                                                                                                                                                                           | 12m | Index written from a copied project directory   |
| P11.3 | `--self-test`; `splice-report.sh --lint-report` on the output; the index SHA-256 printed for the screenshot note (the screenshot stays a manual Phase 8 step)                                                                                                                                                       | 12m | All exit 0                                      |
| P12.1 | Contract: reads new headers and old free-text reports (verdict line, version line); unparsable files are skipped and counted                                                                                                                                                                                        | 12m | Header written                                  |
| P12.2 | Tables: library by projects and verdict; least-used exported capabilities (from coverage ledgers); open issue by citing reports                                                                                                                                                                                     | 12m | Three tables printed                            |
| P12.3 | `--self-test` on a three-project fixture; run over all projects; first roll-up saved under `~/.cache/libs-sweep-plan/v2/`                                                                                                                                                                                           | 12m | Roll-up saved                                   |
| P12.4 | shfmt, shellcheck; findings written to this plan's errata                                                                                                                                                                                                                                                           | 12m | Errata updated                                  |
| P13.1 | Read the kit's `check-report-citations.sh`; diff three private copies (art-dupl, invoices, crm); list the gaps (cross-repo `<lib>/path:line`, en-dash ranges, exit-code gate, self-test)                                                                                                                            | 12m | Gap list                                        |
| P13.2 | Extend the canonical script (`--roots name=dir,...`, en-dash ranges) and add `--self-test` with hermetic probes (missing file, line out of range, cross-repo resolve, en-dash)                                                                                                                                      | 12m | Self-test exit 0                                |
| P13.3 | `./scripts/sync-html-kit.sh` (re-vendor every consumer); `bash scripts/check-skills.sh` (check 21); `splice-report.sh --self-test`                                                                                                                                                                                  | 12m | All exit 0                                      |
| P13.4 | Run on two real reports with cross-repo citations (pim-sync, nextd); every citation resolves or is listed; exit codes recorded                                                                                                                                                                                      | 12m | Run log                                         |
| P14.1 | Trigger set: 10 should-trigger queries (the paste's phrases included) and 10 near-misses (stack-selection, go-ecosystem-upgrade, code-quality-scan, how-to-golang)                                                                                                                                                  | 12m | 20 queries saved                                |
| P14.2 | Two fresh-session probes for the pairing question (single-library deep dive against the sweep), saved under `library-deep-dive/evals/`                                                                                                                                                                              | 12m | Probes saved                                    |
| P14.3 | With and without run on one project prompt; `output.md` and `grading.json` with evidence quotes                                                                                                                                                                                                                     | 12m | Artifacts on disk                               |
| P14.4 | Doctrine eval (triage flips verdicts): three runs per arm, old-skill arm from git, one cross-model arm (`scripts/run-eval.sh --old-skill --model`); the cross-model provider follows the owner's fallback rule                                                                                                      | 12m | Runs persisted                                  |
| P14.5 | Independent grader pass; the grader re-runs every stub's signal commands (stub truthfulness)                                                                                                                                                                                                                        | 12m | Grading recorded                                |
| P14.6 | Improve from failures; one re-run of the failed assertions                                                                                                                                                                                                                                                          | 12m | Re-run persisted                                |
| P14.7 | Persist every artifact under `evals/iteration-N/`; `bash scripts/check-skills.sh --triggers` (handoffs: stack-selection, verify-before-filing, github-voice, go-ecosystem-upgrade, library-policy)                                                                                                                  | 12m | Exit 0                                          |
| P15.1 | Baseline of business-networking (5 of 32 imported): reports, lines and verdicts from its 2026-12-22 sweep                                                                                                                                                                                                           | 12m | Baseline table                                  |
| P15.2 | Full run with the scripts: triage, stubs, briefs, sequential groups                                                                                                                                                                                                                                                 | 12m | Reports written                                 |
| P15.3 | Gates: `check`, citation gate, `index`, `fresh --stamp`; all exit 0                                                                                                                                                                                                                                                 | 12m | Exit codes recorded                             |
| P15.4 | Injection tests: one unrelated edit stays FRESH; one changed library call flags exactly that report; timed, no model call                                                                                                                                                                                           | 12m | Two results and a time                          |
| P15.5 | Numbers against the baseline (full reports, lines, wall time, coverage accounting); screenshot of the index with the vision check                                                                                                                                                                                   | 12m | Table in the pilot note                         |
| P15.6 | One `crush run` of the headless re-sweep; pilot note and every deviation in this plan's errata                                                                                                                                                                                                                      | 12m | Errata section updated                          |
| P16.1 | README and FEATURES rows for library-deep-dive; CHANGELOG entry under `[Unreleased]`; AGENTS §5.5 entry (library-policy, stack-selection, go-ecosystem-upgrade, verify-before-filing, github-voice)                                                                                                                 | 12m | Rows current                                    |
| P16.2 | TODO_LIST: flip T240 as tasks land; one cross-repo row that retires the private citation-sweep copies and index builders, with the inventory as evidence; `docs-gates freshness . --pre-flight` on each edited row                                                                                                  | 12m | Pre-flight SAFE                                 |
| P16.3 | ROADMAP checked for duplicates; commit with a detailed message; push only on the owner's ask                                                                                                                                                                                                                        | 12m | Commit made                                     |
| P17.1 | Find the banner prints (`cmd/library-policy/internal/consts/messages.go`, `messages_enhanced.go`, `cli/command_scan.go`); send them to stderr unless `--output text`                                                                                                                                                | 12m | Diff                                            |
| P17.2 | BDD spec in `cli/command_test.go`: json, yaml, sarif, csv and jsonl on stdout parse without `--quiet`                                                                                                                                                                                                               | 12m | Spec green                                      |
| P17.3 | `buildflow` in library-policy; CHANGELOG line; commit                                                                                                                                                                                                                                                               | 12m | Commit made                                     |
| P18.1 | Read `meta list --format json`, keep the names tagged `lib`, map each to its module roots from the repo's `go.mod` files; fall back to the compiled-in list when `meta` is unavailable                                                                                                                              | 12m | Inventory function                              |
| P18.2 | BDD spec with a fixture meta JSON; sub-modules deduplicated to their owning repo                                                                                                                                                                                                                                    | 12m | Spec green                                      |
| P18.3 | Add `--show-first-party` (inventory table); compare the count with `meta list` (80 on 2026-12-22)                                                                                                                                                                                                                   | 12m | Counts equal                                    |
| P19.1 | Schema: per consumer nested `go.mod` the module path, directory, requires (path, version, first-party flag) and imported first-party package count                                                                                                                                                                  | 12m | Type written                                    |
| P19.2 | Nested `go.mod` discovery (vendor, testdata and fixture trees excluded by config); runs on go-cqrs-lite (30+ modules)                                                                                                                                                                                               | 12m | Modules listed                                  |
| P19.3 | Requires per module (direct and indirect) and first-party imports per module from the scanner's existing import facts; counts match an rg check                                                                                                                                                                     | 12m | Parsed and checked                              |
| P19.4 | Rows as go-finding findings (Info, rule `first-party/import`) plus a Report; `Validate()` green                                                                                                                                                                                                                     | 12m | Findings validate                               |
| P19.5 | BDD specs: single module, nested modules, no first-party dependency                                                                                                                                                                                                                                                 | 12m | Specs green                                     |
| P19.6 | Text and markdown through go-output; JSON with `json.Deterministic`                                                                                                                                                                                                                                                 | 12m | Outputs stable                                  |
| P19.7 | Run on nextd, invoices and business-networking; compare with the plan's import counts (14, 7, 5 of 32); `buildflow`; CHANGELOG; commit                                                                                                                                                                              | 12m | Comparison table and commit                     |
| P20.1 | Newest tag per first-party module: local checkout tags, semver-sorted, per-train prefixes (`subdir/v*`); fallback `go list -m -versions`                                                                                                                                                                            | 12m | Tags resolve                                    |
| P20.2 | Lag: pinned against newest (behind count; major, minor or patch)                                                                                                                                                                                                                                                    | 12m | Lag printed                                     |
| P20.3 | Sub-module coverage: sibling sub-modules of an imported library that the consumer does not use, as candidate rows                                                                                                                                                                                                   | 12m | Candidates listed                               |
| P20.4 | Severities: behind a major is Warning, behind minor or patch is Info                                                                                                                                                                                                                                                | 12m | Severities assigned                             |
| P20.5 | BDD specs for the sort pitfalls (`v1.9.0` against `v1.27.2`, per-train tags)                                                                                                                                                                                                                                        | 12m | Specs green                                     |
| P20.6 | JSON and SARIF round-trip tests for the new rule ids                                                                                                                                                                                                                                                                | 12m | Tests green                                     |
| P20.7 | `buildflow`; CHANGELOG; commit                                                                                                                                                                                                                                                                                      | 12m | Commit made                                     |
| P21.1 | Single scan: `--adoption` prints the table in the chosen `--output`                                                                                                                                                                                                                                                 | 12m | Flag works                                      |
| P21.2 | All-projects run (`fleet --output json`): per-repo rows; the evidence file gains an `adoption` section (the merge stays backward-compatible)                                                                                                                                                                        | 12m | Rows written                                    |
| P21.3 | BDD for that output in the `fleet_discovery_bdd_test.go` pattern; `--no-record` path covered                                                                                                                                                                                                                        | 12m | Spec green                                      |
| P21.4 | Run it with `--no-record` over `~/projects`; runtime and row counts recorded                                                                                                                                                                                                                                        | 12m | Run log                                         |
| P22.1 | Take the adopt-when table (P2) as the spec: one draft gate per row (module signal, API-name signal or hand-rolled pattern)                                                                                                                                                                                          | 12m | 32 drafts                                       |
| P22.2 | Gate the module and API signals with `WhenAnyPresent` in `policies/ecosystem.go`                                                                                                                                                                                                                                    | 12m | Gates compile                                   |
| P22.3 | Hand-rolled patterns as content gates, each with its false-positive note from the table (retry loop, `text/event-stream`, ETag handling, temp-file rename write)                                                                                                                                                    | 12m | Signals fire on fixtures                        |
| P22.4 | Emit Info findings with the matched evidence (`file:line`) and a "use X" message                                                                                                                                                                                                                                    | 12m | Findings render                                 |
| P22.5 | Gate-matrix tests in the `TestComboSignals_Hygiene` pattern; measure noise on business-networking before (66 of 68) and after                                                                                                                                                                                       | 12m | Numbers recorded                                |
| P22.6 | Bulk self-scan with `scripts/self-scan-siblings.sh`; triage each new finding (fix it, or exclude it with a reason)                                                                                                                                                                                                  | 12m | Triage table                                    |
| P22.7 | `buildflow`; CHANGELOG; commit                                                                                                                                                                                                                                                                                      | 12m | Commit made                                     |
| P23.1 | For go-business-rules, go-codec, go-htmx and go-daemon: read README and `go.mod`, write the category and the adopt-when signal                                                                                                                                                                                      | 12m | Four drafts                                     |
| P23.2 | Same for go-aichat, go-rating, go-birthday and go-credentials-store                                                                                                                                                                                                                                                 | 12m | Four drafts                                     |
| P23.3 | Write the policy entries with Because texts that make no unverified external claim (the ADR-0009 rule; cite the local checkout)                                                                                                                                                                                     | 12m | Eight entries                                   |
| P23.4 | Tests: each entry fires on a positive fixture and stays silent on a negative one                                                                                                                                                                                                                                    | 12m | Tests green                                     |
| P23.5 | Regenerate `docs/banned-libraries.md` with gendoc; review the diff                                                                                                                                                                                                                                                  | 12m | Doc current                                     |
| P23.6 | `buildflow`; CHANGELOG; commit                                                                                                                                                                                                                                                                                      | 12m | Commit made                                     |
| P24.1 | Add a provider package: `toolsdk.Register(Spec{Name: "library-policy", Trigger: OnGoModule(), ModuleFanOut: true, Detect: ...})`                                                                                                                                                                                    | 12m | Package compiles                                |
| P24.2 | Adapt the scanner as a `finding.Detector` (pure Go; `HealthCheck` is an explicit no-op)                                                                                                                                                                                                                             | 12m | Detector compiles                               |
| P24.3 | Read the working directory from `finding.WorkingDirFromContext(ctx)`, never the process CWD                                                                                                                                                                                                                         | 12m | No process-CWD read left                        |
| P24.4 | Detect-only spec (no Repair); a registration test proves the spec is valid                                                                                                                                                                                                                                          | 12m | Test green                                      |
| P24.5 | BDD: the provider detects a banned import in a fixture module and emits import findings                                                                                                                                                                                                                             | 12m | Spec green                                      |
| P24.6 | BuildFlow: blank import in `tools/providers/sdk_imports.go` plus the `go.mod` require; `buildflow list providers` names `library-policy`                                                                                                                                                                            | 12m | Provider listed                                 |
| P24.7 | Plain `buildflow` in library-policy and in one consumer; Info findings must not trip the exit-69 gate                                                                                                                                                                                                               | 12m | Exit codes recorded                             |
| P24.8 | Commit both repos with detailed messages                                                                                                                                                                                                                                                                            | 12m | Two commits                                     |
| P25.1 | Load the go-release skill; pre-release verification (tests, lint, flake check)                                                                                                                                                                                                                                      | 12m | Verification green                              |
| P25.2 | CHANGELOG cut and annotated tag; push the tag; module proxy and pkg.go.dev check                                                                                                                                                                                                                                    | 12m | Version visible                                 |
| P25.3 | `go get` the new version in a scratch consumer; `go test` there                                                                                                                                                                                                                                                     | 12m | Consumer builds                                 |
| P25.4 | SystemNix: `nix flake lock --update-input library-policy --refresh`; vendorHash repair through `buildflow -s nix-hash-fix --fix` when needed                                                                                                                                                                        | 12m | Input bumped                                    |
| P25.5 | After the host switch: verify `library-policy --version`; switch the skill's `triage` to `library-policy . --adoption --output json` when the binary has the flag, `rg` as fallback                                                                                                                                 | 12m | Skill reads the table                           |
| P25.6 | Record the rollout in this plan's errata; flip the T241 row                                                                                                                                                                                                                                                         | 12m | Rows current                                    |
| P26.1 | README: import table, gated recommendations, provider note                                                                                                                                                                                                                                                          | 12m | README current                                  |
| P26.2 | FEATURES rows; close the TODO_LIST rows this work satisfies                                                                                                                                                                                                                                                         | 12m | Rows current                                    |
| P26.3 | AGENTS code map entries for the new files                                                                                                                                                                                                                                                                           | 12m | Map current                                     |
| P27.1 | Read how the Indexer consumes `docs/review/libs/index.html` today (symlink and summary)                                                                                                                                                                                                                             | 12m | Notes                                           |
| P27.2 | `LIB_REVIEWS_SUMMARY.md`: per project counts by verdict and tier plus stale count, parsed from the headers                                                                                                                                                                                                          | 12m | Summary generated                               |
| P27.3 | Test with a fixture project tree                                                                                                                                                                                                                                                                                    | 12m | Test green                                      |
| P27.4 | Run the Indexer; verify the summary; commit in the `index` repo                                                                                                                                                                                                                                                     | 12m | Commit made                                     |

145 subtasks, all at most 12 min. Total estimated: 1,740 min (29.0 h).

## Deferred until the owner answers

- **Back-fill of the ~1,150 existing reports** (owner question 3): a `backfill`
  subcommand that derives the header from table-style and prose-style old
  reports, dry-run first, applied on one project, coverage measured. Five
  sub-tasks, 60 min. Not counted above: with it the plan sits exactly at the
  150 sub-task cap, so it runs as its own sitting once answered.
- **Screenshot guard script** (v1 P21.1): dropped. Phase 8 stays manual and
  `index` prints the SHA-256 for the note.
- **Unattended refresh chain script** (v1 P8): dropped. `fresh --plan` prints
  the work list; the runbook's headless mode runs the audits.

## Acceptance: the pilot must show

| # | Must hold on business-networking after P15                                                                                          | Fails the plan if                                       |
| - | ----------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| 1 | Full reports equal the imported libraries (5) plus the tier B candidates; every other library is a stub                             | A full report for a library the project does not import |
| 2 | Model-written lines (full reports and adoption cases) fall under 45% of the baseline's 2,010 lines; stubs are script-written        | The volume did not move                                 |
| 3 | `fresh` on an unchanged tree with a warm dossier cache: every report FRESH, under 60 s, no model call                               | A model call or a stale flag on an unchanged tree       |
| 4 | Injection: one changed library call flags exactly that report and names the file; one unrelated edit flags nothing                  | A missed change or a false flag                         |
| 5 | Every full report accounts for 100% of the exported symbols of its imported packages, or declares `coverage: partial` with a reason | Silent gaps in the ledger                               |
| 6 | `check`, citation gate and `index` exit 0; a second `index` run changes no byte                                                     | A gate that does not gate, or a non-idempotent index    |
| 7 | Every stub carries its signal commands and their empty result; the grader re-ran them                                               | A "no" without evidence                                 |

## Risks and their mitigations

| Risk                                                                                         | Mitigation                                                                                                            |
| -------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| A signal misses a real need, so a stub says "no concern" wrongly                             | The stub prints the commands and their result; any later finding rewrites it; `check` refuses a stub without evidence |
| A signal fires too often (the health route literal hits 51 directories, the word backoff 88) | P2.4 calibrates each pattern on real projects and records the false positives; "covered by" exempts bridged cases     |
| The pattern table and library-policy's gates drift apart                                     | The table is the spec (P22.1); when both exist and disagree, library-policy wins and the table gets a fix row         |
| Check 17 (kit variant assignments) fails when the skill links the dashboard template         | P11.2 extends the kit row for the generated index and re-vendors                                                      |
| A provider fails during the eval arms                                                        | House rule: stop and ask after the first failure; no provider switch without the owner                                |
| library-policy lands later than the skill                                                    | The skill works on the `rg` fact; `triage` switches by feature detection (P25.5)                                      |
| Shell traps in the bash tool (xargs block, Go jq, pipefail)                                  | Scripts are files under real bash with system coreutils; P6.6 is the compliance pass; every subcommand self-tests     |
| `libs.sh` outgrows one file                                                                  | Split threshold 800 lines: fleet subcommands move out, the parser to `scripts/lib/`                                   |
| Estimates are too low for P7, P10, P22, P23                                                  | Stated at plus or minus half; the pilot (P15) measures the real numbers before the fleet adopts                       |
| The `overview` API and the Indexer path were read from docs, not run                         | P27.1 runs them first; nothing before P27 depends on them                                                             |

## Owner questions (answer before P1)

1. **Stub default.** For a library the project does not import, with no signal
   and no `STACK.md` entry, is the stub the default (P1 assumes yes), with a
   full report on request?
2. **Release train.** Does the library-policy slice go through the normal
   release now (tag, SystemNix bump, P25), or does the skill keep the `rg`
   triage longer?
3. **Existing reports.** Are the ~1,150 existing reports back-filled by script
   (deferred above), or only re-swept as each project changes?

## Execution graph

```mermaid
flowchart TD
    subgraph A1["Track A, 1%: contract, table, skill, runbook, templates"]
        P1["P1 Contract and data model"]
        P2["P2 Adopt-when table"]
        P3["P3 SKILL.md rewrite"]
        P4["P4 fleet-run.md"]
        P5["P5 Templates"]
    end
    subgraph A4["Track A, 4%: one tool, libs.sh"]
        P6["P6 check"]
        P7["P7 triage"]
        P8["P8 stub"]
        P9["P9 brief and dossier"]
        P10["P10 fresh"]
        P11["P11 index"]
    end
    subgraph A20["Track A, 20%: proven and wired"]
        P12["P12 rollup"]
        P13["P13 Citation gate once"]
        P14["P14 Evals"]
        P15["P15 Measured pilot"]
        P16["P16 Wiring and routing"]
    end
    subgraph B["Track B, other repo: library-policy"]
        P17["P17 Clean machine output"]
        P18["P18 Inventory from meta"]
        P19["P19 Import table"]
        P20["P20 Newest tag and lag"]
        P21["P21 Scan and timer emit it"]
        P22["P22 Gated recommendations"]
        P23["P23 Eight missing libraries"]
        P24["P24 toolsdk provider"]
        P25["P25 Release and rollout"]
        P26["P26 library-policy docs"]
    end
    subgraph C["Track C: index"]
        P27["P27 Indexer"]
    end
    OWNER(["Owner: stub default on?"]) --> P1
    P1 --> P2 --> P3 --> P4
    P1 --> P3
    P1 --> P5 --> P6
    P2 --> P5
    P2 --> P7
    P6 --> P7 --> P8
    P5 --> P8
    P2 --> P9
    P6 --> P10
    P9 --> P10 --> P11
    P6 --> P11
    P6 --> P12
    P13 --> P15
    P3 --> P14
    P5 --> P14
    P7 --> P14
    P8 --> P14
    P11 --> P14 --> P15 --> P16
    P6 --> P27
    P18 --> P19 --> P20 --> P21
    P18 --> P22
    P18 --> P23
    P2 -->|spec for the gates| P22
    P20 --> P24 --> P25 --> P26
    P22 --> P25
    P23 --> P25
    P25 -.->|triage reads the table, rg fallback| P7
```

## Iteration log (v1 to v2)

| v1                                                                                       | v2                                                                                                             |
| ---------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| P1 to P3 (1% tier), P4 to P7 (4%), P8, P9, P20 to P24 (20%), P10 to P19, P25, P26        | P1 to P5, P6 to P11, P12 to P16, P17 to P27; ids renumbered by track                                           |
| Tier B "signal": a policy finding or a hand-rolled pattern, undefined until P15          | P2 adopt-when table; `triage` and `stub` read it (P7, P8)                                                      |
| `libs-fresh.sh` compared `lib_head` with `consumer_head`                                 | `fresh` compares newest tag, API hash, import lines and usage lines (P10)                                      |
| Eight scripts: index, fresh, brief, refresh, dossier, rollup, screenshot-guard, backfill | One `libs.sh`, seven subcommands (P6 to P12); refresh chain, screenshot guard and backfill dropped or deferred |
| Briefs under `docs/review/libs/.briefs/`                                                 | Briefs under `~/.cache/libs-sweep/<project>/briefs/` (P9.4)                                                    |
| Roll-up from new headers only, late                                                      | `rollup` reads old reports too (P12)                                                                           |
| No capability accounting                                                                 | Coverage ledger (P5.1, P6.4)                                                                                   |
| `STACK.md` unread                                                                        | Drift rule (P7.3)                                                                                              |
| Private copies "retired" inside P7                                                       | One cross-repo row with the inventory (P16.2)                                                                  |
| Pilot without pass numbers                                                               | Acceptance table and injection tests (P15)                                                                     |
| 26 tasks, 146 subtasks, 1,752 min                                                        | 27 tasks, 145 subtasks, 1,740 min                                                                              |

Second pass of v2 (same day): `consumer_files_hash` is named as the third
content hash, the pilot baseline is measured (23 reports, 2,010 lines), the
line target counts model-written lines only, P22 no longer waits for P23, and
the graph's edges equal the Gate column.

## Post-plan wiring

- **T240, T241, T242** carry the new task ranges and the `libs.sh` design.
  The pre-flight ran before each edit on the rewritten rows. The first v2
  wording of T240 still bound two unrelated items of the 2026-11-26
  diagram-design report through the words "check" and "three"; audit-all
  counted them as harvested (38 became 36). The row lost both words; the
  final three rows, judged inside a clean `git archive` extraction of
  `d254e92` (the last tree without them), bind nothing and drift nothing,
  and audit-all counts 38 again.
- **Removed:** the first bullet's claim that one pre-flight was enough.
- **Gates after the edit:** see the session's commit message for the exit
  codes of `scripts/check-skills.sh`, `--selftest`, `scripts/check-shell.sh`
  and `docs-gates run .`.
- **Next action:** the owner answers the three questions; then P1.

_Verschlimmbesserung guard: this plan only sorts and decomposes. No skill was
edited, no other repository was touched, no TODO status was flipped._
