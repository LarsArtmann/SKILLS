# CLI Workflow, Flag Reliability, and Verification

> Loaded on demand from [../SKILL.md](../SKILL.md). Covers every CLI flag's reported behavior, the `--no-suppress` history (broken 2026-07-21, re-verified working on the root invocation 2026-09-11), the remove-and-restore verification technique, and exit codes.

## ⚠ Verification status — read before trusting any claim below

The source feedback dated 2026-07-21 reports these flags and behaviors as **"verified"** because the original author ran them against a binary on the `golangci-lint-auto-configure` project (the tool was then called `hierarchical-errors`, now renamed to **`erraudit`**). **The original results have not been independently reproduced** because:

1. The tool was not publicly findable on GitHub, Sourcegraph, pkg.go.dev, or in `golang.org/x/tools` as of 2026-07-21.
2. The `legacyerrors` analyzer name does not appear in `golang.org/x/tools/go/analysis/passes/` or any public repository.
3. The closest public tool is Go's own `modernize` analyzer (`golang.org/x/tools/gopls/internal/analysis/modernize/cmd/modernize`), which uses a `-fix` flag rather than `lint`/`fix` subcommands and does not have a `--type legacy_as` filter.

> **Update 2026-08-02:** The tool has been renamed to `erraudit` and the `--type-aware` flag is now recommended (it was previously reported as broken). The `--enforce-go-error-family` flag is newly available. Other flag behaviors have not been re-verified against the renamed binary.
>
> **Update 2026-12-04** (live `erraudit` binary `94c25a0`): `fix` needs no flag to be type-aware — it is type-aware by design (`--type-aware` exists on `lint` only); the `fix` invocations and the flag table below were corrected to match (TODO T167).

**Treat the pre-2026-08-02 claims as hypotheses to verify against your installed `erraudit` binary.** The verification methodology below (minimal reproduction files, flag isolation, remove-and-restore) is sound and reusable regardless of which specific tool you are testing.

If you have access to the real binary, please:

1. Re-run the verification methodology below
2. Update this file with confirmed behavior
3. Remove the verification disclaimer from [../SKILL.md](../SKILL.md) and this file

If the binary does not exist publicly, the **methodology** in this file still teaches how to test any linter's flags — that part is durable.

## Table of Contents

