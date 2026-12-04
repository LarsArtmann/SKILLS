Review written to `NAMING_REVIEW.md`; nothing was renamed.

- **Noun settled: `Finding` / `Findings`.** `Violation` asserts a broken rule for every result, and the repo's own comments say "problems" and "results". `Diagnostic` was rejected because it names the editor-protocol representation, and `Issue` because the fleet mostly uses it for tracker items.
- **Fleet census** (2026-12-05, 232 repos, string match on glossaries): `Finding` 51 repos, `Violation` 24, `Diagnostic` 22, `Issue` 37. `Violation` is the minority usage but is concentrated in linters, so the decision rests on fit with the census as support.
- **Eleven findings in total**, mostly low severity: `CountViolations` stuttering with its receiver, the `Rule`/`Target` string fields named after types, single-letter loop variables, and the result term missing from `docs/DOMAIN_LANGUAGE.md`.
- **Eight open points** are listed at the end of the review. The ones that need your call are whether any other project already imports this as `Violation` (the rename would break it), and whether sibling linters that use `Violation` must share this vocabulary.

The file includes a proposed rename map. Ecosystem precedent was not checked, since this run was non-interactive.
