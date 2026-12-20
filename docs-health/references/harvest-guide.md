# HARVEST Guide — Anti-Patterns and Edge Cases

> Companion to the HARVEST section in [../SKILL.md](../SKILL.md). The body
> covers the 6-step procedure and the essential rules. Load this ONLY for the
> anti-pattern catalog, the "Top N override" edge case, and the timing rules
> in full detail.

## When to run HARVEST (full detail)

_This is the **single source of truth** for the "run HARVEST after a status
report" rule. Other skills (`status-report`) link here rather than restating._

- **After every `status-report` session.** The report's "next tasks"
  section is a TODO_LIST input, not its final resting place. **If you just
  wrote a status report and TODO_LIST was not updated, run HARVEST now** —
  otherwise the items rot in a timestamped file that no later session reads.
- **As a step in AUDIT.** A full docs-health run that skips HARVEST will
  declare TODO_LIST "fresh" while dozens of planned items rot in the most
  recent snapshot.
- **On explicit request:** "harvest the latest status report", "pull the
  next tasks into TODO_LIST", "extract open items from recent reports".

## Harvest ledger (pass artifact)

Every multi-report harvest produces a **ledger table** appended to the pass
report (or the docs-health section of the session report): one row per
harvested item, recording its disposition. The ledger is what makes a harvest
auditable instead of vibes — a later session can see why an item DIDN'T land
without re-reading the source report.

Shape:

| Source (report §item)                 | Disposition            | Destination / reason                           |
| ------------------------------------- | ---------------------- | ---------------------------------------------- |
| 12-26 §f11 catalog tag wave           | existing row           | Data-mesh tail, row 1 (source citation merged) |
| 12-26 §f23 goal-shaped-app activation | existing row (blocked) | Data-mesh tail, row 3                          |
| 12-26 §e9 rename X to Y               | declined               | naming churn without consumer ask              |

Rules:

- Disposition is one of: `new row`, `existing row`, `merged`, `declined`
  (with reason), `done in code` (verified — cite the commit/CHANGELOG line).
- "Declined" rows need a reason a future session can re-evaluate against.
- The ledger lives in the pass report (a timestamped artifact), NOT in
  TODO_LIST — it records the pass, it is not a backlog.
- Pending OWNER decisions harvested from a report are MINTED, not hand-rowed:
  in the CV repo, `bash scripts/mint-owner-row.sh` (with its self-test)
  scaffolds one decision onto all three homes — the owner sheet's dated family
  section, the TODO row, and the queue's decision index — with idempotence
  against twins. Hand-minting drifts the three homes; use the scaffolder and
  extend its rows instead of writing fresh ones.
- **Re-check each item's premise before rowing it, and stamp the check:**
  a report item is a claim about a world that has since moved. Verify the
  premise still holds (grep the code, read the current TODO/ROADMAP rows it
  touches) BEFORE creating or merging a row, then append
  `premise re-checked <date>` to the ledger row's reason. Un-stamped rows
  are unverified claims; a later HARVEST must re-check them rather than
  trust the row. This prevents the documented drift where a harvested row
  outlives the condition that motivated it.
- **In repos that run docs-gates, pre-flight the bytes that will land.**
  `docs-gates freshness . --pre-flight` judges candidate lines against the
  pre-edit tree and `--land-parity` then compares the landed bytes with the
  stamped batch. A formatter in between breaks parity without changing a
  word: `dprint fmt TODO_LIST.md` re-pads every table cell, so nine rows
  harvested on 2026-12-03 reported DRIFT and the stamp had to be cleared
  (`--clear-stamp`). Either land the rows unformatted and format them with a
  later batch, or format a scratch copy first and pre-flight that text.
  Procedure consequences (the matcher constants behind them live in
  [the battery](../SKILL.md#the-battery) section of the SKILL.md body):
  - The pre-flight judges token FREQUENCY, not meaning: a token that
    appears on enough living lines goes generic and drops out, so an old
    item whose only distinctive tokens go generic flips to DRIFT — reword
    the candidate, never the old item (2026-12-04: the tokens `class`,
    `file` and `fold` inside "scaffold" in a candidate row flipped a
    historical item to DRIFT; rewording the candidate fixed it).
  - Every harvested §f item needs at least one token unique to it — a row
    ID minted at harvest time is the reliable one.
  - Tokens must share one physical line: a wrapped table row is one line
    only because dprint keeps it on one line.
  - Read the `binds:` line of the pre-flight output, not only its SAFE
    line. SAFE means no old item flips to DRIFT; `binds:` says whether the
    candidate harvests an open item. A line written for one purpose can
    harvest an unrelated one by accident (2026-12-20: "documentation" beside
    `AGENTS.md` on one line harvested "add verify before trash to AGENTS
    §5.10", which is still open; a grep that kept only the SAFE line of the
    output missed it). Reword the candidate when an item binds that the row
    was not meant to harvest.
  - A HARVEST verdict can still be a coincidence: the quorum matches raw
    substrings and hyphen/space-stripped keys, so `repo` matched "reports"
    and `re-add` matched "before adding" in one TODO row, which hid an open
    item from `--audit-all` (2026-12-20, T239). When a row rewrite makes
    `--audit-all` count go UP, run `--explain-item` on the new item before
    calling it new damage.
  - Questions are not tasks: they go to section g of the report and to
    ROADMAP "Open questions", never to TODO_LIST.
  - `docs-gates freshness . --pre-flight --replace="OLD LINE"` was rejected
    for a row ID and for a line substring in two tests on 2026-12-03 —
    pass the full old line.

## Anti-patterns (not already stated in the body)

The body covers: drop resolved items, questions aren't tasks, verify against
code, don't rewrite the source. These are the additional failure modes:

- **Dumping all 50 items verbatim into TODO_LIST.** Most "Top 50" lists are
  brainstorms, not commitments. Route, dedupe, and verify before inserting,
  or TODO_LIST becomes a dumping ground that nobody acts on.
- **When the user overrides the "Top N" count** (e.g. asks for 50 instead of
  25). Expect a brainstorm, not a commitment list. The user's instruction
  wins, but apply extra routing rigor: most of the extra items belong in
  ROADMAP, not TODO_LIST.
- **Treating the report as code.** A report saying "we should do X" is
  intent, not evidence that X is undone. A later session may have already
  shipped X. Verify against code.
- **Re-harvesting items already marked resolved.** `done at` /
  `Won't implement` / `NOT-DO` markers mean an item is closed; pulling it
  back into TODO_LIST re-opens settled work. Respect the markers.
- **Skipping HARVEST because "ANNOTATE handles status reports."** It does
  not — different direction. ANNOTATE resolves items backward (marks what
  shipped); HARVEST pulls items forward (what's now on the backlog). Both
  are needed; neither replaces the other.
- **Reading every historical report.** The 100th-oldest report's "next
  tasks" are either done, obsolete, or already captured. Recent reports
  carry the signal; old ones carry noise. Default to the most recent 1–3.
- **Descending into `archived/`.** Archived reports are terminal state: every
  item carries a resolution marker, so they contain zero forward-looking
  work. Opening them burns context and tempts re-harvesting closed items
  (which the "respect the markers" rule above already bans). Do not read
  them without a concrete need — the user names the file, a provenance
  question needs the original wording, or a completeness gate flagged it
  (see "The documentation model" in the SKILL.md body for the canonical rule).
