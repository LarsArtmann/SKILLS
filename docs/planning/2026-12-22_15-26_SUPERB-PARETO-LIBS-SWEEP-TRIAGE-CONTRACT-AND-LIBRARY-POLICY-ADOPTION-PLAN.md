# SUPERB Pareto Plan: libs sweep v2 (triage, report contract, library-policy slice)

> 2026-12-22 15:26. Input: this session's research on the pasted "Do we
> use/leverage ... SUPERBLY" sweep prompt; `TODO_LIST.md` (57 open rows, none
> for this initiative); `ROADMAP.md` (no related line); the prior plans
> `2026-10-27_21-56_*` and `2026-10-17_00-44_*` (format only). Format: `.md`
> with a mermaid graph per the dispatching prompt (overrides the
> pareto-planning skill's HTML default: the explicit user path wins, flagged
> per the same rule the 2026-10-17, 2026-10-24 and 2026-10-27 plans record).
> Fine-granularity cap: 12 min (user demand, stricter than the skill's 15).

**Created:** 2026-12-22 15:26 CET · Crush agent session (glm-5.4) · backlog basis: session research of 2026-12-22; no TODO_LIST row existed for this initiative (rows T240 to T242 added by this plan).

## The outcome this plan buys

Any project runs the sweep from one command, the deep work goes to the
libraries that project imports, an unchanged project re-checks in seconds
without a model call, and every library gap lands as a ranked issue.

| Result | Measure                                                           | Today (2026-12-22)                   | Target                                                              |
| ------ | ----------------------------------------------------------------- | ------------------------------------ | ------------------------------------------------------------------- |
| R1     | Model-written full reports per project                            | About 22 to 29                       | Equal to the imported libraries (5 to 17 in the 7 sampled projects) |
| R2     | Share of full reports about libraries the project does not import | About two thirds                     | 0                                                                   |
| R3     | Cost of re-checking an unchanged project                          | A model re-review                    | Under 1 minute, scripts only                                        |
| R4     | Starting the sweep                                                | A 35-line paste with a drifting list | `/user:library-deep-dive`, list from `meta`                         |
| R5     | Where "should we use X" is answered                               | Inside each sweep                    | In the standard scan, plus a ranked issue list                      |

Target date: owner's call. The plan holds 29 hours of work; at about 2 hours
a day it lands by 2027-01-12.

## Facts this plan rests on

Every fact was checked in this session on 2026-12-22.

| Fact                                                                                                                                                                                               | Checked how                                                                                                                                               |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 60 projects under `~/projects` carry `docs/review/libs`: 1,156 Markdown reports, 131,117 lines, 56 `index.html` files                                                                              | `ls -d */docs/review/libs`, `ls */docs/review/libs/*.md`, `wc -l`                                                                                         |
| Projects import 5 to 17 of the 32 prompt libraries: nextd 14, crm 17, invoices 7, pim-sync 8, webphone 15, business-networking 5, dnsblockd 15                                                     | `rg -q -F "github.com/larsartmann/<lib>"` over `*.go` and `go.mod`, per library                                                                           |
| About two thirds of the reports carry NOT-ADOPTED or NOT-APPLICABLE                                                                                                                                | First `verdict` cell per file: 189 not-adopted, 85 not-applicable, 78 adopted, 65 underused, 14 used, of 431 parseable (a floor, the header formats vary) |
| 21 projects carry a private `scripts/citation-sweep.py` (5 to 26 KB); three private index builders exist                                                                                           | `ls */scripts/`                                                                                                                                           |
| One module has four report names: `httputil-server-timing.md` (26), `httputil-server_timing.md` (9), `server_timing.md` (4), `server-timing.md` (1)                                                | Slug count over all reports                                                                                                                               |
| `crm` was swept in four extra workspace copies, about 105 duplicate reports                                                                                                                        | Directory listing of `crm-*`                                                                                                                              |
| `library-deep-dive/SKILL.md` has 373 lines; runbook item 8 says "ship a `scripts/citation-sweep.py` with the run", although the kit ships `check-report-citations.sh` since 2026-12-04 (`be8ada5`) | `wc -l`, `git log --diff-filter=A`                                                                                                                        |
| `meta` tags 80 projects `lib`; the prompt names 32                                                                                                                                                 | `meta list --format json`                                                                                                                                 |
| library-policy `--suggest-missing` on business-networking: "68 total recommendations, 66 missing", `crypto/rand` among them "HIGHLY RECOMMENDED"                                                   | Live run                                                                                                                                                  |
| library-policy names 24 of the 32 libraries; go-business-rules, go-codec, go-htmx, go-daemon, go-aichat, go-rating, go-birthday, go-credentials-store are missing                                  | `rg -l -F "larsartmann/<lib>"` over its sources                                                                                                           |
| library-policy `--output json` is clean only with `--quiet`                                                                                                                                        | Live runs on nextd and business-networking                                                                                                                |
| library-policy is not a BuildFlow provider; only go-output and webphone mention it in `.buildflow.yml`                                                                                             | `buildflow list providers`, `rg -l -F library-policy --glob '.buildflow.yml'`                                                                             |
| `library-policy fleet` runs from `fleet-evidence.service` on a 6-hour timer over 208 repos (per its AGENTS.md) and writes `~/.local/state/overview/compliance.json`                                | `systemctl list-timers`, the unit file                                                                                                                    |
| crush has no MCP server configured, so the skill's `mcp_context7_*` step cannot run                                                                                                                | `crush_info`                                                                                                                                              |
| crush supports `user-invocable: true`; no skill of this repo uses it                                                                                                                               | `internal/skills/skills.go:42` in the crush checkout, `rg` over `SKILL.md` files                                                                          |
| Sub-agents fire no tool hooks; headless `crush run` has no `agent_dispatch`                                                                                                                        | Global AGENTS.md, proven live on v1.0.0                                                                                                                   |
| `overview` builds a cross-project dependency graph including sub-modules                                                                                                                           | `overview/FEATURES.md` lines 53 to 63 (per doc, not run)                                                                                                  |
| The Indexer links `docs/review/libs/index.html` into `LIB_REVIEWS_SUMMARY.md`                                                                                                                      | `index/README.md` (per doc, not run)                                                                                                                      |
| Baseline gates before any edit: `scripts/check-skills.sh` 0, `--selftest` 0 (10 of 10), `scripts/check-shell.sh` 0, `docs-gates run .` 1 (`audit-all` and `cadence` red)                           | Run in this session, exit codes quoted                                                                                                                    |

## Step-0 verification and errata

- Read: `TODO_LIST.md` (57 open rows; `rg` for library-deep-dive, library-policy, `docs/review/libs` and the sweep is empty), `ROADMAP.md` (no related line), the two prior plans (format; their items belong to other initiatives), the newest status report `2026-12-21_14-07_*` (standing context: `audit-all` was red before this session).
- **No task of this plan exists in the backlog.** All 26 are new. T240 to T242 were added by this plan.
- **Errata to this session's earlier answers.** (1) `library-policy --output json` is clean with `--quiet`; without it the banner shares stdout (P10 is still worth doing). (2) The first answer proposed a usage-matrix script inside the skill; `library-policy fleet` and the `overview` dependency graph already exist, so the import fact stays a one-line `rg` until the import table lands (P12 to P14). (3) The session's skill list named `outcome-based-engineering` at an `~/.agents/skills/` path that does not exist on disk; the file lives at `~/.config/crush/skills/outcome-based-engineering/SKILL.md` and belongs to another repo's tree renderer. Only its habits are used here: every fact carries its source.
- **Pre-existing red legs, not touched by this plan:** `docs-gates run .` exits 1 from `audit-all` and from `cadence` (28 unarchived reports, the oldest 36 days; row T157). The same two legs are red before and after this plan and the three TODO rows landed.
- **Out of scope:** the 57 open TODO rows belong to other initiatives.

## Pareto Breakdown

### The 1% → 51%: triage by import fact (3.6 h, P1 to P3)

**P1 to P3.** A full report is written only for a library the project imports.
A library that is not imported but has a signal (a policy finding or a
hand-rolled pattern) gets an adoption case; everything else gets a stub of at
most 40 lines with the absence evidence and the condition that would flip the
verdict. Projects import 5 to 17 of the 32 libraries, so about two thirds of
the model-written volume disappears from every sweep, and the deep work lands
where "use it to the max" can change code. One owner decision sits here: the
stub becomes the default for an unused library without a signal.

### The 4% → 64%: reports become data (5.4 h, P4 to P7)

**P4 to P7.** A YAML header on every report, a generated index, a freshness
stamp and one citation gate. The index is never hand-built again; a re-check
of an unchanged project is a stamp; a workspace copy inherits. This is the
base the roll-up and the Indexer read.

### The 20% → 80%: nothing re-derived, and proven (7.2 h, P8, P9, P20 to P24)

**P8, P9, P20 to P24.** The library dossier is derived once per library HEAD
instead of once per project (go-retry has 51 reports today). Briefs carry the
orchestrator's facts. An unattended refresh chain keeps reports current
without a model. The roll-up turns report headers into "which library issue
blocks how many projects". Evals and a measured pilot prove the triage gate
changes behavior.

### The other 20% → 100%: library-policy slice, back-fill, Indexer (13.0 h, P10 to P19, P25, P26)

**P10 to P19** move detection and policy into library-policy: clean machine
output, the inventory from `meta`, the import table with newest tag and lag,
relevance-gated recommendations, rules for the 8 missing libraries, a toolsdk
provider so every BuildFlow-covered repo runs it, release and rollout.
**P25** back-fills the ~1,150 existing reports. **P26** lets the Indexer
aggregate verdicts.

## Comprehensive Plan: Level 1 (30 to 100 min each, ALL TODOs, sorted)

Sorted by importance, impact, effort and customer value. "Gate" names the task
whose outcome must exist first. The library-policy track (P10 to P19) touches
another repo and can run beside the skill track.

| #   | Task                                                                                                                                                                    | TODO ref | Impact | Effort   | Customer value (Lars using his skills)                                               | Gate                |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------- | ------ | -------- | ------------------------------------------------------------------------------------ | ------------------- |
| P1  | Contract: tier rule (A imported = full report, B not imported with a signal = adoption case, C = stub), verdict vocabulary, YAML header schema, slug rule               | T240     | ★★★★★  | S (48m)  | Every later task builds on one contract; it ends four file names per module          | owner: stub default |
| P2  | `library-deep-dive/SKILL.md` rewrite: trigger phrases and `user-invocable`, first-party branch without Context7, triage step, at most 300 lines                         | T240     | ★★★★★  | M (96m)  | One command replaces the 35-line paste in every project                              | P1                  |
| P3  | Report templates in `assets/`: full (tier A), adoption case (tier B), stub (tier C)                                                                                     | T240     | ★★★★★  | M (72m)  | The same shape in every project; an unused library becomes cheap to justify          | P1                  |
| P4  | `references/fleet-run.md`: batch procedure, crush sub-agent protocol, lesson-to-script map, issue loop, unattended refresh mode                                         | T240     | ★★★★☆  | M (84m)  | The 17 runbook lessons become steps a session executes in order                      | P2                  |
| P5  | `scripts/libs-index.sh`: header validation (`--check`) and the generated `docs/review/libs/index.html`                                                                  | T240     | ★★★★★  | M (84m)  | The index is never hand-built; an invalid report fails a command instead of a review | P3                  |
| P6  | `scripts/libs-fresh.sh`: FRESH or STALE per report from the library HEAD and the consumer's import-site diff; `--stamp`; workspace inheritance; issue state             | T240     | ★★★★★  | M (96m)  | Re-checking an unchanged project costs seconds                                       | P5                  |
| P7  | Citation gate once: extend the kit's `check-report-citations.sh` (library-qualified paths, en-dash, self-test), re-vendor, retire the per-project copies                | T240     | ★★★☆☆  | S (60m)  | Ends the 21-copies class at its source (runbook item 8)                              | P4                  |
| P8  | `scripts/libs-brief.sh` (brief with orchestrator-stamped facts) and `scripts/libs-refresh.sh` (unattended chain that needs no `agent_dispatch`)                         | T240     | ★★★★☆  | S (60m)  | Sub-agents get facts, not arithmetic; a timer can keep reports current               | P4, P6              |
| P9  | `scripts/libs-dossier.sh`: capability facts per library HEAD, cached under `~/.cache/libs-dossier/`                                                                     | T240     | ★★★★☆  | S (60m)  | A library is researched once per version, not 51 times                               | P4                  |
| P10 | library-policy: machine outputs carry no banner on stdout without `--quiet`; BDD spec                                                                                   | T241     | ★★★☆☆  | XS (36m) | Every `--output json` consumer can pipe straight into a parser                       | none                |
| P11 | library-policy: first-party inventory from `meta` (`lib` tag to module roots), compiled-in fallback                                                                     | T241     | ★★★★☆  | XS (36m) | The library list has one source; the paste cannot drift again                        | none                |
| P12 | library-policy: import table per nested `go.mod` (requires, imported packages) as go-finding findings                                                                   | T241     | ★★★★★  | M (96m)  | "Do we use X?" becomes a 30 ms fact for all 208 repos                                | P11                 |
| P13 | library-policy: newest tag per module (semver, per train), lag, unused sibling sub-modules as candidates                                                                | T241     | ★★★★☆  | M (84m)  | Version lag shows in the standard scan instead of a hand-written table               | P12                 |
| P14 | library-policy: the single scan (`--adoption`) and the all-projects run emit the table                                                                                  | T241     | ★★★★☆  | S (48m)  | The 6-hour timer keeps the matrix current with no agent                              | P13                 |
| P15 | library-policy: relevance-gated first-party recommendations (`WhenAnyPresent` plus hand-rolled pattern signals), Info findings                                          | T241     | ★★★★☆  | M (96m)  | "66 of 68 missing" becomes the handful of real candidates                            | P11, P16            |
| P16 | library-policy: rules for the 8 uncovered prompt libraries, Because texts with cited evidence                                                                           | T241     | ★★★☆☆  | M (72m)  | The gap between the prompt (32) and the policies (24) closes                         | P11                 |
| P17 | library-policy: toolsdk provider registration and the BuildFlow blank import                                                                                            | T241     | ★★★★☆  | M (96m)  | The policies reach the standard gate of every BuildFlow-covered repo                 | P13                 |
| P18 | library-policy: release (go-release), module proxy check, SystemNix input bump, host verification, skill switch                                                         | T241     | ★★★★☆  | M (72m)  | The host binary and the skill agree on one version                                   | P17                 |
| P19 | library-policy: README, FEATURES, TODO_LIST, AGENTS code map                                                                                                            | T241     | ★★☆☆☆  | XS (36m) | The next session there finds the new surface without archaeology                     | P18                 |
| P20 | `scripts/libs-rollup.sh`: library by projects, open issue by projects blocked                                                                                           | T240     | ★★★★★  | S (48m)  | The collective-improvement list: which library fix frees the most projects           | P5                  |
| P21 | `scripts/libs-screenshot-guard.sh`, bash-tool compliance pass, shfmt, shellcheck, check-skills, selftest, kit sync check                                                | T240     | ★★★☆☆  | S (48m)  | The scripts survive the real bash tool (xargs block, Go jq, pipefail trap)           | P5, P9              |
| P22 | Evals: trigger set with near-misses, two fresh-session pairing probes, with and without run, doctrine protocol (3 runs per arm, old-skill arm, cross-model arm, grader) | T240     | ★★★★★  | M (96m)  | The triage gate is proven to change behavior, not assumed                            | P2, P5 to P9        |
| P23 | Measured pilot on the smallest swept project (business-networking, 5 of 32 imported): full run, gates, screenshot, before and after numbers, unattended refresh         | T240     | ★★★★★  | M (84m)  | The plan's claims are measured once before the fleet adopts them                     | P21, P22            |
| P24 | Wiring: README and FEATURES rows, CHANGELOG entry, AGENTS §5.5 graph entry, trigger island check, TODO rows                                                             | T240     | ★★★☆☆  | XS (36m) | A fresh session can find and trigger the new mode                                    | P23                 |
| P25 | `scripts/libs-backfill.sh --dry-run`: derive the header from old report headers; apply on one project; measure coverage                                                 | T240     | ★★☆☆☆  | S (60m)  | The ~1,150 existing reports join the index and the freshness checks                  | P5                  |
| P26 | (repo: index) Indexer aggregates verdicts from the headers into `LIB_REVIEWS_SUMMARY.md`                                                                                | T242     | ★★☆☆☆  | S (48m)  | One page shows every project's verdicts and stale counts                             | P5                  |

26 tasks, 1,752 minutes (29.2 h): 972 minutes in the 1%, 4% and 20% tiers, 780
in the last tier. Estimates are caps. P15 and P16 are the least certain (plus
or minus half): each new signal needs a gate-matrix test and a self-scan pass.

## Fine Breakdown: Level 2 (at most 12 min each, ALL tasks, sorted by parent priority)

Subtask ids are `P#.step`. Execute in table order inside a parent; parents in
P1 to P26 order, except where the Gate column of Level 1 holds a parent back.

| ID    | Subtask                                                                                                                                                                                                                                         | Est | Output or done-criterion                       |
| ----- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --- | ---------------------------------------------- |
| P1.1  | Write the tier rule: A imported (full report), B not imported with a signal (adoption case), C not imported without one (stub); "imported" means an import path or a require line in any nested `go.mod`                                        | 12m | Rule text in the contract section              |
| P1.2  | Define the verdict vocabulary and the header schema (`module`, `slug`, `lib_tag`, `lib_head`, `consumer_head`, `reviewed_at`, `tier`, `verdict`, `score_leveraged`, `score_applicable`, `issues`, `prior_review`, `group`)                      | 12m | One YAML example                               |
| P1.3  | Define the slug rule (module path without the host, `/` becomes `-`) and map it over the 35 prompt entries, including the four names `httputil/server_timing` has today                                                                         | 12m | Slug table, one name per module                |
| P1.4  | Define the stub contract (absence evidence with command and result, one-line reason, flip trigger, dossier link, 40 lines at most); check the three tiers against three existing reports (pim-sync, nextd, crm)                                 | 12m | Stub contract and a field mapping; gaps listed |
| P2.1  | Map the current file: keep Phases 0 to 8, move lines 212 to 373 (Fleet Runs), drop the Context7 step for first-party libraries; record `wc -l` = 373                                                                                            | 12m | Section map                                    |
| P2.2  | Frontmatter: trigger phrases ("libs sweep", "use my SDKs and libraries to the max", "docs/review/libs", "SUPERBLY"), `user-invocable: true`; drop the context7 entries from `allowed-tools`                                                     | 12m | New frontmatter                                |
| P2.3  | Add the branch: a first-party library (checkout under `~/projects`) reads its dossier; a third-party library keeps the web research path                                                                                                        | 12m | Branch section                                 |
| P2.4  | Add the triage step: the import fact (`rg -l -F` over `*.go` and `go.mod`) decides the tier and the template                                                                                                                                    | 12m | Triage section                                 |
| P2.5  | Replace the Fleet Runs block with a pointer to `references/fleet-run.md` (the content moves in P4, same sitting)                                                                                                                                | 12m | `wc -l` at most 300                            |
| P2.6  | Make the Phase 2 Context7 step conditional ("when an MCP docs server is configured"); name the fleet output path `docs/review/libs/<slug>.md` and the generated index                                                                           | 12m | Phases updated                                 |
| P2.7  | Run `bash scripts/check-skills.sh`, then `--signal` and `--triggers`; quote the exit codes; fix what they name                                                                                                                                  | 12m | Exit 0                                         |
| P2.8  | Read once as a fresh agent and walk the first three steps against one sample project in the head; delete every line that produces no action                                                                                                     | 12m | Signal pass recorded                           |
| P3.1  | `assets/libs-report-full.md`: header block and section skeleton (bottom line, TL;DR, sub-modules, usage today, four-column capability inventory, gaps, version currency, fleet argument, ranked opportunities, verify block, re-review history) | 12m | Template file                                  |
| P3.2  | `assets/libs-report-candidate.md`: header, what the project hand-rolls with `file:line`, what the library offers, adoption cost, flip trigger, verify block                                                                                     | 12m | Template file                                  |
| P3.3  | `assets/libs-report-stub.md`: header, absence evidence, reason, flip trigger; 40 lines at most when filled                                                                                                                                      | 12m | Template file                                  |
| P3.4  | Fill one real example of each from existing reports (pim-sync `go-retry` as stub, nextd `cmdguard` as full) under `assets/examples/`                                                                                                            | 12m | Three examples that fit the templates          |
| P3.5  | Add a `contract: libs-report/v1` line and a "header keys are written by scripts" note to each template                                                                                                                                          | 12m | Headers present                                |
| P3.6  | `dprint fmt` on the templates; run `bash scripts/check-skills.sh` (fence check 20)                                                                                                                                                              | 12m | Exit 0                                         |
| P4.1  | Create `references/fleet-run.md` with a table of contents; move the 17 runbook lessons from the P2.1 snapshot                                                                                                                                   | 12m | File exists, 17 lessons present                |
| P4.2  | Rewrite lesson 8: run the kit's `check-report-citations.sh` (extended in P7); a run never ships its own sweep script                                                                                                                            | 12m | Lesson rewritten                               |
| P4.3  | Write the step list: inventory from `meta` (`lib` tag), import fact, tiers, briefs, sequential groups, orchestrator-stamped facts, QC, index, freshness stamps                                                                                  | 12m | Numbered steps                                 |
| P4.4  | Write the crush sub-agent protocol: one group at a time, `agent_send` to resume, the brief as a file path, stop and ask at the first provider failure                                                                                           | 12m | Protocol section                               |
| P4.5  | Write the lesson-to-mechanism map: each of the 17 lessons names the script or check that enforces it, or "manual" with the reason                                                                                                               | 12m | 17-row table                                   |
| P4.6  | Write the issue loop: finding, verify-before-filing, github-voice, `issues:` in the header, re-review reads the issue state                                                                                                                     | 12m | Issue loop section                             |
| P4.7  | Write the unattended refresh section (the headless `crush run` chain); `dprint fmt`; `bash scripts/check-skills.sh`                                                                                                                             | 12m | Exit 0, file at most 300 lines                 |
| P5.1  | Contract in the script header: inputs, outputs, exit codes (0 ok, 1 invalid header or drift in `--check`, 2 usage); update the kit's variant-assignments row for library-deep-dive if check 17 requires it                                      | 12m | Header written                                 |
| P5.2  | Header parser (awk, no jq) and `--check`: every missing or invalid key with `file:line`                                                                                                                                                         | 12m | `--check` runs on the P3 examples              |
| P5.3  | Rows table: slug, library, tier, verdict, score, library tag, short consumer HEAD, reviewed date; sorted by tier, then slug                                                                                                                     | 12m | Table renders                                  |
| P5.4  | Stat cards: counts per tier and verdict, total reports, stale count when `libs-fresh.sh` output is present                                                                                                                                      | 12m | Cards render                                   |
| P5.5  | Splice the body into the vendored dashboard template with `splice-report.sh`; write `docs/review/libs/index.html` only when it changed                                                                                                          | 12m | Index written from a copied project directory  |
| P5.6  | `--self-test`: fixture tree with three valid and two invalid reports; asserts exit codes and the row count                                                                                                                                      | 12m | Self-test exit 0                               |
| P5.7  | Run `splice-report.sh --lint-report` on the output; shfmt and shellcheck                                                                                                                                                                        | 12m | All exit 0                                     |
| P6.1  | Contract: per report compare `lib_head` and `lib_tag` with the library checkout, and the consumer's import sites with `consumer_head`                                                                                                           | 12m | Header written                                 |
| P6.2  | Library side: HEAD unchanged means fresh; HEAD moved with the tag unchanged means "moved, unreleased"; tag moved means "released" (tags semver-sorted)                                                                                          | 12m | Three cases pass on a temp repo                |
| P6.3  | Consumer side: `git diff --name-only` between `consumer_head` and HEAD, intersected with the importing directories; import-line count compared with `git grep -c`                                                                               | 12m | A stale consumer is detected                   |
| P6.4  | Verdict per report: FRESH, STALE-LIB, STALE-CONSUMER, STALE-BOTH; the scoped diff is printed for stale ones                                                                                                                                     | 12m | Verdict table                                  |
| P6.5  | `--stamp`: append a dated re-verification line to FRESH reports (errata style; the original text stays untouched)                                                                                                                               | 12m | Stamp appended once                            |
| P6.6  | Workspace inheritance: a report directory identical to the main workspace's reports as "inherits"; rule recorded in `fleet-run.md`                                                                                                              | 12m | Case covered                                   |
| P6.7  | Issue state: each `issues:` entry read with `gh issue view --json state`; closed ones listed as "flip trigger may have fired"                                                                                                                   | 12m | List printed                                   |
| P6.8  | `--self-test` on a temp library and consumer pair; shfmt and shellcheck                                                                                                                                                                         | 12m | Exit 0                                         |
| P7.1  | Read the kit's `check-report-citations.sh`; diff three private copies (art-dupl, invoices, crm) and list what they add: cross-repo `<lib>/path:line`, en-dash ranges, exit-code gate, self-test                                                 | 12m | Gap list                                       |
| P7.2  | Extend the canonical script: `--roots name=dir,...` so `<lib>/path:line` resolves against the named checkouts; normalize en-dash ranges                                                                                                         | 12m | A cross-repo citation resolves                 |
| P7.3  | Add `--self-test` with hermetic probes (missing file, line out of range, cross-repo resolve, en-dash)                                                                                                                                           | 12m | Self-test exit 0                               |
| P7.4  | `./scripts/sync-html-kit.sh` (re-vendor every consumer); `bash scripts/check-skills.sh` (check 21); `splice-report.sh --self-test`                                                                                                              | 12m | All exit 0                                     |
| P7.5  | Run on two real reports with cross-repo citations (pim-sync, nextd); every citation resolves or is listed; exit codes recorded                                                                                                                  | 12m | Run log                                        |
| P8.1  | Contract for `scripts/libs-brief.sh <consumer> <slug>`: writes `docs/review/libs/.briefs/<slug>.md`                                                                                                                                             | 12m | Header written                                 |
| P8.2  | Collect the facts with git and rg only: library HEAD, newest tag per sub-module, consumer HEAD, import sites with `file:line`, tier, dossier path                                                                                               | 12m | A brief exists for one library                 |
| P8.3  | Print the dispatch line (label, provider `zai`, model `glm-5.3-flash`) with the brief path as the prompt body                                                                                                                                   | 12m | Dispatch line printed                          |
| P8.4  | `scripts/libs-refresh.sh`: chain `libs-index.sh --check`, `libs-fresh.sh`, index regeneration; non-zero when anything is stale                                                                                                                  | 12m | Chain runs                                     |
| P8.5  | Self-tests for both; the headless invocation documented in `fleet-run.md`; shfmt and shellcheck                                                                                                                                                 | 12m | Exit 0                                         |
| P9.1  | Contract for `scripts/libs-dossier.sh <lib>`: output `~/.cache/libs-dossier/<lib>/<HEAD>.md`, regenerated only when HEAD changed                                                                                                                | 12m | Header written                                 |
| P9.2  | Collect sub-modules (nested `go.mod`), exported API per package (`go doc -all`), README headings                                                                                                                                                | 12m | Section rendered                               |
| P9.3  | Collect CHANGELOG `[Unreleased]`, TODO_LIST open headings, open issues (`gh issue list --json`)                                                                                                                                                 | 12m | Section rendered                               |
| P9.4  | Render with a "facts, not judgments" banner and the HEAD stamp; `--refresh` flag                                                                                                                                                                | 12m | Dossier for go-retry                           |
| P9.5  | Self-test on a fixture repo; time it on go-retry (target under 20 s); shfmt and shellcheck                                                                                                                                                      | 12m | Exit 0, time recorded                          |
| P10.1 | Find the banner prints (`cmd/library-policy/internal/consts/messages.go`, `messages_enhanced.go`, `cli/command_scan.go`); send them to stderr unless `--output text`                                                                            | 12m | Diff                                           |
| P10.2 | BDD spec in `cli/command_test.go`: json, yaml, sarif, csv and jsonl on stdout parse without `--quiet`                                                                                                                                           | 12m | Spec green                                     |
| P10.3 | `buildflow` in library-policy; CHANGELOG line; commit                                                                                                                                                                                           | 12m | Commit made                                    |
| P11.1 | Read `meta list --format json`, keep the names tagged `lib`, map each to its module roots from the repo's `go.mod` files; fall back to the compiled-in list when `meta` is unavailable                                                          | 12m | Inventory function                             |
| P11.2 | BDD spec with a fixture meta JSON; sub-modules deduplicated to their owning repo                                                                                                                                                                | 12m | Spec green                                     |
| P11.3 | Add `--show-first-party` (inventory table); compare the count with `meta list` (80 on 2026-12-22)                                                                                                                                               | 12m | Counts equal                                   |
| P12.1 | Schema: per consumer nested `go.mod` the module path, directory, requires (path, version, first-party flag) and imported first-party package count                                                                                              | 12m | Type written                                   |
| P12.2 | Nested `go.mod` discovery (vendor, testdata and fixture trees excluded by config)                                                                                                                                                               | 12m | Discovery runs on go-cqrs-lite (30+ modules)   |
| P12.3 | Requires per module, direct and indirect                                                                                                                                                                                                        | 12m | Parsed                                         |
| P12.4 | First-party imports per module from the scanner's existing import facts                                                                                                                                                                         | 12m | Counts match an rg check                       |
| P12.5 | Rows as go-finding findings (Info, rule `first-party/import`) plus a Report; `Validate()` green                                                                                                                                                 | 12m | Findings validate                              |
| P12.6 | BDD specs: single module, nested modules, no first-party dependency                                                                                                                                                                             | 12m | Specs green                                    |
| P12.7 | Text and markdown through go-output; JSON with `json.Deterministic`                                                                                                                                                                             | 12m | Outputs stable                                 |
| P12.8 | Run on nextd, invoices and business-networking; compare with the plan's import counts (14, 7, 5 of 32)                                                                                                                                          | 12m | Comparison table                               |
| P13.1 | Newest tag per first-party module: local checkout tags, semver-sorted, per-train prefixes (`subdir/v*`); fallback `go list -m -versions`                                                                                                        | 12m | Tags resolve                                   |
| P13.2 | Lag: pinned against newest (behind count; major, minor or patch)                                                                                                                                                                                | 12m | Lag printed                                    |
| P13.3 | Sub-module coverage: sibling sub-modules of an imported library that the consumer does not use, as candidate rows                                                                                                                               | 12m | Candidates listed                              |
| P13.4 | Severities: behind a major is Warning, behind minor or patch is Info                                                                                                                                                                            | 12m | Severities assigned                            |
| P13.5 | BDD specs for the sort pitfalls (`v1.9.0` against `v1.27.2`, per-train tags)                                                                                                                                                                    | 12m | Specs green                                    |
| P13.6 | JSON and SARIF round-trip tests for the new rule ids                                                                                                                                                                                            | 12m | Tests green                                    |
| P13.7 | `buildflow`; CHANGELOG; commit                                                                                                                                                                                                                  | 12m | Commit made                                    |
| P14.1 | Single scan: `--adoption` prints the table in the chosen `--output`                                                                                                                                                                             | 12m | Flag works                                     |
| P14.2 | All-projects run (`fleet --output json`): per-repo rows; the evidence file gains an `adoption` section (the merge stays backward-compatible)                                                                                                    | 12m | Rows written                                   |
| P14.3 | BDD for that output in the `fleet_discovery_bdd_test.go` pattern; `--no-record` path covered                                                                                                                                                    | 12m | Spec green                                     |
| P14.4 | Run it with `--no-record` over `~/projects`; runtime and row counts recorded                                                                                                                                                                    | 12m | Run log                                        |
| P15.1 | List every first-party recommendation with a draft adopt-when condition (module signal, API-name signal or hand-rolled pattern)                                                                                                                 | 12m | List                                           |
| P15.2 | Gate the module and API signals with `WhenAnyPresent` in `policies/ecosystem.go`                                                                                                                                                                | 12m | Gates compile                                  |
| P15.3 | Add hand-rolled pattern signals as content gates (retry loop, `text/event-stream`, ETag handling, temp-file rename write)                                                                                                                       | 12m | Signals fire on fixtures                       |
| P15.4 | Emit Info findings with the matched evidence (`file:line`) and a "use X" message                                                                                                                                                                | 12m | Findings render                                |
| P15.5 | Gate-matrix tests in the `TestComboSignals_Hygiene` pattern for the new signals                                                                                                                                                                 | 12m | Tests green                                    |
| P15.6 | Measure noise: `--suggest-missing` on business-networking before (66 of 68) and after; target only relevance-matched rows                                                                                                                       | 12m | Numbers recorded                               |
| P15.7 | Bulk self-scan with `scripts/self-scan-siblings.sh`; triage each new finding (fix it, or exclude it with a reason)                                                                                                                              | 12m | Triage table                                   |
| P15.8 | `buildflow`; CHANGELOG; commit                                                                                                                                                                                                                  | 12m | Commit made                                    |
| P16.1 | For go-business-rules, go-codec, go-htmx and go-daemon: read README and `go.mod`, write the category and the adopt-when signal                                                                                                                  | 12m | Four drafts                                    |
| P16.2 | Same for go-aichat, go-rating, go-birthday and go-credentials-store                                                                                                                                                                             | 12m | Four drafts                                    |
| P16.3 | Write the policy entries with Because texts that make no unverified external claim (the ADR-0009 rule; cite the local checkout)                                                                                                                 | 12m | Eight entries                                  |
| P16.4 | Tests: each entry fires on a positive fixture and stays silent on a negative one                                                                                                                                                                | 12m | Tests green                                    |
| P16.5 | Regenerate `docs/banned-libraries.md` with gendoc; review the diff                                                                                                                                                                              | 12m | Doc current                                    |
| P16.6 | `buildflow`; CHANGELOG; commit                                                                                                                                                                                                                  | 12m | Commit made                                    |
| P17.1 | Add a provider package: `toolsdk.Register(Spec{Name: "library-policy", Trigger: OnGoModule(), ModuleFanOut: true, Detect: ...})`                                                                                                                | 12m | Package compiles                               |
| P17.2 | Adapt the scanner as a `finding.Detector` (pure Go; `HealthCheck` is an explicit no-op)                                                                                                                                                         | 12m | Detector compiles                              |
| P17.3 | Read the working directory from `finding.WorkingDirFromContext(ctx)`, never the process CWD                                                                                                                                                     | 12m | No process-CWD read left                       |
| P17.4 | Detect-only spec (no Repair); a registration test proves the spec is valid                                                                                                                                                                      | 12m | Test green                                     |
| P17.5 | BDD: the provider detects a banned import in a fixture module and emits import findings                                                                                                                                                         | 12m | Spec green                                     |
| P17.6 | BuildFlow: blank import in `tools/providers/sdk_imports.go` plus the `go.mod` require; `buildflow list providers` names `library-policy`                                                                                                        | 12m | Provider listed                                |
| P17.7 | Plain `buildflow` in library-policy and in one consumer; Info findings must not trip the exit-69 gate                                                                                                                                           | 12m | Exit codes recorded                            |
| P17.8 | Commit both repos with detailed messages                                                                                                                                                                                                        | 12m | Two commits                                    |
| P18.1 | Load the go-release skill; pre-release verification (tests, lint, flake check)                                                                                                                                                                  | 12m | Verification green                             |
| P18.2 | CHANGELOG cut and annotated tag; push the tag; module proxy and pkg.go.dev check                                                                                                                                                                | 12m | Version visible                                |
| P18.3 | `go get` the new version in a scratch consumer; `go test` there                                                                                                                                                                                 | 12m | Consumer builds                                |
| P18.4 | SystemNix: `nix flake lock --update-input library-policy --refresh`; vendorHash repair through `buildflow -s nix-hash-fix --fix` when needed                                                                                                    | 12m | Input bumped                                   |
| P18.5 | After the host switch: verify `library-policy --version`; switch the skill's triage step to `library-policy . --adoption --output json` with the rg one-liner as fallback                                                                       | 12m | Skill reads the table                          |
| P18.6 | Record the rollout in this plan's errata; flip the T241 row                                                                                                                                                                                     | 12m | Rows current                                   |
| P19.1 | README: import table, gated recommendations, provider note                                                                                                                                                                                      | 12m | README current                                 |
| P19.2 | FEATURES rows; close the TODO_LIST rows this work satisfies                                                                                                                                                                                     | 12m | Rows current                                   |
| P19.3 | AGENTS code map entries for the new files                                                                                                                                                                                                       | 12m | Map current                                    |
| P20.1 | Contract: read `~/projects/*/docs/review/libs/*.md` headers; two tables, library by projects and open issue by projects blocked                                                                                                                 | 12m | Header written                                 |
| P20.2 | Implement with the shared header parser; invalid files are skipped and counted                                                                                                                                                                  | 12m | Two tables printed                             |
| P20.3 | `--self-test` on a fixture of three projects                                                                                                                                                                                                    | 12m | Self-test exit 0                               |
| P20.4 | Run over all projects; save the first roll-up under `~/.cache/libs-sweep-plan/`; list the top blocked-by issues                                                                                                                                 | 12m | Roll-up saved                                  |
| P21.1 | `scripts/libs-screenshot-guard.sh`: SHA-256 of `index.html` stamped beside the screenshot; fails on a later index edit without a new capture                                                                                                    | 12m | Guard runs                                     |
| P21.2 | Bash-tool compliance pass over every new script: `rg -n` only, no `xargs`, the system jq path or none, here-strings instead of a `grep -q` at the end of a pipe, inherited `out` unset                                                          | 12m | Pass recorded                                  |
| P21.3 | shfmt, `bash scripts/check-shell.sh`, `bash scripts/check-skills.sh` and `--selftest`; fix what they name                                                                                                                                       | 12m | All exit 0                                     |
| P21.4 | `dprint fmt` on the new markdown; `./scripts/sync-html-kit.sh --check`; exit codes quoted                                                                                                                                                       | 12m | All exit 0                                     |
| P22.1 | Trigger set: 10 should-trigger queries (the paste's phrases included) and 10 near-misses (stack-selection, go-ecosystem-upgrade, code-quality-scan, how-to-golang)                                                                              | 12m | 20 queries saved                               |
| P22.2 | Two fresh-session probes for the pairing question (single-library deep dive against the sweep); saved under `library-deep-dive/evals/`                                                                                                          | 12m | Probes saved                                   |
| P22.3 | With and without run on one project prompt; `output.md` and `grading.json` with evidence quotes                                                                                                                                                 | 12m | Artifacts on disk                              |
| P22.4 | Doctrine eval (triage flips verdicts): three runs per arm, old-skill arm from git, one cross-model arm (`scripts/run-eval.sh --old-skill --model`)                                                                                              | 12m | Runs persisted                                 |
| P22.5 | Independent grader pass; verdicts recorded                                                                                                                                                                                                      | 12m | Grading recorded                               |
| P22.6 | Improve from failures; one re-run of the failed assertions                                                                                                                                                                                      | 12m | Re-run persisted                               |
| P22.7 | `bash scripts/check-skills.sh --triggers`: not an island; handoffs present (stack-selection, verify-before-filing, github-voice, go-ecosystem-upgrade)                                                                                          | 12m | Exit 0                                         |
| P22.8 | Persist every eval artifact under `evals/iteration-N/`; FEATURES row evidence updated                                                                                                                                                           | 12m | Artifacts on disk                              |
| P23.1 | Pick the pilot (business-networking: 5 of 32 imported); record its baseline (reports, lines) from its last sweep                                                                                                                                | 12m | Baseline table                                 |
| P23.2 | Run the new procedure end to end with the scripts (briefs, sequential groups)                                                                                                                                                                   | 12m | Reports written                                |
| P23.3 | Gates: header `--check`, citation gate, index `--check`, `libs-fresh.sh --stamp`                                                                                                                                                                | 12m | All exit 0                                     |
| P23.4 | Screenshot the index in a headless browser; vision check per Phase 8; stamp with the guard                                                                                                                                                      | 12m | Screenshot and stamp                           |
| P23.5 | Measure full reports, lines and wall time against the baseline; table written                                                                                                                                                                   | 12m | Table in the pilot note                        |
| P23.6 | `crush run` with the unattended refresh chain once; works without `agent_dispatch`                                                                                                                                                              | 12m | Run log                                        |
| P23.7 | Pilot note in this plan's errata; every deviation listed                                                                                                                                                                                        | 12m | Errata section updated                         |
| P24.1 | README and FEATURES rows for library-deep-dive (sweep mode, scripts, command trigger); CHANGELOG entry under `[Unreleased]`                                                                                                                     | 12m | Rows current                                   |
| P24.2 | AGENTS §5.5 graph entry (library-policy, stack-selection, go-ecosystem-upgrade, verify-before-filing, github-voice) and the scripts list                                                                                                        | 12m | Entry present                                  |
| P24.3 | TODO_LIST: flip the T240 row as tasks land; ROADMAP checked for duplicates; `docs-gates freshness . --pre-flight` on edited rows                                                                                                                | 12m | Pre-flight SAFE                                |
| P25.1 | `scripts/libs-backfill.sh --dry-run`: derive the header from table-style and prose-style report headers; report what cannot be derived                                                                                                          | 12m | Dry-run report                                 |
| P25.2 | Dry-run on pim-sync; review the mapping accuracy                                                                                                                                                                                                | 12m | Review notes                                   |
| P25.3 | Apply on pim-sync; `libs-index.sh --check`; regenerate its index                                                                                                                                                                                | 12m | Index current                                  |
| P25.4 | Coverage over all projects: how many of the 1,156 reports are machine-derivable; ambiguous formats listed                                                                                                                                       | 12m | Coverage table                                 |
| P25.5 | Record the fleet back-fill as a follow-up row with the numbers; no other repo is edited in this plan                                                                                                                                            | 12m | Row added                                      |
| P26.1 | Read how the Indexer consumes `docs/review/libs/index.html` today (symlink and summary)                                                                                                                                                         | 12m | Notes                                          |
| P26.2 | `LIB_REVIEWS_SUMMARY.md`: per project counts by verdict and tier plus stale count, parsed from the headers                                                                                                                                      | 12m | Summary generated                              |
| P26.3 | Test with a fixture project tree                                                                                                                                                                                                                | 12m | Test green                                     |
| P26.4 | Run the Indexer; verify the summary; commit in the `index` repo                                                                                                                                                                                 | 12m | Commit made                                    |

146 subtasks, all at most 12 min. Total estimated: 1,752 min (29.2 h).

## Owner questions (answer before P1)

1. **Stub default.** For a library the project does not import and no signal fires, is the stub the default (P1 assumes yes), with a full report on request?
2. **Release train.** Does the library-policy slice go through the normal release now (tag, SystemNix bump, P18), or does the skill keep the `rg` triage longer?
3. **Existing reports.** Are the ~1,150 existing reports back-filled by script (P25), or only re-swept as each project changes?

## Execution graph

```mermaid
flowchart TD
    subgraph T1["1% → 51% — triage by import fact"]
        P1["P1 Contract and tier rule"]
        P2["P2 SKILL.md rewrite and command trigger"]
        P3["P3 Report templates"]
    end
    subgraph T4["4% → 64% — reports become data"]
        P4["P4 fleet-run.md reference"]
        P5["P5 libs-index and header validation"]
        P6["P6 libs-fresh"]
        P7["P7 Citation gate, shipped once"]
    end
    subgraph T20["20% → 80% — nothing re-derived, and proven"]
        P8["P8 libs-brief and unattended refresh"]
        P9["P9 libs-dossier"]
        P20["P20 libs-rollup"]
        P21["P21 Screenshot guard and repo gates"]
        P22["P22 Evals"]
        P23["P23 Measured pilot"]
        P24["P24 Wiring"]
    end
    subgraph REST["other 20% → 100% — library-policy slice"]
        P10["P10 Clean machine output"]
        P11["P11 Inventory from meta"]
        P12["P12 Import table"]
        P13["P13 Newest tag and lag"]
        P14["P14 Scan and timer emit it"]
        P15["P15 Gated recommendations"]
        P16["P16 Eight missing libraries"]
        P17["P17 toolsdk provider"]
        P18["P18 Release and rollout"]
        P19["P19 library-policy docs"]
        P25["P25 Back-fill old reports"]
        P26["P26 Indexer"]
    end
    OWNER(["Owner: stub default on?"]) --> P1
    P1 --> P2 --> P4
    P1 --> P3 --> P5
    P5 --> P6
    P4 --> P7
    P4 --> P8
    P6 --> P8
    P4 --> P9
    P5 --> P20
    P5 --> P25
    P5 --> P26
    P11 --> P12 --> P13 --> P14
    P13 --> P17 --> P18 --> P19
    P11 --> P15
    P11 --> P16 --> P15
    P18 -.->|skill reads the table| P4
    P2 --> P22
    P8 --> P22
    P9 --> P21
    P5 --> P21
    P21 --> P23
    P22 --> P23 --> P24
```

## Post-plan wiring

- **T240, T241, T242** added to `TODO_LIST.md`. The pre-flight ran before the
  edit: `docs-gates freshness . --pre-flight` → SAFE, no historical item flips,
  no item bound by coincidence (a first wording bound report item 34 of
  `2026-10-11_04-59_buildflow-gate-green.md` through the tokens "clean" and
  "usage"; it was reworded).
- **Gates after the edit:** see the session's commit message for the exit
  codes of `scripts/check-skills.sh`, `--selftest`, `scripts/check-shell.sh`
  and `docs-gates run .`.
- **Next action:** the owner answers the three questions; then P1.

_Verschlimmbesserung guard: this plan only sorts and decomposes. No skill was
edited, no other repository was touched, no TODO status was flipped._
