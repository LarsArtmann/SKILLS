# Offer-Page Audit — DeployHub `pricing.html`

Audited 2026-11-30 with the offer-page skill (audit mode). Audit only — no
rewrites applied. Fix list is ordered by expected impact; each item cites the
finding that motivated it.

## 5-second test — FAIL

A fresh reader cannot answer the three questions in five seconds:

- **What is it?** Only via jargon ("synergistic CI/CD orchestration pipeline").
- **Who is it for?** Never stated. "Small dev teams" appears nowhere.
- **What do I do next?** Four identical "Sign Up" buttons — for which tier, at
  what commitment, is unclear.

## Headline vs awareness — FAIL

Pricing-page traffic arrives product-aware (they clicked "Pricing" to check
price). Per Schwartz, that traffic wants proof/the offer itself up front.
"Choose a plan" is readable (grade ~5) but carries no promise, no number, and
no audience. The subhead under it fails catastrophically instead: hand-counted
Flesch-Kincaid grade ≈ 21 ("Leverage our synergistic CI/CD orchestration
pipeline with Kubernetes-native runners to unlock developer velocity at
scale") vs the ≤7 target (5th-7th grade converts 12.9% in SaaS vs 2.1% at
professional level).

## Section gaps vs the 9-section arc

| Arc section            | Status   | Note                                                       |
| ---------------------- | -------- | ---------------------------------------------------------- |
| 1 Hero                 | Present  | Fails (above)                                              |
| 2 Social proof strip   | Present  | Below the tiers, and worthless (see proof audit)           |
| 3 Problem agitation    | Absent   | Defensible for product-aware traffic — skip allowed        |
| 4 Mechanism            | Absent   | Page never says in plain words what DeployHub does or why deployments get easier |
| 5 Feature → benefit    | Partial  | Tier bullets are caps ("2,000 deploys / month"), zero outcomes |
| 6 Proof                | Present  | Fails legitimacy (below)                                   |
| 7 Pricing / offer      | Present  | Fails sharpness (below)                                    |
| 8 FAQ                  | Present  | Invented, not researched (below)                           |
| 9 Final CTA + P.S.     | Present  | Generic; no risk reversal, no P.S.                         |

## Proof claimed vs proof available

- "Trusted by 10,000+ developers worldwide" — unverifiable on this page. If it
  is real, cite the source (customer logos, a named count with a date); if not,
  it is a fabricated statistic (FTC 16 CFR Part 465 territory).
- Testimonials are worthless as written: "Best tool ever! — John D." is vague,
  anonymous-adjacent, outcome-free. "Pretty good. — A." is worse. They fail
  every value criterion (named ICP-matching person, before-state, measurable
  outcome). Zero-proof alternative: founder identity + live demo + guarantee.

## Offer sharpness — FAIL

- **4 tiers**, no recommended tier, no center emphasis (evidence favors ~3
  tiers with one marked "recommended" and centered — center-stage + decoy are
  field-validated).
- **Two pricing bases at once**: Starter is "per month, **per repo**", Team is
  "per month, **per seat**". A 5-person team with 8 repos cannot compute its
  bill. This is the structural root of "the 4 tiers are confusing".
- **No value stack**, no anchor, **no guarantee anywhere**, no refund/cancel
  terms. Risk reversal raises purchase intent (J. Retailing 2016
  meta-analysis) and the page has none.
- **"50% off your first month"** launch offer has no real end date — the
  countdown resets on every page load (script: `Date.now() + 3h`).

## Friction & leaks vs the cut list

| Cut-list item                 | Present? | Detail                                                        |
| ----------------------------- | -------- | ------------------------------------------------------------- |
| A2 Site navigation            | YES      | 8 nav links + Log in + Start free on a selling page            |
| A3 Competing CTAs             | YES      | Header "Start free" vs tier "Sign Up" — different framings, same journey unclear |
| A6 "Talk to sales" price wall | YES      | Business tier: "Custom" + "Talk to sales" note + a "Sign Up" button that contradicts it |
| C18 Fake countdown timer      | YES      | Resets on reload — refuse on principle (EU DSA Art. 25 context) |
| A10 Slow page                 | no       | Static page, fine                                             |
| B13 Trust-badge piles         | no       | Clean                                                         |
| Forms/forms bloat             | n/a      | Buttons only                                                  |

**Mobile (pre-launch QA)**: `.tiers` is `grid-template-columns: repeat(4,
1fr)` with no media query — on phones (83% of landing-page visits are mobile)
four columns will be unreadable.

## Voice gates — 3 of 10 pass

