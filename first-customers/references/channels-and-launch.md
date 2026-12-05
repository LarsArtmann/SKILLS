# Channels & Launch — Where the First Customers Come From

What 497 Indie Hackers founder interviews actually show — channels ordered
by how often founders mention them: SEO-after-another-channel first ("most
founders talked about SEO"), then launch platforms (Product Hunt, BetaList),
app marketplaces, subreddits, cold email, "powered by" marketing, Hacker
News, SEO-from-day-one, proactive word of mouth, software directories, and
freelancing marketplaces
([channel analysis](https://www.indiehackers.com/post/11-marketing-channels-that-consistently-work-for-founders-rBltLPaWjLQ9xHZiSqOW);
criteria: 5+ founders per channel; re-verified from the raw page 2026-11-29).
Mention frequency is not a 0→1 recipe — most interviewees were already past
their first customers. The sequence this skill teaches — **warm network, then
one niche community you already participate in, then a launch spike** — is
practitioner doctrine (30x500's "sell to people who already pay", Rob
Walling's stair-step), not this dataset. Paid ads and SEO pay later, not at
0→1.

## Channel decision (audience you already have?)

| Situation                                           | First channel                                                                                   | Second                             |
| --------------------------------------------------- | ----------------------------------------------------------------------------------------------- | ---------------------------------- |
| You have an audience/followers/list                 | Launch post to them (email is the highest-converting channel, 19.3% on average — Unbounce 2024) | Product Hunt after the soft launch |
| No audience, niche community exists for the problem | Participate (weeks), then share as a member                                                     | Directories                        |
| No audience, no community, B2B                      | Founder cold outreach (personalized, tiny volume)                                               | Communities of your ICP            |
| Developer tool                                      | Show HN + relevant subreddits                                                                   | Open source a piece                |

One channel at a time — Rob Walling's stair-step rule: grow the first channel
until it plateaus, then add the next ("focus on figuring out one way of
generating customers, instead of trying to master all the different traffic
channels at once").

## Soft launch → public launch sequence

1. **Pre-launch page** with email capture (the Buffer move: pricing buttons on
   a page with no product — Pieter Levels' favorite demand test; "the only
   real validation is people paying"). The capture→launch email sequence:
   [./waitlist-emails.md](./waitlist-emails.md).
2. **Warm soft launch**: personal network + tiny community post. First 5-20
   users, fix what breaks, collect the first testimonials.
3. **Public launch**: Product Hunt / Show HN / Reddit, one per week, never the
   same day, each with its own tailored post.
4. **Re-launch**: every meaningful feature/anniversary is a launch (Levels:
   keep re-launching). Marc Lou's ShipFast did ~$6k in its first 48h on PH
   after a year of build-in-public priming — the launch converts the audience
   the channel didn't build.

## Product Hunt

- Numbers to expect: a good launch is on the order of 10k visits, of which
  few try the product (levels.io's reported experience in _MAKE_; the book's
  online text is deliberately obfuscated, so the wording could not be
  re-verified 2026-11-29 — treat it as a practitioner's ballpark): PH is a
  spike + badge + backlink, not a business.
- Mechanics: launch early in the day PT so the full day accumulates
  engagement; the maker posts a first comment telling the build story; answer
  every comment for 24h; badge on the site afterward.
- Prepare: assets (GIF demo, gallery), a shipped product (not a waitlist —
  launch-day visitors must be able to actually try it), and your warm audience
  notified WITHOUT asking for upvotes (asking friends to upvote is against
  HN/PH culture and backfires algorithmically).

## Hacker News — Show HN (official rules, news.ycombinator.com/showhn.html)

Fetched verbatim requirements:

- "Show HN is for something you've made that other people can play with."
- Must be **personally worked on, non-trivial** ("don't post quickly-generated
  one-offs"), and you must **be around to discuss** it.
- "Make it easy for users to try your thing out, **ideally without barriers
  such as signups or emails**."
- **Off topic**: blog posts, sign-up pages, newsletters, landing pages,
  fundraisers — "Don't post landing pages."
- "Please don't ask friends to upvote or comment."
- Present work with "how and why" (the linked HN talk "tips"): lead with what
  it does and what's interesting technically; plain speech, no marketing
  language; engage skeptics with data.

## Reddit / communities

- Self-promo is policed: the 9:1 rule (be a genuine contributor the other 9
  times) and subreddit-specific rules. Accounts created on launch day read as
  press releases and get filtered.
- Choose the niche sub where the PROBLEM lives (r/Bookkeeping, not r/SaaS)
  when possible; r/SideProject and r/InternetIsBeautiful accept maker posts
  broadly.
- Format that works: the honest build story with numbers, answering every
  comment, no link in the title (put it in a comment or profile).

## X / build in public

Marc Lou: "Twitter is big. That's where I get my first users all the time" —
the two tactics that worked at even ~1k followers: (1) a catchy headline that
challenges the status quo, (2) a killer demo video. Post the process (build
clips, numbers, mistakes); the audience converts at launch. Levels' version:
launch publicly, share revenue numbers, iterate loudly — transparency IS the
marketing for solo products.

## Directories (low effort, slow trickle)

Submit once, forget: Uneed, BetaList (pre-launch), SaaSHub, AlternativeTo
("alternative to X" traffic), Futurepedia / AI directories if AI-adjacent,
plus every niche directory for your category. Expected value: single-digit
visitors/day each, compounding backlinks; do them in one batch, never
re-submit.

## Founder cold outreach (B2B with no audience)

Tiny volume, high personalization — the full recipe (list building, email
anatomy, 3-touch sequence, Mom-Test replies, compliance floor) lives in
[./cold-outreach.md](./cold-outreach.md). The one rule that survives
summarization: at 0→1 you need 10 customers, not 10,000 leads — 20
researched emails/day beats 2000 blasted.

## What NOT to spend on at 0→1

- **Paid ads**: CACs have risen ~55% in five years pre-2022 and keep climbing
  (ProfitWell via ProductLed); ads need a converting funnel + LTV headroom you
  don't have yet.
- **SEO**: real but slow (6-12 months); start the content engine, expect
  nothing at 0→1. Exception: "alternative to \<competitor\>" pages when a big
  competitor exists — build them early, they rank easier.
- **Brand/social-media presence everywhere**: one platform, done properly,
  beats five abandoned accounts.

## Sources

- IH channel analysis: <https://www.indiehackers.com/post/11-marketing-channels-that-consistently-work-for-founders-rBltLPaWjLQ9xHZiSqOW>
- Show HN guidelines (official): <https://news.ycombinator.com/showhn.html>
- Walling stair-stepper: <https://robwalling.com/essays/2015/03/26/the-stair-step-method-of-bootstrapping>
- Levels launch doctrine: <https://levels.io/12-startups-12-months/>, <https://readmake.com/>
- Marc Lou playbook: <https://book.marclou.com/>, <https://shipfa.st/>
- Sales Safari (finding where crowds gather): <https://stackingthebricks.com/video-sales-safari-in-action/>
- Unbounce channel conversion data: <https://unbounce.com/conversion-benchmark-report/>
