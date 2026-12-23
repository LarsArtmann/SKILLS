# Report contract (`libs-report/v1`)

Every report under `<project>/docs/review/libs/` starts with a YAML frontmatter header; this file defines that header, the tiers and verdicts it carries, and the name of the report file.
The skill text, the templates, the sub-agents and `scripts/libs.sh` follow this contract: the model writes the judgment keys, the script stamps and validates the evidence keys.

## Contents

- [Tier and sweep set](#tier-and-sweep-set)
- [Verdicts](#verdicts)
- [Header schema](#header-schema)
- [Freshness](#freshness)
- [Slug rule](#slug-rule)

## Tier and sweep set

Decide the tier first: it fixes the report size, the verdict keys and the required header keys.

- **Imported**: an import line of a `.go` file of the project names a package of the module, or a `require` line of a `go.mod` of the project names the module.
- **Scan scope**: `.go` files outside `vendor/` and outside `_test.go` files; every `go.mod` at most two levels deep (`<project>/go.mod`, `<project>/<dir>/go.mod`).
- **Nested modules**: a package path belongs to the module with the longest matching path, so an import of `httputil/server_timing` does not count for `httputil`.
- **Signal**: the project hand-writes a capability the library exports (a hand-rolled retry loop is the signal for go-retry).
- **Declared**: the `STACK.md` of the project names the library, as chosen foundation or as deliberately excluded.

| Tier | Rule                                                                 | Report                                                           |
| ---- | -------------------------------------------------------------------- | ---------------------------------------------------------------- |
| A    | Imported.                                                            | Full report with the coverage ledger.                            |
| B    | Not imported, but a signal fires or `STACK.md` declares the library. | Adoption case; ends in CANDIDATE, NOT-ADOPTED or NOT-APPLICABLE. |
| C    | Not imported, no signal, not declared.                               | Stub with at most 40 filled lines, no verdict, no scores.        |

Sweep set, the libraries that get a file:

1. The 32 libraries the prompt names (their 35 entries are the table in [Slug rule](#slug-rule)), whatever their tier.
2. Every `meta`-tagged first-party library with a signal (`meta` is the inventory CLI of the `project-meta` repository; tagged means the inventory lists the repository with a tag).
3. Every library that `STACK.md` declares.
4. No other library gets a file: every other tagged library gets one line in the index, `docs/review/libs/README.md`.

The tier rule wins over the sweep set: a first-party library the project imports gets its tier A file even when no list above names it.

## Verdicts

Write one verdict word; the table gives its meaning and the tiers allowed to use it.

| Verdict        | Meaning                                                                                                                     | Tier |
| -------------- | --------------------------------------------------------------------------------------------------------------------------- | ---- |
| USED           | The project imports the library and relies on it, but `STACK.md` does not name it.                                          | A    |
| ADOPTED        | The project imports the library and `STACK.md` names it as the chosen tool.                                                 | A    |
| UNDERUSED      | The project imports the library and still hand-writes a capability it exports.                                              | A    |
| NOT-ADOPTED    | The report argues against keeping (tier A) or taking (tier B) the library; the body states the reason and the flip trigger. | A, B |
| NOT-APPLICABLE | The library's domain does not exist in the project, so there is nothing to adopt.                                           | B    |
| CANDIDATE      | The project does not import the library, a signal fires, and the report proposes the adoption.                              | B    |

- Flip trigger: the condition that would change the verdict; every tier A and B report states it in the body.
- Tier C reports carry no verdict and no scores: omit `verdict`, `score_leveraged` and `score_applicable`.
- A tier B report carries `score_leveraged: 0` and counts in `score_applicable` the capability rows that would apply.

## Header schema

Write the header as the YAML frontmatter between two `---` lines at the top of `<project>/docs/review/libs/<slug>.md`: `contract` plus 19 data keys, 20 keys in total.

| Key                     | Written by | Required for | Format and meaning                                                                                                                                                                                         |
| ----------------------- | ---------- | ------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `contract`              | model      | A, B, C      | The constant `libs-report/v1`; `check` rejects any other value.                                                                                                                                            |
| `module`                | model      | A, B, C      | The exact Go module path the report covers, sub-module precise and with its major-version suffix: `github.com/larsartmann/httputil/server_timing`, never the parent when a sub-module is imported.         |
| `slug`                  | model      | A, B, C      | `module` under the [slug rule](#slug-rule); equals the file name without `.md`; the script recomputes it.                                                                                                  |
| `tier`                  | model      | A, B, C      | `A`, `B` or `C` by the tier table; `check` rejects tier A for a module that is not imported and tier B or C for a module that is imported.                                                                 |
| `verdict`               | model      | A, B         | One word of the [verdict table](#verdicts).                                                                                                                                                                |
| `score_leveraged`       | model      | A, B         | Integer: the applicable capability rows the project leverages.                                                                                                                                             |
| `score_applicable`      | model      | A, B         | Integer, at least `score_leveraged`: the capability rows that apply to the project. The adoption score is `100 * score_leveraged / score_applicable` when it is above 0, derived on read and never stored. |
| `exports_total`         | model      | A            | Integer: exported top-level declarations of the imported packages, the rows of the coverage ledger.                                                                                                        |
| `exports_used`          | model      | A            | Integer, at most `exports_total`: the ledger rows the project references.                                                                                                                                  |
| `lib_tag`               | script     | A, B, C      | Newest semver tag of the library repository at stamp time (`v0.9.0`); `none` when it has no tag.                                                                                                           |
| `lib_api_hash`          | script     | A            | 64 lowercase hex characters: sha256 of the `go doc -all` output of the imported packages.                                                                                                                  |
| `consumer_imports_hash` | script     | A            | 64 lowercase hex characters: sha256 of the sorted import lines that name the module.                                                                                                                       |
| `consumer_files_hash`   | script     | A            | 64 lowercase hex characters: sha256 of the importing files at stamp time.                                                                                                                                  |
| `consumer_head`         | script     | A            | 40 lowercase hex characters: commit of the project at stamp time; provenance only.                                                                                                                         |
| `reviewed_at`           | script     | A, B, C      | RFC 3339 timestamp with zone offset (`2026-12-22T14:31:05+01:00`), written at stamp time.                                                                                                                  |
| `modules`               | model      | A            | YAML list of the consumer modules that import or require the library, spelled as in the `module` line of their `go.mod`.                                                                                   |
| `issues`                | model      | A, B         | YAML list of the URLs of the issues filed from the findings; `[]` when there are none.                                                                                                                     |
| `review_of`             | model      | optional     | Path or URL of the deeper HTML report that this file summarizes.                                                                                                                                           |
| `supersedes`            | model      | optional     | 40 lowercase hex characters: the commit that last changed the body this report replaces.                                                                                                                   |
| `status`                | model      | A, B, C      | `complete` or `partial`; `partial` when a template section or the coverage ledger is still open.                                                                                                           |

- Stamp time is the moment the script writes the evidence keys.
- The model fills the judgment keys (tier, verdict, scores, coverage counts, issues) and the identity keys (`contract`, `module`, `slug`, `modules`, `review_of`, `supersedes`, `status`); the script writes the evidence keys (`lib_tag`, `lib_api_hash`, `consumer_imports_hash`, `consumer_files_hash`, `consumer_head`, `reviewed_at`) and validates every key of the table.
- Write one key per line in table order, as a plain scalar or a block list; omit a key that the tier does not require instead of writing it empty.
- `check` fails a report with a missing or invalid key: it is a draft, and the index does not count it.

Example: the complete header of a tier A report (values illustrative):

```yaml
---
contract: libs-report/v1
module: github.com/larsartmann/go-retry
slug: go-retry
tier: A
verdict: ADOPTED
score_leveraged: 9
score_applicable: 12
exports_total: 21
exports_used: 10
lib_tag: v0.9.0
lib_api_hash: 020188226a201959bd0c2cd73445ffc3cc784e41742d3b373ac04e9b0ff77dec
consumer_imports_hash: 10d3cc32e6c6a0d1b43c39f8835f38ad84371868b357ad55806a23e79f04f9b6
consumer_files_hash: 5a8382a47fbab5c0bb884aa3066cfdea024c60827669146219e59f5f79981aba
consumer_head: 49967dae6f8cd264dadf883d0a74014bc85bff7c
reviewed_at: 2026-12-22T14:31:05+01:00
modules:
  - github.com/LarsArtmann/acme-api
issues:
  - https://github.com/LarsArtmann/acme-api/issues/87
review_of: docs/review/libs/go-retry.html
supersedes: 9f72fc450cf5440aa4952b4587db58f7946c1415
status: complete
---
```

## Freshness

Freshness answers one question: does the header still describe the code? `check` recomputes both sides and reports the first state whose condition holds.

| Side     | Recomputed now                                                                                                                                                            | Compared with                            |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------- |
| Library  | The newest tag; the sha256 of the `go doc -all` surface of the imported packages.                                                                                         | `lib_tag`, `lib_api_hash`                |
| Consumer | The sha256 of the sorted import lines; the diff since `consumer_head`, kept to added or removed lines that call the library's package qualifiers (`retry.` for go-retry). | `consumer_imports_hash`, `consumer_head` |
| Fallback | When `consumer_head` is gone (no ancestor of HEAD after a rebase or a force push), the sha256 of the importing files replaces the diff.                                   | `consumer_files_hash`                    |

| State            | Condition                                                                                            | Action                                                     |
| ---------------- | ---------------------------------------------------------------------------------------------------- | ---------------------------------------------------------- |
| STALE-LIB        | The tag or the API hash differs.                                                                     | Diff the library surface, then update the coverage ledger. |
| STALE-IMPORTS    | The import lines hash differs.                                                                       | Recount the imports and the coverage ledger.               |
| STALE-USAGE      | The imports are unchanged, but the filtered diff has at least one line.                              | Re-read the changed call sites.                            |
| UNREACHABLE-BASE | `consumer_head` is gone and the files hash differs: the usage changed and the diff cannot say where. | Rebuild the usage evidence.                                |
| FRESH            | Nothing differs.                                                                                     | Keep the report as it is.                                  |

- Commit SHAs are provenance only, never compared with HEAD. Measured on 2026-12-22: go-retry got 119 commits in 30 days and the project nextd 164, with 0 new tags on go-retry.
- A comparison of HEAD with `consumer_head` would report every report stale within hours (164 commits in 30 days is one every 4.4 hours), whatever the commits changed.
- Tier B and C reports carry no consumer keys: `check` compares their `lib_tag` only.

## Slug rule

Take the module path, drop the host and the owner (`github.com/larsartmann/`, whatever the case), drop a trailing major-version segment (`/v2` and up), lowercase the rest and turn every `/` into `-`.
The slug is the file name of the report (`<slug>.md`) and survives a major bump: `github.com/larsartmann/cmdguard/v5` gives `cmdguard`, `github.com/LarsArtmann/go-business-rules/v2` gives `go-business-rules`, `github.com/larsartmann/go-cqrs-lite/event/v4` gives `go-cqrs-lite-event`.

The 35 prompt entries and their slugs (module paths as the local checkouts declare them, 2026-12-23):

| #  | Prompt entry               | Module                                                                        | Slug                                                                  |
| -- | -------------------------- | ----------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| 1  | `go-error-family`          | `github.com/larsartmann/go-error-family`                                      | `go-error-family`                                                     |
| 2  | `go-idempotency`           | `github.com/larsartmann/go-idempotency`                                       | `go-idempotency`                                                      |
| 3  | `go-retry`                 | `github.com/larsartmann/go-retry`                                             | `go-retry`                                                            |
| 4  | `go-business-rules`        | `github.com/LarsArtmann/go-business-rules/v2`                                 | `go-business-rules`                                                   |
| 5  | `go-etag`                  | `github.com/larsartmann/go-etag`                                              | `go-etag`                                                             |
| 6  | `httputil`                 | `github.com/larsartmann/httputil`                                             | `httputil`                                                            |
| 7  | `httputil/server_timing`   | `github.com/larsartmann/httputil/server_timing`                               | `httputil-server-timing`                                              |
| 8  | `httputil/endpoints`       | `github.com/larsartmann/httputil/endpoints`                                   | `httputil-endpoints`                                                  |
| 9  | `go-codec`                 | `github.com/larsartmann/go-codec`                                             | `go-codec`                                                            |
| 10 | `go-sse`                   | `github.com/larsartmann/go-sse`                                               | `go-sse`                                                              |
| 11 | `go-htmx`                  | `github.com/larsartmann/go-htmx`                                              | `go-htmx`                                                             |
| 12 | `go-datastar`              | `github.com/larsartmann/go-datastar`                                          | `go-datastar`                                                         |
| 13 | `go-atomic-write`          | `github.com/larsartmann/go-atomic-write`                                      | `go-atomic-write`                                                     |
| 14 | `go-filewatcher`           | `github.com/larsartmann/go-filewatcher/v2`                                    | `go-filewatcher`                                                      |
| 15 | `go-daemon`                | `github.com/LarsArtmann/go-daemon`                                            | `go-daemon`                                                           |
| 16 | `go-output`                | `github.com/larsartmann/go-output`                                            | `go-output`                                                           |
| 17 | `go-health`                | `github.com/larsartmann/go-health`                                            | `go-health`                                                           |
| 18 | `go-health-dashboard`      | `github.com/larsartmann/go-health-dashboard`                                  | `go-health-dashboard`                                                 |
| 19 | `go-aichat`                | `github.com/larsartmann/go-aichat`                                            | `go-aichat`                                                           |
| 20 | `go-rating`                | `github.com/larsartmann/go-rating`                                            | `go-rating`                                                           |
| 21 | `go-birthday`              | `github.com/larsartmann/go-birthday`                                          | `go-birthday`                                                         |
| 22 | `go-credentials-store`     | `github.com/larsartmann/go-credentials-store`                                 | `go-credentials-store`                                                |
| 23 | `cmdguard`                 | `github.com/larsartmann/cmdguard/v5`                                          | `cmdguard`                                                            |
| 24 | `templ-components/**`      | Every sub-module, for example `github.com/larsartmann/templ-components/htmx`. | `templ-components-<sub-module>`, for example `templ-components-htmx`. |
| 25 | `go-appkit/appshell`       | `github.com/larsartmann/go-appkit/appshell`                                   | `go-appkit-appshell`                                                  |
| 26 | `go-appkit/**`             | Every sub-module, for example `github.com/larsartmann/go-appkit/config`.      | `go-appkit-<sub-module>`, for example `go-appkit-config`.             |
| 27 | `go-cqrs-lite/**`          | Every sub-module, for example `github.com/larsartmann/go-cqrs-lite/event/v4`. | `go-cqrs-lite-<sub-module>`, for example `go-cqrs-lite-event`.        |
| 28 | `cqrs-htmx/**`             | Every sub-module, for example `github.com/larsartmann/cqrs-htmx/health/v4`.   | `cqrs-htmx-<sub-module>`, for example `cqrs-htmx-health`.             |
| 29 | `go-finding`               | `github.com/larsartmann/go-finding`                                           | `go-finding`                                                          |
| 30 | `go-finding/toolsdk`       | `github.com/larsartmann/go-finding/toolsdk`                                   | `go-finding-toolsdk`                                                  |
| 31 | `linter-autoconfigure-sdk` | `github.com/larsartmann/linter-autoconfigure-sdk`                             | `linter-autoconfigure-sdk`                                            |
| 32 | `go-policy-dsl`            | `github.com/larsartmann/go-policy-dsl`                                        | `go-policy-dsl`                                                       |
| 33 | `go-dag-app`               | `github.com/larsartmann/go-dag-app`                                           | `go-dag-app`                                                          |
| 34 | `go-linter-sdk`            | `github.com/larsartmann/go-linter-sdk`                                        | `go-linter-sdk`                                                       |
| 35 | `go-compliance`            | `github.com/larsartmann/go-compliance`                                        | `go-compliance`                                                       |

A `/**` wildcard names every sub-module of its repository: write one report per sub-module the project imports, with `module` and `slug` from the sub-module path.
The parent entry gets no report of its own unless the project imports the root module.

Four file names exist today for `httputil/server_timing`. The script reads each as the report of the canonical slug; a new sweep writes the canonical name only:

| Existing file name       | Canonical slug           |
| ------------------------ | ------------------------ |
| `httputil-server-timing` | `httputil-server-timing` |
| `httputil-server_timing` | `httputil-server-timing` |
| `server_timing`          | `httputil-server-timing` |
| `server-timing`          | `httputil-server-timing` |
