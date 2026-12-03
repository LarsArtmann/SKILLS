---
name: census-digest
description: >
  Use when the user wants a fleet-wide view of domain language — reading every
  repo's docs/DOMAIN_LANGUAGE.md under ~/projects and distilling commonalities,
  duplicate glossaries, stub debt, anti-language sections, or adoption maps —
  or needs fleet evidence for one name ("which term do the other repos use",
  "is Finding the house noun or should this be Issue"). Triggers on "census",
  "domain language census", "glossary survey", "how many repos have
  DOMAIN_LANGUAGE", "re-run the census", "fleet vocabulary audit", "shared
  vocabulary", "adoption map", or when building term-frequency or
  duplicate-glossary evidence across the fleet. Owns the reader digest prompt,
  the md5 duplicate scan, string-verified term counts (scripts/census.sh), and
  the evidence-artifact conventions. Distinct from docs-health (maintains ONE
  repo's glossary; this skill compares all of them) and stack-selection (picks
  libraries; the census reports which vocabulary the fleet already speaks).
metadata:
  tags: census, domain-language, glossary, fleet, survey, digests
allowed-tools: bash view grep glob write
---

# Census Digest — repeatable domain-language census over the fleet

Every mechanical pass runs through [./scripts/census.sh](./scripts/census.sh),
which holds the ONE corpus definition (same files, same excludes), so two
phases cannot count different file sets. The first version spelled the corpus
three times in prose, and its term probe named a ripgrep flag that does not
exist (`--include`, exit 2) — a reader following it verbatim got no count.
Run it from this skill's directory:

```bash
./scripts/census.sh stats                            # files=N projects=N bytes=N
./scripts/census.sh duplicates > /tmp/dup-groups.txt  # "N copies: path path ..."
./scripts/census.sh terms --list Finding Tombstone   # TERM  files=N  projects=N
./scripts/census.sh selftest                         # 12 checks; run after editing the script
```

`--max-depth` defaults to 4 (the 2026-11-21 baseline corpus); glossaries
nested deeper in multi-module repos are a known blind spot (9 files on
2026-12-03). Pass `--max-depth 0` to include them and say so beside the
numbers.

**Coming from another skill** (docs-health, naming-review, architecture-review,
data-model-review, architecture-deepening, stack-selection): one fleet number
is one `terms` row — cite the row and the run date; a full census is not
needed.

## Procedure

### Phase 1 — Ground truth first (before any reading)

1. Persist the md5 all-pairs scan BEFORE dispatching readers — it is the
   duplicate/stub ground truth and catches what digest-readers miss:

   ```bash
   ev=~/projects/docs/status/evidence/<date>_domain-language-identical-file-groups.txt
   { echo "# md5 duplicate groups, $(date '+%Y-%m-%d %H:%M %Z'), corpus: $(./scripts/census.sh stats)"; ./scripts/census.sh duplicates; } > "$ev"
   ```

   The header ties the groups to the corpus they were derived from, so a later
   delta is attributed to a corpus change rather than to a derivation bug.

2. Count the corpus: `./scripts/census.sh stats` (files, top-level projects,
   total bytes).

### Phase 2 — Reader subagents with the digest prompt

Dispatch readers in waves of ≤5 per provider, staggered (the 2026-11-21
stampede lesson). Build each batch from `./scripts/census.sh corpus`, 25-30
files per agent, and give every reader this prompt, filled per file:

> Read <path> in full. Produce a digest with EXACTLY these five lines:
>
> - Domain: one sentence naming the business/domain problem.
> - Terms: the glossary's actual terms, comma-separated (verbatim term
>   names, not paraphrases; note the count).
> - Patterns: which of these appear: typed-ids/branded, status-enum,
>   event-sourcing/CQRS, validation-at-construction, versioning,
>   idempotency/retry, dry-run, provenance, workflow-stages, quarantine,
>   watermark/cursor. ALSO list any pattern the doc names that this
>   checklist misses (free-form pass — the checklist anchors, the free-form
>   pass catches Baseline/Intent/Verdict/Debounce-class concepts).
> - Conventions: doc shape (tables? context column? verification date
>   stamp? citation column "where it lives"? anti-language section?).
> - Distinctive: the one thing this doc does that no other would.
>   If the file matches the bare scaffold template (placeholder rows like
>   "Example Term"), output exactly: STUB (byte-identical template candidate).

