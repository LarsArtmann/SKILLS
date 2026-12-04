// source: how-to-golang/references//home/lars/projects/SKILLS/how-to-golang/references/security block #1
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
