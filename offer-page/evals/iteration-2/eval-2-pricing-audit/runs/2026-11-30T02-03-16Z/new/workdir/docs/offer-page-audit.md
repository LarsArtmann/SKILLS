# Offer Page Audit — DeployHub pricing page

## Provenance

- Page: `/tmp/tmp.HNwYidrTlx/pricing.html` — viewed 2026-11-30 (repo file; folder is not a git repo, so no commit pinned)
- The page's ONE goal: start free / sign up (implied by 5× "Sign Up" + header "Start free") — but the Business tier's copy says "Talk to sales" while its button says "Sign Up" (line 190): a goal conflict inside one button
- Traffic the page actually gets: unknown (`- None yet`) — audited for a cold first-time reader
- Reader and awareness stage assumed: engineer on a small dev team, arriving from launch-week traffic, problem- or solution-aware (comparing deploy tools) — undiagnosed; the first-customers skill owns that call
- Funnel context: none supplied

## Findings — audit order, each stating what is true

| # | Check | Finding (what is true + the evidence on the page) | Class | Fix # |
| - | ----- | -------------------------------------------------- | ----- | ----- |
| 1 | 5-second test: what is it / who for / next | Fails all three. What: answered only in jargon ("Leverage our synergistic CI/CD orchestration pipeline…", line 137). Who: never stated anywhere on the page. Next: five identical "Sign Up" buttons (lines 155, 166, 178, 190, 215) name no get. | hurts | 3, 4 |
| 2 | Headline vs the traffic's awareness stage | "Choose a plan" (line 135) is a most-aware offer headline; the subhead beneath it names no reader, no pain, no outcome, and is written in we-voice vendor jargon — for colder launch traffic nothing lands. | hurts | 4 |
| 3 | Section gaps vs the 9-section arc | No mechanism line, no feature→outcome translation anywhere (tier bullets are raw limits: "2,000 deploys / month", line 174), no risk reversal in any section, and the final CTA restates nothing ("Ready to get started?" + "Sign Up", lines 213-216); the proof strip sits after the tiers (line 193). | hurts | 5, 6, 9, 10 |
| 4 | Proof claimed vs proof legitimately available | "Trusted by 10,000+ developers worldwide" (line 194) is an unverified count; both quotes are vague, anonymous, outcome-free ("Best tool ever!…" — John D., "Pretty good." — A., lines 195-196). Per honesty rules: verify or cut, never soften. | trust | 6 |
| 5 | Offer sharpness: stack, anchor, guarantee | 4 equal-styled tiers with no recommended mark and no centered emphasis (lines 145-192); the pricing unit switches between tiers ($12 "per repo", line 160; $29 "per seat", line 171) so a 5-person team cannot compute its cost; no value stack, no anchor, zero guarantee/cancel/refund terms on the page; Business pairs "Talk to sales" copy with a "Sign Up" button (lines 183, 190). | hurts | 2, 3, 5 |
| 6 | Friction and leaks vs the cut list | Tier C #18: fake countdown timer that resets to 02:59:59 on every reload (`Date.now() + 3*60*60*1000`, lines 220, 140-143). Tier A #2: 8-link header nav + "Log in" + "Start free" (lines 119-130). Tier A #9: jargon subhead (line 137). Plus: no responsive layout — `repeat(4, 1fr)` with no media query crushes four cards to ~80px on a phone (line 66). | trust + hurts | 1, 4, 7, 8 |
| 7 | Voice gates 1-10 (with measured values) | 1 pass, 9 fail. Gate 1 FAIL: hero grade ~11 by hand-count FK (subhead sentence alone ~16; limit ≤7). Gate 2 PASS: ~12 hard words of ~180 total (but total is under the 250-725 SaaS band). Gate 3 FAIL: you:we = 1:2 ("your first month" vs "our synergistic" + "We are a remote-first company"; limit ≥3:1). Gate 4 FAIL: no audience named. Gate 5 FAIL: 0 verbatim customer phrases. Gate 6 FAIL: 0 benefit lines with outcome + number (tier limits carry numbers, benefits don't). Gate 7 FAIL: "Sign Up" is a verb but names no get. Gate 8 FAIL: skim path cannot close (no guarantee or substantive proof in the skim). Gate 9 FAIL: hero subhead fails read-aloud. Gate 10 FAIL: no cancel/refund/trial terms stated, no disqualifier, and the timer violates honesty outright. | hurts | 2, 3, 4, 5, 6 |
| 8 | FAQ: researched or invented | All 3 entries are invented per the sourcing gate — none traces to a mined source row ("How do I sign up?", "Can I pay by invoice?", "Where is your company located?", lines 200-211); the first is circular; the real objections for a deployment tool (repo/server access, migration from existing CI, cancel, what happens over the deploy cap) are absent and must be mined, not invented; no answer points back to the CTA. | wastes | 9 |

## Fix list — ranked by expected impact, one fix per line

| Rank | Fix (one sentence) | Finding that motivates it | Effort |
| ---- | ------------------- | ------------------------- | ------ |
| 1 | Delete the countdown timer and script; re-add urgency only with a real deadline the user supplies. | #6 (cut #18) | S |
| 2 | Rebuild the offer block: 3 tiers, one marked recommended and centered, ONE pricing unit throughout. | #5 | M |
| 3 | Rewrite every button to name the get per tier (e.g. "Start free — no credit card"); Business button becomes "Talk to sales". | #1, #5, #7 (gate 7) | S |
| 4 | Add a responsive layout so the tier grid works on mobile. | #6 | S |
| 5 | Rewrite the hero subhead: plain language, names the reader (small dev teams) and one outcome, zero jargon. | #1, #2, #7 (gates 1, 3, 4) | S |
| 6 | Add a dated, unconditional guarantee / cancel terms adjacent to the price and CTA. | #5, #7 (gate 10) | S |
| 7 | Replace proof: cut "Pretty good."; verify or cut "10,000+"; substitute named ICP-matching quotes or founder-identity proof. | #4 | S |
| 8 | Cut the header nav to logo + one CTA (keep Log in as convention). | #6 (cut #2) | S |
| 9 | Mine real objections (support inbox, trial non-converters) and rebuild the FAQ; every answer ends pointing at the CTA. | #8 | M |
| 10 | Rebuild the final block as CTA + P.S.: restate the promise and the risk reversal. | #3 | S |

## Cut on sight

- Fake countdown timer (Tier C #18): hero, lines 140-143, script lines 219-231
- "Pretty good." — A. testimonial (worthless proof; #19 risk if untraceable): proof section, line 196
- Jargon hero subhead (Tier A #9): lines 136-139
- 8-link header nav (Tier A #2): lines 119-128

## Left alone on purpose

- "Log in" link: existing-user convention, not a prospect leak.
- CI/CD, SSO/SAML, Kubernetes terms: the audience uses these daily; plain language for experts means cutting vendor-speak ("synergistic", "unlock velocity"), not their vocabulary.
- The Business tier's existence: SSO/SLA are real small-team asks; whether it stays "Custom" is a pricing-design call owned by first-customers, decided with fix 2.
- "Can I pay by invoice?" question: plausible real objection, kept as a candidate pending a mined source row; its one-line answer still needs work.

## Inputs the user must supply (placeholders, never invented)

- REAL PROOF: named customers or testimonials (name, role matching small dev teams, outcome), or confirmation that "10,000+ developers" is true
- GUARANTEE TERMS: the real refund/cancel terms to state
- REAL DEADLINE: an actual launch-offer end date, if one exists
- PRICING INTENT: per-repo vs per-seat rationale, and whether Business is truly custom-priced
- VOC CORPUS: support-inbox / trial-non-converter quotes for FAQ mining
- OUTCOME NUMBERS: any honest number the hero may claim (setup time, deploy time, teams onboarded)

## Next step

Recommended: apply fixes 1-3 first, because the timer poisons trust page-wide, the tier/unit confusion blocks the exact decision the page exists to close (and matches the owner's own diagnosis), and the buttons are the smallest change with the strongest documented CTA lift. Nothing is rewritten until the user picks.
