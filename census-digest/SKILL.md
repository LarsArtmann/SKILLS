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
./scripts/census.sh stats                          # files=N projects=N repos=N bytes=N
./scripts/census.sh duplicates --cross-repo        # "N copies (R repositories): path path ..."
./scripts/census.sh terms Finding Tombstone        # TERM  files=N  projects=N  repos=N
./scripts/census.sh history '^#{2,3}.*anti'        # per repository: when the TERM first appeared
./scripts/census.sh evidence Finding Tombstone     # every pass in one transcript; keep it under evals/
./scripts/census.sh selftest                       # 27 checks; run after editing the script
```

**Cite `repos`, not `projects`.** A fleet path is not a repository: `crm`
plus six sibling directories are seven git worktrees of one repository, so
`projects` (distinct top-level directories) counts them seven times and their
identical glossaries look like duplicate debt (2026-12-04: six of seven md5
groups were worktree copies). Every pass resolves a file to its git common
dir; a directory outside git is its own repository. Only a `duplicates` group
labelled `(R repositories)` with R > 1 is cross-repository debt;
`(same repository, K checkouts)` is one repository seen K times.

`--max-depth` defaults to 4 (the 2026-11-21 baseline corpus); glossaries
nested deeper in multi-module repos are a known blind spot (9 files on
2026-12-04). Pass `--max-depth 0` to include them and say so beside the
numbers.

**Coming from another skill** (docs-health, naming-review, architecture-review,
data-model-review, architecture-deepening, stack-selection): one fleet number
is one `terms` row — quote its `files=` and `repos=` counts with the run
date; a full census is not needed.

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
   repositories, total bytes).

3. Against the previous census's capture:
   `./scripts/census.sh duplicates --since <previous evidence file>` prints
   only groups that capture lacks and says on stderr how many of its groups
   are gone. A new `(same repository, ...)` group is a new worktree, not new
   debt; do not write it up as one.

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

1. Term frequencies: `./scripts/census.sh terms '<term>' ...` and record its
   rows (`files`, `repos`), not estimates. Concept-tallies that cannot be
   string-verified (e.g. "money-as-minor-units" described in per-project
   wording) must be LABELED as concept tallies, never counts.
2. Cross-check every fleet-wide count against the md5 ground truth from
   Phase 1 — two derived numbers disagreeing means a derivation bug
   (2026-11-21: 58 vs 38 stubs; the loop was wrong, the gate was right).
3. Anti-language sections:
   `./scripts/census.sh terms --list '^#{2,3}.*anti[- ]?(language|patterns|glossary)'`
   identifies header-explicit repositories. Then date the delta with the same
   TERM in `./scripts/census.sh history`: a section first seen after the last
   census was added since, one first seen before it was countable then
   ([./evals/anti-language-delta-2026-12-04.txt](./evals/anti-language-delta-2026-12-04.txt):
   5 → 35 files was 20 repositories adding the section on 2026-11-22 plus
   four glossaries created with it). "Avoid-family" membership is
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
union 68, sync 32, branded IDs 57, idempotency 28, error-family 25. Its
corpus was `~/projects/*/docs/DOMAIN_LANGUAGE.md` (213 files), one level
shallower than this script's default.

**2026-12-04 script re-measure** (`census.sh evidence`, depth-4 corpus;
[./evals/remeasure-2026-12-04.txt](./evals/remeasure-2026-12-04.txt); the
fleet is live — 250 files on 2026-12-03 at 22:10, 254 at 04:39 — so stamp
every count with its time): 254 files, 239 projects, **231 repositories**,
3.37 MB, 9 glossaries deeper than depth 4. Duplicate debt is ONE group, the
unfilled May-2026 scaffold in 10 repositories (13 copies; what each copy is,
and why six other groups are worktrees:
[./evals/duplicates-delta-2026-12-04.txt](./evals/duplicates-delta-2026-12-04.txt)).
Terms as files/repositories: Finding 54/51, Tombstone 16/14, branded 68/64,
idempoten 38/31, CQRS-or-event-sourcing 69/61, anti-language header 35/28.
The 2026-12-03 capture ([./evals/remeasure-2026-12-03.txt](./evals/remeasure-2026-12-03.txt))
counted directories and read the worktree groups as "duplicates back"; that
reading is withdrawn. A re-census explains every delta with `--since` and
`history` before it reports one.
