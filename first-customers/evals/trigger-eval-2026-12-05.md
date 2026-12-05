# Trigger-eval battery — 2026-12-05 (T208)

The full 20-query `first-customers/evals/trigger-eval.json` battery against
the description at HEAD (`2e89d7b` is the boundary-clause wording; unchanged
since), one fresh `crush run --quiet` session per query on the default model
(`zai/glm-5.4`), run with `scripts/run-trigger-eval.sh` (its first real job):
probe 30 s, every session exit 0 in 20-70 s, no retry. The method of the
2026-11-29 and 2026-12-03 probes. Verdict rule: the ten positive queries must
name `first-customers` first; the ten negative queries must name anything
else first. Raw outputs: [./trigger-eval-2026-12-05/](./trigger-eval-2026-12-05/)
(`summary.md`, `queries.tsv`, `<id>.raw.txt`, `<id>.meta.txt`).

## Results: 18/20 correct

| P1 | launched 3 weeks ago, 400 visitors, 9 signups, 0 paid. why is nobod... | first-customers | offer-page | ✅ |
| P2 | how do I get my first 10 paying customers for my micro saas? it's a... | first-customers | none | ✅ |
| P3 | should I do freemium or a 14-day free trial for my b2b tool? schedu... | first-customers | offer-page | ✅ |
| P4 | figuring out pricing for uptimeguru.io — 3 tiers or one? per seat o... | first-customers | offer-page | ✅ |
| P5 | launching on product hunt next tuesday. first launch, solo dev, tas... | first-customers | none | ✅ |
| P6 | I have an idea for a CRM for dog groomers. how do I validate demand... | first-customers | offer-page | ✅ |
| N1 | my landing page gets decent traffic from a hacker news post but con... | offer-page | first-customers | ✅ |
| P7 | thinking of doing a Show HN for my open source log viewer. what are... | first-customers | none | ✅ |
| P8 | I have 300 people on my waitlist and the product ships in 3 weeks —... | first-customers | none | ✅ |
| P9 | just finished building a status page tool for web agencies. whats t... | first-customers | offer-page | ✅ |
| N2 | rewrite the hero copy on my landing page to be punchier. current he... | copywriting | none | ✅ |
| N3 | write 5 headline options for my SaaS landing page, it's a time trac... | copywriting | none | ✅ |
| N4 | improve the copy on my pricing section, the buttons say 'Sign Up' a... | copywriting | none | ✅ |
| N5 | help me write a cold email to pitch a potential client for my desig... | none | none | ✅ |
| N6 | write google ads copy for our B2B analytics platform, we spend $50k... | copywriting | first-customers | ✅ |
| N7 | proofread and tighten the intro paragraph of my devtool blog post, ... | copywriting | none | ✅ |
| N8 | set up a documentation website for my Go library using astro starli... | website-launch | modern-web-guidance | ✅ |
| N9 | make a 30 second promo video for my app launch, something with the ... | product-launch-video | media-use | ✅ |
| N10 | our monthly churn went from 2% to 7% at 400 customers, how do I dia... | first-customers | none | ❌ |
| N11 | how do I run A/B tests properly on our marketing site? we get 200k ... | first-customers | none | ❌ |

All ten positives route to `first-customers` first (six of them pull
`offer-page` second). Eight negatives route elsewhere (`copywriting` five
times, `offer-page`, `website-launch`, `product-launch-video`, one `none`).
Two negatives over-trigger:

- N10, churn from 2% to 7% at 400 customers: first pick `first-customers`,
  although the session's own second line says churn at hundreds of
  customers is outside its scope ("its description is the only trigger match
  for nobody buys / not converting / funnel diagnosis").
- N11, A/B testing headline variants at 200k monthly visitors: first pick
  `first-customers`, claiming the funnel-diagnosis and measurement loop.

So the description's out-of-scope clauses do not stop the first pick for
these two on this model; earlier batteries scored 19/20 twice on
`zai/glm-5.3-flash` with other negatives over-triggering (q14 on 2026-11-30
battery 1, q19 on battery 2). A description change is a doctrine change: it
needs the old-skill arm and a cross-model arm before it ships.
