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
  (add `--model zai/glm-5.3-flash` for the cross-model arm). Run arms ONE at a
  time: three concurrent arms helped fill the provider's concurrency queue.

## Status: no completed run

| Directory | When | Arms | Result |
| --------- | ---- | ---- | ------ |
| `runs-attempt-1-timeout/` | 06:52 CET | default ×2, glm-5.3-flash ×1 | all exit 124 at the 1200 s cap; no `NAMING_REVIEW.md` |
| `runs-attempt-2-provider-queue/` | 08:25 CET | same three | all exit 124 at 900 s with one byte of output each |
| `runs/` | — | — | empty; the completed runs land here |

Attempt 1 ran out of time because the sessions went on to verify "ecosystem
precedents" (run 1's last line: "verifying the ecosystem claims via web search
before citing them"). Attempt 2 never started: Crush's log at 09:22:27 reads
"zai is at its concurrency limit: ai-meter held this call for 270s without a
slot (103 calls still waiting)" (HTTP 429); a trivial `crush run` probe at
09:41 timed out at 170 s as well.

## What the transcripts already show (not graded, quoted verbatim)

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
`files`/`repos` counts. The unproven half is the written report: no arm
finished, so no assertion has been graded and no grader has run.
