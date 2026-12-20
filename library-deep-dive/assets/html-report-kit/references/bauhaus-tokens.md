# Bauhaus Design System — Token Architecture

> Canonical spec for the unified token vocabulary shared by both templates.
> Edit the kit here; re-vendor via `scripts/sync-html-kit.sh`.

## Design Intent

Bauhaus = **form follows function**. Primary colors (red, blue, yellow) on a neutral
paper ground. Heavy weights. Geometric shapes. No decoration that doesn't encode meaning.

This replaces the prior Tailwind-default palette (indigo on slate-900) which was the
most recognizable "AI-generated" combination in production.

## Two Variants, One Vocabulary

The previous templates used **different token names for the same concepts**
(`--bg-elevated` vs `--bg-card`, `--rose` vs `--coral`). That split brain is gone.
Both templates now share the **same semantic token names**; only the primitive
values differ.

```css
/* Shared semantic layer — SAME NAMES in both templates */
:root {
	color-scheme: dark; /* or light: form controls and scrollbars follow the theme */

	/* Surfaces */
	--surface: <primitive>; /* page background */
	--surface-raised: <primitive>; /* cards, elevated panels */
	--surface-sunken: <primitive>; /* code blocks, inset areas */

	/* Text */
	--text: <primitive>; /* primary body text */
	--text-muted: <primitive>; /* secondary text */
	--text-faint: <primitive>; /* labels, captions — still 4.5:1 or better */

	/* Lines */
	--border: <primitive>; /* hairlines: decoration only, below 3:1 by design */
	--border-strong: <primitive>; /* rules that structure the page: 3:1 or better */

	/* Semantic status — SAME in both templates */
	--accent: <primitive>; /* primary brand accent */
	--problem: <primitive>; /* errors, critical findings */
	--solution: <primitive>; /* good news, passing tests */
	--warning: <primitive>; /* cautions, warnings — a FILL colour */
	--warning-ink: <primitive>; /* the warning meaning as text or as a line on a surface */

	/* Ink for saturated fills — always set together with its fill */
	--on-problem: <primitive>; /* text on a --problem fill */
	--on-solution: <primitive>; /* text on a --solution fill */
	--on-warning: <primitive>; /* text on a --warning fill */
	--on-accent: <primitive>; /* text on an --accent fill */
	--on-text: <primitive>; /* text on a --text fill */

	/* Code palette — same values in both templates, both code grounds are dark */
	--code-keyword: <primitive>;
	--code-type: <primitive>;
	--code-string: <primitive>;
	--code-comment: <primitive>;
	--code-func: <primitive>;
	--code-number: <primitive>;
	--code-generic: <primitive>;
	--code-builtin: <primitive>;
	--code-punct: <primitive>;
	--code-attr: <primitive>;

	/* Shape */
	--radius: 0px; /* Bauhaus = sharp corners by default */
	--radius-sm: 0px;

	/* Type */
	--font-heading: <stack>;
	--font-body: <stack>;
	--font-mono: <stack>;
}
```

### Why semantic tokens win

1. **Portability** — markup using `.issue-critical` or `var(--problem)` works in either theme.
2. **No split brain** — one vocabulary to learn, not two.
3. **Easy theming** — swapping palette = editing primitive values only.
4. **Self-documenting** — `var(--problem)` reads as intent; `var(--rose)` reads as a color name.

## `color-mix()` Replaces Glow Tokens

The previous kit defined **paired tokens** for every accent (`--rose` + `--rose-glow`,
`--amber` + `--amber-light`, etc.). That's 8 redundant tokens computed by hand.

Modern CSS `color-mix()` derives translucent variants on demand from the solid token:

```css
/* Old: two tokens, hand-maintained */
background: var(--rose-glow); /* rgba(244, 63, 94, 0.15) */

/* New: derived from one token */
background: color-mix(in srgb, var(--problem) 15%, transparent);
```

This eliminates ~8 tokens and removes the drift risk of glow values falling out of
sync with their solid parents. Browser support: Chrome 111+, Safari 16.2+, Firefox 113+
(all shipping since early 2023).

## Primitive Palettes

### Bauhaus Light (editorial template)

