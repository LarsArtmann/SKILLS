# WCAG 2.1 AA review — Bauhaus templates

The kit's accessibility record: what was measured, what failed, what was fixed, and
what is still not covered. A ratio here is computed from the resolved token values
(rgba blends flattened over their surface) by
[`../scripts/check-contrast.sh`](../scripts/check-contrast.sh); the same script is a
gate, so the numbers below cannot silently go stale — a template that drops under a
floor fails `assets/splice-report.sh --lint-report` and `check-skills.sh` check 21.

Not a screen-reader pass: keyboard and screen-reader behaviour beyond focus visibility,
landmarks and names is untested.

## History

| Date       | Event                                                                                                                                                                                                                                           |
| ---------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-11-23 | First mechanical review (T96). Faint text failed in both templates; the light accent (`.eyebrow`, `h2 .num`) failed at 3.78:1; two `<nav>`s had no label; five `<th>` without `scope`. Smooth scrolling got its `prefers-reduced-motion` guard. |
| 2026-12-19 | Repair and re-audit (T237). Every finding below closed; the measurement became a gate and the matrix was regenerated.                                                                                                                           |

## What changed on 2026-12-19

- **Light red darkened** from `#e63946` (3.78:1 on paper) to `#c11f2c` (5.44:1), so the
  accent passes as text: links, eyebrow, section numerals, outlined badges.
- **Faint text raised** to 4.5:1 or better on every surface (`--text-faint` from 0.45 to
  0.62 alpha on light, 0.52 on dark): table headings, stat labels, footers, captions.
- **Ink tokens added.** A status fill now sets its text colour with `--on-problem`,
  `--on-solution`, `--on-warning`, `--on-accent` or `--on-text` in the same rule. Three
  light-template fills had carried paper-coloured text that read at 1.3:1 to 3.3:1.
- **`--warning-ink`** gives the warning meaning a colour that passes as text or as a
  line on paper (`#8a5a00`, 5.38:1); the yellow stays a fill.
- **Print palette.** Both variants print as one light report: the print block remaps the
  semantic layer and the inks, drops the top bar, sidebar and shape cluster, and shows
  external link URLs. Before, a dark report printed light text on white paper.
- **`color-scheme`** declared in both templates, with a matching `<meta>`.
- **Code palette as tokens** (`--code-*`), measured on the code ground; every colour
  passes 4.5:1.
- **Structure.** Top bar is a `<header>` landmark; each `<nav>` is labelled ("Sections"
  for the sidebar, "Contents" for the inline TOC); the sidebar "Contents" title is no
  longer a heading inside the navigation; every `<th>` has `scope`; card and step titles
  are `h3`; decorative glyphs (section numerals, strength checks, step counters, hero
  shapes) are `aria-hidden`.
- **Readability and input.** Text blocks stop at 70 characters per line; a visible
  focus ring on every interactive element; overflowing code blocks, tables and diagrams
  are keyboard-scrollable regions with an accessible name; the scrollspy sets
  `aria-current` and no longer leaves two links active.
- **Gates.** `scripts/check-contrast.sh` (token matrix, fill/ink pairing, print
  palette) runs inside `splice-report.sh --lint-report`, the kit `--self-test` plants a
  mutant per lint leg, and `check-skills.sh` check 21 runs that self-test on every gate
  run.

## Measured contrast

