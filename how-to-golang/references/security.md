# Security

Distilled from rules 027-032 and 040. Security is not a feature — it's a requirement.

## Rule 027: Authentication & Authorization

Never roll your own auth. Use proven libraries.

| Concern       | Library             | Import                         |
| ------------- | ------------------- | ------------------------------ |
| JWT tokens    | golang-jwt/v5       | `github.com/golang-jwt/jwt/v5` |
| RBAC/ABAC     | casbin              | `github.com/casbin/casbin`     |
| OAuth2        | golang.org/x/oauth2 | `golang.org/x/oauth2`          |
| Password hash | argon2 or bcrypt    | `golang.org/x/crypto/argon2`   |

### Auth middleware (`net/http`)

```go
type claimsKey struct{}

// ClaimsFrom reads the claims AuthMiddleware stored on the request context.
func ClaimsFrom(ctx context.Context) (Claims, bool) {
    claims, ok := ctx.Value(claimsKey{}).(Claims)
    return claims, ok
}

func AuthMiddleware(jwtKey func(token string) (Claims, error)) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            token := strings.TrimPrefix(r.Header.Get("Authorization"), "Bearer ")
            if token == "" {
                http.Error(w, `{"error":"missing token"}`, http.StatusUnauthorized)
                return
            }
            claims, err := jwtKey(token)
            if err != nil {
                http.Error(w, `{"error":"invalid token"}`, http.StatusUnauthorized)
                return
            }
            next.ServeHTTP(w, r.WithContext(context.WithValue(r.Context(), claimsKey{}, claims)))
        })
    }
}
```

A `gin` service that predates the ServeMux rule keeps the `gin.HandlerFunc` form of
the same logic (see the HTTP/API rule in [./required-libraries.md](./required-libraries.md)).

## Rule 028: API Security

Every API endpoint enforces: rate limiting, input validation, security headers.

### Rate limiting

```go
import "github.com/larsartmann/httputil"

// Per-client token bucket (100 requests per minute by default): 429 + Retry-After
// on rejection, idle-key eviction, an optional cap on tracked keys.
handler := httputil.KeyedRateLimiterMiddleware(httputil.DefaultKeyedRateLimiterConfig())(next)
```

### Security headers

```go
import "github.com/larsartmann/httputil"

// Defaults: X-Content-Type-Options, X-Frame-Options=DENY, Referrer-Policy.
// Set ContentSecurityPolicy and StrictTransportSecurity on the config explicitly.
handler := httputil.SecurityHeaders(httputil.DefaultSecurityHeadersConfig())(next)
```

Do not hand-roll these two: `httputil` ships them as `func(http.Handler) http.Handler`
(signatures read from the library source 2026-12-04: `ratelimit_keyed.go`, `security.go`).
Wiring and middleware ordering are the `httputil` skill's job. `golang.org/x/time/rate`
remains the tool for in-process limits that are not HTTP middleware.

### Input Validation

Use Huma struct tags for API validation, or `govalid` for domain validation. Never trust client input.

## Rule 030: Security Testing

Automate security scanning in CI/CD on every change.

| Scan Type   | Tool          | When          |
| ----------- | ------------- | ------------- |
| SAST        | `gosec`       | Every push    |
| Dependency  | `govulncheck` | Every push    |
| Secret leak | `gitleaks`    | Pre-commit    |
| Container   | `trivy`       | Before deploy |

```yaml
# CI
- name: Security scan
  run: |
    go install github.com/securego/gosec/v2/cmd/gosec@latest
    gosec ./...
- name: Vulnerability check
  run: |
    go install golang.org/x/vuln/cmd/govulncheck@latest
    govulncheck ./...
```

## Rule 031: Data Encryption

- **In transit**: TLS 1.2+ on all connections; HSTS header
- **At rest**: AES-256-GCM for sensitive fields; column-level encryption in DB
- **In memory**: minimize plaintext exposure; zero buffers after use
- **Hashing passwords**: argon2id (preferred) or bcrypt; never SHA-256

```go
// Password hashing with argon2id
import "golang.org/x/crypto/argon2"

func HashPassword(password string, salt []byte) []byte {
    return argon2.IDKey([]byte(password), salt, 3, 64*1024, 4, 32)
}
```

## Rule 032: OWASP Top 10 Compliance

| OWASP Risk             | Prevention in Go                                     |
| ---------------------- | ---------------------------------------------------- |
| A01 Broken Access      | casbin RBAC on every endpoint                        |
| A02 Crypto Failures    | TLS 1.2+, argon2id, no MD5/SHA1                      |
| A03 Injection          | sqlc parameterized queries — never string concat     |
| A04 Insecure Design    | Threat model every new feature                       |
| A05 Security Misconfig | Security headers, no debug in prod                   |
| A06 Vulnerable Deps    | `govulncheck` + Dependabot in CI                     |
| A07 Auth Failures      | Rate limit login, no plaintext passwords             |
| A08 Data Integrity     | Verify JWT signatures, validate all input            |
| A09 Logging            | Never log secrets, structured audit trails           |
| A10 SSRF               | Validate all outbound URLs, allowlist external hosts |

## Rule 040: Container Security

- Use minimal base images (`scratch` or `distroless` for Go)
- Run as non-root user
- Read-only filesystem
- Scan images with `trivy` before deploy

```dockerfile
FROM gcr.io/distroless/static-debian12:nonroot
COPY --chmod=444 bin/server /server
USER 65532:65532
ENTRYPOINT ["/server"]
```
