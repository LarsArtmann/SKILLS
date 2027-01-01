# Issue-queue session: all 11 open issues executed and verified (7 closed, #9 open on operator probe)

> Session of 2026-12-31 → 2027-01-01 (Crush, GLM-5.3-flash). Owner directive:
> break the 11 open GitHub issues into actionable steps, execute + verify one
> at a time, repeat until done. Baseline gates recorded before any edit
> (check-skills 0, selftest 0, docs-gates run exit 1 with the pinned
> audit-all + cadence legs, annotate/routing/vocabulary PASS).

## What this session did

All 11 open issues in LarsArtmann/SKILLS were executed. Seven are CLOSED with
evidence comments (#3, #4, #5, #6, #7, #10, #14, plus #12 and #13 closed
in-flight), #8 is CLOSED with a decision record, #9 stays OPEN deliberately
with a repo-side-done comment — its remaining work is two owner-only steps.
Nine hand commits landed on master (UNPUSHED — never push):

| Commit    | Issue(s) | What                                                                                                                                |
| --------- | -------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| `e011f3d` | #13, #12 | annotate.go prose strikes wrap multi-line items as one span; bullet runs key by ordinal; `N@<text>` form                            |
| `c958eb6` | #14      | go-release CHANGELOG placeholder gains Added/Changed/Fixed                                                                          |
| `c9f5ab7` | #5       | nix-review assertion-ownership bullet + best-practices section                                                                      |
| `a31a569` | #6, #9   | transport diagnostics (curl line + endpoint body), 429 Retry-After in LOCAL time, `--probe` both scripts, offline fake-curl harness |
| `ca8f3b9` | #7       | attachments as multipart/mixed + whole-spec pre-flight (size guard, refusals before first create) + readback                        |
| `519f17f` | #10      | `reply.sh` one-step threaded reply + `reply_spec.go` (24 fixture checks)                                                            |
| `108defc` | #8       | plan-as-data decision record (docs/planning/), ten answers, doctrine gated on the eval protocol                                     |

Plus one AGENTS.md line update (file-size pin 4→5, no net growth) and this
report. Every auto-daemon batch was squashed into the hand commit for its
scope (per AGENTS §7).

## Per-issue outcomes

- **#13 + #12** (annotate.go multi-line prose + bullets): `proseRun` rewritten;
  new helpers; self-test pins wrapped spans, bullets, restarts and guards;
  external docs-gates probe CLEAN. Closed.
- **#3 + #4**: already fixed by PR #11; both issue repros re-run live and
  green. Closed with that evidence.
- **#14**: both directions verified with `docs-gates purge --apply` on
  scratch repos (new placeholder passes, old refuses with the exact FATAL).
  Closed.
- **#5**: checklist bullet + 6-rule section; the fresh-session probe (the
  issue's webphone question) answered with the doc's own framing — rule of
  thumb wording and the rule-4 typed-option exception. Closed.
- **#6**: transport failure dies fast with curl's own line; token endpoint
  labeled; export refresh site captures curlrc (`cmd || rc=$?` — `$?` after
  `if !` is the negated status, found live) and surfaces the endpoint body.
  Closed.
- **#9**: `--probe` (one refresh + one profile GET, verdict line, nothing
  written) in both scripts; `--list` demoted from "free" (3+ calls); dated
  grant-state terrain row; "Blocked API path" fallback section. SKILL.md
  probe = procedure step 2 and the export's first call. **OPEN** on operator
  steps: live probe on both accounts; fallback form decided (jq lift +
  wl-copy, no new code).
- **#7**: multipart/mixed attachments; pass A validates the WHOLE spec
  (unreadable path with /tmp hint, /home/lars paths, non-ASCII filename,
  missing path, non-array field, 25 MB size guard on the raw RFC 2822
  message) BEFORE the first create; readback prints the stored message's
  attachment facts. Three implementation traps found and pinned: bash 5.3's
  `=~` matches "ł" against `^[A-Za-z]+$` (filenames validated with `tr`
  instead), `-s` on a process-substitution /dev/fd/N is always false
  (st_size=0 — the test fixture must use real temp files), and the
  messages.get canned response must wrap the b64url in JSON. Printed marker
  aligned to the documented contract (`[OK]`). Closed.
