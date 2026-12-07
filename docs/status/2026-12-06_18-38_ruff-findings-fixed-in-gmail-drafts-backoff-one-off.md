# Status: ruff-check-fix is green again; the 5 findings in the gmail-drafts backoff one-off are fixed, its SKILL.md pointer tells the truth, and T211 waits on the owner

**Created:** 2026-12-06 18:38 CET (session 18:38 to 23:40, report written last, closing lines added after the closing runs; one wording fix in d8 at 2026-12-07 01:42 after a resume) · Crush agent session (glm-5.4) · backlog basis: the owner's paste of the failing `buildflow --fix -s ruff-check-fix` summary (5 findings) and `TODO_LIST.md` row T211
**Report type:** point-in-time snapshot (goes stale; bring current via docs-health → ANNOTATE). It continues `docs/status/2026-12-06_18-20_*`, whose section g, question 2, asks for the fate of the same file.
**Pinned commit:** `ca298b1`, HEAD at 01:35 on 2026-12-07, holding every edit of this session including the closing lines of this report; the last wording fixes in this report (d8, header, footer) wait for the next daemon bundle. This session made no git commit of its own; its edits ride twelve daemon bundles, `261870d` to `ca298b1` (AGENTS.md §5.12).

## Scope line

**Verified in this session (command → result, all run in this session):**

