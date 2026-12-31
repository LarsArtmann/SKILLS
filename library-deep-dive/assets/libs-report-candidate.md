<!-- Template: tier B adoption case. Filled by: a sub-agent, then bash scripts/libs.sh fresh <project> --stamp --report <project>/docs/review/libs/<slug>.md, then bash scripts/libs.sh check <project> --report <project>/docs/review/libs/<slug>.md. Placeholders in angle brackets. Filled length: at most 70 lines. -->
<!-- The keys marked SCRIPT are written by the script, never typed: bash scripts/libs.sh fresh <project> --stamp --report <project>/docs/review/libs/<slug>.md fills lib_tag and reviewed_at; a tier B header carries no other script keys. -->

---
contract: libs-report/v1
module: <exact Go module path, sub-module precise, with its major-version suffix>
slug: <module under the slug rule of the report contract; equals the file name without .md>
tier: B
verdict: <CANDIDATE, NOT-ADOPTED or NOT-APPLICABLE>
score_leveraged: 0
score_applicable: <integer, the capability rows that would apply to this project>
lib_tag: SCRIPT
reviewed_at: SCRIPT
issues:
  - <URL of an issue filed from the findings, one per line; write [] when there is none>
# review_of: <path or URL of the deeper HTML report this file summarizes; commented out, tier B cites one only when it exists>
# supersedes: <40 lowercase hex characters, the commit that last changed the body this report replaces; commented out, a first sweep replaces no body>
status: <complete or partial>
---

Verified <date> against <library> <tag>: the project does not import it; this report decides whether it should.

## Bottom line

<!-- Three lines: the verdict word with one sentence of why, the capability count, the one next step. -->

- Verdict: <CANDIDATE, NOT-ADOPTED or NOT-APPLICABLE>; <one sentence saying why this word and not another>.
- Capabilities: 0 of <score_applicable> applicable rows are leveraged; the project hand-writes them (see The signal).
- Next step: <the single action this report calls for>.

## The signal

<!-- Two to five rows from the triage output; re-open every file and re-read the lines before writing the row, never copy from memory. -->

| Evidence                                     | file:line       | What the project hand-writes           |
| -------------------------------------------- | --------------- | -------------------------------------- |
| <the match the signal pattern finds, quoted> | `<path>:<line>` | <the capability this line hand-writes> |
| <the second hit, quoted>                     | `<path>:<line>` | <same>                                 |
| <the third hit, quoted>                      | `<path>:<line>` | <same>                                 |

## What the library would replace

<!-- The concern of the adopt-when row, then three to six exported capabilities that map to the evidence above, each named exactly as go doc prints it. -->

Concern: <the concern, in the words of the adopt-when table>.

- <symbol exactly as go doc prints it>: <which signal row it replaces, and what the project gains>.
- <symbol>: <same>.
- <symbol>: <same>.

## Adopt when, never when

<!-- Copy the Adopt when and Never when cells of the adopt-when row for this library, then state which condition holds here, with evidence; name the covering module when the Covered by cell applies. -->

Adopt when: <cell text>. Here: <which condition holds, with file:line or a count>.

Never when: <cell text>. Here: <which condition holds, with evidence>.

Covered by: <the module that already covers the concern, or "none first-party">; <one line on why that does or does not spare this project>.

## Cost of adoption

<!-- What taking the library costs: the modules to add, the code to change with file:line, an estimate in hours, the one risk. -->

- Modules to add: <the require lines, one per consumer go.mod>.
- Code to change: `<path>:<line>` (<what changes there>); `<path>:<line>` (<same>).
- Estimated size: <n> hours (<what the estimate covers: port, tests, review>).
- Risk: <the one risk that could undo the adoption, with its mitigation>.

## Decision and flip trigger

<!-- One of: adopt now, adopt later, do not adopt; then the condition that changes it. -->

Decision: <adopt now, adopt later or do not adopt>; <one sentence of why>.

Flip trigger: <the condition that changes the decision, concrete enough to test>.

## Library improvements to request

<!-- Follow the skills verify-before-filing and github-voice: file only a verified gap, in the maintainer's voice; one line per proposal with its issue URL or `not filed`. -->

- <one-line proposal, worded as in the issue>: <issue URL or `not filed`>.

## How to verify this report

<!-- Re-run from the project checkout; each expected result is what a correct tier B report shows. -->

```
rg -l -e '<signal pattern of the adopt-when row>' <project> --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go'  # expect: the files cited in The signal, exit 0
rg -l -F -e '<module path>' <project> --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go'  # expect: no output, exit 1; one hit means tier A, not B
bash scripts/libs.sh check <project> --report docs/review/libs/<slug>.md  # expect: exit 0
bash scripts/libs.sh fresh <project> --plan --report docs/review/libs/<slug>.md  # expect: FRESH; a tier B report is compared on lib_tag only
```

## Re-review history

<!-- One row per review of this file, newest first; a re-review adds a row at the top and never rewrites an older one. The stamp writes reviewed_at into the header and leaves this table to the author. -->

| Date   | Commit         | Change                                |
| ------ | -------------- | ------------------------------------- |
| <date> | <short commit> | <what changed since the previous row> |

## Rules for the writer

- Every claim carries a file:line, a command or a number; a file of another repository is cited as `<repo>/<path>:line`, never as a bare file name.
- Re-read every signal row in its file before writing it; never copy it from memory.
- NOT-ADOPTED and NOT-APPLICABLE still need the reason and the flip trigger.
- Cite a deeper HTML report through review_of instead of copying it here.
- No em dashes in the report body.
- The filled report is at most 70 lines and starts with the `---` line of its header.
