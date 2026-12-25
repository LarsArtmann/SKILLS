---
name: library-deep-dive
description: >
  Use when the user asks "are we using <library> to the max", "do we use <library> to
  its full potential", "are we fully leveraging <library>", "are we using <library>
  correctly", "what features of <library> are we missing", "deep dive into <library>",
  "library utilization audit", "library usage review", "library adoption review",
  "library capabilities audit", "library maximization", "library deep dive", or
  whether a dependency is underutilized, misused or behind on features, in any
  language. Also for a sweep: "libs sweep", "library sweep", "use my SDKs and libraries
  to the max", "docs/review/libs", "Do we use/leverage <lib> SUPERBLY", "fleet libs
  review", "which of my libraries should this project adopt". One library named by name
  gives a deep-dive HTML report; a sweep gives one Markdown report per library under
  docs/review/libs. Not this skill: library-policy is the machine scanner and policy
  gate, stack-selection owns the choice of a foundation at project start,
  code-quality-scan runs linters.
user-invocable: true
metadata:
  tags: library, dependency, utilization, adoption, audit, deep-dive, research, maximization, coverage, gap-analysis, sweep
allowed-tools: go git
---

# Library Deep Dive

Decides whether a project uses a library to its full potential, with evidence from
both sides: what the library offers and what the project calls.

## Mode and output path

Pick the mode from the request; it fixes the output path.