- `BUILDFLOW_NO_RESULT_CACHE=1 buildflow --fix -s ruff-check-fix -v` before the edit → exit 69; the `repair` step ran `ruff check --fix`, which failed with "wait for ruff: exit status 1" and "Found 5 errors."; the summary matched the owner's paste line for line.
- The same command after the edit → exit 0, `ruff> All checks passed!`. `ruff check gmail-drafts/scripts/gmail_drafts_backoff.py` → "All checks passed!" (ruff 0.17.3; the repo has no ruff config, so the tool's default rules apply).
- An offline harness (8 cases, fake `urlopen`, temp `DATA_DIR`, no network) run against the old and the new script: the new script gives its expected result in 8 of 8 cases, the old one differs in 3 (table in a2).
- `git ls-files -s gmail-drafts/scripts/gmail_drafts_backoff.py` → mode `100755`, was `100644`.
- Plain `buildflow` (binary 478945b, cache bypassed) on a fresh clone of `cc517e6` → exit 69 from 6 error findings: `file-size-check` (4, pinned in AGENTS.md §5.11) and `docs-gates` (2: `audit-all`, `cadence`); 222 steps succeeded, 0 failed; `ruff-check-fix`, `ruff-check` and `ruff-format` pass; the clone's tree is unchanged after the run. That clone predates the later doc edits; the closing run is the next bullet but one.
- `scripts/check-skills.sh` → 0 (one WARN: website-launch 860 lines, allowlisted); `--selftest` → 0 (9 of 9); `--signal` → 0 (gmail-drafts: filler 0, jargon 0); `scripts/check-agents-md.sh` → 0 (2 advisories); `scripts/check-skill-links.sh` → 0; `dprint check` on every edited file → 0.
- `docs-gates run .` at 18:56, before any living-doc edit → exit 1: 8 PASS, 2 FAIL (`audit-all` 20 open items; `cadence` 26 unarchived reports, oldest 20 days); `routing` 0 unrouted. Both red legs predate this session.
- `docs-gates freshness . --pre-flight` three times → SAFE (17, 3 and 7 candidate lines); `--land-parity` three times → OK; `--audit-all` before and after every batch → 20 unharvested items, identical list.
- `wc -c AGENTS.md` → 51,964 at 18:40, 51,916 at 23:00 (budget 52,000).
- `gh issue list -R LarsArtmann/BuildFlow --state all --search 'ruff in:title,body'` → no issue.
- Closing runs, 23:10 to 23:24, after the last edit: `scripts/check-skills.sh` → 0 (the same single WARN); `--selftest` → 0 (9 of 9); plain `buildflow` (binary 478945b, cache bypassed) on a fresh clone of `ab30f6e` with this report → exit 69 from the same 6 pinned error findings, 222 steps succeeded, 0 failed, `ruff-check-fix` passes, the clone's tree unchanged; `docs-gates run .` → exit 1: 8 PASS, 2 FAIL (`audit-all` 20 open items; `cadence` 27 unarchived reports), `freshness` PASS with 0 unharvested open section f items in this report, `routing` 27 reports scanned, 0 unrouted.
- The harness re-run at 23:32 against the committed file and a pre-fix copy taken from git (`git show 261870d^:...`, sha256 `9071c5f1...`, equal to the copy measured at 18:50) → 8 of 8, exit 0.

**NOT verified here:**

- No live run against Gmail. `sudo` is banned in agent shells, and the only real proof would stage a draft in a real mailbox. The behavior claims rest on the harness, not on the API.
- What Gmail sends in the `Retry-After` header. The untouched loop parses it as seconds; no 429 was provoked.
- The per-file split of the 26 `art-dupl` warnings (T236). The summary shows the first five, all in `docs-health/assets/annotate.go`; `--format finding` gives no file for any of them.
- That the repository is public. The word is T211's; the remote URL was read, GitHub was not.

## TL;DR

The step the owner pasted failed because its repair run, `ruff check --fix`, exited 1 on 5 findings in `gmail-drafts/scripts/gmail_drafts_backoff.py`. All 5 are fixed and the same command now exits 0. Three fixes change behavior for the better: a 403, a network error or an exhausted 429 no longer refreshes the token and rewrites the token file. `gmail-drafts/SKILL.md` called that file the general Retry-After backoff tool; it stages one hardcoded draft, and the two rows that said so now tell the truth. What remains is the owner's call (T211): delete the one-off, rewrite the public history too, or generalise it. Two things seen in the full run are rowed, not fixed: BuildFlow reports ruff findings without a file (T235), and `art-dupl` reports 26 warnings against the 6 pinned in AGENTS.md (T236).

## a) FULLY DONE

1. **The 5 `ruff-check-fix` findings in `gmail-drafts/scripts/gmail_drafts_backoff.py`** (text in `261870d`, mode in `7786dd7`):
   - EXE001: the file carried a shebang at mode 100644. It is now executable (100755), like its two sibling scripts.
   - SIM115, three times: the `json.load(open(...))` reads (twice in `refresh()`, once in `main()`) go through one helper, `read_json(path)` at line 118, which opens the file in a context manager.
   - BLE001: `except Exception` became `except (KeyError, urllib.error.HTTPError)` at line 160, and an HTTP error other than 401 is re-raised at line 161. `import urllib.error` (line 15) is now explicit.
   - Untouched: the docstring, the hardcoded draft, the `api()` loop, the token write at line 151.
2. **The behavior change is deliberate and measured.** Same 8 cases, old script against new (the harness, its output and the pre-fix copy are kept outside the repo at `~/.cache/skills-backoff-harness/`, expendable; this table is the evidence that stays):

| Case                         | Old script                                                                          | New script                                                 |
| ---------------------------- | ----------------------------------------------------------------------------------- | ---------------------------------------------------------- |
| A stored token accepted      | draft staged, no refresh                                                            | same                                                       |
| B stored token expired (401) | refresh, then staged                                                                | same                                                       |
| C no access token stored     | refresh, then staged                                                                | same                                                       |
| D 403 for every token        | refresh called and token file rewritten, then the 403 surfaces from the second call | the 403 surfaces at once; no refresh, token file untouched |
| E network error              | refresh called, then the error surfaces from inside `refresh()`                     | the error surfaces at the profile call; no refresh         |
| F other mailbox answers      | REFUSING exit                                                                       | same                                                       |
| G one 429, then 200          | one wait of 5 s, draft staged                                                       | same                                                       |
| H 429 on every attempt       | 12 profile attempts, 10 waits, token file rewritten                                 | 6 profile attempts, 5 waits, token file untouched          |

3. **`gmail-drafts/SKILL.md` no longer calls the one-off a general tool** (`38d3cb5`, `cc517e6`). Row 429 (line 160) said "For programmatic staging with automatic Retry-After backoff" use that file; it now says the file is a one-off with one hardcoded draft that rewrites the token file against the read-only-grant rule, and that only its `api()` 429 retry loop is worth copying. Row 5xx (line 163) said "use `scripts/gmail_drafts_backoff.py`"; it now says no bundled script retries a `5xx` or a connection error and points at the 429 row for the loop. The table kept its width (the new text is 229 and 112 characters where 229 was the budget of the widest row). The `FEATURES.md` row of the skill needed no change: it never mentioned the backoff script.
4. **Living-doc sync.**
   - `AGENTS.md` §5.11 (`cc517e6`): the "5 findings" clause is replaced by "ruff-clean since 2026-12-06, fate open in T211" (line 296), and the "Not yet triaged" sentence is gone from the findings-gate pin list (line 362). §5.12 gained one sentence: the daemon sweeps a mode-only change too (line 404).
   - `TODO_LIST.md`: T211 rewritten to its open half plus the two `bandit` B310 warnings (line 59); T232's byte and report counts corrected (line 79); T235 and T236 added (lines 82 and 83); 56 → 58 rows.
   - `CHANGELOG.md`: two bullets under a new `_2026-12-06: ruff findings fixed ..._` label (lines 18 to 39).
5. **buildflow skill, triage row "Step failed in summary"** (`e977edb`, `e10fd68`). The row said "Re-run `buildflow -s <tool> -v`; summary prints the exact re-run command per failure". That advice is what misled this session (item d1). The row now says to re-run the printed hint with `--fix` added when the failed phase is `repair`; the verification table carries the dated evidence (line 28). The `FEATURES.md` buildflow row records the change.

## b) PARTIALLY DONE

1. **T211, the backoff one-off.** Done: the lint half and the pointer half. Open: the owner's decision (section g, question 1). Status stays blocked. The file still holds a real recipient's name and address, and it still rewrites the token file.
2. **T232, AGENTS.md follow-ups.** Done by this session: the byte figures and the report count in the row. Open: §5.11 still names three red docs-gates legs where the battery shows two (`routing` passes since 2026-12-06), and §5.13 still quotes the 2026-11-22 annotate count.

## c) NOT STARTED (deliberately, with owners)

1. T211's decision: the owner's word.
2. T235 (repo: BuildFlow): structured ruff findings. Not filed upstream; the row says to search open and closed issues first, and this session's title-and-body search for "ruff" found none.
3. T236: the `art-dupl` count. BuildFlow issue 128 (open) says the `art-dupl` step has no baseline option; it was read in a listing, not in full.
4. T212, the commit ruling. This session again committed nothing by hand; twelve daemon bundles carry its work.

## d) TOTALLY FUCKED UP

1. **The first baseline read as green.** The hint a failed summary prints, `buildflow -s ruff-check-fix --format finding`, exited 0 with a check mark, a result-cache hit and `filesScanned: 0`, although the step the owner pasted fails. Only the `--fix` form reproduces it. Nearly reported "does not reproduce". The misleading advice is now corrected in the buildflow skill (item a5).
2. **`rm -rf` in a scratch-setup command.** The `rm-recursive-guard` hook blocked it; nothing was deleted; `mkdir -p` was enough. The house rule is `trash`.
3. **The harness needed three rounds** before it ran clean: instances were passed where factories were expected; the baseline copy, saved with a `.baseline` suffix, has no import loader for that suffix; a fake token scope containing "compose" tripped the script's own REFUSING guard (the guard works, the fake was wrong); the network-error fake raised before it counted the profile call.
4. **`echo "exit=$?"` after a pipeline** printed the exit of `tail`, not of `dprint check`. Re-run without the pipe.
5. **`set -e` swallowed the audit comparison** after the second TODO batch: `docs-gates freshness . --audit-all` exits 1 on the pre-existing findings and aborted the chain before its own echo. Re-run without `set -e`.
6. **One table row sat 24 padding spaces short** (SKILL.md row 5xx) until `dprint check` caught it; `dprint fmt` re-padded it.
7. **My own AGENTS.md edit made T232's byte figures stale** (36 bytes under the budget became 132, then 84 after the §5.12 sentence). Caught while drafting this report; the row now carries a dated measurement.
8. **Scratch files of this session vanished from `/tmp` mid-session** (the pre-fix copy and three logs; not investigated, other sessions write there too). The copy was recovered from git and sha-checked, then moved out of `/tmp` with the harness; the logs were not needed again.

## Self-review (brutal-self-review questions)

1. **Forgotten:** the `FEATURES.md` re-check after the second edited `SKILL.md` (buildflow) came late; the gate re-run after the last doc edits is in the scope line (closing runs). The two `bandit` warnings were nearly left as prose and are rowed into T211 instead.
2. **Stupid that we do anyway:** three pre-flighted living-doc batches in one session, each opened by an edit that surfaced after the previous batch landed; TODO rows that carry counts (T232) that every later edit moves.
3. **Could have done better:** measure the table's column widths before writing candidate rows (the first scratch run re-padded 56 rows and was redone); read the summary's findings section before quoting the pinned set.
4. **Can still improve:** T235 and T236; one helper that pre-flights, lands and verifies a living-doc line in one call.
5. **Lied:** no factual lie found. Two overclaims were caught before they landed: "executable again" (the file never was executable in git) and "no bundled script retries" (the one-off does retry a 429).
6. **Less stupid:** the harness is kept, outside the repo, for the next Python change here; a file slated for deletion gets no committed test.
7. **Ghost systems:** none created. The harness lives in an expendable cache dir and is named here, not promised.
8. **Scope creep:** three items beyond the lint fix, each named so the owner can veto: the SKILL.md pointer (a clause of T211 itself), the buildflow triage row (misleading advice met on the way), T236 (a count growth that AGENTS.md §5.11 itself calls new damage).
9. **Removed something useful:** the provenance "preserved 2026-11-12 from the Xcellent-reply session" left SKILL.md row 429. Git history and T211 keep it.
10. **Split brains:** AGENTS.md §5.11 says three red docs-gates legs, the battery shows two (T232); T157's row quotes the 2026-12-05 counts (known, rowed). Neither is mine.
11. **Tests:** the harness is the test for the changed logic, run against both scripts; the gate battery ran before and after. No test was added to the repo: the file's fate is open, and the repo converted its Python away on 2026-10-11.
12. **Inherited claims:** T211's row text was re-read against the file (hardcoded recipient, subject and body: true; it rewrites the token file: true, at line 151). The old pointer said the one-off "reads the token itself" and stayed silent on the write.

## e) WHAT WE SHOULD IMPROVE

1. **Structured ruff findings in BuildFlow (T235).** 5 real errors came back as 47 detect findings and 30 `--format finding` rows with `file: "."`, `line: 0`, severity `warning` and one shared id. The hook exists (`checkOutputParser`, `tools/providers/formatter_provider.go:180` in BuildFlow `6287ca2`).
2. **The summary's re-run hint for a failed `repair` step** prints a detect-only command that exits 0. The render code was not located in this session; fold it into T235 when that is filed.
3. **`art-dupl` baseline (T236).** 26 warnings against the pinned 6; BuildFlow issue 128 is the upstream half.
4. **One helper for living-doc additions** (pre-flight, landing, parity, audit comparison), as the previous report already proposed.

## f) Up to 5 things to get done next

Every row is routed to a living row of `TODO_LIST.md`; T235 and T236 were created for this report.

| # | Task                                                                                                                                                                                           | Impact | Effort | Category |
| - | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ | ------ | -------- |
| 1 | T211: decide the fate of `scripts/gmail_drafts_backoff.py`, delete it from HEAD, rewrite the public history too, or generalise it (then clear its 2 `bandit` B310 warnings as well) **→ T211** | High   | S      | Decision |
| 2 | T235: give `ruff-check-fix` findings a rule, a file and a line (repo: BuildFlow) **→ T235**                                                                                                    | Low    | M      | Tooling  |
| 3 | T236: `art-dupl` reports 26 warnings against the pinned 6: split live from frozen, then exclude or re-pin **→ T236**                                                                           | Low    | S      | Hygiene  |

## g) Questions only the owner can answer

1. **The backoff one-off (T211):** delete it from HEAD only, rewrite the history of the public repository too, or generalise it? Recommendation: delete from HEAD and leave the history alone. Nothing in the repo depends on the file any more, the lint debt that kept it visible is paid, and a history rewrite is irreversible for every clone. If a script must one day wait out a 429 by itself, that loop belongs in `gmail_drafts.sh`, the tested path, not in a second implementation. Generalising the Python file was considered and set aside: it would duplicate `gmail_drafts.sh` in a language the repo left on 2026-10-11.
2. **Commit ruling (T212), still open:** this session committed nothing by hand and rode twelve daemon bundles, so its work again sits in unnamed commits.

---

_Point-in-time snapshot written 2026-12-06 23:10, closing runs and lines added by 23:40, item d8 reworded 2026-12-07 01:42. The agent now WAITS for instructions. Harvest ledger: the (f) rows above route to rows T211, T235 and T236 of `TODO_LIST.md`; T211 was rewritten and T235 and T236 were created for this report, each batch with a SAFE freshness pre-flight and a byte-exact landing check; no row of this report is unrouted._
