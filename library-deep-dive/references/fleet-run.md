# Library sweep: one project or the whole fleet

Run a sweep of libraries from this file: one Markdown report per library of a project, or of the whole fleet, written in the order of the steps below.
[../SKILL.md](../SKILL.md) keeps the deep dive of one library; this file holds the steps, the budget, the sub-agent protocol, the lesson map, the issue loop and the fleet rules.

## Table of Contents

- [Order of a sweep](#order-of-a-sweep)
- [Budget](#budget)
- [Sub-agent protocol (crush)](#sub-agent-protocol-crush)
- [Lessons and what enforces them now](#lessons-and-what-enforces-them-now)
- [Issue loop](#issue-loop)
- [Re-sweep and headless mode](#re-sweep-and-headless-mode)
- [Fleet rules](#fleet-rules)

## Order of a sweep

Names used in every command: `<skill-dir>` is the directory of this skill (the one that holds this `references/` folder); `<project>` is the audited repository, a sibling of this repo under `~/projects`; `<slug>` is the report file name by the [slug rule](./report-contract.md#slug-rule).
Every subcommand has the form `bash <skill-dir>/scripts/libs.sh <subcommand>` and follows [report-contract.md](./report-contract.md). Every subcommand takes the project directory as its first argument (default: the current directory); `triage --all` and `rollup` take `--root <dir>` (default `~/projects`) instead.

1. **Triage.** Run `bash <skill-dir>/scripts/libs.sh triage` in `<project>`: it prints every library of the sweep set with its tier, the import sites as `file:line` and the signal evidence. A signal fires at 2 or more matching files or 5 or more matching lines and makes the library tier B; a weaker hit is a weak signal: the library stays tier C and its stub records the file count and line count. Done check: every library has a tier. A project without a `go.mod` ends its sweep after one line of output: no report, next project.
2. **Stubs.** Run `bash <skill-dir>/scripts/libs.sh stub` (dry-run is the default) and read what it would write: it refuses a library with a signal hit, which gets a brief and a tier B report instead of a stub. Then run `bash <skill-dir>/scripts/libs.sh stub --write`. Done check: `bash <skill-dir>/scripts/libs.sh check` exits 0 on every stub.
3. **Briefs.** Run `bash <skill-dir>/scripts/libs.sh brief` for every tier A and tier B library: it writes the dossier of the library (the `go doc -all` output, the `README.md`, the `CHANGELOG.md` and its open issues) into a brief. Done check: one brief per library under `~/.cache/libs-sweep/<project>/briefs/`. Never write a brief inside the repository: an auto-commit daemon commits every dirty file.
4. **Reports.** Dispatch sub-agent groups by the rules of [Sub-agent protocol (crush)](#sub-agent-protocol-crush): they write the tier A reports first, then the tier B reports ordered by evidence strength. Each writer finishes the body, runs `bash <skill-dir>/scripts/libs.sh fresh --stamp --report <project>/docs/review/libs/<slug>.md` (it validates the header and refuses an invalid one: fix the header, not the stamp), then `bash <skill-dir>/scripts/libs.sh check <project> --report <the same file>`. Done check: every report of tier A and B exists and `check` exits 0 on every finished one.
5. **Citation gate.** Run `bash <skill-dir>/assets/html-report-kit/scripts/check-report-citations.sh --project <project> <project>/docs/review/libs/*.md`. A file of another repository is cited as `<repo>/<path>:line` (for example `cmdguard/root.go:120`), never as a bare file name; the gate resolves the first segment under `~/projects`, or under a directory given with `--root-base <dir>` or `--roots name=dir`. Done check: exit 0, every citation resolved. Run it again after any edit of a report.
6. **Index.** Run `bash <skill-dir>/scripts/libs.sh index`: it writes `<project>/docs/review/libs/index.html` only on change and prints its SHA-256. Done check: the page lists every report with its status.
7. **Issue loop.** Work every `Library improvements to request` section by the rules of [Issue loop](#issue-loop). Done check: every entry carries an issue URL or `not filed`. A report changed here goes through steps 5 and 6 again.
8. **Close.** Run `bash <skill-dir>/scripts/libs.sh fresh --plan`. Done check: the work list is empty. An entry that remains is the first work of the next sitting.

## Budget

- Give one project sweep 90 minutes of orchestrator time, from step 1 to step 8.
- Stop dispatching when the budget ends: every unwritten or unfinished report keeps `status: partial`, and the index shows it as partial.
- Dispatch sub-agent groups one at a time: at most 3 sub-agents per group, and at most 2 per group when the machine is loaded.
- Keep the groups sequential: five parallel groups on one provider rate-limit-cascaded in the first fleet run and cost about 40 minutes, while a sequential group that fails has written nothing yet.

## Sub-agent protocol (crush)

Follow these rules for every report a sub-agent writes:

- **One report per sub-agent and per prompt.** A task that would cover two libraries is two prompts and two sub-agents.
- **Start with `agent_dispatch`.** It returns at once; the report arrives later.
- **Stay alive until every report is in.** A parent that finishes cancels its running sub-agents, so do not end the turn while a writer runs; spend the wait on the citation gate for the reports already written.
- **Continue a finished sub-agent with `agent_send`.** It keeps its context, so a correction costs one message, not a new derivation.
- **Stop a lost one with `agent_stop`.**
- **Pick the model per report.** Dispatch `zai/glm-5.3-flash` for reports and `glm-5.4` for hard ones.
- **Stop and ask at the FIRST provider failure.** Never switch provider on your own. A resume is `agent_send` without a model change. A usage-limit message names the reset time: wait for it.
- **Let the sub-agent write ONE file and never commit.** Sub-agents fire no tool hooks, so no guard covers them: the prompt carries the rules `never rm, use trash; never git commit, add, push, reset or checkout`.

Build the prompt from this skeleton: its body is the brief path (the sub-agent reads the brief with the view tool), followed by the template path, the contract path, the exact verification commands and the request for a 5-line report. Every writer prompt names the matching filled example as its model, by relative path from the skill directory: [../assets/examples/full-cmdguard-nextd.md](../assets/examples/full-cmdguard-nextd.md) (tier A), [../assets/examples/candidate-go-sse-nextd.md](../assets/examples/candidate-go-sse-nextd.md) (tier B) and [../assets/examples/stub-go-rating-pim-sync.md](../assets/examples/stub-go-rating-pim-sync.md) (a stub, for reference).

```text
Read the brief with the view tool: <brief path under ~/.cache/libs-sweep/<project>/briefs/>
Template to fill: <skill-dir>/assets/libs-report-full.md (tier A) or <skill-dir>/assets/libs-report-candidate.md (tier B)
Contract to follow: <skill-dir>/references/report-contract.md
Write ONE file, nothing else: <project>/docs/review/libs/<slug>.md
Verify in this order; fix what they name and run both again:
bash <skill-dir>/scripts/libs.sh fresh --stamp
bash <skill-dir>/scripts/libs.sh check
Rules: never rm, use trash; never git commit, add, push, reset or checkout.
Report back in exactly 5 lines: the file written, the verdict, the exit codes of both commands, open gaps, what you could not determine.
```

Read the 5-line report of every writer before a group is done: a `check` exit other than 0 goes back to its writer with `agent_send`.

## Lessons and what enforces them now

The table carries the lessons of the `Fleet Runs` block of the old skill text (born 2026-11-17 in nextd), in its order and with its numbers.
The mechanism is the subcommand, the template section or the contract rule that enforces it now, or `manual` with the reason.

| #       | Lesson                                                                                                                                                                                                  | Mechanism                                                                                                                                                                                                                                                                |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 0 and 4 | Check a report before it ships: re-verify its citations, recount its numbers, replay its verify block, and sample the first report of every group; a correction is a dated errata, never a silent edit. | `check` (every key and the coverage ledger, step 4) and `check-report-citations.sh` (step 5) run on every report, so no sample is left; a correction is a dated row in `Re-review history`. That the cited lines say what the prose claims stays `manual` (row 15).      |
| 1       | List the libraries first, group them per sub-agent, cap concurrency at 3, dispatch the groups one after another and resume a failed one in place.                                                       | `triage` is the inventory; the [Budget](#budget) rule fixes at most 3 writers per group and one group at a time; `agent_send` resumes a writer in place.                                                                                                                 |
| 2       | One report contract for every group: a verdict, a derived score with its inputs, a capability inventory with evidence from both repositories, version currency and a verify block.                      | [report-contract.md](./report-contract.md) (`libs-report/v1`): header schema, verdict table and `lib_tag`; one template per tier fixes the sections; `check` validates the keys and the coverage ledger.                                                                 |
| 3       | A justified no beats a lazy no: every NOT-ADOPTED names its flip trigger, every N/A carries its reason.                                                                                                 | Contract rule (every tier A and B report states its flip trigger in the body); template sections `Decision and flip trigger` (tier B), `Why this project does not use it` and `When this changes` (stub); [adopt-when.md](./adopt-when.md) is the source of a tested no. |
| 5       | One index page with the cards and a row per library; structural checks are the floor, a rendered screenshot when a browser exists.                                                                      | `index` builds `docs/review/libs/index.html` from the report headers and prints its SHA-256; the screenshot stays `manual` (row 17).                                                                                                                                     |
| 6       | Route every finding as it is written; a routing pass afterwards loses findings.                                                                                                                         | Filled in with the template: `Ranked opportunities` (every no row of the coverage table points at one item, each with its change and its files) and `Library improvements to request` (issue URL or `not filed`); the `issues:` key holds the filed URLs.                |
| 7       | Record which sub-agent group produced each report.                                                                                                                                                      | The evidence keys `consumer_head` and `reviewed_at`, written by `fresh --stamp`, are the provenance; no group is recorded because every report passes both gates (row 0 and 4).                                                                                          |
| 8       | Ship a citation checker with the run: verify every `file:line` against the project and the library checkouts; exit 0 is the ship gate; re-run after any edit.                                           | `check-report-citations.sh` of the kit (step 5), shipped once with the skill and never again as a private copy per project; it resolves a sibling repository under `~/projects`, `--root-base` or `--roots name=dir`.                                                    |
| 9       | The orchestrator re-derives every stamped number (versions, tags, line numbers, pins) with its own commands and sorts tags by semver.                                                                   | `fresh --stamp` writes the six evidence keys (`lib_tag` is the newest semver tag); the model writes the judgment keys only and never types a hash.                                                                                                                       |
| 10      | Replay the verify block of each report before it ships.                                                                                                                                                 | Template section `How to verify this report` (commands with expected results, replayed after the stamp) and the gate order of step 4: `fresh --stamp`, then `check`.                                                                                                     |
| 11      | In a repository with a live second session: check `git status`, read the newest status files, leave foreign files alone, re-derive citations after a foreign commit.                                    | `manual` for the opening check: no script knows of a foreign session. The rest holds by rule: a sub-agent writes one file and never commits, `fresh` reports STALE-USAGE or STALE-IMPORTS after a foreign commit, and step 5 re-runs after any edit.                     |
| 12      | Wire the gates into CI, not only into the ship ritual.                                                                                                                                                  | `manual`: each project owns its CI lane. Ask for one job that runs `check`, the citation gate and `index` and fails when `index.html` changes.                                                                                                                           |
| 13      | Errata inside the report, supersession in the index: a dated errata, never a history rewrite.                                                                                                           | Template section `Re-review history` (a re-review adds a row and never rewrites one) with the stamp line of `fresh --stamp`; the `supersedes` key names the commit the report replaces.                                                                                  |
| 14      | Ask the owner at the first provider or permission failure.                                                                                                                                              | Rule of the [sub-agent protocol](#sub-agent-protocol-crush): stop after the first provider failure and never switch provider; a resume is `agent_send` without a model change.                                                                                           |
| 15      | The orchestrator re-reads at least 5 cited regions per report: the lines must say what the prose claims.                                                                                                | `manual`: a script proves that a cited line exists, not what it means.                                                                                                                                                                                                   |
| 16      | Declare one format per verdict class up front, in the brief.                                                                                                                                            | One template per tier (`libs-report-full.md`, `libs-report-candidate.md`, `libs-report-stub.md`) fixes every table; `check` validates the counts of the coverage ledger.                                                                                                 |
| 17      | Check the render path before an HTML deliverable; ask for it or park the phase, never skip it silently.                                                                                                 | `manual`: a sweep ships Markdown reports, which have no render bar. Screenshot the index only when a headless browser exists, and stamp it with the SHA-256 that `index` prints.                                                                                         |

Lessons 0 and 4 share a row: both are the check before a report ships, and one mechanism covers both.

## Issue loop

1. **Collect the candidates.** A library gap found while writing a report is an entry of `Library improvements to request`; the open issues of the library come from its brief (the dossier lists them).
2. **Search before filing.** Look through the open issues of the library for the same gap and file nothing that exists already.
3. **File one issue per gap.** The same gap in several projects is ONE issue that names every citing report.
4. **Verify the diagnosis first.** Follow the skill `verify-before-filing`: confirm the gap in the source of the library.
5. **Write in the right voice.** Follow the skill `github-voice` for the text.
6. **Record every filed URL.** Put it into the `issues:` key of each citing report and into its `Library improvements to request` entry.
7. **File only under a standing instruction.** A sweep never files without the owner's standing instruction to do so; without it every entry stays `not filed` with its one-line proposal.

## Re-sweep and headless mode

- Run `bash <skill-dir>/scripts/libs.sh fresh --plan` first on every later visit to a project.
- End the visit when the work list is empty: that costs seconds and no model call.
- Work a list that is not empty top to bottom (it is ordered): a stale report returns to step 4 with the action of its state in the [freshness table](./report-contract.md#freshness); a report still unwritten or `partial` returns to step 4 as well.
- In a headless `crush run` there is no `agent_dispatch`: run the scripts only, `bash <skill-dir>/scripts/libs.sh fresh --plan`, `bash <skill-dir>/scripts/libs.sh stub` (then `--write`), `bash <skill-dir>/scripts/libs.sh check` and `bash <skill-dir>/scripts/libs.sh index`.
- Let the headless run print the model work (every report to write or redo) for the next interactive session.

## Fleet rules

- **Rank the fleet.** Run `bash <skill-dir>/scripts/libs.sh triage --all`: it ranks every project and prints per project its imported, declared and signal counts, its reports, and its stale count when known.
- **Sweep one project per sitting** (one session, one budget), the one with the most imported libraries first.
- **Sweep the main workspace only.** A repository with extra workspaces (crm has four copies) is swept in its main workspace only; the copies get no reports.
- **Retire private copies by a TODO row.** A project's private `scripts/citation-sweep.py` and index builders are retired by a TODO row in that project after the kit gate passed there; a sweep never deletes them.
- **Roll up the fleet.** Run `bash <skill-dir>/scripts/libs.sh rollup` for the fleet roll-up.
