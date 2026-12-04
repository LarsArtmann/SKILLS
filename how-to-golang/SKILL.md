---
name: how-to-golang
description: Use this skill when writing Go code, choosing Go libraries, setting up a Go project, reviewing Go dependencies, or when the user asks about Go best practices, Go library choices, banned Go libraries, Go architecture patterns, Go project structure, Go domain types, Go DI patterns, Go testing strategy, Go security, Go performance, or says "how to golang", "go policy", "go stack", "go libraries", "go architecture", "go code style", "go rules", "go testing", "go security", "type alias", "type definition", "type X = Y", "alias vs definition", or any Go development question. Also use when reviewing go.mod for banned dependencies. A decision guide for WHAT to use, not HOW. Distinct from linter-building (authoring linters — this is general Go policy) and from box-level Go build/cache INFRA (GOCACHE/GOMODCACHE, cache disks, toolchain provisioning — host-config territory; "Go performance" means application/library choices, never build-infrastructure).
metadata:
  tags: go, golang, libraries, architecture, policy, banned, decisions, testing, security, performance, rules
allowed-tools: bash view edit grep go
---

# How to Golang

Decision guide for Go development. Tells WHAT to use, not HOW.
For HOW, read the library docs.

## Principles

- **Errors as values** — no panics in library code
- **Type safety first** — make impossible states unrepresentable
- **Composition over inheritance** — always
- **Generated over handwritten** — sqlc, templ, govalid for boilerplate
- **Observability built-in** — OpenTelemetry from day one (services); for reusable libraries: nil-default hooks, never a telemetry dependency

## Process

Starting a NEW project and choosing a whole foundation (which of the LarsArtmann first-party libs + third-party libs to build on)? That orchestration belongs to the `stack-selection` skill — it discovers first-party candidates from the `meta` inventory and consults THIS skill for the third-party policy below. This skill is the per-decision policy, not the selection loop.

When working on a Go project:

1. Check `go.mod` against the banned libraries list — load [./references/banned-libraries.md](references/banned-libraries.md) and verify no banned dependencies are present. This catches security CVEs and deprecated packages before they cause problems.
2. Verify the project uses the required stack — load [./references/required-libraries.md](references/required-libraries.md) and confirm the project aligns. If a required library is missing, suggest adoption.
3. For domain types (IDs, Email, Money, etc.), use `go-branded-id` (branded IDs) + `go-composable-business-types` (Email, Money, bounded, ...) — load [./references/domain-types.md](references/domain-types.md) for the branded ID pattern and type catalog. Never use primitive strings for domain identifiers.
4. For implementation patterns (DI, config, logging, CLI, testing, HTTP API), follow the canonical patterns — load [./references/key-patterns.md](references/key-patterns.md).
5. For project structure, code style, and architecture patterns — load [./references/architecture.md](references/architecture.md).
6. For testing strategy (TDD, integration, E2E, property-based, load, snapshot) — load [./references/testing-strategy.md](references/testing-strategy.md). Minimum 80% coverage; use Ginkgo/Gomega for BDD, real databases for integration, go-snaps for snapshots.
7. For security (auth, API security, encryption, OWASP, container hardening) — load [./references/security.md](references/security.md). Never roll your own auth; run `gosec` + `govulncheck` in CI.
8. For development rules (latest Go version, clean root, performance first, observability) — load [./references/rules.md](references/rules.md).
9. For performance tuning (GOMAXPROCS economics, measuring the concurrency knee, container CPU quotas, GC knobs, cache-aware data layout, sync contention, IO/network/DB tuning, NUMA) — load [./references/performance-tuning.md](references/performance-tuning.md).
10. For engineering philosophy (why behind the rules, from real-world experience) — load [./references/philosophy.md](references/philosophy.md).
11. After editing any Go snippet or example file in this skill — run `how-to-golang/scripts/check-snippets.sh`. It parses every ```` ```go ```` block in SKILL.md and references/*.md plus the `references/<topic>-NN/main.go` examples with `gofmt -e`; exit 1 is a real guide defect (a failing block containing `...` is a deliberate placeholder, counted as a skip).

## Decision Trees

### Choosing an ID type

- External system mandates UUID → `google/uuid`
- DB primary key → `oklog/ulid` (sortable, better index performance)
- URL-safe public identifier → `sixafter/nanoid`
- Event log / time-ordered → `segmentio/ksuid`
- Domain entity with compile-time safety → `go-branded-id`'s `id.ID[Brand, V]`

### Choosing alias vs definition

- Same type under a new name (branded IDs like `type UserID = id.ID[...]`, re-exports, gradual refactors) → type **alias**: `type X = Y` — identical type, keeps all methods and assignability
- Distinct type with compile-time safety (domain primitives like `type Email string`) → type **definition**: `type X Y` — new type, does NOT inherit the underlying type's methods
- Extending a foreign type with your own methods → **embed** it — you cannot add methods to an alias, and a definition strips the underlying type's methods
- Diagnostic: conversions like `Middleware(other.Middleware(...))` everywhere → definition where alias fits; `Email` accepting any string → alias where definition fits
- Full comparison table, five compiler-verified nuances, and common-mistake examples → [./references/domain-types.md](references/domain-types.md#type-alias--vs-type-definition-no-)

### Choosing a cache

- In-memory, single process → `maypok86/otter/v2`
- Anything else is banned (ristretto, bigcache, go-cache, freecache, hashicorp/lru)

### Choosing a validation library

- Struct validation with code generation → `sivchari/govalid` (zero allocations)
- API request validation → Huma struct tags
- Everything else is banned (go-playground/validator, ozzo, zog, asaskevich)

### Choosing a GLEIF LEI library

- LEI checksum/format validation → in-domain mod-97-10 (whole 20-char code mod 97 == 1, no "00" append) with shared test vectors
- LEI registry lookup/freshness → stdlib GET `api.gleif.org/api/v1/lei-records/{lei}` (unauthenticated JSON:API, ~40 lines)
- Everything else is banned (`trisacrypto/lei` = offline-only, cannot answer registration freshness; `tamnd/gleif-cli` = internal package of a personal CLI, kit-framework drag-in)

### Choosing JSON handling

- Go 1.25+ → `encoding/json/v2`
- All third-party JSON libs (json-iterator, sonic, easyjson, go-json) are superseded by stdlib v2
- Exception: transitive dependencies from gin/huma are acceptable

### Choosing an HTTP router

- New code → `net/http.ServeMux` (Go 1.22+ method-and-pattern routing) + `huma/v2` through its `humago` adapter
- `gin` (and with it `humagin`) only in a service that predates the 2026-09-13 rule; port it when you touch the router — it sits on the moderate list in [./references/banned-libraries.md](references/banned-libraries.md)
- Why this reading (2026-12-04): 23 `humago` imports vs 2 `humagin` across the fleet, and the `go-appkit` preset spine serves plain `net/http`
- HTTP middleware (CORS, CSRF, rate limit, security headers, recovery, request ID) → `github.com/larsartmann/httputil`, never hand-rolled (the `httputil` skill owns the wiring)

### Choosing a testing approach

- Behavior specification → Ginkgo/Gomega (BDD); the procedure (suite bootstrap, DescribeTable, Gomega matchers) is the `bdd-testing` skill
- Pure function verification → table-driven tests
- API response regression → go-snaps (snapshot testing)
- Invariant verification → property-based testing (gopter)
- Real dependency verification → integration tests (testcontainers)
- Critical user journeys → E2E tests
- Performance verification → benchmarks in CI

### Choosing security tools

- Static analysis → `gosec`
- Vulnerability scanning → `govulncheck`
- Secret leak detection → `gitleaks`
- Container scanning → `trivy`

### Choosing a concurrency level

- Compute-bound → scale to GOMAXPROCS
- Bandwidth-bound (stream/hash/copy large buffers) → measure the knee with a `-cpu` benchmark sweep, cap workers below it (`errgroup.SetLimit`)
- Latency-bound service with p99 SLOs → cap below the knee; oversubscription inflates tail latency first
- Container with CPU quota → Go 1.25+ derives GOMAXPROCS from the cgroup quota automatically; older → set `GOMAXPROCS` env
- Allocation-heavy on multi-socket → check the NUMA section of [./references/performance-tuning.md](references/performance-tuning.md)

## Quick Bans Reference

These are the most common violations. For the complete list, load [./references/banned-libraries.md](references/banned-libraries.md).

| Banned                  | Use Instead                     |
| ----------------------- | ------------------------------- |
| testify                 | ginkgo/v2 + gomega              |
| gorm                    | sqlc                            |
| viper                   | koanf                           |
| gorilla/mux, gin        | `net/http.ServeMux` + `huma/v2` |
| pkg/errors              | cockroachdb/errors              |
| logrus/zerolog          | slog + charm.land/log/v2        |
| go-playground/validator | govalid                         |
| yaml.v2/v3              | go-faster/yaml                  |
| charm v1 libs           | charm.land/\*/v2 vanity imports |
