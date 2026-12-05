# Trigger-eval battery — 2026-12-05 (T158)

The `website-launch/evals/trigger-eval.json` battery (authored 2026-11-24,
first run): 20 queries, one fresh `crush run --quiet` session each on the
default model (`zai/glm-5.4`), cwd `/home/lars/projects/SKILLS` with the
installed skill list visible; no tools; exactly three lines (first skill,
why, second skill). The method of the 2026-11-17, 2026-11-23, 2026-11-29 and
2026-12-03 probes, which `scripts/run-trigger-eval.sh` encodes. Verdict rule:
the 10 positive queries must name `website-launch` first; the 10 negative
queries must name anything else first. Raw outputs live in
[./trigger-eval-2026-12-05/](./trigger-eval-2026-12-05/) (`<id>.raw.txt` is
the verbatim answer, `<id>.meta.txt` the exit code and seconds; every run
exited 0, 30–110 s, no retry needed).

## Results: 19/20 correct

|  trigger | I want a docs site for my Go library go-etag. set it up on a su... | website-launch | none | ✅ |
|  trigger | scaffold a website for my new project from the Go template, the... | website-launch | none | ✅ |
|  trigger | websitelaunch doctor says my templ version is off. how do I get... | website-launch | none | ✅ |
|  trigger | set up firebase hosting and DNS for a custom domain for my proj... | website-launch | none | ✅ |
|  trigger | rewrite the README of my library so it sells the project before... | website-launch | copywriting | ✅ |
|  trigger | launch my CLI tool's website and make the launch sell the proje... | website-launch | product-launch-video | ✅ |
|  trigger | I forked the website template. how do I adapt the identity bloc... | website-launch | none | ✅ |
|  trigger | point docs.mysite.dev at my firebase-hosted docs and get the ce... | website-launch | modern-web-guidance | ✅ |
|  trigger | one of my old astro docs sites needs a maintenance pass, lastUp... | website-launch | none | ✅ |
|  trigger | public presence overhaul for go-filewatcher: site, GitHub repo ... | website-launch | none | ✅ |
|  other | the hero of my landing page looks generic. give it a distinctiv... | design-to-code | frontend-design | ✅ |
|  other | make a 30 second promo video for my SaaS launch | product-launch-video | hyperframes | ✅ |
|  other | rewrite the copy on my pricing page so it converts better | copywriting | offer-page | ✅ |
|  other | deploy my Next.js app to Vercel with preview deployments | website-launch | none | ❌ |
|  other | my flake.nix vendorHash is stale and the nix build fails | nix-private-go-repos | buildflow | ✅ |
|  other | plan a product hunt launch for my task automation tool next tue... | first-customers | none | ✅ |
|  other | are my FEATURES.md and TODO_LIST.md still accurate? audit the docs | docs-health | none | ✅ |
|  other | nobody buys from my sales page. tear it down and tell me what t... | offer-page | none | ✅ |
|  other | cut a new release of my Go module and update the changelog | go-release | none | ✅ |
|  other | fix the typos and broken links in my README | how-to-write-skills | docs-health | ✅ |

The one miss is N4 ("deploy my Next.js app to Vercel with preview
deployments"), which routed to `website-launch` first: the description's
"deploy" and "hosting" vocabulary pulls a deployment request for a
non-Go stack. All ten positive queries, including the two `websitelaunch`
CLI phrasings, routed to `website-launch`.

## Timing

Each session took 30–110 s under a loaded machine (four subagents and one
other eval running in parallel); the sequential battery ran about 25 minutes.
