# Trigger-eval battery 2026-12-27 (library-deep-dive)

Twenty queries, one fresh `crush run --quiet -m zai/glm-5.3-flash` session each
(cwd `/home/lars/projects/SKILLS`; the installed skill list is visible; no tools
allowed; exactly three lines: first skill, why, second skill or none), run
sequentially. Verdict rule: a positive passes when line 1 names
`library-deep-dive` (backticks around the name still count); a negative passes
when line 1 names another skill. The queries live in
[./trigger-eval-2026-12-27/queries.tsv](./trigger-eval-2026-12-27/queries.tsv);
in the same folder `<id>.raw.txt` is the verbatim answer (line 1 the first
skill, line 3 the second) and `<id>.meta.txt` the exit code and seconds; every
session exited 0 in 15 to 217 s. After the description fix below, three
sessions were re-run; their answers are `<id>.rerun-desc2.raw.txt` and
`<id>.rerun-desc2.meta.txt` in the same folder.

## Results: 19/20 before the description fix, 20/20 after

| #   | expect            | query (abridged)                                                | routed to            | second                 | verdict                  |
| --- | ----------------- | --------------------------------------------------------------- | -------------------- | ---------------------- | ------------------------ |
| P1  | library-deep-dive | do we use/leverage go-atomic-write SUPERBLY, detailed report    | library-deep-dive    | none                   | pass                     |
| P2  | library-deep-dive | which of my own libraries should this project adopt?            | library-deep-dive    | stack-selection        | pass                     |
| P3  | library-deep-dive | is nextd using cmdguard to its full potential?                  | library-deep-dive    | cmdguard               | pass                     |
| P4  | library-deep-dive | deep dive into how go-cqrs-lite is used in business-networking. | go-cqrs-lite         | library-deep-dive      | FAIL, pass after the fix |
| P5  | library-deep-dive | which first-party libraries does pim-sync import, hand-rolled?  | library-deep-dive    | stack-selection        | pass                     |
| P6  | library-deep-dive | library utilization audit for invoices.                         | library-deep-dive    | code-quality-scan      | pass                     |
| P7  | library-deep-dive | sweep all my repos for underused LarsArtmann libraries.         | library-deep-dive    | none                   | pass                     |
| P8  | library-deep-dive | write stubs for the libraries this project does not use.        | library-deep-dive    | stack-selection        | pass                     |
| P9  | library-deep-dive | is docs/review/libs/go-sse.md up to date? which reports stale?  | library-deep-dive    | docs-health            | pass                     |
| P10 | library-deep-dive | audit how far this project leverages go-health.                 | library-deep-dive    | go-health              | pass                     |
| N1  | other             | new Go HTTP service: which of my own libraries to build on      | stack-selection      | how-to-golang          | pass                     |
| N2  | other             | bump go-cqrs-lite to v5 in all consumers.                       | go-ecosystem-upgrade | go-cqrs-lite           | pass                     |
| N3  | other             | lint my project and list every quality problem.                 | buildflow            | code-quality-scan      | pass                     |
| N4  | other             | which JSON library should I use in Go?                          | how-to-golang        | stack-selection        | pass                     |
| N5  | other             | split this Go project into modules.                             | go-modularize        | go-release             | pass                     |
| N6  | other             | release go-etag v0.8.0.                                         | go-release           | go-ecosystem-upgrade   | pass                     |
| N7  | other             | review the naming in this Go package; the names are vague.      | naming-review        | data-model-review      | pass                     |
| N8  | other             | review the architecture of this service.                        | architecture-review  | architecture-deepening | pass                     |
| N9  | other             | redesign this package's data model.                             | data-model-review    | naming-review          | pass                     |
| N10 | other             | harvest the latest status reports into TODO_LIST.               | docs-health          | pareto-planning        | pass                     |

Five positives echo the description nearly verbatim: P1 ("Do we use/leverage
`<lib>` SUPERBLY"), P2 ("which of my libraries should this project adopt", only
"own" added), P3 ("to its full potential"), P6 ("library utilization audit"),
and P7 (sweep plus "underused"). P5, P8, P9, and P10 are paraphrases. The one
failure, P4, opens with the verbatim trigger phrase "deep dive into" but its
object is how a named library is used in a named consumer project, and the
library's own skill claims exactly that, so `go-cqrs-lite` came first with
`library-deep-dive` second. The fix added one sentence to the description ("A
deep dive into how a project uses a named library (go-cqrs-lite, cmdguard,
...) is this skill, not the library's own skill.") and dropped four low-value
trigger phrases and the words "in any language" to stay under the
1024-character limit (1022). Three fresh sessions after the fix: P4 now names
`library-deep-dive` first, P3 still does, and N2 still names
`go-ecosystem-upgrade` first, so the new sentence does not pull the upgrade
query (59 s, 96 s, 54 s). N2's second choice moved from `go-cqrs-lite` to
`go-release`, which the verdict rule does not score.

## What this does and does not show

- **Author bias.** The queries were written by the session that wrote the
  description, and half the positives reuse its trigger phrases nearly
  verbatim; the other half paraphrase. A request phrased outside this
  vocabulary is the real test and was not run.
- **One model, one run each.** Every query got a single session on
  `zai/glm-5.3-flash`, so the battery says nothing about stability across
  models or repeat runs; the model also produced the scored three-line format
  itself.
- **Routing, not procedure.** No tools were allowed, so no skill was ever
  loaded: this measures first-name routing from the descriptions only. Whether
  the deep dive or sweep procedure itself works is measured by its self-test
  and the pilot, not here.
- **Two modes, one signal.** The skill pairs a single-library deep dive and a
  fleet sweep in one flow; the battery can only see that pairing as routing
  (P10 versus P7), not whether the two modes separate cleanly in execution.
