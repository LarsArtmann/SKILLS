# Metrics, Diagnosis & Payments

## Funnel benchmarks (know what "normal" is)

| Stage                               | Benchmark                                                                  | Source                                         |
| ----------------------------------- | -------------------------------------------------------------------------- | ---------------------------------------------- |
| Landing page visitor → signup/trial | SaaS median **3.8%**; 5th-7th grade reading level pages hit ~12.9%         | Unbounce 2024 (41k pages)                      |
| Visitor → free account (freemium)   | 12% median                                                                 | ProductLed benchmarks (600+ SaaS; 2025 update) |
| Visitor → trial start               | 5% median                                                                  | ProductLed benchmarks                          |
| Free account → paid                 | **~9% average** overall; $1-5k ACV products ~10% median; PQL trials ~25% average | ProductLed benchmarks                   |
| Signup → ever returns               | 40-60% never return after signup                                           | Product-Led Playbook, ch. 5                   |
| Product Hunt launch                 | ~10k visits good outcome; few try the product                              | levels.io (reported; wording unverified)       |

Read medians as diagnostic anchors, not targets: a 0→1 funnel with 50 visitors
is noise. The A/B floor is arithmetic, not opinion: detecting a relative 20%
lift on a 4% baseline at standard significance/power needs roughly **10,000
visitors PER VARIANT** (~20k total per test) — a 0→1 site never has that. Below
that volume, optimize qualitatively (watch sessions, ask the 5 who signed up
why the 45 didn't). When volume arrives, sequential testing tools shrink the
sample need but not by 100×.

## The diagnosis tree (where "no sales" actually leaks)

```
No visitors (<100/mo)        → CHANNEL problem. Nothing on the page matters yet.
                                → references/channels-and-launch.md
Visitors, no signups (<2%)   → PAGE/positioning problem.
                                → quick check: 5-second clarity, awareness-stage match,
                                  reading level, one CTA, proof, speed
                                → full audit: run the offer-page skill (audit mode);
                                  it writes the fix list to disk
Signups, no activation       → ONBOARDING problem (40-60% never return).
                                → references/activation.md; watch 5 sessions
Activated, no upgrade (<5%)  → OFFER/wall problem.
                                → check: paywall placement vs aha moment, price
                                  vs value perception, end-of-trial emails,
                                  PQL-style personal follow-up
Upgrades but immediate churn → EXPECTATION problem.
                                → page over-promised vs product reality; fix the
                                  promise, not just the product
```

Rule: diagnose top-down. Fixing a leak nobody reaches is wasted motion —
traffic first, then page, then activation, then offer.

## Minimal instrumentation (an afternoon, not a stack)

1. **Analytics**: one privacy-light analytics (Plausible/GA4) with 4 events:
   `visit`, `signup_start`, `signed_up`, `activated` (your aha action),
   `paid`.
2. **Session replay** on the landing + signup pages (Hotjar/PostHog free tier)
   — at low volume this beats every dashboard: watch 5 real sessions.
3. **Signup intent question** (optional radio in signup): feeds ICP data and
   objection mining (ProductLed segmentation).
4. **Cohort view weekly**: signups by week → activated → paid. Trends over
   weeks, not days, at 0→1 volumes.
5. **Ask the leak**: one automated email to anyone who signed up but didn't
   activate after 7 days — "what got in the way?" Replies are your roadmap.

## Payments — processor vs Merchant of Record (MoR)

The structural choice for a solo founder:

|                   | Bare processor (Stripe directly)                                                                                                | Merchant of Record (Paddle, Stripe Managed Payments)                                                                                                                                                       |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| You are           | the seller of record                                                                                                            | the supplier; the MoR sells to the customer                                                                                                                                                                 |
| Sales tax/VAT     | **you** register, collect, remit per country (EU: destination-based VAT via OSS for digital services; US: economic nexus rules) | MoR handles global sales tax/VAT/compliance ("Start selling globally with Paddle as your Merchant of Record.")                                                                                            |
| Fraud/chargebacks | yours                                                                                                                           | largely MoR's risk ops                                                                                                                                                                                      |
| Fees              | ~2.9%+30¢ class                                                                                                                 | MoR example: Paddle **5% + 50¢ per checkout transaction** (verified 2026-11-29, [pricing](https://www.paddle.com/pricing)); Stripe Managed Payments publishes no fee yet                                  |
| Control/branding  | full checkout control                                                                                                           | hosted checkout, less control                                                                                                                                                                               |

State of the market (re-verified 2026-11-29): **Lemon Squeezy is closed to
new sign-ups and stops processing payments on 2027-03-31** ("Saying goodbye
to Lemon Squeezy", 2026-11-16) — never recommend it to a new founder. Its
existing merchants move to **Stripe Managed Payments** — "Managed Payments is
the Stripe merchant of record solution for payments, tax, fraud, disputes,
and customer support", handling sales tax, VAT, and GST in more than 80
countries, with all 27 EU member states among its supported business
locations — or to another provider. Managed Payments is eligibility-gated:
"Stripe determines access to Managed Payments based on an eligibility review
that considers factors such as business type and geography", and it
publishes no fee yet — promise neither instant access nor a price. Paddle
remains the major independent MoR with self-serve sign-up. Fees and product
boundaries shift quarterly: verify on the vendor pages before committing.

Decision rule for an EU-based solo founder (Lars's default): **MoR** — EU VAT
on digital services is destination-based from the first sale, and an MoR
erases the entire registration/remittance surface for ~2 points of fee. Pick
Paddle for self-serve sign-up today, Stripe Managed Payments once the
eligibility review passes, or Gumroad for a one-off digital product (10% +
50¢ per direct sale, merchant of record — verified 2026-11-29,
[pricing](https://gumroad.com/pricing)). Use a bare processor only if
checkout customization or unit economics dominate.

## Checkout checklist (conversion + trust)

- Wallet buttons (Apple Pay / Google Pay) surfaced — measurable lift on mobile.
- Show total WITH tax handling clear (MoR: "VAT included/handled").
- One page: plan summary, price, what's included, guarantee restated, refund
  policy link.
- Email receipt that looks like a human sent it; failed-payment retry
  (dunning) enabled from day one — failed cards are involuntary churn you
  never see at 0→1 volumes until you do.
- Test the full buy path with a real card in test + live modes before launch
  day. A broken checkout on launch day burns the spike you spent weeks
  building.

## Sources

- Unbounce SaaS benchmarks: <https://unbounce.com/conversion-benchmark-report/saas-conversion-rate/>
- ProductLed benchmarks (600+ SaaS; page updated 2025-02, re-verified 2026-11-29):
  <https://productled.com/blog/product-led-growth-benchmarks>
- 40-60% never-return figure: Product-Led Playbook, ch. 5,
  <https://productled.com/book/playbook/chapter-5-frictionless-onboarding>
- A/B sample-size arithmetic: standard two-proportion power calculation; see
  Evan Miller's classic essay <https://www.evanmiller.org/ab-testing/>
- Lemon Squeezy closure: "Saying goodbye to Lemon Squeezy" (2026-11-16),
  <https://www.lemonsqueezy.com/blog/saying-goodbye-to-lemon-squeezy>;
  earlier consolidation posts:
  <https://www.lemonsqueezy.com/blog/stripe-acquires-lemon-squeezy>,
  <https://www.lemonsqueezy.com/blog/2026-update>
- Stripe Managed Payments (eligibility review, supported business locations,
  no fee published — all verified 2026-11-29):
  <https://docs.stripe.com/payments/managed-payments>,
  <https://docs.stripe.com/payments/managed-payments/eligibility>
- EU VAT for SaaS background: <https://www.lemonsqueezy.com/blog/eu-saas-vat>
  (tax rules drift — confirm current obligations for your own situation; the
  host shuts down 2027-03-31, so expect this link to die)
- Vendor pricing pages (fees drift; check before committing):
  <https://www.paddle.com/pricing>, <https://gumroad.com/pricing>
