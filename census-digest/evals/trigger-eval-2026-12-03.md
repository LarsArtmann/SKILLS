# Trigger-eval battery — 2026-12-03 (census-digest integration)

Twelve queries, one fresh `crush run --quiet -m zai/glm-5.3-flash` session
each (cwd `/home/lars/projects/SKILLS`; the installed skill list is visible;
no tools allowed; exactly three lines: first skill, why, second skill). The
method of the 2026-11-17, 2026-11-23, and 2026-11-29 probes. Verdict rule:
positive queries must name `census-digest` first; negative queries must name
another skill first. Raw outputs live in
[./trigger-eval-2026-12-03/](./trigger-eval-2026-12-03/) (`<id>.raw.txt` is
the verbatim answer, `<id>.meta.txt` the exit code and seconds; every run
exited 0 in 88–111 s). Queries are also in
`trigger-eval-2026-12-03/queries.tsv`.

## Results: 12/12 correct

| #  | expect | query (abridged)                                                        | routed to     | second             | verdict |
| -- | ------ | ----------------------------------------------------------------------- | ------------- | ------------------ | ------- |
| P1 | census | which term do the other repos use for a soft-deleted record             | census-digest | none               | ✅      |
| P2 | census | is Finding the house noun, or should the type be called Issue           | census-digest | none               | ✅      |
| P3 | census | do any two repos ship identical DOMAIN_LANGUAGE.md files                | census-digest | none               | ✅      |
| P4 | census | which libraries supply the vocabulary most glossaries inherit           | census-digest | stack-selection    | ✅      |
| P5 | census | re-run the domain language census                                       | census-digest | none               | ✅      |
| P6 | census | how many repos have a DOMAIN_LANGUAGE.md, how many are stubs            | census-digest | none               | ✅      |
| P7 | census | audit my fleet's vocabulary: shared terms, contradicting glossaries     | census-digest | html-report-kit    | ✅      |
| N1 | other  | write a docs/DOMAIN_LANGUAGE.md for this repo                           | docs-health   | census-digest      | ✅      |
| N2 | other  | review the naming in this Go package                                    | naming-review | data-model-review  | ✅      |
| N3 | other  | new Go HTTP service: which of my own libraries to build on              | stack-selection | how-to-golang    | ✅      |
| N4 | other  | harvest the latest status reports into TODO_LIST                        | docs-health   | none               | ✅      |
| N5 | other  | redesign this package's data model with branded types                   | data-model-review | none            | ✅      |

The two boundary pairs resolved in both directions: the single-repo glossary
request (N1) went to `docs-health` with `census-digest` named second, and the
adoption-map request (P4) went to `census-digest` with `stack-selection`
named second — the split the two descriptions state.

## What this does and does not show

- **Author bias.** The queries were written by the session that wrote the
  description, and P2, P5, and P6 echo its phrases nearly verbatim; P1, P3,
  P4, and P7 are paraphrases. A query phrased outside this vocabulary is the
  real test and was not run.
- **One model, one run each, self-reported.** No skill was loaded (no tools),
  so this measures routing from the descriptions, not whether the loaded
  procedure works; the procedure is covered by `scripts/census.sh selftest`
  and [./remeasure-2026-12-03.txt](./remeasure-2026-12-03.txt).
- **Not a doctrine eval.** No decision gate changed; the
  [doctrine-eval protocol](../../docs/doctrine-eval-protocol.md) does not
  apply to a description that gained adjacent contexts.
