# Naming Review — lintkit

**Date:** 2026-12-05
**Scope:** whole repo (2 Go files, README, docs) — 18 named identifiers reviewed
**Mode:** non-interactive (no web, no questions). Evidence order per policy: this repo → fleet census → (ecosystem precedent labeled UNVERIFIED).
**Constraint honored:** nothing was renamed; this review recommends only.

---

## Verdict

**The noun is `Finding` (plural `Findings`), not `Violation`.**

`Violation` is internally consistent and lint-clean, but it loses on all three evidence tiers:

1. The repo's own prose already speaks finding-language ("reports the problems it **finds**", lintkit.go:3) while the type says `Violation` — the codebase itself hesitates between two words for one concept.
2. The fleet census and, more decisively, the fleet's vocabulary supply chain (`go-finding` kernel library → `go-linter-sdk` → `samber-linter`) standardize on `Finding` for exactly this concept: the item a static-analysis rule produces.
3. `Violation` carries a normative framing ("a rule was broken, someone is at fault") that fits compliance analyzers, not a neutral lint engine whose results can be style nits and warnings.

Runner-up `Diagnostic` is the IDE/LSP and diagnostics-engine term; in the fleet it means environment/tracing diagnostics (BuildFlow Doctor, flight-recorder), not lint results.

---

## Evidence

### Tier 1 — This repo

- `docs/DOMAIN_LANGUAGE.md` defines `Rule`, `Target`, `Run`, and a planned `Baseline` — **the result noun is missing from the glossary entirely**. The domain's central output has no recorded name, which is why this question is open at all.
- Prose synonym drift inside the repo, one concept, three words:
  - "reports the **problems** it finds" (lintkit.go:3)
  - "collects the **results**" (lintkit.go:15)
  - `Violation` (violations.go:6)
- No serialized forms exist: no JSON/YAML tags, no reflection, no config references to the name (both files read in full). The module path `example.com/lintkit` is a placeholder, so there are no known external consumers. A future rename is cheap and contract-safe.

### Tier 2 — Fleet census

String occurrences of the term in every `docs/DOMAIN_LANGUAGE.md` under `~/projects` (depth ≤ 4). **Run date 2026-12-05** via `census-digest`'s `scripts/census.sh terms --list`. These are string counts in glossaries, not type definitions — cited as relative adoption evidence, not absolute truth.

| Term         | Files | Repos | Reading of the evidence                                                   |
| ------------ | ----- | ----- | ------------------------------------------------------------------------- |
| `Finding`    | 53    | 51    | The linter/analyzer family's house noun                                   |
| `Issue`      | 43    | 37    | Inflated by the GitHub-issue/work-item domain (crm-stage-\*, standard-bug-tracking-schema, go-cqrs-lite-issues); only partly the lint-result concept |
| `Violation`  | 26    | 24    | Compliance-flavored analyzers (erraudit: "Error Violation — a detected anti-pattern", severity "Violation priority") |
| `Diagnostic` | 25    | 22    | Observability and environment-check contexts (tracing-flight-recorder diagnostics directory, BuildFlow Doctor diagnostics engine) |
| `Problem`    | 0     | 0     | Not a fleet term                                                          |
| `Alert`      | 0     | 0     | Not a fleet term                                                          |

**Vocabulary supply chain (strongest single fact):** `go-finding` is the fleet's kernel library for exactly this concept — `type Finding struct` at go-finding/finding.go:8, glossary: "*Finding — a single issue detected by a static analysis tool — Core domain object*", plus `Report` (aggregation of one run), `Detector` (produces Findings). Its consumers inherit the noun:

