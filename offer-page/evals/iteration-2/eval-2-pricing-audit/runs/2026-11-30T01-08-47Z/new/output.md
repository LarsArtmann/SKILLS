Audit done — written to `docs/offer-page-audit.md` (offer-page skill audit mode, all 8 checks + measured voice gates, no copy changed).

Your two suspicions are confirmed and worse than suspected:

- **4 tiers are confusing, mechanically**: units collide across tiers (`per repo` vs `per seat` vs `5 projects`), so a 4-dev team can't compute their bill; no "Recommended" tier; Business hides price behind "Talk to sales" (pricing.html:160-183)
- **"Sign Up" fails the CTA gate**: names no get, and the page never says what signing up gets you — no trial terms, no guarantee, anywhere

But those aren't the top risks. Found in the sweep:

1. **Fake countdown** — the timer resets on every reload (pricing.html:220-231); fabricated scarcity is fraud-adjacent and EU DSA-exposed
2. **Unverifiable proof** — "10,000+ developers" plus a quote that literally reads *"Pretty good." — A.*; needs evidence or deletion
3. **Hero is unreadable** — grade-19 jargon sentence ("synergistic CI/CD orchestration pipeline"); page passes only 2 of 10 voice gates; "small dev teams" appears nowhere

Full 9-fix ranked list is in the file. Recommendation: fixes 1-3 first (countdown, proof, hero) — distrust caps everything else, and the hero is the only section every visitor reads.
