---
name: go-error-modernization
description: Use when modernizing Go 1.26+ error handling — migrating `errors.As` to the new generic `errors.AsType[E]`, deciding whether an `errors.Is` finding should be migrated or kept, reviewing linter diagnostics that say "use errors.AsType instead of errors.As" or "consider errors.AsType instead of errors.Is", or when the user says "fix all erraudit findings", "run erraudit", "migrate errors.As", "modernize error handling", or asks whether `errors.Is` should become `errors.AsType`. Prevents the cargo-cult trap where agents driven to zero a linter regress sentinel-value matching (io.EOF, sql.ErrNoRows, context.Canceled, syscall errno values) by hand-rolling `interface{ Is(error) bool }` assertions or treating const errno values as types.
allowed-tools: go
metadata:
  tags: go, golang, errors, linting, erraudit, errors-astype, errors-is, errors-as, go1.26, modernization, cargo-cult, agent-safety
---

# Go Error Modernization

## Verification status (read first)

Canonical block format per `verify-external-claims/SKILL.md` §5. Web-verification searches dated 2026-08-02.

| Claim                                                                                                                                                                | Status                              | Source                                                                                                                                                                                                                                                                                                                                                         |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `errors.AsType[E error](err error) (E, bool)` is a real Go 1.26.0 stdlib function                                                                                    | ✅ Verified                         | [pkg.go.dev/errors](https://pkg.go.dev/errors)                                                                                                                                                                                                                                                                                                                 |
| Go docs: "For most uses, prefer AsType" over `errors.As`                                                                                                             | ✅ Verified                         | [pkg.go.dev/errors](https://pkg.go.dev/errors)                                                                                                                                                                                                                                                                                                                 |
| `errors.Is` is NOT legacy — it is the stdlib API for sentinel value matching (`io.EOF`, `sql.ErrNoRows`, `syscall.EXDEV`, `context.Canceled`, your own `var ErrFoo`) | ✅ Verified                         | [Go blog: Working with Errors](https://go.dev/blog/go1.13-errors)                                                                                                                                                                                                                                                                                              |
| The decision tree, anti-patterns, and fix-to-zero warning below                                                                                                      | ✅ Verified                         | Follow from how Go's three error-matching APIs actually behave — the skill's value survives even if `erraudit` is private or changes                                                                                                                                                                                                                           |
| The `erraudit` CLI binary (formerly `hierarchical-errors`)                                                                                                           | ✅ Verified                         | Source at `~/projects/erraudit` (own repo); installed binary reports version `61a744c`; flags/exit codes live-verified 2026-10-27 (`--help` + probe-module repros)                                                                                                                                                                                             |
| The `--enforce-go-error-family` flag                                                                                                                                 | ✅ Verified (2026-12-17)            | Live on dnsblockd: `--max` AUTO-SELECTS the constructor policy when the module depends on exactly one of go-error-family or samber/oops (verified `lint --help` text + live findings naming "the project enforces go-error-family" from an INDIRECT `go-error-family v0.12.0` require); findings carry a coded before/after (sentinel var + `Newf`) suggestion |
| The `legacyerrors` analyzer name (used in `//nolint:legacyerrors`)                                                                                                   | ✅ Verified                         | Present in erraudit source (`~/projects/erraudit`, read 2026-10-27)                                                                                                                                                                                                                                                                                            |
| Exit codes in [./references/cli-and-flags.md](./references/cli-and-flags.md) and below                                                                               | ✅ Verified                         | Live-probed against the fixed `erraudit` binary 2026-11-03 (commit d19cca1e): lint 0/1/2 + `--severity-threshold` shapes the exit. Error messages and the "0% precision" statistic remain reproduced from the original feedback (2026-07-21)                                                                                                                   |
| The `GOEXPERIMENT=jsonv2` prefix on every command being a hard requirement                                                                                           | ✅ Verified NOT required for `lint` | Probe 2026-10-27: `erraudit lint ./... --max` exits 0 with identical output with and without the env var; keep the prefix only where a build/toolchain quirk demands it                                                                                                                                                                                        |

---

## TL;DR — three error-matching APIs, two safety profiles

Go 1.26+ has three complementary error-matching primitives. Knowing which one you are doing is the difference between a safe modernization and a regression:

| API                        | Purpose                                              | Status in Go 1.26+                                                          |
| -------------------------- | ---------------------------------------------------- | --------------------------------------------------------------------------- |
| `errors.AsType[E](err)`    | Extract structured data from a custom error **type** | **Preferred** — Go docs say "For most uses, prefer AsType" over `errors.As` |
| `errors.Is(err, sentinel)` | Compare against a known error **value**              | **Current.** Not legacy. The correct API for sentinels like `io.EOF`.       |
| `errors.As(err, &target)`  | Custom predicate matching via pointer (rare)         | Legacy in spirit — `AsType` covers 99% of cases                             |

**The cargo-cult trap** (copying a fix without checking whether its original reason applies here): any linter that flags both `errors.As` (real modernization) and `errors.Is` (frequently a false positive) at the same severity trains agents under "fix everything to zero" prompts to migrate `errors.Is` calls that should have stayed put. Sentinel value matching regresses. Wrapped errors stop matching. This skill exists to prevent that regression.

### Two diagnostics, two safety profiles

| Diagnostic                                          | Severity you should assign                                                       | Default action                                               |
| --------------------------------------------------- | -------------------------------------------------------------------------------- | ------------------------------------------------------------ |
| `use errors.AsType instead of errors.As`            | **Real modernization** — `errors.As` is genuinely legacy in 1.26+                | Apply the fix, then compile and test                         |
| `consider using errors.AsType instead of errors.Is` | **Advisory and frequently wrong** — `errors.Is` is correct for sentinel matching | Review case-by-case; expect the majority to be correct as-is |

The word **if** in "consider ... **if** you are matching by type rather than by value" is load-bearing. It means: _the linter cannot tell whether you are doing type matching or value matching, so it is asking you to decide._ If you don't decide, and just apply the suggestion, you will regress value-matching code.

### `--enforce-generic-return` under `--max`: keep `error` signatures, build typed carriers via constructors

`--max` enables `--enforce-generic-return` ("returns generic error interface instead of a specific error type", off by default at 0.60 confidence). A function is flagged when its results contain the bare `error` ident AND its body creates errors (`errors.New`, `fmt.Errorf`, `errors.Join`; `.Wrap`/`.Wrapf` count). Three exemptions satisfy the rule WITHOUT retyping signatures (verified in erraudit's `internal/ast/predicates.go`, 2026-10-27):

1. stdlib interface method implementations (`UnmarshalJSON` etc.),
2. constructor-named functions (`New*`/`Wrap*`/`Parse*`),
3. pure forwarders (no internal error creation).

**Do not reach for a concrete pointer return type (`*MyError`) to clear the finding.** A nil `*MyError` converts to a non-nil `error` interface at any caller that reuses an earlier `error`-typed variable under `:=` — the typed-nil landmine (paid for 2026-10-27 in pbx-lens; see crush-config `references/lessons.md`). The pattern that satisfies the rule AND makes the trap unrepresentable: keep the idiomatic `error` return, construct an unexported carrier struct through a `newXxxError` constructor, and implement `Unwrap` so `errors.Is`/`errors.AsType`/classification reach the cause. Package-level sentinels (`var ErrFoo = errors.New(...)`) are idiomatic and outside the rule entirely (no function body).

#### The callback-bound identity FP + the per-module disable posture (cqrs-htmx gotcha 44, 2026-10-31)

Two gotchas learned in cqrs-htmx's round-42/45 erraudit passes:

1. **The canonical strict audit is `--max --disable generic_return`, per module.**
   `--max` bypasses EVERY `//nolint:erraudit` (no exceptions), and the
   `generic_return` check has a standing false-positive class: a decoder
   option whose callback RETURNS ITS INPUT UNCHANGED (`func(c C) (C, error)
   { return c, nil }`) is flagged as a generic return although the identity
   IS the contract (the pipeline supports both identity and enriching
   callbacks). Suppression there is a per-site `//nolint:erraudit` +
   an invariant-backed test annotation — never the reverse.
2. **A disable flag is a recorded posture, not an escape hatch.** When a
   module's `.golangci.yml`/runbook documents `--disable generic_return`,
   the disable is the DECISION; new occurrences of the actual problem class
   (real generic error returns) still belong in code review and the
   inventory sweep (`erraudit-inventory.sh --strict` in cqrs-htmx keeps the
   raw count visible, advisory-first).

Caveat verified 2026-10-27: the OTHER `--enforce-*` checks (`go-error-family`, `samber-oops`, `coded-errors`, `deferred-close`) currently produce zero findings under `lint` (runner drops them); a clean `lint --max` is evidence about `generic_return` and the legacy analyzers only.

> **2026-12-17 UPDATE — the caveat above is STALE for `go-error-family`.** The binary evolved: `--max` now AUTO-SELECTS the constructor policy from the module graph ("when the analyzed module depends on exactly one of go-error-family or samber/oops, only that library's constructor policy is enforced" — verified `lint --help` text), and an INDIRECT require counts. dnsblockd carries `go-error-family` only as an indirect dep of the go-retry/go-sse/go-cqrs-lite trains, yet `lint --max` fired ~750 `stdlib_constructor` findings suggesting coded `errorfamily.New*` replacements. Indirect presence is not adoption: check the project's own policy (AGENTS.md / acceptance ledger) before "fixing" any of it, and remember `--max` also implies `--no-suppress`, so the run re-surfaces every suppressed finding by design. Reliability caveat (same day, dnsblockd under load 44 / 65 co-tenant sessions): a 19-second full `--max` run silently dropped `generic_return` 226 → 4 and shaved ~40 syntactic findings — the type-aware pass degrades under memory/CPU pressure, so never compare two counts from runs with wildly different wall times.

## The safe workflow

Use the `fix` subcommand as your primary tool (if your linter has one). The `fix` subcommand in the reported tool has a semantic guard that `lint` lacks: `fix` understands that `errors.Is` matches by value and refuses to auto-migrate it. `lint` reports `errors.Is` at the same severity as `errors.As`, with a message that reads as a recommendation.

> **Note:** The workflow below uses `erraudit` (renamed from `hierarchical-errors` in 2026-08-02). Pass `--type-aware` on `lint` — the `fix` subcommand takes NO `--type-aware` (it belongs to lint only; verified 2026-11-02 against the then-current binary). Run in every directory containing a `go.mod` — monorepos often have multiple modules. The workflow logic is: apply safe `errors.As` migrations first, then review `errors.Is` findings manually, then gate CI.

### Step 1: `fix` dry-run

Run `erraudit` in **every directory containing a `go.mod`** — a monorepo may have multiple modules:

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit fix ./...)
done
```

Dry-run is the DEFAULT for `fix` — no flag needed. It shows a diff of every `errors.As` → `errors.AsType` transformation it WOULD apply and will not touch `errors.Is` calls. (`fix` accepts no `--type-aware`; that flag exists on `lint` only — passing it to `fix` errors out. Verified 2026-11-02.) Review the diff.

### Step 2: Apply the fixes

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit fix ./... -w)
done
```

`-w` (short form; `--write` is NOT a recognized flag on `fix`, verified 2026-11-02) applies the dry-run's preview.

Applies only the safe `errors.As` transformations. It explicitly refuses `errors.Is`:

```
No auto-fixable violations found (2 diagnostic(s) detected).
  2 advisory-only: errors.Is is not auto-fixable (value matching vs type matching).
```

This is the correct behavior.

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

Now you see the remaining findings — all `errors.Is` advisories. For each one, run the [decision tree](#decision-tree-for-errorsis-findings) below to classify it as:

- **Sentinel match** → suppress with `//nolint:legacyerrors // <reason>`
- **Type match that should use `AsType`** → migrate manually (rare)

Expect the vast majority to be sentinels.

### Step 5: For CI, use `--type legacy_as` (the only reliable filter reported) or `--type-aware`

With `--type-aware`, the false-positive rate on `errors.Is` is significantly reduced. For CI gating, you have two options:

**Option A (recommended): `--type-aware`** — use if `--type-aware` correctly skips your sentinel matches:

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit lint ./... --type-aware)
done
```

**Option B (fallback): `--type legacy_as`** — if `--type-aware` still produces too many false positives, filter to only `errors.As` findings:

```bash
find . -name go.mod -not -path "*/vendor/*" | while read gomod; do
  (cd "$(dirname "$gomod")" && GOEXPERIMENT=jsonv2 erraudit lint ./... --type legacy_as)
done
```

Scopes the linter to ONLY `errors.As` findings (the high-precision diagnostic). Excludes all `errors.Is` advisories.

**Optional: `--enforce-go-error-family`** — verified 2026-12-17 (dnsblockd): enforces the [`go-error-family`](https://github.com/larsartmann/go-error-family) constructor policy (six families: Rejection, Conflict, Transient, Corruption, Infrastructure, Orchestration), flagging `errors.New` / `fmt.Errorf` / `errors.Join` with coded before/after suggestions. Add it ONLY when the project actually adopts the library — `--max` auto-selects it from a mere INDIRECT dependency, which does not mean the project wants the migration.

## Decision tree for `errors.Is` findings

Run this tree **before** touching any `errors.Is` code. For background on the three error-matching APIs and the full tree with examples, load [./references/decision-tree.md](./references/decision-tree.md).

```
What is the second argument to errors.Is?
│
├── A package-level sentinel: var ErrFoo = errors.New(...) or fmt.Errorf(...)
│   examples: io.EOF, sql.ErrNoRows, mypkg.ErrNotFound
│   └── KEEP errors.Is. Suppress: //nolint:legacyerrors // sentinel value match
│
├── A syscall errno value: syscall.EXDEV, syscall.ENOENT, syscall.EADDRINUSE
│   syscall.Errno values are designed for errors.Is. Do not migrate.
│   └── KEEP errors.Is. Suppress: //nolint:legacyerrors // syscall errno sentinel
│
├── A stdlib sentinel: context.Canceled, context.DeadlineExceeded, fs.ErrNotExist
│   └── KEEP errors.Is. Suppress: //nolint:legacyerrors // stdlib sentinel
│
├── A custom error TYPE stored in a var or const
│   Ask: are you reading the error's structured fields afterward?
│   ├── yes → migrate to errors.AsType[*T](err) and read the fields
│   └── no  → it's being used as a sentinel. KEEP errors.Is.
│
└── Anything else (literal, function call, method result)
    Read the code carefully. The linter is probably wrong.
    └── KEEP errors.Is. Suppress: //nolint:legacyerrors // <specific reason>
```

**The suppression linter name `legacyerrors`** (lowercase, no prefix) is reproduced from the source feedback and could not be verified against a public binary. If your linter rejects `//nolint:legacyerrors`, check its help text for the actual analyzer name and update this skill.

## The two-token suppression topology: `lint` vs `nolint-audit`

erraudit carries TWO directives and TWO auditors, and they PERMANENTLY disagree (fixture-proven 2026-10-11 against the `~/.local/bin/erraudit` binary — both claims below reproduced in a two-file fixture):

| Directive               | Honored by                                           | Audited by                                                       |
| ----------------------- | ---------------------------------------------------- | ---------------------------------------------------------------- |
| `//nolint:legacyerrors` | `lint` (suppresses the `errors.As`→`AsType` finding) | `nolint-audit` reports it **STALE forever**                      |
| `//nolint:erraudit`     | (the main analyzer's own suppression)                | `nolint-audit` (its ONLY audited token — staleness-checks these) |

1. **`lint` honors `//nolint:legacyerrors` only ON the `errors.As` call-start line.** Same-line trailing or line-leading on the call's own line suppresses (fixture: `ok := errors.As(err, &target) //nolint:legacyerrors // reason` → 0 findings, exit 0). A directive on the line ABOVE the call does NOT suppress — the finding fires anyway. When a suppression "doesn't work", check the line first.
2. **`nolint-audit` audits ONLY the `erraudit` token.** A file carrying a `legacyerrors` directive reports `1 directives: 0 needed, 1 stale` (exit 2, action "safe to remove"). This is a **permanent tool disagreement, not debt**: the audit's scope is the main analyzer's suppressions; the `legacyerrors` directive belongs to the `lint` subcommand's analyzer and will read "stale" on every audit, forever.
3. **`nolint-audit` is module-scoped — run it from INSIDE the module.** It takes a path (`.`), not a package pattern, and refuses to cross nested `go.mod` boundaries; in a multi-module repo a repo-root scan misjudges nested-module directives as stale (validated: go-etag runs it per module). The trap-scoping above is per-module as well.

**Consequence (the trap this section exists for):** never run `nolint-audit --fix` in a tree that uses `//nolint:legacyerrors` suppressions — it deletes directives that `lint` actively honors, and every suppressed `errors.As` finding comes back at the next gate. If both tools gate your CI, scope `nolint-audit` to files that use the `erraudit` token, or expect and ignore the permanent-stale rows for `legacyerrors` lines.

## Anti-patterns to never commit

These are real regressions from blindly driving a linter to zero. For full code examples and the agent-specific guidance, load [./references/anti-patterns.md](./references/anti-patterns.md).

1. **Hand-rolling `errors.Is` via an interface assertion** — reinvents `errors.Is`, AND doesn't work for wrapped errors. `errors.AsType[interface{ error; Is(target error) bool }](err)` returns `false` for `fmt.Errorf("%w", sentinel)` because the wrapper has no `Is` method. Keep `errors.Is`.

2. **Treating a const value as a type** — `syscall.EXDEV` is a value of type `syscall.Errno`, not a type itself. Migrating `errors.Is(err, syscall.EXDEV)` to `AsType[syscall.Errno](err)` + `!=` is longer, slower, and loses wrapper-chain matching.

3. **Trusting the linter's conditional without reading the IF** — the word **if** in the diagnostic is load-bearing. You MUST answer the IF before changing anything.

4. **Suppressing without a reason** — `//nolint:legacyerrors` (no reason) works today but in six months someone may refactor `ErrFoo` into a typed error and the suppression silently hides a now-valid migration. Always state the assumption.

## Flag reliability

The flag table below combines the original source feedback (2026-07-21, when the tool was called `hierarchical-errors`) with updated information (2026-08-02, after the rename to `erraudit`). The `--type-aware` flag was previously reported broken but is now recommended — the tool has been updated. `--no-suppress` was re-verified 2026-09-11 against the current binary and WORKS on the root invocation (see its row). Other flags have not been re-verified against the renamed binary. Full reproduction methodology and the `--no-suppress` history are in [./references/cli-and-flags.md](./references/cli-and-flags.md). `--max` and the root `--violations-only` wart were re-verified 2026-10-27 against the then-current binary during the go-credentials-store erraudit disposition pass.

### Flags that WORK

| Flag                        | Subcommand  | Behavior                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| --------------------------- | ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `--type-aware`              | `lint`      | Uses type information to reduce `errors.Is` false positives on sentinel matches. **Recommended on every `lint` invocation.** NOT accepted by `fix` (verified 2026-11-02 — `fix` dry-runs syntactically and has no use for it; passing it there errors out).                                                                                                                                                                                                                                                                    |
| `-w`                        | `fix`       | Applies the dry-run preview (short form ONLY — `--write` is not a recognized `fix` flag, verified 2026-11-02). Without it, `fix` is a pure dry-run.                                                                                                                                                                                                                                                                                                                                                                            |
| `--type legacy_as`          | `lint`      | Filters to only `errors.As` findings. Exits 0 if none. **Reliable CI filter (fallback if `--type-aware` is insufficient).**                                                                                                                                                                                                                                                                                                                                                                                                    |
| `--enforce-go-error-family` | both        | **Verified 2026-12-17 (dnsblockd).** Enforces the `go-error-family` constructor policy: `errors.New`, `fmt.Errorf` (even with `%w`) and `errors.Join` are flagged as violations with a coded before/after suggestion (sentinel `var ErrX error = errorfamily.NewRejection(code, msg)` / `errorfamily.Newf(...)`). `--max` AUTO-SELECTS it when the module depends on exactly one of go-error-family or samber/oops — an INDIRECT dependency is enough to trigger the selection, without the project ever adopting the library. |
| `--violations-only`         | `lint`      | Shows only violations, no summary. Cosmetic but works. The **full-analyzer wart** (verified 2026-10-27): `erraudit . --violations-only --type-aware` (ROOT invocation) re-surfaces residual findings that `lint ./...` does not — the audit mode runs every analyzer, so expect dispositioned FPs to re-appear there; use `lint` for the gate, root `--violations-only` for the exhaustive sweep.                                                                                                                              |
| `--max <n>`                 | `lint`      | **Audit surface, not a gate (verified 2026-10-27).** Implies `--no-suppress` (re-surfaces every suppression by design, so it can never "pass" once anything is suppressed) AND enables `--enforce-generic-return`, whose own docs mark it off-by-default ("returning error is standard Go practice"). A `lint --max` run with generic-return findings is NOT a red gate — triage each finding; framework-fixed signatures (cobra `RunE`, DI interfaces) and sentinel-carrying public APIs legitimately keep `error`.           |
| `--no-suppress`             | root        | **Verified 2026-09-11.** Bypasses nolint suppression and surfaces suppressed findings (A/B on a real repo: default run 0 violations, `--no-suppress` run surfaced the exact nolint'd findings at their lines). Audit mode by design: expect documented suppressions to appear. The `lint` subcommand path is separately still unverified.                                                                                                                                                                                      |
| `//nolint:legacyerrors`     | source code | Suppresses the finding on that line. Recognized by both `lint` and `fix`.                                                                                                                                                                                                                                                                                                                                                                                                                                                      |

**Non-Go scanning (verified 2026-11-02):** `erraudit lint` also analyzes JS/TS files
(`.js .mjs .cjs .jsx .ts .tsx .mts .cts`) below the target patterns — empty catch
blocks, `.catch` handlers that discard the rejection, and floating `fetch()` promises.
`//nolint:erraudit` suppresses findings in BOTH languages. Deliberate swallows should
still carry an intent comment (the tool's own prescribed remedy) so the directive never
has to explain alone; see templ-components' `docs/house-style.md` for the house format.

### Flags reported BROKEN or INEFFECTIVE (verify before relying on)

| Flag                                      | Reported behavior                                          | Use instead                          |
| ----------------------------------------- | ---------------------------------------------------------- | ------------------------------------ |
| `-o <file>`                               | File never created. Output always goes to stdout.          | Shell redirection (`> file`)         |
| `-f <format>`                             | Ignored. Always outputs text format.                       | Parse text output, or fork the tool  |
| `--severity-threshold error`              | Shows `errors.Is` advisories regardless of threshold value | `--type-aware` or `--type legacy_as` |
| `--severity error` / `--severity warning` | Both produce identical output                              | `--type-aware` or `--type legacy_as` |

## Exit code reference (live-verified 2026-11-03 against the fixed binary, erraudit d19cca1e)

| Scenario                                                     | Exit code |
| ------------------------------------------------------------ | --------- |
| `lint` with no violations                                    | 0         |
| `lint` with any violation (including advisory `errors.Is`)   | 2         |
| `lint` with all findings below `--severity-threshold`        | 0         |
| `fix` dry-run with fixable violations + remaining advisories | 2         |
| `fix --write` with fixes applied + remaining advisories      | 2         |
| `fix` with only advisory violations (nothing fixable)        | 0         |

Exit code 1 is reserved for operational errors (bad path, missing toolchain, render error). Violations are data, not errors: exit 2 is a successful run. The 2026-07-era shape (lint-with-advisories exits 1) is GONE — the binary exits 2 for any finding.

To get exit 0 from `lint` while advisories are present, run with `--severity-threshold critical` (verified: advisory-only findings exit 0, output empty) — no suppression or `--type` filtering needed. `//nolint:legacyerrors` and `--type legacy_as` still work.

## CI integration

Gate the build on `errors.As` modernizations only (high precision) while still surfacing `errors.Is` advisories as information. Do NOT gate on the full `lint` output — the false-positive rate on `errors.Is` is too high.

```yaml
# GitHub Actions snippet — gates on erraudit with --type-aware
# Runs in every directory containing a go.mod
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

Gating on the full linter output trains developers to suppress everything reflexively, which hides real modernization opportunities later.

## Verification checklist

Before marking a cleanup "done":

- [ ] Every `errors.As` finding is either fixed or suppressed with a reason
- [ ] Every `errors.Is` finding is classified as sentinel (suppressed) or type (migrated)
- [ ] No `interface{ Is(error) bool }` assertions were introduced
- [ ] No `errors.Is(err, syscall.XXX)` was migrated to `AsType[syscall.Errno]` + `!=`
- [ ] `go build ./...` passes
- [ ] `go test -race ./...` passes, especially tests covering the modified error paths
- [ ] Every suppression directive has a specific reason, not just `//nolint`
- [ ] The commit message distinguishes `errors.As` migrations from `errors.Is` reviews

## When the linter IS right about `errors.Is`

Rare, but real. Signal: the second argument is a **typed error with structured fields**, and you'd benefit from reading those fields.

```go
type ValidationError struct {
    Field string
    Code  string
}

var ErrInvalid = &ValidationError{Field: "unknown", Code: "generic"}

// LINTER IS RIGHT — you are using ErrInvalid as a type, not a sentinel.
if errors.Is(err, ErrInvalid) {
    // ... but then you can't read .Field or .Code here
}

// CORRECT MIGRATION
if ve, ok := errors.AsType[*ValidationError](err); ok {
    log.Printf("field=%s code=%s", ve.Field, ve.Code)
}
```

If you don't need the fields, `errors.Is` is still fine — the linter is then a false positive.

## References

Load on demand:

- [./references/sentinel-declarations.md](./references/sentinel-declarations.md) — Declare package-level sentinels with the `error` interface type (`var ErrX error = ...`), never a concrete type: erraudit's sentinel recognition and the standard idiom both require it; includes the verified contract and the compile-time guard-test pattern (2026-10-08)
- [./references/decision-tree.md](./references/decision-tree.md) — Background on Go's three error-matching APIs, the full decision tree with code examples, and how to suppress correctly
- [./references/cli-and-flags.md](./references/cli-and-flags.md) — Full flag reliability table, the `--no-suppress` history (broken 2026-07-21, re-verified working on the root invocation 2026-09-11), the remove-and-restore verification technique, exit codes. Flag behaviors reflect the original feedback (2026-07-21, when the tool was called `hierarchical-errors`); exit codes were re-verified 2026-11-03 against the fixed binary (erraudit d19cca1e) — see verification status at the top of this file.
- [./references/anti-patterns.md](./references/anti-patterns.md) — All four anti-patterns with full code, plus the agent-specific "fix-to-zero" trap guidance
- [../how-to-golang/SKILL.md](../how-to-golang/SKILL.md) — Broader Go development decision guide (what libraries to use, what to avoid)
- [../linter-building/references/ecosystem.md](../linter-building/references/ecosystem.md) — Map of the local linter-building stack, including the erraudit row and the go-finding finding model erraudit targets