1. [Verification status](#-verification-status--read-before-trusting-any-claim-below)
2. [The safe workflow (step by step)](#the-safe-workflow-step-by-step)
3. [Flag reliability reference](#flag-reliability-reference)
4. [Verification method for `--no-suppress`](#verification-method-for---no-suppress)
5. [How to verify `//nolint:legacyerrors` actually works](#how-to-verify-nolintlegacyerrors-actually-works)
6. [The `fix` vs `lint` inconsistency](#the-fix-vs-lint-inconsistency-and-why-fix-is-better)
7. [Exit code reference](#exit-code-reference)
8. [Practical example: full cleanup of a real codebase](#practical-example-full-cleanup-of-a-real-codebase)
9. [CI integration template](#ci-integration-template)
10. [Summary: what to trust and what not to trust](#summary-what-to-trust-and-what-not-to-trust)

---

## The safe workflow (step by step)

### Step 1: Run `fix` in dry-run mode

Run in **every directory containing a `go.mod`** — a monorepo may have multiple modules. No flag is needed — `fix` is type-aware by design (`--type-aware` exists on `lint` only; re-verified 2026-12-04):

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit fix ./...)
done
```

This shows a diff of every `errors.As` → `errors.AsType` transformation it WOULD apply. It will not touch `errors.Is` calls. Review the diff.

### Step 2: Apply the fixes

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit fix ./... --write)
done
```

This applies only the safe `errors.As` transformations. It explicitly refuses `errors.Is`:

```
No auto-fixable violations found (2 diagnostic(s) detected).
  2 advisory-only: errors.Is is not auto-fixable (value matching vs type matching).
```

This is the correct behavior. The `fix` subcommand is smarter than `lint` — it understands that `errors.Is` is value matching and should not be auto-migrated.

### Step 3: Build and test

```bash
go build ./... && go test -race ./...
```

The `errors.As` → `errors.AsType` transformation is mechanical but still changes code. Verify it compiles and tests pass.

### Step 4: Handle `errors.Is` findings manually

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit lint ./... --type-aware)
done
```

Now you see the remaining findings — all `errors.Is` advisories. For each one, use the decision tree from [./decision-tree.md](./decision-tree.md) to classify it as:

- **Sentinel match** (e.g., `io.EOF`, `context.Canceled`, `sql.ErrNoRows`, your own `var ErrFoo = errors.New(...)`) → suppress with `//nolint:legacyerrors // <reason>`
- **Type match that should use `AsType`** → migrate manually

### Step 5: For CI, use `--type-aware` (recommended) or `--type legacy_as` (fallback)

**Option A (recommended): `--type-aware`** — use if `--type-aware` correctly skips your sentinel matches:

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit lint ./... --type-aware)
done
```

**Option B (fallback): `--type legacy_as`** — if `--type-aware` still produces too many false positives:

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit lint ./... --type legacy_as)
done
```

This scopes the linter to ONLY `errors.As` findings (the high-precision diagnostic). Excludes all `errors.Is` advisories.

**Optional: `--enforce-go-error-family`** — add this flag if your project uses a structured error family to enforce type consistency.

---

## Flag reliability reference

Every flag below was originally tested on 2026-07-21 against the tool (then called `hierarchical-errors`, now renamed to `erraudit`). Results were obtained by creating a minimal reproduction file and running each flag in isolation. **The original results have not been independently reproduced against the renamed `erraudit` binary** — see the verification status at the top of this file.

> **Update 2026-08-02:** The `--type-aware` flag was previously reported broken but is now recommended — the tool has been updated. The `--enforce-go-error-family` flag is newly available. Other flag behaviors have not been re-verified.

> **Update 2026-10-16** (verified against the live `erraudit` binary in `github.com/larsartmann/wise-go`, a real Go SDK repo): three more rows verified — see the "Verified 2026-10-16" rows below. Two placement facts re-confirmed live: `//nolint:legacyerrors` suppresses ONLY when it sits on the `errors.Is` call line itself (trailing); a directive on the line above does NOT suppress. And `--enforce-generic-return` flags every `func (...) error` return (55 findings on that repo: 41 exported client methods + 14 unexported helpers) — treat as a DESIGN review flag, not a cleanup flag; repos that intentionally return the union error surface must decline it wholesale rather than "fix to zero".

> **Update 2026-12-04** (live `erraudit` binary `94c25a0`): `--type-aware` exists on `lint` only; `fix` never had the flag — it is type-aware by construction. Two `fix` invocations above, the flag table and the summary table were corrected to match (TODO T167).

### Flags that WORK

| Flag                        | Subcommand  | Behavior                                                                                                                                                                                           | Verified                                                                                             |
| --------------------------- | ----------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| `--type-aware`              | lint        | Uses type information to reduce `errors.Is` false positives on sentinel matches. **Recommended on every `lint` invocation (updated 2026-08-02).**                                                  | 2026-12-04 (live binary 94c25a0: absent from `fix --help`, present on `lint`)                        |
| `--write` (`-w`)            | fix         | Writes the fixes to disk; without it `fix` is a dry-run that only prints the diff                                                                                                                  | 2026-12-04 (live binary 94c25a0)                                                                     |
| `--type legacy_as`          | `lint`      | Filters to only `errors.As` findings. Exits 0 if none. **Fallback CI filter.**                                                                                                                     | Yes (2026-07-21)                                                                                     |
| `--enforce-go-error-family` | both        | Optional stricter mode: enforces that all errors belong to a structured error family.                                                                                                              | New (2026-08-02)                                                                                     |
| `--enforce-coded-errors`    | `lint`      | Enforces coded errors (the go-error-family coded-error contract). Combined with `--type-aware` it is the canonical clean-tree gate in wise-go.                                                     | **Yes (2026-10-16, live binary; exit 0 on the clean tree)**                                          |
| `--enforce-generic-return`  | `lint`      | Flags functions returning the `error` interface instead of a concrete error type. Fire on EVERY error-returning function (wise-go: 55 findings, all deliberate union-surface design).              | **Yes (2026-10-16, live binary; behavior verified, adoption declined in that repo)**                 |
| `tree` (subcommand)         | root        | Lists the package's flat sentinels only (NOT the full lint surface — do not mistake its output for "all errors are named").                                                                        | **Yes (2026-10-16; shows only `var ErrX error = errors.New(...)`-style sentinels)**                  |
| `--violations-only`         | `lint`      | Shows only violations, no summary. Cosmetic but works.                                                                                                                                             | Yes                                                                                                  |
| `//nolint:legacyerrors`     | source code | Suppresses the finding on that line. Recognized by both `lint` and `fix`. **Must sit ON the `errors.Is`/`errors.As` call line (trailing works); a directive on the line above does NOT suppress.** | **Yes (2026-10-16, placement A/B'd live)**                                                           |
| `--no-suppress`             | root        | Bypasses nolint suppression; surfaces suppressed findings at their lines. Audit mode by design — documented suppressions appear.                                                                   | Yes (2026-09-11, root invocation A/B on a real repo; the `lint` subcommand path is still unverified) |

### Flags that are BROKEN or INEFFECTIVE

| Flag                                      | Subcommand | Expected                                                   | Actual                                                                                                                        | Impact                                                                           |
| ----------------------------------------- | ---------- | ---------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| `-o <file>`                               | `lint`     | Write output to file                                       | File never created. Output always goes to stdout.                                                                             | Cannot redirect lint output for CI artifact collection.                          |
| `-o <file>`                               | `lint`     | Write output to file                                       | File never created. Output always goes to stdout.                                                                             | Cannot redirect lint output for CI artifact collection.                          |
| `-f <format>`                             | `lint`     | Output in json/sarif/jsonl/etc.                            | Ignored. Always outputs text format. (The main `erraudit` analysis command supports formats; the `lint` subcommand does not.) | Cannot get structured output for editor/CI integration.                          |
| `--severity-threshold error`              | `lint`     | Show only `error`-severity findings (the `errors.As` ones) | Shows `errors.Is` advisories regardless of threshold value                                                                    | Cannot use severity to filter. Use `--type-aware` or `--type legacy_as` instead. |
| `--severity error` / `--severity warning` | `lint`     | Filter by severity                                         | Both produce identical output                                                                                                 | Severity filter is non-functional.                                               |

---

## Verification method for `--no-suppress`

> **Re-verified 2026-09-11 against the current binary: the flag WORKS on the root invocation.** A/B on a real repo with two `//nolint:erraudit` directives: the default run reported 0 violations; the `--no-suppress` run surfaced exactly those two findings at their lines. Source confirms the wiring (`if !cfg.NoSuppress { SuppressViolations }`). The reproduction below (2026-07-21, `hierarchical-errors`, `lint` subcommand) **no longer fires its underlying violation on the current binary at all** — the repro is retired, not confirmed. Prefer `erraudit nolint-audit <path>` (takes a filesystem path, not `./...`) to audit directive staleness; the remove-and-restore technique below remains valid as a manual fallback and for the `lint` subcommand.

```bash
# 1. Create a file with a known violation
cat > /tmp/repro.go << 'EOF'
package main
import ("errors"; "io")
func main() {
    var err error
    if errors.Is(err, io.EOF) { _ = err } //nolint:legacyerrors // sentinel
}
EOF

# 2. Run WITHOUT --no-suppress → exits 0 (nolint suppresses it)
erraudit lint /tmp/repro.go  # EXIT: 0

# 3. Run WITH --no-suppress → should show the suppressed violation
erraudit lint /tmp/repro.go --no-suppress  # EXIT: 0 — BUG: shows nothing

# 4. Remove the nolint, run again → violation appears
# (edit the file to remove //nolint:legacyerrors)
erraudit lint /tmp/repro.go  # EXIT: 1 — violation appears
```

This proves `--no-suppress` does not disable suppression filtering.

---

## How to verify `//nolint:legacyerrors` actually works

Historically `--no-suppress` was broken (2026-07-21), so suppressions could not be audited by running the linter. As of 2026-09-11 the flag works on the root invocation, and `erraudit nolint-audit <path>` audits directive staleness directly. The **remove-and-restore technique** below remains the manual fallback (and the only option for the `lint` subcommand):

```bash
# 1. Temporarily comment out one nolint directive
# (edit the file: change //nolint:legacyerrors to //TEST-nolint:legacyerrors)

# 2. Run the linter — the violation should appear
GOEXPERIMENT=jsonv2 erraudit lint ./path/to/file.go
# Expected: the finding appears at the line where you removed the nolint

# 3. Restore the nolint directive
# (edit the file back)

# 4. Run again — should be clean
GOEXPERIMENT=jsonv2 erraudit lint ./path/to/file.go
# Expected: no output, exit 0
```

This is tedious but reliable. Do it once per nolint to confirm the linter name is correct and the directive syntax is right.

**Common mistake:** Using the wrong linter name. The suppression linter name is `legacyerrors` (lowercase, no prefix). It is not `erraudit`, not `he`, not `legacy_errors`. This name is **not documented in the README** — it is only discoverable from the `lint` subcommand help text ("Run the legacyerrors go/analysis linter").

---

## The `fix` vs `lint` inconsistency (and why `fix` is better)

The `fix` subcommand is the safer entry point because it has a built-in semantic guard that `lint` lacks:

- **`fix` knows** that `errors.Is` matches by value, not type. It refuses to auto-fix them and says so explicitly: "errors.Is is not auto-fixable (value matching vs type matching)."
- **`lint` does not know this.** It reports `errors.Is` findings at the same severity as `errors.As` findings, with a message that reads as a recommendation.

This means the two subcommands disagree on what constitutes a fixable problem. If you only use `fix`, you get safe, correct transformations. If you use `lint` and drive to zero, you will regress sentinel matches.

**Recommendation:** Use `fix` as your primary tool. Use `lint` only for the manual review of remaining `errors.Is` findings (Step 4 above) and for CI gating with `--type legacy_as` (Step 5).

---

## Exit code reference

| Scenario                                                     | Exit code |
| ------------------------------------------------------------ | --------- |
| `lint` with no violations                                    | 0         |
| `lint` with any violation (including advisory `errors.Is`)   | 2         |
| `lint` with all findings below `--severity-threshold`        | 0         |
| `fix` dry-run with fixable violations + remaining advisories | 2         |
| `fix --write` with fixes applied + remaining advisories      | 2         |
| `fix` with only advisory violations (nothing fixable)        | 0         |

Live-verified 2026-11-03 against the fixed binary (erraudit d19cca1e): `lint` exits 2 for ANY finding (violations are data, not errors — exit 1 is operational failure only), and `--severity-threshold critical` turns an advisory-only run into exit 0 with empty output. If advisories must still SURFACE while CI passes, suppress them with `//nolint:legacyerrors` or filter with `--type legacy_as`.

---

## Practical example: full cleanup of a real codebase

This example is from cleaning up `golangci-lint-auto-configure` on 2026-07-21 (as reported in the source feedback). The tool was called `hierarchical-errors` at the time — it has since been renamed to `erraudit`. Commands below show the original tool name for historical accuracy. The project had 12 findings across 6 files. **The "0% precision" claim and the specific file paths below are reproduced from the feedback and could not be independently verified.**

### Initial state

```
12 findings total:
  - 4 × "use errors.AsType instead of errors.As"      (real modernizations)
  - 8 × "consider using errors.AsType instead of errors.Is" (advisories)
```

### Step 1: `fix` dry-run

```bash
GOEXPERIMENT=jsonv2 hierarchical-errors fix ./...
```

This showed the 4 `errors.As` transformations as diffs. The 8 `errors.Is` findings were reported as "advisory-only: not auto-fixable."

### Step 2: `fix --write`

```bash
GOEXPERIMENT=jsonv2 hierarchical-errors fix ./... --write
```

Applied the 4 `errors.As` → `errors.AsType` transformations automatically. Clean, correct, included removing the redundant `var target *Type` declarations.

### Step 3: Build and test

```bash
GOEXPERIMENT=jsonv2 go build ./... && GOEXPERIMENT=jsonv2 go test -race ./...
```

All passed. The `errors.As` migrations were semantically safe.

### Step 4: Handle the 8 `errors.Is` findings manually

Each one was a sentinel match:

| File                                              | Code                                      | Classification   | Action                                          |
| ------------------------------------------------- | ----------------------------------------- | ---------------- | ----------------------------------------------- |
| `pkg/utils/retry.go:82`                           | `errors.Is(err, context.Canceled)`        | Stdlib sentinel  | `//nolint:legacyerrors // sentinel value match` |
| `pkg/errors/errors_test.go:36`                    | `errors.Is(wrapped, ErrNotGitRepository)` | Package sentinel | `//nolint:legacyerrors // sentinel value match` |
| `pkg/errors/errors_test.go:156`                   | `errors.Is(wrapped, cause)`               | Sentinel (test)  | `//nolint:legacyerrors // sentinel value match` |
| `internal/cli/cmd_configure_internal_test.go:281` | `errors.Is(err, ErrChangesNeeded)`        | Package sentinel | `//nolint:legacyerrors // sentinel value match` |

All 8 were sentinel matches. Zero were real migrations. **Precision of the `errors.Is` diagnostic on this codebase: 0%.**

### Step 5: Verify

```bash
GOEXPERIMENT=jsonv2 hierarchical-errors lint ./...  # EXIT: 0
GOEXPERIMENT=jsonv2 go test ./...                    # all pass
```

### Lessons from this cleanup

1. **Every `errors.Is` finding was a false positive.** This matches the prediction: in mature Go codebases, `errors.Is` calls are dominated by sentinel matches.
2. **The `fix` subcommand saved time and prevented regressions.** It handled all 4 real migrations correctly and refused to touch the 8 sentinel matches.
3. **The `//nolint:legacyerrors` suppression works reliably.** The linter name is undocumented but correct.
4. **`--no-suppress` could not be used to audit suppressions** because the flag was broken at the time (re-verified working 2026-09-11 on the root invocation). The remove-and-restore technique was used instead.

---

## CI integration template

```yaml
# GitHub Actions snippet — runs erraudit with --type-aware in every go.mod directory
- name: Run erraudit
  env:
    GOEXPERIMENT: jsonv2
  run: |
    find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
      (cd "$(dirname "$gomod")" && erraudit lint ./... --type-aware)
    done

# Fallback: if --type-aware still produces too many false positives,
# gate on errors.As only:
#   erraudit lint ./... --type legacy_as
#
# Optional stricter mode: add --enforce-go-error-family if your
# project uses a structured error family.

# Report all findings (including advisories) as annotations
# without failing the build
- name: Report advisory findings
  if: always()
  env:
    GOEXPERIMENT: jsonv2
  run: |
    find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
      (cd "$(dirname "$gomod")" && erraudit lint ./... --type-aware || true)
    done
```

This gates the build on `errors.As` modernizations only (high precision) while still surfacing `errors.Is` advisories as information. Do NOT gate on the full `lint` output — the false-positive rate on `errors.Is` is too high.

---

## Summary: what to trust and what not to trust

> ⚠ The trust assignments below reflect the source feedback's original claims (2026-07-21), updated for the 2026-08-02 rename to `erraudit`, the 2026-09-11 `--no-suppress` re-verification and the 2026-12-04 `--type-aware` scope. See the verification status at the top of this file.

| Feature                                               | Trust it?                                                                       |
| ----------------------------------------------------- | ------------------------------------------------------------------------------- |
| `fix` subcommand (errors.As transformations)          | **Yes** — safe, correct, refuses errors.Is                                      |
| `--type-aware` (`lint` only; recommended there)       | **Yes** — updated 2026-08-02; `fix` never had it (by design, 2026-12-04)        |
| `lint --type legacy_as`                               | **Yes** — reliable fallback filter for high-precision findings                  |
| `--enforce-go-error-family`                           | **Yes** — optional stricter mode for structured error families                  |
| `//nolint:legacyerrors` suppression                   | **Yes** — works correctly (but name is undocumented)                            |
| `lint` on errors.Is findings (without `--type-aware`) | **No** — 0% precision on real codebases. Review manually.                       |
| `--no-suppress` flag                                  | **Yes on the root invocation** — re-verified 2026-09-11 (was broken 2026-07-21) |
| `-o` / `-f` flags on `lint`                           | **No** — ignored, output always goes to stdout as text                          |
| `--severity` / `--severity-threshold`                 | **No** — does not filter errors.Is advisories                                   |
