## Why

`pareto-planning` states a cap and lifts it in the next sentence: "split the TODOs into tasks of 30–100 minutes each, up to 27 tasks total. Include ALL TODOs." (`pareto-planning/SKILL.md:38-39`) and "each task at most 15 minutes, up to 150 tasks total. Include ALL TODOs." (`:46`). On 2026-12-10 a planning session in LarsArtmann/AI-Speed-Test did not write its plan by hand. It wrote the plan as data and rendered it with a small tested tool; at `21a2473` the plan covered 450 backlog items in 154 tasks. The owner asked for an exploration of what to make of that. This issue records the approach, what it solved, what it missed and the open questions. It changes no skill.

The repo is private, so paths stand for links. Its line numbers and line counts are as of `master` at `21a2473`; the skill lines are as of `49ab806` and unchanged at `1ccb9b5`. The companion issue for the gate tool is Artmann-Technologies/docs-gates#15.

## The approach

A plan is a directory: `meta.json` (facts, errata, layers, owner decisions, gates, risks, the backlog sources and a ledger) and one `tasks-<workstream>.json` per workstream. A task is `{id, title, layer, importance, impact, value, sources, depends, blocked_by, when, why, done_when, steps}`; the three ratings run from 1 to 5; a step is `[what, minutes, done when]`. The plan is `docs/planning/2026-12-10_11-06_SUPERB-three-measured-numbers-decide-local-vs-hosted.md`, rendered from the directory of the same name.

| File                              | Lines | Does                                          |
| --------------------------------- | ----- | --------------------------------------------- |
| `tools/plan_data.py`              | 266   | model, sort order, `validate()` at `:190-266` |
| `tools/plan_render.py`            | 302   | `render`, `check`, `todo`, `stats`            |
| `tools/plan_graph.py`             | 92    | three mermaid graphs from the tasks alone     |
| `tools/plan_tables.py`            | 179   | the tables                                    |
| `tools/tests/test_plan_render.py` | 345   | 24 unittests                                  |

`validate()` refuses a render when a step is outside 1 to 12 minutes, a task outside 30 to 100 minutes as the sum of its steps, a rating outside 1 to 5, tasks depend in a cycle or on an unknown id, a task is blocked by an unknown decision, or a backlog item is in no task and in no ledger row. An item that is in both fails too (`tools/plan_data.py:246-252`).

```console
$ python3 -m tools.plan_render render <plan dir> --out <plan.md>   # refuses on any rule above
$ python3 -m tools.plan_render check <plan.md>
<plan.md>: ranges, sums and order hold
$ python3 -m tools.plan_render todo <plan dir> --first 34           # TODO_LIST rows for tasks no row covers
$ python3 -m tools.plan_render stats <plan dir>                     # minutes per workstream and layer
$ python3 -m unittest tools.tests.test_plan_render
Ran 24 tests
OK
```

## What it solved

- **No number is typed twice.** The tables come from the data. Prose takes `{tasks}`, `{share}` style tokens, `fill()` replaces them from the computed tables, and an unknown token fails validation (`tools/plan_data.py:112-121`, `:261-265`). The verdict paragraph of the plan takes its hours and its share the same way (`tools/plan_data.py:137-153`). `docs-health` already asks for re-derived numbers over hand-maintained ones (`docs-health/SKILL.md:229`).
- **The backlog closes by a rule.** A ledger row is `question` (the owner decision it waits for), `done`, `declined`, `roadmap` or `rule` (each with a reason) (`tools/plan_data.py:30`, `:234-249`).
- **A hand-written part survives regeneration.** The session log is append only and is carried over on every render (`tools/plan_render.py:47`, `:175-179`; test at `tools/tests/test_plan_render.py:246`).
- **The graphs are checkable.** `mmdc` 12.0.0 renders all three.
- The planning session reports that the first render was refused for steps over the cap, for items in no task and no ledger row, and for items in both. Those counts were not re-derived. The unittests pin the three refusals (`tools/tests/test_plan_render.py:131-162`).

## What it did not solve

- **The universe of items is typed, not derived.** A source in `meta.json` is a count. At `21a2473` the plan header counted one report's next-task list as 37 items and another report's table as 30; both hold 50 rows, none struck. Render, check and validator passed. A review of the plan found it (50 and 50 since `4f568dd`, 19:31); the validator cannot see the surplus.
- **Formatting.** The rendered file is excluded from dprint (`dprint.json:18`); the plan header says an aligned table would triple its size.
- **One repo.** 1,184 lines to copy for the next one.

## The same evening

Edited 2026-12-11. Amendments took the plan to 484 items in 178 tasks (`589d855`). `todo-sync <plan dir> <TODO_LIST.md>` was added next to `todo` (`tools/plan_todo.py`, 121 lines) and rewrites the plan's rows of `TODO_LIST.md` in place, rows 34 to 178; the plan tools now have 33 unittests.