- **One library, named by name** ("deep dive into go-retry", "are we using GORM to the max"): deep dive through Phases 0 to 8. Output: `docs/research/<YYYY-MM-DD>_<library-name>-deep-dive.html` (Phase 5).
- **A sweep** (a sweep trigger with no library named, or `/user:library-deep-dive`): one Markdown report per library at `docs/review/libs/<slug>.md`; tier and template come from [Triage before any report](#triage-before-any-report).

Rules for every sweep report:

- Follow the header schema, the verdict words and the slug rule of [./references/report-contract.md](./references/report-contract.md) (`libs-report/v1`): the model writes the judgment keys, the script the evidence keys.
- Point `review_of` at the deeper HTML report instead of copying its content into the Markdown file.

Keep the HTML treatment for the deep dive: it is a point-in-time snapshot, read by
humans and never edited again.

## Source branch

Decide the branch once per library; it fixes where the facts of Phase 2 come from.

- **First-party library** (a checkout exists under `~/projects/<name>`; the module path starts with `github.com/larsartmann/` or `github.com/LarsArtmann/`): read the local dossier, never the web. `bash scripts/libs.sh brief` writes the dossier: the `go doc -all` output, the `README.md`, the `CHANGELOG.md` and the open issues. Until the script exists, collect the same facts in the checkout: `go doc -all .` (and `go doc -all ./<package>` per imported package), the two files, `gh issue list`.
- **Third-party library**: keep the web research path of Phase 2.
- **Context7**: run its steps (Phase 2 and [./references/research-methodology.md](./references/research-methodology.md)) only when `crush_info` lists an MCP docs server. None is configured on this host (checked 2026-12-23): use the local checkout and `go doc` for a first-party library, pkg.go.dev for a third-party Go library, `agentic_fetch` on the official docs for any other.

## Triage before any report

Run `bash scripts/libs.sh triage` in the audited project (the script lives in this
skill's directory). It prints every library of the sweep set with its tier and the
import fact, each site as `file:line`.

The sweep set: the libraries the sweep prompt names, every `meta`-tagged first-party
library with a signal and every library that `STACK.md` declares; any other tagged
library gets one line in the index and no file. The tier rule wins over the set: an
imported first-party library gets its tier A file even when no list names it.

The script assigns one of three tiers (the tier table of the contract):

| Tier | Fact                                                                                         | Report                                                           |
| ---- | -------------------------------------------------------------------------------------------- | ---------------------------------------------------------------- |
| A    | Imported: an import line of a `.go` file or a `require` line of a `go.mod` names the module. | Full report with the coverage ledger.                            |
| B    | Not imported, but a signal fires or `STACK.md` declares the library.                         | Adoption case; ends in CANDIDATE, NOT-ADOPTED or NOT-APPLICABLE. |
| C    | Not imported, no signal, not declared.                                                       | Stub with at most 40 filled lines, no verdict, no scores.        |

- **A signal** is a capability the project hand-writes while the library exports it (a hand-rolled retry loop is the signal for go-retry). [./references/adopt-when.md](./references/adopt-when.md) lists per library its concern, its `rg` signal pattern, when to adopt, when never to adopt and what covers the concern instead.
- **Never let a signal hit or a `STACK.md` entry yield a stub.** nextd serves `text/event-stream` by hand and its own go-sse report calls go-sse "the strongest adoption candidate"; a stub would have hidden that.
- **Until the script exists**, the import fact is `rg -n -i -F -e 'github.com/larsartmann/<lib>' --glob '*.go' --glob 'go.mod'` run in the project: no hit (`rg` exits 1) means not imported; `-i` because owners are spelled in either case, for example `github.com/LarsArtmann/go-daemon` in nextd. Read the hits by the scan scope of the contract: `.go` files outside `vendor/` and outside `_test.go` files, a `go.mod` at most two levels deep, and a package path belongs to the module with the longest matching path (an import of `httputil/server_timing` does not make `httputil` imported).
- **Tier C**: write the stub with `bash scripts/libs.sh stub` from [./assets/libs-report-stub.md](./assets/libs-report-stub.md): dry-run by default, `--write` creates the files inside the named project.
- **Tiers A and B**: sub-agents write these reports, tier A from [./assets/libs-report-full.md](./assets/libs-report-full.md) and tier B from [./assets/libs-report-candidate.md](./assets/libs-report-candidate.md).

## Why this matters

Most projects use a fraction of a library's surface: `zod` pulled in for simple
validation while schema composition, discriminated unions and branded types go unused;
`gorm` for basic CRUD while hooks, custom datatypes, batch operations and the session
API go unnoticed. Hunt for exactly that gap: hand-rolled code duplicating built-in
functionality, slower paths where the library's optimized one was never used, and
stale versions whose newer features would unlock simplifications. The audit compares
what the project _does_ against everything the library _offers_.

## Inputs

1. **Identify the library** in the dependency files of the project (`go.mod`, `package.json`, `requirements.txt`, `Cargo.toml`, `Gemfile`, `pom.xml`, `build.gradle`). In a sweep, the triage output is the input list.
2. **Capture the exact version** installed: version currency is part of the assessment.
3. If no dependency file names the library, stop the deep dive and report the files checked. A library that is only a candidate (a signal fires or `STACK.md` declares it) gets the tier B adoption case instead; one with neither gets the stub (see [Triage before any report](#triage-before-any-report)).

## Process

READ, UNDERSTAND, RESEARCH, REFLECT before each phase. Do not shortcut the research:
its depth is the entire point.

### Phase 0: Prior Reports (Read the Series First)

Before auditing, list `docs/research/` (or wherever the project keeps point-in-time
reports) and, in a sweep, `docs/review/libs/`. Skim every earlier report that overlaps
the library; a whole-dependency study counts as overlap. Read the project's `AGENTS.md`
for what it already knows about the library.

Re-auditing what a prior report already covered produces a duplicate, and the two then
contradict each other silently. Cite the prior report and state where the new one
supersedes it: **newer and narrower wins**. If `docs/research/README.md` exists it is
the index: add a row for the new report when you finish. The sweep index,
`docs/review/libs/index.html`, is built by `bash scripts/libs.sh index`.

### Phase 1: Project Discovery (Current Usage)

Catalog exactly how the project uses the library today; this is the baseline of the gap
analysis.

1. Find every file that imports or references the library (`rg -n -F` with the module or package name over the codebase).
2. Enumerate the **touched API surface**: which functions, classes, methods, hooks, middleware, config options, types and utilities are actually called. A tier A report turns this into the coverage ledger, one row per exported top-level declaration of the imported packages (`exports_total` rows, `exports_used` of them referenced); `check` enforces the count.
3. Map the **usage patterns**: How is it configured? Wrapped in an adapter, extended, used raw? Are there custom layers on top?
4. Record the **configuration**: which options are set, which stay at defaults.
5. Note any **workaround or hand-rolled code** near library usage: it often duplicates functionality the library already provides, which is what the triage calls a signal.

For the per-language discovery checklist, load
[./references/research-methodology.md](./references/research-methodology.md).

### Phase 2: Capability Research (Full Potential)

Build an exhaustive map of what the library _can_ do, so nothing is missed. Do not rely
on training data alone: it is frequently outdated or incomplete.

1. Take the [source branch](#source-branch): a first-party library is read from its local dossier, a third-party library from the web.
2. For a third-party library, fetch the official docs with `agentic_fetch`: the full API surface and configuration options, advanced patterns and recommended usage, migration guides and version-specific features. Then search for best practices and anti-patterns: community guides, "tips and tricks", "advanced usage", "common mistakes with <library>". Run the Context7 steps only when `crush_info` lists an MCP docs server.
3. **Check the changelog and release notes** for the installed and the newer versions: which features arrived that the project may not know about, is it behind on a major version? READ the dependency's LOCAL `CHANGELOG.md` and `TODO_LIST.md` in full, not just the released tags: release intent, tag ETA and owner-gated blockers live in the `[Unreleased]` prose (the 2026-11-19 go-compliance run found "the tag itself waits for the owner's go" there, which reframed the whole adoption timeline).
4. **Enumerate these capability categories** for every library:

| Category                         | What to Look For                                                                 |
| -------------------------------- | -------------------------------------------------------------------------------- |
| Core API                         | All public functions, classes and methods, not only the ones used                |
| Configuration                    | Every option, flag and tunable; many projects leave powerful options at defaults |
| Middleware / Hooks / Plugins     | Extension points the library offers for customization                            |
| Advanced / Lesser-Known Features | Features buried in the docs that solve real problems                             |
| Performance Features             | Caching, batching, streaming, lazy loading, pooling, connection management       |
| Type Safety / DX Features        | Type inference, schema validation, codegen, autocomplete enhancements            |
| Integrations                     | Official adapters, plugins or compatibility layers for other tools               |
| Testing Utilities                | Built-in test helpers, mocks, fakes, fixtures                                    |
| Error Handling                   | Structured errors, error codes, recovery patterns                                |
| Observability                    | Logging, metrics, tracing, debug modes the library supports                      |

For the detailed research framework with tool sequencing and search strategy, load
[./references/research-methodology.md](./references/research-methodology.md).

### Phase 3: Gap Analysis (Usage vs Potential)

For every capability the library offers, determine the project's adoption status. Each
finding must cite evidence: where in the codebase, or where in the docs.

| Status                     | Meaning                                                 | Visual                              |
| -------------------------- | ------------------------------------------------------- | ----------------------------------- |
| **Fully Leveraged**        | Used correctly and optimally; nothing to improve        | 🟢 `.card-solution` / `.score-good` |
| **Partially Used**         | Used, but a more powerful built-in path exists          | 🟡 `.card-warning` / `.score-warn`  |
| **Missed Opportunity**     | Powerful feature not used at all; high potential impact | 🔴 `.card-problem` / `.score-bad`   |
| **Misused / Anti-Pattern** | Used against best practices; actively harmful           | ⚠️ `.card-problem` + warning callout |
| **Not Applicable**         | The feature exists but does not apply to this project   | ⚪ muted / excluded from scoring    |

Every "Partially Used", "Missed Opportunity" and "Misused" finding must include:

- **What the library offers**: the capability, with a doc reference.
- **What the project does instead**: the current code, with a `file:line` citation.
- **The impact**: what improves by adopting it (performance, correctness, less code, better DX).
- **A concrete code example** showing the recommended usage.

**"Not Applicable" is a claim, not an escape hatch.** Every `N/A` row carries a one-line
reason why the capability cannot apply to this project. An unexplained `N/A` reads as
"not checked" and silently inflates the adoption score.

### Phase 4: Scoring & Prioritization

1. **Adoption Score** (0 to 100): the share of applicable capability rows the project leverages, derived from the rubric below, never judged. Impact is deliberately not folded into the score; it ranks the opportunities in step 3, so a missed critical feature tops the action list while the score stays re-derivable.
2. **Version Currency**: Is the project on the latest? How many minor or major versions behind? Which notable features are in the gap?
3. **Top Opportunities**: Rank all findings by (impact × ease), the Pareto set that delivers the most value for the least effort.
4. **Risk Assessment**: Are any usages actively dangerous (deprecated APIs, known security issues, footguns)?

**Scoring rubric.** A bare `88/100` is a judgement dressed as a measurement. Derive it
and show the inputs:

1. Count the capability-inventory rows: that is `N`.
2. Subtract the rows graded **Not Applicable** (out of scope): that leaves the applicable count `A`.
3. Score each applicable row: Fully Leveraged = 1, Partially Used = 0.5, Missed Opportunity = 0, Misused = 0 (Misused also raises a risk finding).
4. `score = round(100 × Σ row scores / A)`.

Publish the score together with its inputs (`M` leveraged of `A` applicable) and a
band: **very high** ≥ 85, **high** 70 to 84, **moderate** 50 to 69, **low** < 50.

A sweep report stores the inputs as `score_leveraged` (`M`) and `score_applicable`
(`A`) and derives the score on read. Its verdict word comes from the verdict table of
the contract: USED and ADOPTED are computed from the coverage ledger, never judged, and
UNDERUSED replaces ADOPTED when a signal fires. State the flip trigger (the condition
that would change the verdict) in the body.

### Phase 5: Write the HTML Report

Write a self-contained, zero-dependency HTML file (single-library mode).

**Output path:** `docs/research/<YYYY-MM-DD>_<library-name>-deep-dive.html`. Take the
date from the `date` command and write the library name in kebab-case.

1. Load the shared design system: [./assets/html-report-kit/references/html-output-guide.md](./assets/html-report-kit/references/html-output-guide.md)
2. Start from the **editorial light** template (best for long-form research findings): [./assets/html-report-kit/assets/report-template-editorial.html](./assets/html-report-kit/assets/report-template-editorial.html)
3. For the report-specific section structure, content guidance and component mapping, load [./references/output-guide.md](./references/output-guide.md)
4. Write the full report with real evidence: every claim cited to code or docs.
5. **Compose the file by body-splice.** Extract the scaffold with `--extract`, edit the fragment (top-bar through `</main>`), and splice it into the output with [./assets/html-report-kit/assets/splice-report.sh](./assets/html-report-kit/assets/splice-report.sh): anchor-based, it fails loudly when the template drifts (contract: [Splice Workflow](./assets/html-report-kit/references/html-output-guide.md#splice-workflow)). Never splice by line count (`head -n 849 template.html > out && cat body >> out`): a later template edit shifts the boundary and corrupts the report silently.
6. **Run the self-consistency gate before shipping.** Two self-inflicted errors are common enough to be checks:
   - **Denominator drift.** Every `X/N` in the prose must use the same `N` as the capability inventory. Re-count the appendix and reconcile each number.
   - **Unsorted tables.** Every table that claims a sort ("sorted by impact × ease", "descending priority") must be sorted by that key. Re-read the column and verify the order.
   - Spot-check every `path:line` citation: a missing file or an out-of-range line means the citation went stale while you were writing.
7. Close with a **"How to verify" appendix**: the exact paths and commands a reader runs to re-derive the score and the top findings (count the appendix rows, `rg -n <lib> src`, `git -C <dep> describe --tags`). A report nobody can re-check rots into folklore.

### Phase 6: Cross-Skill References

After the report, hand off by skill name where a related skill adds value:

- The library is Go and the project needs better type safety around it: `data-model-review`.
- The library is `samber/do` or the project wires it: `samber-do-best-practices`, which owns the DO-1…DO-6 anti-pattern audit.
- The project's foundation was never deliberately selected (dependencies accumulated ad hoc, no `STACK.md`): `stack-selection`, the inception counterpart of this audit (it selects the foundation before adoption, this skill audits utilization after).
- Hand-rolled code duplicates library functionality: `deduplicate-code`.
- The codebase needs a broader quality pass: `code-quality-scan` or `full-code-review`.

### Phase 7: Git Workflow

1. Run `git status` to verify what changed.
2. Check the commit policy of the repo (its `AGENTS.md` or the user's instruction). Commit the report with a detailed message (library reviewed, adoption score, key findings, missed opportunities) only when that policy or the user asks the session to commit; otherwise leave the report in the working tree for the user or the repo's auto-commit mechanism.
3. Do not push unless the user explicitly requests it.

### Phase 8: Done Bar

A deep dive is DONE only when all six hold (the 2026-10-24 run shipped the report and
missed the rest, and each gap cost a same-day closeout):

- [ ] **Gate:** the project's quality gate is green at the report's HEAD (the audit
      claims must hold on a healthy tree).
- [ ] **Index:** the report is reachable: `docs/research/README.md` (or the project's
      equivalent) gains a row (subject, date, refresh trigger); when no index exists,
      note that in the handoff.
- [ ] **Memory:** the project's `AGENTS.md` (or memory file) carries the durable
      outcome, the adoption verdict line and the deferral or refresh triggers, not just
      the report path.
- [ ] **Browser:** the committed HTML is screenshot-verified in a headless browser (it
      renders, no broken layout, the score cards show the derived numbers). When the
      auditing model cannot view images, the visual verdict comes from a vision-capable
      subagent that sees the screenshot; structural checks (section greps, DOM
      presence) do not satisfy this bar. Most text-model image viewers cap around
      200 KB: send scaled renditions.
- [ ] **Verify blocks executed:** every "how to verify" command block in the report is
      replayed literally as written before shipping; an audit whose own verify commands
      fail on first run is self-refuting.
- [ ] **Screenshot preserved in-repo:** the full-page render (an over-tall window,
      auto-cropped to content) is copied into the project's docs assets and linked from
      the report or index, never left only in a temp directory. Replace the asset under
      the same name so a write-once report needs no retro-edit of its links.

A sweep report follows the gates of
[Sweep of one project or the fleet](#sweep-of-one-project-or-the-fleet) instead of this
bar.

## Sweep of one project or the fleet

Run a sweep in this order: triage, stubs, briefs, sub-agent groups (each report stamped,
then checked), citation gate, `index`. [./references/fleet-run.md](./references/fleet-run.md)
holds the steps, the budget and the sub-agent protocol. `index` splices the report rows
into the vendored dashboard template,
[./assets/html-report-kit/assets/report-template.html](./assets/html-report-kit/assets/report-template.html),
and writes `docs/review/libs/index.html` only when its content changes.

Every report a sub-agent writes ends with the gates: `bash scripts/libs.sh fresh
<project> --stamp --report <file>` (it validates the header and refuses an invalid
one), then `bash scripts/libs.sh check <project> --report <file>`, then
`bash assets/html-report-kit/scripts/check-report-citations.sh --project <project>
<file>`. The script writes the six evidence keys of the header (`lib_tag`,
`lib_api_hash`, `consumer_imports_hash`, `consumer_files_hash`, `consumer_head`,
`reviewed_at`); the model never types a hash.
