# SKILLS

A curated collection of [Agent Skills](https://agentskills.io) for [Crush](https://github.com/charmbracelet/crush) — structured, discoverable skill directories that turn raw expertise into repeatable, high-quality agent workflows.

## What Are Agent Skills?

An Agent Skill is a self-contained directory with a `SKILL.md` entrypoint. Crush loads it in three stages — metadata first, full instructions on trigger, bundled references on demand — keeping context lean while delivering depth exactly when needed.

## The Collection

Skills organized by domain — live count via `scripts/check-skills.sh` (never hardcoded; the checker enforces this). Quality indicators reflect current state: **🟢 Solid** (comprehensive, production-ready), **🟡 Functional** (works but thin), **🔴 Draft** (needs fleshing out), **🆕 New** (structurally valid, never yet triggered against real work — ages into 🟢 after a documented successful run).

### Shared Assets

| Skill               | What It Does                                                                       | Status   |
| ------------------- | ---------------------------------------------------------------------------------- | -------- |
| **html-report-kit** | Shared HTML report design system with dark-dashboard and editorial-light templates | 🟢 Solid |

> **Vendored, not cross-referenced.** Consumer skills don't reach into a sibling `html-report-kit/` directory (that breaks under per-skill install via `bunx skills add <repo>@<one-skill>`). Instead, the kit is vendored into each consumer's `assets/html-report-kit/`. Edit the canonical `html-report-kit/` at the repo root, then run `./scripts/sync-html-kit.sh` to propagate (use `--check` in CI). See `AGENTS.md` §5.9.

### Architecture & Design

| Skill                          | What It Does                                                                                                                                                                    | Status                         |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------ |
| **architecture-deepening**     | Finds architecture worth refactoring: ranks shallow-module and misplaced-seam candidates in an HTML brief with before/after diagrams, then grills the chosen design             | 🟢 Solid (real run 2026-11-23) |
| **architecture-review**        | Reviews architecture for scalability, modularity, and composability                                                                                                             | 🟡 Thin                        |
| **architecture-visualization** | Generates D2 architecture diagrams — current state vs. ideal target                                                                                                             | 🟢 Solid                       |
| **data-model-review**          | Reviews and redesigns data models using Go's type system                                                                                                                        | 🟢 Comprehensive               |
| **design-to-code**             | Bridges a design direction into production code: token encoding (`@theme` vs `:root`), the utility-first abstraction ladder, quality-floor audits, verified Tailwind v4 gotchas | 🆕 New (evald)                 |
| **pareto-planning**            | 80/20 execution plans with D2 dependency graphs                                                                                                                                 | 🟢 Comprehensive               |

### Code Quality & Review

| Skill                  | What It Does                                                          | Status           |
| ---------------------- | --------------------------------------------------------------------- | ---------------- |
| **brutal-self-review** | Brutally honest self-review of codebase state (Go projects)           | 🟢 Solid         |
| **code-quality-scan**  | Build, lint, and semantic duplication analysis → HTML issue dashboard | 🟡 Thin          |
| **deduplicate-code**   | Find and eliminate semantic code duplication                          | 🟡 Thin          |
| **full-code-review**   | Comprehensive review visiting every code and test file                | 🟢 Comprehensive |
| **naming-review**      | Audits and improves naming for types, functions, and identifiers      | 🟢 Comprehensive |

### Build Automation

| Skill         | What It Does                                                                                                                              | Status |
| ------------- | ----------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| **buildflow** | Use (don't duplicate) the BuildFlow quality pipeline in covered projects — responsibility delegation, run/fix/verify loop, failure triage | 🆕 New |

### Skill Authoring & Verification

| Skill                      | What It Does                                                                                                                            | Status           |
| -------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| **how-to-write-skills**    | The house authoring canon — description-as-trigger, progressive disclosure, signal density, 11 session-learned patterns, eval harnesses | 🟢 Comprehensive |
| **github-voice**           | Draft GitHub issues/PRs/comments/reviews in Lars's own voice — corpus-derived patterns, per-genre skeletons, revision-informed drafting | 🆕 New           |
| **verify-before-filing**   | Verify your diagnosis before filing issues/PRs to external projects                                                                     | 🆕 New           |
| **verify-external-claims** | Verify external tool/library claims before encoding them into skills, code, or docs                                                     | 🟢 Solid         |

### Go Ecosystem

| Skill                        | What It Does                                                                                                                                                                 | Status           |
| ---------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| **bdd-testing**              | BDD tests with `onsi/ginkgo` for Go projects                                                                                                                                 | 🟡 Functional    |
| **go-ecosystem-upgrade**     | Protocol for bumping/releasing/migrating Go library versions across many consumers — 18 failure modes extracted from 14 real self-reviews                                    | 🟢 Comprehensive |
| **go-modularize**            | Splits Go monorepos into small, domain-shaped, composable sub-modules (split-biased tie-break)                                                                               | 🟢 Comprehensive |
| **go-release**               | Cuts, pushes, and verifies Go module releases — single-module, multi-module, and binary. Tag immutability, recovery, GoReleaser, CI                                          | 🟢 Comprehensive |
| **go-error-modernization**   | Go 1.26+ error-matching modernization — prevents cargo-cult `errors.As`/`errors.Is` regressions (`erraudit` CLI not publicly findable)                                       | 🆕 New           |
| **how-to-golang**            | Go development decision guide — what to use, not how                                                                                                                         | 🟢 Comprehensive |
| **linter-building**          | Build linters, analyzers, and lint-adjacent tools — mechanism decision tree, finding model, FP control, suppressions, autofix, distribution                                  | 🆕 New (evald)   |
| **stack-selection**          | Foundation selection for NEW projects — first-party lib discovery via the `meta` inventory + how-to-golang policy, emits a STACK.md decision record with owning-skill wiring | 🆕 New (evald)   |
| **samber-do-best-practices** | Correct samber/do v2 DI usage — lifecycle, scopes, anti-patterns DO-1 → DO-6                                                                                                 | 🆕 New           |

### Nix & DevOps

| Skill                    | What It Does                                                                                                                                                                                   | Status           |
| ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| **nix-private-go-repos** | Build Go projects with private GitHub deps in Nix — `mkPreparedSource` + `GOPRIVATE`                                                                                                           | 🆕 New           |
| **nix-review**           | Reviews and improves `.nix` files — 50+ problems, checklist-driven                                                                                                                             | 🟢 Comprehensive |
| **collector-extraction** | Extracts monitor365 collectors into standalone sibling repos on collector-utils — decision criteria, repo template, ADR-041 wiring (seven flake.nix edit sites), bump runbook, battle-test log | 🟢 Solid         |

### Library & Dependency Research

| Skill                 | What It Does                                                                                                                                                                                | Status           |
| --------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| **library-deep-dive** | Two modes: whole-project sweep (`scripts/libs.sh` triages by import fact → stub, adoption case or full report per library + one generated index) and single-library deep dive (HTML report) | 🟢 Comprehensive |

### Version Control & Open Source

| Skill                   | What It Does                                                                                                                       | Status |
| ----------------------- | ---------------------------------------------------------------------------------------------------------------------------------- | ------ |
| **jj-fork-pr-workflow** | Fork + multi-PR upstream workflow with jj — the sync loop (fetch + rebase + push) keeps every open PR current; charmbracelet-ready | 🆕 New |

### Growth & Sales

| Skill               | What It Does                                                                                                                                                                                                            | Status |
| ------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| **first-customers** | 0→1 online sales playbook for (micro-)SaaS — market research, positioning, offer/pricing, launch channels, activation, funnel diagnosis; full worked example + launch checklist (page assembly hands off to offer-page) | 🆕 New |
| **offer-page**      | Build/audit a page that SELLS one paid offer — 9-section persuasion arc, evidence-backed cut list (what to remove), 10 mechanical voice gates, pre-launch QA; owns page assembly for any offer type                     | 🆕 New |

### Communication & Email

| Skill            | What It Does                                                                                                               | Status   |
| ---------------- | -------------------------------------------------------------------------------------------------------------------------- | -------- |
| **gmail-drafts** | Stage emails as reviewable server-side Gmail drafts via InboxClean's OAuth grants — RFC 2047-safe, idempotent, never sends | 🟢 Solid |

### Project Intelligence

| Skill              | What It Does                                                                                                                                                                                                         | Status           |
| ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| **census-digest**  | Fleet-wide domain-language census — reads every repo's `docs/DOMAIN_LANGUAGE.md`, reports md5 duplicate groups, stub debt, term frequencies (`scripts/census.sh`), and the vocabulary supply chain in an HTML report | 🟢 Comprehensive |
| **docs-health**    | Creates, verifies, and maintains all project docs (living AND historical) — BUILD, HARVEST, VERIFY, ANNOTATE modes                                                                                                   | 🟢 Solid         |
| **status-report**  | Full project status updates as Markdown reports (HTML dashboards for metric-heavy reports)                                                                                                                           | 🟡 Functional    |
| **website-launch** | Launches documentation websites by scaffolding the Go SSG website-template (templ + Tailwind v4 + Firebase) via the websitelaunch CLI, with a HyperFrames demo video as the launch's sales engine                    | 🟢 Comprehensive |

## Quick Start

Install the entire collection:

```bash
pnpm dlx skills add https://github.com/LarsArtmann/SKILLS
```

Or add to your project's `crush.json`:

```json
{
  "options": {
    "skills_paths": ["/path/to/SKILLS"]
  }
}
```

Or copy individual skill directories into `.agents/skills/` or `~/.config/crush/skills/`.

Once installed, mention a skill's trigger phrase and Crush loads it automatically. Example: say "review my Go architecture" and `architecture-review` activates — no manual lookup needed.

## Skill Anatomy

Every skill follows the same directory convention:

```
skill-name/
├── SKILL.md          # Required: YAML frontmatter + step-by-step instructions
├── scripts/          # Optional: executable helpers (run without loading into context)
├── references/       # Optional: detailed docs loaded on demand via `view`
├── rules/            # Optional: domain-specific constraints loaded on demand
└── assets/           # Optional: templates, images, sample data
```

The best skills keep `SKILL.md` under ~500 lines and move deep material into `references/`. The agent reads these on demand, keeping initial context small.

## Writing New Skills

See [`how-to-write-skills/SKILL.md`](how-to-write-skills/SKILL.md) for the authoritative guide on crafting effective skills — frontmatter rules, trigger descriptions, progressive disclosure, and common mistakes.

New skills should follow the pattern of [`how-to-golang/`](how-to-golang/) (lean entrypoint + rich references) or [`architecture-visualization/`](architecture-visualization/) (focused, single-purpose).

## Quality & Status

This repository is honest about its state. The authoritative per-skill status inventory is [`FEATURES.md`](FEATURES.md) (coverage enforced by `scripts/check-skills.sh` check 14); the count totals below are checker-enforced (`scripts/check-skills.sh` re-derives them), while the per-skill name lists were last verified 2026-11-16 (checker-enforced parity, plus a hand pass over the New/functional groupings) — when in doubt, trust the checker. Most skills are solid, comprehensive, or functional — every established skill has either rich references and templates (the comprehensive ones) or a focused, complete procedure (the solid ones). Five are still **functional** (`architecture-review`, `bdd-testing`, `code-quality-scan`, `deduplicate-code`, `status-report`) — they work and trigger correctly but would benefit from deeper reference material. **Nine skills are 🆕 New** (`buildflow`, `first-customers`, `github-voice`, `go-error-modernization`, `jj-fork-pr-workflow`, `nix-private-go-repos`, `offer-page`, `samber-do-best-practices`, `verify-before-filing`), plus three 🆕-eval'd (`architecture-deepening` aged to Solid 2026-11-23: trigger battery 20/20 + first real brief run, grilling pending owner pick; (`linter-building`, `stack-selection` — synthetic evals passed 2026-10-27; `design-to-code` — eval iteration-1 + a natural-trigger probe passed 2026-11-03; real triggered run pending per the two-stage aging rule) — `collector-extraction` aged to 🟢 Solid after its first live run (ssh-key-monitor, 2026-09-10) — structurally valid and based on real concepts, but not yet triggered against real work. Three of these carry verification-status blocks (`go-error-modernization` for its `erraudit` CLI that is not publicly findable, `nix-private-go-repos` for its private `go-nix-helpers` dependency, `samber-do-best-practices` for its private `branching-flow/pkg/doanalyzerv2` reference) — the skills' value rests on durable concepts, not on the specific private tooling. Validate the repo anytime with `scripts/check-skills.sh` (and its `--selftest` fixture-tests the gate itself).

See [`docs/status/`](docs/status/) for detailed audit reports, including a comprehensive breakdown of every skill's strengths, gaps, and recommended next steps.

Signal density is machine-checked: `scripts/check-skills.sh --signal` reports preamble size, non-actionable prose blocks, and unglossed jargon per skill (advisory), and check 15 hard-fails pure throat-clearing ("it is important to note" and kin). See `how-to-write-skills/SKILL.md` Principle 7.

## Contributing

Improvements welcome. The highest-impact contributions:

1. **Deepen functional skills** — `architecture-review`, `code-quality-scan`, and `status-report` work but would benefit from richer `references/` and output templates
2. **Fix cross-skill references** — when one skill finds an issue, point to the sibling skill that fixes it
3. **Validate code snippets** — wrong examples are worse than no examples
4. **Test trigger descriptions** — verify skills activate on realistic user prompts

Read `how-to-write-skills/SKILL.md` before authoring new skills. Run `scripts/check-skills.sh` to validate structure and catch regressions (it fails on the `git commit <--` artifact, frontmatter mismatches, and missing fields).
