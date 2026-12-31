<!-- Template of a tier A report (the project imports the library): a sub-agent fills it for one library and one project, and the result lands at <project>/docs/review/libs/<slug>.md. The model never types a hash: bash scripts/libs.sh fresh <project> --stamp --report <project>/docs/review/libs/<slug>.md writes the six evidence keys, the lines marked SCRIPT. -->

---
contract: libs-report/v1
module: <exact Go module path, sub-module precise, with its major-version suffix>
slug: <module under the slug rule of the contract; equals the file name without .md>
tier: A
verdict: <USED, ADOPTED, UNDERUSED or NOT-ADOPTED>
score_leveraged: <integer>
score_applicable: <integer>
exports_total: <integer, table rows plus group names of the coverage ledger>
exports_used: <integer, its yes rows>
lib_tag: SCRIPT
lib_api_hash: SCRIPT
consumer_imports_hash: SCRIPT
consumer_files_hash: SCRIPT
consumer_head: SCRIPT
reviewed_at: SCRIPT
modules:
  - <consumer module path, spelled as in the module line of its go.mod>
issues:
  - <URL of an issue filed from the findings, one per line; write [] when there is none>
review_of: <path or URL of the deeper HTML report this file summarizes; omit the key when there is none>
supersedes: <40 lowercase hex characters of the commit that last changed the body this file replaces; omit the key when there is none>
status: <complete or partial>
---

Tier A report: <project> imports <lib>, so this file reviews how far the project leverages it. Verified <date> against <lib> <tag>; freshness: see `reviewed_at` in the header.

## Bottom line

<!-- Four lines, no more: the verdict word (USED or ADOPTED computed from the coverage table, never judged; UNDERUSED when a signal fires) with one sentence of why, the two counts, the action that matters most and the flip trigger. -->

- Verdict: <USED, ADOPTED, UNDERUSED or NOT-ADOPTED>, <one sentence saying why this word and not another>.
- Capabilities leveraged: <score_leveraged> of <score_applicable> applicable.
- Action that matters most: <item 1 of Ranked opportunities, in one sentence>.
- Flip trigger: <the condition that would change the verdict>.

## What the project imports

<!-- From the brief (its dossier and its triage lines) and the import search under How to verify this report: the consumer modules, the library packages, every import site as file:line, and the sub-modules of the library the project leaves out. -->

- Consumer modules (the `modules` list of the header): `<module path>`, <one per `go.mod` that requires the library>.
- Library packages imported: `<package path>`, <one per distinct import line>.
- Import sites: `<path>:<line>` (<package>), <one per line of the import search; no site left out>.
- Sub-modules of the library: used <none or the sub-module paths>; not used <the sub-module paths, each with one reason or the name of the report that covers it>.

## Usage today

<!-- How the project calls each imported package (raw, wrapped in an adapter, configured; options set, options left at default), then the three call sites that matter most, each with file:line. -->

- `<package>`: <entry point, adapter or wrapper around it, options set, options left at default>, first site `<path>:<line>`.

The three most important call sites:

1. `<path>:<line>`: <what the call does, the library symbols it touches, why it matters most>.
2. `<path>:<line>`: <same>.
3. `<path>:<line>`: <same>.

## Capability coverage

<!-- One line per exported top-level declaration of the imported packages, taken from the brief's dossier: a table row for every symbol the project uses (`yes`) or could use (`no`), a group line for every symbol that cannot apply; methods belong to their type's line. -->

| Symbol             | Kind | Used | Evidence or reason           |
| ------------------ | ---- | ---- | ---------------------------- |
| `<package>.<Name>` | func | yes  | `<path>:<line>`              |
| `<package>.<Name>` | type | no   | see Ranked opportunities <n> |

- n/a (2): <reason>: `<package>.<Name>`, `<package>.<Name>`

<!-- Counts: `exports_total` = the table rows plus the group names; `exports_used` = `score_leveraged` = the `yes` rows; `score_applicable` = the `yes` plus `no` rows; `bash scripts/libs.sh check` recomputes all four. -->

## Gaps

<!-- Each gap is hand-written code that a library capability would replace, or a call that misuses or deprecates the library: what and where (file:line), the symbol that replaces it, the size in lines and what improves. Every signal of the triage appears here. -->

- `<path>:<line>`: <what the project hand-writes, N lines>. `<package>.<Symbol>` replaces it: <the call, taken from the dossier>. <What improves, as a number: fewer lines, one error class gone, a test dropped>. Signal: <the triage pattern that fired, or none>.

## Version currency

