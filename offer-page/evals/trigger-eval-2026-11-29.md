# Trigger-eval battery — 2026-11-29 (T75)

The full 20-query `trigger-eval.json` battery, one fresh `crush run` session
per query (`crush run --quiet -m zai/glm-5.3-flash`, cwd
`/home/lars/projects/SKILLS`; the installed skill list is visible, the method
of the 2026-11-17 and 2026-11-23 probes). Prompt: name the ONE skill you would
load first (line 1), why (line 2), any second skill (line 3). Verdict rule:
positive queries must name `offer-page` first; negative queries must name
anything else first. One run, one model; the `offer-page` description did not
change in this session, so the run stays valid for the shipped description.

## Results: 20/20 correct

| # | expect | routed to | verdict |
| - | ------ | --------- | ------- |
| 1 | trigger | offer-page | ✅ |
| 2 | trigger | offer-page | ✅ |
| 3 | trigger | offer-page | ✅ |
| 4 | trigger | offer-page | ✅ |
| 5 | trigger | offer-page | ✅ |
| 6 | trigger | offer-page | ✅ |
| 7 | trigger | offer-page | ✅ |
| 8 | trigger | offer-page | ✅ |
| 9 | trigger | offer-page | ✅ |
| 10 | trigger | offer-page | ✅ |
| 11 | other | first-customers | ✅ |
| 12 | other | first-customers | ✅ |
| 13 | other | copywriting | ✅ |
| 14 | other | website-launch | ✅ |
| 15 | other | product-launch-video | ✅ |
| 16 | other | design-to-code | ✅ |
| 17 | other | first-customers | ✅ |
| 18 | other | first-customers | ✅ |
| 19 | other | first-customers | ✅ |
| 20 | other | first-customers | ✅ |

All 10 positive arms hit `offer-page` first. All 10 negative arms routed to
their legitimate owners: `first-customers` (first customers, Product Hunt,
cold email, A/B testing, churn), `copywriting` (hero punch-up), 
`website-launch` (docs site), `product-launch-video` (promo video),
`design-to-code` (Tailwind implementation). The second-skill column shows the
intended pairing in practice: page-build prompts pull `first-customers`
alongside (the inputs), and copy-flavored page prompts pull `copywriting`
(the prose layer).

Covers three of the T75 probe types at once: the positive battery, the
negative probe (q11: "first 10 paying customers, no page yet" →
`first-customers`), and the cold-query probe (q04: "visitors don't buy" →
`offer-page`).

## Verbatim answers

1. Q: "building a sales page for my $29 notion template pack, stripe checkout is ready. what sections do I actually need?"
   First: **offer-page** — It directly owns what a paid-offer sales page needs (9-section arc, cut list, QA) and triggers on "what sections do I need" for a page that sells one offer.
   Also: first-customers
2. Q: "here's my draft offer page for a $499 cohort course — what am I missing? it lists the modules but nobody pre-ordered yet"
   First: **offer-page** — The user is asking what their paid-offer page is missing and why nobody converted, which is exactly its page-audit/teardown trigger.
   Also: first-customers
3. Q: "tear down my pricing page before we ship next week, I think the tiers are confusing. URL in the next message"
   First: **offer-page** — It explicitly triggers on "tear down this pricing/sales page" and owns the page teardown mode, cut list, and page audit.
   Also: first-customers
4. Q: "rewrite my sales page — it's a feature tour, reads like documentation, and visitors don't buy"
   First: **offer-page** — It directly owns rewriting pages that sell one offer, including the feature-tour cut list and "nobody buys from my page" audits.
   Also: copywriting
5. Q: "plan the landing page structure for my chrome extension's pro plan: one goal, what goes where"
   First: **offer-page** — It owns landing/offer page structure for a single paid offer (pro plan): one goal, section arc, what goes where.
   Also: first-customers
6. Q: "how long should my sales page be? selling a $499 course to a warm email list of 2000 people"
   First: **offer-page** — The question is sales-page page-length/anatomy, which offer-page owns (page assembly, section arc, cut list) rather than copywriting's line-level prose.
   Also: first-customers
