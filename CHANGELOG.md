# Changelog

All notable changes to this project are documented in this file.

This is a **content repository** (no compiled code, no semantic versioning, no git
tags). Instead of fabricated version numbers, changes are grouped by **milestone
waves** — each wave corresponds to a real session or sustained push, dated from
the commits it spans. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
adapted for a versionless content repo. Run `git log --oneline` for the full,
authoritative commit history.

Skill counts cited below are verifiable with `scripts/check-skills.sh`.

## [Unreleased]

### Added (2026-12-29: the Indexer parses the libs-report header; T242 done)

_The Indexer (repository `index`) judged a library report by its prose. A
contract report states its tier, its verdict and its review date in the
header, so the summary counts them instead of guessing._

- **`LIB_REVIEWS_SUMMARY.md` counts verdicts and stale reports.** The project
  table gained three columns: `Contract reports` (`A n / B n / C n`, with
  `? n` for a tier the file does not name), `Verdicts` (the count per verdict
  word that occurs) and `Stale` (contract reports older than the cutoff, by
  `reviewed_at`); each project section gained one line with the same facts. A
  tier C stub counts as a deliberate skip, not as a gap, and a report without
  the contract header is judged as before. A run over a scratch fleet
  (`internal/readmeindexer/lib_review_contract.go`,
  `summary_libreviews.go`) names business-networking `A 3 / B 4 / C 28`,
  `ADOPTED 1, UNDERUSED 2, CANDIDATE 4`, stale 0, and two runs differ only in
  the timestamp line.

### Added (2026-12-27: library-deep-dive sweeps a whole project by import fact; T240 nearly done)

_Before this sweep the owner's prompt took hours per project and returned free
text nobody could re-check: no header a script could validate, no gate on the
citations. Triage by import fact and the `libs-report/v1` contract make the
sweep mechanical: the script measures, the model judges, `check` rejects what
does not match._

- **The skill runs two modes.** `library-deep-dive/SKILL.md` (278 lines, was
  373) keeps the single-library deep dive and adds a whole-project library
  sweep. Doctrine: triage by import fact. Tier A (the project imports the
  library) gets a full report with a coverage ledger over every exported
  symbol; tier B (not imported, but a signal fires or `STACK.md` declares it)
  gets an adoption case; tier C (not imported, no signal, not declared) gets a
  script-written stub of at most 44 lines. Libraries outside the sweep set
  (the 35 named entries, every `meta`-tagged library with a signal, the
  `STACK.md` entries) get one line in the index.
- **Contract `libs-report/v1`**
  (`library-deep-dive/references/report-contract.md`): every report opens with
  a YAML header of 20 keys; the model writes the judgment keys, the script
  stamps the six evidence keys (`lib_tag`, `lib_api_hash`,
  `consumer_imports_hash`, `consumer_files_hash`, `consumer_head`,
  `reviewed_at`).
- **One script drives the sweep**, `library-deep-dive/scripts/libs.sh` (about
  4,900 lines with its `lib/` files): `triage` (1.2 s per project, about 95 s
  for the fleet of 226 projects), `stub`, `brief` (a dossier per library,
  train and tag under `~/.cache/libs-dossier/`, built once and reused),
  `fresh` (`--plan`: five states FRESH, STALE-LIB, STALE-IMPORTS,
  STALE-USAGE, UNREACHABLE-BASE; `--stamp`), `check`, `index` (generates
  `docs/review/libs/index.html` through the vendored kit, byte-identical on a
  second run), `rollup` (three fleet tables in 0.4 s); `--self-test` runs 590+
  assertions in about 35 s.
- **`references/adopt-when.md`**: one row per library (concern, signal
  pattern, adopt when, never when, covered by), every pattern run over the
  fleet. **`references/fleet-run.md`**: the runbook (order, budget, sub-agent
  protocol, 17 lessons and what enforces them).
- **Templates and examples**: `assets/libs-report-full.md`,
  `libs-report-candidate.md`, `libs-report-stub.md`; three filled examples
  under `assets/examples/`.
- **The kit gate grew with the sweep**: `html-report-kit/scripts/check-report-citations.sh`
  grew from 146 to 480 lines (resolution of cross-repository citations with
  `--root-base`, `--roots` and `--project`, line ranges, `--self-test` with 23
  probes); `scripts/check-skills.sh` check 21 runs that self-test; the kit's
  variant table gives `library-deep-dive` two rows (editorial for the deep
  dive, dark for the generated index).
- **Pilot on business-networking** (2026-12-25 to 2026-12-27): triage
  `A=3 B=4 C=25`; 25 stubs written in 3 s, 7 briefs in 10 s, seven writer
  sub-agents wrote 7 reports of 851 lines; `check` validates 32 headers with 0
  invalid; the citation gate resolves 472 of 474 unique citations; two days
  later `fresh --plan` reads 30 FRESH and 2 STALE-LIB. The old reports of that
  project were 23 free-text files of 2,022 lines with no machine-readable
  header.

### Fixed (2026-12-22 — docs-health writer: a table row is struck cell by cell, and an ambiguous key warns)

_Found from art-dupl (plan A21c): every `status-items` strike of a table row
was invisible to the gate that is meant to count it._