Every pair the two stylesheets paint, against its WCAG floor, on screen and with the
print palette. A `-` is a pair the variant does not paint. Regenerate with the command
under [Re-running this review](#re-running-this-review); that command shortens the
column names, and `dprint fmt` from the repo root re-aligns the table afterwards.

| Pair                                            | Floor | Consumers                                    | Dark screen | Dark print | assets/Light screen | assets/Light print |
| ----------------------------------------------- | ----- | -------------------------------------------- | ----------- | ---------- | ------------------- | ------------------ |
| `text on surface`                               | 4.5   | body copy, table cells                       | 17.49       | 18.88      | 17.13               | 18.88              |
| `text on surface-raised`                        | 4.5   | cards, issue cards, callouts                 | 16.04       | 18.88      | 18.88               | 18.88              |
| `text on surface-sunken`                        | 4.5   | inline code, neutral tags                    | 16.36       | 17.13      | 15.35               | 17.13              |
| `text-muted on surface`                         | 4.5   | secondary prose, sidebar links               | 9.24        | 12.63      | 7.26                | 12.63              |
| `text-muted on surface-raised`                  | 4.5   | card prose, neutral badges                   | 8.75        | 12.63      | 7.62                | 12.63              |
| `text-faint on surface`                         | 4.5   | footer, arrows, meta lines                   | 5.26        | 7.46       | 5.12                | 7.46               |
| `text-faint on surface-raised`                  | 4.5   | table headings, stat labels, issue locations | 5.15        | 7.46       | 5.29                | 7.46               |
| `accent on surface`                             | 4.5   | in-content links, section numerals, eyebrow  | 10.83       | 6.00       | 5.44                | 6.00               |
| `accent on surface-raised`                      | 4.5   | links inside cards                           | 9.93        | 6.00       | 6.00                | 6.00               |
| `accent on surface-sunken`                      | 4.5   | diagram root node                            | 10.13       | -          | 4.88                | -                  |
| `problem on surface`                            | 4.5   | outlined badges, negative verdicts           | 6.95        | 6.00       | 5.44                | 6.00               |
| `problem on surface-raised`                     | 4.5   | outlined badges inside cards                 | 6.37        | 6.00       | 6.00                | 6.00               |
| `problem on surface-sunken`                     | 4.5   | unwanted dependency, zebra rows              | 6.50        | -          | 4.88                | -                  |
| `solution on surface`                           | 4.5   | strength checks, positive verdicts           | 8.92        | 12.36      | 11.21               | 12.36              |
| `solution on surface-raised`                    | 4.5   | outlined badges inside cards                 | 8.18        | 12.36      | 12.36               | 12.36              |
| `solution on surface-sunken`                    | 4.5   | wanted dependency, zebra rows                | 8.35        | -          | 10.05               | -                  |
| `warning-ink on surface`                        | 4.5   | warning stripes, warning badge text          | 13.16       | 5.93       | 5.38                | 5.93               |
| `warning-ink on surface-raised`                 | 4.5   | warning card and callout stripes             | 12.07       | 5.93       | 5.93                | 5.93               |
| `border-strong on surface`                      | 3     | heading rules, card stripes, stat bars       | 3.33        | 18.88      | 3.47                | 18.88              |
| `border-strong on surface-raised`               | 3     | card stripes, table heading rule             | 3.35        | 18.88      | 3.54                | 18.88              |
| `on-problem on problem`                         | 4.5   | severity chips, badges, nodes, score tiles   | 6.95        | -          | 5.44                | -                  |
| `on-solution on solution`                       | 4.5   | severity chips, badges, nodes, score tiles   | 8.92        | -          | 11.21               | -                  |
| `on-warning on warning`                         | 4.5   | severity chips, badges, score tiles          | 13.16       | -          | 12.88               | -                  |
| `on-accent on accent`                           | 4.5   | hero badge, core node, text selection        | 10.83       | -          | 5.44                | -                  |
| `on-text on text`                               | 4.5   | top bar, light code blocks and table heads   | 17.49       | -          | 17.13               | -                  |
| `warning on codebg`                             | 4.5   | links inside code blocks                     | 12.31       | 5.93       | 12.88               | 5.93               |
| `text-faint on mix(problem,8,surface-raised)`   | 4.5   | locations inside problem cards               | 4.92        | -          | -                   | -                  |
| `text-faint on mix(solution,8,surface-raised)`  | 4.5   | locations inside solution cards              | 4.85        | -          | -                   | -                  |
| `text-faint on mix(warning,8,surface-raised)`   | 4.5   | locations inside warning cards               | 4.76        | -          | -                   | -                  |
| `text-faint on mix(solution,10,surface-raised)` | 4.5   | teal callout                                 | 4.75        | -          | 4.97                | -                  |
| `text-faint on mix(warning,10,surface-raised)`  | 4.5   | amber callout                                | 4.63        | -          | -                   | -                  |
| `code-keyword on codebg`                        | 4.5   | syntax highlighting                          | 8.11        | 18.88      | 8.48                | 18.88              |
| `code-type on codebg`                           | 4.5   | syntax highlighting                          | 10.81       | 18.88      | 11.31               | 18.88              |
| `code-string on codebg`                         | 4.5   | syntax highlighting                          | 9.87        | 18.88      | 10.33               | 18.88              |
| `code-comment on codebg`                        | 4.5   | syntax highlighting                          | 6.50        | 7.46       | 6.63                | 7.46               |
| `code-func on codebg`                           | 4.5   | syntax highlighting                          | 7.86        | 18.88      | 8.22                | 18.88              |
| `code-number on codebg`                         | 4.5   | syntax highlighting                          | 8.87        | 18.88      | 9.29                | 18.88              |
| `code-generic on codebg`                        | 4.5   | syntax highlighting                          | 6.82        | 18.88      | 7.14                | 18.88              |
| `code-builtin on codebg`                        | 4.5   | syntax highlighting                          | 11.76       | 18.88      | 12.31               | 18.88              |
| `code-punct on codebg`                          | 4.5   | syntax highlighting                          | 9.54        | 12.63      | 9.84                | 12.63              |
| `code-attr on codebg`                           | 4.5   | syntax highlighting                          | 12.31       | 18.88      | 12.88               | 18.88              |

Lowest margins to watch when a primitive changes: `--text-faint` on the light surface
(5.12:1), the amber callout's faint text on the dark dashboard (4.63:1), and
`--border-strong` on the dark surface (3.33:1 against a 3:1 floor).

## Structure

| Check                                                  | Before 2026-12-19                       | Now                                                               |
| ------------------------------------------------------ | --------------------------------------- | ----------------------------------------------------------------- |
| Landmarks (`header`, `nav`, `main`, `aside`, `footer`) | top bar was a `<div>`                   | `<header class="top-bar">`; one `<main>` per report               |
| Heading order                                          | dark sidebar `h3` before the first `h2` | sidebar title is a `<p>`; levels step one at a time (lint gate)   |
| `<nav>` labels                                         | two unlabelled navs                     | `aria-label="Sections"`, `aria-label="Contents"`                  |
| `<th>` scope                                           | 5 without scope per template            | all `scope="col"` (lint gate)                                     |
| Fills and ink                                          | paper text on three light fills         | `--on-*` set with every fill (contrast gate)                      |
| Decorative glyphs                                      | section numerals, checks read aloud     | `aria-hidden="true"` on numerals, checks, counters, shape cluster |
| Focus visibility (`:focus-visible`)                    | present                                 | present, 2px outline with offset                                  |
| Motion                                                 | `prefers-reduced-motion` guard (11-23)  | unchanged                                                         |
| Print                                                  | dark report printed light-on-white      | one light report, fills dropped, links show URLs (contrast gate)  |

## Browser evidence (2026-12-19)

Measured in headless Chromium with axe-core 4.10 on a synthetic report that
instantiates every class of a stylesheet: **zero violations** for each template at
1440px and 390px, on screen and (rendered through the print stylesheet) for the dark
report. axe reports only "incomplete" for colour contrast on nodes whose whole text is
a diagram glyph (`→`, `◆`); those pairs are in the matrix above. The two
kit-owned reports were re-spliced from the repaired shells and pass the same run:
[`example-editorial-report.html`](./example-editorial-report.html) and
`architecture-deepening/assets/sample-candidate-brief.html`.

This was a one-off run against the templates as shipped that day; it is not a repo
gate. Repeat it after a structural template change.

## Not covered

- A real screen reader (VoiceOver, NVDA, JAWS): reading order, announcement of the
  scrollspy's `aria-current`, table navigation with `scope`.
- Zoom and reflow at 400%: only the 390px viewport was checked.
- Hand-written rules in a report's own `<style>` block that paint text in a pair the
  matrix does not list; the gate sees only listed pairs.
- Forced-colors (Windows High Contrast Mode) and dark-mode overrides by the OS.

## Changing a token or painting a new pair

1. Edit the value in both templates' `:root`, and in the print palette when the
   pair is painted on paper. Keep fill and ink together: a changed fill colour
   changes its `--on-*` pair.
2. Measure both templates with `scripts/check-contrast.sh`. A pair that fell
   under its floor fails by name; raise the value, never lower the floor.
3. Run `assets/splice-report.sh --self-test` (round-trip, one mutant per lint
   leg, contrast mutants), then look at one report of each variant on screen and
   in print preview — a ratio says nothing about layout.
4. Re-vendor (`scripts/sync-html-kit.sh` from the repo root, then `--check`) and
   regenerate the table above with `--table`.
5. A rule that paints text in a pair the matrix does not list must add that
   pair to the script's matrix, or the gate cannot see it.

## Re-running this review

```bash
cd html-report-kit
# 1. The gate: exits 0 when every listed pair meets its floor, screen and print
scripts/check-contrast.sh assets/report-template.html assets/report-template-editorial.html

# 2. The table above
scripts/check-contrast.sh --table assets/report-template.html assets/report-template-editorial.html |
  sed 's/report-template-editorial\.html/Light/g; s/report-template\.html/Dark/g'

# 3. The planted mutants: each defect class must fail by name
scripts/check-contrast.sh --self-test
```

No open item remains from the 2026-11-23 review. A new finding goes into this file
with its date, its ratio and its fix, and a new painted pair into the script's matrix
before it ships.