The first `todo-sync` run appended 64 rows: 24 for tasks that had no row and 40 second copies of rows that dprint had turned from `| 96 |` into `| 96  |`, because the row pattern matched only the unaligned cells the tool prints (`28df32d`, undone in `9fe1f97`). That is evidence for question 8 and for the parity question in Artmann-Technologies/docs-gates#15.

## Where it meets the skills

| The skill says                                                                                                                                                      | The plan does                                                                                                    |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| "up to 27 tasks total" (`pareto-planning/SKILL.md:38`)                                                                                                              | every item of the backlog gets a task or a ledger disposition; the cap does not hold                             |
| "each task at most 15 minutes, up to 150 tasks total" (`:46`)                                                                                                       | a 12-minute cap (`tools/plan_data.py:23`)                                                                        |
| "WRITE YOUR PLAN as a **self-contained styled HTML report** — not a flat Markdown file." (`:52`)                                                                    | Markdown rendered from JSON                                                                                      |
| a D2 graph inlined as SVG (`:58`)                                                                                                                                   | three mermaid graphs                                                                                             |
| dispositions `new row`, `existing row`, `merged`, `declined`, `done in code`; the ledger lives in the pass report (`docs-health/references/harvest-guide.md:41-45`) | `task`, `question`, `done`, `declined`, `roadmap`, `rule`; the ledger is data, rendered as a section of the plan |
| `premise re-checked <date>` on every ledger row (`docs-health/references/harvest-guide.md:52-59`)                                                                   | one date for all rows in the prose; a ledger row has no date field (`tools/plan_data.py:235`)                    |

HTML + D2 is the decided canon (`docs/status/archived/2026-07-23_15-55_skills-assessment-and-fixes-status.md:131`, `:157`). The ten SUPERB-named plans written since then in SKILLS, docs-gates and AI-Speed-Test are all Markdown, nine with a mermaid block. Three of them say why in their first lines: `.md` per the dispatching prompt or per explicit user instruction; the explicit user path wins.

## Questions to explore

1. **Two paths or one.** The skill caps the counts and says "Include ALL TODOs". What should it prescribe when the owner repeats that on a backlog of several hundred items, and below what size is the hand-written path still the better one?
2. **Where the renderer lives.** A `scripts/` directory inside `pareto-planning` travels with a per-skill install (the installer copies one skill directory, `html-report-kit/SKILL.md:23`) and has the `go run` precedent of `docs-health/assets/annotate.go` (`docs-health/SKILL.md:72`), but this repo allows no `go.mod` (`AGENTS.md:489`), so stdlib-only. docs-gates is installed wherever the battery runs, but its ADR 0001 says a public binary may judge a corpus and not rewrite one: validator and checker fit, a renderer only on stdout. Or one module per repo, the status quo. The canon puts generators and validators in `scripts/`: "Executes directly — no context cost" (`how-to-write-skills/SKILL.md:55`).
3. **A plan schema with a version.** `meta.json` has 27 keys and no version field. What is the smallest schema (meta, tasks, steps, ledger, dispositions) that a skill, a renderer in any language and docs-gates can agree on?
4. **Caps as counts or as shares.** The skill caps 27 and 150. A plan can also print the share of its minutes that each layer costs and let the owner judge. Which is the rule, which the report?
5. **The universe of backlog items.** Should a tool count each source (table rows, numbered lines) and refuse a plan whose sources cover less, instead of a number typed per source?
6. **The sort key.** Layer first, then importance x impact x customer value per hour, then the cheaper task (`tools/plan_data.py:78-90`). One point of value moves the score as much as one point of importance, and the minutes divide. Is a product the right mechanical order inside a layer?
7. **Effort honesty.** The minutes are agent work, not wall time, and some tasks wait on owner decisions. Should blocked minutes and the list of decisions be standing parts of every plan?
8. **One harvest.** A plan task id per backlog item, a command that prints the TODO_LIST rows, a ledger with one disposition vocabulary and a re-check date per row as data. Should the routed markers on the reports come out of the same data, instead of a task that writes them by hand?
9. **A plan that is neither snapshot nor living doc.** Everything but the session log is regenerated. How does that sit with "annotated non-destructively" (`docs-health/SKILL.md:40`) and with the Artifact rule that makes a plan a write-once HTML snapshot (`how-to-write-skills/SKILL.md:245-262`)? When a task ships, what is the record: the struck line or the data?
10. **Graphs and format.** Mermaid against D2, `mmdc` as a syntax gate, three views from one data set. If the data is the source and the renderer picks the output, does that confirm HTML + D2 or reopen it?

## Before any skill changes

A new cap, format or ledger rule flips verdicts in later sessions, so it is a doctrine change: three runs per arm, the old skill from git, one cross-model arm, an independent grader (`docs/doctrine-eval-protocol.md:36-39`). The plan and its data are a fixture to run it on.

💘 Generated with Crush