- **#10**: `reply_spec.go` (stdlib-only Go — the 2026-10-11 Python conversion
  doctrine answers the issue's language question) + `reply.sh` (one owner-run
  command: probe → export → rewrite → stage). Exits 3/4 with "Nothing was
  staged." and an untouched spec, before any create — the wrong-mailbox check
  is mechanical. 24 self-test checks pin the issue's ten scenarios offline.
  Closed; operator step: one live run, then `--delete` the draft.
- **#8**: `docs/planning/2027-01-01_10-00_plan-as-data-exploration-decision-record.md`
  — ten decisions for the record, NOT doctrine; `~/projects/AI-Speed-Test`
  verified locally (the eval fixture exists); the doctrine-eval protocol's
  four bars quoted; the caps in pareto-planning/SKILL.md do not move until an
  eval passes. Closed as the exploration the issue asked for.

## Gates (quoted exit codes, end of session)

| Gate                                                              | Exit                                                                                                                                                             |
| ----------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `scripts/check-skills.sh`                                         | 0                                                                                                                                                                |
| `scripts/check-skills.sh --selftest`                              | 0                                                                                                                                                                |
| `scripts/check-shell.sh gmail-drafts` (shellcheck, full severity) | 0                                                                                                                                                                |
| `shfmt -d gmail-drafts/scripts/*.sh`                              | 0                                                                                                                                                                |
| `gofmt -l` (reply_spec.go)                                        | clean (0 files)                                                                                                                                                  |
| `go vet` (reply_spec.go, annotate.go)                             | 0                                                                                                                                                                |
| `gmail_drafts.sh --self-test`                                     | 0                                                                                                                                                                |
| `gmail_eml_export.sh --self-test`                                 | 0                                                                                                                                                                |
| `reply_spec.go self-test` (24 checks)                             | 0                                                                                                                                                                |
| `annotate.go self-test`                                           | 0                                                                                                                                                                |
| `buildflow`                                                       | 69 — pinned findings only: 5 `file-size-check` (the four recorded single-file Go assets + the new reply_spec.go, same deliberate §1 class) + 2 `docs-gates` legs |
| `docs-gates run .`                                                | 1 — pinned legs only: `audit-all`, `cadence` (annotate PASS, ratchet intact; routing/vocabulary/stub/citations/stamps/agents PASS)                               |

docs-gates cadence detail: 30 unarchived reports (threshold 15), oldest 46
days — the standing T157 archive debt, unchanged by this session.

## Remaining operator steps (human)

1. **#9**: live `--probe` on both accounts (`sudo -u inboxclean
   /tmp/gmail_drafts.sh --account work --probe`, then `--account main`);
   confirm or amend the dated terrain row.
2. **#10**: one live `reply.sh` run on a real thread, then `--delete` the
   draft; the `main` address stays out of this public repo (recorded).
3. **T157**: the archive campaign (30 unarchived reports) — unchanged debt.

## Next tasks (f) — harvested into TODO_LIST.md

- f1. Run the doctrine-eval protocol's four bars on the pareto-planning cap
  change using the AI-Speed-Test plan directory as fixture (issue #8's
  record defines the probes; no skill edit before it passes). 180m **→ TODO_LIST.md T254 (harvested 2027-01-01).**
- f2. Build the plan-data validator's source-counting rule (question 5 of
  #8): the tool counts each source itself and refuses a plan that covers
  less — candidate home: docs-gates (judge-only). 120m **→ TODO_LIST.md T255 (harvested 2027-01-01).**
- f3. Give the plan schema its `schema_version: 1` field and a refusing
  renderer (question 3 of #8) when plan-as-data is adopted for a second
  repo. 90m **→ TODO_LIST.md T256 (harvested 2027-01-01).**
- f4. Extend `gmail_drafts.sh --probe` output with the draft-count line the
  old `--list` gave (idempotency state at one call, not 3+) — needs a
  second GET (drafts.list is one call); decide whether the extra call is
  worth restoring the skip-preview. 60m **→ TODO_LIST.md T257 (harvested 2027-01-01).**
- f5. Live-verify the multipart attachment path on a real staging run (the
  fixtures prove the builder; Gmail's parser is the remaining unknown) and
  record the `[OK]` + `attachments:` readback here. 30m **→ TODO_LIST.md T258 (harvested 2027-01-01).**
