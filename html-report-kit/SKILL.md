---
name: html-report-kit
description: >
  Use when a skill needs to write a styled, self-contained HTML report, dashboard,
  proposal, audit, or review — instead of a flat Markdown file. Triggers on phrases
  like "HTML report", "styled report", "dashboard", "audit output", " Bauhaus design",
  "dark theme report", or "generate HTML". Loads the shared Bauhaus CSS tokens,
  report templates, and copy-paste components from this kit.
metadata:
  tags: html, report, design-system, template, dark-theme, light-theme, editorial, shared-assets
---

# HTML Report Kit

A shared design system so every skill that produces a point-in-time report uses the **same
visual language** — semantic colors, consistent components, responsive layout — rather than each
reinventing its own.

## Canonical Source & Vendoring

This directory is the **single source of truth** for the kit. Consumer skills do NOT reference it
via sibling paths (`../html-report-kit/`) — that breaks under per-skill install
(`bunx skills add LarsArtmann/SKILLS@<one-skill>`, which copies only one directory). Instead, the
kit is **vendored** into each consumer's own `assets/html-report-kit/`, and consumers reference it
intra-skill via `./assets/html-report-kit/...`.

To propagate edits to all consumers, run from the repo root:

```bash
./scripts/sync-html-kit.sh          # regenerate vendored copies in all consumers
./scripts/sync-html-kit.sh --check  # CI: exit 1 if any vendored copy drifted
./scripts/sync-html-kit.sh --list   # list consumer skills
```

The vendored copy excludes this `SKILL.md` so the skills CLI doesn't detect a nested skill.
**Edit the kit here; never hand-edit `<consumer>/assets/html-report-kit/`.**

## Two Template Variants

| Variant             | File                                                                               | Best for                                                                  |
| ------------------- | ---------------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| **Dark dashboard**  | [./assets/report-template.html](./assets/report-template.html)                     | Status dashboards, scan results, high-density metrics                     |
| **Editorial light** | [./assets/report-template-editorial.html](./assets/report-template-editorial.html) | Adoption feedback, architecture reviews, audit briefs, long-form findings |

Both templates include the same component vocabulary (hero, stat/score cards, issue cards,
callouts, strengths list, dep-tree, before/after, numbered steps, footer). Pick the variant
whose tone matches the report audience.

## When to Use HTML vs Markdown

The `Artifact` decision rule (see `how-to-write-skills/SKILL.md`):

| lifecycle | audience    | mutability | → format |
| --------- | ----------- | ---------- | -------- |
| Snapshot  | HumanReport | WriteOnce  | **HTML** |
| Living    | ToolParsed  | Upsert     | Markdown |
| Living    | EndUserDoc  | Upsert     | Markdown |

**HTML is for snapshot reports** — status updates, reviews, plans, proposals, audits.
**Markdown is for living docs** — `FEATURES.md`, `TODO_LIST.md`, `AGENTS.md`.

## How Other Skills Use This Kit

1. Read [./references/html-output-guide.md](./references/html-output-guide.md) for the full
   design spec: required sections, color tokens, component catalog, syntax highlighting —
   including the **Series Discipline** rules: read prior reports in the target series
   before writing, and never transcribe template CSS.
2. Choose a starting template:
   - Dashboard-style reports → [./assets/report-template.html](./assets/report-template.html)
   - Editorial/review-style reports → [./assets/report-template-editorial.html](./assets/report-template-editorial.html)
3. **Write only a body fragment; splice it into the untouched template shell** with
   [./assets/splice-report.sh](./assets/splice-report.sh):

   ```bash
   ./assets/splice-report.sh --extract ./assets/report-template.html > body.html
   #   edit body.html: top-bar, sidebar TOC, <main> content, footer
   ./assets/splice-report.sh ./assets/report-template.html docs/status/<date>_<slug>.html body.html \
     --title "<document title>"
   ./assets/splice-report.sh --lint-report docs/status/<date>_<slug>.html   # exit 0 required
   ```

   The fragment spans the top-bar line through `</main>` (exact contract:
   [Splice Workflow](./references/html-output-guide.md#splice-workflow) in the guide);
   the shell carries the about 1,050-line stylesheet, so agent-authored token drift is
   impossible by construction. body.html is scratch — delete it after splicing. The
   lint is the gate before a report is saved: it fails a placeholder, a dangling
   anchor, a broken landmark structure, an inline style attribute, a skipped heading
   level, an unscoped `<th>`, and every finding of
   [./scripts/check-contrast.sh](./scripts/check-contrast.sh).
4. Look at [./references/example-editorial-report.html](./references/example-editorial-report.html) for a fully rendered example.
5. Output to the skill's designated path (typically `docs/<category>/<date>_<slug>.html`).

Before calling a report done, check its citations: if it cites source locations as
`path:line`, run [./scripts/check-report-citations.sh](./scripts/check-report-citations.sh)
on the report. It prints every cited line verbatim (or `MISSING FILE` / `LINE OUT OF RANGE`),
so line-number drift is caught before the report ships. Each citation resolves to the first
existing file among: the report's directory, the cwd, then a cross-repository root. A first
path segment naming another repository (`go-daemon/sse.go:42-107`) resolves under
`--roots NAME=DIR` (repeatable or comma-separated, wins over the root base) or under
`--root-base DIR` (default `$HOME/projects` when it exists). A report named `<lib>.md`
additionally resolves bare paths (`stream.go:83`) under `<root-base>/<lib>/`, so a library
report can cite its own checkout. Pass `--project DIR` for a library report of another
project: bare paths (`cmd/bn/csvutil.go:207`) then resolve under DIR right after the report's
directory, so the check runs from any cwd. A line range is `42-107`, `42–107` (en dash) or
`42..107`:

```bash
./scripts/check-report-citations.sh docs/status/<date>_<slug>.html
# cross-repository citations: map names to checkouts, or rely on the root base
# ./scripts/check-report-citations.sh --root-base ~/projects --roots go-daemon=~/src/go-daemon docs/status/<date>_<slug>.html
./scripts/check-report-citations.sh --self-test   # 23 hermetic probes on fixtures
```

Ship the report only at exit 0: exit 1 means at least one citation did not resolve, exit 2 a
usage error.

Both templates meet WCAG 2.1 AA and print as one light report. The rules a fragment
must keep are the guide's
[Accessibility floor](./references/html-output-guide.md#accessibility-floor); the
measured contrast of every token pair is in
[./references/wcag-review.md](./references/wcag-review.md). After changing a template,
run `./assets/splice-report.sh --self-test` (round-trip, one planted mutant per lint
leg, contrast self-test) before the re-vendor.

## Design Principles

- **Web-platform behaviour is owned by the installed `modern-web-guidance`
  skill** — this kit does not restate its guidance; query it when a report
  needs platform behaviour beyond the kit's own CSS
- **Single file, zero dependencies** — no CDN, no JS, no build step, no external fonts by default
- **Two themes** — dark dashboard and warm editorial light, both using CSS custom properties
- **Semantic color coding** — problem/solution/warning meanings are consistent across both themes
- **Responsive** — sidebar collapses on narrow viewports, grids collapse on mobile
- **Readable and printable** — every colour pair meets WCAG 2.1 AA on screen and on
  paper; a status fill sets its `--on-*` ink in the same CSS rule
- **Manual syntax highlighting** via `.tok-*` classes (language-agnostic)
