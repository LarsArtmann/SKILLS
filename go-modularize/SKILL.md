---
name: go-modularize
description: >
  Use when the user wants to modularize a Go project, create independently versioned
  Go packages, restructure a Go project, or says "modularize", "split modules",
  "sub-modules", "go.mod per package", "multi-module", "module boundaries",
  "dependency isolation", "Go workspace", "go.work", "CQRS modularization", "break
  apart Go project", "too coupled", "Go package boundaries", "remodularize",
  "re-modularize", "merge modules", "too many modules", "over-modularized",
  "consolidate modules", "unix-style", "decompose deeper", "too few modules",
  "god-module", "god-package", "composable modules",
  "internal vs public", "should this be internal", "facade package". Splits or merges Go modules along
  sub-domain/feature seams, refining go.mod boundaries. Strongly prefers
  small, domain-shaped modules with superb boundaries and self-contained,
  composable data models; merging must earn its evidence.
metadata:
  tags: go, modularization, monorepo, multi-module, go.mod, architecture, refactoring,
    go.work, replace-directives, versioning, re-modularization, merge-modules,
    module-boundaries, internal-packages, error-types, unix-philosophy
allowed-tools: d2
---

# Go Modularize

A seven-phase workflow for finding the right Go module boundaries — splitting a
monolith into semi-independent sub-modules, merging over-split modules, or refining
existing boundaries. Each module gets its own go.mod. The process detects the current
state, proposes boundaries, subjects the proposal to brutal self-review, plans
execution with Pareto prioritization, executes step by step, and closes with a
reflection ensuring the result is superb and long-lasting.

**Load [./references/phases.md](./references/phases.md) for the detailed phase
procedures.** This file contains the decision framework, failure modes, and tooling
reference needed before and during execution. For a worked before/after example, see
[./references/example.md](./references/example.md). For patterns distilled from
production Go multi-module projects (dual go.work+replace strategy, CI verification,
error architecture, test infrastructure, curated facades over `internal/`), see
[./references/real-world-patterns.md](./references/real-world-patterns.md).

## Why This Matters

A single go.mod lets every package depend on every other package; sub-modules
turn soft coupling into compile-time boundaries (enforced interfaces,
independent versioning, faster CI, clearer ownership). This skill handles
both directions: greenfield splits at the right seams, and refining existing
multi-module setups plagued by god-packages, circular replace directives, or
test-only dependencies leaking into production go.mod files.

---

## Design Principles — Unix Philosophy for Go Modules

These principles guide every decision in this skill. When in doubt, return here.

| Principle                      | Application to Go Modules                                                                                                                                                                                                     |
| ------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Do one thing well**          | Each module has a single, clear purpose. If you cannot describe it in one sentence, the boundary is wrong.                                                                                                                    |
| **Small is beautiful**         | Prefer many small, focused modules over few large ones. A module with 2 packages is fine. A module with 20 is a red flag.                                                                                                     |
| **Domain-shaped boundaries**   | Modules own sub-domains or features (`battle/`, `voting/`), never technical layers. "All handlers" or "all storage" across every feature is a wrong seam; layers are packages inside a module.                                |
| **Composition over monoliths** | Modules compose via interfaces. Consumers import what they need, never the whole system.                                                                                                                                      |
| **Data model is the contract** | A module's exported types are its whole interface: self-contained, strongly typed, composable. No cross-domain shared types module, no union god-structs.                                                                     |
| **Thin textual interfaces**    | Go interfaces are the "pipes" of module architecture — thin, explicit, easy to inspect. Define what, not how.                                                                                                                 |
| **Mechanism, not policy**      | Core modules define _what_ (interfaces, types, domain logic). Infrastructure modules define _how_ (implementations). Never mix them.                                                                                          |
| **Fail noisily**               | Build failures at module boundaries are _good_ — they catch coupling early. Do not suppress them with `replace` hacks or clever workarounds.                                                                                  |
| **Opaque internals**           | Every module exposes a thin surface (interfaces + types). Internals are opaque, like file descriptors hide implementation. Use `internal/` to enforce this — an import wall, never an accountability wall (Visibility Tiers). |

### The Unix gate — where the decision weight lives

