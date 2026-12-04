# Session Start — Mandatory Checklist

> Execute this checklist at the start of EVERY session in this repo, before
> any task work. Memory of "I know the rules" is not execution: on
> 2026-09-08 two mandatory steps were skipped and only luck made it moot
> (`docs/status/2026-09-08_20-39_*` d6). Run the steps top to bottom; each
> takes under a minute.

- [ ] **1. Scan `docs/feedback/new/`** (AGENTS.md §11). Non-empty? Read every
      file relevant to today's task — feedback is a lead, not a source, but
      skipping it repeats documented mistakes.
- [ ] **2. Open the newest `docs/status/` report** and read its TL;DR plus
      any standing context (open defects, unresolved questions) that touches
      today's task. Status reports are point-in-time — re-verify claims
      before acting on them.
- [ ] **3. Read `TODO_LIST.md`** — the verified-open work items. Pick from
      P0 down unless the user directs otherwise. Also grep `ROADMAP.md` for
      anything today's task touches (a pre-existing idea should be marked,
      not duplicated).
- [ ] **4. Read AGENTS.md §8** ("When Improving This Repo") and §9 ("What
      NOT to Do") before editing anything.
- [ ] **5. Run `scripts/check-skills.sh`** for the current structural state
      (skill count, thin skills, warnings). `--triggers` for the advisory
      trigger-density report and the island advisory if today's work touches
      descriptions or adds a skill;
      `--signal` for the advisory signal-density report (Principle 7) if
      today's work touches skill bodies — check 15 hard-fails pure
      throat-clearing either way.
      **Quote the exit status (`echo $?`), never just the output tail** —
      on 2026-09-09 the script exited 1 silently (zero-count grep aborts
      under pipefail) while a session read its output as green. A
      green-looking run with a non-zero exit is a FAIL.
      **The selftest is a separate leg — run `scripts/check-skills.sh
      --selftest` too.** On 2026-11-17 the plain check had been green while
      the selftest leg was red (an unconditional `cd` in a docs-health gate
      broke it): the gate was passing rules it could no longer evaluate.
      **Run the docs-gates battery too and quote its exit code:**
      `nix run github:Artmann-Technologies/docs-gates -- run .` — a red leg
      that predates the session must be named in the session's first report
      as pre-existing, not discovered at its end (2026-12-03: three legs
      were red and the first report did not mention them; T189).
- [ ] **6.** If today's work creates a new skill, follow the new-skill
      wiring checklist in `how-to-write-skills/SKILL.md` (README row + counts,
      FEATURES.md row — gated by `check-skills.sh` check 14 in BOTH
      inventories, CHANGELOG entry, two-way description disambiguation, AGENTS
      §5.5 graph entry, ROADMAP reconciliation, `link-skills-to-agents.sh`,
      structural + trigger checks). Ask the pairing question before shipping
      it: when the new skill sits next to an existing one, can the two
      frontmatter descriptions tell the same request apart? Prove it with two
      fresh-session probes in the trigger-eval format
      (`<skill>/evals/trigger-eval-<date>.md`; eight skills landed after the
      2026-09-14 assessment without one; T187). After editing ANY existing
      `SKILL.md`, re-check its FEATURES.md row in the same turn — nothing
      else cross-checks it.

Then start the task. A TODO row (or an old audit) is a claim, not a state:
`find <skill-dir> -type f` + `wc -l` before trusting its framing.

At session end, in this order:

- [ ] **E1. Gates, exit codes quoted.** `scripts/check-skills.sh` and
      `--selftest`, then `buildflow` (the external gate, AGENTS §5.11; its
      exit 69 may carry only the pinned findings listed there — anything
      else is new damage), then the docs-gates battery. Never write "green"
      past a red leg.
- [ ] **E2. Fix or row what the gates found.** A finding ends fixed, rowed
      in `TODO_LIST.md`, or recorded as a deliberate non-fix with its
      reason — never merely observed.
- [ ] **E3. Write the status report ONCE, when no work is left.** One file
      per multi-step session under `docs/status/` (run `date` before naming
      it). It is the last step, not a checkpoint: on 2026-12-03/04 a report
      was written at 23:11, work continued for two hours, and a second
      report had to supersede it.
- [ ] **E4. Close the loop on that report.** HARVEST its forward items into
      `TODO_LIST.md` and ANNOTATE its §f rows with their row ids
      (docs-health), then record both in the report's harvest ledger. Those
      steps edit the report; they are not new work. Anything else that turns
      up — a tool bug, a red gate — is folded into THIS report, never a
      second file.
- [ ] **E5. Leave the tree clean.** `git status` clean (the auto-commit
      daemon handles commits), `git worktree list` without stale entries,
      and — before trashing any scratch — commit as fixtures or explicitly
      disclaim every artifact the report cites as evidence (the 2026-09-08
      trashed-ground-truth incident).
