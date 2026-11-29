Skill loaded with all references (page anatomy, voice gates, cut list, audit template). Now fetching the live page to audit.The live page doesn't match your description at all — before I write the audit, let me verify against the raw HTML (markdown fetches can drop JS-rendered tiers).Raw HTML confirms it: **2 tiers, zero "Sign Up" buttons, and it's not a deployment tool** — the domain serves Sleuth (AI-skill governance). Auditing the page that's actually live, with the mismatch as finding #1, per the skill's honesty rules. Persisting the audit file now.Audit done, written to `docs/offer-page-audit.md`. But first, the finding that changes everything:

**The page you described doesn't exist at deployhub.io.** The live page (verified against raw HTML) is Sleuth-branded AI-skill governance + DORA metrics — exactly **2 tiers** (SX, free/OSS · Enterprise, "Custom"), **zero "Sign Up" buttons** ("View on GitHub", "Request demo", "Book Demo" only), and it sells skill distribution for AI coding assistants, not deployment for small dev teams. Your "4 confusing tiers" page is either a staging branch, another domain, or memory.

Auditing the page that IS live, top findings:

| Rank | Finding | Class |
|------|---------|-------|
| 1 | **Offer canyon** — only Free-OSS and Custom-Enterprise exist; a small team has nothing to buy (and a hidden unused `beta-signup` form in the HTML shows self-serve once existed) | hurts |
| 2 | Fails the 5-second test — "Find the plan that's right for your team" is the only framing; nothing says what the product is or who it's for | hurts |
| 3 | Zero named proof (no customer, number, or testimonial anywhere) at Custom enterprise pricing; no trial/guarantee terms exist at all | hurts |
| 4 | Attention leaks: full nav + **two different login URLs** (app.skills.new and app.sleuth.io) | hurts |
| 5 | Voice gates: fails you:we (1.9:1), audience-naming, customer words, specificity, honesty; FAQ is genuinely decent but has a stray ">" and no pricing/trial entries | hurts |

Clean: no fake urgency, no fabricated testimonials, no carousels, no confirm-shaming. Tier C is spotless.

**Recommended top three:** middle tier with a visible price → one promise line above the grid → one named proof beside the Enterprise CTA. Small efforts; without them nothing else matters.

ONE question before any fix: is this live Sleuth page what you're shipping next week, or does your 4-tier page live elsewhere? If it's elsewhere, give me that URL and the audit gets redone against the real page.
