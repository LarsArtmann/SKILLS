---
name: buildflow
description: Use when working in any LarsArtmann project covered by BuildFlow — before manually running golangci-lint, any formatter (gofmt, oxfmt, dprint, prettier, ruff), go mod tidy, nix build/nix fmt, dependency updates, or writing lint/format scripts and CI jobs. Also triggers on "buildflow", `.buildflow.yml` config questions, pre-commit hook problems, vendorHash / nix hash-mismatch errors, failed buildflow steps, remaining-findings exit codes, or any task that would duplicate one of BuildFlow's orchestrated steps (Go, Rust, Nix, JS/TS, Python). Covers what BuildFlow takes over from covered projects, the run/fix/verify loop, build modes, and failure triage. Not for developing BuildFlow itself.
metadata:
  tags: buildflow, linting, formatting, ci, automation, quality
---

# BuildFlow — Usage & Responsibility Delegation

BuildFlow is a DAG-based build-automation CLI that owns quality automation across the LarsArtmann project fleet. In any covered project it auto-detects languages and tools, runs only what applies, and auto-fixes what it can — every fix verified by re-running detection (detect → repair → verify), so a "fixed!" claim is always measured, never self-reported.

This skill is for **using** BuildFlow in covered projects. For **developing** BuildFlow itself, the BuildFlow repo's own `AGENTS.md` is authoritative; this skill deliberately does not duplicate it.

A project is "covered" when it has a `.buildflow.yml` (even a minimal one) and/or a BuildFlow-generated pre-commit hook. Dozens of `~/projects/*` repos qualify.

## Verification status

Canonical block per `verify-external-claims/SKILL.md` §5. Rule of thumb for this skill: the binary is the fact source; README-derived numbers are date-stamped until re-verified.

| Claim                                                                         | Status         | Source                                                                                                                                           |
| ----------------------------------------------------------------------------- | -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| Subcommands, flags, step names, exit-code semantics (`--fix`, `-s`, `doctor`) | ✅ Verified    | Live `buildflow --help` capture, 2026-09-14 — [./references/commands.md](./references/commands.md)                                               |
| "19 doctor checks" (env, workspace, vendor, disk, network)                    | ⚠️ Date-stamped | BuildFlow README via httputil's verified investigation; source grep inconclusive (flags are cmdguard-defined). Re-verify with `buildflow doctor` |
| Build-mode durations (fast ~5-30 s, full ~5-10 min, …)                        | ⚠️ Date-stamped | BuildFlow README — not re-verified with live `buildflow timings`                                                                                 |
| `-s` does not accumulate — last flag wins                                     | ⚠️ Date-stamped | README-sourced; verify with `buildflow -s a -s b --dry-run` before scripting it                                                                  |
| `--fix` runs detect → repair → verify                                         | ⚠️ Date-stamped | BuildFlow README; behavior consistent with observed runs but not isolation-tested                                                                |
| gitleaks/codespell on-demand only; findings gate fails on remaining errors    | ✅ Verified    | Live `buildflow --help` capture, 2026-09-14 — [./references/commands.md](./references/commands.md)                                               |
| A failed `repair` step reproduces only with `--fix` added                     | ✅ Verified    | Live, 478945b, 2026-12-06: `ruff-check-fix` repair fails under `--fix`; the hinted `-s ruff-check-fix --format finding` exits 0 (detect only)    |

## The core rule: delegate, don't duplicate

Before manually running a quality tool in a covered project, check whether BuildFlow already owns that responsibility (table below). Hand-rolling a wrapper script, justfile target, Makefile target, or CI job for something BuildFlow orchestrates creates a split brain: two configs, two orders of execution, two sources of truth for "is this repo clean". The project's flake may own builds for distribution, but quality enforcement (lint, format, test, repair) belongs to BuildFlow.

**Default answer:** run `buildflow`, not the underlying tool.

## What BuildFlow takes over from covered projects

