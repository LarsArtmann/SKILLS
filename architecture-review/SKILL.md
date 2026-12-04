---
name: architecture-review
description: Use when the user asks about architecture quality, scalability, modularity, coupling and cohesion, service orientation, composability, or says "architecture review", "review my architecture", "architecture audit", "architecture quality", "how modular is this", "coupling analysis", or wants to assess the structural health of a codebase. Reviews the current architecture and gives a structural assessment. Distinct from full-code-review (covers all issue types file-by-file, not just architecture) and code-quality-scan (automated tools only, no architectural judgment). Also distinct from architecture-visualization (renders D2 diagrams of current vs ideal structure — pictures, not judgment) and architecture-deepening (finds shallow modules and shortlists refactor candidates, then grills the chosen one's design — this skill grades the whole structure instead of proposing refactors).
metadata:
  tags: architecture, scalability, modularity, service-oriented, composable
---

# Architecture Review

## Questions to Answer

1. How scalable/modular is the current Architecture?
2. How can we make this repo more:
   - Service oriented?
   - Composable?

## Output

Write the review to `docs/architecture-understanding/YYYY-MM-DD_HH-mm_<name>.html` where
`<name>` is a short descriptive slug for the review focus (e.g. `modularity`,
`service-orientation`, `coupling`). Use the current timestamp for the date prefix. Create
the directory if it doesn't exist.

**Before writing anything, read the series context:**

1. **Read prior reports in the series.** List `docs/architecture-understanding/*.html`
   and skim the most recent 1-3 (TOC + scores + roadmaps) — cross-reference prior
   reviews and their still-open roadmap items instead of re-deriving them as new.
2. **Splice the template, never transcribe.** Write only a body fragment
   (top-bar through `</main>`) and inject it into
   [./assets/html-report-kit/assets/report-template-editorial.html](./assets/html-report-kit/assets/report-template-editorial.html)
   with [./assets/html-report-kit/assets/splice-report.sh](./assets/html-report-kit/assets/splice-report.sh)
   (`--extract` dumps the scaffold; contract:
   [Splice Workflow](./assets/html-report-kit/references/html-output-guide.md#splice-workflow)).
   The CSS travels inside the untouched shell, so hand-transcribed drift cannot
   happen; never re-type CSS or structure from memory or another report's
   rendered source. The editorial-light variant is the kit's
   assignment for an architecture review; the dark dashboard suits scan output and
   high-density metric pages, not a judged assessment.

Use the shared design system from the `html-report-kit` skill:

- Design spec: [./assets/html-report-kit/references/html-output-guide.md](./assets/html-report-kit/references/html-output-guide.md)

Map the review to visual components:

- **Stat cards** for module/package count, coupling score, interface count
- **`.card-problem`** for coupling hotspots, scalability blockers
- **`.card-solution`** for composability wins and concrete recommendations
- **Before/after comparison** for current vs. proposed architecture
- **Numbered-step components** for the action roadmap

> Architecture reviews are point-in-time snapshots. When a later task asks to
> bring old reviews current, use [`docs-health`](../docs-health/SKILL.md) →
> **ANNOTATE** mode — annotate non-destructively, never rewrite.
>
> **The action roadmap above is forward-looking work.** If it isn't already in
> `TODO_LIST.md` / `ROADMAP.md`, run [`docs-health`](../docs-health/SKILL.md) →
> **HARVEST** to pull it out — otherwise the roadmap rots in this timestamped
> file. (The canonical "when to run HARVEST" rule lives in docs-health; do not
> restate it here.)

## Process

1. **Map the structure** — generate the dependency graph, identify layers, catalog public API surfaces, measure module sizes. See [./references/review-methodology.md](./references/review-methodology.md) → Structural mapping.
2. **Analyze dependencies** — detect cycles, measure coupling metrics (afferent/efferent), check dependency direction (domain should NOT import infrastructure). See [./references/review-methodology.md](./references/review-methodology.md) → Dependency analysis.
3. **Check domain alignment** — map domain concepts to code modules, look for split-brain patterns (the same concept defined or configured in two places, so the two drift apart), evaluate naming against domain language. See [./references/review-methodology.md](./references/review-methodology.md) → Domain alignment.
4. **Identify pain points** — change ripple analysis, god modules, dead code, testing pain. See [./references/review-methodology.md](./references/review-methodology.md) → Pain point identification.
5. **Score each dimension** — Coupling, Cohesion, Modularity, Composability, Scalability, Service Orientation, Dependency Direction. See [./references/assessment-rubric.md](./references/assessment-rubric.md) for the 1-5 rubric.
6. **Write the action roadmap** — concrete recommendations with priority levels (P0-P3), impact, effort, and ordering constraints. See [./references/review-methodology.md](./references/review-methodology.md) → Recommendation framework.

## Related Skills

- **architecture-visualization** — renders D2 `.d2`/`.svg` diagram pairs into the
  same `docs/architecture-understanding/` directory. When the user wants pictures
  of the current vs. ideal structure rather than a scored assessment, use it; the
  two compose — visualize the structure first, then review it.
- **architecture-deepening** — when the user does not want a scorecard but a
  shortlist of refactors (deepen shallow modules, relocate seams, restore
  locality), use it. It writes a candidate brief into the same directory, then
  grills the chosen candidate; this skill grades the whole structure.
- **census-digest** — when a domain-alignment finding hinges on which of two
  terms the fleet actually uses (this review sees one repo), its
  `scripts/census.sh terms` counts the glossaries per name across every repo.
