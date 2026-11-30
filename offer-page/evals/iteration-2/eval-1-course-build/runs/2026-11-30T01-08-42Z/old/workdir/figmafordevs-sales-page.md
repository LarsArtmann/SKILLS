# figmafordevs.com — Sales Page Build Kit

Output of the offer-page skill. One page, ONE goal: **buy**. Nothing else on
the page competes with the Stripe checkout.

## 0. Five-second contract (the page exists to serve these)

1. **What is it:** a $49 self-paced course that teaches frontend developers
   Figma (auto layout, variables, Dev Mode) by rebuilding real components.
2. **Who it's for:** frontend developers who receive designs in Figma and
   lose hours translating them into code.
3. **What happens next:** buy through Stripe, instant access, [guarantee —
   see missing inputs].

## Traffic temperature → length

Primary launch traffic = your 600-subscriber list (warm: they know you) at a
low price ($49). That means **short-medium page, 250–725 words total**, no
padding. Every section below does arc work; if a section can't name its job,
cut it. Cold traffic (SEO/social later) can tolerate the full arc unchanged.

## 1. Skeleton — sections and order (9-section arc, skip rules applied)

| # | Section | Keep? | Job | Budget |
|---|---------|-------|-----|--------|
| 1 | Hero: headline + subhead + CTA + visual + micro-proof | KEEP (never skip) | 5-second test: what, who, what next | ~50 w |
| 2 | Social proof strip | KEEP (you have 3 real testimonials) | Instant credibility under the promise | ~20 w |
| 3 | Problem ("sound familiar") | KEEP, **compressed** (audience is problem-aware; they already feel the pain — recognition, not agitation) | Pain in their words, cost of inaction | ~60 w |
| 4 | Mechanism ("how it works") | KEEP (never skip) | Why the outcome is believable: the rebuild-real-components method + demo GIF | ~60 w |
| 5 | Modules → outcomes | KEEP (never skip — devs buy features, translated) | One block per module, each tied to an outcome with a number | ~120 w |
| 6 | Testimonials | KEEP (never skip; you have 3) | Specific outcomes from matching ICPs | ~120 w |
| 7 | Offer block | KEEP (goal = buy) | Value stack, $49, guarantee adjacent to price | ~80 w |
| 8 | FAQ | KEEP, **mined-only** (never skip; sourcing gate applies) | Real objections from beta readers + subscriber replies | ~120 w |
| 9 | Final CTA + P.S. | KEEP (never skip) | Restate promise + risk reversal | ~40 w |

## 2. Hero (drafted; run the 5-second test on 3 fresh readers before launch)

**Headline (primary):**

> Ship the design the day it lands in Figma.

**Subhead (mechanism + audience):**

> A self-paced course for frontend developers: learn the Figma your job
> actually needs — auto layout, variables, Dev Mode — by rebuilding real
> components in [X] hours.

**CTA button:** `Get the course — $49`
**Friction reducer (next to button):** `30-day money-back, no questions asked · instant access` *(placeholder terms — must match your real refund policy)*
**Micro-proof (under CTA):** `3 beta readers shipped with it · 600 devs on the newsletter` *(keep only what is literally true — see missing inputs)*
**Visual:** the product itself — a side-by-side GIF: real Figma file on the
left, the rebuilt coded component on the right. No illustration, no carousel.

**Runners-up (A/B candidates, both from the same variant pass):**

> Turn Figma files into clean code — without the handoff ping-pong.

> The Figma skills frontend devs actually need. Nothing else.

**Gate check on the hero:** grade ≈ 4 ✓ · you:we = ∞ (zero "we") ✓ ·
audience named ("for frontend developers") ✓ · number on the promise
([X] hours, $49) ✓ · verb-first CTA naming the get, ≤5 words ✓ ·
honesty: guarantee + limitation lines required lower on page ⚠.
**Open gate:** verbatim customer phrase (gate 5) — paste the sharpest REAL
beta-reader sentence into the problem section or subhead slot. Do not invent.

## 3. Section-by-section drafting notes

### §3 Problem ("sound familiar") — candidate bullets, swap in real VoC

- The file opens. Forty frames, no labels. Where do you start?
- Auto layout says one size, the spec says another. You guess.
- A "small tweak" costs three days of designer ping-pong.

*(Gate 5 needs ≥1 verbatim phrase from beta readers or subscriber replies on
the page. If your testimonials contain one, lift it here verbatim.)*