| Responsibility                                                                     | Don't do this by hand                                                               | Run instead                                              |
| ---------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- | -------------------------------------------------------- |
| Formatting (oxfmt, prettier, dprint, ruff/black/isort, templ-fmt, nix-fmt, shfmt)  | Formatter wrapper scripts, `nix fmt` for quality runs, per-repo format CI jobs      | `buildflow format` (all formatting + fix + modernize)    |
| Linter configuration (`.golangci.yml`, `.oxlintrc.json`, clippy lints)             | Curating linter lists from scratch each repo                                        | `buildflow -s golangci-lint-auto-configure --fix`        |
| Linting itself (golangci-lint, shellcheck, hadolint, markdownlint, oxlint, …)      | `golangci-lint run --fix` directly (bypasses verify; exit 1 on unfixable is normal) | `buildflow -s golangci-lint` / plain `buildflow`         |
| go.mod/go.work hygiene (tidy, sync, normalize, replace directives, require floors) | Manual `go mod tidy`, hand-normalizing pseudo-versions, hunting obsolete replaces   | `buildflow -s gomod-check --fix`, `go-mod-normalize`     |
| Nix hash repair (vendorHash FOD mismatches)                                        | Pasting `got: sha256-…` hashes by hand                                              | `buildflow -s nix-hash-fix --fix`                        |
| Nix builds & checks in the pipeline (nix-build, deadnix, statix, flake check)      | Running each nix lint separately for quality verdicts                               | `buildflow` (nix tools trigger on `flake.nix`)           |
| Dependency updates (Go, Rust, npm/pnpm)                                            | Per-ecosystem update commands                                                       | `buildflow update`                                       |
| Dependabot config (`.github/dependabot.yml` sync with real modules)                | Hand-editing dependabot entries when modules are added/removed                      | `buildflow -s dependabot-auto-configure --fix`           |
| Code generation (templ, sqlc, govalid, tailwind, go generate)                      | Remembering which generators exist and in what order                                | `buildflow` (they trigger on their config files)         |
| Modernization (`go fix`, go-auto-upgrade, pyupgrade)                               | One-off migration scripts                                                           | `buildflow --fix`                                        |
| Security scans (pip-audit, pnpm-audit, cargo-audit, vulnix)                        | Ad-hoc audit commands with inconsistent flags                                       | `buildflow` (gitleaks/codespell are on-demand: `-s <t>`) |
| Tests (test-race, test-coverage, pytest, jest, vitest) per build mode              | Hand-picking when tests run                                                         | `buildflow --build-mode full`                            |
| Pre-commit quality gate                                                            | Hand-written hook scripts                                                           | `buildflow precommit install`                            |
| Environment diagnosis (19 doctor checks: env, workspace, vendor, disk, network)    | Debugging tool availability yourself                                                | `buildflow doctor`                                       |
| Timing/regression analytics                                                        | Guessing why the build got slower                                                   | `buildflow timings --regressions`, `buildflow history`   |

The full per-ecosystem step catalog and the "what the project still owns" split live in [./references/responsibilities.md](./references/responsibilities.md) — read it when deciding whether a new task belongs in the project or in BuildFlow.

## The standard loop

Imperative workflow for any quality task in a covered project:

1. **See what applies** — `buildflow --dry-run --verbose`. Filtered tools are listed with reasons ("missing prerequisites", "no matching files", "deferred to repo toolchain"). Don't assume a tool ran.
2. **Diagnose the environment when anything feels off** — `buildflow doctor`. It surfaces GOEXPERIMENT, dead cache mounts, stale vendor, disk space, git identity, and **binary freshness** (see triage below).
3. **Run** — `buildflow` (full mode) or pick a mode (table below).
4. **Fix** — `buildflow --fix`. Repairs run as detect → repair → verify; the summary honestly reports what was fixed vs. what remains.
5. **Drill into one tool** — `buildflow -s <tool>` (does NOT accumulate across multiple `-s` flags — last one wins). Use `--format finding` for the full findings list, `-v` for step logs. Module fan-out tools accept a qualifier: `-s "golangci-lint [tools]"` or `golangci-lint@tools`.
6. **Recover** — `buildflow --failed-only` reruns exactly the steps that failed last run; `--resume` skips previously succeeded steps.
7. **Close the loop — file or fix, never absorb.** Every problem encountered in a run (step failure, false positive, stale doc, misleading message) MUST end the session in exactly one state: (a) fixed in the owning repo, (b) filed as a GitHub issue there — diagnosis verified at source level per **verify-before-filing**, duplicates searched open+closed — or (c) recorded as a deliberate non-fix with rationale in the consumer repo. "Mentioned in the run summary" is not a state. This also catches stale workarounds: re-verify documented limitations against the current binary before re-documenting them.