- `go-linter-sdk` (this repo's closest sibling): "The SDK depends on go-finding for the output types (`Finding`, `Report`, `Severity`, `Detector`...)".
- `samber-linter`: machine format is "structured contracts: `--json` (go-finding report)".
- `go-structure-linter`: `LintResult` carries an "optional finding.Report".

If lintkit ever feeds the fleet's lint pipeline, its output will be translated into `finding.Finding` at the boundary. Naming the native type `Violation` guarantees a permanent Violation→Finding translation layer for no benefit.

**Semantic counterpoint, recorded honestly:** `Violation` is the right word where the *breach* is the point (policy, compliance, erraudit). lintkit's `Rule` already carries the norm; the result only needs to say "the rule found this", which is `Finding`. Keeping the judgment in `Rule` and neutrality in the result also leaves room for informational/warning severities later.

### Tier 3 — Ecosystem precedent (UNVERIFIED in this run)

Non-interactive run: no sources were fetched. From model knowledge only, treat as **unverified**: staticcheck and gopls report "diagnostics" (LSP `Diagnostic`); Semgrep and Detekt say "findings"; PMD, Checkstyle, and CodeNarc say "violations"; ESLint says "problems"; golangci-lint's result type is "Issue". The ecosystem is genuinely split, so it cannot settle this — the fleet evidence above is what does. A future interactive pass can verify these claims against upstream docs before relying on them.

---

## Naming Glossary (repo inventory)

| Code Name                      | Kind                  | File:Line          | Verdict                                                          |
| ------------------------------ | --------------------- | ------------------ | ---------------------------------------------------------------- |
| `Rule`                         | type (struct)         | lintkit.go:4       | Good. Matches fleet lint vocabulary (go-linter-sdk rule IDs)      |
| `Target`                       | type (struct)         | lintkit.go:10      | Good                                                             |
| `Violation`                    | type (struct)         | violations.go:6    | **Rename candidate → `Finding`** (see Verdict)                    |
| `Violations`                   | type ([]Violation)    | violations.go:13   | Rename candidate → `Findings`                                     |
| `Run`                          | func                  | lintkit.go:16      | Good — verb, honest, returns the run's output                     |
| `Violations.CountViolations`   | method                | violations.go:16   | **Stutters with receiver** — `v.CountViolations(r)` reads "violations count violations". → `Findings.Count(rule)` |
| `ReportViolations`             | func                  | violations.go:27   | Fine at package level (`lintkit.ReportViolations`); becomes `ReportFindings` under the rename |
| `Rule.Name`                    | field (string)        | lintkit.go:5       | Good                                                              |
| `Rule.Check`                   | field (func)          | lintkit.go:6       | Good                                                              |
| `Target.Path` / `Target.Content` | fields (string)     | lintkit.go:11-12   | Good — domain-aligned                                             |
| `Violation.Rule`               | field (string!)       | violations.go:8    | **Precision trap** — name promises a `Rule` (the struct), holds a string. → `RuleName` (or hold the type) |
| `Violation.Target`             | field (string!)       | violations.go:9    | Same trap; also ambiguous whether it holds a path or display name → `TargetPath`/`TargetLabel` (open point 5) |
| `Violation.Message`            | field (string)        | violations.go:10   | Good — standard lint vocabulary                                   |
| `out`                          | local (Run)           | lintkit.go:17      | Acceptable idiom                                                  |
| `v`, `n`                       | receiver, counter     | violations.go:16-22 | Acceptable                                                       |
| `x`                            | loop var              | violations.go:18, 28 | **Low** — single-letter non-index (`i/j/k` are for indices). → `f`/`finding` |
| `vs`                           | local (README)        | README.md:6        | **Low** — non-universal abbreviation → `findings`                 |

## Findings by Category

| Severity | Category         | Issue                                                                 | Better name / fix (not applied)                     |
| -------- | ---------------- | --------------------------------------------------------------------- | --------------------------------------------------- |
| Medium   | Domain alignment | Result noun `Violation` splits from fleet house noun `Finding`; three in-repo synonyms (Violation / "problems" / "results") | `Finding` / `Findings` everywhere, incl. file `violations.go` → `findings.go` |
| Medium   | Domain alignment | Glossary gap: result noun absent from `docs/DOMAIN_LANGUAGE.md`       | Add a `Finding` row after the noun is ratified      |
| Medium   | Precision        | `Violation.Rule` / `Violation.Target` are `string` fields named after struct types | `RuleName`, `TargetPath` (or hold the real types)   |
| Medium   | Precision        | `CountViolations` method redundant with receiver type                  | `Findings.Count(rule string)`                       |
| Low      | Clarity          | `x` loop variable, `vs` README variable                               | `finding`, `findings`                               |

**Strengths to preserve:** honest verbs (`Run`, `Check`, `Count*`, `Report*`); no Manager/Handler/Impl/Base/I-prefix anywhere; consistent internal usage of the noun; `Message` field matches lint conventions; zero issues from `go vet`, `golangci-lint run`, and the naming-smells detector.

---

## Rename Cost Assessment (if `Finding` is ratified later)

Safe and cheap: placeholder module path (no published consumers), no tests, no serialization tags, no reflection, no config references. Mechanical scope: 2 type names, 2 function/method names, 1 file name, 2 doc-comment words, 2 README/local variables, plus the glossary row. Recommended to pair with the `RuleName`/`TargetPath` field decision (open point 5) so the struct is settled once.

## Open Points

1. **Ratification** — this review recommends `Finding`; the owner decides. Nothing was renamed.
2. **Data-model question, out of naming scope** — whether lintkit should adopt `go-finding`'s `Finding`/`Report` types wholesale (severity, position, confidence) instead of its 3-string struct. That is a `data-model-review` question; the naming decision above does not depend on it.
3. **`Issue` census caveat** — the 43/37 count is partly GitHub-issue-domain noise, judged from repo names and sampled glossaries, not an exhaustive read of all 37 glossaries. It does not change the verdict (Finding also beats it outright).
4. **Ecosystem claims** are unverified model knowledge (Tier 3); verify interactively before citing them anywhere durable.
5. **`Violation.Target` semantics** — path vs display label cannot be determined from the code; needed before choosing the future field name.
6. `docs/DOMAIN_LANGUAGE.md` was intentionally left untouched (review-only run); its missing `Finding` row is the first follow-up after ratification.