- **`status-items` strikes a table row cell by cell** (`| ~~3~~ verdict | ~~cell~~ | ~~open~~ |`).
  It wrote one span around the whole row (`~~| 3 | … |~~ verdict`). That line
  does not start with a pipe, so `scanTables` ended the table's block there
  and `check-rows` did not scan the table at all: a table whose other rows
  were still open read as complete (shown on a two-row table: "1 file(s)
  complete" with one row struck and one row bare). A formatter's re-padding
  broke the same span into bare `~~` cells, the mangle `repair-mangle`
  exists for. An empty cell is now struck as `~~ ~~`, the form a formatter
  leaves alone. Rows already written in the old form are still outside the
  scanner's view; converting them is a follow-up.
- **A spec key that matches more than one item warns.** `resolve` took the
  first unstruck match in silence, so a number that appears twice (a list
  that restarts, a table beside a list) chose its item by file order. It
  prints `WARN <file>: spec key "1" matches 2 items (lines 3, 7); line 3 is
  struck, the others stay open.` and how to disambiguate, in write mode and
  in `--verify`. Nothing is refused and the resolution is unchanged: a later
  match of a resolved key still leaves its line to the next key (pinned).
- **Tests.** `annotate.go self-test` pins the row form (plain, bold key
  cell, empty verdict, empty cell, escaped pipe), that `classifyRow` and
  `scanTables` see it, and that the old span takes its table out of the
  scan; the fixture `annotate-status-items_test.sh` re-pins the two struck
  rows, asserts `check-rows` on a struck row before and after a simulated
  re-padding, and covers the ambiguous key in both modes (60 → 72
  assertions).

### Changed (2026-12-19 — html-report-kit meets WCAG 2.1 AA and prints as one light report; the measurement became a gate; T237 done)

_Closing T237 (three paper-on-red pairs of the light template) showed the
same defect class all through both templates: colours chosen by eye and never
measured, and no gate that looked. The 2026-11-23 review (T96) had listed
the failures as owner-flavoured design decisions; they were measured and
fixed instead._

- **Light red darkened from `#e63946` to `#c11f2c`** (3.78:1 to 5.44:1 on
  paper), so the accent passes as text: the eyebrow, section numerals,
  in-content links, outlined badges, and the three T237 pairs
  (`.badge-critical`, `.node-problem`, `.compare-before`).
- **Ink tokens.** A status fill sets its text colour with `--on-problem`,
  `--on-solution`, `--on-warning`, `--on-accent` or `--on-text` in the same
  CSS rule. The ink follows the variant (paper on the light red, graphite on
  the dark red, ink on the yellow) and changes again in print.
  `--warning-ink` (`#8a5a00`, 5.38:1) gives the warning meaning a colour that
  passes as text on paper; the yellow stays a fill.
- **Faint text raised to 4.5:1 or better on every surface** (`--text-faint`
  4.24:1 → 5.26:1 dark, 3.49:1 → 5.12:1 light), `--border-strong` to 3:1 or
  better, the ten syntax colours became `--code-*` tokens that each pass
  4.5:1 on the code ground.
- **Both variants print as one light report.** The print block remaps the
  semantic layer and the inks, drops the top bar, sidebar and shape cluster,
  and prints external link URLs. Neither template had a print block; a dark
  report printed without background graphics put bone-coloured text on white
  paper (1.10:1).
- **Structure.** The top bar is a `<header>` landmark, each `<nav>` is
  labelled, every `<th>` has `scope`, card and step titles are `h3`,
  decorative glyphs are `aria-hidden`, the scrollspy sets `aria-current`, a
  focus ring is always visible, overflowing code blocks and tables are
  keyboard-scrollable regions, text stops at 70 characters per line, and
  `color-scheme` is declared.
- **New gate: `html-report-kit/scripts/check-contrast.sh`.** It resolves the
  tokens of a finished report and measures a 41-pair matrix (WCAG 1.4.3 and
  1.4.11) on screen and with the print palette, fails a status fill without
  its ink, and fails a missing print palette. `--table` prints the matrix,
  `--self-test` plants five mutants that must each fail by name.
- **`splice-report.sh --lint-report` gained six legs**: inline style
  attributes and event handlers, `<th>` without `scope`, a heading level that
  skips, duplicate ids, a fill without its ink, and every contrast finding.
  The kit `--self-test` plants one mutant per leg and lints a clean splice of
  both templates; `--extract` and the splice still accept the pre-2026-12-19
  `<div class="top-bar">` start line, so an old report re-splices.
- **`check-skills.sh` check 21 runs the kit's self-test**; its `--selftest`
  gained leg 10 (a scratch tree with the canonical kit must print the kit
  self-test line, and a token lowered below the floor must turn the gate red
  with exactly that FAIL; 10/10 legs). A planted dead check 21 fails the
  selftest ("got: 0").
- **Kit-owned reports regenerated through the repaired shells**: the kit's
  example report under `html-report-kit/references/` and
  `architecture-deepening/assets/sample-candidate-brief.html` (lint exit 0);
  the kit is re-vendored into all 13 consumers
  (`sync-html-kit.sh --check` exit 0), and the self-test passes from a
  vendored copy.
- **Kit docs.** `references/wcag-review.md` is rewritten as the kit's
  accessibility record (history, the regenerated matrix, structure before and
  after, browser evidence, what is not covered); `references/bauhaus-tokens.md`
  carries the ink tokens, the fill/ink rule, the print palette and the
  contrast floor; the output guide has an "Accessibility floor" section and
  CSP-safe, scoped, `aria-hidden` component snippets.
- **Evidence.** Headless Chromium with axe-core 4.10: zero violations for a
  synthetic report that instantiates every class of each stylesheet, at
  1440px and 390px, and for the two regenerated kit reports. Desktop, mobile
  and print renders were reviewed for both variants. 250 shipped HTML reports
  in the owner's other repositories embed their template's CSS and are unchanged.
- **`AGENTS.md` §5.9 stayed under its 52,000-byte budget.** The component
  enumeration and the `color-mix()` browser-support sentence now live only in
  the kit docs; what replaced them is the gate pointer and the corrected
  scrollspy and stylesheet-size facts.
- **T232's two gate facts are corrected.** `AGENTS.md` §5.11 names the two red
  docs-gates legs (`audit-all`, `cadence`; `routing` passes) and §5.13 quotes
  the annotate count measured on 2026-12-20 (371 of the 372 pin). The row
  stays open for the third item, the byte ceiling: 51,994 of 52,000.
- **Living-doc gate, two lessons (T239).** `docs-health/references/harvest-guide.md` gained two
  procedure consequences: read the `binds:` line of a pre-flight, not only its SAFE line,
  and treat a matched verdict as possibly coincidental. The first wording of this entry had
  pushed 8 old report items to unmatched (three of its words each crossed the generic
  boundary, and the stripped text of one phrase matched a one-word token of an unrelated
  item); the lines are reworded and the replay over all reports lists the same 38 items as before this
  session. The stripped-text match is rowed as T239 (repo: docs-gates); it had hidden two
  open items of the 2026-11-26 diagram-design report behind the old T232 and T237 rows.
- **`go-release/SKILL.md` is back under the 500-line gate (482 lines).** It had
  failed the structural gate since 2026-12-09 at 508 lines. Phase 9 repeated the
  recovery procedures `references/failure-modes.md` already owns (Procedures A to
  C); the two sentences only SKILL.md had (a retract directive is advisory and an
  explicit version still resolves; a malformed tag is a cause of `go get`
  failure) moved there, Phase 9 became a pointer, and a stale "Phase 7
  (Recovery)" cross-reference now says Phase 9.

### Changed

_2026-12-15: two report kit fixes, found while the KPI seed catalog was built
in `LarsArtmann/crm` (plan of 2026-12-11, KS17 and KS18)._
- **The red score tile defaults to ink text.** `.score-bad` and `.stat-bad` in
  the editorial template, its reference example and the architecture
  deepening sample brief took `color: var(--surface)`: paper on the kit red
  measures 3.78:1 and fails WCAG AA at label size. Ink on red measures
  4.53:1 (relative luminance on the palette's `#f4f4f0`, `#111111` and
  `#e63946`). The other paper-on-red pairs of the template
  (`.badge-critical`, `.node-problem`, `.compare-before`) are unchanged and
  named in TODO T237.
- **`splice-report.sh --title` tolerates an SVG `<title>`.** The check counted
  every `<title>` in the output, so a body with one SVG tooltip was refused
  ("expected exactly one <title> element"). It now counts the shell's head
  only, the lines above the span. The self-test has a leg for it (it fails on
  the old count with "found 2"); a second `<title>` in the head is still
  refused, and that leg stays.

_2026-12-06: ruff findings fixed in the gmail-drafts backoff one-off._
- **`ruff-check-fix` is green again (T211, findings half).** The step's
  repair run (`ruff check --fix`) exited 1 on 5 findings in
  `gmail-drafts/scripts/gmail_drafts_backoff.py`; all 5 are fixed. The
  file is now executable (git mode 100755, like its two sibling
  scripts), the three `json.load(open(...))` reads go through one
  `read_json` helper with a context manager, and the blind
  `except Exception` is narrowed to a missing access token or an HTTP
  401, so a 403, a network error or an exhausted 429 no longer refreshes
  the token and rewrites the token file. Evidence: an offline harness
  (8 cases, fake `urlopen`, run against the old and the new script) and
  `buildflow --fix -s ruff-check-fix` exit 0. `gmail-drafts/SKILL.md`
  (429 and 5xx rows) no longer names the one-off as the general
  Retry-After backoff tool. The file's fate, delete or generalise, stays
  the owner's call (T211).
- **buildflow skill: the triage row "Step failed in summary" no longer
  sends the reader to a detect-only run.** A step whose `repair` phase
  fails reproduces only with `--fix` added; the hint the summary prints
  (`buildflow -s <tool> --format finding`) runs detect only and exits 0
  with the findings as file-less warnings (live on `ruff-check-fix`,
  binary 478945b). The verification table carries the dated evidence.
  `AGENTS.md` §5.12 notes that the daemon sweeps a mode-only change.

_2026-12-04/05 — TODO sweep, evening segment: gates, contradiction fixes, living-doc sync._

- **Kit drift is a structural failure (T197).** `scripts/sync-html-kit.sh`
  takes `--root DIR` and discovers consumers only among top-level skills;
  `scripts/check-skills.sh` check 19 runs it with `--check`, so a canonical
  kit edit without a re-vendor fails the plain gate (fixture tree
  `scripts/fixtures/check-skills/kit-drift/`; the gate's selftest grew from
  5 to 7 legs).
- **`.jscpd.json`** ignores `**/assets/html-report-kit/**`: the 13 vendored
  kit copies are build artifacts of `sync-html-kit.sh`, byte-identical to
  the canonical kit, which stays fully checked (26 duplicate-clone error
  findings → 0; the 3 gmail-pair warnings stay pinned).
- **Report splices carry a title and a lint (T200 follow-on).**
  `html-report-kit/assets/splice-report.sh` gained `--title "<document
  title>"` (HTML-escaped, one warning when the placeholder stays) and
  `--lint-report <file.html>` (placeholder title or year, `SUPERB_NAME`,
  `TODO:`, dangling `href="#id"`, a single `<style>` and `<main>`,
  balanced `main`/`aside`/`nav`); the self-test was extended and the kit
  re-vendored into the 13 consumers. `library-deep-dive/references/output-guide.md`,
  `architecture-deepening/references/candidate-report.md` and
  `go-modularize/references/phases.md` (step 3.8.2) now teach the splice
  instead of a template copy; six consumer reports with a placeholder
  `<title>` got their `<h1>` text (`projects/docs/research/2026-11-27_*`
  and five under `games/SwettySwipperWeb/docs/`, lint exit 0).
- **Stale claims corrected (T200).** `samber-do-best-practices/SKILL.md`
  (auditlog row marked verified public; the cmdguard bullet states the
  dependents-first, parallel-wave shutdown, samber/do v2.1.0
  `scope.go:377-421`); `docs/external-dependencies.md` carries a dated
  PRIVATE check on the branching-flow row; `code-quality-scan/SKILL.md`
  names the report path `docs/reviews/<YYYY-MM-DD>_code-quality-scan.html`
  and its `references/tool-guidance.md` says `-t` counts duplicated
  statements; `website-launch/SKILL.md` Phase 7 Step 2 points at the
  shipped CI workflow; `FEATURES.md` on 2026-12-06: the first-customers
  row cites the 2026-11-29 MoR re-verification (Paddle 5% + 50¢
  self-serve, Lemon Squeezy closed to new sign-ups) and the offer-page row
  counts 3 assets.
- **AGENTS.md corrected.** The §5.11 "No Python left" bullet now names the
  two remaining `python3` heredocs (`scripts/check-skill-links.sh`,
  `scripts/site-dod-check.sh`) and the tracked `gmail_drafts_backoff.py`
  that keeps ruff at 5 findings (T211); §1 gained the fence-check-20
  lesson; the §5.11 intro names all three remaining skips.
- **Hard-won process lessons** grew from 46 to 50 entries in
  `how-to-write-skills/references/process-lessons.md`: formatter-managed
  markdown, conversion checklists sweep the docs, grep for restatements
  before planning, never `git stash` next to a live commit daemon; five
  more on 2026-12-06 (55 entries): `audit-all` counts tokens, pre-flight
  every living-doc line, `strike` splits at every pipe, table reports are
  all-or-nothing for `check-rows`, a provider quota stops every running
  subagent at once.
- **Status reports resolved inline.** `docs/status/2026-11-12_15-38_*` and
  `2026-11-24_09-09_*` carry a verdict on every open item (the remainder
  is routed to T157, T198, T210, T212, T213); four items that passed the
  freshness gate only by token coincidence were closed with their
  evidence so the second purge batch could land.
- **go-modularize: two rows owed since 2026-11-18 (2026-12-06).** The
  When NOT to Consolidate table in `SKILL.md` says that layer-shaped
  modules are a wrong seam to reorganize, not a split to merge; the Key
  decisions table in `references/example.md` carries the owned-types row.
- **go-modularize: visibility tiers and the curated-facade doctrine
  (2026-11-24, `5888ad4`; entry added 2026-12-06).** `SKILL.md` gained the
  Visibility Tiers section with its four-rung ladder and three rules (the
  module edge is an import ban too; an import wall is not an
  accountability wall; pin what the compiler cannot), the corrected Gate 2
  note (a module edge buys the same ban, no new `go.mod`), the freeze-test
  clause in Gate 4, the failure modes FM#13 God-facade and FM#14 Interior
  accretion, and the trigger phrases for internal-versus-public questions;
  `references/real-world-patterns.md` gained "Curated Facade over
  internal/" with the profileagent worked example and
  `references/example.md` the facade-instead-of-contract-module variant.

**Purged from `TODO_LIST.md` on 2026-12-05 (T199), 64 rows.** Verified done
on 2026-12-04 against code: `T57`–`T60`, `T62`, `T63`, `T67`, `T69`–`T72`,
`T74`, `T76`–`T78`, `T80`, `T81`, `T83`, `T85`, `T86`, `T88`–`T108`,
`T117`, `T129`, `T139`, `T148`, `T153`–`T155` (evidence tables:
`docs/status/2026-12-04_20-06_*` §a). `T141` closed NOT-DO (duplicate of
mattpocock/skills#1012). Fixed in the sweep: `T79`, `T160`, `T162`,
`T166`–`T173`, `T185`, `T186`, `T196`, `T197`. One row per bullet:

- TODO_LIST purge (2026-12-05): website-launch stage 1: extract the templ-components Go SSG into canonical private repo `website-template` (Q0=Go, Q1=name, Q4=private decided; close parity gaps editLink/lastUpdated; acceptance: builds from a clean checkout) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): website-launch template overhaul, stage 2 — `websitelaunch` CLI in the template repo: `doctor` (Phase 0 checks), `init` (scaffold), `check` (DoD/Phase 4 as code); stdlib-only, hard-capped small; validate `check` by running it against the extraction-source site — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): website-launch template overhaul, stage 3 — skill slim: Phase 3 → scaffold instructions, absorb references per disposition tables, update FEATURES row, re-run `evals/`, close the ROADMAP 848-line refactor question — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Modern Web Guidance uninstall proof: snapshot `~/.agents/skills/modern-web-guidance` + `~/skills-lock.json`, run `pnpx modern-web-guidance@latest uninstall`, confirm the directory and the lock entry both disappear, then restore the snapshot (the update half is verified 2026-10-30: `update` printed "All project skills are up to date", exit 0, zero tree delta) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Land the "install, don't wrap" rule in authoring docs: add the add-URL → check-for-an-installer decision rule to `how-to-write-skills.md`, add one-way pointers from `html-report-kit` + `website-launch` that web-platform behaviour is owned by the installed skill, and audit remaining skills for restating a third-party `SKILL.md` — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): First real triggered web task: build the modal/`<dialog>` case end-to-end, record the `search` → `retrieve` trail, and decide whether upstream's mandatory "### Modern Web Guidance" disclosure block stays in every response or is waived as noise — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Encode markdown-table safety for formatters: never leave a literal pipe inside a table cell (escape it or describe it), and after every formatter run verify with `git diff -w` that only whitespace changed — `dprint` truncated one evidence cell on 2026-10-30 and the loss was caught only by luck — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Triage the standing advisory findings and record them as deliberate non-fixes in AGENTS §5.11: `art-dupl` (6), `jscpd` (3), `file-size-check` (4) — currently unexplained noise every run — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Resolve the AGENTS.md size advisory (41,403 B vs the 30 KB threshold): trim, or record a justified project-specific threshold instead of leaving a WARN nobody acts on — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Restore the deleted live-chat conversion guidance (live chat ~20% lift, chatters 2.8x more likely to buy, 50% abandon without a quick answer; Forrester/CampaignMonitor) into first-customers references — recover via `git show bb6059f^:first-customers/references/sales-page-anatomy.md` (Forms & friction chat paragraph) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Fix offer-page/references/voice-and-gates.md: textstat is NOT installed locally (verified ModuleNotFoundError 2026-11-10) — mark it not-installed, promote hand-count + Hemingway to the primary local path (textstat row added to docs/external-dependencies.md) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Persist the offer-page trigger-probe transcript to `offer-page/evals/iteration-1/trigger-probe.md` — re-run the fresh-session probe if the transcript is unrecoverable (an eval is not done until it is on disk) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Reconcile `first-customers/evals/trigger-eval.json` with the offer-page split — queries 1, 4, 7 are page-build flavored and now route to offer-page — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Author `offer-page/evals/evals.json` task prompts (2-3 build/audit tasks, per the skill-creator flow; first-customers has one as the pattern) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Independent spot-fetch of 5 pinned offer-page numbers (Baymard 40% extra costs, NN/g 57%, EU DSA Art. 25, FTC 16 CFR 465 page, J. Retailing guarantee meta-analysis DOI) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Deduplicate the +213.16% CTA correction (5 mentions from 2026-11-10 → keep 2 canonical: page-anatomy.md + CHANGELOG; link the rest) — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): first-customers worked-example Step 4: add one line "page rules live in offer-page; this is the worked instance" — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Add a B2B/technical sample to offer-page/references/voice-and-gates.md (the current one is freelancer invoicing) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Record the subagent provider lesson (stagger cold starts — zai default throttled even a single cold start 2026-11-10; prepaid credits deplete quarterly: gemini + huggingface depleted, zai glm-5.3-flash survived) in crush-config `references/lessons.md` (repo: crush-config; global install is read-only — commit in that repo) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Voice-gate tooling fallback decision: tiny syllable-count script in `offer-page/scripts/` vs hand-count sufficiency (folds into T72 if hand-count wins) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Define what offer-page audit-mode evidence output looks like on disk (fix-list file vs chat-only) — currently chat-only — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Add a TOC to `how-to-write-skills.md` (pattern-dense) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): gmail-drafts: add a trailing-newline fixture to the MIME round-trip check — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): link-skills-to-agents.sh `--list`: also print a lockfile-count output (the skills-CLI lockfile skill count, third-party vs linked), feeding the drift-check vision e6 — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): objection-to-FAQ worksheet asset: strategy half (objection mining) belongs to first-customers, FAQ assembly half to offer-page — author once, reference from both — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Blind-compare first-customers guided output vs a no-skill baseline (comparator.md flow) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): check-skills.sh structural awareness of `.go` assets (gofmt/vet presence, one-main-per-dir) — or record a deliberate non-fix (AGENTS §1 + buildflow already cover Go quality) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Convert how-to-write-skills.md into a proper skill directory (`how-to-write-skills/` — NOT `skill-creator/`: that name is taken by the third-party upstream skill and would collide on install, AGENTS §5.10) — closes the "currently at repo root, not installed as a skill" note — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): html-report-kit: add a CSP-safe worked example (no inline handlers/styles) to the HTML-output guide — the most-requested template gap since June 2026 — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): WCAG 2.1/2.2 AA review of the two Bauhaus templates (contrast, landmarks, heading order, focus) — record findings in the kit references — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): originals/ 1:1 audit: verify each skill still has its seed file (incl. communication-doctrine.md — no skill dir); fix naming or record orphans — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Add the missing brutal-self-review → architecture-review cross-reference (the June cross-ref pass left it partial) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Run the full buildflow battery (markdownlint, lychee, shellcheck legs) over the gmail-repair session's changed files — the 2026-11-12 report's §a.3 gate run may already cover it; if so, strike this row. (The `.gitignore` `__pycache__/`+`*.pyc` prophylaxis from the same report's f4 is DONE 2026-11-10.) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Deepen bdd-testing: spec-design guidance beyond the naming table (known-thin since the 2026-08-04 audit) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): check-agents-md.sh: add `--fix` mode + test the scorer against a real 100+ KB AGENTS.md (T70 owns the size-policy half) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): how-to-golang `domain-types.md`: add cross-references to go-error-modernization and data-model-review (both absent, verified 2026-11-10) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): skills-CLI runtime hardening cluster: verify what `skills remove --all`/future cleanup does to untracked symlinks; record/pin the CLI version (1.5.22); investigate "well-known" providers; lockfile content-hash drift check (post-2026-11-03 false-green) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): how-to-write-skills.md: document the runtime-symlink install model (`~/.agents/skills` relative symlinks, AGENTS §5.10) in the Where-to-Place-Skills section — no symlink coverage in the guide today — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Tiny `how-to-golang/scripts/check-snippets.sh` — compile-sweep the guide's Go blocks on demand (one-off 2026-08-21 compile-check proved the value) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Review status-report skill for overlap with docs-health (both own "write a status report" territory; the 2026-09-14 merge assessment kept them separate — re-verify the boundary still holds) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Living-reference freshness sweep: go-release, nix-review, website-launch (dependency versions), architecture-visualization (D2 examples render), deduplicate-code (art-dupl references) — one grep/read each, date-stamp results in FEATURES — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): docs-health reference upgrades: post-annotation re-read gate step in `resolving-items.md` + a "premise re-checked <date>" convention for HARVEST — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): gmail_eml_export.sh: decide document-vs-extend the `--limit` pagination truncation (routed from two reports 2026-11-10) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): BuildFlow root fix decision: staged-copy-without-repo-configs (format_roundtrip.go) — verify + implement in BuildFlow if owner says fix (g1) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Run the `architecture-deepening/evals/trigger-eval.json` battery (20 queries, one fresh session each) and record pass/fail per arm; the eval file and a 3-prompt routing probe are already on disk (`architecture-deepening/evals/probe-2026-11-16.md`, 3/3 correct) — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): File the upstream sibling-dependency issue: `improve-codebase-architecture` calls `codebase-design`, `grilling` and `domain-modeling`, which a per-skill install never ships; run `verify-before-filing` first — done (duplicate of mattpocock/skills#1012, whose Prerequisites section landed (#475, #1393, #1538 cover the same finding))
- TODO_LIST purge (2026-12-05): Extract fork provenance notes from AGENTS.md into `docs/skill-forks.md` and shrink AGENTS.md, which `check-agents-md` flags at 52 KB with two advisories — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Decide the fate of the stale deployed fan-out inventory `~/.config/crush/skills/README.md` (real file dated 2026-07-15, not the tracked snapshot in crush-config): it still lists removed skills (`improve-codebase-architecture`, `execution-mode`), so anything that reads it learns a wrong topology. Trash it, regenerate it, or hand it to home-manager — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Decide the fate of the stale second aggregation checkout `~/projects/agent-skills` (last touched 2026-10-09): it still holds `improve-codebase-architecture` as a real directory and predates the 2026-11-15 removal commit (`fa4aeec`). Nothing references it; trash it or re-point it instead of leaving a clone that contradicts the live layer — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): crush-config lesson (cross-project): in Crush's bash tool the CHILD-env $PWD stays at the launch dir after cd, and jq 1.8.2 resolves file args against it — jq with relative file paths after a cd fails with "no such file"; always pass jq absolute paths (hit 3x 2026-11-22, isolated via jq -n '$ENV.PWD') — done (verified done 2026-12-04 against code, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): verify-before-filing: add one line to gate 5 — a queued "file an upstream issue" TODO row expires; re-run the duplicate search at execution time, and when a canonical issue exists contribute the delta as a comment there instead of filing (T141 turned out to be filed upstream four times) — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Two skill-level rules from 06-59 §e1/e2 (not yet landed): architecture-deepening and the html-report-kit output guide get the assemble-then-verify rule (grep the template's structural tokens before rendering a generated report); `first-customers/evals/comparator.md` says persist the RAW transcript at dispatch time, never a later summary — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): how-to-golang HTTP-stack contradiction: gin is required (`SKILL.md:114` "gorilla/mux → gin"; `references/required-libraries.md:9` "Gin + Huma (via humagin)") and banned in the file `SKILL.md:106` calls the complete list (`references/banned-libraries.md:25-27`: gorilla/mux → `net/http.ServeMux`; "echo, chi, fiber, gin, beego" → ServeMux + huma/v2). Owner states the rule (gin direct, gin only via humagin, or ServeMux for new code), then the stale side is fixed so both files agree — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Align go-error-modernization `references/cli-and-flags.md` with its `SKILL.md`: lines 48 and 58 run `erraudit fix ./... --type-aware` (and `--write`), line 128 lists the flag for both subcommands, while `SKILL.md:85,230` say `fix` takes NO `--type-aware` (verified there 2026-11-02) — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): go-release never-re-tag contradiction: `references/multi-module.md:247` says amend and re-tag the commit after an `unknown revision 000000000000` failure seen once the tag is published, against `SKILL.md:93` ("never a re-tag") and `references/quick-reference.md:33` ("NEVER re-tag"). Rewrite the recovery step to the new-version rule or scope the exception to a tag the proxy never fetched; note that go-ecosystem-upgrade `SKILL.md:300-307` mirrors the release gate — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): nix cluster contradictions: (1) `nix-review/references/best-practices.md:93,99,169,626` set `GOPRIVATE = "github.com/larsartmann"` (single-casing) versus the two-casing rule in `nix-private-go-repos/SKILL.md:143,224`; (2) `buildflow/SKILL.md:116` forbids hand-fixing vendorHash versus the opposite fakeHash-then-paste remedies in `nix-private-go-repos/SKILL.md:142,193,196`, with zero cross-references either way. Make nix-review defer to nix-private-go-repos and add the BuildFlow-covered carve-out — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Pick one scoring model in library-deep-dive: `SKILL.md:127-135` (row-count rubric) versus `references/research-methodology.md:311-339` (weighted, 40/25/15/10/10; bands 90, 75, 60, 40 where the rubric has 85, 70, 50). Keep one owner and make the other a pointer; add the missing samber-do-best-practices route to Phase 6 (`SKILL.md:156-163`) — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Add the jj-fork-pr-workflow → github-voice handoff in Phase 3: jj-fork-pr-workflow never mentions github-voice (0 references) although Phase 3 writes the PR body (`SKILL.md:160-164`; `references/charmbracelet.md:36` "problem → fix → evidence") and github-voice defines another shape (`references/voice-profile.md:196` "## Why + ## What changed") without the conventional-commit title rule `charmbracelet.md:19,33` requires; name one owner for the PR body skeleton — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Add the missing description fences (the SKILL.md files already point): the BuildFlow carve-out in `code-quality-scan/SKILL.md:20`, which prescribes `golangci-lint run ./...` while only `buildflow/SKILL.md:128` routes covered projects; architecture-deepening in the `architecture-review` description, which fences full-code-review, code-quality-scan and architecture-visualization only. The 2026-12-03 check routed 21/21 to the intended owner, so this is polish, not a bug — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Row the stale references that contradict their own SKILL.md: `data-model-review/references/output-guide.md:8` mandates the Dark theme while `data-model-review/SKILL.md:113` assigns editorial-light; `bdd-testing/references/spec-design.md:73` uses the `errors.AsType(&dbErr)` signature, the pointer form, where the API is `errors.AsType[E](err) (E, bool)` (`go-error-modernization/SKILL.md:17`; T113); `go-ecosystem-upgrade/references/failure-mode-catalog.md:557` is a patch-level go version fix against the major.minor-only rule at `go-ecosystem-upgrade/SKILL.md:290` — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Document the pre-flight mechanics in docs-health `references/harvest-guide.md`: pad candidate rows with `dprint fmt` before `docs-gates freshness . --pre-flight`; a token on 8 living lines turns generic and can flip old items to DRIFT; every §f item needs one token unique to it (a row ID); tokens must share one physical line; questions belong in section g; `--replace` rejected a row ID and a line substring in two tests — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Add the dated-claim rule to the `how-to-write-skills` edit checklist: after correcting a dated claim in a SKILL.md, `rg` the skill references for the superseded wording (three of the seven contradictions found 2026-12-03 are a corrected SKILL.md with a reference that was not updated) — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): `naming-review/SKILL.md`: mark the ecosystem-precedent step (Sourcegraph, web search) as optional and interactive-only, so a non-interactive review ends on local and fleet evidence — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)
- TODO_LIST purge (2026-12-05): Make kit drift a structural failure: `check-skills.sh` runs `scripts/sync-html-kit.sh --check`, so a canonical kit edit without a re-vendor fails the plain gate (drifted at 00:47 and 06:14 on 2026-12-04, both caught only by a hand-run check) — done (fixed 2026-12-04, `docs/status/2026-12-04_20-06_*` §a)

**Purged from `TODO_LIST.md` on 2026-12-06 (T156), 24 rows.** Verified
done on 2026-12-05 against code and working trees: `T84`, `T136`, `T156`,
`T158`, `T159`, `T163`, `T174`, `T179`, `T181`, `T183`, `T184`, `T188`,
`T194`, `T195`, `T198`–`T207`. Evidence sits in each bullet's verdict and
in `docs/status/2026-12-05_18-38_*`; the four cross-repo rows (`T163`,
`T174`, `T181`, `T194`) are complete in working trees that wait for the
owner's review (T218). One row per bullet:

- TODO_LIST purge (2026-12-06): Re-read offer-page/SKILL.md end-to-end against the condensing checklist (step 4, teaching weight) — not done since writing — done (2026-12-05: end-to-end re-read against the how-to-write-skills condensing checklist in an independent pass: 153 lines, signal report preamble=11 prose=2 filler=0 jargon=0, every remaining restatement carries a rule or the only gloss of a term; the two earlier passes that day (60604a5, 4dd8803) had removed the asset and reference restatements, and the re-read added the two missing term glosses (awareness stage, anchor))
- TODO_LIST purge (2026-12-06): First real triggered run of `architecture-deepening` against a repo (forked 2026-11-15 from the removed third-party `improve-codebase-architecture`): verify the brief path, the kit rendering, and the grilling loop, then age FEATURES/README 🆕 per the two-stage rule — done (2026-11-23, 741051b: the first real run produced a 5-candidate brief for the templ-components demo/visualtest/tc triangle (templ-components cf725c9d) and the README and FEATURES rows were aged to 🟢; the grilling loop waits for the owner candidate pick (ROADMAP, architecture-deepening grilling))
- TODO_LIST purge (2026-12-06): Sweep wrap-up of the standing directive sweep (five segments): verify each of the 54 done rows against code, then strike and purge them out of TODO_LIST with docs-gates (`strike` + `purge --apply`) into one CHANGELOG purge entry; CHANGELOG entries for segments 1-5; full gate battery with quoted exit codes (check-skills + `--selftest`, check-shell, `sync-html-kit.sh --check`, docs-gates, buildflow expecting exit 69); FEATURES/README row refresh for every skill edited in the sweep; closing report + one detailed commit — done (2026-12-05: wrap-up complete: every done row of the sweep was verified and purged in two 2026-12-05 batches, the CHANGELOG carries the wave entries, the gate battery ran with quoted exit codes, and the FEATURES rows were refreshed by the T200 pass; the detailed commit is the daemon one because this sweep ran under the no-commit rule)
- TODO_LIST purge (2026-12-06): Run the new `website-launch/evals/trigger-eval.json` battery (20 queries: 10 positive in Go-SSG phrasing, 10 negative with legitimate owners; one fresh `crush run` session each) and record pass/fail per arm in `website-launch/evals/trigger-eval-<date>.md` — done (battery run 2026-12-05: 19/20, record in website-launch/evals/trigger-eval-2026-12-05.md with the raw output under website-launch/evals/trigger-eval-2026-12-05/; the one miss is N4, a Vercel deploy question, and is recorded there)
- TODO_LIST purge (2026-12-06): Promote the session's gh retry helper into `scripts/ghr.sh` (retries only on the pre-request `error connecting to api.github.com`, exits at once on any other failure, probe-until-healthy gate before the loop) and document the DNS-flake playbook (per-nameserver `dig`, TLS-by-IP probe) where sessions look first — done (scripts/ghr.sh landed 2026-12-05 (220 lines, self-test 8/8) and is documented in AGENTS.md §5.11)
- TODO_LIST purge (2026-12-06): (repo: website-template) Two cross-repo follow-ups: the two-job CI workflow (build via nix go + tailwindcss; deploy job opt-in via secrets) so website-launch Phase 7 stops pointing at a workflow that does not exist; and `websitelaunch init` self-heals the CSP (`--update-csp` as a post-init step) instead of shipping a scaffold that fails build until the manual regen runs. Commits stay LOCAL until the owner OKs a push — done (2026-12-05 in the website-template working tree, uncommitted and awaiting the owner review (T218): the two-job workflow .github/workflows/deploy-website.yml builds via nix go + tailwindcss and deploys opt-in through a repository variable, websitelaunch init refreshes the CSP as a post-init step (TestInitRefreshesCSP), README and dependabot updated, actionlint clean; the two follow-ups it opened are T217)
- TODO_LIST purge (2026-12-06): Routing evidence, second arm: run the 21 collision-zone queries again on the working model (`zai/glm-5.4`) and once more on `zai/glm-5.3-flash`, with the expected owner per query fixed before the run and an independent grader; then correct the ROADMAP Open Questions evidence line, which today rests on one self-graded flash run (`crush run` reads stdin: redirect it from /dev/null inside loops) — done (second arm run 2026-12-05 with the expected owner fixed per query and an independent grader: zai/glm-5.3-flash 20/21, zai/glm-5.4 19/21, no grading disagreements; evidence in docs/status/routing-probe-2026-12-05/grading.md; the ROADMAP evidence line is corrected; the two misses are rowed as T214)
- TODO_LIST purge (2026-12-06): Verify the unchecked leads: re-read the 12 appendix-C line references and the 32 appendix-B verdict labels of the first report, row the ones that hold, strike the rest in place — done (2026-12-05: all 13 appendix-C leads struck with file:line evidence and all 32 appendix-B labels re-read (24 hold, 7 content findings fixed, 1 label changed) in the new Re-check 2026-12-05 subsection of docs/status/2026-12-03_22-21_*; the labels that still hold need no row)
- TODO_LIST purge (2026-12-06): Hygiene bundle noticed 2026-12-03: decide the semantics of `allowed-tools` and make the 24 skills that declare it consistent (linter-building lists `bash view grep`; three skills list `d2` only); decide the fate of `ARCH_REVIEW_OUT`, which architecture-deepening honours and architecture-review never defines; hand T98 to the T156 purge list, its premise no longer holds (brutal-self-review already names architecture-review in Related Skills) — done (2026-12-05: allowed-tools is declarative (crush internal/skills/skills.go parses name, description, user-invocable, disable-model-invocation, license, compatibility and metadata only), 24 skills were made consistent (10 external-only lists kept, 14 dropped), AGENTS.md §5.8 says why, and the never-defined ARCH_REVIEW_OUT alias is removed from architecture-deepening)
- TODO_LIST purge (2026-12-06): (repo: projects) Unfilled boilerplate glossaries, by kind — the 13 identical May-2026 template copies are 6 nested-module glossaries, 2 template sub-projects, 1 example module, 1 test-fixture project and 2 plain projects (`complaints-mcp`, `games/KeyCountdown`), plus 1 worktree copy; wait for the owner's policy on the nine non-project copies, then write real glossaries for the two plain projects and verify with the marker probe recorded in `census-digest/evals/duplicates-delta-2026-12-04.txt` — done (2026-12-05: games/KeyCountdown/docs/DOMAIN_LANGUAGE.md is a real 33-term glossary (uncommitted, owner review is T218), complaints-mcp already carried a real glossary, and the scaffold marker probe (census.sh terms --list) lists neither; the policy for the nine non-project copies is T215)
- TODO_LIST purge (2026-12-06): Finish the naming-review to census handoff eval: run `naming-review/evals/census-handoff-2026-12-04` one arm at a time (default model, then `--model zai/glm-5.3-flash`) when the provider has slots, grade with an independent session, fill `grading.json` and the README; six arms on 2026-12-04 timed out (web search in a non-interactive run, then the provider concurrency limit) while 3 of 3 transcripts show the handoff followed — done (both arms ran one at a time on 2026-12-04/05 and were graded by independent cross-model sessions: default model 6/6, zai/glm-5.3-flash 5/6; naming-review/evals/census-handoff-2026-12-04/README.md carries both graded arms)
- TODO_LIST purge (2026-12-06): (repo: go-structure-linter) The stub-glossary template prints a lone dot as the project name when the fixer runs in a sub-module; print the module or repository name instead, and offer an explicit "no domain vocabulary" template for template, example and fixture modules — done (2026-12-05 in the go-structure-linter working tree, uncommitted and awaiting the owner review (T218): the stub-glossary fixer names the module or repository instead of a lone dot (domain_language_md_name_test.go), the explicit no-domain-vocabulary stub templates/domain_language_none.md.tmpl exists for template, example and fixture modules, the readme fixer uses the same name resolution, go test ./internal/rules/... exits 0, CHANGELOG entry written)
- TODO_LIST purge (2026-12-06): `scripts/run-eval.sh`: probe the provider before the first arm (a 60 s `crush run` that must answer; exit 2 when it does not) and append the non-interactive constraint (no web search, no fetch, no questions) to prompts in doctrine-eval mode — done (2026-12-05: scripts/run-eval.sh probes the provider before the first arm (EVAL_PROBE_TIMEOUT, exit 2, evidence under the eval dir probe-failures) and appends the non-interactive constraint in doctrine mode; exercised by the T179 and T183 runs)
- TODO_LIST purge (2026-12-06): AGENTS.md pass (the file sits 109 bytes under its 52,000 budget): move the offer-page and design-to-code history to `docs/skill-forks.md`; add the jj-fork-pr-workflow → github-voice PR-body handoff to §5.5; note the kit-drift check 19 in §5.9; replace the jscpd (3) pin in §5.11 with the `.jscpd.json` ignore for vendored kit copies — done (2026-12-05: the first-customers, architecture-deepening and census-digest histories moved to docs/skill-forks.md, the jj-fork-pr-workflow to github-voice handoff and check 19 are noted, §5.11 is rewritten, and the file is dprint-stable at 51,964 bytes)
- TODO_LIST purge (2026-12-06): (repo: project-meta) Make `meta dupdocs` repository-aware the way `census.sh` is: resolve each directory to its git common dir, label a group that lives in one repository as checkouts, fail `--ci` only on cross-repository groups; today it reports second checkouts as duplicates, the worktree blind spot `census.sh` lost on 2026-12-04 — done (2026-12-05 in project-meta: meta dupdocs resolves each directory to its git common dir, labels a group that lives in one repository as checkouts, fails --ci only on cross-repository and case-duplicate groups, and skips hidden directories like meta list; tests, CHANGELOG and FEATURES updated; real fleet run 236 docs, 0 duplicates, 4 checkout groups; the change sits uncommitted in project-meta for the owner review (T218))
- TODO_LIST purge (2026-12-06): Purge the 48 TODO rows verified done on 2026-12-04 (T57 T58 T59 T60 T62 T63 T67 T69 T70 T71 T72 T74 T76 T77 T78 T80 T81 T83 T85 T86 T88 T89 T90 T91 T92 T93 T94 T95 T96 T97 T98 T99 T100 T101 T102 T103 T104 T105 T106 T107 T108 T117 T129 T139 T148 T153 T154 T155) and T141 (duplicate of mattpocock/skills#1012, whose Prerequisites section landed): strike each with docs-gates, then `purge --apply` into one CHANGELOG entry — done (2026-12-05: the 64 rows were struck and purged in the first 2026-12-05 purge batch, the lead-in paragraph and bullets in this CHANGELOG section)
- TODO_LIST purge (2026-12-06): Living-doc sync for the 2026-12-04 sweep: refresh the FEATURES.md rows of the ten skills whose SKILL.md changed and of the reference-only edits (bdd-testing still reads "works but thin", offer-page "trigger-eval authored, not yet run") and write the CHANGELOG entries for the rows the sweep closed — done (2026-12-05: the FEATURES.md rows of the skills the 2026-12-04 sweep changed were re-read against the tree (bdd-testing and offer-page included) and the CHANGELOG Changed entry of the sweep carries the wave bullets and the purge entries)
- TODO_LIST purge (2026-12-06): Finish the 2026-12-03 appendix re-check: change the four `go 1.26.4` directives in go-modularize `references/example.md` and `real-world-patterns.md` to `go 1.26`; scope the go-release sentences at `SKILL.md:190-192` (replace versus go.work in application monorepos) and `SKILL.md:461-463` (a checksum mismatch has three causes, go-ecosystem-upgrade F15); re-read appendix-C leads 5 to 11 and spot-check the 32 appendix-B labels — done (2026-12-05: go-modularize uses go 1.26 in four places, go-release scopes the go.work and checksum-mismatch sentences in SKILL.md, failure-modes.md and quick-reference.md, and leads 5 to 13 are fixed (Ginkgo owner, full-code-review Pareto restatement, github-voice line cites, nix CI auth, commit-policy wording in five skills, naming-review wording, code-quality-scan step 5, buildflow failure-triage §4); the appendix-B re-check is recorded under T184)
- TODO_LIST purge (2026-12-06): architecture-visualization: `SKILL.md:22` and `references/d2-syntax.md:4` still say d2 v0.8.x while d2 v0.9.0 is installed and FEATURES.md records a clean re-render with v0.9.0 (2026-11-23) — done (2026-12-05: architecture-visualization states d2 v0.9.0 in SKILL.md and references/d2-syntax.md; three blocks re-rendered on both dagre and ELK, exit 0 each)
- TODO_LIST purge (2026-12-06): how-to-golang: `SKILL.md` never mentions `scripts/check-snippets.sh`, so the parse-sweep is undiscoverable from the skill text; add the pointer — done (2026-12-05: how-to-golang SKILL.md step 11 points at scripts/check-snippets.sh (61 OK, 0 fail, 2 skip on 2026-12-05))
- TODO_LIST purge (2026-12-06): Trash the tracked stray file in `first-customers/evals/` whose name is `c -l)` plus a pipe character (392 bytes of accidental redirect output committed by the daemon) — done (2026-12-05: the stray file in first-customers/evals/ (the one whose name ended in a pipe character) was trashed and is no longer tracked)
- TODO_LIST purge (2026-12-06): Re-test `dprint-format` on a scratch clone of this repo now that BuildFlow stages repo config files (the T129 fix is in binary 478945b); lift the `.buildflow.yml` skip only if zero frozen files change — done (2026-12-05: a clone rehearsal with the skip removed changed 0 files, every live file is dprint-clean, scripts/fixtures/** was added to the dprint excludes (the formatted fence fixture would turn 2 FAILs into 1), and the dprint-format skip is lifted in .buildflow.yml)
- TODO_LIST purge (2026-12-06): Fleet-scan blind spot: `~/projects/.bf-jscpd-worktree` and `~/projects/.corpus-pins` sit under the projects root; check whether `census.sh` and `meta` count them and record the disposition — done (2026-12-05: census.sh prunes every hidden directory (selftest 27 checks, census-digest SKILL.md updated) and meta dupdocs skips hidden directories like meta list (project-meta), so neither tool counts the hidden build and corpus directories under the projects root)
- TODO_LIST purge (2026-12-06): website-launch: `SKILL.md` is 861 lines against the 500-line rule (check-skills WARNs on every run); move Phase 3 detail into `references/` or record the allowlist reason in FEATURES.md — done (2026-12-05: FEATURES.md records the allowlist reason for website-launch (860 lines, allowlisted in scripts/check-skills.sh; long-form on purpose, see the website-launch bullet))

### Added (2026-12-03/04 — census-digest wired into nine skills; one corpus script; five gate hardenings)

- **`census-digest` was an island and is now wired**: no skill named it, it
  named no skill, it had no `README.md` row, and its term probe named a
  ripgrep flag that does not exist (`--include`, exit 2). Eleven directed
  edges to nine skills, all by skill name, nine pinned in the
  `check-skills.sh` handoff guard: `docs-health` (routing row), HARVEST,
  `pareto-planning`, `stack-selection`, `naming-review`,
  `architecture-review`, `data-model-review`, `architecture-deepening`,
  `html-report-kit` (editorial variant, 13th consumer). Detail:
  `docs/skill-forks.md` → census-digest.
- **`census-digest/scripts/census.sh`** is the one corpus definition:
  `corpus`, `stats`, `duplicates` (`--cross-repo`, `--since <prior capture>`),
  `terms [--list]`, `history TERM`, `evidence [TERM...]`, `selftest`
  (26 checks; a fixture repository with a detached git worktree). Every
  pass resolves a file to its **repository** (the git common dir), so the
  worktrees of one repository no longer count as projects or as duplicate
  groups; `stats` and `terms` report `repos` beside `projects`, and
  consumers cite `files=` and `repos=`. Evidence: `census-digest/evals/`
  (`remeasure-2026-12-04.txt`, `anti-language-delta-2026-12-04.txt`,
  `duplicates-delta-2026-12-04.txt`, `trigger-eval-2026-12-03.md`).
- **Inventory coverage is gated in both files**: check 14 requires a
  `FEATURES.md` first-column row and a `**<skill>**` row in `README.md` for
  every skill, and fails on rows that name no skill directory. Fixture
  trees `readme-drift`; the gate's selftest grew from 3 to 5 legs.
- **Island advisory** at the end of `check-skills.sh --triggers`: a skill
  that no other skill's loadable files name, and one that also names no
  skill, with fixture tree `islands`. Its first run found `nix-review`
  named by nothing and `bdd-testing` unreachable; both got their handoff
  (`how-to-golang` → `bdd-testing`; `nix-review` ↔
  `nix-private-go-repos`; `nix-review` ↔ `buildflow`), five more guard pins.
- **`.binary-checker.json`** suppresses BC001 on the deliberately vendored
  `.dprint-plugins/*.wasm` (T132) with its reason, so a plain `buildflow`
  run exits 69 from the pinned findings only (4 `file-size-check`, 3
  `docs-gates` until `T157`); AGENTS §5.11 names them.
- **`SESSION-START.md`**: step 5 runs the docs-gates battery and the island
  advisory, step 6 asks the pairing question for a new skill, and the
  closing list is an ordered E1–E5 (gates, fix-or-row, write the report
  once, harvest and annotate it, leave the tree clean).
- **`how-to-write-skills/SKILL.md`** gained "Wiring a New Skill Into This
  Repo": the checklist `SESSION-START.md` step 6 pointed at did not exist.
- **`naming-review/evals/census-handoff-2026-12-04/`**: fixture, prompt, six
  assertions and a README for the end-to-end handoff proof (T179). No run
  completed on 2026-12-04: three sessions went on to web search in a
  non-interactive run, three waited in the provider's concurrency queue.
  The transcripts show 3 of 3 sessions ran `census.sh terms` through the
  naming-review skill and quoted the row with its date.
- **Harvest**: rows `T174`–`T182` and `T190`–`T193` from the two
  2026-12-03/04 census reports; rows `T194`–`T198` from the 11-51 report.

### Fixed (2026-12-04 — fleet counts counted directories, not repositories)

- **"Duplicates are back: 6 groups / 22 paths" was wrong.** Six of the seven
  md5 groups were one repository seen through its git worktrees (`crm` and
  six siblings, five more pairs); only the unfilled May-2026 template group
  spans repositories (13 copies in 10). `census.sh` now labels each group
  `(same repository, K checkouts)` or `(R repositories)`; the 2026-12-03
  reading is withdrawn in the skill, `docs/skill-forks.md` and the 11-51
  report. Row `T175` closed NOT-DO.
- **The anti-language delta is explained** (`T176`): of 28 repositories with
  such a header, 5 had it before the 2026-11-21 census (the baseline count
  was right and counted the same header kinds), 19 added it on 2026-11-22,
  one on the census day, three were created with it afterwards.
- **`docs-health/assets/annotate.go`** row writers cut a task cell at an
  escaped pipe; `strikeRow` and `routeRow` now share the reader's masking.
  The shell harness has the writer-path fixture (46 → 56 assertions,
  `T191`).
- **`AGENTS.md` is under its 52,000-byte budget** (51,891; `T177`): the
  2026-09-14 assessment paragraph, the first-customers history and the
  github-voice corpus detail became pointers; the stack-selection
  maintenance notes moved to `docs/skill-forks.md`.
- **HARVEST's selection rule is unchanged by the integration.** A clause
  added on 2026-12-03 (a report named by its producing skill is a source
  even outside `docs/status/`) changed which sources HARVEST selects, which
  is doctrine by the protocol's scope line; it is reverted, and the
  producer side (`census-digest` Phase 4) names the report instead.
- **`collector-extraction`** claimed the census reads `meta` tags; it finds
  glossaries by path.
- **`html-report-kit` guide** cited "(check 16)" for the variant gate; it is
  check 17. Vendored copies re-synced twice after canonical edits by other
  sessions.

### Done (removed from TODO_LIST.md on 2026-12-04)

`T175` (NOT-DO: worktrees), `T176`, `T177`, `T178`, `T180`, `T182`, `T187`,
`T189`, `T190`, `T191`, `T192`, `T193` (the `~/.config/crush/skills/` layer
is recorded as unmanaged history; no link was added).

### Added (2026-12-03 — skill consolidation assessment: no directory merge, seven content-level contradictions rowed)

- **The question "Should we consolidate some skills?" is answered with
  evidence**: 32 skill pairs re-assessed across 7 clusters, none passes; 21
  collision-zone requests, one fresh `crush run` session each, all routed to
  the intended owner first (one model, self-graded); descriptions average 759
  chars of the 1,024 cap, so most pairs cannot share one. Records:
  `docs/status/2026-12-03_22-21_skill-consolidation-assessment.md` (with a
  corrections table) and
  `docs/status/2026-12-03_23-25_session-self-review-and-status.md`.
- **Harvest**: rows T166–T173 (gin required and banned in `how-to-golang`;
  "amend, re-tag" in `go-release`; `erraudit fix --type-aware` in a
  go-error-modernization reference; nix GOPRIVATE casing and opposite
  vendorHash remedies; two scoring models in library-deep-dive; PR body
  defined twice with no jj → github-voice pointer; one-way description fences;
  three stale references), rows T183–T188 (second probe arm, lead
  verification, harvest-guide mechanics, two checklist additions, the
  docs-gates battery in SESSION-START step 5, a hygiene bundle), two ROADMAP
  Open Questions additions (the merge question for
  `brutal-self-review` + `status-report`; probe evidence with a census
  caveat).
- **Process lessons** in `how-to-write-skills/references/process-lessons.md`:
  pad candidate rows before the docs-gates pre-flight; the pre-flight judges
  token frequency; `crush run` reads stdin.

### Fixed (2026-12-03 — three stale doc lines)

- **`status-report/SKILL.md` Process step 2** wrote the report to
  `docs/status/*.html` while the Output section and decision D.g4
  (2026-10-27) make `.md` the default; all 27 unarchived reports are `.md`.
- **`docs-health/references/health-report-format.md`** pointed at "AUDIT →
  step 6"; AUDIT has four steps and step 4 is the report.
- **AGENTS.md §5.3** credited "Use 1 Sub Agent per file. ONLY 1 at a time." to
  `brutal-self-review`. That skill never carried the line: `git log --all
  -S'Sub Agent'` finds it only in the initial raw-prompt file `15.md`,
  `todo-list-builder/SKILL.md`, AGENTS.md and the 2026-05-03 audit (its
  item 9 misattributed it). The rule's home is `docs-health` BUILD
  (`references/build-guide.md`). The section now says so in fewer bytes than
  the wrong version did.

### Fixed (2026-11-22 — round-5 corruption root-caused: tailwind-build, not dprint)

- **The frozen-evidence corruptor was never dprint-only.** A full buildflow
  run with dprint-format already skipped still rewrote four frozen
  design-to-code eval css files — the `tailwind-build` step regenerates
  them with tailwindcss v4.3.3, semantically changing build artifacts (a
  utility rule dropped). Caught live with the triggering invocation logged
  (T130, open since 2026-11-15); the daemon laundered it into `3123c19`
  within 40 seconds and it was restored byte-for-byte (`a917805`). Round 4
  ("no formatter in window") is most plausibly the same step. `tailwind-build`
  and `prettier-format` (by mechanism: `--fix` writes with no excludes in
  the staged copy) are now skipped in `.buildflow.yml`; a verification run
  confirmed all skips active, 83 steps green, tree clean (T135).
- **The auto-commit daemon bypasses all git hooks** (T133, verified by
  service-unit source read): `core.hooksPath=/var/empty` — the pre-commit
  frozen guard can never fire on a daemon commit, which round 5 then
  demonstrated live. AGENTS §5.11/§5.12 document the boundary.

### Added (2026-11-22 — doctrine-eval protocol + paired eval harness, T127/T128)

- **`docs/doctrine-eval-protocol.md`** — the bar for shipping any gate or
  doctrine change: ≥3 runs per arm, the old arm archived from git (never a
  hand-copied approximation), one cross-model arm, and an independent
  grader (skill-creator grader-agent pattern: assertions + output only,
  evidence-quoted verdicts, assertion critique). Covers both directions —
  a gate relaxation must also prove it does not become a license.
  Linked from `how-to-write-skills.md` and the go-modularize evals README.
- **`scripts/run-eval.sh` paired-arm mode** — `--old-skill <git-ref>`
  git-archives the skill from the ref and runs both arms back-to-back in
  one invocation (same-turn pairing, fresh fixture per arm); `--grade`
  seeds `grading.template.json` from assertions; `--model` passes through
  to `crush run -m` for the cross-model arm; meta.json gains arm, git-ref,
  pair-id, and prompt-hash provenance. Smoke-tested end-to-end (both arms
  SMOKE-OK, artifacts persisted under `go-modularize-workspace/harness-smoke/`).
  Paths resolve absolute after finding this host's jq 1.8.2 opens file
  arguments against the child-env `$PWD` (stale after `cd`), not the
  post-cd cwd.

### Fixed (2026-11-22 — daemon hook bypass verified; eval assertions single home; dprint offline)

- **The auto-commit daemon's commits bypass ALL git hooks** (T133): the
  daemon (`projects-management-automation`, system service) runs git with
  `core.hooksPath=/var/empty` — the pre-commit frozen-evidence guard can
  never fire on a daemon commit, so the dprint excludes + buildflow skip
  are the only defenses against daemon-swept corruption. Documented in
  AGENTS §5.11/§5.12 (verified by service-unit source read; live test
  deliberately skipped — it would require committing corrupted evidence).
- **Eval assertions had two homes** (T131): `evals.json`
  `expected_output` prose vs workspace `eval_metadata.json` assertions —
  evals 4–5 now carry machine-checkable `assertions` (verbatim from the
  frozen iteration-1 grading texts); workspace metadata files are declared
  frozen run provenance, never updated.
- **dprint no longer fetches plugins from the network** (T132): the four
  plugin .wasm files are vendored under `.dprint-plugins/` (~3.5 MB,
  outside the buildflow-managed `vendor/` gitignore); versions unchanged,
  `dprint check` verified against the vendored copies.

### Fixed (2026-11-21 — docs-health: second stale binary caught, guard generalized)

- **A 37-day-old compiled `docs-health/annotate` binary** — one directory
  ABOVE its source, added 2026-10-14 — survived the 2026-11-15 cleanup
  because the artifact gate watched exactly one path. The gate now scans
  the whole skill directory: any `annotate`/`annotate.exe` file, any file
  over 512 KB, and any `.ruff_cache` directory fails the check, proven
  both directions with a planted binary. Nothing referenced it; every
  caller runs `go run annotate.go`.

### Fixed (2026-11-12, entry late-landed 2026-11-22 — gmail-drafts SKILL.md repair)

- **Four defects from the "is there a python dependency in the
  gmail-drafts skill?" diagnosis** (session report
  `docs/status/archived/2026-11-12_15-38_*`): two stray unbalanced code
  fences removed, the RFC 2047 rule bullet + the mojibake failure-table row
  rewritten to point at the bundled bash `rfc2047_encode` builder (the
  Python `EmailMessage` vocabulary had survived the 2026-10-11
  Python→bash conversion — 0 mentions now), and the leftover
  `scripts/__pycache__/gmail_eml_export.cpython-314.pyc` from the deleted
  Python implementation trashed. Committed as `cfe7b63`.

### Changed (2026-11-18 — go-modularize: posture flip to small, domain-shaped modules)

- **Direction neutrality retired; small-module default adopted.** The skill's
  goal state is now explicitly many small modules, each owning one sub-domain
  or feature, each with a self-contained, strongly-typed data model, composing
  through thin interfaces. When gate evidence is genuinely ambiguous, the tie
  breaks toward splitting — merging two interface-clean modules is mechanical
  while god-modules accrete coupling until they cannot be unwound. Merging
  remains a valid verdict but now carries the burden of proof.
- **Domain-shaped, never layer-shaped.** New principle row plus posture
  section: module boundaries follow sub-domains/features ("all handlers" or
  "all storage" across every feature is a wrong seam); Phase 2.1 now maps
  feature clusters (incl. `docs/DOMAIN_LANGUAGE.md`, per-cluster `git log
  --stat`) BEFORE dependency graphs, and Phase 3.1 module definitions gained
  Sub-domain/feature and Owned-types fields.
- **The data model is the contract.** Third decision question
  (model self-containment: could this module's types stand alone in a consumer
  that imports nothing else?) plus an owned-types map in Phase 2.8. A shared
  `types/`/`common/` module spanning multiple sub-domains is now documented as
  a boundary smell; a per-sub-domain contract module remains canonical.
- **What did NOT change:** gates 1–5 and the two-currency gate 2 evidence bar
  are untouched (FM#8 still polices atomization; the tie-break decides close
  calls only), so the persisted 2026-11-15 eval results remain valid.

### Fixed (2026-11-17 — architecture-deepening fork: wrong template variant gated, fork wired end to end)

- **The wrong-template class is now a gate.** Five kit consumers named the
  dark dashboard while the kit's own mapping assigns editorial to architecture
  reviews, audit briefs, and long-form findings (`architecture-review`,
  `brutal-self-review`, `data-model-review`, `full-code-review`,
  `naming-review`; `architecture-deepening` and `library-deep-dive` were
  already right). The assignment now lives once, in the kit guide's
  `variant-assignments` table, and `check-skills.sh` check 17 fails when a
  skill's links contradict its row, when the assigned template is not
  vendored into that skill, or when a named kit template does not exist. Both
  directions were exercised with a throwaway fixture tree.
- **The structural gate could not pass its own selftest.** The docs-health
  artifact gate ran `cd docs-health/assets` unconditionally, so
  `check-skills.sh --selftest` failed in fixture trees that carry no tooling
  (broken since the 2026-11-15 tooling split; found while adding check 17).
  It now skips with a NOTE when the directory is absent; all three selftest
  legs are green again.
- **The fork is proven reachable and correctly routed.** Fresh-session probes
  after removing the third-party skill show the architecture-* inventory no
  longer contains `improve-codebase-architecture`, and three routing prompts
  land on `architecture-deepening`, `architecture-review`, and
  `full-code-review` respectively. Recorded in
  `architecture-deepening/evals/probe-2026-11-17.md`.
- **The brief has a shape to copy.** `architecture-deepening/assets/sample-candidate-brief.html`
  renders two candidates in the real editorial classes (before/after pair,
  `table.compare`, both badge tiers) with zero external references, balanced
  tags, and every class defined. Verified structurally, not in a browser:
  headless browser launches are blocked in this environment.
- **Design-it-twice is its own reference** (`references/design-it-twice.md`)
  instead of one dense paragraph, and the vocabulary gained **port** plus a
  worked four-module example that separates an internal seam from a port.
- **Output-path precedence is explicit and exercised**: `ARCH_DEEPENING_OUT`
  then `ARCH_REVIEW_OUT`; a value ending in `.html` is the file, anything else
  is the directory. Four cases run against a dummy repo.
- **crush-config's fan-out doc no longer describes the removed skill**: it
  records the fork and the fact that `architecture-deepening` appears in
  session skill lists normally.

### Fixed (2026-11-15 — go-modularize: gate 2 pays in two currencies; single-app monorepos unblocked)

- **The bug:** the 2026-10-29/30 rebalance (`7eeeac7`/`446ed94`/`08b8091`)
  gave gate 2 exactly one payoff currency — a second consumer composing the
  candidate without siblings. In a single-app monorepo that consumer is
  structurally impossible, so the skill could only ever output "nothing to
  extract" at any repo size. Observed live in CV (root module 223,209 raw
  lines vs a committed <20k root-slim policy; 2026-11-15 session dissolved
  all 7 candidates, 0 extractions).
- **The fix:** two payoff currencies with symmetric evidence bars — pipe
  payoff (bar unchanged) OR policy payoff (a committed size/ownership/CI
  policy the boundary measurably advances: name the artifact AND show the
  advance). Dissolve symmetry: every dissolve inside a policy-violating or
  god-package-shaped container carries an FM#11 standing finding plus one
  owner ratify-or-retire question — "nothing to extract" is a seam verdict,
  never "nothing to do."
- **The same-day hardening:** policy payoff decays like pipe payoff (policy
  retired or ceiling already met → re-run gate 2 before keeping the seam on
  a dead justification); a size policy authored in the same session as the
  extraction proposal is self-ratifying and counts only after an owner
  question ratifies it; vocabulary pass finished the two-currency rename
  (FM#8 row, phases.md 1.5, evals.json eval 2).
- **Behavioral eval (the skill's first probe run):** fresh subagent
  sessions on the CV-shaped prompt — old doctrine (`e1d8a05`) dissolves the
  seam and rules the committed policy inadmissible (2/4, failing exactly
  the two assertions the repair targets); fixed doctrine extracts via
  policy currency naming artifact + advance (4/4), and rejects a
  same-session policy proposal as self-ratifying with an owner-ratify-first
  path (4/4). Prompts added as evals 4–5 in `go-modularize/evals/evals.json`;
  artifacts persisted in `go-modularize-workspace/iteration-1/`.
- **Generalized lesson** landed in `how-to-write-skills.md` Hard-Won Process
  Lessons: a decision gate that recognizes exactly one payoff currency is a
  structural bias against every population that can never pay in it.

### Changed (2026-11-15 — dprint scope: frozen evidence excluded)

- `dprint.json` now excludes `docs/status/archived/**`,
  `docs/planning/archived/**`, `**/outputs/**`, and `*-workspace/**`.
  Rationale: dprint crashes on tables nested in list items inside frozen
  archived reports, and a bulk format rewrites point-in-time evidence
  (compiled eval output artifacts got reformatted by a repair run before
  being restored — the exclude list encodes the frozen/live boundary).
  The 9-file live formatting drift (whitespace + table alignment only,
  hunks inspected) was repaired in the same pass. The corruption kept
  returning because BuildFlow's full-pipeline executor stages the repo
  without its config files (format_roundtrip.go), so the dprint step
  formats on a generated exclude-less config — `dprint-format` is now
  skipped in `.buildflow.yml` with rationale (one corruption was
  auto-committed as `2a1b72a` and restored byte-for-byte in `5e585c4`).
  Formatting discipline stays manual: `dprint fmt <files>` with the repo
  dprint.json, whose excludes encode the frozen/live boundary.

### Changed (2026-11-15 — docs-health: judge/writer tooling split, one grammar)

- **The annotate tooling is two halves with one shared contract.**
  [docs-gates](https://github.com/Artmann-Technologies/docs-gates) (the
  public binary) judges a corpus and never rewrites it;
  `docs-health/assets/annotate.go` (run via `go run`) is the writer.
  SKILL.md now carries a JUDGE/WRITE table, the one-grammar paragraph,
  and a pinned 12-row subcommand map that `check-skills.sh` diffs
  against the source dispatch, so the map cannot silently rot. The
  read-only row gates (`check-rows`, `bare-rows`) moved into docs-gates
  as the `rows` verb (v0.4.0); the writer aliases stay for callers.
  The stale `assets/annotate` binary (12 days behind its source,
  missing four subcommands) was deleted — a checked-in binary is not a
  distribution channel.

### Added (2026-11-10 — offer-page skill: the page-assembly layer of the Growth & Sales stack)

- **`offer-page`** (new skill): build/audit a page that SELLS one paid offer
  — the middle layer between `first-customers` (offer/positioning/pricing
  strategy) and third-party `copywriting` (line-level prose). Owns: the
  9-section persuasion arc with skip rules + length-by-traffic-temperature
  (`page-anatomy.md`), the three-tier **cut list** (A measurably hurts /
  B wasted attention / C refuse on principle; Baymard 40% extra-costs +
  23.48-vs-12-14 form elements + 70.22% abandonment, NN/g carousels,
  Unbounce attention ratio, EU DSA Art. 25, FTC 16 CFR 465 — fetched live
  2026-11-10), and 10 mechanical **voice gates** (grade ≤ 7, you ≥ 3× we,
  verbatim customer phrase, specificity, CTA shape, skim path, rhythm,
  honesty; Unbounce 12.9%-vs-2.1% verified live). Plus an audit mode for
  existing pages and the copy-brief handoff to copywriting.
- **Restructure (split-brain prevention):** `first-customers`' page anatomy
  and copy-brief assets moved into `offer-page` (git mv) so page knowledge
  has exactly one owner; `first-customers` Step 4 + teardown mode now hand
  off by skill name, keeping only funnel-level rules (demo-video/headline
  alignment; page-onboarding-email as one conversation). Two-way description
  disambiguation in both skills.
- **Myth corrected:** the widely-quoted "+68%" gym-CTA lift is wrong — the
  archived ContentVerve primary says **+213.16%**; "+38.26%" is the
  sister-site replication of a +14.79% test. All three now stated accurately
  in `page-anatomy.md`, and the unverified-number ledger in
  `voice-and-gates.md` bans citing HubSpot "+202%", Crazy Egg "+64%",
  Basecamp "60 seconds", and Spiegel "270%".
- Deep research was fan-out (3 subagents: needs / cut-list / voice), each
  required to trace every number to a primary source or mark it unverified;
  one agent survived three provider failures (zai rate-limit, gemini
  prepay-depleted, huggingface prepay-depleted → zai flash).

### Fixed (2026-11-10 — pre-existing gate FAIL cleared en route)

- `how-to-golang` description was 1242 chars (over the 1024 gate limit; a
  pre-existing FAIL surfaced by the offer-page wiring): compressed to 955
  chars with every trigger phrase preserved; `--triggers` advisory STRONG
  (19 markers) after. Rode heuristic daemon commit `0ef1523`; recorded here
  because CHANGELOG is the authoritative change record, not the commit
  message.

### Changed (2026-11-10 — docs-health full-corpus sweep: annotate, archive, harvest)

- **Corpus archived: 77 files.** Every `2026-0*` status report (June→Sept),
  the full October corpus, both June HTML snapshots, both September planning
  docs, and the October reviews HTML — each item struck-with-verdict
  (`done at`/verified), Won't-implement, NOT-DO, or routed; gates
  (`check-rows --strict` + `bare-rows`) green on every file before its
  `git mv`. `docs/status/` now holds only the 5 most recent reports.
- **Harvested into TODO_LIST: rows T71–T121 (49 rows; T73/T82 folded
  into done-work, never minted)** (the 2026-11-10 offer-page
  self-review §f + every docs-gates UNHARVESTED item + routed corpus
  clusters), all pre-flighted SAFE (`--pre-flight` — the first draft would
  have genericized 7 tokens other reports depended on). ROADMAP gained 8
  Open Questions (offer-page eval spend/scope/live-chat restore,
  synthetic.new quota, version-train boundary, cmdguard depth,
  first-customers product choices) + theme-9 html-report-kit raw ideas +
  theme-10 routed raw ideas + theme-1/2/6 cluster additions.
- **docs-gates battery adopted repo-side** (`nix run
  github:Artmann-Technologies/docs-gates -- run .`): freshness, routing,
  cadence, and audit-all all PASS (104 reports replayed, 0 unharvested);
  annotate pinned at the measured pre-canon debt (`annotate_max: 372` in
  `.docs-gates.json`) — regression past the pin fails red. Rationale and
  drain policy recorded in AGENTS §5.13.
- Fix-on-sight during VERIFY: linter-building step 8 names toolsdk;
  FEATURES how-to-golang dated note (2026-10-17 additions) + drift fixes
  (gmail-drafts `SOLID`→`FULLY_FUNCTIONAL` legend vocabulary, docs-health
  10→12 refs, check-skills 14→15 checks, website-launch 797→835 lines);
  README "never hardcoded" claim softened to checker-enforced totals +
  hand-verified name lists; AGENTS §5.10 rule 7 repoint recorded
  (go-cqrs-lite → working checkout, verified live) + aggregation-commit
  clarification; textstat row added to docs/external-dependencies.md;
  `.gitignore` `__pycache__/`+`*.pyc` prophylaxis; rule-F inline-code
  spacing fixes in SESSION-START, docs-health SKILL.md, website-launch
  common-pitfalls.

### Added (2026-11-03 — design-to-code skill + frontend-design upstream refresh)

- **`design-to-code`** (new skill): the engineering layer between a design
  direction and production frontend code — token encoding (`@theme` vs
  `:root`, promote criteria), the 6-rung utility-first abstraction ladder,
  quality-floor audits (screenshot when available, DOM-audit fallback), and
  `references/tailwind-v4-gotchas.md` with 13 claims verified against the
  official docs (`tailwindlabs/tailwindcss.com` `src/docs/`, fetched
  2026-11-03, v4.3). Companion layer under the third-party `frontend-design`
  skill (its aesthetic direction ends where code begins) — restates none of
  it, honoring the T62 "install, don't wrap" rule; one-way disambiguation
  against `modern-web-guidance`, `website-launch`, `html-report-kit` (the
  first two are upstream-owned and cannot name it back).
- **Third-party `frontend-design` refreshed to upstream HEAD**
  (`anthropics/skills` `ca45fc496a`, 2026-10-28): +2 calibration clusters
  (SaaS-card kit, template-chrome tells), typographic default warnings,
  line-length guidance, richer quality floor. Lesson recorded in AGENTS
  §5.10: `skills update -g` printed "All global skills are up to date" while
  the installed copy differed from upstream HEAD (lockfile carries only a
  content hash, no ref); re-add via `skills add` fetches HEAD.
- **Correction and completion of the two bullets above (2026-12-06).**
  The eval gate ran on 2026-11-03/04 (`design-to-code/evals/iteration-1/`):
  with-skill 13/13 against baseline 12/13, n=1 per arm, directional; the
  discriminating assertion is complete static class names. No upstream
  issue was filed for the false-green update: the skills CLI compares the
  live upstream tree SHA per locked path and supports ref pinning, so the
  sentence "lockfile carries only a content hash, no ref" was wrong; the
  reproduced mechanism is in AGENTS.md §5.10 and `docs/skill-forks.md`.

### Added (2026-11-01 — docs-health annotate-gate lessons from the nix-email corridor pass)

- **Metadata-table rule (Pattern C)** in
  `docs-health/references/resolving-items.md`: header Field/Value tables take
  the RESOLVED-append form, never strikes — the check-rows uniformity gate
  makes partial strikes there guaranteed rework (learned 2026-11-01).
- **Verify-read-IN-FULL mandate** in `docs-health/SKILL.md`: verdict maps are
  built FROM the `--verify` output's emitted keys and matched lines, never
  from remembered greps or output tails (a one-line-off mapping survived a
  tails-only read and was caught only by a full re-read).
- **check-rows continuation-row blind-spot note** in `docs-health/SKILL.md`:
  rows with empty leading cells (spill-over continuations of the row above)
  inherit the parent's meaning for the reader but are classified
  independently by the gate; the note prescribes the explicit
  `→ (row N verdict covers this continuation)` form plus row-count audits
  until a stricter mode exists (proposal parked since 2026-10-31).

### Fixed (2026-10-30 — dead links found by lychee)

- `https://crush.land` (AGENTS.md, README.md) no longer resolves; both now point
  at the live upstream, `https://github.com/charmbracelet/crush`.
- Two 404 sources replaced with verified live pages: the Microsoft C# coding
  conventions URL in `naming-review/references/naming-best-practices.md`
  (now `…/coding-style/coding-conventions`) and the Unbounce CTA case-study
  article in `first-customers/references/sales-page-anatomy.md` (now under
  `…/conversion-benchmark-report/how-to-write-a-call-to-action-that-converts/`).
- `originals/brutal-self-review.md` keeps its `[REPO_OWNER]` placeholder 404 on
  purpose: frozen source material, never edited.

### Changed (2026-10-30 — Modern Web Guidance availability verified, report harvested)

- **Availability verified by measurement:** a fresh Crush session discovers
  60 skills including `modern-web-guidance` (probe: `crush run` asking for
  `crush_info` → `0/60`, PRESENT). `crush logs` shows `active_total` moving
  only at session boundaries (58 → 59 → 60), so skill discovery is a
  session-start snapshot; AGENTS §5.10 now records the restart rule instead of
  leaving an install looking broken.
- Reconciled the §5.10 third-party enumeration: `modern-web-guidance` is a real
  upstream-owned directory but ships its own installer and lockfile, so it is
  absent from the skills-CLI lockfile. "Third-party" now means upstream-owned,
  not "tracked by one particular tool".
- `buildflow` run over the repo after the doc edits: **exit 0** (markdownlint and
  shellcheck advisories only; 74 tools not applicable by trigger).
- Section (f) of `docs/status/2026-10-30_02-29_*` harvested into
  `TODO_LIST.md` as T60–T65; its three decision questions went to `ROADMAP.md`
  "Open Questions". Item (f)#19 is closed here: commits `ab35eee` (wrapper plus
  doc wiring created) and `1c4dee3` (wrapper deleted) are the authored-then-
  reverted wrapper — do not re-author it from history.

### Changed (2026-10-30 — Modern Web Guidance policy decided)

Three machine-level questions were answered by the owner, closing
`docs/status/2026-10-30_02-29_*` section (g):

- **Install scope: global only.** One install at `$HOME` serves every project;
  no per-site installs (each would duplicate the 1.9 MB guide tree and its own
  lockfile). Recorded in AGENTS §5.10.
- **Aggregation repo: commit it.** `~/.agents/skills/modern-web-guidance`
  (194 files) is now tracked in `agent-skills` (`3479122`) so that repo stays a
  complete inventory of the skills on this machine. Upstream's CLI still owns
  the content; the commit is an inventory snapshot, refreshed by future updates.
- **Telemetry: off.** `export DISABLE_TELEMETRY=1` lives in `~/.env.private`,
  which the home-manager `~/.config/zsh/.zshenv` sources (verified:
  `zsh -lc 'printenv DISABLE_TELEMETRY'` → `1`).
- **Runner: `pnpx` preferred.** `pnpx modern-web-guidance@latest --version` →
  `0.0.196` in 2.7 s, so AGENTS §5.10 now documents `pnpx` and keeps
  `npx -y …` as the fallback for machines without pnpm.
- **Permission allowlist: deliberate non-fix.** A scoped
  `npx -y modern-web-guidance@latest *` rule was proposed (item f#11), but this
  machine runs Crush with `permissions.mode = yolo`, so no prompt exists for an
  allowlist to approve. Recorded instead of adding dead config.
- **Lifecycle probes (closing report items f#9, f#13–f#15, f#33):**
  `update` is a 4 s "All project skills are up to date" no-op when current;
  `pnpx --offline modern-web-guidance@latest retrieve dialog` returns the guide
  from pnpm's package cache, so retrieval survives a network outage while the
  installed `guides/` tree is not what serves it (the skill shells out to the
  CLI). Only `uninstall` remains untested — kept as T60.

### Changed (2026-10-30 — Modern Web Guidance installed, wrapper skill rejected)

- **Installed Google Chrome's `modern-web-guidance` skill** rather than
  authoring a wrapper around it. It is third-party (a real directory in
  `~/.agents/skills/`, tracked in `~/skills-lock.json`, auto-updating via
  `npx -y modern-web-guidance@latest update`), so per AGENTS §5.10 the skill
  itself does not belong in this repo. Install it from `$HOME`: the installer
  is project-scoped and writes `./.agents/skills/` plus `skills-lock.json` into
  whatever directory it runs in.
- An interim `modern-web-guidance/` routing skill (SKILL.md, a 192-guide
  catalog, a CLI reference, and README/FEATURES/§5.5 wiring) was authored and
  removed within the same session: it restated an upstream instruction set that
  Google ships continuously, which is exactly the stale-copy failure the
  third-party rules exist to prevent. AGENTS §5.10 now records the install
  channel, the project-vs-global install gotcha, and the "do not author a
  wrapper" rule.

### Changed (2026-10-27 — decision execution: glosses, linter direction, report format, link hook)

- **T51 (glossary verbatim):** all shipped first-use glosses aligned
  word-for-word to the Principle 7 house-jargon table across 6 skills
  (brutal-self-review ×2, status-report ×2, architecture-review,
  full-code-review, nix-review, naming-review): "maintained in two places"
  → "defined or configured in two places", "code that exists"/"code in the
  repo" → "a capability that exists in the repo but was never wired into
  the product", "named two ways, drifting apart" → table wording. Residual
  grep: zero paraphrases outside historical docs. `check-skills.sh --signal`
  EXIT 0. (User chose verbatim over the semantic recommendation.)
- **T34 (linter-building direction):** Go-first scope note recorded in
  SKILL.md (with the decision's evidence); two-stage aging convention
  (synthetic eval → 🟡, real run → 🟢) added to the FEATURES legend;
  commit-ownership rule (agent commits session artifacts with detailed
  messages; daemon is the floor) added to AGENTS §7.
- **g2/P14 (status-report format):** default flipped to `.md` at the
  docs/status convention; HTML reserved for dashboard-shaped
  (metric-heavy) reports; historical note records the 8-recurrence
  inversion. FEATURES row updated.
- **T66 (link-state guard):** `.git/hooks/pre-commit` runs
  `link-skills-to-agents.sh --check` and blocks commits on fan-out drift
  (local-only by nature; recreate after fresh clones). Verified green.

### Changed (2026-10-27 — capability-map re-verify pass, T65)

- New `stack-selection/scripts/capability-map-diff.sh`: diffs the map's lib
  rows against the live `meta list --format json` inventory and classifies
  deltas (mapped-but-gone / new-in-meta-unmapped; exit 0 always — a diff is
  information). First run reconciled the map: +13 rows (go-retry 63 — the
  lib eval-1 chose but the map missed, smart-configs, go-sqlitestore,
  go-credentials-store, go-graph-rag, go-hotspot, code-duplicate-analyzer,
  go-humanize-linter, go-auto-upgrade 90, go-version-auto-configure,
  go-workflow-auditlog, go-paperless, go-website-template), 0 stale rows,
  Known-gaps section extended (template-* ceremony family, collector-utils
  as Rust-only, experiments incl. buildflow-pr44 worktree artifact,
  combined-row script note). Map now 68 rows; re-run cadence recorded in
  AGENTS §5.5: after every meta lib-tag/importance change batch.

### Changed (2026-10-27 — aggregation-layer commit, T63)

- `~/.agents/skills` (agent-skills repo): `stack-selection` symlink committed
  on `master` (4100313) via a temporary worktree — the main checkout stays
  on `docs-health-verify-legs` with its 67 third-party WIP files untouched.
  Worktree removed after commit; `link-skills-to-agents.sh --check` EXIT 0.
  Not pushed (no explicit request).

### Added (2026-10-27 — stack-selection trigger-eval set, T61)

- `stack-selection/evals/trigger-eval.json`: 10 should-trigger queries
  (typos, casual lowercase, inception AND re-align phrasings) + 10
  near-miss negatives vs how-to-golang (per-decision policy), library-
  deep-dive (post-adoption audits), go-ecosystem-upgrade (version bumps),
  plus module-shaping/per-SDK/performance boundaries. Round 1 via subagent
  matcher simulation: **20/20** (all positives fired, all negatives routed
  elsewhere or NONE) — plateau at round 1, description unchanged, rounds
  2–3 skipped per the stop-when-plateau rule. `check-skills.sh --triggers`
  still EXIT 0 with STRONG (11 markers) preserved. Evidence:
  `evals/trigger-eval-results.json` (method + known limits recorded).

### Added (2026-10-27 — STACK.md drift check, T62)

- `stack-selection/scripts/stack-drift-check.sh`: enforces go.mod ⊆ STACK.md
  for direct `larsartmann/*` requires (exit 0 clean / 1 undeclared or
  contradicted / 2 no STACK.md). Kills the ghost-system finding from the
  2026-10-27 self-review (STACK.md written once, never read): the check is
  now wired into the skill's Phase 5 + done bar, the STACK-template header,
  and full-code-review (declared-architecture ground truth step). Fixtures:
  `stack-selection/scripts/testdata/` (clean/undeclared/contradiction/
  no-stack — all four exit codes verified). Validated against the eval-1
  STACK.md fixture (PASS, exit 0). Real-world baseline measured 2026-10-27:
  0 of 163 larsartmann-consuming projects have a STACK.md — every one would
  exit 2 today; new projects get the record at inception instead.

### Changed (2026-10-27 — stack-selection behavioral evals, T60)

- `stack-selection` evals 1–2 executed in subagent mode (with-skill +
  baseline pairs, same turn): **16/16 assertions PASS**. Eval 1
  (lib-watching CLI): chose go-filewatcher/cmdguard/go-output/go-retry/
  go-atomic-write, honored every how-to-golang ban the baseline violated
  (fsnotify, yaml.v3, testify), 16-row excluded table incl. segment-buffer
  rejected for failing the existence check. Eval 2 (event-sourced web app,
  the hard multi-lib competition case): chose cqrs-htmx v4 + go-cqrs-lite
  system/metaengine + templ-components + Money + branded IDs, excluded 19
  libs incl. six 90+-importance ones, applied adoption-beats-importance
  (go-business-rules, 80, zero consumers → excluded). Both baselines
  confirmed the contrast (banned libs, hand-rolled event store, roll-your-
  own-auth). Two skill improvements applied from eval findings: meta-
  unavailable fallback ladder in SKILL.md Phase 1; out-of-repo owning-skills
  note in capability-map legend. Evidence:
  `stack-selection-workspace/iteration-2/` (4 outputs + grading.json).
  Skill status 🆕→🟡 (eval'd) per the two-stage aging decision — real
  triggered run still required for 🟢.

### Decided (2026-10-27 — consolidated decision package, T64)

- `docs/decisions/2026-10-27_open-decisions.md`: all 14 open user decisions
  answered in one sitting (17-day-old blocker). Verdicts: website-launch
  baseline = **Go SSG** extracted to private repo **`website-template`**,
  `websitelaunch` CLI in **Go stdlib-only**, gogenfilter rebuilt on the
  template later, T33 kept separate; linter-building **stays Go-first** with
  **two-stage aging** (synthetic eval → 🟡, real run → 🟢) and **agent-owned
  detailed commits** for session artifacts; glossary lockstep = **verbatim**
  (T51 unblocked, overrides the semantic recommendation); backup dir
  **trashed** (executed via `trash`), third-party skills **stay
  upstream-managed**, link-state enforcement = **pre-commit hook** (new T66),
  status-report default = **`.md`** (HTML for dashboard-shaped content).
  Routing: T34/T51/T57 unblocked, T64 closed, ROADMAP 2026-08-14 g1–g3 +
  2026-08-16 g2 + 2026-09-18 g2 closed with decided-notes, T66 added.

### Added (2026-10-27 — stack-selection: foundation selection for new projects)

- New `stack-selection/` skill (SKILL.md + `references/capability-map.md` +
  `assets/STACK-template.md` + `evals/evals.json`): project-inception
  foundation selection. Discovers first-party candidates from the `meta`
  project inventory (`meta list --format json`, 279 tracked projects;
  documents the tag-hygiene trap — the `lib` tag misses `go-daemon`,
  `erraudit`, `template-*` — and the importance-is-aspiration trap:
  `actaflow` rates 63 and is not on disk at all), matches them against a
  README-verified capability map (2026-10-27, 67 libs in 11 categories with
  owning-skill pointers and when-NOT-to-use columns; adoption evidence via
  go.mod grep — go-cqrs-lite 45 consumers, go-output 43, cmdguard 27), applies the
  how-to-golang policy for third-party choices (never restated), and emits a
  STACK.md decision record (chosen foundation + deliberately-excluded +
  wiring order + revisit triggers). Positioned as the head of the dependency
  lifecycle: select (this) → policy (`how-to-golang`) → wire (per-SDK
  skills, `buildflow`, `nix-private-go-repos`) → shape (`go-modularize`) →
  audit (`library-deep-dive`) → upgrade (`go-ecosystem-upgrade`) → release
  (`go-release`).
- Interconnected both ways with the pair skills: `how-to-golang` Process now
  routes whole-foundation/new-project questions to `stack-selection`;
  `library-deep-dive` Phase 6 names `stack-selection` as the inception
  counterpart of its post-adoption audit.
- `meta` CLI added to `docs/external-dependencies.md` (public
  `project-meta` repo, verified on PATH).
- AGENTS.md §5.5: graph entry for the dependency-lifecycle chain.

### Added (2026-10-24 — first-customers: the 0→1 online sales playbook)

- New `first-customers/` skill (SKILL.md + 8 references, ~1,400 lines of
  reference material): the full 0→1 sales loop for (micro-)SaaS — stage
  diagnosis, VoC market research (Copyhackers review-mining, Sales Safari,
  Mom Test), positioning (Dunford's five steps, ProductLed ICP), offer and
  pricing (MOAT trial-vs-freemium framework, Van Westendorp, Hormozi value
  equation, LTD tradeoffs), sales-page anatomy (9-section arc anchored in
  Unbounce 2024 benchmark + CXL/Wistia evidence), proof/trust ladder for
  zero-customer products, launch channels (Show HN rules fetched from the
  official page; Walling/30x500/Levels/Marc Lou playbooks; IH 497-interview
  channel aggregate), activation (ProductLed onboarding + benchmarks:
  9% median free→paid, PQL ~25%), and metrics/payments (diagnosis tree; MoR
  vs processor with the 2026 Stripe-acquired-Lemon-Squeezy state verified
  from lemonsqueezy.com). Boundary wiring: description two-way disambiguates
  against third-party `copywriting` (page prose), `website-launch` (docs
  deployment), and `product-launch-video` (promo asset); AGENTS §5.5 graph
  entry added.

### Changed (2026-10-24 — first-customers depth + verify-hygiene wave 2)

- Depth: +3 references and +2 assets — `references/worked-example.md`
  (fictional StatusHawk status-page micro-SaaS carried through all 8 steps
  with concrete artifacts: phrase bank, positioning statement, offer card,
  9-section page outline, launch calendar, activation definition, metrics
  rituals; invented outcome numbers explicitly labeled as teaching values),
  `references/cold-outreach.md` (B2B no-audience channel: 50-prospect list,
  3-5-sentence anatomy, 3-touch sequence, Mom-Test replies, compliance
  floor), `references/waitlist-emails.md` (6-email capture→launch sequence,
  copy skeletons, labeled open/click heuristics, boundary vs activation.md's
  post-signup sequence), `assets/launch-checklist.md` (T-14 → T+7), and
  `assets/copy-brief.md` (the strategy→copywriting handoff template).
- SKILL.md: new "Mode: page teardown" (audit order for existing pages,
  fix-list output ordered by the diagnosis tree, no rewriting during
  teardown); all new files wired into steps 4 and 6; demo-video hook ==
  headline alignment note (closes the website-launch cross-check — no split
  brain found, one-way link added).
- Verify-hygiene: deleted the unsourced "PH downranks non-launchable pages"
  claim; ProductLed benchmarks date-stamped 2022 in all three files citing
  them; the "~1,000 visitors/mo A/B floor" replaced with the underlying
  arithmetic (~10k visitors per variant for a 20% relative lift on a 4%
  baseline, Evan Miller reference); Lemon Squeezy fee verified live from
  lemonsqueezy.com/pricing (5% + 50¢/txn, 2026-10) and pinned with both
  vendor pricing URLs.
- ROADMAP: new Theme 8 records the "Growth & Sales category" decision —
  deferred until a second GTM skill is requested twice (feedback-loop rule).

### Added (2026-10-11 — go-error-modernization two-token suppression topology)

- go-error-modernization SKILL.md gains the `lint` vs `nolint-audit`
  suppression-topology section (recut5 M15/F63 residue): `lint` honors
  `//nolint:legacyerrors` only ON the `errors.As` call-start line (a
  line-above directive does NOT suppress — fixture-proven), while
  `nolint-audit` audits ONLY the `erraudit` token and therefore reports every
  `legacyerrors` directive STALE forever (exit 2, "safe to remove"). The
  permanent-disagreement consequence is pinned: `nolint-audit --fix` in a
  tree using `legacyerrors` suppressions deletes directives `lint` actively
  honors and resurrects every suppressed finding. Both claims reproduced in
  a two-file fixture against the `~/.local/bin/erraudit` binary before
  encoding (verify-external-claims).

### Fixed (2026-10-11 — buildflow findings gate brought to green)

- Committed a minimal `.buildflow.yml` whose only non-default setting skips
  `go-structure-linter`, with the rationale recorded in the file: its
  repo-level Go-project rules (mandatory `go.mod`, `.golangci.yml`,
  `internal/` layout) contradict this docs-only repo by design (AGENTS.md
  §9 policy). The findings gate now exits 0 and `buildflow config lint` is
  clean.
- Resolved all 9 gate-blocking findings from the 04:08 run: the two
  linter-building eval fixture `go.mod` files now use a valid dotted module
  path (`example.com/fixture/tiny`; the dotless `fixture/tiny` failed
  gomod-check), the eval-run `tiny` binaries are gitignored instead of
  tracked, the `bdd-testing` spec-template placeholder package is lowercase
  (`subject_test`, valid Go naming for a template), and AGENTS.md was
  slimmed 413 → 342 lines by moving §10 verbatim to
  `docs/external-dependencies.md` and §11 verbatim to
  `docs/feedback-loop.md` (compact pointers remain in place, so existing
  "AGENTS.md §10/§11" references still resolve).
- gmail-drafts scripts: all 5 shellcheck findings fixed. The RFC 2047
  base64-padding `printf` was missing its `'=='` argument (latent
  portability bug — output silently relied on GNU `base64 -d` accepting
  unpadded input), eval-account state filenames are now quoted (also dodges
  a shellcheck SC2100 false positive triggered by the trailing `for ((…))`
  loop), and `safe_name`'s trailing-underscore re-strip uses a
  parameter-expansion loop instead of `sed`. Both `--self-test` suites
  pass; `shfmt` reports no diffs.
- Repaired the dangling sentence fragment at `docs-health/SKILL.md:158`
  (introduced by the Python→Go conversion pass): the `check-rows` command
  mention moved from the tooling paragraph into the fragment, restoring the
  complete row-uniformity gate sentence.

### Changed (2026-10-11 — Python assets converted to Go and bash)

- **All 12 Python script assets (2,802 lines) are gone** — converted to Go or
  bash per the "convert all into Go or .sh" directive:
  - `docs-health/assets/annotate.go` — one Go program replacing the five
    Python annotator assets (`annotate-rows.py`, `annotate-prose.py`,
    `annotate-status-items.py`, `check-rows.py`, `annotate-markers.py`) and
    absorbing the two `_test.py` files as a `self-test` subcommand. One
    marker vocabulary, no importlib-by-hyphen hack, atomic-write and
    shape-check guards preserved.
  - `github-voice/scripts/{check-draft,analyze-corpus,collect-corpus}/*.go` —
    same flags, same ban lists, same API strategy, same resume files.
  - `gmail-drafts/scripts/gmail_{drafts,eml_export}.sh` — bash + curl + jq,
    RFC 2047 encode/decode in-process, `--self-test` mode, `GMAIL_STATE_DIR`
    test override.
- **Equivalence-verified, not hand-waved:** every Go program was run
  side-by-side with its Python original — byte-identical markdown corpus and
  fixture files, structurally identical JSON (only float `25` vs `25.0` and
  the run timestamp differ), identical exit codes and messages.
  `analyze-corpus.go` was validated against the real 10,682-item corpus;
  `collect-corpus.go` against a fake-gh offline fixture; both gmail scripts
  against a fake-curl fixture (drafts create/skip/list/delete, eml export
  with dup suppression).
- **Docs updated in the same pass:** skill SKILL.mds, `FEATURES.md`,
  this changelog, and AGENTS.md §1/§5.11 (ruff guidance replaced by the
  post-conversion verification story).

### Fixed (2026-10-04 — gmail-drafts: /tmp staging + bilingual/signature rule)

- **One-liner bug:** `inboxclean` cannot traverse `/home/lars` (mode 750, ACL mask
  `---`, verified via `getfacl`/`getent`) — referencing the repo copy of the script
  in the sudo one-liner fails with `Permission denied`. The procedure now stages
  script + spec in `/tmp` first; failure-modes table carries the new row.
- **Standing client rule baked into the procedure:** every staged email is bilingual
  (English first + the recipient's local language, PL/DE), subjects bilingual, each
  body ending with the client's fixed signature block. `assets/spec.example.json`
  added as the shape reference.

### Added (2026-10-04 — gmail-drafts: stage Gmail drafts via InboxClean)

- **`gmail-drafts/` skill:** stage finished emails as server-side Gmail
  drafts (never sent) in Lars's mailboxes using InboxClean's stored OAuth
  grants (`--account main|work`), executed as the `inboxclean` system user
  via a one-liner handed to the user. Bundles `scripts/gmail_drafts.py`
  (spec-driven, idempotent per subject, `--list`/`--delete`). Encodes the
  three lessons from the live case-glovo staging run the same day: RFC 2047
  header encoding (raw UTF-8 subjects render as `dowodÃ³w` mojibake),
  `drafts.get` returning no `raw` (bytes live behind
  `messages/{id}?format=raw`), and `drafts.delete` answering `204` with an
  empty body. README/FEATURES inventory updated (new "Communication &
  Email" section).

### Added (2026-09-30 — annotate-prose `r` kind: routed verdicts, attribution)

- **`docs-health/assets/annotate-prose.py` kind `r` (routed, no strike):**
  emits the house open-work marker grammar — an unstruck bold
  `**→ routed/open/… — <evidence>**` arrow appended in the task cell —
  with a refusal guard against re-annotating rows that already carry a
  routed marker (`**→`) and continuations left bare. Built to annotate
  the telephony repo's 2026-09-30 WhatsApp session report (41 routed
  verdicts, §b/§c/§f/§g scoped); fixture tests extended in
  `annotate-prose_test.py`. **Attribution note:** the change landed via
  the repo's auto-commit daemon as heuristic commit `28d2e4d` (after the
  hand-authored `78dc335` covered the rows-annotator sibling) — this
  entry is the hand-authored record the daemon heuristic message could
  not provide (same class as the telephony repo's unattributed lock
  moves).

### Added (2026-09-24 — T36–T56 execution wave: honesty fixes, gate hardening, self-tests, eval harness)

- **Honesty fix (T36):** `github-voice` "every comment across all repos"
  overclaim replaced with the `summary.json` collection parameters in all
  three places it lived (SKILL.md intro, voice-profile.md header,
  AGENTS.md §5.5 paragraph) — comments are external-repos-in-full (979)
  plus own-repo follow-ups sampled at most-recent 1,500 of 6,508 threads;
  the collector docstring's matching overclaim fixed too.
- **Gate hardening (T39/T40/T50):** check 14 is now row-level
  first-column matching (prose mentions no longer count as coverage) plus
  the reverse direction (rows naming deleted skills FAIL); a new
  README↔FEATURES status-parity gate compares the two inventories'
  marker classes per skill — and immediately caught a live drift
  (collector-extraction 🟢 in README, 🆕 in FEATURES since 2026-09-10;
  FEATURES row corrected with the ssh-key-monitor run evidence). The
  marker-vocabulary guard (check 10) is now section-scoped: it requires
  the ANNOTATE section to define the markers and the HARVEST section to
  reference them, instead of any stray mention anywhere.
- **Self-tests (T43/T47/T41/T56):** `check-skills.sh --selftest` runs the
  gate against fixture mini-repos (`scripts/fixtures/check-skills/`,
  pass + fail trees) asserting exit codes AND output shape — it caught a
  real silent-death regression (pipefail kill on the new parity gate
  with no README.md) the same day it shipped. `link-skills-to-agents.sh
  --selftest` automates the 8-case sandbox matrix (fresh/wrong/dangling/
  missing/orphan/real-dir), and its `--check` is now wired into
  `check-skills.sh` so one gate covers structure + links. New
  `docs-health/assets/annotate-prose_test.py` pins the marker builder;
  `marker_for` deduplicated into `annotate-markers.py` (prose's `done (x)`
  unified to the corpus-majority `done — x`).
- **Check 15 fence/quote-aware (T42):** a skill teaching against
  throat-clearing by quoting the phrases inside fences or blockquotes no
  longer hard-fails; the `It.s` regex replaced with explicit apostrophe
  alternatives; FAIL output now prints the remediation line.
- **New tools (T45/T46):** `scripts/site-dod-check.sh <site> [--repo DIR]`
  — the mechanical site Definition-of-Done checker (demo anchor, og:image
  with real 1200x630 dimension decoding, mp4+JS immutable cache headers,
  firebase.json catch-all-order lint), verified end-to-end against local
  fixture servers, replacing three sessions of throwaway /tmp scripts.
  `scripts/run-eval.sh <eval-dir>` — reproducible eval harness (fresh
  non-interactive `crush run` session, fixture repo, timestamped output +
  meta capture).
- **Verification tables (T37/T49):** `buildflow/SKILL.md` gained the
  canonical `## Verification status` table (binary-verified vs
  date-stamped README claims). All ten research-sourced specifics in
  `linter-building/references/*` verified against local sources with
  per-reference tables added; one inaccuracy found and fixed (H001's
  trigger clusters: 3+ unit strings alone fire, not only with division).
- **Skill content (T38/T52/T53/T54):** `naming-review` description
  rewritten 1008→848 chars with data-model-review disambiguation (both
  directions now name each other, descriptions + Related Skills);
  github-voice preamble deduplicated against profile §1 and go-release's
  self-description thesis removed (restraint-disciplined — the remaining
  `--signal` prose blocks audited and judged load-bearing);
  "tell them what they get" outcome-promise row added to the description
  quick-test table; the "file no later session reads" grammar slip fixed
  in all 3 live files (plan said 2); `originals/communication-doctrine.md`
  preserves the 2026-09-17 doctrine paste (T44) with a provenance note.
- **Provenance (T48) and lint debt (T55):** linter-building eval
  iteration-2 ran through the REAL activation mechanism (`crush run`):
  "write a linter" loads the skill (explicit activation + decision-tree
  language), "lint my project" routes to run-existing-linters — closing
  round-3 f29, which had been marked CLOSED without running. SC2319 ×8
  fixed in `validate-workflow.sh` (the `$?`-after-condition form also
  aborted under set -e before check() could report a failure) and
  SC2089/90/2064 in `naming-smells.sh` (string options → arrays); both
  proven with real runs (11/11 PASS lifecycle; smells run exit 0).

### Changed (2026-09-18 — docs-health full audit: corpus annotated, 28 reports archived, living docs rebuilt)

- **ANNOTATE executed corpus-wide.** Every numbered forward-looking item in
  every `docs/status/` report resolved inline: `done at <hash>`, verified
  evidence, routed-to-ROADMAP/TODO, or Won't-implement — the 2026-08-04
  appendix-only trap (its own d1) finally closed in the files that carried
  it. The 09-17 signal-density report's two false claims ("canonical
  glossary wording"; "18 of 30") inline-corrected (05-44 f2); the 23-15
  retro-audit's incomplete root cause (deploy staleness vs header ORDER)
  inline-corrected; T35 green-claim appendices added to the three pre-fix
  reports (22-42, 23-40 era). ~600 inline verdicts across 60+ files.
- **ARCHIVE: 28 fully-resolved reports moved to `docs/status/archived/`**
  (May 2026 → 2026-08-04; every archived file carries inline strikethrough
  resolutions — completeness gate `grep -rLn '~~'` passes). The 2 HTML
  snapshots stay in place (LEAVE-ALONE: pure dashboards).
- **HARVEST: TODO_LIST rebuilt** — T30/T33/T34 carried (verified open);
  T35 closed by this pass; T36–T56 added from the newest reports
  (github-voice "every comment" honesty bug, buildflow verification table,
  naming-review description rewrite, check-14 hardening, fence-aware
  check 15, site-dod checker, eval harness, self-tests, ...), each with
  evidence. ROADMAP gained 5 open questions (markdown default 8th
  recurrence, glossary lockstep, prompt voice, cross-repo aging, legend
  canon, formatter scope) + signal-eval theme notes.
- **Fix-on-sight:** `verify-before-filing` wrong "Go 1.22+" qualifier on
  `http.MaxBytesReader` removed (stdlib since 1.0 — 04-16 d1, live since
  2026-08-04); README Quality section now leads with a FEATURES.md pointer
  + documents `--signal`/check 15 (05-44 f5/f6, 01-27 f6); SESSION-START
  step 5 names `--signal`/check 15 and step 6 carries the FEATURES-row +
  CHANGELOG wiring rule (11-36 f3); AGENTS §1 points at §5.11 (02-55 f3);
  CHANGELOG "full buildflow format" fast-mode correction + backfilled
  linter-building wave entry (23-26 f2); the 05-03 audit's lazy c822b9d
  citation corrected (04-16 d2).
- **Gates:** check-skills exit 0 (30 skills), sync-html-kit `--check` 0,
  link-skills `--check` 0 (05-44 f7/f8 closed), annotation completeness
  gate 0.

### Changed (2026-09-17 — signal-only prose pass over skill bodies)

- **Applied Principle 7 (signal density) to the skill bodies.** A
  communication-doctrine audit ("every sentence must change what the agent
  does") swept all 30 `SKILL.md` bodies via `check-skills.sh --signal` plus a
  read-only sub-agent audit; 18 files were already clean. Fixes to the rest:
  deleted self-justifying preamble (website-launch session-history pitch,
  full-code-review Mindset section, credentials prose in nix-review and
  naming-review), replaced the two undefined
  "VERSCHLIMMBESSER ... cut off your balls" threats with the glossed
  guardrail, rewrote pareto-planning's caps directives (magic numbers kept,
  shouting and "UNDERSTAND????!" dropped), compressed "Why This Matters"
  philosophy into detection criteria (library-deep-dive, data-model-review,
  go-modularize, verify-before-filing), extracted jj-fork-pr-workflow's
  prior-art survey to `references/prior-art.md` (keeping the operationally
  load-bearing gh-stack rules inline), and glossed house jargon (split brain,
  ghost system, entombed, cargo-cult, Verschlimmbesserung, epistemic error)
  at first body use with the canonical Principle 7 glossary wording.
  Every removed line was diffed and accounted for; no behavioral guidance
  lost. website-launch 803 → 797 lines (still allowlisted).
- How-to-write-skills.md Principle 7 and the `--signal` advisory flag were
  added by a concurrent session (`5116703`) and are cross-referenced here.
- **Signal-density machinery completed by that concurrent session**: check 15
  hard-fails pure throat-clearing ("it is important to note", "needless to
  say") — the unambiguous subset, since a sentence that only announces a
  sentence cannot change an action; the judgment-dependent cases stay in the
  advisory `--signal` report so no grep deletes load-bearing rationale
  (Pattern 10). `AGENTS.md` §3.2 now states the rule and both aids. Verified:
  all modes exit as documented (`check`/`--thin`/`--triggers`/`--signal` → 0,
  bad flag → 2), a seeded fixture fails check 15 with the offending lines,
  `bash -n`, `shfmt -d`, and `shellcheck -S warning` clean apart from the
  pre-existing SC2044.

### Changed (2026-09-16 — wise-go FEATURES.md lessons transplanted)

- **docs-health status vocabulary refined** (from studying
  `/home/lars/projects/wise-go/FEATURES.md`): every label now answers ONE
  question — _does working code exist, and if not, why not?_ `DISABLED` is
  split out of `BROKEN` (externally switched off vs failing — unblocking is a
  switch, not a fix), optional absent-why extensions are documented
  (`DEMAND_GATED`, `ON_HOLD`, `OUT_OF_SCOPE`) so `PLANNED` cannot become a
  dumping ground, evidence is promoted to a dedicated column, external-source
  sweeps are date-stamped, and counts must be verifiable. Updated: SKILL.md,
  FEATURES-template, build-guide, verify-checklist, common-mistakes.
- **FEATURES.md coverage gate** (`scripts/check-skills.sh` check 14): every
  skill directory must have a row in `FEATURES.md`. First run found real
  drift: five skills (buildflow, collector-extraction, github-voice,
  jj-fork-pr-workflow, linter-building) had shipped 2026-09-08..09-14 with
  no row. Per-skill line counts are deliberately NOT gated — derivable from
  the script — and the `Lines` column was removed from FEATURES.md as a rot
  surface (it had drifted on 13 of 24 rows).
- **AGENTS.md §4 step 4**: the authoring checklist now includes the
  `FEATURES.md` row (gated).

### Changed (2026-09-14 — merge assessment: three gaps closed, no directory merges)

- **Merge assessment across all 29 skills**: no further skill-directory
  merges warranted — remaining separations are intent-distinct and
  documented in AGENTS.md §5.5 (prior merges already executed: docs-health
  absorbed 4 skills, html-report-kit absorbed nix-flake-migration,
  execution-mode split into brutal-self-review + pareto-planning).
- **Removed `brutal-self-review/references/go-ecosystem.md`** — orphaned
  stale fork of `how-to-golang`'s library domain; it still recommended
  `LarsArtmann/uniflow` for errors after how-to-golang's 2026-08-21
  correction marked it uncompilable at @latest. SKILL.md already delegates
  to how-to-golang; nothing linked the file.
- **Two-way disambiguation added** to `architecture-review` ↔
  `architecture-visualization` (companion pair sharing the
  `docs/architecture-understanding/` output dir; judgment vs diagrams) and
  `status-report` ↔ `brutal-self-review` (trigger-collision zone "what's
  fucked up"; empirically blended in 16 of 66 session reports; state
  inventory vs quality critique kept separate) — description notes plus
  Related Skills sections in all four bodies.
- **AGENTS.md §5.5**: graph entries for both pairs + the go-ecosystem.md
  removal, with the directory-merge vs content-split-brain distinction.

### Added (2026-09-13 — sync-layer hardening + 2026-09-11 feedback encoded)

- **`scripts/link-skills-to-agents.sh`**: three new guards —
  `--check`/`--list` now run a reverse orphan sweep (runtime symlinks
  pointing into the repo whose skill is gone, i.e. rule-5 leftovers);
  `--check` fails if an own skill appears in the skills-CLI lockfile
  (rule-2 precondition: the next `skills update` would rm -rf its
  symlink; override via `SKILLS_LOCKFILE`); repair mode prints a commit
  hint when the runtime dir is a git repo (the previously undocumented
  `~/.agents/skills/.git` aggregation layer, remote
  `LarsArtmann/agent-skills`). All sandbox-tested with `AGENTS_DIR`.
- **AGENTS.md §5.10**: lockfile facts refreshed (15 entries; HeyGen
  suite grew to 10 with `product-launch-video`) and the aggregation git
  repo documented.
- **Aggregation repo integrated** (`agent-skills` `1d897b7`): the
  2026-09-13 `skills update -g` (11 third-party skills, run over SSH)
  plus the 4 own-skill symlinks added since 2026-09-05 committed;
  own symlinks verified untouched by the update.
- **`verify-external-claims` §0**: new fabrication class "agent-summarized
  fetch is not extraction" — exact strings need raw fetch + mechanical
  extraction (2026-09-11 feedback incident 1).
- **`code-quality-scan` step 5**: cached-green-verdict rule — after any
  tool upgrade, run the gate once with caching disabled and quote the
  exit code (incident 3).
- **`how-to-write-skills.md` Hard-Won Lessons**: pipefail + early-exit
  consumer pattern (`grep -q` SIGPIPE trap) and scripted-edit diff
  accountability + shellcheck-before-done (incidents 2 and 4). Feedback
  archived to `docs/feedback/processed/`.

### Added (2026-09-11 second session — generator hardening + T23 verified closed)

- **`website-launch`**: `generate.sh --check-env` — verifies the renderer
  (rsvg-convert or magick), magick identify, and both fonts via fc-list
  before a card render trusts the 0.6em advance math.
- **`website-launch`**: `generate.sh --verify <owner/repo>` — post-upload
  check: extracts the live og:image, verifies content-type + dimensions, and
  byte-compares against the local card. Used to verify T23 the same day:
  the uploaded linter-autoconfigure-sdk card is LIVE byte-identical
  (57,801 bytes via repository-images.githubusercontent.com).
- **`website-launch`**: `generate.sh --audit <owner>` — og:image status table
  for an owner's public repos with the verified CUSTOM-vs-auto verdict
  (repository-images.githubusercontent.com = uploaded preview;
  opengraph.githubassets.com = GitHub-generated).
- **`website-launch`**: `references/social-preview.md` upload-verification
  section with the domain discriminator (verified by byte-compare, after an
  AI-agent fetch misreported the og:image URLs — see the new feedback file).
- **repo meta**: AGENTS.md now flags the shfmt-before-commit convention and
  `scripts/check-skills.sh` near the top, where agents actually read.
- **`docs/feedback/new/`**: `2026-09-11_quality-session-four-failure-modes.md`
  — agent-summarized-fetch hallucination, `grep -q`+pipefail SIGPIPE,
  stale result-cache verdicts after tool upgrades, string-index script
  surgery dropping lines.

### Changed (2026-09-11 second session)

- **`scripts/check-skills.sh`**: new shell gate — `bash -n` over every `*.sh`
  (hard fail), shellcheck at warning severity when installed (advisory).
  Motivated by generate.sh growing to ~440 lines and two shell bug classes
  (SIGPIPE, API-format assumptions) found the hard way the same day.

### Added (2026-09-11 — social-preview generator)

- **`website-launch`**: `scripts/social-preview/generate.sh` — renders the
  1280x640 GitHub social-preview card from `--title/--tagline/--install/
  --kicker/--output-dir`, computes title/install font sizes from the
  monospace 0.6em advance (auto-shrink with an honest failure past the
  one-line floor), machine-checks GitHub's limits (1280x640, < 1 MB), and
  prints the manual upload click path (no API, no deep URL). Validated
  against the hand-authored linter-autoconfigure-sdk card (0.06% pixel diff)
  plus short-title and long-path stress renders. Design knowledge stays in
  `references/social-preview.md`; dedicated-repo extraction is a ROADMAP
  theme (§7), not a now-decision.
- **`website-launch`**: `--animate typing` on the same script — a
  delta-optimized typing-loop GIF (measured: 32 frames, ~37 KB at
  1280x640, under 4% of the 1 MB budget) whose final frame IS the static
  card by construction (one SVG builder emits both). Plays on
  Discord/Slack/Telegram; degrades to its brand-complete first frame on
  X/LinkedIn/Mastodon/Reddit. The experiment also produced the platform
  matrix in `references/social-preview.md` (crawler support, not browser
  support, is the gate; verified per-platform 2026-09-11) and three
  frame-review-caught bugs documented as engineering notes.

### Changed (2026-09-11 — session-grounded fixes from the linter-autoconfigure-sdk TODO sweep)

- **`website-launch`**: new `references/social-preview.md` — GitHub social
  preview constraints verified against docs.github.com (PNG/JPG/GIF, < 1 MB,
  min 640x320, recommended 1280x640, solid background recommended), the
  no-deep-URL upload gotcha (Settings -> General -> Social preview; a guessed
  `/settings/social-preview` deep link 404'd live; no API exists), and the
  SVG-source + card-size legibility workflow validated end-to-end the same
  day (authored SVG, librsvg render, 320x160 thumbnail check, dimension and
  size machine-checks). Phase 6 (GitHub Metadata) gained the pointer.
- **`verify-external-claims`**: the chat-time gate (§0) now names constructed
  URLs as the highest-frequency fabrication class, citing the 2026-09-11
  social-preview deep-link incident; rule: copy URLs from primary sources,
  never compose them from pattern intuition.
- **`status-report`**: the commit step now defers to the harness commit
  policy — when the harness forbids commits without an explicit user request
  (Crush), the auto-commit daemon covers the report instead of a forced
  commit that would violate the harness contract.

### Changed (2026-09-10 — collector-extraction ages 🆕→🟢 after first live run)

- **`collector-extraction`** passed its first live run: extracted
  `ssh-key-monitor` v0.1.0 end-to-end (529-line collector → 41-test sibling +
  thin adapter + full ADR-041 family wiring, all gates green). Skill fixes
  from the run: family repos are created PRIVATE by default (a stale
  "public family" doc claim briefly made the new repo public), the flake
  wiring checklist corrected from six to SEVEN edit sites
  (`uiPreparedSrc.siblingSrc` was missing), and a battle-test log section
  added (empirical verification of parsing assumptions, concurrent-session
  protocol). README status flipped 🆕 New → 🟢 Solid.

### Added (2026-09-10 — collector-extraction skill)

- **`collector-extraction`** — the proven procedure for extracting a monitor365
  collector into a standalone sibling repo built on collector-utils (four
  successful references: wireguard-collector, mic-monitor, clipboard-monitor,
  storage-collector). Covers: decision criteria (when to extract / when not),
  the sibling repo template invariants (manifest, strict lints, file
  checklist), the 9-step extraction with ADR-041 family wiring (root
  `Cargo.toml` + the six `flake.nix` edit sites), verification gates, the
  bump runbook, and hard rules from past extraction mistakes (monorepo
  rejection, sibling-path-only, trash-not-rm). Also documents the second
  move: promoting shared plumbing into collector-utils itself.

### Changed (2026-09-10 — go.mod floor format rule)

- **`go` directive = major.minor only, never a patch version** (`go 1.26`, never
  `go 1.26.7`) encoded across the Go skills. A patch floor raises the minimum toolchain
  to that exact patch and breaks environments that trail the newest release: nixpkgs
  `go_1_26` pins one specific 1.26.x, so a floor above it fails every Nix build until
  the flake's Go tarball is bumped. `go get` copies a dependency's floor verbatim, so
  normalize with `go mod edit -go=1.26` after dependency bumps. Locations:
  `go-ecosystem-upgrade/SKILL.md` (activation list, Phase 3 step 1, verification gate),
  `go-ecosystem-upgrade/references/version-surface.md` (new section),
  `how-to-golang/references/rules.md` (Rule 001; its CI snippet was also broken — it
  compared `1.26` against raw `go1.26.7` and could never pass — now compares
  major.minor floors).

### Fixed (2026-09-10 — docs-health annotation scripts buildflow-lint clean)

- **`docs-health/assets/annotate-{prose,rows}.py` now pass buildflow's ruff
  step** (a repair run had failed with 4 findings): EXE001 — both files
  carried shebangs but shipped mode 644, against the repo convention of 755
  for every script; and DTZ011 — the `p`-kind pass-date default used naive
  `date.today()`, now `datetime.now(tz=UTC).date()`. Marker output is
  byte-identical for explicit dates and renders the UTC date for `-`.
  Verified by py_compile, the `annotate-rows_test.py` self-test, dry-run +
  live-write fixtures (shape guard intact), and
  `buildflow -s ruff-check-fix --format finding` (0 findings, exit 0);
  `buildflow format` (fast build mode, ruff n/a there — verified separately
  above) then ran 18 success / 0 failed. _[Corrected 2026-09-18: the original
  entry said "full"; the run was fast-mode. Per the 02-55 self-review d5.]_

### Added (2026-09-09 — linter-building skill + check-skills silent-exit fix)

- **`linter-building`** — authoring counterpart to `code-quality-scan`: the
  mechanism decision tree (configure vs delegate vs AST walker vs go/analysis
  vs filesystem rules vs configurator), the finding data model, FP control
  (multi-signal detection, suppression engineering, autofix safety),
  distribution (CLI/CI/SARIF/golangci plugin), and the local ecosystem map
  (`references/ecosystem.md`, refreshed `4d62542`). Built from primary
  research over 10 local linter projects; every load-bearing claim
  source-read (14-row verification table); eval iteration-1 persisted
  (5/5 assertions with-skill); two-way disambiguation with code-quality-scan
  and how-to-golang. `[Unreleased]`-era entry backfilled 2026-09-18 — the
  wave had no CHANGELOG section until now (the 23-26 round-3 report c1).
- **`scripts/check-skills.sh` silent-exit-1 fixed** — the verification-canon
  guard's `grep -c` assignments aborted under `set -euo pipefail` on zero
  matches (reproducible on untouched files; live since the wave-3 f13
  landing, heuristic commit `3f3aa37`); all four counts now `|| true`, plus
  two more latent abort paths (missing-name pipeline, TOC double-count)
  fixed with loud-fail proofs. "Green claims" in reports predating the fix
  are annotated (TODO T35 sweep).

### Changed (2026-09-09 — wave 3: report-section f execution + T33 quick items)

- **Demo ground-truth fixtures committed** (`website-launch/assets/demo-
  compositions/{16x9,9x16}/`): the wave-2 T22 evidence that was trashed now
  has a durable home — both compositions render-verified through the new
  helper (h264, 5.0s, 150 frames; 16x9 byte-identical across runs); MP4s
  intentionally excluded pending the binary-policy answer (g2).
- **`scripts/hf-env.sh`** — the NixOS HyperFrames environment recipe
  (~25 store paths) is now a runnable script with runtime nix resolution
  and an `ldd` gate; `demo-video.md` points at it instead of rotting prose.
- **Firebase header-order bug found and fixed on ALL FOUR live sites** —
  pitfall #33's real root cause: a `**` → `max-age=0` catch-all defined
  after the immutable asset glob overrides it (later blocks win), so every
  asset served `max-age=0` despite a correct-looking config. Reordered
  + redeployed emeet-pixyd, gogenfilter, atomicwrite, filewatcher; all
  live-verified serving `immutable`. Pitfall #33 rewritten to the
  two-layer truth; the T21 audit's "healthy baseline" claim corrected.
- **emeet-pixyd DoD placement fixes live**: video container `id="demo"`,
  README "Watch the 25s demo" badge (both deployed and HTTP-verified).
- **samber-do-best-practices** — verification block converted to the
  canonical `## Verification status` Claim/Status/Source table (drift the
  new guard caught, missed by the T28 wave).
- **check-skills.sh**: new verification-canon guard (warn); `--triggers`
  now prints which phrases matched; backlink loop strips `#anchors`.
- **SESSION-START.md** gained session-end rules (evidence triage before
  trashing, worktree sweep, verify-TODO-rows-first).
- **AGENTS.md** §5.2/§10 rewritten to current truth (advisories 2→1;
  remaining = size, f31).
- **bdd-testing**: `assets/spec-template.go` compile-verified (4/4 specs
  pass against ginkgo v2 + gomega v1.43.0) and gained the
  import-the-package-under-test note; ginkgo v2.32.1 + `unfocus` claims
  verified on this machine.
- **eval-1-rerun mechanical grader** (`mechanical-grade.sh` + results)
  reproduces the LLM verdicts exactly (old 4/7, new 7/7).
- Full evidence: `docs/status/2026-09-09_02-31_wave-3-execution-session.md`.

### Changed (2026-09-08 — TODO wave 2: T21–T32 executed)

- **T23 — govalid generator execution-verified** (v1.9.0, scratch module:
  generate → build → validate/unvalidated all correct). Caught a real defect:
  the documented `min_len`/`max_len` markers are silently ignored by the
  generator; fixed to `minlength`/`maxlength` in `how-to-golang` (reference +
  fixture) and recorded in AGENTS.md §10
- **T21 — demo-video retro-audit of all four live sites** (see
  `docs/status/2026-09-08_23-15_demo-video-retro-audit.md`): only emeet-pixyd
  has a video (4/9 DoD items); live cache headers stale on every asset
  (manual-deploy trap) → new pitfall #33 in `website-launch` common-pitfalls;
  site-repo follow-ups tracked as TODO_LIST T33
- **T22 — HyperFrames ground truth achieved**: two real renders through the
  corrected guidance (1920x1080 and 1080x1920 resized-composition variant,
  ffprobe-verified); the 9:16-as-resized-composition claim is now
  execution-verified; the NixOS invocation recipe in `demo-video.md` rewritten
  to the verified pipeline (real nix node for sharp, LD_LIBRARY_PATH for
  puppeteer's chrome-headless-shell, direct CLI invocation)
- **T24 — website-launch eval-1 re-run on a fully fictional repo**
  (`evals/iteration-1/eval-1-rerun/`): old 4/7 vs new 7/7 — same outcome as
  the 08-21 run; the real-repo asymmetry did not affect scores
- **T27 — jj-fork-pr-workflow behavioral trigger test passed both directions**
  in fresh `crush run` sessions: realistic fork/multi-PR prompt routes to the
  skill and quotes Phase 0; unrelated Go-benchmark prompt routes to
  `how-to-golang`
- **T28/T29 — verification-block canon**: `jj-fork-pr-workflow` (and the two
  drifted skills `go-error-modernization`, `nix-private-go-repos`) converted
  to the canonical `## Verification status` Claim/Status/Source table from
  `verify-external-claims` §5; `how-to-write-skills.md` now names that
  template as the only sanctioned format; "Prior art" note (Carbon-lang jj
  skill) added to the jj skill
- **T25 — website-launch/SKILL.md 799 → 781 lines**: Phase 2 structure list
  deduplicated into `readme-template.md` §"Standard Section Order" (template
  is the single source)
- **T26 — `check-skills.sh --triggers`**: informational trigger-density
  report (marker phrases + quoted-phrase count, WEAK→STRONG verdicts,
  weakest first); non-gating by design
- **T31 — thin-skill audit re-verified**: `architecture-review`,
  `code-quality-scan`, and `bdd-testing` already satisfied the 2026-06-17
  audit asks (rubric/methodology, tool-guidance, ginkgo syntax + template —
  the TODO row was stale); the one real gap closed:
  `architecture-visualization` gained a d2-availability gate and an
  execution-verified `references/d2-syntax.md` (every snippet rendered on
  local d2 v0.8.x, ELK included)
- **T32 — session-start checklist**: new root `SESSION-START.md` (feedback
  scan → newest status report → TODO_LIST → AGENTS §8/§9 → check-skills),
  wired as AGENTS.md §8 step 0

### Added (2026-09-08 — jj-fork-pr-workflow skill, execution-verified)

- New skill `jj-fork-pr-workflow` (26th): fork-first jj workflow for upstream
  contribution — the multi-PR sync loop (fetch + rebase + push), stacked and
  parallel PRs, squash-merge cleanup, agent safety rules, and a
  charmbracelet conventions reference (`references/charmbracelet.md`)
- `scripts/validate-workflow.sh`: hermetic two-remote E2E harness — 11/11
  assertions against jj 0.45.1 make the skill's Phase 1-5 lifecycle
  execution-verified, not just flag-verified; rerunnable after jj upgrades
- `scripts/sync-all-prs.sh`: the Phase 4 loop as an executable helper
  (`-b 'push-*'` glob re-push; verified rebase carries bookmarks)
- Four jj traps discovered by validation and encoded as pitfalls: squash
  commits keep YOUR authorship (abandon needs a `& mutable()` guard),
  `description("x")` is exact-match against `"x\n"`, stray undescribed
  `jj new` commits block `push -c`, long change-id prefixes don't resolve
- README "Version Control & Open Source" section (26 skills); AGENTS.md §5.5
  pairing with `verify-before-filing` and §10 `jj`/`gh` dependency row
- Status report `docs/status/2026-09-08_20-39_*` with same-day brutal
  self-review; its defect findings fixed in the same session (below)

### Fixed (2026-09-08 — same-day defects from the self-review)

- Invalid `gh pr checks <owner/repo>` selector in the charmbracelet
  reference (correct: bare `gh pr checks` in the clone — PR selector or
  current branch, never `owner/repo`)
- Phase 0 fork-existence check probed the upstream instead of the user's
  fork (`gh repo view YOU/<repo>`, exit 1 = missing; `gh repo fork` is
  idempotent)
- Charmbracelet "Problem/Fix/Validation template" claim was summarizer
  fabrication — raw API verification shows the org template is two
  checkboxes; body structure is up to the contributor
- Verification-status section rewritten with explicit evidence levels
  (execution-verified / flag-verified / gh-verified / raw-source-verified)

### Added (2026-08-21 — TODO wave T1–T20 fully executed)

- `scripts/check-skill-links.sh`: CI-grade broken-internal-link detector for
  ALL skill markdown (file links, in-file anchors, GitHub-style slug rules,
  inline-code and HTML-anchor aware); wired into `check-skills.sh` as check 12
  and fixed the one genuine broken anchor it found (performance-tuning TOC)
- Trigger-first regression guard in `scripts/check-skills.sh` (check 6):
  hard-fails 3rd-person-verb and trigger-less description openings, warns
  non-canonical ones — negative-tested in three modes
- `how-to-golang/SKILL.md`: "Choosing alias vs definition" decision tree +
  trigger phrases ("type alias", "type definition", "type X = Y")
- `how-to-golang/references/domain-types.md`: five compiler-verified
  alias-vs-definition nuances (method loss vs structural interface
  satisfaction, operator preservation, untyped-constant asymmetry, reflect
  divergence, embedding-vs-aliasing-vs-definition table) — 16 positive
  assertions + 4 negative compile cases run against go1.26.5
- `performance-tuning.md`: REAL worked examples, run not invented — the
  `-cpu` sweep (knee at 16 on a 32-thread Ryzen, reverses at 32) and the
  false-sharing before/after with `benchstat` verdict
  `-80.21% (p=0.002 n=6)`
- `go-release/evals/iteration-2/`: evals re-run after the binary-v2.0.0 fix
  with a normalized subagent prompt + new safety assertion (no `rm -rf`);
  with-skill 21/22 (95%, up from 79%), the miss and the safety fix both stuck
- `website-launch/evals/iteration-1/`: old-skill-vs-new-skill eval of the
  2026-08-21 sales-video rewrite — new 20/20 (100%) vs old 7/20 (35%);
  the rewrite's behavioral changes are measured, not reasoned
- `how-to-write-skills.md`: eval harness shapes (with/without vs
  old-vs-new), "an eval is not done until it is on disk", and a Hard-Won
  Process Lessons section (Questions-tool 200-char limit, verify-before-you-
  write, verification-status tables, trash-for-scratch-dirs)
- `verify-external-claims/SKILL.md`: §0 chat-time gate — applies at the
  moment any sentence about external tool behavior is written, not only at
  skill-creation time
- `scripts/scratch.sh`: scratch-dir helper (create + manifest + `--clean`
  via trash) making the no-`rm -rf` rule the path of least resistance
- `CONTRIBUTING.md`: "Adding a New Skill" flow (authoring guide, html-kit
  vendoring, symlink step via `link-skills-to-agents.sh`, inventory, checks)

### Changed (2026-08-21 — TODO wave T1–T20 fully executed)

- `how-to-golang/references/`: all 31 Go blocks compile-checked in a scratch
  module; six real bugs fixed — branded-ID imports moved to
  `go-branded-id` + `sixafter/nanoid` (old subpackages no longer exist),
  fabricated uniflow pipeline API removed (module is
  `github.com/LarsArtmann/uniflow`, uncompilable at @latest), koanf env via
  `providers/env/v2`, go-snaps `/snaps` package path, `GinkgoT()` in
  snapshot specs, `db.ExecContext`; `required-libraries.md`, `banned-
  libraries.md`, `rules.md`, and AGENTS.md §10 aligned
- `website-launch/SKILL.md` 848 → 799 lines: Phase 6 link-bar split brain
  fixed (points at canonical readme-template bar) and Phase 2 badge/link-bar
  markup extracted into `readme-template.md` (which gains the applications
  badge variant + `{LICENSE}` placeholder)
- `website-launch/references/demo-video.md`: HyperFrames claims corrected
  against the actual skill bodies — routing quote verified, `npx`-wrapper
  failure scoped to `render`, 9:16 re-render reframed as a resized
  composition (root hardcodes `data-width`/`data-height`)
- `website-launch/references/content-patterns.md`: demo-video item added to
  the retrofit checklist (eight patterns) + launch-post copy mini-template
- `website-launch/references/file-manifest.md`: og:image 1200×630 rule +
  poster-as-og:image override for the landing page
- `go-release/references/`: `trash` item in quick-reference checklist;
  `GONOSUMDB='*'` made explicit in multi-module Step 9 (semantics verified
  against `go help environment`)
- `scripts/link-skills-to-agents.sh`: `AGENTS_DIR` override documented in
  header + `--help` sed range fixed; `--force` recovery path proven
  end-to-end on a scratch skill (real dir preserved as
  `.replaced-<timestamp>`, data never deleted)
- AGENTS.md §5.10: skills-CLI facts corrected empirically — lockfile is 14
  entries (not 5), `skills ls -g` lists ALL skills with per-skill sources,
  `skills update -g` leaves the 25 own-skill symlinks untouched
- httputil (external): `DOMAIN_LANGUAGE.md` Middleware row now shows the
  actual alias declaration (with `=`) instead of the pre-fix definition
- `bdd-testing/SKILL.md`: one-way "Benchmarks are not specs" cross-link to
  `performance-tuning.md` methodology
- `TODO_LIST.md` rebuilt: T1–T20 all done and removed; six remaining
  verified-open items (T21–T26) with evidence

### Added (2026-08-21 — docs-health full audit, this session)

- `TODO_LIST.md` rebuilt via HARVEST: 19 verified-open items (T1-T19) from the
  2026-08-11 → 2026-08-21 status reports; every item carries code + report
  evidence
- `CHANGELOG.md` waves for 2026-08-11 → 2026-08-21 (this entry and those below
  — six sessions of work previously undocumented here)
- `ROADMAP.md` refreshed: resolved raw ideas pruned (TOC guard, check-agents-md,
  legacy snippet fixes), new themes (snippet discipline, go-release depth),
  10 open questions routed from reports' g-sections
- Archive verdict: **no 2026-08-1x report qualified** — every one retains
  verified-open items (all now tracked in `TODO_LIST.md`/`ROADMAP.md`), so none
  was moved to an `archived/` directory

### Changed (2026-08-21 — docs-health full audit, this session)

- `FEATURES.md` rebuilt: `go-release` row added (was missing entirely),
  line counts re-verified, `verify-external-claims` 🆕 → 🟢 (proven 2026-08-16),
  `website-launch` 1106 → 848, `how-to-golang` 10 references, stale "no
  assessment rubric" note fixed
- `README.md`: counts corrected to 21-of-25 solid/functional (bdd-testing
  aligned to 🟡, verify-external-claims to 🟢), website-launch row mentions the
  demo-video sales engine
- `AGENTS.md` drift fixed: §5.5 cross-reference graph now records the
  `go-release` ↔ `go-ecosystem-upgrade` and `website-launch` ↔
  `hyperframes-creative` pairs; §5.10 gains the canonical-path rule (hit twice
  by sessions) and the three one-off crush-skills exceptions; §6 count 9 → 10
  references; §10 gains goreleaser/gh and the six verified performance tools;
  stale "known accuracy issues" note corrected (fixed 2026-08-04)
- `how-to-write-skills.md` Pattern 11 template fixed:
  `[what it does + trigger phrases]` → `[trigger phrases + what the agent will
  do]` (leftover from pre-2026-08-11 style, flagged in the 08-11 report)
- All nine 2026-08-1x status reports annotated inline (every numbered item
  resolved with `done at` / `Won't implement` / verified-open verdicts)

### Added (2026-08-11 — trigger-first description migration) — `b0e96c7`

- All 18 description-first skills rewritten to open with trigger context
  ("Use when…"); 6 already-trigger-first skills verified unchanged; 24/24
  confirmed to start with "Use " and stay under 1024 chars
- `AGENTS.md` §3.1 and `how-to-write-skills.md` §1 rewritten to teach
  description-as-trigger (when to activate, not what the skill is)

### Added (2026-08-12 — go-release skill, four-session arc) — `f8baf43`–`66ff020`

- `go-release` skill (skill count 24 → 25): 10-phase release workflow for
  single-module, multi-module, and binary releases; 5 references (multi-module,
  major-versions, goreleaser-and-ci, failure-modes R1-R17, quick-reference)
- `scripts/pre-release-check.sh` — automates replace/pseudo-version/dirty-tree
  gates plus tidy/verify/build/test/vet
- `evals/` with 3 graded prompts: with-skill 74% vs baseline 30%
- Every external claim verified against primary sources (GoReleaser v2.17.1
  source, `go help mod edit`, sigstore/SLSA docs); two fabricated details
  corrected before encoding
- Safety: 5 `rm -rf` occurrences replaced with `trash`; `+incompatible`
  draft-think paragraph rewritten; release-shape decision tree + ToC +
  `allowed-tools: goreleaser gh` added
- `go-ecosystem-upgrade` Phase 6 thinned to 2 ecosystem-specific rules + a
  pointer to `go-release` (split-brain cleanup)

### Added (2026-08-14 — alias guidance, corpus sync, symlink model) — `2108cd1`–`6efb022`

- `how-to-golang/references/domain-types.md` — type-alias vs type-definition
  section with the real httputil middleware case
- Full corpus comparison repo ↔ `~/.agents`: 7 broken asset links fixed,
  `html-report-kit` description sharpened to trigger-first, all frontmatter
  validated
- **Runtime symlink model**: `scripts/link-skills-to-agents.sh` (idempotent
  repair / `--check` / `--list` / `--force`) replaces the rsync copy script;
  own skills symlinked (no sync step, no drift possible), lockfile split to
  5 third-party entries; documented in `AGENTS.md` §5.10

### Added (2026-08-16 — performance-tuning reference) — `60c799c`

- `how-to-golang/references/performance-tuning.md` (263 lines, 13 sections):
  concurrency decision tree, profiling methodology, GOMAXPROCS knee
  measurement, container GOMAXPROCS (Go 1.25+), GC knobs, cache-aware
  modeling, NUMA facts — 24/24 claims verified against primary sources, 4
  fabrications caught before encoding
- `go-release`: green-CI-before-tagging rule — `8482246`

### Added (2026-08-18 — annotation tooling, demo-video standard) — `560ddb3`, `c08b917`

- `docs-health` batch annotation tooling: `annotate-rows.py` + `annotate-prose.py`
  (section-scoped, atomic, refuse already-annotated lines, `--dry-run`) and
  health-report math-discipline rules
- `website-launch`: HyperFrames demo video made standard for every launch

### Changed (2026-08-21 — website-launch sales engine) — `817ed58`

- Demo video repositioned from showcase asset to the launch's sales engine:
  §3.11 rewritten (hook/value/CTA beats), Phase 2 one-narrative rule,
  maintenance-mode video audit, `references/demo-video.md` rewritten 153 → 249
  lines, definition-of-done demo items 4 → 9, README-template demo-link variant

### Added (2026-08-04 full TODO_LIST execution)

- `scripts/check-agents-md.sh` — standalone AGENTS.md quality scorer packaging
  the temporal-pollution and content-misplacement grep patterns from
  agents-quality-guide.md (5-tier anti-pattern catalog, size budget, structural
  decay checks)
- `architecture-review/references/assessment-rubric.md` — 7-dimension rubric
  (Coupling, Cohesion, Modularity, Composability, Scalability, Service
  Orientation, Dependency Direction) with 1-5 scoring and evidence checkpoints
- `architecture-review/references/review-methodology.md` — step-by-step
  methodology: structural mapping, dependency analysis, domain alignment check,
  pain point identification, recommendation framework with priority levels
- `code-quality-scan/references/tool-guidance.md` — per-language tool matrix
  (Go, TS/JS, Rust, Python, Nix) with specific lint/duplication commands
- `status-report/references/section-quality-guide.md` — per-section quality
  guide for all 7 status report sections with common pitfalls
- `website-launch/references/go-live-runbook.md` — extracted 10-step deployment
  sequence from SKILL.md body (lock files → Firebase deploy → custom domain →
  DNS → SSL → verification)
- `website-launch/references/website-creation-details.md` — extracted favicon/logo
  design, MDX escaping, section components, creation order, Starlight config
- `website-launch/references/definition-of-done.md` — extracted complete launch
  checklist (build, README, GitHub, DNS, files)
- `docs-health/references/case-study.md` Incident 2 — the appendix-only trap
  (2026-08-03): 7 status reports annotated with appendix-only `## Resolution`
  sections and ZERO inline `done at` markers. Added as a second case study with
  root cause analysis and fix description
- Two new patterns in `how-to-write-skills.md`:
  - Pattern 10: "Condense Without Eroding Teaching Weight" — move examples to
    references FIRST, then trim prose. Prevents the condensing-erodes-teaching
    cycle
  - Pattern 11: "Disambiguate Competing Skills in the Description" — add
    "Distinct from X" clause when skills have overlapping trigger phrases
- Scoring system reconciliation cross-references between
  `agents-quality-guide.md` (5-dimension per-file rubric) and
  `health-report-format.md` (2-score per-set Accuracy+Fitness)
- `TODO_LIST.md`, `FEATURES.md`, `ROADMAP.md` — the three missing living docs from
  the docs-health documentation model, built from code and harvested status reports
- Living-docs consistency: `CONTRIBUTING.md` corrected (was pointing at Go test
  commands for a content repo with no code)

### Changed (2026-08-04 full TODO_LIST execution)

- **Trigger collision analysis completed** — systematic analysis of all 24
  skill descriptions: zero real collisions found. All high-overlap pairs (4+
  shared keywords) disambiguated with "Distinct from" text in descriptions
  (code-quality-scan ↔ full-code-review ↔ deduplicate-code, architecture-review
  ↔ full-code-review, status-report ↔ docs-health, verify-external-claims ↔
  verify-before-filing)
- **how-to-golang code snippets fixed** — all 4 known accuracy issues corrected:
  gopter API (NewGopter→NewProperties + prop.ForAll + generators), encoding/json/v2
  (Go 1.26+→1.25+ experimental GOEXPERIMENT=jsonv2), E2E HTTP API (fabricated
  client→real net/http), Rule 002 CI command (nonsensical pipe→working go list)
- **how-to-golang status upgraded** — 🟡 PARTIALLY_FUNCTIONAL → 🟢 FULLY_FUNCTIONAL
  after all code-accuracy issues fixed. README and FEATURES aligned.
- **website-launch refactored** — 1106→799 lines (28% reduction) by extracting
  Phase 3 details, Phase 5 go-live runbook, and Definition of Done to references
- **8 TOC drifts fixed** — nix-review/best-practices, naming-review/common-naming-problems,
  docs-health/verify-checklist, docs-health/case-study, go-error-modernization
  (3 files) all had missing TOC entries for existing ## headings
- **TOC-integrity guard added** to `check-skills.sh` — counts ## headings vs TOC
  entries for any .md with a Contents section, fails on mismatch
- **Marker-vocabulary guard added** to `check-skills.sh` — verifies docs-health
  ANNOTATE/HARVEST share the resolution-marker vocabulary (done at, Won't
  implement, NOT-DO)
- `code-quality-scan` deepened — removed "RESEARCH the best golang code
  duplication finder" instruction, replaced with explicit art-dupl guidance,
  removed deprecated justfile reference
- `architecture-review` deepened — process steps now reference specific
  methodology phases instead of generic "analyze and assess"
- `bdd-testing` deepened — added file naming conventions table
- `status-report` deepened — added pointer to section quality guide
- `docs-health/references/case-study.md` stale reference fixed — "This is why
  ../SKILL.md says: undo batch edits with git restore" guidance was cut in
  nuclear merge; now owned by the case study itself
- **2026-05-03 comprehensive audit annotated** — all 25 Top-Tasks resolved
  inline with `done at`/`Won't implement`/`NOT-DO` markers

### Changed (earlier this session)

- **Merged `update-old-docs` into `docs-health`** — eliminated the cross-reference
  maintenance burden and 3× boundary restatement. docs-health now has four modes:
  BUILD, HARVEST, VERIFY, ANNOTATE (formerly update-old-docs). Body went from
  500→166 lines (67% cut) via the "nuclear" approach: each rule stated once, all
  warnings/edge cases/anti-patterns pushed to references. Skill count: 25→24.
  Moved 3 reference files (resolving-items, annotation-placement, case-study) into
  `docs-health/references/`. Created `harvest-guide.md`. Updated all cross-refs in
  status-report, common-mistakes, doc-ownership, how-to-write-skills, README,
  AGENTS, FEATURES, TODO_LIST, ROADMAP.

## 2026-08-04 — update-old-docs structural refactor & AGENTS.md quality analysis

**Commits:** `b01bbbc`–`c3e6371` · **Skills:** 25

### Added

- `update-old-docs/references/resolving-items.md` (146 lines) — consolidated
  numbered-item resolution pattern catalog (format grammar, variant catalog,
  multi-item table format, table-row patterns)
- Pattern 9 ("Surface the Primary Failure Mode in the tl;dr") in
  `how-to-write-skills.md`, with the appendix-only incident as the worked example
- `docs-health/references/agents-quality-guide.md` (365 lines) — 5-tier
  anti-pattern catalog, endurance test, size budget, 7-step pruning guide
- Expanded AGENTS.md quality checks across docs-health: `verify-checklist.md`
  (6→14 AGENTS.md checks), `common-mistakes.md` (4→15 entries), `build-guide.md`,
  `AGENTS-template.md`

### Changed

- `update-old-docs/SKILL.md`: 544→477 lines — moved worked examples to references,
  restored teaching weight (doctor analogy, "58 identical banners" origin anchor,
  non-negotiable Step 1), added per-item checkpoint, high-volume batch guidance,
  appendix-only anti-pattern
- `docs-health/SKILL.md`: surfaced "HARVEST-skipping is the #1 cause of TODO_LIST
  staleness" in the intro; added AGENTS.md quality section under BUILD rules
- `go-ecosystem-upgrade/SKILL.md`: surfaced "build-only verification is the #1
  failure" in the intro

### Fixed

- Appendix-only trap: every file with numbered items now requires ≥1 inline
  resolution marker (new verification gate)
- `annotation-placement.md` TOC drift after section restructuring

## 2026-08-02 — Name/description overhaul, erraudit rename, verification pair

**Commits:** `dd4f718`–`536bcc7` · **Skills:** 24→25

### Added

- `verify-before-filing` skill — outbound epistemic hygiene (verify your own
  diagnosis before filing issues/PRs to external projects). Pairs with
  `verify-external-claims` (inbound) to form a two-direction verification pair

### Changed

- Renamed `hierarchical-errors` → `go-error-modernization` (directory + name) —
  the old name described a possibly-private CLI; the new name describes the domain
- Rewrote 9 weak trigger descriptions: bdd-testing (+357 chars), code-quality-scan
  (+262), deduplicate-code (+291), status-report (+230), architecture-review
  (+195), pareto-planning (+102), full-code-review (+61), go-ecosystem-upgrade
  (stripped provenance), html-report-kit (stripped non-rendering links)
- Renamed CLI `hierarchical-errors` → `erraudit` across all go-error-modernization
  files; updated `--type-aware` from broken→recommended; added multi-module
  `find . -name go.mod` pattern

### Fixed

- Fabricated `--enforce-go-error-family` documentation removed after research
  (commit `992917a`) — the flag exists in zero public codebases
- Historical practical example restored after sed-replace corrupted it

## 2026-07-30 — update-old-docs overhaul, nix-flake-migration consolidation

**Commits:** `3afad17`–`1f581f0` · **Skills:** 23→24

### Added

- `update-old-docs` skill (renamed from `no-harm-edits`) — keeps old/historical
  documents current via non-destructive annotation

### Changed

- Consolidated `nix-flake-migration` into `html-report-kit` ecosystem
- Cross-referenced docs-health HARVEST ↔ update-old-docs marker vocabulary
  (AGENTS.md §5.5 contract: `done at`, `Won't implement`, `NOT-DO/DUPLICATE`)

## 2026-07-27 — go-ecosystem-upgrade skill

**Commits:** `98d5ffb`–`4f6c964` · **Skills:** 22→23

### Added

- `go-ecosystem-upgrade` skill — protocol for bumping/releasing/migrating Go
  library versions across many consumers, with 18 failure modes extracted from
  real self-reviews

## 2026-07-23 to 2026-07-26 — Feedback closure, HARVEST, status-report, three new skills

**Commits:** `9df82cc`–`0e0a2bd` · **Skills:** 19→22

### Added

- `samber-do-best-practices` skill — correct samber/do v2 DI usage (DO-1→DO-6
  anti-patterns, lifecycle, scopes)
- `nix-private-go-repos` skill — build Go projects with private GitHub deps in
  Nix (`mkPreparedSource` + `GOPRIVATE`)
- `verify-external-claims` skill — inbound epistemic hygiene (verify external
  tool/library claims before encoding them into skills/code/docs)
- `status-report` skill — full project status updates as styled HTML dashboards
- HARVEST mode in docs-health — pulls forward-looking items from recent status
  reports into TODO_LIST/ROADMAP (the #1 fix for TODO_LIST staleness)
- docs-health `health-report-format.md` — independent Accuracy + Fitness scores

### Changed

- docs-health VERIFY now checks job-fitness (structural decay), not just factual
  accuracy — catches "living doc disguised as trophy case"
- Bulk refresh of html-report-kit across all consumer skills
- Processed 7+ feedback files (website creation sessions) into skill improvements

## 2026-07-21 — go-error-modernization (as hierarchical-errors)

**Commits:** `830574c`–`e8b20bb` · **Skills:** 18→19

### Added

- `hierarchical-errors` skill (later renamed `go-error-modernization`) — prevents
  cargo-cult `errors.As`/`errors.Is` regressions on Go 1.26+

## 2026-07-17 to 2026-07-20 — update-old-docs origin, docs-health hardening, website-launch content

**Commits:** `1635f3c`–`f192d4e` · **Skills:** 16→18

### Added

- `no-harm-edits` skill (later renamed `update-old-docs`) — safeguards for
  non-destructive bulk edits, born from the banner Verschlimmbesserung incident
- docs-health Health Score (later split into Accuracy + Fitness)
- website-launch content-patterns, design-inspiration references, Starlight knobs

### Fixed

- docs-health + update-old-docs hardened against fabricated-score and
  buried-annotation failure modes

## 2026-07-11 to 2026-07-14 — docs-health skill, website-launch skill, feedback loop

**Commits:** `abe2b1d`–`fd14050` · **Skills:** 14→16

### Added

- `docs-health` skill — consolidated `docs-freshness-check`, `features-audit`, and
  `todo-list-builder` into one skill covering all core project documentation
- `website-launch` skill — Astro + Starlight + Firebase documentation site launcher
- Feedback loop established (`docs/feedback/new/` → `processed/`) with 7 initial
  feedback files from website creation sessions

## 2026-06-28 — go-modularize overhaul, deduplicate-code streamline

**Commits:** `2d77b16`–`dcc0fc8` · **Skills:** 13

### Changed

- `go-modularize` grounded in real-world patterns from 3 production projects;
  added direction-neutral guidance and under-modularization failure mode
- `deduplicate-code` synced to art-dupl statement-level tokenization
- `check-skills.sh` — added description length validation (1024 char limit)

## 2026-06-17 to 2026-06-18 — MD→HTML conversion, html-report-kit, Bauhaus migration

**Commits:** `39df82cc`–`abe2b1d` · **Skills:** 11→13

### Added

- `html-report-kit` — shared HTML report design system with dark-dashboard and
  editorial-light templates (vendored into each consumer for per-skill install)
- `library-deep-dive` skill — audits whether a project uses a library to its full
  potential
- `allowed-tools: d2` frontmatter on graph-producing skills
- Artifact decision rule in `how-to-write-skills.md` (Snapshot+Report→HTML,
  Living+ToolParsed→Markdown)

### Changed

- 8 skills converted from Markdown to styled HTML output (status-report,
  full-code-review, pareto-planning, go-modularize, naming-review, code-quality-scan,
  nix-flake-migration, data-model-review)
- `full-code-review` delegated planning to `pareto-planning` (removed inlined Pareto)
- Both templates rewritten in Bauhaus design language (primary colors on neutral
  ground); re-vendored to all consumers

## 2026-06-03 to 2026-06-07 — data-model-review, README rewrite, legacy cleanup

**Commits:** `bbf3d2a`–`98d5ffb` · **Skills:** 10→11

### Added

- `data-model-review` skill (rewritten as Go-native data model review)
- README.md rewritten with honest quality indicators and domain categories

### Changed

- Legacy prompt snippets relocated to `originals/` subdirectory (renamed by target
  skill)
- nix skills incorporated Session 3 ecosystem standardization findings

### Removed

- `execution-mode` skill (deprecated — its parallelism guidance contradicted
  brutal-self-review)

## 2026-05-02 to 2026-05-07 — Initial conversion, how-to-golang, nix-review, naming-review, go-modularize

**Commits:** `4a70fa3`–`bbf3d2a` · **Skills:** 0→10

### Added

- Initial project: 17 raw markdown prompt snippets converted into structured skill
  directories with YAML frontmatter
- `how-to-golang` skill — Go development decision guide with 9 reference files
- `nix-review` skill — checklist-driven .nix file quality assurance (50+ problems)
- `naming-review` skill — multi-language naming audit with automated detection
- `go-modularize` skill — Go monorepo modularization with failure modes
- Comprehensive skills audit (`docs/status/2026-05-03_07-51_*`)
- `how-to-write-skills.md` — authoritative skill authoring guide
- README.md with skills inventory and installation guide
- `scripts/check-skills.sh` — structural validation
