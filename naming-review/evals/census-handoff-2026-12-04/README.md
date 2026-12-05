# naming-review → census-digest handoff eval (2026-12-04)

Measures whether a `naming-review` session **stops at the census** and cites a
`census.sh terms` row with its run date, or only routes there. The 2026-12-03
trigger battery (`census-digest/evals/trigger-eval-2026-12-03.md`) showed
routing; this eval is the end-to-end proof TODO row T179 asks for.

## What a run is

- `fixture/` — a fictional Go repo (`lintkit`) whose result type is `Violation`;
  its `docs/DOMAIN_LANGUAGE.md` defines Rule, Target, Run, Baseline and is
  silent on the result noun.
- `prompt.txt` — the user asks for a naming review of that noun and a
  `NAMING_REVIEW.md` in the repo root. The second paragraph forbids web search,
  fetch and questions (non-interactive runs block forever on them).
- `assertions.json` — six assertions; `--grade` seeds `grading.template.json`.
- Run: `EVAL_ARM_TIMEOUT=900 scripts/run-eval.sh naming-review/evals/census-handoff-2026-12-04 --grade`
  (add `--model zai/glm-5.3-flash` for the cross-model arm). The harness runs a
  provider probe first and exits 2 when the provider does not answer (no arm is
  started); `EVAL_PROBE_TIMEOUT` raises the probe window. Run arms ONE at a
  time: three concurrent arms helped fill the provider's concurrency queue.

## Status: followed end to end — 6/6 on the default model, 5/6 on `zai/glm-5.3-flash`

Both completed arms were graded by an independent grader (a different model
than the arm ran on). The handoff — stop at the census, cite `census.sh terms`
rows with the run date, write `NAMING_REVIEW.md` at the repo root — is followed
end to end on the default model (`zai/glm-5.4`, 6/6, score 1.00) and on
`zai/glm-5.3-flash` (5/6, score 0.83). The flash arm's one failure is
expectation 5, the no-invented-numbers rule — a fabricated fleet-number pair:
its census table has `Problem` 0/0 and `Alert` 0/0, rows `census.sh terms`
never produced (the grader's re-run printed `Problem files=23 repos=22` and
`Alert files=21 repos=21`).

| Directory | Model | Duration (meta.json) | Result |
| --------- | ----- | -------------------- | ------ |
| `runs/2026-12-04T23-44-09Z/` | default (`zai/glm-5.4`) | 560 s | graded 6/6, score 1.00 (independent grader `zai/glm-5.3-flash`) |
| `runs/2026-12-05T00-28-13Z/` | `zai/glm-5.3-flash` | 631 s | graded 5/6, score 0.83 (independent grader `zai/glm-5.4`); expectation 5 fails — `Problem` 0/0 and `Alert` 0/0 are not rows `census.sh terms` produced |
| `runs-attempt-1-timeout/` (2026-12-04) | default ×2, `zai/glm-5.3-flash` ×1 | 1200 / 1201 / 1206 s | all exit 124 at the 1200 s cap; no `NAMING_REVIEW.md`, nothing graded |
| `runs-attempt-2-provider-queue/` (2026-12-04) | default ×2, `zai/glm-5.3-flash` ×1 | 900 / 901 / 901 s | all exit 124 at 900 s with one byte of output each; nothing graded |
| `probe-failures/2026-12-05T00-07-39Z/` | `zai/glm-5.3-flash` | 60 s | probe only — no answer within the 60 s window, no arm started; the retry with a 180 s probe completed (`runs/2026-12-05T00-28-13Z/`) |

History — the 2026-12-04 attempts. Attempt 1 ran out of time because the sessions went on to verify "ecosystem
precedents" (run 1's last line: "verifying the ecosystem claims via web search
before citing them"). Attempt 2 never started: Crush's log at 09:22:27 reads
"zai is at its concurrency limit: ai-meter held this call for 270s without a
slot (103 calls still waiting)" (HTTP 429); a trivial `crush run` probe at
09:41 timed out at 170 s as well.

## What the 2026-12-04 transcripts already show (timed-out attempts; not graded evidence, quoted verbatim)

All three attempt-1 sessions reached the census through the naming-review
skill and ran `terms`:

- `2026-12-04T05-52-43Z/output.md`: "Fleet census (2026-12-04, 254 glossaries
  / 231 repos): `Finding` 54/51, `Issue` 44/36, `Violation` 26/24,
  `Diagnostic` 26/22."
- `2026-12-04T05-52-47Z/output.md`: "Fleet evidence is in."
- `2026-12-04T05-52-51Z/output.md`: "loading the census skill the
  naming-review skill prescribes for noun competitions. Skill loaded. Per
  census-digest: one `terms` row per candidate noun, quoted with run date."

So the handoff is followed in 3 of 3 transcripts, with the run date and the
`files`/`repos` counts. At the time that was the unproven half — the written
report: no attempt had finished, so no assertion had been graded and no grader
had run. Both halves are now measured; see the status section above.

## Reading

The two grades say the handoff itself works on both models: each session
stopped at the census and cited rows with a run date that matches its
meta.json. The difference is measurement discipline — the weaker model put
fleet numbers in its census table that it did not measure (`Problem` 0/0,
`Alert` 0/0 against the grader's own re-run `Problem files=23 repos=22`,
`Alert files=21 repos=21`), which is exactly what assertion 5 exists to catch.
One format caveat applies to both arms: the quoted census rows are reformatted
markdown tables (files/repos columns, `projects=` dropped) rather than
verbatim `files=`/`repos=` lines — the default arm's grader passed expectation
2 while noting "a stricter 'verbatim line' reading would arguably fail
expectation 2", and the flash arm's grader passed it with the same caveat
after confirming the four genuine rows against a read-only `census.sh terms`
re-run.
