<!-- Template: tier C stub. Filled by: bash scripts/libs.sh stub. Placeholders in double braces. Filled length: at most 40 lines. -->
---
contract: libs-report/v1
module: "{{LIB_MODULE}}"
slug: "{{SLUG}}"
tier: C
lib_tag: "{{LIB_TAG}}"
reviewed_at: "{{REVIEWED_AT}}"
status: complete
# lib_tag and reviewed_at are header keys written by the script at stamp time; libs.sh check validates every key
# review_of: optional key, unset here, a stub summarizes no deeper report
# supersedes: optional key, unset here, a first stub replaces nothing
---

# {{LIB_NAME}}: not used here

## Why this project does not use it

Nothing in this project needs {{CONCERN}}, and nothing hand-writes it.

## Evidence

| Check            | Command               | Result             |
| ---------------- | --------------------- | ------------------ |
| Not imported     | `{{ABSENCE_COMMAND}}` | {{ABSENCE_RESULT}} |
| {{SIGNAL_LABEL}} | `{{SIGNAL_COMMAND}}`  | {{SIGNAL_RESULT}}  |

Both commands were re-run on {{REVIEWED_DATE}} by the script; a reader re-runs them from the project root.

## When this changes

{{FLIP_TRIGGER}}

The library becomes an adoption case when a signal fires; the stub is then replaced by a candidate report.

## If the need appears

Never when: {{NEVER_WHEN}}.
Covered by: {{COVERED_BY}}.

## Open issues

{{OPEN_ISSUES}}

<!-- supersedes: {{SUPERSEDES_COMMIT}} (the commit that last changed the report this stub replaces; empty when there was none) -->