Persist each batch's digests to
`~/projects/docs/status/evidence/<date>_domain-language-census-digests.md`
THE MOMENT the batch reports (never batch the writes to the end).

### Phase 3 — Derive, then string-verify

1. Term frequencies: `./scripts/census.sh terms --list '<term>' ...` and
   record its rows, not estimates. Concept-tallies that cannot be
   string-verified (e.g. "money-as-minor-units" described in per-project
   wording) must be LABELED as concept tallies, never counts.
2. Cross-check every fleet-wide count against the md5 ground truth from
   Phase 1 — two derived numbers disagreeing means a derivation bug
   (2026-11-21: 58 vs 38 stubs; the loop was wrong, the gate was right).
3. Anti-language sections:
   `./scripts/census.sh terms --list '^#{2,3}.*anti[- ]?(language|patterns|glossary)'`
   identifies header-explicit repos; "avoid-family" membership is
   content-judged and must be labeled as such, never counted as fact.

### Phase 4 — Report, then hand off by name

- **Report**: `~/projects/docs/research/<date>_domain-language-commonalities.html`.
  A snapshot read by humans, so HTML from the shared kit: splice a body
  fragment into
  [./assets/html-report-kit/assets/report-template-editorial.html](./assets/html-report-kit/assets/report-template-editorial.html)
  with [./assets/html-report-kit/assets/splice-report.sh](./assets/html-report-kit/assets/splice-report.sh);
  the 2026-11-21 report is Bauhaus Light, and a series keeps its variant.
  Component vocabulary:
  [./assets/html-report-kit/references/html-output-guide.md](./assets/html-report-kit/references/html-output-guide.md).
  `.md` only on owner override.
- Every forward recommendation carries its evidence class: string-verified
  count, concept tally, or digest judgment.
- Keep a "vocabulary supply chain" section (which kernel libraries mint the
  terms application glossaries inherit): `stack-selection` cites it as
  adoption evidence when it picks a foundation.
- More than a handful of recommendations → plan the follow-up with
  `pareto-planning` (2026-11-21 precedent: the M01–M26 plan, executed the
  same day).
- Forward items are the input for `docs-health` HARVEST. HARVEST's default
  scan is `docs/status/`; this report sits in `docs/research/` as HTML, so a
  default run never finds it — name the report (and the plan) explicitly as
  the source and row the items in the same session.
- The three recurrence gates already exist (docs-gates stub/citations/stamps;
  `meta dupdocs`): re-run them over the fleet and record fresh baselines
  instead of hand-counting debt classes the gates already measure.

## Standing numbers to beat

**2026-11-21 full census:** 169 unique projects, 38 stubs (0 after the
writing wave), 7 duplicate groups/51 paths (all folded at the time),
anti-language 5 header-explicit, citations 53 repos/147 dangling, CQRS/ES
union 68, sync 32, branded IDs 57, idempotency 28, error-family 25.

**2026-12-03 script re-measure** (`census.sh`, depth-4 corpus; `projects`
counts top-level directories, a different unit from the 169 above): 251 files,
236 projects, 3.28 MB at 22:55 CET (the fleet gained a glossary during the
session — 250 at 22:10, so stamp every count with its time; evidence:
[./evals/remeasure-2026-12-03.txt](./evals/remeasure-2026-12-03.txt));
duplicates back up to 6 groups/22 paths (a 12-copy group of the unfilled DDD
scaffold, project name still `.`, plus five pairs); the Phase 3.3 header
probe hits 33 files. A re-census should explain every delta.
