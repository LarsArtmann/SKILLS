# Key Patterns (Quick Reference)

## DI Constructor (samber/do/v2)

```go
func NewUserService(i do.Injector) (*UserService, error) {
    repo, err := do.Invoke[UserRepository](i)
    if err != nil {
        return nil, fmt.Errorf("failed to resolve UserRepository: %w", err)
    }
    logger, err := do.Invoke[*slog.Logger](i)
    if err != nil {
        return nil, fmt.Errorf("failed to resolve Logger: %w", err)
    }
    return &UserService{repo: repo, logger: logger}, nil
}
```

Lifecycle: implement `do.Shutdowner` and/or `do.HealthcheckerWithContext`.

For the full DI audit checklist (DO-1 → DO-6 anti-patterns, canonical provider patterns, lifecycle wiring), see the **samber-do-best-practices** skill.

## Error Handling

```go
// Sentinel errors + wrapping (cockroachdb/errors — verified compiling 2026-08-21)
var ErrNotFound = errors.New("not found")
return nil, errors.Wrap(err, "failed to get user")
if errors.Is(err, ErrNotFound) { ... }
```

> **uniflow status (verified 2026-08-21):** the module path is
> `github.com/LarsArtmann/uniflow` (capital L and A — the lowercase path is
> unfetchable), its public API is a config-driven message-flow engine
> (`core.NewUniflow(&core.Config{...})`), and at @latest (v0.0.0-2026-05-16)
> it does not compile at all — a broken `charmbracelet/x/cellbuf` transitive
> pin. There is no `NewPipeline().Then(...)` chain API. Do not copy pipeline
> snippets from memory; check the library source first.

> **Go 1.26+ modernization:** `errors.As` is being superseded by the generic `errors.AsType[E]`. `errors.Is` is NOT legacy — it remains the correct API for sentinel matching. See the [`go-error-modernization` skill](../../go-error-modernization/SKILL.md) for the migration decision tree and the cargo-cult trap to avoid when an agent drives a linter to zero.

## Config (koanf)

Priority: defaults → config file → env vars (`APP_` prefix, `_` → `.`).
Import paths (verified compiling 2026-08-21): core at `github.com/knadh/koanf/v2`;
providers/parsers are separate modules at the v1 module path — `github.com/knadh/koanf/providers/{confmap,file}` and `github.com/knadh/koanf/parsers/yaml` — except env, whose `Opt` API lives only in `github.com/knadh/koanf/providers/env/v2`:

```go
k := koanf.New(".")
k.Load(confmap.Provider(defaults, "."), nil)
k.Load(file.Provider(path), yaml.Parser())
k.Load(env.Provider(".", env.Opt{Prefix: "APP_"}), nil) // import .../providers/env/v2
k.Unmarshal("", &cfg)
```

## Logging

```go
import "charm.land/log/v2"

handler := log.NewWithOptions(os.Stdout, log.Options{
    ReportTimestamp: true, ReportCaller: true, Level: log.DebugLevel,
})
logger := slog.New(handler)
// Per-service: logger.With("service", "user")
// Per-request: log.WithContext(ctx, requestLogger)
```

## CLI (fang)

```go
import "charm.land/fang/v2"

fang.Execute(ctx, rootCmd,
    fang.WithVersion("1.0.0"),
    fang.WithCommit(buildCommit),
)
```

## Testing (Ginkgo/Gomega)

This is the minimal usage pattern — the same example inside the TDD loop is in [testing-strategy.md](testing-strategy.md); the procedure is the `bdd-testing` skill.

```go
var _ = Describe("UserService", func() {
    It("creates a user", func() {
        user, err := service.Create(ctx, cmd)
        Expect(err).NotTo(HaveOccurred())
        Expect(user.ID).NotTo(BeZero())
    })
})
```

## HTTP API (Huma on `net/http`)

```go
import (
    "net/http"

    "github.com/danielgtaylor/huma/v2"
    "github.com/danielgtaylor/huma/v2/adapters/humago"
)

router := http.NewServeMux()
api := humago.New(router, huma.DefaultConfig("My API", "1.0.0"))

huma.Register(api, huma.Operation{
    Method: http.MethodPost,
    Path:   "/users",
}, CreateUserHandler)
```

`gin` services that predate the 2026-09-13 rule use the `humagin` adapter on the
same two calls; the rule and its evidence live in
[./required-libraries.md](./required-libraries.md) (HTTP/API rule, 2026-12-04).

**Header maps are canonicalized — `Etag`, not `ETag`.** `http.Header.Get/Set`
canonicalize keys on every access (`textproto.CanonicalMIMEHeaderKey`), so a
map literal carrying an `"ETag"` key is invisible to `Get`. Build stub headers
via `Set` in tests; real transports canonicalize on both sides. Note the
`canonicalheader` linter and the runtime are DIFFERENT authorities — the
linter judges the literal spelling in source, the runtime canonicalizes
whatever you pass. Do not "fix" one to match the other (validated: go-etag's
`headerETag = "ETag"` constant vs `Etag` on the wire).

## Validation (govalid)

Marker names matter: `minlength`/`maxlength` are real, `min_len`/`max_len`
are **silently ignored** by the generator (no error, no check — verified
2026-09-08 against v1.9.0).

```go
type CreateUserRequest struct {
    //govalid:required
    //govalid:email
    Email string `json:"email"`

    //govalid:required
    //govalid:minlength=2
    //govalid:maxlength=100
    Name string `json:"name"`
}
```

Generate with a pinned version (full list: upstream `MARKERS.md`):

```go
//go:generate go run github.com/sivchari/govalid/cmd/govalid@v1.9.0 .
```

Then `go generate ./...`. Generated file (`<file>_<struct>_validator.go`)
adds pointer-receiver `Validate() error` and `ValidateContext(ctx)`, plus
`Err<Struct><Field><Rule>Validation` sentinel vars; the package needs
`github.com/sivchari/govalid` as a runtime dependency. First-time
bootstrap: run the generator before any code references `Validate()`, or
package analysis fails on the missing method (a non-issue once generated
files are committed). "Zero allocations at runtime" is the upstream claim
(README/MARKERS.md), not independently benchmarked here.
