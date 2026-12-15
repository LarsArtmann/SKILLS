# HTML Output Guide

The shared design specification for all skills that produce HTML reports.

## Table of Contents

- [Two Template Variants](#two-template-variants) — which template a report uses, and the consumer assignments
  - [Consumer variant assignments](#consumer-variant-assignments)
- [When to Use HTML vs Markdown](#when-to-use-html-vs-markdown)
- [Design Requirements](#design-requirements) — typography note, optional scrollspy
- [CSS Design Tokens](#css-design-tokens)
  - [Unified semantic vocabulary (BOTH templates)](#unified-semantic-vocabulary-both-templates)
  - [Bauhaus Dark primitives](#bauhaus-dark-primitives)
  - [Bauhaus Light primitives](#bauhaus-light-primitives)
  - [`color-mix()` replaces glow tokens](#color-mix-replaces-glow-tokens)
  - [Backward-compatible aliases](#backward-compatible-aliases)
- [Semantic Color Coding](#semantic-color-coding)
- [CSP-safe authoring (no inline handlers, no style attributes)](#csp-safe-authoring-no-inline-handlers-no-style-attributes)
- [Component Catalog](#component-catalog)
  - [Layout with Sidebar TOC](#layout-with-sidebar-toc)
  - [Hero](#hero)
  - [Stat / Score Cards](#stat--score-cards)
  - [General Cards](#general-cards)
  - [Issue Cards](#issue-cards)
  - [Badges](#badges)
  - [Callouts](#callouts)
  - [Tables](#tables)
  - [Before/After Comparison](#beforeafter-comparison)
  - [Numbered Steps](#numbered-steps)
  - [Numbered Section Headings](#numbered-section-headings)
  - [Strengths List](#strengths-list)
  - [Dependency Tree / ASCII Diagram](#dependency-tree--ascii-diagram)
  - [Inline Diagrams](#inline-diagrams)
  - [Grid Layouts](#grid-layouts)
  - [Footer](#footer)
- [Syntax Highlighting](#syntax-highlighting)
- [Splice Workflow](#splice-workflow) — body fragments in, untouched CSS shell out
- [Series Discipline](#series-discipline)
- [Report-Integrity Checklist](#report-integrity-checklist)
- [Filename Convention](#filename-convention)
- [Quick Start](#quick-start)

## Two Template Variants

The kit ships two self-contained templates. Both use the **Bauhaus** design
language — primary colors (red, blue, yellow) on a neutral ground. Form follows
function. Pick the variant that matches the report's tone.

| Variant           | File                                                                                   | Best for                                              | Visual feel                                                            |
| ----------------- | -------------------------------------------------------------------------------------- | ----------------------------------------------------- | ---------------------------------------------------------------------- |
| **Bauhaus Dark**  | [`../assets/report-template.html`](../assets/report-template.html)                     | Status dashboards, scan results, high-density metrics | Graphite ground + primary accents, sharp corners, optional hero shapes |
| **Bauhaus Light** | [`../assets/report-template-editorial.html`](../assets/report-template-editorial.html) | Adoption feedback, architecture reviews, audit briefs | Warm paper + primary color blocks, sticky sidebar, heavy sans-serif    |

Both templates share the **same semantic token vocabulary** and the same
component class names — only the primitive color values differ. A skill can
copy either as its starting point and swap palettes by editing only the
primitive values in `:root`.

See [`bauhaus-tokens.md`](./bauhaus-tokens.md) for the full token architecture
spec and the rationale behind the unified vocabulary.

### Consumer variant assignments

Each consumer gets one variant, decided once here instead of being re-guessed
per report. `scripts/check-skills.sh` (check 17) reads this table: a skill that
links a template contradicting its row fails the build, and so does a row whose
named template file does not exist or is not vendored into that skill. Adding a
consumer means adding a row — a skill that only points at the kit to route work
elsewhere is `n/a` and is skipped.

<!-- variant-assignments:start -->

| Skill                  | Variant   | Why                                                       |
| ---------------------- | --------- | --------------------------------------------------------- |
| architecture-deepening | editorial | candidate brief: long-form judgement, read on paper       |
| architecture-review    | editorial | judged architecture assessment, not a metric dump         |
| brutal-self-review     | editorial | audit brief, long-form findings                           |
| census-digest          | editorial | fleet research report; 2026-11-21 series is Bauhaus Light |
| code-quality-scan      | dark      | scan results and high-density metric dashboard            |
| data-model-review      | editorial | audit brief                                               |
| design-to-code         | n/a       | routes to the kit, never renders a report itself          |
| full-code-review       | editorial | audit brief, long-form findings                           |
| go-modularize          | dark      | phase plan dominated by metric and before/after tables    |
| library-deep-dive      | editorial | utilization audit                                         |
| naming-review          | editorial | audit brief                                               |
| pareto-planning        | dark      | impact matrix dashboard                                   |
| status-report          | dark      | status dashboard                                          |

<!-- variant-assignments:end -->

Series discipline still wins over this table: when a directory already holds a
report series, copy the most recent file's variant so the series stays visually
continuous, and note the deviation in the new report. The assignment governs the
first report in a series.

## When to Use HTML vs Markdown

The `Artifact` decision rule (see `how-to-write-skills/SKILL.md`):

| lifecycle | audience    | mutability | → format |
| --------- | ----------- | ---------- | -------- |
| Snapshot  | HumanReport | WriteOnce  | **HTML** |
| Living    | ToolParsed  | Upsert     | Markdown |
| Living    | EndUserDoc  | Upsert     | Markdown |

**HTML is for snapshot reports** — status updates, reviews, plans, proposals, audits.
**Markdown is for living docs** — `FEATURES.md`, `TODO_LIST.md`, `AGENTS.md`.

## Design Requirements

- **Single file**, zero external dependencies (no CDN, no build step, no external fonts)
- **Responsive** — sidebar collapses below 1024px, grids collapse to single column on mobile
- **Self-contained** — anyone can open the `.html` file in a browser with no server
- **Manual CSS syntax highlighting** via language-agnostic `.tok-*` classes
- **Semantic color coding** — problem/solution/warning meanings are identical in both themes
- **Sharp corners** (`--radius: 0`) per Bauhaus aesthetic — override per-report if needed
- **Progressive enhancement** — nav works via plain anchor links; optional scrollspy script
  highlights the active section without breaking if JS is disabled

### Typography note

Both templates use system font stacks so reports work offline. The Bauhaus look
comes from heavy weights (800/900) and tight tracking, not from a specific
typeface. If a report wants premium typography and accepts the tradeoff, add a
Google Fonts `<link>` and override `--font-heading`/`--font-body` in `:root`.
This trades the zero-dependency rule for typography — never the default.

### Optional scrollspy

Both templates include a tiny IntersectionObserver script (~20 lines) that
highlights the active sidebar item as the reader scrolls. It is **progressive
enhancement** — if JS is disabled, the nav still works via `<a href="#section">`
anchor jumps with `scroll-behavior: smooth`. The script auto-discovers any
`[data-nav]` container and links it to sections by id. To disable, delete the
`<script>` block.

## CSS Design Tokens

### Unified semantic vocabulary (BOTH templates)

Both templates share the same semantic token names. Only the primitive values
differ. This kills the prior split brain where dark used `--bg-elevated` /
`--rose` and light used `--bg-card` / `--coral` for the same concepts.

```css
:root {
  /* Surfaces */
  --surface;            /* page background */
  --surface-raised;     /* cards, elevated panels */
  --surface-sunken;     /* code blocks, inset areas */

  /* Text */
  --text;               /* primary body text */
  --text-muted;         /* secondary text */
  --text-faint;         /* labels, captions */

  /* Lines */
  --border;             /* hairlines */
  --border-strong;      /* emphasized borders */

  /* Semantic status — identical in both templates */
  --accent;             /* primary brand accent (red on light, amber on dark) */
  --problem;            /* errors, critical findings */
  --solution;           /* good news, passing tests */
  --warning;            /* cautions, warnings */

  /* Shape + Type */
  --radius:    0px;     /* Bauhaus default: sharp corners */
  --font-heading;
  --font-body;
  --font-mono;
}
```

### Bauhaus Dark primitives

```css
:root {
	--color-graphite: #0e0e10;
	--color-graphite-2: #18181d;
	--color-graphite-3: #16161a;
	--color-bone: #f4f4f0;
	--color-red: #ff6b6b; /* lifted for dark-bg contrast */
	--color-blue: #6eb5ff;
	--color-yellow: #f4d35e;
	--color-amber: #ffb347; /* warmer than yellow for accent */

	/* Map semantic → primitive */
	--surface: var(--color-graphite);
	--surface-raised: var(--color-graphite-2);
	--surface-sunken: var(--color-graphite-3);
	--text: var(--color-bone);
	--accent: var(--color-amber);
	--problem: var(--color-red);
	--solution: var(--color-blue);
	--warning: var(--color-yellow);
}
```

### Bauhaus Light primitives

```css
:root {
	--color-paper: #f4f4f0;
	--color-paper-2: #ffffff;
	--color-paper-3: #e8e8e2;
	--color-ink: #111111;
	--color-red: #e63946;
	--color-blue: #1d3557;
	--color-yellow: #f4d35e;

	/* Map semantic → primitive */
	--surface: var(--color-paper);
	--surface-raised: var(--color-paper-2);
	--surface-sunken: var(--color-paper-3);
	--text: var(--color-ink);
	--accent: var(--color-red);
	--problem: var(--color-red);
	--solution: var(--color-blue);
	--warning: var(--color-yellow);
}
```

### `color-mix()` replaces glow tokens

The previous kit defined paired tokens (`--rose` + `--rose-glow`, `--amber` +
`--amber-light`) — 8 redundant tokens hand-maintained. Modern CSS derives
translucent variants on demand:

```css
/* Old: two tokens, drift-prone */
background: var(--rose-glow);

/* New: derived from the single solid token */
background: color-mix(in srgb, var(--problem) 15%, transparent);
```

Browser support: Chrome 111+, Safari 16.2+, Firefox 113+ (all shipping since
early 2023).

### Backward-compatible aliases

The old token names still resolve via aliases so consumer skills that reference
`--rose`, `--coral`, `--bg-card`, `--ink`, `--emerald`, `--teal`, etc. keep
working unchanged:

```css
--rose: var(--problem);
--coral: var(--problem);
--emerald: var(--solution);
--teal: var(--solution);
--amber: var(--warning);
--bg: var(--surface);
--bg-card: var(--surface-raised);
--bg-elevated: var(--surface-raised);
--bg-sunken: var(--surface-sunken);
--ink: var(--text);
--ink-secondary: var(--text-muted);
--hairline: var(--border);
/* ...and the corresponding *-glow / *-light variants via color-mix() */
```

## Semantic Color Coding

With the unified vocabulary, the same class names mean the same thing in both
templates. The legacy aliases in parentheses still work.

| Meaning         | Token (both)                          | Classes (both templates)                                                                                  |
| --------------- | ------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| Problem / error | `--problem` (`--rose` / `--coral`)    | `.card-problem`, `.issue-critical`, `.stat-bad`, `.score-bad`, `.severity-critical`, `.badge-critical`    |
| Solution / good | `--solution` (`--emerald` / `--teal`) | `.card-solution`, `.issue-nice`, `.stat-good`, `.score-good`, `.severity-nice`, `.callout-teal`           |
| Warning / risky | `--warning` (`--amber`)               | `.card-warning`, `.issue-important`, `.stat-warn`, `.score-warn`, `.severity-important`, `.callout-amber` |
| Highlight       | `--accent`                            | `.hero-badge`, `.eyebrow`, `.tag.amber`, `h2 .num`, `.toc` left border                                    |

## CSP-safe authoring (no inline handlers, no style attributes)

Both templates are authored to a hard contract: **zero inline event handlers
(`onclick=`, `onload=`, ...) and zero `style="..."` attributes**. Everything
routes through classes defined in the single `<style>` block. Why: reports
get served behind Content Security Policy (docs sites, preview hosts), where
inline event handlers are blocked outright by `script-src` and style
ATTRIBUTES cannot be rescued — CSP nonces/hashes exempt `<script>`/`<style>`
elements, not style attributes (verified against the modern-web-guidance
security guide: inline scripts and styles need "nonces, hashes, or
refactoring"). Class-based styling keeps every violation surface down to the
one `<style>` element the host can allow deliberately.

The two patterns where inline style creeps in, done the CSP-safe way:

```html
<!-- WRONG: style attributes -->
<div class="bar" style="width: 68%"></div>
<span style="--accent: #b42625">flagged</span>

<!-- CSP-SAFE: utility classes + variant class in the <style> block -->
<div class="bar"><div class="bar-fill w-65"></div></div>
<span class="flag-on-fire">flagged</span>
```

```css
/* Add to the report's <style> block — never to elements */
.bar { background: var(--surface-sunken); height: 6px; }
.bar-fill { height: 100%; background: var(--accent); }
.w-0 { width: 0%; } .w-5 { width: 5%; } .w-10 { width: 10%; }
/* ... in 5% steps ... */ .w-100 { width: 100%; }
.flag-on-fire { color: var(--problem); }
```

The scrollspy `<script>` block is the one inline script: under strict CSP it
needs a nonce/hash from the host, or delete it — it is progressive
enhancement and the anchor navigation keeps working without it.

## Component Catalog

All components are defined in the templates. Copy what you need and delete the
rest.

### Layout with Sidebar TOC

Wrap content in `.layout` with `.sidebar` + `.main`. The sidebar is sticky and
hidden below 1100px.

```html
<div class="layout">
	<aside class="sidebar">
		<nav>
			<div class="label">Contents</div>
			<a href="#summary">Summary</a>
			<a href="#findings">Findings</a>
		</nav>
	</aside>
	<main class="main">
		<!-- report body -->
	</main>
</div>
```

### Hero

Dark dashboard:

```html
<div class="hero">
	<div class="hero-badge">Report Type</div>
	<h1>Report Title</h1>
	<p class="hero-subtitle">Short description.</p>
</div>
```

Editorial light:

```html
<header class="hero">
	<div class="eyebrow">REPORT TYPE &middot; YYYY-MM-DD</div>
	<h1>Report Title</h1>
	<p class="subtitle">One or two sentences that set the frame.</p>
	<div class="meta">
		<span class="tag amber">Scope: example</span>
		<span class="tag">Version: 1.0.0</span>
	</div>
</header>
```

### Stat / Score Cards

Both class vocabularies are aliased across templates, so you can use whichever
name reads better; the markup stays portable if you switch themes later.

Dark dashboard uses `.stat-grid` / `.stat-card` with optional state classes:

```html
<div class="stat-grid">
	<div class="stat-card stat-good">
		<div class="stat-value">35</div>
		<div class="stat-label">Resolved</div>
	</div>
	<div class="stat-card stat-warn">
		<div class="stat-value">3</div>
		<div class="stat-label">Warnings</div>
	</div>
	<div class="stat-card stat-bad">
		<div class="stat-value">1</div>
		<div class="stat-label">Blockers</div>
	</div>
</div>
```

Editorial light uses `.scorecard` / `.score-card` with the same state classes
renamed:

```html
<div class="scorecard">
	<div class="score-card score-good">
		<div class="score">8</div>
		<div class="label">Passing</div>
	</div>
	<div class="score-card score-warn">
		<div class="score">3</div>
		<div class="label">Warnings</div>
	</div>
	<div class="score-card score-bad">
		<div class="score">1</div>
		<div class="label">Blockers</div>
	</div>
</div>
```

The red tile (`.score-bad`, `.stat-bad`) takes ink text: paper on the kit red
measures 3.78:1 and fails WCAG AA at label size, ink on red measures 4.53:1.
Keep `color: var(--text)` on it when you restyle the scorecard.

### General Cards

Dark dashboard:

```html
<div class="card card-problem"><!-- rose left border --></div>
<div class="card card-solution"><!-- emerald left border --></div>
<div class="card card-warning"><!-- amber left border --></div>
<div class="card"><!-- neutral --></div>
```

### Issue Cards

Use for individual findings. Includes severity badge and file/line metadata.

```html
<div class="issue issue-critical">
	<span class="severity severity-critical">Blocking</span>
	<h3>Issue title</h3>
	<div class="where">path/to/file.go:42-58</div>
	<p>Description of the problem.</p>
</div>
```

Variant classes: `.issue-critical`, `.issue-important`, `.issue-nice`.
Severity classes: `.severity-critical`, `.severity-important`, `.severity-nice`.

### Badges

Inline severity indicators for tables and cards.

```html
<span class="badge badge-critical">Critical</span>
<span class="badge badge-high">High</span>
<span class="badge badge-medium">Medium</span>
<span class="badge badge-low">Low</span>
<span class="badge badge-fixed">Fixed</span>
```

### Callouts

Dark dashboard:

```html
<div class="callout callout-solution">
	<strong>Fix</strong>
	Recommended action goes here.
</div>
<div class="callout callout-warning">
	<strong>Watch out</strong>
	Compounding factor or caveat.
</div>
```

Editorial light:

```html
<div class="callout callout-teal">
	<strong>Fix: recommended action</strong>
	Concrete next step.
</div>
<div class="callout callout-amber">
	<strong>The bottom line</strong>
	Verdict or caveat.
</div>
```

### Tables

Full-width, hover-highlighted. Use badges inside cells for severity. Add
`.compare` to the `<table>` for the editorial comparison style.

```html
<table>
	<thead>
		<tr>
			<th>Column</th>
		</tr>
	</thead>
	<tbody>
		<tr>
			<td>Value</td>
		</tr>
	</tbody>
</table>
```

### Before/After Comparison

Dark dashboard uses a split grid with headers:

```html
<div class="compare-header">
	<div class="compare-before">Before</div>
	<div class="compare-after">After</div>
</div>
<div class="compare-row">
	<div>Old code or state</div>
	<div>New code or state</div>
</div>
```

Editorial light uses a single comparison table:

```html
<table class="compare">
	<thead>
		<tr>
			<th>Issue</th>
			<th>Severity</th>
			<th>Status</th>
		</tr>
	</thead>
	<tbody>
		<tr>
			<td>Issue one</td>
			<td class="no">Critical</td>
			<td class="no">Open</td>
		</tr>
		<tr>
			<td>Issue two</td>
			<td class="no">Important</td>
			<td class="yes">Fixed</td>
		</tr>
	</tbody>
</table>
```

### Numbered Steps

For migration roadmaps and execution plans.

```html
<div class="migration-step">
	<div class="migration-num">1</div>
	<div class="migration-content">
		<h4>Step title</h4>
		<p>Step description.</p>
	</div>
</div>
```

### Numbered Section Headings

```html
<h2><span class="num">01</span>Findings</h2>
<h2><span class="num">&diams;</span>Strengths</h2>
```

### Strengths List

Use to acknowledge what already works before listing problems.

```html
<div class="strengths">
	<div class="strength">
		<div class="check">+</div>
		<div class="text">
			<strong>Specific strength</strong>
			<span>Explain why it matters.</span>
		</div>
	</div>
</div>
```

### Dependency Tree / ASCII Diagram

For module graphs, import trees, or lightweight architecture diagrams.

```html
<div class="dep-tree">
	<span class="root">root</span> ├── <span class="ok">wanted-dep</span> └──
	<span class="unwanted">unwanted-dep</span>
</div>
```

### Inline Diagrams

For simple node-and-arrow visuals:

```html
<div class="diagram">
	<span class="node node-core">Core</span>
	<span class="arrow">→</span>
	<span class="node">Module</span>
</div>
```

Richer diagrams go in as inline SVG rendered outside the report (the D2 route
`go-modularize` teaches: render D2, paste the SVG). The third-party
`diagram-design` skill produces standalone diagram files and is not a kit
dependency, so consumer skills do not cite it for report blocks (decided
2026-12-05).

### Grid Layouts

```html
<div class="grid-2"><!-- 2 columns, collapses on mobile --></div>
<div class="grid-3"><!-- 3 columns, collapses on mobile --></div>
```

### Footer

```html
<footer class="footer">Generated YYYY-MM-DD &middot; Reviewed against version X.Y.Z</footer>
```

## Syntax Highlighting

Use **language-agnostic** `.tok-*` classes (not `.go-*` or `.ts-*`):

```css
.tok-keyword {
	color: #c678dd;
} /* func, type, struct, if, return */
.tok-type {
	color: #e5c07b;
} /* int, string, bool, error */
.tok-string {
	color: #98c379;
} /* "quoted strings" */
.tok-comment {
	color: #5c6370;
	font-style: italic;
}
.tok-func {
	color: #61afef;
} /* function names */
.tok-number {
	color: #d19a66;
} /* 42, 3.14 */
.tok-generic {
	color: #e06c75;
} /* T, ID in generics */
.tok-builtin {
	color: #56b6c2;
} /* make, len, append, fmt.Println */
.tok-punct {
	color: #abb2bf;
} /* { } ( ) ; = : */
.tok-attr {
	color: #d19a66;
} /* Nix attribute names, struct tags */
```

Apply manually by wrapping tokens in spans:

```html
<pre><code><span class="tok-comment">// Go example</span>
<span class="tok-keyword">func</span> <span class="tok-func">main</span>() {
  <span class="tok-builtin">fmt</span>.<span class="tok-func">Println</span>(<span class="tok-string">"hello"</span>)
}

<span class="tok-comment"># Nix example</span>
<span class="tok-punct">{</span> <span class="tok-attr">pkgs</span><span class="tok-punct">,</span> <span class="tok-attr">lib</span><span class="tok-punct">,</span> ... <span class="tok-punct">}:</span>
<span class="tok-attr">packages</span>.<span class="tok-attr">default</span> <span class="tok-punct">=</span> <span class="tok-builtin">pkgs</span>.<span class="tok-func">buildGoModule</span> <span class="tok-punct">{</span>
  <span class="tok-attr">pname</span> <span class="tok-punct">=</span> <span class="tok-string">"my-project"</span><span class="tok-punct">;</span>
<span class="tok-punct">}</span></code></pre>
```

## Splice Workflow

Authors write body fragments; the stylesheet travels untouched. ~830 of the ~1080
lines in each template are one `<style>` block the report author must not modify, so
the authorship seam sits around it:

- **Shell** (template-owned, never edited): `<!doctype>`, head, the full stylesheet,
  `<body>`, the scrollspy `<script>`, document close.
- **Fragment** (author-owned): everything from the top-bar line through `</main>`.

### Span contract

Both template variants share the same body scaffold, so one anchor pair covers both:
the fragment replaces the template span from the top-bar start line (`<div class="top-bar">`,
4-space indent) through the main close line (`</main>`, 6-space indent), inclusive of
both — byte-exact anchor strings live in the header of `../assets/splice-report.sh`
(run it with `--help`). The fragment therefore opens and closes its own `<main>`; the
shell supplies the layout-closing `</div>`, the scrollspy script, and `</body></html>`.

### Commands

Run from the kit root (canonical checkout: `html-report-kit/`; vendored copy inside a
consumer skill: `<skill>/assets/html-report-kit/`):

```bash
# 1. Dump the current scaffold as your starting fragment
assets/splice-report.sh --extract assets/report-template.html > body.html

# 2. Edit the fragment: top-bar (or drop it), sidebar TOC, <main> content, footer

# 3. Splice it into the untouched shell — with the title: the shell's placeholder
#    <title>Report Title</title> sits above the span, so the fragment never reaches it
assets/splice-report.sh assets/report-template.html docs/<category>/<date>_<slug>.html body.html \
  --title "<document title>"

# 4. Assemble, then verify: grep the written report for the shell's structural tokens
rg -n '<main class="main"|class="sidebar"|--surface|--accent|<script>' \
  docs/<category>/<date>_<slug>.html

# 5. Lint the finished report: exit 0 required, one "FAIL <file>: <finding>" line otherwise
assets/splice-report.sh --lint-report docs/<category>/<date>_<slug>.html
```

The script fails loudly when an anchor is missing or non-unique, the span is inverted,
the fragment does not end on the main close line, or `--title` meets an output without
exactly one `<title>` element in its head — it never guesses spans. An SVG `<title>`
inside the body is a tooltip and is not counted. Its `--self-test` includes a
round-trip identity check against every shipped template; run it after any template
or anchor change.

`--title` is part of the call, not a nicety: the body span starts below the head, so the
shell's placeholder `<title>Report Title</title>` survives every splice and the browser
tab reads "Report Title" (observed 2026-12-05: at least six shipped reports). The splice
prints a stderr `WARNING` when the written output still carries the placeholder, and
`--title "<document title>"` (exactly five arguments) rewrites the output's single
`<title>` element, HTML-escaping `&`, `<`, `>`.

Step 4 is the assemble-then-verify gate: grep the written file for the template's
structural tokens — the `<main class="main">` report landmark, the sidebar nav
container, the `--surface` and `--accent` token names, and the scrollspy
`<script>` tag. A missing token means a hand-typed shell, or a splice that
dropped the head or the tail — fix by re-splicing, not by patching.

Step 5 is the mechanical gate: `--lint-report` exits 0 on a finished report and prints
one `FAIL <file>: <finding>` line per finding otherwise — a placeholder string
(`Report Title`, `YYYY`, `SUPERB_NAME`, `TODO:`) outside the `<style>` block, an
`href="#id"` with no `id="id"`, not exactly one `<style>`/`<main>` block, or unbalanced
`<main>`/`<aside>`/`<nav>` tags. Fix in the fragment, then re-splice and re-lint.

### Fragment rules

- Last non-blank line must be exactly the main close line (`</main>` at 6-space
  indent) — the shell closes everything after it.
- The optional top-bar may be dropped for quieter reports; the anchor only has to
  exist in the template, not in the fragment.
- Pass `--title "<document title>"` on every splice call — the shell's `<title>` line
  sits above the span, so without it the tab reads "Report Title", the splice warns
  on stderr, and `--lint-report` fails.
- Fill the scaffold's own placeholder slots (`YYYY-MM-DD` in the top-bar, eyebrow and
  footer; `<h1>Report Title</h1>`) — the lint treats every one left behind as an
  unfinished report.
- Build the interior from the [Component Catalog](#component-catalog) and delete the
  scaffold sections you don't need.
- `body.html` is scratch input — delete it after splicing; the spliced report is the
  artifact.
- Finish with `assets/splice-report.sh --lint-report <output>`: exit 0 before the report
  is saved. Each `FAIL` line names the placeholder, dangling anchor, or unbalanced tag
  to fix in the fragment — then re-splice, never patch the output.
- Deliberate theming (rare): splice first, then edit the output's `:root` primitives
  and document the deviation inside the report.

### Fallback (no shell available)

When bash is unavailable, copy the template file and edit its content directly — the
finished CSS must remain a clean subset of the template's (plus deliberate,
documented additions). Never re-type CSS from memory or from another report's
rendered source; transcription drift is the exact failure this workflow exists to
prevent.

## Series Discipline

Reports are episodes of a series, not isolated documents. Before writing any
report, two non-negotiable steps:

1. **Read prior reports in the series.** List the target `docs/<category>/`
   directory and skim the most recent 1-3 reports (TOC + findings tables).
   Cross-reference them — companion reports, follow-up items resolved — so the
   series reads as one continuous conversation. Observed failure mode
   (2026-08-22): a review re-discovered findings an earlier review in the same
   directory had already made, because episode N was written without reading
   episode N-1.
2. **Splice the template, never transcribe.** Preferred path: write only a body
   fragment and inject it with `assets/splice-report.sh`
   ([Splice Workflow](#splice-workflow)) — the CSS travels inside the untouched
   shell, so transcription drift is impossible by construction. Fallback when no
   shell is available: copy the template file and edit its content. Never re-type
   CSS or structure from memory or from another report's rendered source. Observed
   failure mode (2026-08-22): a hand-transcribed stylesheet carried a malformed
   `--text:` token — transcription typos and token drift are the same risk class.
   The finished report's CSS should be a clean subset of the template's (plus
   deliberate, documented additions), verifiable by diffing against the template.

## Report-Integrity Checklist

Symbol-honesty gates (doc-check, md-go validators) scan `.md` files — code
sketches and scorecard numbers inside an HTML report pass through unverified.
Observed failure mode (2026-11-21, go-cqrs-lite research report): a code
sketch captioned "today's shape, unchanged" shipped an API that does not
exist, alongside a scorecard count that had never been tallied. Run this
checklist before any HTML report ships:

1. **Symbol-honesty.** rg-verify every package-qualified symbol cited as
   TODAY's API against the source tree. Sketches of PROPOSED API must say so
   in-place ("new package", "proposed") — a labeled proposal is design, an
   unlabeled invention of existing API is a lie.
2. **Compile-or-strike code sketches.** A sketch claiming current reality must
   be valid against the current API; fix it or label it, never leave a
   would-not-compile sketch standing as fact.
3. **Recount every scorecard number** with a grep before publishing. A
   consistency number that was never counted is the exact failure the report
   would criticize elsewhere.
4. **Raw-fetch load-bearing exact strings** (versions, dates, sizes, star
   counts) from primary sources — registry or API endpoints, not search
   snippets or summarizer renderings — recording source + date per row.
   Anything not verified gets an explicit UNVERIFIED label.
5. **Mechanical checks.** HTML parse (python3 `html.parser`), anchor
   cross-check (every `href="#x"` has `id="x"`), placeholder grep
   (TODO/FIXME/PLACEHOLDER/lorem/TBD), and one render screenshot for the
   record.
6. **Lint the spliced output.** Run `assets/splice-report.sh --lint-report <output>`
   ([Splice Workflow](#splice-workflow)) and require exit 0 before saving: it fails on
   a placeholder `Report Title`/`YYYY`/`SUPERB_NAME`/`TODO:` outside the stylesheet, a
   dangling `href="#id"`, or a missing or duplicated `<style>`/`<main>` block or
   unbalanced `<main>`/`<aside>`/`<nav>` tags.

Amendments to a SHIPPED report are dated, never silent rewrites.

## Filename Convention

```
docs/<category>/<YYYY-MM-DD>_<short-slug>.html
```

Categories: `status/`, `planning/`, `architecture-understanding/`, `brainstorming/`,
`reviews/`, `proposals/`, `feedback/`.

## Quick Start

1. Decide whether the report should feel like a **dashboard** (dark template)
   or an **audit brief** (editorial template).
2. **Read the series first** (rule and failure mode:
   [Series Discipline](#series-discipline)).
3. Extract the scaffold and write your fragment
   ([Splice Workflow](#splice-workflow)):

   ```bash
   assets/splice-report.sh --extract assets/report-template.html > body.html
   # edit body.html: top-bar, sidebar TOC, <main> content, footer
   assets/splice-report.sh assets/report-template.html docs/<category>/<date>_<slug>.html body.html
   ```

4. Open [`example-editorial-report.html`](./example-editorial-report.html) to see a
   fully rendered report using every component in the Bauhaus editorial theme.
5. Build the fragment from the [Component Catalog](#component-catalog); delete the
   scaffold sections you don't need. The fragment must close its own `<main>`; the
   optional top-bar may be dropped.
6. Keep the shell's CSS design tokens intact unless you are intentionally theming.
   The semantic tokens (`--surface`, `--text`, `--problem`, `--solution`,
   `--warning`, `--accent`) are the same in both templates — swapping palettes
   means editing only the primitive values in `:root`.
7. To theme for a different brand, override the **primitive** colors
   (`--color-red`, `--color-blue`, etc.) and the semantic layer follows.
8. The optional `.hero-shapes` cluster (circle / square / triangle / bar) is the
   Bauhaus signature. Remove it for a quieter hero; keep it for reports that
   benefit from a strong visual anchor.

For the full token architecture rationale, see
[`bauhaus-tokens.md`](./bauhaus-tokens.md).