### §4 Mechanism

> You don't watch theory. Each module hands you a real Figma file. You
> rebuild the component in code, compare against the design, and the gaps
> are the lesson.

Add a 60–90s click-to-play demo video or GIF (captioned, no autoplay sound).

### §5 Modules → outcomes (template — replace with the REAL module list)

| Module | Outcome (one line, with a number) |
|--------|-----------------------------------|
| Auto layout | Turn any layout tree into flexbox/grid in minutes, not guesswork |
| Variables & modes | Match the designer's tokens 1:1 across light/dark |
| Dev Mode | Pull measurements and assets without one Slack ping |
| Handoff workflow | Cut the "quick question" thread per component |

### §6 Testimonials — the quality bar

Each of the 3 must carry: real name, role matching the ICP ("frontend dev at
…"), and a before→after outcome ("I stopped asking what the 20px gap was"). A
quote that only says "great course, loved it" is worthless — cut it or go
back to that beta reader with one question: *"What did you ship differently
after the course?"* and quote the answer.

### §7 Offer block

- Value stack: core course ([X] modules, [Y] hours) + any real bonuses, each
  with a value. No invented bonuses.
- Price: **$49. One payment. Yours forever.** (visible here — no late costs)
- Guarantee **adjacent to the price**, dated and unconditional, with the
  concrete action: *"If it doesn't save you time in 30 days, reply to your
  receipt email and I refund every cent. No forms."*
- Urgency only with a true reason-why (a real founding-price sunset date you
  will honor). No countdown timers otherwise.

### §8 FAQ — sourcing gate: mined only, never invented

Fill the worksheet (`assets/objection-faq-worksheet.md`, Part 1) from: beta
reader questions, subscriber reply emails, DMs. Candidates to VERIFY (hypotheses
only — cut any with no real source behind it):

1. "I just use Dev Mode — do I still need this?"
2. "Is this for juniors or seniors?"
3. "Do I need a paid Figma plan?" (factual answer)
4. "How long do I keep access?" (state it plainly, e.g. forever)
5. "What if it doesn't help me?" → point at the guarantee mechanics

Each answer: 1–3 sentences, first sentence answers outright, ends pointing
back at the CTA.

### §9 Final CTA + P.S.

> **[Get the course — $49]**
> *30-day money-back · instant access*

> P.S. You can refund this in one click within 30 days. The only real cost of
> skipping it is another sprint spent decoding a Figma file by trial and error.

## 4. Cut-list rules baked into the build (Tier A/B/C)

- **No site navigation** — logo + the one CTA; legal links in footer only.
- **No carousels, no exit-intent popup, no fake countdown, no cookie wall.**
- **Price visible** on the page including the CTA — no "contact us", no
  surprise costs at checkout (Stripe hosted checkout shows the total; state
  tax handling if relevant).
- **No forced account creation** — Stripe's email-only guest checkout.
- **One video, click-to-play, captioned.** 1–2 real trust marks max (Stripe,
  SSL). No badge piles.
- **Load < 2s, mobile-first** (83% of landing-page visits are mobile).
- Language at grade ≤ 7; ≤ 140 three-syllable words on the whole page.

## 5. Missing inputs (page cannot ship until these are real)

| # | Missing input | Needed for | Default I used |
|---|---------------|-----------|----------------|
| 1 | Real guarantee terms you will honor exactly | CTA, offer block, P.S. | 30-day money-back (placeholder) |
| 2 | True course numbers: modules, hours, components rebuilt | headline, modules, offer | [X] / [Y] placeholders |
| 3 | Verbatim text of the 3 beta testimonials | gate 5, proof section | slot marked |
| 4 | Whether the 600 list is dev-specific | micro-proof honesty | assumed yes — verify |
| 5 | Real objection sources (beta questions, reply emails) | FAQ entries | candidates flagged as hypotheses |

## 6. Pre-launch QA (skill step 10)

- [ ] 5-second test with 3 fresh readers — clarity only
- [ ] Mobile load < 2s
- [ ] Click the FULL buy path with a real card (Stripe test then live)
- [ ] Every claim on the page checkable (numbers, testimonial names)
- [ ] All ten voice gates re-run on the assembled full page
- [ ] Refund path tested once, end to end

Next step after structure passes: fill `assets/copy-brief.md` and hand to the
copywriting skill for line-level polish, then design-to-code for build.