```css
:root {
	color-scheme: light;
	--color-paper: #f4f4f0; /* warm off-white ground */
	--color-paper-2: #ffffff; /* raised card */
	--color-paper-3: #e8e8e2; /* sunken code area */
	--color-ink: #111111; /* near-black text */
	--color-red: #c11f2c; /* problem + accent: 5.44:1 on paper as text */
	--color-blue: #1d3557; /* solution */
	--color-yellow: #f4d35e; /* warning fill only: 1.33:1 on paper as text */
	--color-hairline: rgba(17, 17, 17, 0.14);
	--color-hairline-strong: rgba(17, 17, 17, 0.5);

	/* Map semantic → primitive */
	--surface: var(--color-paper);
	--surface-raised: var(--color-paper-2);
	--surface-sunken: var(--color-paper-3);
	--text: var(--color-ink);
	--text-muted: rgba(17, 17, 17, 0.72);
	--text-faint: rgba(17, 17, 17, 0.62);
	--border: var(--color-hairline);
	--border-strong: var(--color-hairline-strong);
	--accent: var(--color-red);
	--problem: var(--color-red);
	--solution: var(--color-blue);
	--warning: var(--color-yellow);
	--warning-ink: #8a5a00; /* the warning meaning as text: 5.38:1 on paper */

	--on-problem: var(--surface); /* paper on the red: 5.44:1 */
	--on-solution: var(--surface); /* paper on the navy: 11.21:1 */
	--on-warning: var(--text); /* ink on the yellow: 12.88:1 */
	--on-accent: var(--surface);
	--on-text: var(--surface);
}
```

### Bauhaus Dark (dashboard template)

```css
:root {
	color-scheme: dark;
	--color-graphite: #0e0e10; /* page ground */
	--color-graphite-2: #18181d; /* raised card */
	--color-graphite-3: #16161a; /* sunken code area */
	--color-bone: #f4f4f0; /* primary text */
	--color-red: #ff6b6b; /* problem (lifted for dark) */
	--color-blue: #6eb5ff; /* solution (lifted for dark) */
	--color-yellow: #f4d35e; /* warning */
	--color-amber: #ffb347; /* accent (warmer than yellow for emphasis) */
	--color-hairline: rgba(244, 244, 240, 0.12);
	--color-hairline-strong: rgba(244, 244, 240, 0.38);

	/* Map semantic → primitive */
	--surface: var(--color-graphite);
	--surface-raised: var(--color-graphite-2);
	--surface-sunken: var(--color-graphite-3);
	--text: var(--color-bone);
	--text-muted: rgba(244, 244, 240, 0.72);
	--text-faint: rgba(244, 244, 240, 0.52);
	--border: var(--color-hairline);
	--border-strong: var(--color-hairline-strong);
	--accent: var(--color-amber);
	--problem: var(--color-red);
	--solution: var(--color-blue);
	--warning: var(--color-yellow);
	--warning-ink: var(--warning); /* yellow reads on graphite: 13.16:1 */

	--on-problem: var(--surface); /* graphite on every saturated fill */
	--on-solution: var(--surface);
	--on-warning: var(--surface);
	--on-accent: var(--surface);
	--on-text: var(--surface);
}
```

**Note on color lifting:** a status colour must pass as TEXT on its ground, so each
variant picks the lightness that clears 4.5:1 there. The light-template red moved from
`#e63946` (3.78:1 on paper) to `#c11f2c` (5.44:1) on 2026-12-19; dark uses `#ff6b6b`
on graphite (6.95:1) — same hue, the lightness each ground needs. The one colour that
cannot pass as text on paper is the yellow (1.33:1), which is why the light template
carries `--warning-ink` for text and lines and reserves `--warning` for fills.

## Ink Tokens and Fill Pairing

A status fill and the text on it are one decision, so they travel together. **A rule
whose `background` is `var(--problem)`, `var(--solution)`, `var(--warning)`,
`var(--accent)` or `var(--text)` sets `color: var(--on-<same>)` in the same block.**

```css
/* A severity chip: fill and ink in one place */
.severity-critical {
	background: var(--problem);
	color: var(--on-problem);
}
```

Why the token and not a colour that happens to pass: the ink flips per variant (paper
on the light red, graphite on the dark red, ink on the yellow) and again in print, and
only the token follows. Before 2026-12-19 three light-template fills carried
`--surface`-coloured text that read at 1.3:1 to 3.3:1. `scripts/check-contrast.sh`
fails a fill without its ink ("fill without its ink") and measures every ink on its
fill.

For the warning meaning as **text or a line** on a surface (a callout stripe, badge
text) use `--warning-ink`; in the dark template it is the yellow itself, in the light
template a brown that passes on paper.

## Print Palette