<!-- The pinned version, the newest tag and the lag, then one row per newer version that adds something (one row with none in every cell when the project pins the newest tag); read CHANGELOG.md and TODO_LIST.md of the dossier down to the Unreleased section. -->

- Pinned `<version>` in `<go.mod>:<line>`; newest tag `<lib_tag>`; lag <N tags and M commits>, from `git -C <library checkout> describe --tags`.

| Version | Type                       | Notable change | Relevance to this project               |
| ------- | -------------------------- | -------------- | --------------------------------------- |
| `<tag>` | <feature, breaking or fix> | <what it adds> | <the opportunity it changes, or `none`> |

## Fleet argument

<!-- One or two sentences from the roll-up of bash scripts/libs.sh triage --all: how many projects import the library, what they leverage and miss, and what this project copies from the strongest user. -->

<N> of <M> projects import <lib> (roll-up of <date>): <what most of them leverage>, <what most of them miss>. <This project is ahead of, level with or behind the fleet because of ...>; the project to copy from is <project>, for <what>.

## Ranked opportunities

<!-- Numbered, most valuable first (impact times ease); every no row of the coverage table points at one item; each item names the change, the files, the estimated size and whether it needs a library improvement. -->

1. <The change, in one sentence>. Files: `<path>`, `<path>`. Size: <about N lines, N hours>. Library improvement needed: <no, or the item of Library improvements to request it waits for>.

## Library improvements to request

<!-- Each library gap met during the review: the issue URL once filed, or not filed plus a one-line proposal; cite the evidence in the proposal, follow the skills verify-before-filing and github-voice before filing, and list every filed URL under issues in the header. -->

- `<package>.<Symbol>`: <the gap in the library, one line>. Proposal: <one line>. Issue: <URL> or `not filed`.

## How to verify this report

<!-- The commands a reader re-runs from the project root, each with its expected result; replay them literally as written after the stamp, before the report is handed over. -->

```bash
# import sites of the library: expected <N> lines, the sites under What the project imports
rg -n -i -F -e '<module path>' --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' --glob 'go.mod'
# table rows (yes and no) plus names on the n/a group lines: expected <exports_total>
rg -c '^\| .* \| (func|type|const|var) +\| (yes|no) +\| ' docs/review/libs/<slug>.md
rg -o '^- n/a \([0-9]+\): .*' docs/review/libs/<slug>.md | rg -o '`[^`]+`' | wc -l
# its yes rows: expected <exports_used>
rg -c '\| yes +\| ' docs/review/libs/<slug>.md
# header keys and counts: expected exit 0
bash scripts/libs.sh check <project> --report docs/review/libs/<slug>.md
# freshness of the evidence: expected FRESH when nothing moved since the stamp
bash scripts/libs.sh fresh <project> --plan --report docs/review/libs/<slug>.md
```

## Re-review history

<!-- One row per review of this file, newest first; a re-review adds a row at the top and never rewrites an older one. The stamp writes reviewed_at into the header and leaves this table to the author. -->

| Date         | Commit   | Change                                        |
| ------------ | -------- | --------------------------------------------- |
| <YYYY-MM-DD> | <commit> | <first report, or what the re-review changed> |

## Rules for the writer

<!-- Read before filling, follow to the end, then delete this section; the filled report deletes every HTML comment. -->

- Every claim carries a `file:line`, a command or a number; a claim about a library capability cites the dossier (`go doc` output, `README.md`, `CHANGELOG.md`); a file of another repository is cited as `<repo>/<path>:line` (for example `cmdguard/root.go:120`), never as a bare file name.
- No paragraph above 5 lines; write a list or a table instead.
- The coverage table never skips a symbol: when the brief lacks one, declare `status: partial` and name the missing symbols under the table.
- Never delete a symbol: a symbol that cannot apply goes on a group line `- n/a (<count>): <reason>: names in backticks`, grouped by package and reason, the count in parentheses equal to the number of its names; an unexplained `n/a` inflates the score.
- `Used` in the table is `yes` or `no` only; a symbol marked `n/a` in a table row fails `check`.
- Cite a deeper HTML report through `review_of` instead of copying it.
- No em dashes in the report body (commas, periods, parentheses, colons).
- Gate order: finish the body, run `bash scripts/libs.sh fresh <project> --stamp --report <project>/docs/review/libs/<slug>.md`, then `bash scripts/libs.sh check <project> --report <project>/docs/review/libs/<slug>.md`; fix what each names and run both again.
- The filled report carries no template text: replace every `<...>` placeholder, delete every HTML comment, start the report with the `---` line of its header, add the first row of Re-review history.
