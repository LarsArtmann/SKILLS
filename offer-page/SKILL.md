---
name: offer-page
description: >-
  Use when the user asks to build, rewrite, or tear down a page that SELLS
  one paid offer — sales page, offer page, landing page, pricing page,
  waitlist page. Triggers on "offer page", "sales page", "landing page", "pricing page", "build a page that
  sells/converts", "perfect offer page", "what does my page need", "what
  should I remove from my page", "nobody buys from my page", "tear down this
  sales page", "why doesn't my page convert". Delivers the non-negotiable
  sections, the cut list, mechanical voice gates, and pre-launch QA. The
  offer strategy (what to sell, positioning, pricing design, the 0-to-1
  funnel) belongs to first-customers; line-level prose polish to copywriting;
  visual/frontend implementation to design-to-code.
metadata:
  tags: sales, conversion, landing-page, offer, copywriting, marketing, pricing
---

# Offer Page — build a page that sells

One page, ONE goal, ONE reader. The #1 failure mode is the page that
**describes** (feature tour, company story, jargon) instead of **sells**
(one reader, one promised outcome, one action). Guard: every section either
advances the promise, proves it, or removes a blocker — everything else gets
cut. A mediocre page selling a sharp offer beats a beautiful page selling a
foggy one; if the offer is the problem, stop and fix it upstream
(first-customers) before touching copy.

## Inputs — do not start prose without them

| Missing input                                                                                                                                  | Get it from                                                                                    |
| ---------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| The offer: what they get, price, guarantee                                                                                                     | first-customers Step 3 (offer-and-pricing)                                                     |
| ONE reader: ICP (ideal customer profile), their verbatim words, awareness stage (how far the reader already knows the problem and the product) | first-customers Steps 1-2 (research, positioning)                                              |
| ONE goal: buy / start trial / join waitlist / book demo                                                                                        | decide now — exactly one; a page for two goals converts for neither                            |
| Proof that actually exists today                                                                                                               | first-customers Step 5 — the proof ladder (rungs usable today; borrow trust at zero customers) |

## Build procedure

Every step ends with a completion criterion: the step is done when that
condition holds, not when its verbs were performed. A criterion that cannot
hold means an input is missing — go to the step (or the upstream skill) that
produces it instead of writing around the gap.

A partial request ("draft the hero") still runs every step that touches what
was drafted — the voice gates and the cut list included. Close every build
with a handover table, one row per step: `met` / `not met` / `pending`, each
with its evidence or the input it waits on. A step nobody checked is pending,
not done. A fact you do not have (module count, quote wording, guarantee
terms) is a bracketed CAPITALS placeholder listed in that table as an input
the user must supply — never a plausible invention or an unchosen default.

0. **Write the 5-second contract first**: three plain sentences — what is it,
   who is it for, what happens next. If you cannot write them, an input is
   missing; go upstream. Every section below exists to serve these three
   sentences.
   Done when: someone who has never seen the product answers all three from
   the sentences alone.
1. **Skeleton** — pick sections from the 9-section persuasion arc with its
   skip rules, and set length by traffic temperature (colder and pricier =
   longer; zero padding): [./references/page-anatomy.md](references/page-anatomy.md).
   Done when: every kept section has a one-line thesis and every skip cites
   the traffic fact that justifies it.
2. **Hero** — name the reader's awareness stage in one line (unaware,
   problem-, solution-, product- or most-aware; stage→headline table in
   page-anatomy.md), then a headline matched to it (draft 25-50 variants,
   keep the clearest, not the cleverest), subhead = the mechanism ("how"),
   the product itself as visual, CTA that names the get + a friction reducer
   ("No credit card · 2-minute setup"), one micro-proof line (a number or
   logo line under the CTA).
   Done when: the stage is stated, a fresh reader passes the 5-second test on
   the hero alone, and the button names what they get.
3. **Body** — problem in the reader's verbatim words, then mechanism, then
   features each translated into an outcome the reader wants.
   Done when: no feature line survives without an outcome plus a number,
   timeframe, or named proof.
