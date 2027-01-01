# Plan-as-data exploration — decision record for LarsArtmann/SKILLS#8

> Point-in-time exploration record (2027-01-01). Written in response to issue
> #8 ("pareto-planning: explore plan-as-data with a validating renderer").
> It changes NO skill: every recommendation below that would touch
> `pareto-planning/SKILL.md` is gated on the doctrine-eval protocol, which is
> quoted here so the gate is visible without opening another file.

## Verified local state (2027-01-01)

- `~/projects/AI-Speed-Test` EXISTS on this machine (verified by directory
  listing), including
  `docs/planning/2026-12-10_11-06_SUPERB-three-measured-numbers-decide-local-vs-hosted`
  — the plan directory from issue #8 (`21a2473` + amendments) and its
  `tools/plan_*.py`. That directory is the eval fixture the protocol needs;
  the eval is runnable locally, no repo clone step is required.
- `docs/doctrine-eval-protocol.md` §"The bar" (lines 36-39 region) requires,
  before any skill change is called shipped: (1) ≥3 runs per arm with the
  same prompt and fixture; (2) the old arm from git, never hand-copied;
  (3) one cross-model arm; (4) an independent grader that sees only
  assertions + output. Plus the standing 2026-11-15 rule: cover both
  directions — a cap relaxation needs a probe that it does not become a
  license, a tightening that it still admits what it should.

**Rule this record operates under: the caps in `pareto-planning/SKILL.md`
("up to 27 tasks", "each task at most 15 minutes, up to 150 tasks") DO NOT
MOVE until an eval passes that bar. The recommendations below are decisions
for the record, not doctrine.**

## Answers to the ten questions

| #  | Question                      | Decision for the record                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| -- | ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | Two paths or one              | Two paths, split by size: below ~30 items the hand-written path stays better (the cap line exists for it); at ~30+ items the owner's "Include ALL TODOs" instruction routes to plan-as-data. The threshold becomes doctrine ONLY via the eval protocol — candidate fixture: the AI-Speed-Test plan data, candidate probe: the same backlog at 25 items both ways.                                                                                                                                                                                                                                                                            |
| 2  | Where the renderer lives      | `pareto-planning/scripts/` — it travels with a per-skill install, matches the canon ("executes directly — no context cost", `how-to-write-skills` §scripts) and the `go run` precedent of `docs-health/assets/annotate.go`. Stdlib-only single file (no `go.mod` in this repo, AGENTS §1). docs-gates gets only the CHECK/VALIDATE side (its ADR 0001: a public binary may judge a corpus, never rewrite one — a renderer writes files, so it cannot live there). One module per repo stays the fallback for repos that already carry the tools.                                                                                             |
| 3  | Schema with a version         | Smallest agreed schema: `meta.schema_version: 1` plus the four families (meta, tasks with inline steps, ledger, sources-with-counts). One version field, additive-only evolution; a renderer refuses an unknown major version. Without a version no second renderer can be written safely.                                                                                                                                                                                                                                                                                                                                                   |
| 4  | Caps as counts or as shares   | Counts stay the RULE (the skill's cap line is what a session can be held to); shares are the REPORT (minutes per layer/workstream as a rendered stat). A share-only plan hides a blowout; the count cap plus the share column gives both.                                                                                                                                                                                                                                                                                                                                                                                                    |
| 5  | The universe of backlog items | Yes — the validator counts each source itself (table rows, numbered lines) and refuses a plan that covers less. The 37/50 incident is exactly the hole a typed count leaves. This is validator work and is the piece docs-gates COULD carry (it judges, does not write).                                                                                                                                                                                                                                                                                                                                                                     |
| 6  | The sort key                  | Keep layer-first; keep the per-hour product as the mechanical order inside a layer; state in the skill that the score is a TIE-BREAKER the owner may override (the data makes reorder cheap — that is a plan-as-data win the hand-written path never had). No weighting change without the eval.                                                                                                                                                                                                                                                                                                                                             |
| 7  | Effort honesty                | Yes — blocked minutes and the waiting-on decisions list become standing plan fields/prints (blocked_by already exists in the schema; the stat line just needs to surface it). Agent minutes ≠ wall time gets one sentence in the plan header.                                                                                                                                                                                                                                                                                                                                                                                                |
| 8  | One harvest                   | Yes in direction, one boundary: TODO_LIST rows and the routed markers should come out of the same data as the plan, BUT the disposition vocabulary stays OWNED by docs-health (ANNOTATE owns `done at` / `Won't implement` / `NOT-DO`, HARVEST references it — AGENTS §5.5; the marker grammar is ADR 0001 in docs-gates). The plan ledger maps ONTO that vocabulary (`task`/`question`/`done`/`declined`/`roadmap`/`rule`), never forks it. The 2026-12-11 todo-sync duplicate-row incident (40 second copies from dprint-aligned cells) is the evidence that parity between plan data and docs-gates' reading must be tested, not assumed. |
| 9  | Snapshot vs living            | A plan is a LIVING artifact rendered from data — the Artifact rule's write-once HTML applies to point-in-time STATUS reports, not to plans. "Annotated non-destructively" (docs-health) applies to the RENDERED snapshots: a render may append the session log and carry it forward, never rewrite history. When a task ships, the record is the data's ledger row `done` — the struck line is the next render's output, not a hand edit.                                                                                                                                                                                                    |
| 10 | Graphs and format             | The HTML + D2 canon for STATUS reports is not reopened. For PLANS the format follows the data: the renderer picks the output, and the empirical winner so far is Markdown + mermaid (9 of 10 plans, all checked by mmdc). If a plan is ever rendered as HTML, D2 comes with it. No rule change.                                                                                                                                                                                                                                                                                                                                              |

## What an eval would have to show before `pareto-planning/SKILL.md` moves

1. Three new-skill runs on the plan-as-data path vs three old-skill runs from
   git, same fixture (the AI-Speed-Test plan directory, trimmed to a size the
   session can finish), same prompt.
2. One cross-model arm on the new path.
3. An independent grader scoring: all items covered (task or ledger), no
   number typed twice, caps/sums hold, plan readable by a fresh session.
4. Both directions: the size threshold must not swallow small backlogs into
   tooling (probe: a 10-item backlog), and the count cap must still be
   enforceable on the data path (probe: a plan that covers 50 items with 12
   tasks must be REFUSED or explicit — today's validator passes it, question
   1's threshold is what makes it a rule).

Until that eval exists and passes, this record's answers are direction, not
doctrine — which is exactly what issue #8 asked for.