Both variants print as one light report. The `@media print` block remaps the whole
semantic layer — surfaces to white, text to near-black, every status colour to its
light-template ink — and the five `--on-*` inks to text colours, because the fills are
not printed. The top bar, the sidebar and the hero shape cluster are dropped, external
links show their URL, and code and tables wrap instead of clipping. A reader who forces
background graphics still gets readable text: no printed element depends on a fill.

The contrast gate measures the matrix a second time with the print palette and fails
a template whose print block does not remap it ("no print palette").

## The Contrast Floor

WCAG 2.1 AA is the floor for every pair the templates paint: **4.5:1** for text
(1.4.3), **3:1** for lines that carry meaning (1.4.11). Three rules follow:

- `--text`, `--text-muted` and `--text-faint` all pass 4.5:1 on every surface. Faint is
  for de-emphasis, never for text the reader must squint at.
- `--border-strong` passes 3:1; `--border` does not and is decoration only — never the
  sole carrier of a meaning (a required-field outline, a selected state).
- Every `--code-*` colour passes 4.5:1 on the code ground of both templates.

The measured matrix (every pair, screen and print, both templates) lives in
[`wcag-review.md`](./wcag-review.md) and is regenerated by
`scripts/check-contrast.sh --table assets/report-template.html assets/report-template-editorial.html`.
A pair that is not in that matrix is not licensed: when a new rule paints text, add its
row to the script so the gate measures it.

## Type Stacks (System Fonts Only)

The kit's "zero external dependencies" rule means **no Google Fonts**. The Bauhaus
vibe comes from heavy weights and tight tracking, not a specific typeface —
system sans + system mono carry it fine.

```css
--font-heading:
	ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial,
	sans-serif;
--font-body:
	ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial,
	sans-serif;
--font-mono: ui-monospace, "Cascadia Code", "Source Code Pro", "JetBrains Mono", Menlo, Consolas, monospace;
```

**Optional upgrade:** if a report wants premium typography and accepts the tradeoff,
add a Google Fonts `<link>` and override `--font-heading`/`--font-body`. This is
documented in `html-output-guide.md` but never the default.

**Measure:** paragraphs, list items, definitions, quotes and callouts stop at `70ch`.
A text line past about 70 characters is hard to track; tables and code keep the full
column.

## Scrollspy (Progressive Enhancement)

The kit's "no JS" rule is about **no build step, no runtime dependency**. One inline
`<script>` (about 90 lines, identical in both templates) enhances existing anchor links;
the nav still works via plain `<a href="#section">` if JS is disabled. The source of
truth is the `<script>` block at the end of each template — read it there, never retype
it. What it does:

- Marks the active sidebar link with `.active` and `aria-current="true"`. Where the
  browser supports `:target-current` it reads that native state after each scroll end
  (two animation frames later, when the state has settled); otherwise an
  `IntersectionObserver` picks the last section above the viewport's midline.
- Makes overflowing code blocks, tables and diagrams keyboard-scrollable (`tabindex`,
  `role="region"`, an accessible name) so a keyboard user can reach their clipped part.

The nav container must be marked `data-nav` so the script can find it.

## Signature Element

The Bauhaus signature is the **geometric shape cluster** in the hero — a circle,
square, and triangle in primary colors. This is the one memorable visual element
per the frontend-design skill's "spend your boldness in one place" rule.

Included as an optional `.hero-shapes` block in both templates, marked
`aria-hidden="true"` because it carries no information, and not printed. Remove it for
reports that need a quieter hero.

## Accessibility

- Every text token meets **WCAG AA 4.5:1** on every surface in both themes and in print;
  `--border-strong` meets 3:1 ([measured matrix](./wcag-review.md)).
- A status fill sets its `--on-*` ink in the same rule; the contrast gate fails a fill
  without it.
- Both templates declare `color-scheme` and a matching `<meta name="color-scheme">`, so
  form controls and scrollbars follow the theme.
- `scroll-margin-top: 60px` on all `[id]` targets so sticky headers don't cover them.
- Focus styles on all interactive elements; `prefers-reduced-motion` disables smooth
  scrolling and transitions.
- Landmarks and headings are part of the contract: one `<main>`, labelled `<nav>`s,
  `<header class="top-bar">`, heading levels that step one at a time, `scope` on every
  `<th>`, decorative glyphs `aria-hidden`. `assets/splice-report.sh --lint-report` fails
  the mechanical parts on a finished report.
