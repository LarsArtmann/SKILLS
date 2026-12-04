// source: how-to-golang/references//home/lars/projects/SKILLS/how-to-golang/references/security block #2
import "github.com/larsartmann/httputil"

// Per-client token bucket (100 requests per minute by default): 429 + Retry-After
// on rejection, idle-key eviction, an optional cap on tracked keys.
handler := httputil.KeyedRateLimiterMiddleware(httputil.DefaultKeyedRateLimiterConfig())(next)
