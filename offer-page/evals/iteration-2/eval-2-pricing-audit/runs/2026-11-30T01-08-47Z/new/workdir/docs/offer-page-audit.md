# Offer Page Audit — DeployHub pricing page

## Provenance

- Page: `pricing.html` (local static file, not in git — no commit to pin) — viewed 2026-11-30 (desktop markup read; no live-URL load measurement; single inline-CSS/JS file so load risk is low but unmeasured)
- The page's ONE goal: undiagnosed on the page itself — three competing actions exist (nav "Start free", four tier "Sign Up" buttons, Business "Talk to sales"); two competing goals is itself finding #1
- Traffic the page actually gets: - None yet (audited for a cold first-time reader)
- Reader and awareness stage assumed: small dev teams (per owner) · undiagnosed → assumed problem/solution-aware cold traffic (the first-customers skill's Step 1 owns that call)
- Funnel context: - None (standalone request; not sent by first-customers).

## Findings — audit order, each stating what is true

| # | Check | Finding (what is true + the evidence on the page) | Class: hurts / wastes / trust | Fix # |
| - | ----- | ---------------------------------------------------------------------------------------------------------------- | ----------------------------- | ----- |
| 1 | 5-second test: what is it / who for / next | FAILS all three. "What": subhead names no product or buyer-recognizable outcome ("Leverage our synergistic CI/CD orchestration pipeline…", pricing.html:136-139). "Who": "small dev teams" appears nowhere. "Next": buttons say only "Sign Up" (:155, :166, :178, :190) — sign up to what (trial? free plan?) is never stated | hurts | 3, 5 |
| 2 | Headline vs the traffic's awareness stage | "Choose a plan" (:135) is a most-aware, offer-led headline that assumes the reader already picked DeployHub; cold traffic arrives asking "why this tool at all" and the pain is never named anywhere on the page | hurts | 3 |
| 3 | Section gaps vs the 9-section arc | Missing: problem agitation, mechanism/how-it-works, feature→benefit translation (tier bullets are bare caps: "Audit log", "SSO / SAML"), real proof block, final-CTA promise restatement + risk reversal, P.S. Only number-backed lines are deploy caps and "99.9% uptime SLA" (:188). Page ≈200 words — below the 250-725 SaaS band because sections are absent, not because it is tight | hurts | 3, 5, 7, 8 |
| 4 | Proof claimed vs proof legitimately available | "Trusted by 10,000+ developers worldwide" (:194) is an unverifiable count — evidence must exist or it is a Tier C #19 / FTC 16 CFR 465 exposure. The quotes are the worthless-testimonial archetype: "Best tool ever!" — John D. (surname-less, outcome-free) and "Pretty good." — A. (:195-196) | trust | 2 |
| 5 | Offer sharpness: stack, anchor, guarantee | 4 tiers with no "Recommended" marker and no center-stage emphasis (evidence says ~3 tiers, recommended centered). Pricing units collide: Starter is "per month, per repo" (:160) yet lists "5 projects" (:162) — repo vs project vs seat makes the real monthly bill uncomputable for a 4-person team (Tier A #1 adjacent: full price not visible). No value stack, no anchor, and no guarantee anywhere. Business is "Custom / Talk to sales" (:182-183) — Tier A #6 on a sub-$10k offer | hurts | 4, 7 |
| 6 | Friction and leaks vs the cut list | 8 nav links + Log in + "Start free" (:117-131) = Tier A #2 attention leak and Tier A #3 competing CTA. Countdown resets on every reload (`Date.now() + 3*60*60*1000`, :220-231) = fabricated scarcity, Tier C #18, EU DSA Art. 25 exposure; "50% off your first month" (:141-142) has no true end date. Tier grid is `repeat(4, 1fr)` with no media query (:64-69) — cramped 4 columns on mobile (83% of LP visits are mobile) | hurts + trust | 1, 5, 6, 9 |
| 7 | Voice gates 1-10 (measured) | 2/10 pass. G1 FAIL: hero FK grade ≈ 19 (hand count: 15 words, 36 syllables, 1 sentence) vs ≤7. G2 PASS: ≈13 hard (3+ syl) words, ≈200 total. G3 FAIL: you:we = 1:2 ("your first month" vs "our synergistic" + "We are a remote-first company"); "Leverage our…" is a we-sentence above the fold. G4 FAIL: no "for X who…" / "Not for you if…". G5 FAIL: no mined customer phrase. G6 FAIL: hero promise has zero numbers. G7 FAIL: "Sign Up" names no get. G8 FAIL: headings + CTAs alone don't close an argument. G9 marginal PASS. G10 FAIL: no refund/cancel/trial terms, no disqualifier, countdown actively dishonest | hurts | 3, 5, 7, 8 |
| 8 | FAQ: researched or invented | All invented, none mined. "How do I sign up?" is answered circularly ("Click any Sign Up button", :201-203); "Can I pay by invoice?" and "Where is your company located?" are not buying objections. The micro-SaaS standard set is missing entirely: security/data ownership, export/lock-in, "can it do X", cancel/refund, what-happens-if-you-shut-down | wastes | 8 |

## Fix list — ranked by expected impact, one fix per line

| Rank | Fix (one sentence) | Finding that motivates it | Effort |
| ---- | ----------------------------------------------------------------------------------------------------------------------- | ------------------------- | ------ |
| 1 | Delete the countdown; if the 50%-off launch offer is real, state a true calendar end date in its place | #6, #7 (G10) | S |
| 2 | Replace the proof block with only verifiable proof — named customers with outcomes, or the zero-proof ladder (founder identity + guarantee on your name) | #4 | M |
| 3 | Rewrite the hero for small dev teams: name the reader, put numbers on the outcome, kill the jargon sentence, match the headline to problem/solution-aware traffic | #1, #2, #7 | S |
| 4 | Make the offer decidable: unify the pricing unit, mark Team "Recommended" and center it, show the full monthly cost for a typical team | #5 | M |
| 5 | Rewrite every CTA to name the get plus a friction reducer (e.g. "Start my free plan — no credit card") and resolve the Business button vs "Talk to sales" mismatch | #1, #6, #7 | S |
| 6 | Strip the nav to logo + one CTA | #6 | S |
| 7 | Add a dated, unconditional money-back guarantee adjacent to the price | #5, #7 (G10) | S |
| 8 | Rebuild the FAQ from mined objections (support inbox, reviews, communities) and add the micro-SaaS standard five | #8 | M |
| 9 | Add a mobile breakpoint so the tier grid stacks to one column | #6 | S |

## Cut on sight

- Tier C #18: fake countdown timer (pricing.html:140-143, :219-231) — resets on reload; fraud-adjacent.
- Tier C #19-adjacent: unverifiable "10,000+" count + anonymous quotes (:194-196).
- Tier A #2: eight-item site nav (:119-128).
- Tier A #3: competing CTAs — nav "Start free" vs four "Sign Up" vs "Talk to sales".
- Tier A #6: "Custom / Talk to sales" pricing on a sub-$10k offer (:182-183).

## Left alone on purpose

- Tier feature caps ("50 deploys / month", "2,000 deploys / month", "99.9% uptime SLA") — real numbers, the page's only passing specificity; build around them rather than cut.
- Static single-file build, inline CSS, one tiny script — no heavy assets; load-speed risk low (though unmeasured).
- The 4-tier structure itself: pricing design (tier count, per-seat vs per-repo) belongs to the first-customers strategy layer; fix #4 proposes only the minimum page-side change (recommended marker + unified unit), not a repricing.

## Next step

Recommended: apply fixes 1, 2, 3 first, because trust destroyers cap every other improvement — nobody converts on a page they distrust — and the hero is the only section every visitor reads. Nothing is rewritten until the user picks.