4. **Proof** — only what exists. Zero customers → founder identity + live
   demo + guarantee on your name.
   Done when: every proof element is named, ICP-matching, recent, and states
   a checkable outcome — anything vague, anonymous or outcome-free is
   deleted, not softened.
5. **Offer block** — enumerate the value stack (core + named bonuses with
   values), anchor (a reference price or summed value the real price is set
   against), dated unconditional guarantee adjacent to the price,
   ~3 tiers with the recommended one centered. Urgency only with a true
   reason-why.
   Done when: the full price (taxes and fees included), the complete stack,
   and the refund terms are all visible inside the block.
6. **FAQ** — one entry per real objection, mined from reviews/support/communities,
   never invented; each answer points back to the CTA. Fill
   [./assets/objection-faq-worksheet.md](assets/objection-faq-worksheet.md)
   (Part 1 = mining, owned by the first-customers strategy layer; Part 2 = assembly).
   Done when: every entry traces to a mined source row in the worksheet and
   its answer ends pointing back at the CTA.
7. **Final CTA + P.S.** — restate the promise and the risk reversal (the
   guarantee).
   Done when: the closing block still makes the sale to a reader who scrolled
   straight to it.
8. **Voice gates** — run all ten mechanical pass/fail tests; the gate table
   and the way to measure each live in
   [./references/voice-and-gates.md](references/voice-and-gates.md).
   A page that fails a gate is not done, whatever it looks like.
   Done when: all ten gates are recorded pass/fail with their measured values
   (grade, hard-word count, you:we counts) — an impression is not a result.
9. **Cut-list pass** — delete everything on the three-tier cut list:
   A = measurably hurts conversion (nav, competing CTAs, late costs, form
   bloat), B = wastes attention (stock photos, cookie walls), C = destroys
   trust (fake urgency, fabricated proof): [./references/cut-list.md](references/cut-list.md).
   Done when: a top-to-bottom sweep finds none of the 20 cut-list items.
10. **QA before launch** — fresh-reader 5-second test (test clarity only);
    load < 2s; check mobile first (83% of landing-page visits are mobile);
    click the FULL buy path with a real payment; confirm every claim on the
    page is checkable.
    Done when: the measured load time, a mobile screenshot, and a completed
    test payment exist as artifacts, not recollections.

For line-by-line prose polish after the structure passes, fill
[./assets/copy-brief.md](assets/copy-brief.md) and hand it to the copywriting
skill — the brief pins WHAT the page argues; copywriting decides HOW each
line reads.

## Mode: audit (page already exists)

Audit before proposing anything; nothing is rewritten until the user picks
fixes. Write the audit into a copy of
[./assets/audit-fix-list-template.md](assets/audit-fix-list-template.md)
(fill every slot; its findings table is the audit order, 5-second test
first) and persist it to disk (default
`<target-repo>/docs/offer-page-audit.md`, or wherever the user prefers) — a
chat-only audit evaporates. Close with ONE question — which fixes to apply
now — plus a recommendation (the top three and why); ask it as the last
line of your message in plain text, not through the question tool, which
never returns in a non-interactive session. If the page is fine but there
is no traffic or no activation, that is a funnel problem — first-customers.

## Honesty rules (always)

- No fabricated testimonials, user counts, review scores, or urgency — an
  honest page from a checkable person is the compounding asset.
- Every deadline, cap, and founding price is real and honored exactly.
- Name the limitations and who the offer is NOT for — disqualification sells.
- Drafted copy — the friction reducer and micro-proof line included — states
  only what the user supplied, in the user's own numbers ("600 subscribers",
  not "600+".

## Related skills

- **first-customers** — owns the funnel: the offer, positioning, pricing
  design, proof ladder, launch channels.
- **copywriting** (third-party) — prose polish per line, via the copy brief.
- **design-to-code** / **frontend-design** — visual and frontend
  implementation once the persuasive structure passes its gates.
- **product-launch-video** — a demo video's hook must restate the page's
  headline promise; video and page telling different stories depress both.
