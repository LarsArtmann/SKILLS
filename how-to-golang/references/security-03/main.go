// source: how-to-golang/references//home/lars/projects/SKILLS/how-to-golang/references/security block #3
import "github.com/larsartmann/httputil"

// Defaults: X-Content-Type-Options, X-Frame-Options=DENY, Referrer-Policy.
// Set ContentSecurityPolicy and StrictTransportSecurity on the config explicitly.
handler := httputil.SecurityHeaders(httputil.DefaultSecurityHeadersConfig())(next)