Principles without tests are decoration. Every proposed module must pass all
five gates. Gates 1–4 apply verbatim to packages inside a monolith (a
god-package is FM#11 at a smaller scale); gate 5 becomes "no hidden coupling
to siblings". No gate is waived by project size.

| # | Gate       | Pass condition                                                                                                                               | On failure                                          |
| - | ---------- | -------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------- |
| 1 | Purpose    | The module's responsibility is one sentence with one verb                                                                                    | Split or merge — the boundary is wrong              |
| 2 | Payoff     | Pipe payoff — a consumer composes it without siblings. Policy payoff — it advances a committed size/ownership/CI policy                      | No payoff in either currency — dissolve the seam    |
| 3 | Direction  | Dependencies run policy → mechanism: app/infra may import domain; domain imports zero infrastructure                                         | You have layering, not modules — redraw             |
| 4 | Surface    | Everything `internal/` by default; the exported contract is enumerable at a glance (pin it with a freeze test when a consumer depends on it) | Shrink the surface or extract a contract module     |
| 5 | Solo build | `GOWORK=off go build ./... && GOWORK=off go test ./...` green inside the module alone                                                        | The module is a workspace fiction — fix or merge it |

**Gate 2 evidence bar — two payoff currencies.** A boundary earns its go.mod
in one of two currencies. Both demand named, committed artifacts — not vibes.

- **Pipe payoff** — a consumer composes the module without importing any
  sibling. "Real" means the consumer exists in code today. "Credibly
  planned" means a NAMED consumer in a committed artifact — a plan row,
  ADR, issue, or TODO that states what it composes and the trigger that
  fires it (a metric, a date, a second consumer). "Someone might someday"
  is not evidence; neither is a consumer that exists only in the module's
  own tests. When the trigger lapses without the consumer appearing,
  dissolve the seam — the plan's death retires the boundary's justification.
- **Policy payoff** — the boundary measurably advances a policy the repo
  has committed to in writing: a size/complexity ceiling the containing
  module violates (a root-slim LOC policy), an ownership boundary between
  lanes with conflicting churn, or per-module CI the monolith measurably
  needs (test isolation, build time, blast radius). Note: inside a single
  module `internal/` blocks nothing between sibling packages — the
  compile-time import ban is exactly what a module boundary buys — and the
  module edge buys the same ban against every other repo with no new go.mod
  (Visibility Tiers). Evidence
  bar: name the artifact (policy doc, plan row, ADR) AND show the boundary
  advances it (root LOC drops by the candidate's size, the module maps to
  one owner, CI gains a leg). An unratified "big repos should be smaller"
  feeling is not a policy. Policy payoff decays like pipe payoff does: when
  the policy is retired, or its ceiling is already met, the boundary's
  justification is dead — re-run gate 2 before keeping a seam alive on a
  lapsed policy. And a size policy authored in the same session that
  proposes the extraction is self-ratifying, not committed: it counts only
  after an owner question ratifies it; a policy that predates the session
  in a committed artifact counts on its face.

In a single-app monorepo the only consumer is the app itself — a sibling
by definition — so pipe payoff is structurally unavailable and policy
payoff is the only live currency. Weighing only the pipe currency there
makes "nothing to extract" the only possible output at any repo size;
that is a keep-the-monolith bias wearing a gate's clothes, not direction
neutrality. Worked examples in `references/example.md` (a gate-2 failure,
its later pass, a policy-payoff carve).

A boundary that passes all five is worth its overhead at almost any project
size; one that fails is wrong at any size. Size changes how many boundaries
you can defend, never whether a given boundary is correct.

**Dissolve symmetry: a failed gate 2 blesses nothing.** Dissolving a seam is
a verdict about the seam, never about the module the candidate stays inside.
Before recording a dissolve, check the container: if the module that remains
violates a committed size policy or matches god-package shape, the dissolve
carries an FM#11 standing finding plus one owner question — ratify the
policy (policy payoff now exists; re-run gate 2 with it) or retire it and
accept the monolith on the record. "Nothing to extract" is a seam verdict;
reporting it as "nothing to do" while a god-module finding is open repeats
the retired stop-rule's failure from the other direction.

### Visibility Tiers — what each boundary actually enforces

`internal/` is one rung of a ladder, not a binary. Pick the cheapest rung
that enforces the boundary you need, then police what it cannot:

| Tier                           | Who can import it            | Enforced by          |
| ------------------------------ | ---------------------------- | -------------------- |
| Package at repo root           | anyone — de-facto public API | nothing (discipline) |
| Package under `internal/`      | this module tree only        | compiler             |
| `internal/` in a nested module | that module only             | compiler             |
| Separate module                | anyone who pins the version  | go.mod + semver      |

1. **The module edge is an import ban too.** Inside one module `internal/`
   blocks nothing between siblings (Gate 2 note) — but it blocks every
   OTHER repo. A single-consumer library cashes that in as a facade: one
   thin root package re-exporting over `internal/`, pinned by a freeze
   test. Worked example:
   [./references/real-world-patterns.md](./references/real-world-patterns.md)
   §Curated Facade over internal/.
2. **An import wall is not an accountability wall.** Nothing inside
   `internal/` complains when god-packages accrete — consumers cannot see
   them, which is exactly why they grow; agents default code INTO
   `internal/` because refactors there are consequence-free (no consumer,
   no ceremony). Pair the wall with interior gates: package-size ceilings,
   duplication/lint checks inside `internal/`, and visibility changes as
   explicit decisions. FM#14 is this failure.
3. **Pin what the compiler cannot.** Root-level packages and facades get
   no compiler protection — pin them with a parse-based freeze test (fail
   when the exported-symbol set changes without an oracle-row update in
   the same change) instead of review memory.

### Default Posture — Small, Domain-Shaped, Composable

This skill's goal state is **many small modules, each owning one sub-domain or
feature, each with a self-contained, strongly-typed data model, composing
through thin interfaces**. When the gates leave the verdict genuinely
ambiguous — evidence balanced in both directions — the tie breaks toward the
smaller module, because the costs are asymmetric: merging two modules with a
clean interface between them is mechanical (delete a go.mod, fix import
paths), while a god-module accretes coupling until it can no longer be
unwound. Splitting is the cheaper mistake to correct; under-splitting
compounds.

A tie is a precise state: gate-2 evidence exists in at least one currency
but is thin or contested — few co-changes, disputed ownership, a policy
payoff just short of its bar. Absent evidence is not a tie but a gate-2
FAIL (FM#8); the posture has no vote on a FAIL.

The tie-break decides close calls only — it is not a license to skip gate 2.
A boundary with no payoff in either currency is still FM#8 atomization, and
merging remains the right verdict whenever the evidence says so. What the
posture changes is the burden of proof: a split rides the default, a merge
must argue for itself. `grep`, `sed`, and `awk` ship together, release
together, and co-change constantly — yet merging them into one binary would
destroy their composability. **Co-change is evidence to examine, never a
verdict to merge.**

**Domain-shaped, never layer-shaped.** Module boundaries follow sub-domains
and features, never technical layers — a module holding "all handlers" or
"all storage" across every feature is a wrong seam no matter how clean its
DAG looks (Phase 1.5 in [./references/phases.md](./references/phases.md)).
Layers are packages inside a module; the feature is the module. Module names
come from the domain vocabulary, not from architecture roles.

**The data model is the contract.** A superb boundary leaves each module
owning a self-contained data model: its exported types are the whole story of
what it offers — strongly typed, impossible states unrepresentable, composable
with siblings via embedding and interfaces rather than union god-structs. A
shared `types/`/`common/` module that siblings import across multiple
sub-domains is a boundary smell: the owning modules are missing and the types
have no home. (A contract module for ONE sub-domain — the `domain/event`
pattern from [./references/example.md](./references/example.md) — is the
canonical shape, not the smell.)

Three questions replace "should I merge or split?":

1. **Decomposition depth** — Is each module at the right level of abstraction?
   A `domain/` module bundling `battle/`, `voting/`, `media/` "does one thing"
   (domain) at the wrong depth when a consumer of one sub-domain is forced to
   import another's types — that forced import is pipe evidence, grep for it.
   Conversely, a `userdto/` module with one struct is
   too deep — a boundary with no payoff in either currency.
2. **Pipe payoff** — Does the boundary let consumers import only what
   they need? If every consumer imports modules A and B together, the seam earns
   nothing. If some consume A without B, it earns its keep.
3. **Model self-containment** — Could this module's types stand alone in a
   consumer that imports nothing else from the repo? If using type `X` drags
   in an unrelated sub-domain's types, the model — not just the module — is
   entangled; redraw at the type level first, then re-run the gates.

When the evidence points to merging, merge. When it points to splitting,
split. When it whispers both ways, split.

---

## When NOT to Modularize

Modularization adds overhead — more go.mod files, more version management, more
CI complexity. But overhead prices a boundary; it does not veto one. The Unix
gate decides whether a boundary is right. These signals only decide how many
boundaries to draw now:

| Signal                       | What it actually tells you                                                                  | Action                                                                                                                                                                  |
| ---------------------------- | ------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Small project (<10 packages) | There is surface for at most one defensible boundary                                        | Draw zero or one, not five. Not a stop.                                                                                                                                 |
| No consumer variance         | Every consumer imports A and B together — no pipe payoff (the FM#8 test)                    | Redraw or dissolve — unless gate 2's policy currency covers the seam: import bans, per-module CI, and committed size policies are payoffs with zero external consumers. |
| Prototype / spike            | Seams are not stable yet — boundaries drawn now get drawn wrong                             | Defer the split; run gates 1–4 on packages now so the later extraction is mechanical.                                                                                   |
| Everything changes together  | Co-change: evidence to examine, never a verdict (see Default Posture); normal in young code | Check consumer variance before concluding anything.                                                                                                                     |

The old stop-rule ("3+ High signals → stop") is retired: it let monoliths hide
god-packages behind "too small to modularize". Staying one module is a fine
outcome — but the Unix gate applies with full force either way. A monolith with
gate-passing packages is discipline; a monolith with a god-package is FM#11
waiting to happen.

**Partial modularization** is a valid outcome. If the project only needs a `domain/` module
to decouple domain types from infrastructure, that's a good result. Not every project
needs 5+ modules.

---

## When NOT to Consolidate (and When to Split Further)

The table above governs the _initial_ split decision. The converse — should an
already-split project _merge_ modules or _split deeper_? — has its own
anti-signals. Do NOT merge when:

| Signal                                                        | Weight | Why                                                                                                                                                            |
| ------------------------------------------------------------- | ------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Some consumers import one module without the other            | High   | The boundary has pipe payoff. Merging destroys it.                                                                                                             |
| A committed size/ownership policy relies on the seam          | High   | The boundary has policy payoff — merging violates a ratified policy.                                                                                           |
| Modules share only a cross-cutting concern                    | High   | Co-change is driven by a shared dependency (timestamps, `eventtest`), not real coupling. Extract the shared concern; don't merge.                              |
| Modules are layer-shaped (`models/`, `handlers/`, `storage/`) | High   | A wrong seam, not a split to undo: merging the layers rebuilds the god module. Reorganize along sub-domains instead (see "Domain-shaped, never layer-shaped"). |
| Duplicated `replace` directives                               | —      | A go.mod hygiene problem, NOT a boundary problem. Fix in place; merging is the wrong cure (see FM#4).                                                          |
| Test-only deps leaking into production go.mod                 | —      | A hygiene problem (see FM#3). Fix in place; merging to "hide" the leak treats the symptom, not the cause.                                                      |

**The hygiene trap:** Consolidation is NEVER the right fix for duplicated
`replace` directives or test-dep leaks. Those are go.mod hygiene issues — solve
them where they live. Merging modules to paper over a hygiene defect removes a
real boundary to fix an imaginary one.

**When to split further:** A module "does one thing" but at the wrong depth
when it bundles sub-domains that could each compose independently. A `domain/`
module spanning `battle/`, `voting/`, `media/` is under-modularized if a
consumer of battle logic is forced to import voting types — forced imports
are measurable pipe evidence. With no forced imports and no committed policy
covering the seam, the sub-domains stay packages (gates 1–4 police them);
"could stand alone someday" is the "someone might someday" the gate-2
evidence bar rejects.

---

## Known Failure Modes

These are the top ways Go modularization goes wrong. Keep this catalog handy during
execution — if you hit one, the mitigation is here.

| #  | Failure                        | Cause                                                                                                                                                            | How to Detect                                                                                         | Mitigation                                                                                                                                                                                                                                                                                                                                                                                                      |
| -- | ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | **Import cycles**              | Circular deps between new modules                                                                                                                                | `go build ./...` fails with "import cycle not allowed"                                                | Enforce DAG before execution (Phase 3.2). If a cycle appears, boundaries are wrong — redraw.                                                                                                                                                                                                                                                                                                                    |
| 2  | **Transitive dep bloat**       | Module A depends on B's heavy external deps                                                                                                                      | `go mod graph` shows large dependency trees for thin modules                                          | Extract thin interface modules. Consumers depend on interfaces, not implementations.                                                                                                                                                                                                                                                                                                                            |
| 3  | **Test dep leaks**             | Test-only libs appear in production go.mod                                                                                                                       | `go mod why -m <dep>` shows only `_test.go` imports for a dep in `require` block                      | Move test helpers to separate modules. Audit each module's go.mod.                                                                                                                                                                                                                                                                                                                                              |
| 4  | **go.work / replace drift**    | `go.work` and `replace` directives disagree — go.work lists a module but replace points elsewhere, or replace is missing for a module pair that go.work resolves | `GOWORK=off go build ./...` fails in a module that builds fine with workspace                         | **Apps (never published): use both go.work AND replace directives** — go.work for development, replace for `GOWORK=off` CI and consumer builds. Keep them in sync with a CI check. **Proxy-published libraries: replaces live version-qualified in go.work, never in go.mod** (§Version Train). See [./references/real-world-patterns.md](./references/real-world-patterns.md) §Dual Strategy / §Version Train. |
| 5  | **Broken consumers**           | External import paths change without redirect                                                                                                                    | Consumer project fails to `go get` after modularization                                               | Use `go.mod` redirect tags or `// Deprecated` annotations.                                                                                                                                                                                                                                                                                                                                                      |
| 6  | **internal/ access breakage**  | Moving a package behind `internal/` blocks cross-module access                                                                                                   | `go build` fails with "use of internal package" from another module                                   | Remember: `internal/` restricts access to the _module_ tree, not just the package tree. A sub-module's `internal/` is invisible to all other modules. The reverse move breaks too: promoting an `internal/` package to root level publishes it to every importer — treat as an API addition, never a file move.                                                                                                 |
| 7  | **Error type inaccessibility** | `errors.Is`/`errors.As` fail because error types moved to a module the consumer doesn't import                                                                   | Tests pass locally (workspace provides all modules) but fail in isolation or for external consumers   | Keep **contract** errors in the interface module (domain), not in implementations. Implementation-specific errors live in the implementation module. See [./references/real-world-patterns.md](./references/real-world-patterns.md) §Error Architecture.                                                                                                                                                        |
| 8  | **Over-modularization**        | Micro-modules with no payoff in either currency — every consumer imports A and B together                                                                        | `git log --stat` shows same files changed together AND no consumer imports one without the other      | Examine the boundary — do NOT auto-merge. Merge only if no consumer benefits from the seam (see Default Posture). Co-change alone is not a verdict.                                                                                                                                                                                                                                                             |
| 9  | **Stale go.work**              | `go.work` references deleted or renamed modules                                                                                                                  | `go work sync` reports errors or `go build` fails at root                                             | Run `go work sync` after every structural change. Commit `go.work` and `go.work.sum` together per the repo's commit policy.                                                                                                                                                                                                                                                                                     |
| 10 | **Build system breakage**      | Build system references old module paths                                                                                                                         | `nix build`, `make`, or CI fails after module moves                                                   | Update build system immediately after each module move.                                                                                                                                                                                                                                                                                                                                                         |
| 11 | **Under-modularization**       | God-modules bundling unrelated sub-domains at the wrong depth                                                                                                    | One go.mod with 14+ packages; importing feature X drags in feature Y's types                          | Split along sub-domain boundaries that pass gate 2 in either currency (forced-import evidence or a committed policy). The inverse of FM#8 — "too few" is as real a failure as "too many."                                                                                                                                                                                                                       |
| 12 | **Workspace-only testing**     | Tests pass with `go.work` but fail in isolation — version mismatches, missing replace directives, or stale module references                                     | `GOWORK=off go build ./...` fails per-module but `go build ./...` at root passes                      | Test every module with `GOWORK=off` in CI. See [./references/real-world-patterns.md](./references/real-world-patterns.md) §CI Verification.                                                                                                                                                                                                                                                                     |
| 13 | **God-facade**                 | One public package aliases the whole interior; the freeze list grows without bound and internal renames fan out into facade churn                                | Exported-symbol count of the facade trends only up; every internal package has an alias in it         | Export per consumer need, not per internal package. When a second consumer wants a different slice, extract a contract module instead of widening the facade.                                                                                                                                                                                                                                                   |
| 14 | **Interior accretion**         | God-packages grow behind `internal/` where no consumer complaint can surface them ("hiding behind the wall")                                                     | Facade is thin but `internal/` packages exceed size ceilings; helpers pile up "to avoid the ceremony" | Interior gates with public-surface severity: package-size ceilings, duplication/lint checks inside `internal/`. `internal/` stays an import wall, never an accountability wall.                                                                                                                                                                                                                                 |

---

## Tooling Reference

These commands are essential for dependency analysis. Run them early and often:

| Command                     | Purpose                                                                                  |
| --------------------------- | ---------------------------------------------------------------------------------------- |
| `go mod graph`              | Show full dependency graph (direct + transitive)                                         |
| `go mod why -m <package>`   | Explain why a specific dependency exists                                                 |
| `go mod tidy`               | Clean up unused dependencies                                                             |
| `go mod verify`             | Verify downloaded modules match expected checksums                                       |
| `go vet ./...`              | Detect import cycles and other issues                                                    |
| `go list ./...`             | List all packages in the module                                                          |
| `go work sync`              | Sync go.work file with module state                                                      |
| `GOWORK=off go build ./...` | Test build without workspace — verify modules resolve without go.work                    |
| `GOWORK=off go test ./...`  | Per-module isolation testing — catches version mismatches and missing replace directives |
| `go work edit -fmt`         | Format and clean up go.work file                                                         |

For generating a visual dependency graph of internal packages only:

```bash
MODULE=$(head -1 go.mod | cut -d' ' -f2)
go mod graph | grep "^${MODULE}" | column -t -s ' '
```

### Minimum Go Versions

| Feature                                  | Go Version                                    |
| ---------------------------------------- | --------------------------------------------- |
| Multi-module workspaces (`go.work`)      | 1.18+                                         |
| `go work sync`                           | 1.22+ (earlier versions have limited support) |
| `go.work.sum` auto-management            | 1.21+                                         |
| Workspace vendor mode (`go work vendor`) | 1.22+                                         |

Before starting, check `go version` in the project. If the project's `go.mod` specifies
an older Go version, either upgrade it first or plan to use `replace` directives instead
of `go.work`.

---

## Phase Overview

The full phase procedures live in [./references/phases.md](./references/phases.md). Load
it before executing. Summary:

| Phase                        | Goal                                                                                |
| ---------------------------- | ----------------------------------------------------------------------------------- |
| **1 — Detect Current State** | Map go.mod files, classify state, assess re-modularization if needed                |
| **2 — Research & Analysis**  | Map dependencies, find coupling, audit `internal/` and error types                  |
| **3 — Draft Proposal**       | Define modules, enforce DAG, choose replace/go.work strategy, write HTML proposal   |
| **4 — Brutal Self-Review**   | Proposal-specific checklist, cross-reference with `how-to-golang`                   |
| **5 — Execution Plan**       | Pareto-tiered task list, each step independently revertable                         |
| **6 — Execute**              | One step at a time, build/test/lint after each, commit per the repo's commit policy |
| **7 — Final Reflection**     | Verify structure, independence, naming, documentation, deprecation                  |

---

## Output

All modularization artifacts go to `docs/modularization/` as **self-contained HTML files**:

| File                         | Content                                         |
| ---------------------------- | ----------------------------------------------- |
| `<date>_PROPOSAL.html`       | Full modularization proposal with all decisions |
| `<date>_EXECUTION_PLAN.html` | Step-by-step migration with impact sorting      |

Use the shared [html-report-kit](./assets/html-report-kit/references/html-output-guide.md) design system for all
output. Dependency graphs render as D2→inline SVG within the HTML.

---

## Git Workflow

Commit policy is a property of the repo, not of this skill: commit only when the repo's `AGENTS.md` or the user asks the session to commit; otherwise leave the work for the user or the repo's auto-commit mechanism.

| When                           | Action                                                                                                  |
| ------------------------------ | ------------------------------------------------------------------------------------------------------- |
| Before starting                | Ensure clean git state, create feature branch                                                           |
| After Phase 3 (proposal)       | Commit per the repo's commit policy (its `AGENTS.md` or the user's instruction) with a detailed message |
| After Phase 4 (self-review)    | Commit proposal updates per the repo's commit policy (its `AGENTS.md` or the user's instruction)        |
| After Phase 5 (execution plan) | Commit the plan per the repo's commit policy (its `AGENTS.md` or the user's instruction)                |
| After each Phase 6 step        | Commit per the repo's commit policy (its `AGENTS.md` or the user's instruction) with a detailed message |
| After Phase 7 (reflection)     | Commit documentation updates per the repo's commit policy (its `AGENTS.md` or the user's instruction)   |

Do not push unless the user explicitly requests it.

---