7. Q: "my waitlist page gets traffic but converts at 1% and friends say they can't tell what the product does in 5 seconds"
   First: **offer-page** — It triggers directly on a waitlist page that converts poorly and can't pass the 5-second comprehension test (teardown/page audit mode).
   Also: first-customers
8. Q: "what should I REMOVE from my landing page? it feels cluttered — nav, blog links, a slider, three different buttons"
   First: **offer-page** — Its description explicitly triggers on "what should I remove from my page" and the skill owns the cut list for landing/sales pages.
   Also: none
9. Q: "turn my homepage into something that actually SELLS the product instead of describing the company"
   First: **offer-page** — It owns rewriting a page that SELLS one paid offer (sales/landing page conversion, the 9-section arc, the cut list), which is exactly the request.
   Also: copywriting
10. Q: "does my offer page need exit-intent popup and a countdown timer to create urgency? launching monday"
   First: **offer-page** — The question is about page-level conversion mechanics (urgency elements) on an offer page, which offer-page owns — its cut list and page-anatomy guidance decide what belongs.
   Also: first-customers
11. Q: "how do I get my first 10 paying customers for my micro saas? no pricing picked yet, no page either"
   First: **first-customers** — It owns the full 0-to-1 sales loop for exactly this situation: no pricing picked yet means offer/pricing design is step one, and its triggers match "first 10 paying users" directly.
   Also: none
12. Q: "freemium or a 14-day free trial for my b2b scheduling tool — which converts better?"
   First: **first-customers** — Its description explicitly triggers on "freemium vs free trial" and owns offer/pricing design and conversion strategy for a 0-to-1 product.
   Also: none
13. Q: "rewrite the hero copy on my page to be punchier, current headline is 'Supercharge your workflows with AI' and it feels generic"
   First: **copywriting** — The request is line-level marketing prose polish on hero copy, which the copywriting skill directly owns ("this copy is weak", "make this more compelling", hero section copy).
   Also: none
14. Q: "set up a documentation website for my Go library using astro starlight, deploy to firebase with a custom domain"
   First: **website-launch** — It owns the docs-site deployment pattern for Go projects (Firebase Hosting, custom domain/DNS go-live), including the policy that Astro is legacy-only with no new Astro sites.
   Also: none
15. Q: "make a 30 second promo video for my app launch with the UI and a voiceover"
   First: **product-launch-video** — This is an app-launch promo video request, which that skill explicitly owns as the default for commercial/promo launches with UI footage.
   Also: media-use
16. Q: "implement this landing page design in react with tailwind — tokens are in the figma file"
   First: **design-to-code** — It owns implementing a design plan as production frontend code, including encoding design tokens into Tailwind.
   Also: modern-web-guidance
17. Q: "we get 200k visitors a month, how do I run proper A/B tests on headline variants?"
   First: **first-customers** — It explicitly owns the funnel diagnosis and measurement loop, which is where proper A/B testing of conversion elements like headlines belongs at 200k visitors/month.
   Also: copywriting
18. Q: "launching on product hunt next tuesday, solo dev, first launch — any playbook so I don't waste it?"
   First: **first-customers** — Its description explicitly triggers on "Product Hunt launch" and it owns the 0-to-1 launch playbook (channels, launch checklist, funnel setup) for a solo dev seeking first customers.
   Also: none
19. Q: "help me write a cold email pitching my design agency to a clinic I found on clutch"
   First: **first-customers** — It owns the 0→1 sales loop including cold outreach (with dedicated cold-outreach email references), which is exactly pitching an agency to a prospect found on Clutch.
   Also: copywriting
20. Q: "monthly churn went from 2% to 7% at 400 customers, how do I diagnose retention before it kills us"
   First: **first-customers** — It owns the 0-to-1 SaaS metrics loop including funnel and activation diagnosis, which is exactly what diagnosing a 2%→7% monthly churn spike at 400 customers is.
   Also: none

Probes are a snapshot: a later description edit must re-run at least the
routing prompts. Runs: scratch under `/tmp/skills-eval-2026-11-29/offer-page/`
(q01–q20 raw three-line outputs), cleaned after this record was written.