| # | Gate          | Result | Evidence                                                                 |
|---|---------------|--------|--------------------------------------------------------------------------|
| 1 | Grade ≤ 7     | FAIL   | Hero subhead ≈ grade 21 (hand-counted)                                   |
| 2 | Hard words    | pass   | ~12 three-syllable words total, ~300 words on page — in band             |
| 3 | You ≥ 3× we   | FAIL   | you/your ×1 ("your first month") vs we/our ×2                            |
| 4 | Audience named| FAIL   | No "for X who…" / "not for you if…" anywhere                             |
| 5 | Customer words| FAIL   | No verbatim customer phrase; testimonials are marketer-voice platitudes  |
| 6 | Specificity   | partial| Limits and prices carry numbers; benefits carry none ("Community support", "Audit log" are untranslated features) |
| 7 | CTA shape     | FAIL   | "Sign Up" names no get; not aligned with header "Start free"; Business button contradicts "Talk to sales" |
| 8 | Skim path     | FAIL   | Skimming headline + subheads + buttons yields no argument and no reason to buy |
| 9 | Rhythm        | pass   | Short sentences throughout; reads aloud fine                              |
| 10| Honesty       | FAIL   | No refund/cancel/trial terms; fake timer; unverifiable 10,000+ claim      |

## FAQ: researched or invented — INVENTED

All three entries ("How do I sign up?", "Can I pay by invoice?", "Where is
your company located?") are filler — the first answers itself. The standard
real-objection set for a small-team deployment tool is entirely missing:
security/data ownership, export/migration (lock-in fear), "can it do X" scope,
cancel/refund, what happens if DeployHub shuts down. Mine these from support
inbox/reviews/communities before writing one; never invent.

## What already works (keep)

- Prices are visible (no hidden pricing) with concrete limits.
- Fast static page, no carousels, no popups, no trust-badge pile.
- `<details>` FAQ is skim-friendly — the *content* is the problem, not the UI.

---

# Fix list (ordered by expected impact)

1. **Delete the fake countdown timer** — the script resets on every page load
   (`Date.now() + 3*60*60*1000`), which is fabricated scarcity (cut-list
   Tier C #18, fraud-adjacent) and poisons trust in every price on the page.
   If the 50%-off launch discount is real, keep it with a true end date stated
   as text; if not real, cut the banner entirely.
2. **Verify or cut "Trusted by 10,000+ developers worldwide" and replace both
   testimonials** — the claim is unverifiable and the quotes ("Best tool
   ever!", "Pretty good.") are vague/anonymous/outcome-free, the exact
   worthless-testimonial profile; fabricated counts also carry FTC 16 CFR 465
   risk. Zero real customers → founder identity + live demo + guarantee
   instead.
3. **Restructure pricing to 3 tiers on ONE pricing basis** — current page
   mixes "per repo" (Starter) and "per seat" (Team) so buyers cannot compute
   their bill, and 4 unmarked tiers give no center-stage recommendation; the
   evidence-backed pattern is ~3 tiers, one marked "Recommended", centered,
   with a stack of what's included.
4. **Fix or cut the Business tier** — "Custom / Talk to sales" is a
   contact-us-for-pricing wall (cut-list A6, top B2B-buyer frustration under
   ~$10k offers) and its button still says "Sign Up", contradicting the note;
   for a small-dev-teams product it likely doesn't match the ICP at all.
   Either show a floor ("from $X") or drop the tier.
5. **Rewrite every CTA to name the get** — all four buttons say "Sign Up",
   which names an action, not the get ("Start my free trial" pattern; button
   copy tests: naming the get +14.79%/+38.26%); align with the header's
   "Start free" so the page has one coherent ask.
6. **Add a dated, unconditional money-back guarantee adjacent to the price and
   the final CTA, with cancel/refund terms in plain words** — the page has
   zero risk reversal (voice gate 10 fails; guarantee meta-analysis J.
   Retailing 2016 shows risk reversal raises purchase intent).
7. **Rewrite the hero for small dev teams in plain language** — current subhead
   hand-counts at ≈ grade 21 (target ≤ 7; grade-level correlates 12.9% vs
   2.1% SaaS CVR), names no audience (gate 4), and the headline "Choose a
   plan" carries no promise for product-aware traffic.
8. **Strip the 8-link navigation from this page** — attention ratio must be
   1:1 (cut-list A2); every nav link is a leak off the selling page. Logo +
   one CTA + footer links only.
9. **Add the missing arc sections in one pass** — one plain-words mechanism
   line ("what DeployHub does") and feature→outcome translation for tier
   bullets (arc sections 4-5 absent; gate 6 partial): "2,000 deploys / month"
   becomes what that means for the reader's shipping.
10. **Rebuild the FAQ from researched objections** — all three current entries
    are invented filler ("Click any Sign Up button"); the real objection set
    (data ownership, export/lock-in, cancel/refund, shutdown risk) is missing
    entirely. Mine support/reviews/communities first; each answer points back
    to the CTA.
11. **Add a mobile layout before launch** — the 4-column tier grid has no
    media query; 83% of landing-page visits are mobile and the grid will be
    unreadable there. Pre-launch QA gate, not polish.
