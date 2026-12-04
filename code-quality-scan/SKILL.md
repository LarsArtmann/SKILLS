---
name: code-quality-scan
description: Use when the user asks to check code quality, scan for issues, run build and lint, find code duplication, or wants a sorted list of all problems. Also triggers on "code quality", "lint my project", "static analysis", "code smells", "technical debt", "what's wrong with my code", "how healthy is this codebase", "quality check", or any request to audit overall codebase health. Runs build, lint, and code duplication analysis with automated tools. Distinct from full-code-review (human-style manual file-by-file review including architecture and type safety), deduplicate-code (deep duplication analysis with harmful-vs-intentional judgment), and linter-building (AUTHORING new linters/rules/configurators — this skill RUNS existing ones).
metadata:
  tags: quality, build, lint, duplication, issues, scan
allowed-tools: bash view edit grep
---

# Code Quality Scan

## Process

0. **Detect build system and tools.** See [./references/tool-guidance.md](./references/tool-guidance.md) for the full tool matrix per language.
   - If `flake.nix` exists: use `nix build`, `nix flake check`, `nix run .#test`, `nix run .#lint`
   - Else if `go.mod` exists: use `go build ./...`, `go vet ./...`, `go test ./...`
   - Else: detect from the table in tool-guidance.md

1. **Run the build command.** If it fails, every build error is a Critical finding.

2. **Run the lint command.** For Go: `golangci-lint run ./...` (or `go vet ./...` as fallback). In a project with a `.buildflow.yml` (BuildFlow-covered), run plain `buildflow` instead — it is the canonical gate there and already runs the linters; the bare command is for repos BuildFlow does not cover (see the `buildflow` skill). Map each finding to a severity using the classification in tool-guidance.md.

3. **Run the duplicate code finder.**
   - Use `art-dupl --type-aware --sort total-tokens -t 5 --html` for Go
   - If `art-dupl` is not installed, fall back to `jscpd`
   - See [./references/tool-guidance.md](./references/tool-guidance.md) → Go duplication

4. **Collect and classify all findings** by severity (Critical / High / Medium / Low).

5. **Distrust cached green verdicts.** Build/lint gates that cache results (buildflow result cache, golangci-lint cache, nix store hits) can serve a stale green produced before a tool upgrade — 2026-09-11 incident: a 168h-TTL cache masked 58 lint errors that only `BUILDFLOW_NO_RESULT_CACHE=1` revealed, with only a docs commit in between. After any tool upgrade, and before attributing a green gate to current code, run the gate once with caching disabled, quote the exit code (not the output tail), and note cache age alongside any green verdict.

## Output

Write a **self-contained styled HTML report** — a sorted issue dashboard.

1. **Read prior reports in the series.** List `docs/reviews/*.html` and skim the
   most recent 1-3 (TOC + findings) — cross-reference prior scans instead of
   re-reporting their known findings as new.
2. Load the shared design system: [./assets/html-report-kit/references/html-output-guide.md](./assets/html-report-kit/references/html-output-guide.md)
3. **Splice the template, never transcribe.** Write only a body fragment (top-bar through `</main>`) and inject it into [./assets/html-report-kit/assets/report-template.html](./assets/html-report-kit/assets/report-template.html) with [./assets/html-report-kit/assets/splice-report.sh](./assets/html-report-kit/assets/splice-report.sh) (`--extract` dumps the scaffold; contract: [Splice Workflow](./assets/html-report-kit/references/html-output-guide.md#splice-workflow)) — the CSS travels inside the untouched shell, so hand-transcribed drift cannot happen.
4. Write to `docs/reviews/<YYYY-MM-DD_HH-MM_code-quality-scan.html`
5. Map issues to visual components:
   - **Stat cards** for counts (total issues / critical / high / medium / low)
   - **Badge-coded table** with columns: #, Severity, File, Line, Issue, Suggested Fix
   - Sort by severity (critical first), then by file
   - Max 250 issues
6. Use `date` CLI for the filename timestamp