### Build modes

| Mode         | Duration  | Use for                           | test-race / coverage |
| ------------ | --------- | --------------------------------- | -------------------- |
| `full`       | ~5-10 min | CI, releases, nightly             | run / run            |
| `fast`       | ~5-30 sec | Quick local iteration             | skip                 |
| `pre-commit` | ~5-10 sec | Git hook (nix builds blocklisted) | skip                 |
| `dev`        | ~5-30 sec | Local development                 | run / run            |
| `lightning`  | ~1-2 sec  | Active coding, essentials only    | skip                 |

`dev` is a build MODE, not a command: `buildflow --build-mode dev`.

## Exit codes and the findings gate

A green run can still exit non-zero: by default BuildFlow **fails when findings at `error` severity or above remain** after repairs, even if every step succeeded. This is intentional — it is the project's quality gate.

- Findings a verify step confirms repaired don't count; unfixable and detect-only findings do.
- `--strict` promotes the threshold to `warning`; `--fail-on none` opts out; `--fail-on info` is maximally strict.
- When the gate trips, the message names each tool with its remaining count. Follow up with `buildflow -s <tool> --format finding`.
- **Severity mapping nuance** — a step's EXIT CODE and its finding SEVERITIES are independent: a green-exit run can still carry warning-severity findings (e.g. a formatter's check-mode style diff), and a single step's summary block reports them even when the gate does not trip. Read the summary's findings section, not just the exit code, before claiming "clean" (lesson recorded 2026-10-29 after a green battery reported a dprint emphasis-style finding in check mode that no gate surfaced).
- **gitleaks and codespell are on-demand only** — they never run in pipeline modes; invoke explicitly (`buildflow -s gitleaks`) when you want them.

## What the project still owns

- **`.buildflow.yml`** — minimal, non-default information only (skips with rationale, `env:` like `GOEXPERIMENT`, non-default limits). Unknown keys now warn at every load; the canonical key list is in [./references/commands.md](./references/commands.md). Don't restate defaults.
- **Curated exceptions** — a project's own linter suppressions and `skip_steps` decisions are policy. When auto-configure rewrites `.golangci.yml`, review the diff before accepting it; some projects deliberately curate their linter set.
- **Known-tool-bug documentation** — projects record BuildFlow false positives in their own AGENTS.md (e.g. gomod-check mixed-requires false positive, nix-checker flake-input oscillation). **Check the project's AGENTS.md before "fixing" what a tool reports** — it may be a documented, deliberate non-fix.
- **Build/ship specifics** — flake outputs for distribution, release tagging, deployment. BuildFlow verifies builds; it doesn't own releasing.

## Failure triage (short form)

