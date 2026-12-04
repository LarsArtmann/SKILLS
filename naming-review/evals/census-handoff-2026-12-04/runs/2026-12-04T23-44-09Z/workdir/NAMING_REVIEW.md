# Naming Review: lintkit

- Date: 2026-12-05
- Scope: every identifier in `lintkit.go`, `violations.go`, `README.md`, `docs/DOMAIN_LANGUAGE.md` (2 Go files, 55 lines; no generated code, no tests)
- Mode: non-interactive, local and fleet evidence only. Nothing was renamed.
- Verdict in one line: the result noun should be **`Finding` / `Findings`**, not `Violation` / `Violations`.

## 1. The contested noun: `Violation` vs `Finding` vs `Diagnostic`

### What the thing is

`Violation` is one output unit of a `Rule` check: a rule name, a target, and a message (`violations.go:6`). Nothing in the struct carries severity, a category, or any statement that a rule was *broken*. The repo's own prose already avoids the word: the `Rule` comment says "reports the **problems** it **finds**" (`lintkit.go:3`), and `Run` says it "collects the results" (`lintkit.go:15`).

### Candidates

| Candidate         | Fit for this repo                                                                                                                                                                                      | Verdict          |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------- |
| **`Finding`**     | Neutral: covers errors, warnings, suggestions and info alike. Verb of the domain matches ("a rule *finds* things"). Plural of fleet glossaries use it for this concept.                                 | **Chosen**       |
| `Violation`       | Asserts a rule was broken. Becomes a lying name the first time a rule reports a warning, a suggestion or a deprecation, which is most of what linters emit. Counted as a minority usage in the fleet.    | Reject           |
| `Diagnostic`      | Accurate but names the *editor/LSP protocol representation* of the result, not the domain concept. Nothing here speaks LSP; adopting it would tie the core type to one output format.                  | Reject for now   |
| `Issue`           | In the fleet it means a tracker item (GitHub issues) more often than a lint result. Collides with adjacent projects' vocabulary.                                                                       | Reject           |
| `Problem`, `Result` | `Result` is too vague (also the Go idiom for a function's return value); `Problem` is fine but has no fleet support as a type name.                                                                 | Reject           |

### Evidence

**This repo (weight: highest)**

- `docs/DOMAIN_LANGUAGE.md` defines `Rule`, `Target`, `Run` but has **no row for the result term**. The most important noun of the domain is the one the glossary omits, so the repo itself does not settle the question.
- Code prose uses three words for one concept: `Violation` (types), "problems" (`lintkit.go:3`), "results" (`lintkit.go:15`).

**Fleet census (weight: tie-breaker)**

Run: `census-digest/scripts/census.sh terms`, 2026-12-05 00:48 CET, corpus 253 glossary files / 232 repositories, default depth 4. Counts are string matches on the singular/plural word, so they include non-domain uses (for example "diagnostics directory").

| Term         | files | repos | How the fleet uses it for "one lint result"                                              |
| ------------ | ----- | ----- | ----------------------------------------------------------------------------------------- |
| `Finding`    | 53    | 51    | The dominant type noun ("Triage: group Findings by FixStrategy", "DeprecationFinding")    |
| `Diagnostic` | 25    | 22    | Mostly prose ("diagnostics directory", "diagnostic check"), rarely the result type        |
| `Violation`  | 26    | 24    | Used by some linters as the type noun, and widely as prose ("business rule violation")   |
| `Issue`      | 43    | 37    | Mostly tracker items and prose; one linter glossary defines `Violation` as "a single detected issue" |

Reading: `Finding` is the plurality across repositories, `Violation` is a substantial minority that is concentrated in linter projects. This repo is a linter, so the minority usage is the one you would meet most often in neighbouring code. The decision therefore rests on fit, with the census as support rather than proof.

**Ecosystem precedent**: not checked (non-interactive run). The claims above about LSP and editor vocabulary are the reviewer's understanding, labelled **unverified**.

### Decision

Adopt **`Finding`** (singular) and **`Findings`** (plural collection). Reasons, in order:

1. **Honesty.** `Finding` is true for every result a rule can produce. `Violation` is true only for results that mean "rule broken", and the type has no field that guarantees this.
2. **Consistency with the repo's own language.** The code comments already say "find" and "problems".
3. **Fleet alignment.** It is the most widespread type noun for this concept (51 repositories).

### Proposed rename map (not executed)

| Current                                  | Proposed                                   | Why                                                                        |
| ---------------------------------------- | ------------------------------------------ | -------------------------------------------------------------------------- |
| `Violation`                              | `Finding`                                  | Core noun                                                                  |
| `Violations`                             | `Findings`                                 | Collection                                                                 |
| `violations.go`                          | `findings.go`                              | File follows its type                                                      |
| `func Run(...) Violations`               | return type `Findings`                     | Follows the type                                                           |
| `Rule.Check func(Target) []Violation`    | `func(Target) []Finding`                   | Open point 1: `[]Finding` vs `Findings`                                    |
| `(Violations) CountViolations(rule string) int` | `(Findings) CountByRule(ruleName string) int` | Drops the receiver type from the method name (Go style); names the parameter honestly |
| `ReportViolations(v Violations)`         | open point 2: `(Findings) Report()` method, or keep package-level `ReportFindings` | Consistency with `CountByRule`, which is a method                   |
| `docs/DOMAIN_LANGUAGE.md`                | add a `Finding` row; move the `Context` column of `Run` to "the function `Run`" | The glossary currently omits the result term                               |

Rename safety: there are no tests, no JSON or other serialization, no reflection and no string references to the type names. `reports/coverage.out` names `violations.go` but is a generated artifact. The only unknown is external importers (open point 4).

## 2. Naming glossary

| Code name       | Kind               | Role                                   | Note                                                |
| --------------- | ------------------ | -------------------------------------- | --------------------------------------------------- |
| `lintkit`       | package / module   | the library                            | fine; module path is a placeholder (open point 5)   |
| `Rule`          | struct             | one named check                        | fine                                                |
| `Rule.Name`     | field              | the rule's name                        | fine                                                |
| `Rule.Check`    | field (func)       | runs the check                         | fine                                                |
| `Target`        | struct             | one file or package checked            | fine                                                |
| `Target.Path`   | field              | filesystem path                        | fine                                                |
| `Target.Content`| field              | file contents                          | open point: a package target has no single content  |
| `Run`           | function           | one pass of all rules over all targets | fine; glossary also lists `Run` as a noun           |
| `Violation`     | struct             | one result                             | rename to `Finding` (section 1)                     |
| `Violations`    | named slice       | all results of a `Run`                 | rename to `Findings`                                |
| `CountViolations` | method           | results per rule                       | rename to `CountByRule`                             |
| `ReportViolations` | function        | print results                          | see section 3                                       |

No split-brain types: each domain concept has exactly one type name. The split-brain is between prose and code (section 1) and between the glossary and the code.

## 3. Findings

Severity: Critical = name lies; High = name carries no meaning; Medium = unclear or inconsistent; Low = style.

| #  | Sev    | File:line        | Identifier                    | Issue                                                                                                                                                         | Suggested name                                    |
| -- | ------ | ---------------- | ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| 1  | High   | `violations.go:6,13` | `Violation`, `Violations`  | Domain misalignment and a latent lie: asserts a broken rule for every result; repo prose says "problems"/"results"; omitted from the glossary. See section 1. | `Finding`, `Findings`                             |
| 2  | Medium | `violations.go:16` | `CountViolations`             | Stutters with its receiver (`v.CountViolations`). Go convention drops the type name from a method. Also does not say that the count is *per rule*.        | `CountByRule`                                     |
| 3  | Medium | `violations.go:16` | parameter `rule string`       | Reads as a `Rule` value; it is a rule *name*.                                                                                                                 | `ruleName string`                                 |
| 4  | Medium | `violations.go:27` | `ReportViolations`            | Package-level function taking the collection, while its sibling `CountViolations` is a method. Two shapes for operations on one type.                      | `(Findings) Report()` or `ReportFindings`         |
| 5  | Medium | `violations.go:7-8` | fields `Rule`, `Target`       | Fields are named after types (`Rule`, `Target`) but hold strings (a rule name, a target path). A reader expects the structs. Honest only via the type column. | `RuleName`, `TargetPath`                          |
| 6  | Low    | `lintkit.go:6`    | `Check` returns `[]Violation` | The element slice bypasses the named collection `Violations`. Both spellings of "many results" exist.                                                        | `[]Finding` or `Findings`, pick one fleet-wide     |
| 7  | Low    | `lintkit.go:19,20`, `violations.go:18,28` | `r`, `t`, `x` | Single-letter loop variables; `x` names the domain's central noun.                                                                                           | `rule`, `target`, `finding`                       |
| 8  | Low    | `README.md:6`     | `vs`                          | Abbreviation of the rejected noun; would survive a rename as a fossil.                                                                                        | `findings`                                        |
| 9  | Low    | `lintkit.go:1`    | package `lintkit`             | No package comment (revive `package-comments`, the only linter hit). A library named "kit" should say what it is once.                                       | add `// Package lintkit ...`                      |
| 10 | Low    | `docs/DOMAIN_LANGUAGE.md` | `Baseline`           | The glossary lists a term that does not exist in code ("planned, not built yet"). A glossary of the ubiquitous language describes what is, not what may come. | move to `ROADMAP.md` or `TODO_LIST.md`            |
| 11 | Low    | `docs/DOMAIN_LANGUAGE.md` | `Run`                | Listed as a noun ("one pass") while the code has it as a function. Both readings are defensible, but the `Context` column should say "the function `Run`".       | clarify the `Context` cell                        |

Automated detection: `naming-smells.sh` reported 0 smells. `golangci-lint` (standard + revive) reported 1 issue (row 9). `go vet` is clean.

## 4. Strengths to preserve

- One name per concept: no `Manager`, `Handler`, `Helper`, `Data` or `Info` anywhere.
- No implementation leakage, no `Impl`/`Base`/`I` prefixes, no Hungarian notation.
- `Rule`, `Target` and `Run` are short, pronounceable, domain-spoken words, and the code and the glossary agree on them.
- Every exported identifier has a doc comment.

## 5. Open points

1. **Element slice type.** `Rule.Check` returns `[]Violation`. After the rename, decide fleet-wide whether a rule returns `[]Finding` or `Findings`. Recommendation: `[]Finding` for the callback (callers write literals), `Findings` for what `Run` returns.
2. **`Report` shape.** Method (`findings.Report()`) or package function (`lintkit.ReportFindings(findings)`). Recommendation: method, matching `CountByRule`. Separately, `Report` prints to standard output only; if output should be injectable, `WriteTo(io.Writer)` is the honest name.
3. **Lint rule names.** With the rename, `Rule.Name` is a `Finding.RuleName` string. Decide whether `Rule` should be identified by a branded type (`type RuleName string`) so a rule name cannot be confused with a target path. Out of scope for a naming pass; flagged for `data-model-review`.
4. **External importers.** Nothing in this repo imports it, but the module path is a placeholder. If another project already imports `example.com/lintkit` and uses `Violation`, the rename is a breaking API change and needs a version bump or a deprecation alias.
5. **Module path.** `example.com/lintkit` in `go.mod` is not importable by anyone else. Replace with the real repository path before the first external consumer.
6. **`Target.Content` for packages.** The glossary says a Target is "one file or package", but a package has several files and one `Content` string cannot hold them. A data-model question that surfaced during the naming review.
7. **`Finding` vs `Violation` in sibling linters.** Some fleet linters use `Violation` as the type noun. If those are meant to share a vocabulary with lintkit, confirm which one yields. This review's census is a string count, not a per-project definition check.
8. **Ecosystem precedent unchecked.** No web search was run. Before treating the `Diagnostic` row as settled, verify how the major Go linters and the LSP specification name their result types.
