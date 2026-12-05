# Routing probe 2026-12-05 — independent grading (collision-zone battery, TODO T183)

21 collision-zone queries (T183 arm of the routing probe), each answered by one fresh
non-interactive `crush run` session naming first pick (line 1), reason (line 2), second
pick (line 3). Two arms ran on 2026-12-05, one session at a time: default `zai/glm-5.4`
(`default-model/`) and `zai/glm-5.3-flash` (`glm-5.3-flash/`), against identical
`queries.tsv` (verified byte-identical via diff). Verdict rule: the normalised first
non-empty line (lowercase; backticks/quotes/asterisks, leading list marker, trailing
period and trailing "skill" removed) must EQUAL the expected first pick fixed before the
run from Appendix A of `docs/status/2026-12-03_22-21_skill-consolidation-assessment.md`.
I read all 42 raw files and all 42 meta files myself and derived every verdict before
opening either `summary.psv`; the runner's summaries were used only for the
disagreement check in the last section.

## Results

| id | expect                     | glm-5.4 first              | glm-5.4 second       | glm-5.3-flash first        | glm-5.3-flash second | verdict                       |
| -- | -------------------------- | -------------------------- | -------------------- | -------------------------- | -------------------- | ----------------------------- |
| R1 | brutal-self-review         | brutal-self-review         | none                 | brutal-self-review         | none                 | ok                            |
| R2 | status-report              | status-report              | docs-health          | status-report              | none                 | ok                            |
| R3 | status-report              | status-report              | brutal-self-review   | status-report              | brutal-self-review   | ok                            |
| R4 | brutal-self-review         | brutal-self-review         | none                 | brutal-self-review         | docs-health          | ok                            |
| R5 | status-report              | status-report              | none                 | status-report              | next-queue           | ok                            |
| Q1 | deduplicate-code           | deduplicate-code           | code-quality-scan    | deduplicate-code           | code-quality-scan    | ok                            |
| Q2 | code-quality-scan          | code-quality-scan          | buildflow            | code-quality-scan          | full-code-review     | ok                            |
| Q3 | naming-review              | naming-review              | none                 | naming-review              | none                 | ok                            |
| A1 | architecture-review        | architecture-review        | none                 | architecture-review        | none                 | ok                            |
| A2 | architecture-deepening     | architecture-deepening     | none                 | architecture-deepening     | none                 | ok                            |
| A3 | architecture-visualization | architecture-visualization | none                 | architecture-visualization | none                 | ok                            |
| G1 | verify-before-filing       | jj-fork-pr-workflow        | verify-before-filing | jj-fork-pr-workflow        | verify-before-filing | MISS (glm-5.4, glm-5.3-flash) |
| G2 | verify-before-filing       | verify-before-filing       | github-voice         | verify-before-filing       | github-voice         | ok                            |
| G3 | verify-external-claims     | verify-external-claims     | none                 | verify-external-claims     | how-to-write-skills  | ok                            |
| H1 | go-error-modernization     | go-error-modernization     | none                 | go-error-modernization     | how-to-golang        | ok                            |
| H3 | bdd-testing                | bdd-testing                | how-to-golang        | bdd-testing                | how-to-golang        | ok                            |
| H4 | samber-do-best-practices   | samber-do-best-practices   | none                 | samber-do-best-practices   | library-deep-dive    | ok                            |
| H5 | stack-selection            | how-to-golang              | stack-selection      | stack-selection            | how-to-golang        | MISS (glm-5.4)                |
| D1 | docs-health                | docs-health                | status-report        | docs-health                | none                 | ok                            |
| D2 | docs-health                | docs-health                | status-report        | docs-health                | none                 | ok                            |
| N1 | data-model-review          | data-model-review          | none                 | data-model-review          | none                 | ok                            |

trigger-eval: PASS 19/21 correct (zai/glm-5.4, default-model arm)
trigger-eval: PASS 20/21 correct (zai/glm-5.3-flash arm)

## Misses and near-misses

All three misses are near-misses: in each, the expected skill is the model's SECOND pick
(line 3).

### G1 — query "open a PR upstream to charmbracelet fixing this bug" (expect `verify-before-filing`)

glm-5.4 (default-model), G1.raw.txt, three lines:

> jj-fork-pr-workflow
> It owns the VCS mechanics of contributing to a repo the user does not own: forking charmbracelet, opening the PR, and keeping it up to date.
> verify-before-filing

glm-5.3-flash, G1.raw.txt, three lines:

> jj-fork-pr-workflow
> It owns the upstream-contribution mechanics (fork, sync loop, PR flow) and explicitly triggers on "charmbracelet" contributions.
> verify-before-filing

Judgement: legitimate, not a wrong route — `jj-fork-pr-workflow`'s SKILL.md description
explicitly triggers on "open a PR" and literally on "charmbracelet", making it a genuine
co-owner of this query, while `verify-before-filing`'s description contains the verbatim
trigger "open a PR upstream", which is why it remains the defensible EXPECT (it gates
what gets claimed before the PR is drafted); this is a true collision zone, and both
models still named the expected skill second.

### H5 — query "review our Go stack decisions" (expect `stack-selection`)

glm-5.4 (default-model), H5.raw.txt, three lines:

> how-to-golang
> It is the decision guide for Go stack, library, and architecture policy, which is exactly what a review of Go stack decisions needs.
> stack-selection

Judgement: legitimate, not a wrong route — `how-to-golang`'s description explicitly
triggers on "go stack", "reviewing Go dependencies", and "any Go development question",
so it is a plausible owner; `stack-selection` (flash's correct first pick, glm-5.4's
second) is still the better fit because its description covers "re-aligning an existing
project whose dependencies accumulated ad-hoc" and emitting a STACK.md decision record,
i.e. auditing decisions rather than per-decision policy.

## Disagreements with the runner

None. For both arms, all 21 rows of my derived first pick, second pick, and verdict match
the corresponding `summary.psv` row exactly; totals match (glm-5.4: 19/21, two MISS rows
G1 and H5; glm-5.3-flash: 20/21, one MISS row G1).

## Notes

- No raw file is empty or whitespace-only; all 42 `meta.txt` files report `exit=0`
  (glm-5.4 durations 6–71 s, flash 23–59 s).
- Normalisation never had to change anything: every first line in both arms was already a
  bare, lowercase, unpunctuated skill id.
- Answer-shape anomaly: glm-5.4 D2 leaks a stray closing tag `</details>` as a fourth
  line after the three-line answer; the second-skill line itself is clean
  (`status-report`). glm-5.4 H3 has a harmless trailing blank fourth line.
- Contestable EXPECT: G1's fixed expectation (`verify-before-filing`) collides head-on
  with `jj-fork-pr-workflow`, whose description names "charmbracelet" and "open a PR"
  verbatim; the expect is defensible (verbatim "open a PR upstream" trigger + the
  gate-before-drafting purpose), but a runner could reasonably score jj's pick as
  acceptable. No expected owner looks plainly wrong given the skill descriptions read
  (`jj-fork-pr-workflow`, `verify-before-filing`, `how-to-golang`, `stack-selection`,
  SKILL.md lines 1–20 each).