| Symptom                                                                                   | First move                                                                                                                                                                                                                                                    |
| ----------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Step failed in summary                                                                    | Re-run the hint the summary prints; add `--fix` when the failed phase is `repair` (else detect only, exit 0)                                                                                                                                                  |
| Finding looks wrong                                                                       | Check project AGENTS.md for a known-tool-bug entry; then suspect a stale binary (`buildflow doctor`)                                                                                                                                                          |
| `nix build` hash mismatch (`got: sha256-…`)                                               | `buildflow -s nix-hash-fix --fix` — never paste hashes by hand                                                                                                                                                                                                |
| Tool behaves like an old version                                                          | `buildflow doctor` (binary-freshness check); update with `buildflow upgrade`                                                                                                                                                                                  |
| Finding replays after its cause was deleted                                               | Result cache keys cover matched files only; bypass with `BUILDFLOW_NO_RESULT_CACHE=1` (details in references)                                                                                                                                                 |
| `dprint-format` fails raw `exit status 20`, repair never runs, bare `dprint fmt` fixes it | Parser rejected the check stream (dprint `WARNING: Formatting is slow` lines or the capture's mid-line tail start); run `dprint fmt` by hand, re-run the step. Fixed upstream 2026-12-21 (BuildFlow `5ec53ba47`+`8643d29d8`), ships with the next binary bump |
| Commit blocked by pre-commit hook                                                         | It ran `buildflow --build-mode pre-commit --staged-only` and re-staged formatted files; fix the findings, re-stage                                                                                                                                            |

Deep triage (stale-binary update paths, result-cache purge, pre-commit edge cases, daemon interactions) is in [./references/failure-triage.md](./references/failure-triage.md) — read it before improvising a workaround.

Whatever the symptom, close the loop (step 7): a confirmed problem ends fixed, filed, or documented as a deliberate non-fix — never merely observed. The same gate applies to workarounds: before documenting one, re-verify the limitation still exists in the current binary.

## Anti-patterns

- **Don't run `golangci-lint --fix` directly** to clean a repo: it exits 1 for "issues remain that I cannot fix" (normal, not a crash) and it bypasses BuildFlow's verify step and module fan-out cache isolation. Use `buildflow --fix`.
- **Don't hand-fix vendorHash** — that is nix-hash-fix's entire job; manual pasting drifts from the lock state the doctor cross-checks. In a project BuildFlow does not cover, the manual fakeHash-then-paste procedure lives in the `nix-private-go-repos` skill.
- **Don't write lint/format/CI scripts that duplicate steps** BuildFlow already orchestrates — extend coverage instead (see below).
- **Don't bulk-edit generated/managed configs** (`.golangci.yml`, `.oxlintrc.json`, `dprint.json`, clippy lints) without reviewing what auto-configure would produce — and never fight it by re-adding blocks it deliberately removed without checking `git log -S` first.
- **Don't trust a green step that scanned zero files** — check the summary's file counts and the "not applicable" section; a tool with no matching inputs is a no-op, not a pass over your code.
- **Don't assume the auto-commit daemon** (pma) committed your work — it has a known blind spot; verify with `git status` and commit critical artifacts yourself.
- **Respect the pma commit race** in a watched repo: check `git log -1 --format=%ci` immediately before committing; pma can sweep your staged files into its own commit mid-hook (its stash-pop left a `UU CHANGELOG.md` conflict in BuildFlow, 2026-11-22). Prefer surrendering doc-only changes to pma; after any manual commit in a watched repo, verify `git status` and that HEAD is your commit.

## Extending coverage

If a needed check doesn't exist as a step, that is a **BuildFlow development task** (new provider in the BuildFlow repo), not a per-project script. Ask: "should every fleet repo get this?" If yes, it belongs upstream in BuildFlow — possibly via a toolsdk self-registering provider in the relevant sibling repo. Only genuinely project-specific checks belong in the project's own tooling.

## Related skills

- **code-quality-scan** — for repos NOT covered by BuildFlow, or one-off deep quality scans with ad-hoc tool invocations. In covered projects, plain `buildflow` is the canonical quality gate; use code-quality-scan only when you need its HTML issue dashboard over and above BuildFlow's findings.
- **linter-building** — when the extension above means authoring a new linter/analyzer rather than wiring an existing tool.
- **nix-review** — when the request is a severity-ranked review of `.nix` files rather than a pipeline run; BuildFlow runs the nix lint steps, it does not write a review.

## Decision checklist

Before writing any quality automation in a covered project, run through this:

1. Does `buildflow list providers` already list a tool for this? → use it.
2. Is the finding/repair wrong? → check project AGENTS.md, then `buildflow doctor`.
3. Is it fleet-wide value? → extend BuildFlow, not this repo.
4. Is it genuinely project-specific? → only then write project-local tooling, and document why in the project's AGENTS.md.
