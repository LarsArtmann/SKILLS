# Offer Page Audit — DeployHub pricing.html

Audit only. No copy was rewritten. Fix list at the bottom is ordered by expected
impact; each item cites the finding that motivated it. Source: offer-page skill
(audit mode): 5-second test → headline/awareness → section gaps → proof audit →
offer sharpness → cut list → voice gates → FAQ sourcing.

---

## Findings by audit step

### 1. Five-second test — FAILS on 2 of 3 questions

- What is it? Half-answered: "synergistic CI/CD orchestration pipeline with
  Kubernetes-native runners" describes technology, not the outcome. A reader
  still doesn't know what DeployHub does for them.
- Who is it for? Nowhere. The stated ICP (small dev teams) appears nowhere on
  the page — worse, "at scale" signals the opposite (enterprise).
- What do I do next? Unclear: five identical "Sign Up" buttons. Sign up for
  what — a trial? A paid plan? Is a card required? The Business tier says
  "Talk to sales" but its button says "Sign Up".

### 2. Headline vs awareness stage — FAILS

- "Choose a plan" is a page label, not a headline. It makes no promise, names
  no outcome, names no audience, and matches no awareness stage (Schwartz:
  every stage leads with something the reader wants; this leads with the
  page's own mechanics).
- The subhead fails the voice gates outright: hand-count Flesch-Kincaid on
  the hero ≈ grade 20 (16 words, ~2.5 syllables/word) vs required ≤ 7.
  "Synergistic", "orchestration", "velocity" are the exact "difficult words"
  class that correlates −24.3% with SaaS conversion (Unbounce CBR 2024).
- The hero has no product visual, no micro-proof, no friction reducer next to
  any CTA ("No credit card · 2-minute setup" class of line is absent).

### 3. Section gaps vs the persuasion arc

Arc: Hero → Proof strip → Problem → Mechanism → Features→benefits → Proof →
Offer → FAQ → Final CTA+P.S. Present on this page: Hero, Offer, Proof (below
pricing), FAQ, Final CTA. Missing entirely:

- Problem agitation (pain in the customer's words)
- Mechanism / how it works (why the outcome is believable) — no demo, GIF, or
  screenshot anywhere on the page
- Feature→benefit translation: tier bullets are raw specs ("50 deploys /
  month", "Audit log") with zero outcomes
- Guarantee / risk reversal (nowhere on the page)
- P.S. / final-CTA restatement of promise + risk reversal
- Proof strip is below the offer; the arc puts instant credibility directly
  under the hero promise.

### 4. Proof claimed vs proof legitimately available

- "Trusted by 10,000+ developers worldwide": the product ships next week.
  This count must be verifiable or cut. If it cannot survive a reader asking
  "says who?", it is a fabricated count (honesty rules; fabricated review-type
  claims are also FTC-actionable under 16 CFR Part 465).
- Both testimonials are the worthless pattern (vague, anonymous, outcome-free):
  "Best tool ever! Changed how we work." — John D.; "Pretty good." — A.
  "A." cannot even be pinned to a company. Neither names an ICP-matching
  person, a before-state, or a measurable outcome.
- If the company genuinely has zero or few customers: the honest ladder is
  founder identity + credentials + a guarantee attached to your name. Never
  fabricated counts.

### 5. Offer sharpness — stack, anchor, guarantee

- Tier count and structure: 4 side-by-side tiers, none marked recommended,
  no center-stage placement. Evidence favors ~3 tiers with one marked
  "recommended" and placed center (center-stage effect, Valenzuela & Raghubir;
  decoy effect field-validated, Wu & Cosguner 2020).
- The concrete confusion mechanism: billing axes are inconsistent. Starter is
  "per month, per repo" while Team is "per month, per seat". A small team
  cannot compute what they'd actually pay without doing algebra. This, not
  the count alone, is why the tiers feel confusing.
- No value stack (what you get, enumerated with named bonuses), no anchor,
  no guarantee, no cancel terms anywhere. Risk reversal is the highest-leverage
  missing element adjacent to a price (meta-analytic: lenient return policies
  raise purchase intent, J. Retailing 2016).
- "Business — Custom — Talk to sales": contact-us pricing under a ~$10k-class
  offer is a cut-list Tier A item (converts the price question into a
  qualification gate). The "Sign Up" button under it also contradicts the
  caption.

### 6. Friction and leaks vs the cut list

- Tier A #2 (nav): 8 site links (Features, Integrations, Docs, Blog,
  Changelog, Customers, About, Careers) + Log in + Start free. Attention
  ratio must be 1:1; Careers and Blog on a pricing page are pure leaks.
- Tier A #3 (competing CTAs): "Start free" (header) vs "Sign Up" ×5 name two
  different journeys; one goal per page.
- Tier C #18 (fake urgency): the countdown provably resets on every page load
  (`end = Date.now() + 3h` computed at script start). "Launch offer ends in
  02:59:59" is fabricated scarcity — fraud-adjacent, banned by EU DSA Art. 25,
  and it destroys the trust a small product lives on.
- Tier A #6 (contact-us pricing): covered in step 5.
- CTA copy: "Sign Up" names the action, not the get. Button tests (Aagaard):
  naming the get ("Get…" vs "Order…") lifted clicks +14.8% / +38.3%;
  scenario-naming lifted +213%. Nothing tells the reader what happens after
  the click.
- Mobile: `.tiers` is a fixed 4-column grid with no media query — on phones
  (83% of landing-page visits) four 1fr columns will crush to unreadable.
  Load time itself is fine (single inline file).

### 7. Voice gates (10/10 fail)

| #  | Gate        | Verdict  | Evidence on page |
| -- | ----------- | -------- | ---------------- |
| 1  | Grade ≤ 7   | FAIL     | Hero hand-count ≈ grade 20 |
| 2  | Hard words  | FAIL     | synergistic, orchestration, Kubernetes in the hero; word band otherwise OK |
| 3  | you ≥ 3× we | FAIL     | Zero "you/your" in hero; "our synergistic…", "We are a remote-first company" |
| 4  | Audience named | FAIL  | No audience anywhere; "at scale" anti-names small teams; no "Not for you if" |
| 5  | Verbatim customer phrase | FAIL | No mined phrases; testimonials anonymous/vague |
| 6  | Specificity | FAIL     | "unlock developer velocity" — no number, timeframe, or named proof on the promise |
| 7  | CTA names the get | FAIL | "Sign Up" ×5; no verb-first get; no friction reducer |
| 8  | Skim path   | FAIL     | Headings ("Choose a plan", "Ready to get started?") carry no argument; no subheads |
| 9  | Rhythm      | FAIL (hero) | Hero is one stuffed 16-word vendor sentence; read-aloud fails |
| 10 | Honesty     | FAIL     | Timer resets on load; 10,000+ unverifiable; no refund/cancel terms; no disqualifier |

### 8. FAQ — all three entries are INVENTED

Sourcing gate: an entry with no mined objection behind it is invented → cut
or mine. No research corpus exists behind these:

- "How do I sign up?" — circular (answer: "Click any Sign Up button"); not an
  objection; proof the CTA confusion leaked into the FAQ itself.
- "Can I pay by invoice?" — plausible question, no source row; also buried
  pricing info ("Yes, on the Business plan") that belongs in the offer block.
- "Where is your company located?" — not a buying objection.

Real objections a small team has before buying a deployment tool are missing:
does it need write access to our repos / where do secrets live; how painful is
migration from our current CI; what exactly counts as a "deploy" and what
happens at the cap; can we cancel anytime; per-repo vs per-seat — what would
WE pay. All unmined — mine from support/communities/trial non-converters
before writing entries.

---

## Fix list (ordered by expected impact)

1. **Delete the countdown timer entirely.** Finding: script resets `end` on
   every page load — fabricated scarcity (cut list Tier C #18; EU DSA Art.
   25). If a real launch discount exists, replace with a real dated deadline
   ("Founding price through Dec 31") — urgency only with a true reason-why.
2. **Give every button a distinct, verb-first CTA that names the get and add
   a friction reducer under it** (e.g. trial tiers: "Start my free trial — no
   credit card"; Business: "Talk to sales", matching its caption). Findings:
   five identical "Sign Up" buttons; Business button contradicts "Talk to
   sales"; button-copy tests show naming the get lifts clicks double-digit to
   +213%; nothing on the page says what happens after the click (5-second
   test, gate 7).
3. **Cut 4 tiers → 3, mark one recommended, place it center, and put every
   tier on ONE billing axis.** Findings: per-repo (Starter) vs per-seat
   (Team) makes the price incomputable — this is the mechanism of the
   "confusing tiers" complaint; no recommended marker breaks center-stage;
   4 equal columns with no anchor (evidence: jam-study nuance + center-stage/
   decoy studies in page-anatomy.md).
4. **Fix the proof section: verify-or-cut.** Findings: "10,000+ developers"
   unverifiable for a product shipping next week (honesty rules; FTC 16 CFR
   465 exposure); both testimonials are vague/anonymous/outcome-free. Replace
   with only what is checkable today; if that's nothing, use founder identity
   + guarantee instead (zero-proof ladder).
5. **Add a money-back guarantee with concrete cancel terms, adjacent to the
   price and the final CTA.** Finding: zero risk reversal anywhere on the
   page (step 5; risk-reversal meta-analysis, J. Retailing 2016; gate 10).
6. **Rewrite the hero: outcome headline matched to small-dev-teams awareness,
   plain-language subhead, audience named, product visual, micro-proof under
   the CTA.** Findings: "Choose a plan" carries no promise; hero hand-counts
   at ~grade 20 vs ≤7; no audience named and "at scale" contradicts the ICP;
   no visual, no micro-proof (5-second test; gates 1, 2, 4; Schwartz
   awareness matching).
7. **Cut the header to logo + one CTA (legal links can live in the footer).**
   Finding: 8 nav links + Log in + Start free vs the 1:1 attention ratio
   (cut list Tier A #2).
8. **Resolve to ONE goal per page:** merge "Start free" and "Sign Up" into
   one named journey. Finding: two differently-named CTAs compete (cut list
   Tier A #3; gate 7).
9. **Add the missing arc sections: problem in the customer's words,
   mechanism/how-it-works with a real product screenshot or demo, and
   feature→benefit translation for every tier bullet.** Finding: sections
   3, 4, and the benefit layer of 5 are absent (step 3); "50 deploys/month"
   is a spec, not an outcome.
10. **Replace the invented FAQ with mined objections, each answer ending in a
    CTA link-back.** Findings: all three entries fail the sourcing gate
    (step 8); the real pre-purchase objections (repo/secrets access, migration
    pain, deploy-cap math, cancellation, per-repo vs per-seat cost) are
    unmined and unaddressed.
11. **Make the tier grid responsive** (stack on mobile). Finding: fixed
    4-column grid, no media query; 83% of landing-page visits are mobile.
12. **Add a "who this is NOT for" disqualifier and one admitted limitation.**
    Finding: page disqualifies no one (gate 10; disqualification sells;
    two-sided messages read as honest).
13. **Move social proof directly under the hero and add a P.S. to the final
    CTA restating promise + risk reversal.** Findings: proof sits below the
    offer (arc position); final CTA is "Ready to get started?" + bare Sign Up
    with no restatement (arc section 9).

---

*Audit generated per offer-page skill audit mode. Rewrite only after fixes are
picked from this list.*
