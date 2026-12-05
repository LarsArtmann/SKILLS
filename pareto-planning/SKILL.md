---
name: pareto-planning
description: Use when the user wants to plan work, break down a TODO list, identify high-impact tasks, prioritize work, or says "MAKE A PLAN", "PARETO", "comprehensive plan", "prioritize", "what should I work on first", "impact analysis", "task prioritization", "what's the 80/20", "break this down", or wants tasks sorted by impact and effort. Creates a comprehensive execution plan using the Pareto principle (80/20 breakdown).
metadata:
  tags: planning, pareto, prioritization, d2, execution-graph
allowed-tools: d2
---

# Pareto Planning

> **Input:** Takes an existing `TODO_LIST.md` (or task list) and ranks it.
> To create or verify `TODO_LIST.md` first, use the `docs-health` skill.

## Process

### Step 0: Read Prior Plans and Reports First

Before ranking anything, read the living backlog (`TODO_LIST.md`, `ROADMAP.md`)
and the most recent 2–3 plans/reports in `docs/planning/` and `docs/status/`.
A plan written without reading the last one re-dispatches work that already
shipped — the classic failure mode.

For every task you are about to rank, verify it is still open: grep the
`CHANGELOG.md` and the code for evidence it already exists. Drop or re-frame
anything already done, and record the correction in the plan's errata section so
the next session is not misled by a stale backlog.

### Step 1: Pareto Breakdown

- What are the 20% that deliver 80% of the result??! — BREAK IT DOWN!
- What are the 4% that deliver 64% of the result??! — BREAK IT DOWN!
- What are the 1% that deliver 51% of the result??! — BREAK IT DOWN!
- Start with 1%, then do 4%, then do the 20% — Then report back with everything else we still need to get done!

### Step 2: Comprehensive Plan (Medium granularity)

Create the comprehensive plan FIRST, before any fine breakdown:
split the TODOs into tasks of 30–100 minutes each, up to 27 tasks total.
Include ALL TODOs.
Sort all by importance/impact/effort/customer-value.
REPORT BACK WITH A TABLE VIEW WHEN DONE!

### Step 3: Detailed Breakdown (Fine granularity)

Then break the comprehensive plan into even smaller TODOs:
each task at most 15 minutes, up to 150 tasks total. Include ALL TODOs.
Sort all by importance/impact/effort/customer-value.
REPORT BACK WITH A TABLE VIEW WHEN DONE!

### Step 4: Write Plan to File

WRITE YOUR PLAN as a **self-contained styled HTML report** — not a flat Markdown file.
A Pareto plan is a point-in-time snapshot with rich structure (tiers, tables, execution
graphs) that benefits from visual treatment.

1. Load the shared design system: [./assets/html-report-kit/references/html-output-guide.md](./assets/html-report-kit/references/html-output-guide.md)
2. Splice a body fragment into the template: [./assets/html-report-kit/assets/report-template.html](./assets/html-report-kit/assets/report-template.html) via [./assets/html-report-kit/assets/splice-report.sh](./assets/html-report-kit/assets/splice-report.sh) ([Splice Workflow](./assets/html-report-kit/references/html-output-guide.md#splice-workflow))
3. Render the D2 execution graph to SVG via `d2 plan.d2 plan.svg`, then inline the SVG
   directly in the HTML `<body>` (no external file dependency).
4. Map plan structure to components:
   - **Stat cards** for task counts per Pareto tier (1% / 4% / 20%)
   - **Badge-coded tables** for tasks sorted by impact/effort
   - **`.card-problem`** for blockers, **`.card-solution`** for quick wins
5. Write to `docs/planning/<YYYY-MM-DD_HH_MM-SUPERB_NAME>.html`

NOTE: Use the cli to get the current date.

## Execution

> Plans are point-in-time artifacts that go stale. When a later task asks to
> bring old plans current, use [`docs-health`](../docs-health/SKILL.md) →
> **ANNOTATE** mode — annotate non-destructively, never rewrite the original plan.

> **If this plan surfaced NEW tasks** not already in `TODO_LIST.md`, add them
> there (the plan is a snapshot; `TODO_LIST.md` is the living source). To pull
> items out of this plan in bulk, run [`docs-health`](../docs-health/SKILL.md)
> → **HARVEST**.

Do not verschlimmbessern — a well-intentioned edit that makes things worse.
No speculative rewrites; every change must leave the plan and the repo
verifiably no worse than you found them.

## Git Workflow

1. Before you start: run `git status`. If the tree is dirty, commit pending work ONLY
   when the repo's commit policy (its `AGENTS.md`) or the user asks the session to
   commit, with a VERY DETAILED commit message — never sweep someone else's pending
   work into a commit of your own; otherwise note the dirty paths in the plan and
   plan against the working tree as it is.
2. After each significant change: run `git status`, then apply the same policy check.
   Commit policy is a property of the repo the skill runs in, not of this skill: some
   repos' `AGENTS.md` tells sessions to commit their own artifacts, many rely on an
   auto-commit daemon, and a session must never create a commit the repo's rules did
   not ask for. When that policy or the user asks, commit the plan's own changes with
   a VERY DETAILED commit message; otherwise leave them in the working tree for the
   user or the repo's auto-commit mechanism.
3. Do not push unless the user explicitly requests it.

## Full Execution Mode

After the plan is approved:

```
NOW GET SHIT DONE! The WHOLE TODO LIST! Keep going until everything works and you think you did a great job!
WE HAVE ALL THE TIME IN THE WORLD, DO NOT STOP UNTIL THE ENTIRE LIST IS FINISHED and VERIFIED!
BTW: DO NOT BREAK BUILD & Use MULTIPLE Tasks to get multiple of your Todos done at the same time!
```
