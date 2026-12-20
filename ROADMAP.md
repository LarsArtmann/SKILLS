# Roadmap

> Long-term direction and raw ideas. Items here are NOT actionable tasks — they
> lack clear scope, effort estimates, or confirmed value. When an idea is
> refined into bounded work, it moves to `TODO_LIST.md`.

## Themes

### 1. Empirical skill validation

Most skills have never been empirically tested against Crush's actual
triggering mechanism; descriptions are reasoned improvements, not measured
ones. Two exceptions now exist: `go-release` subagent evals (74% with-skill vs
30% baseline, 2026-08-12) and `verify-external-claims` exercised for real
(2026-08-16, four fabricated specifics caught).

Raw ideas:

- Expand the `go-release` eval matrix: version retraction, private-dependency
  release, v2+ migration, multi-module GoReleaser, release-branch hotfix,
  wrong-tag recovery, checksum-mismatch recovery, `-rc.1` handling
- Run the full `skill-creator` evaluation loop (`run_eval.py` / `run_loop.py`,
  variance analysis, blind comparison) once `claude -p` is available in this
  environment — the go-release run approximated it with subagents. The
  2026-08-02 description-migration corpus (9 skills) still awaits this loop:
  11 eval items from `2026-08-02_*` were routed here 2026-11-10 during the
  corpus archive
- Establish a "graduated from 🆕 to 🟢" criterion: a skill ages into 🟢 only
  after a documented successful run against real work, not just structural
  validation
- Quantify trigger collisions empirically rather than by manual matrix
  inspection
- Spot-check that Crush loads the right skill for representative user prompts
  (top-5 most-used skills first)
- Measure the 2026-09-17 signal-density rewrite (old-vs-new bodies) — the
  guide's own rule says an unmeasured rewrite is "reasoned, not measured"
- Fixture-test the `--signal` advisory and the check-15 gate (negative
  fixture: quoting a filler phrase inside a fence must NOT fail)
- **Design-memory convention** (`2026-11-03_20-39` §f28): a tiny shared
  design-notes file recording what was tried (the `frontend-design` hint);
  revisit once `design-to-code` has real runs
- **Tailwind docs-snapshot skill** (`2026-11-03_21-35` §f30): a Lombiq-style
  local snapshot of the Tailwind docs with a staleness gate for the verified
  claims in `design-to-code/references/tailwind-v4-gotchas.md`; only if the
  static claims prove insufficient, and behind the claim-freshness answer
  (T222)

### 2. Automated quality gates beyond structural checks

`check-skills.sh` now validates frontmatter, line counts, name-dir match, the
`<--` artifact, TOC integrity, and the docs-health marker-vocabulary contract;
`check-agents-md.sh` scores AGENTS.md quality. Remaining content-level gaps:

Raw ideas:

- A "description quality" scorer that flags documentation-creep (describing
  contents vs stating trigger conditions) beyond the TODO T1 trigger-first
  guard
- A combined `skill-quality-check.sh` gate: frontmatter + links + line counts
  - description heuristics in one command
- Decide enforcement level for `link-skills-to-agents.sh --check` (manual,
  pre-commit hook, or GitHub Action) — blocked on the user decision in Open
  Questions
- Automated HTML-report render test (headless screenshot diff) as a
  check-skills-adjacent hook — NOT CI wiring (repo bans CI, AGENTS §9); from
  the `2026-06-17` HTML report obligations, routed 2026-11-10

### 3. Feedback loop maturity

The feedback loop (`docs/feedback/new/` → `processed/`) has converted 22+
feedback files into skill improvements; `new/` is currently empty. The loop is
still manual: an agent must remember to scan `new/`, and there is no automated
detection of recurring patterns (the "appears 2+ times → create a skill" rule).

Raw ideas:

- Automated feedback pattern detection: scan `docs/feedback/` for recurring
  themes and surface candidates for skill creation
- A "feedback-to-skill" checklist that enforces: read feedback → encode into
  skill → archive feedback, with no "report and move on" escape hatch
- Track which feedback rounds produced which skill edits, so future readers
  can trace why a rule exists (the docs-health/references/case-study.md model)

### 4. Inter-skill architecture

The skill graph is documented in AGENTS.md §5.5 but not enforced or
visualized. Several skills form intentional pairs
(`verify-external-claims` ↔ `verify-before-filing`, `go-release` ↔
`go-ecosystem-upgrade`), but the broader dependency and delegation graph is
prose, not a checked artifact.

Raw ideas:

- A dependency graph of skill cross-references, generated and checked by script
- Formalize the "pair skills" pattern: when two skills cover opposite
  directions of the same failure mode, they must name each other and share
  vocabulary
- Detect orphaned cross-references: skill A links to skill B, but B doesn't
  acknowledge the relationship
- **Third-party refresh order as doctrine** (`2026-11-03_20-39` §f29):
  generalize the refresh, companion and upstream order (the frontend-design
  refresh plus the design-to-code companion) into `how-to-write-skills` only
  if a second third-party skill needs the full treatment; the companion leg
  is already the "Install, don't wrap" layering rule

### 5. how-to-golang snippet discipline

The legacy snippet-accuracy issues (gopter, json/v2, E2E HTTP, Rule 002) were
fixed 2026-08-04. The 2026-08-16 `performance-tuning.md` reference added a new
batch of idiomatic-but-untested snippets, so the debt regrew. Wrong code in a
reference is worse than no code.

Raw ideas:

- A tiny `how-to-golang/scripts/check-snippets.sh` that compiles all fenced Go
  snippets in references (would pay down the docs/external-dependencies.md
  caveat repo-wide, pointer at AGENTS.md §10)
- A "code snippet accuracy" convention: snippets cite the source they were
  verified against, with a date stamp
- If more machines get GOMAXPROCS-knee measurements, record the numbers
  somewhere durable instead of one anecdotal row (current data is
  machine-specific: 32 CPU, knee ≈ 20)
- Consider whether `how-to-golang` should absorb a `library-guide` (the
  `LIBRARY_GUIDE.md` content covering 13 Lars-authored libraries) or whether
  that deserves its own skill

### 6. go-release content depth

The release lifecycle has sections that exist as failure modes but not as
first-class guidance.

Raw ideas:

- Sections on: release incident response, announcement/communication
  checklist, nightly/snapshot cadence, LTS releases, CVE handling,
  reproducible builds, release health metrics
- HTML eval report via `html-report-kit` + `eval-viewer/generate_review.py`
- A `go-release-check` CI gate wrapping `pre-release-check.sh`
- 2026-08-12 corpus cluster (routed 2026-11-10): go-release ↔ html-report-kit
  report integration; refactor project-specific release skills onto the
  go-release base; shared release-readiness checklist; pre-commit-hook
  failure + `--no-verify` guidance; how-to-golang → go-release versioning
  cross-reference; `pre-release-check.sh` `--race`/`--lint`/multi-module/
  remote-replace variants; publishing legs exercised in real CI; runtime
  (non-`claude -p`) skill-creator eval loop

### 7. Social-preview tooling extraction

`website-launch/scripts/social-preview/generate.sh` (added 2026-09-11)
renders the 1280x640 GitHub card from flags with computed font-fit and
limit-checking baked in; the design knowledge lives in
`website-launch/references/social-preview.md`. One validated run exists
(linter-autoconfigure-sdk, 0.06% pixel diff vs the hand-authored original,
plus short-title and long-path stress renders).

Raw ideas:

- If the script survives 2-3 real repo launches (the 🆕→🟢 criterion),
  consider extracting it into a dedicated public repo: parameterized themes,
  multi-layout support (terminal chip / minimal / product shot), auto-fit
  beyond the monospace-width heuristic, optional post-upload og:image
  verification
- Rejected for now (2026-09-11): a dedicated repo on day one — one data
  point, and the hidden complexity (auto-fit for arbitrary titles, tagline
  wrapping, theme variants) makes it a product, not a script; premature
  generalization

### 8. Growth & Sales category (2026-10-24; second skill landed 2026-11-10)

`first-customers` (2026-10-24) opened a "Growth & Sales" section in
README/FEATURES. One skill is not a theme: **deferred** until a second
GTM-adjacent skill is actually requested — that happened 2026-11-10
(direct user request: "a skill on how to build pages that SELL"), and
`offer-page` now exists as the page-assembly layer under first-customers
(strategy) and over third-party `copywriting` (prose); the page anatomy
moved with it (AGENTS §5.5). Remaining candidates if demand ever appears:
a retention/churn playbook, a launch-analytics deep-dive — both
deliberately outside first-customers' 0→1 scope. The strategy-vs-prose
boundary with third-party `copywriting` lives under Open Questions
(`2026-11-10_01-01` offer-page entries) +
AGENTS §5.5.

### 9. html-report-kit evolution (raw ideas, June 2026, unrouted since)

Clustered from the June 2026 HTML status reports during the 2026-11-10
corpus archive; none is scheduled:

- Minimal slim template variant (single-purpose, no sidebar)
- Per-skill example reports demonstrating each template
- Template enhancements: dark-mode toggle, container-query layout, copy-code buttons (the print stylesheet shipped 2026-12-19: both variants print as one light report)
- Browser checks as an optional host step: axe-core over a rendered report (the 2026-12-19 evidence run is a documented manual step in `html-report-kit/references/wcag-review.md`; the repo carries no browser dependency by design) and a screen-reader pass by a person
- Conventions: report slug format, date format, SVG icon set
- `architecture-visualization` HTML report wrap (D2 → styled HTML)

### 10. Routed raw ideas (2026-08 corpus archive, 2026-11-10)

Ideas routed out of the archived 2026-08 status corpus during the
2026-11-10 sweep. None scheduled; re-triage only on demand:

- how-to-write-skills content: alias-vs-definition as a Go gotcha section;
  README trigger-first description examples; `trigger-phrases` metadata tag;
  "Distinct from" clause always-last rule; the runtime-symlink install
  pattern (also TODO T104); READ-UNDERSTAND footer duplication check +
  per-reference line-count warnings; ROADMAP/TODO cross-check as a
  wave-complete checklist step
- Quality-gate ideas: skill inventory JSON + a deliberately-broken test
  fixture skill; old-vs-new behavioral eval as a standard rewrite gate;
  500-line allowlist re-justification on each renewal; CHANGELOG
  milestone-wave commit hyperlinks
- Process lessons → how-to-write-skills Hard-Won Lessons: annotation style
  per file type; tool-unavailable protocol (verify-external-claims inbound
  leg); fix-on-sight scope policy; skill-creator upstream-conflict
  check; state-file surgery prefers the owning tool; ask a directional
  question before large rewrites; empirical same-session check
- website-launch: `scripts/` frame-check helper (video policy g1-g3
  already an Open Question)
- Unattended-agent pairing (2026-11-24, from humanlayer/skills analysis):
  one skill serves interactive AND scheduled CI runs via a bundled
  Actions-workflow reference (their `narrow-react-prop-types` model:
  skill = judgement, workflow YAML = shipping vehicle, hidden-marker
  `/iterate` comment routing, PR-bounding gate, agent-memory file with
  good/bad entry doctrine). Open questions: do we want unattended agents
  on this repo's skills at all, and which skill would pilot it
- Stack direction: go-branded-id as the canonical branded-ID dependency;
  `skills update -g` side-effect pin discipline (post-2026-11-03 lesson)
- Infra smalls (routed 2026-11-10): SKILLS_LOCKFILE documentation in
  AGENTS; agent-skills aggregation-repo README; `.replaced-*` gitignore;
  shellcheck/markdownlint standing sweeps
- buildflow upstream feature wishes (routed 2026-11-10; upstream repo's
  territory, re-triage there): eval loop, benchmark pass, allowed-tools,
  `--semantic` trim, step catalog, README/HOW_TO_USE fixes, BuildFlow↔AGENTS
  cross-doc
- jj-fork-pr-workflow (routed 2026-11-10): jj-only vs git-fallback scope
  decision; MP4 binary-asset policy for the site repos; PIPESTATUS
  convention; per-org reference scaling; SKILL.md coherence re-read
- HyperFrames/tooling smalls (routed 2026-11-10): `--quality high` + audio
  flags, `browser ensure` path, hf-env `--cwd`, retro-audit command
  reference, eval-2/3 asymmetry check, grader assertion v2, README §6
  best-example row, AGENTS §10 Referenced-By rows
- FEATURES vocabulary: exercise the BUILD-mode status vocabulary
  (FULLY_FUNCTIONAL/PARTIALLY_FUNCTIONAL/DEMAND_GATED/...) on one real
  run to prove the labels carry (routed 2026-11-10 from 2026-09-16)
- Open policy questions routed 2026-11-10 (from the archived 2026-10
  corpus, low-stakes): should toolsdk graduate to its own skill?; a
  git-branch-hygiene skill?; evidence-permanence policy for /tmp
  fixtures; go-aichat SummaryStore intent + aggregation-layer policy +
  fan-out doctrine ownership; website-launch pilot target (next launch
  vs go-output first); formal i18n/RSS accepted out-of-scope; timestamp
  format canon for status reports; who may tick the check-draft box

## Planned first real runs

- **offer-page (aging run, planned 2026-11-23):** the first REAL page build
  through the skill — target: a sales page for one of Lars's own live offers
  (uptimeguru.io or InboxClean, owner picks at kickoff; both have real
  traffic and real funnel data). Trigger: the owner asks to build or rewrite
  the sales page. Acceptance: the 9-section arc assembled, all 10 voice
  gates run with pass/fail recorded, objection-to-FAQ worksheet filled from
  real support/review mining, pre-launch QA executed, page deployed. Aging
  step: after the run, flip README + FEATURES from NEW to GREEN with a dated
  run note (the two-stage rule requires a real triggered run, not probes).
- **architecture-deepening grilling (planned 2026-11-23):** the brief for
  templ-components' demo/visualtest/tc triangle is committed (`cf725c9d`);
  the loop needs the owner to pick a candidate (recommendation: the route
  manifest) and answer the design-tree rounds.
- **two-currency gate 2 watch (routed from TODO_LIST T126, 2026-11-23):**
  the first PRODUCTION run of gate 2 in a real CV session — verify the
  policy payoff is applied with its evidence bar (named artifact + measured
  advance), not as a split-license. Cannot be forced from the SKILLS repo;
  watch for it during the next natural CV go-modularize session (the eval
  arm already passed 2026-11-15; this is the production confirmation).
- **Site-repo video/CI backlog (routed from TODO_LIST T33, 2026-11-23):**
  recreate emeet-pixyd's HyperFrames composition from the surviving MP4
  (commit under `website/video/`); the first real 20-30s product video
  (site choice open); demo video flows for go-atomic-write and
  go-filewatcher; emeet og:image-from-poster upgrade. CI deploy workflow to
  kill the manual-deploy class (pitfall 38): stays SEPARATE from the
  website-template chain per decision Q5 2026-10-27 — only the CI-deploy
  item may migrate into template CI once template CI exists.

## Open Questions

These are blockers that need a human decision before they can become tasks:

- **How does Crush's skill-selection mechanism actually disambiguate?** When
  two skills match the same prompt, which wins? This determines whether
  trigger collision analysis is a real problem or self-resolving.
  - Evidence for this ROADMAP Open Questions entry: the 21-query routing probe (`docs/status/2026-12-03_22-21_*`, appendix A) routed 21/21 collision-zone requests to the pre-fixed owner first on `zai/glm-5.3-flash` (2026-12-03, one run, self-graded). Second arm 2026-12-05, independently graded (`docs/status/routing-probe-2026-12-05/grading.md`): `zai/glm-5.3-flash` 20/21, `zai/glm-5.4` 19/21; the blended session wrap-up (R3) still pulls `brutal-self-review` second on both models. Two first picks differ from the pre-fixed owner on both models: "open a PR upstream to charmbracelet" goes to `jj-fork-pr-workflow` first (`verify-before-filing` second), and on `zai/glm-5.4` "review our Go stack decisions" goes to `how-to-golang` first (`stack-selection` second); each is a defensible co-owner, so which skill wins those two literal phrases is an owner call. Disambiguation is self-resolving for first picks in practice; the mechanism (multi-load versus one pick) stays unproven.
- **Owner decision: should `brutal-self-review` merge into `status-report`?** (ROADMAP Open Questions, section g of `docs/status/2026-12-03_22-21_*`)
  The only live merge question after 32 skill pairings were re-assessed; no
  other one passes (descriptions average 759 chars of the 1,024 cap, so most
  cannot share one). Practice already blends this coupling: of 126 fleet
  self-review artifacts dated 2026-10/11, 92 are status reports with
  "self-review" in the name and 34 the standalone `docs/reviews/*.html`. A merge
  fits (197 SKILL.md lines) but reverses the 2026-09-14 verdict, needs the
  doctrine-eval bar, and 3 repo `AGENTS.md` files name the skill. Session
  recommendation: keep two skills and make the blend an explicit handoff. The
  2026-12-03 check was clean either way (21/21), so a merge buys one canonical
  retrospective document, not better skill selection.
  - Census caveat (self-review, 2026-12-03): 36 of the 92 blended artifacts
    come from one repo (SystemNix); without it 56 of 90. By repo breadth the
    split is even: 30 repos have a blended artifact, 27 a standalone review.
- **~~Should `website-launch` stay at 848 lines or be refactored?~~**
  **CLOSED 2026-11-23 (T59 landed):** refactored onto the Go SSG template
  flow — SKILL.md 862 lines (DoD human gates folded inline from the retired
  definition-of-done.md; net −966 lines across the 6 absorbed references),
  Astro pitfall classes marked `[legacy]`, split brains (file-manifest vs
  Phase 3, version pins vs go.mod, color tables vs @theme) eliminated. The
  line count stays allowlisted past the 500-line guideline: the remaining
  body is phases 0–7 + human gates that have no code home.
  Decision record: `docs/decisions/2026-10-27_open-decisions.md` §A.
- **DECIDED 2026-10-27** (`docs/decisions/2026-10-27_open-decisions.md` §D):
  backup retention (trashed), third-party policy (stay upstream-managed,
  fork only on first hard need), link-state enforcement (pre-commit hook in
  this repo — see T66), status-report format (default .md, HTML for
  dashboard-shaped content). Former `2026-08-14_15-04` g1–g3 + `2026-08-16`
  g2 — closed.
- **Performance-tuning granularity** (`2026-08-16` g1): stay a reference
  inside `how-to-golang`, or graduate to its own `go-performance-tuning` skill
  owning triggers like "profile my service", "why is p99 high", "GC tuning"?
  Splitting adds a trigger surface; keeping it adds depth.
- **Status-report default format — DECIDED 2026-10-27**: default `.md`;
  HTML on explicit request or dashboard-shaped content (metric-heavy
  reviews/audits). The skill default was amended (P14 executed same day);
  decision record: `docs/decisions/2026-10-27_open-decisions.md` §D.g4.
  (Formerly `2026-08-16` g2 with 8 documented recurrences — closed.)
- **Glossary lockstep — DECIDED 2026-10-27: verbatim.** Align the seven
  shipped first-use glosses word-for-word to the Principle 7 table (T51,
  unblocked). Decision record: `docs/decisions/2026-10-27_open-decisions.md`
  §C. (Formerly `2026-09-18` g2 — closed.)
- **Aggressive prompt-voice boundary** (`2026-09-18` g3): energy lines that
  name a real instruction survived the signal pass; pure noise was deleted.
  Confirm the boundary (energy welcome where it names an instruction,
  delete elsewhere) or restore anything.
- **Cross-repo aging policy** (`2026-09-16` g1): may session reports living
  in OTHER repos count as "documented successful run" evidence to age
  github-voice / jj-fork-pr-workflow out of 🆕, or is SKILLS-repo-local
  evidence the only accepted source?
- **FEATURES legend canon** (`2026-09-16` g2): keep the skill-maturity legend
  (🟢/🟡/🆕/⚪) with a documented divergence note, or adopt the docs-health
  canon labels?
- **Formatter scope** (`2026-09-16` g3): full-repo `dprint fmt` (once
  whitespace-touched two historical reports) or scoped runs over changed
  files only?
- **Alias-guidance home & type-design granularity** (`2026-08-14_11-52` g2/g3):
  should the alias-vs-definition guidance stay in `domain-types.md`, split
  across `rules.md`, or anchor a dedicated `go-type-design` skill absorbing
  scattered content from `how-to-golang`, `data-model-review`, and
  `go-error-modernization`?
- **skill-creator upstream guidance** (`2026-08-11` g1): the third-party
  `skill-creator` skill still teaches "include both what the skill does AND
  when to trigger" — the upstream source of the description-first
  anti-pattern this repo eliminated. Update it on this machine, leave it, or
  override locally?
- **go-release evals** (`2026-08-12_12-15` g1-g3): keep raw eval artifacts
  containing `rm -rf` as authentic evidence or sanitize them; is the
  subagent-based eval sufficient to call the skill tested; should
  `pre-release-check.sh` be promoted to an installable standalone tool?
- **website-launch video policy** (`2026-08-21` g1-g3): click-to-play vs
  muted autoplay+loop; is the 9:16 social cut Tier 1 (launch-blocking) or
  Tier 2 (same-day); mandatory video for pure-API libraries or stay Optional?
- **`how-to-write-skills/SKILL.md` location** (`2026-09-08` f18): RESOLVED
  2026-11-23 (T94) — converted to a proper skill directory with the pattern
  bodies in `references/skill-patterns.md`; symlinked into the fan-out.
- **Where did "jj mergemerge" come from?** (`2026-09-08` g1): verified
  nonexistent in jj 0.45.1. If the user saw it in a real tool, alias file, or
  another agent's output, a hunt task follows; if it was shorthand, the
  `jj-fork-pr-workflow` Phase 4 sync loop already answers it. User-only
  answer.

- **Modern Web Guidance install scope & lifecycle** (`2026-10-30_02-29` g1–g3):
  **DECIDED 2026-10-30** — global-only install at `$HOME` (no per-site
  installs), committed to the `agent-skills` aggregation repo (`3479122`),
  telemetry off via `DISABLE_TELEMETRY=1` in `~/.env.private`. Recorded in
  AGENTS §5.10. Still open from the same batch: float on `npx … update` vs pin
  `computedHash` in `~/skills-lock.json`, and whether this Go-heavy repo's
  README should mention a web-platform skill at all.
- **offer-page eval spend** (`2026-11-10_01-01` g2) — resolved 2026-11-29:
  the owner's "make sure our SKILLS are superb" unblocked the spend; the
  battery ran on glm-5.3-flash (trigger battery 20/20; paired new-vs-old build
  and audit evals with independent grading under
  `offer-page/evals/iteration-2/`). T75 closed.
- **offer-page scope** (`2026-11-10_01-01` g3): grow a non-SaaS walkthrough
  (course / service page), or stay lean as built? Product-direction call.
- **Deleted live-chat guidance** (`2026-11-10_01-01` g1) — resolved
  2026-11-29: restored into `first-customers/references/proof-and-trust.md`
  (Reachability section) with verified provenance — a Campaign Monitor vendor
  page whose live URL now returns 403, checked against a 2026-11-01 archive
  snapshot; only the 50% stat is attributed there (Forrester). T71 closed.
- **synthetic.new quota exhaustion** (`2026-10-24_18-49` f39): investigate +
  billing/upgrade decision — spend appetite is the owner's, not discoverable.
- **Version-train triangle boundary** (`2026-10-17` §g, routed 2026-11-10):
  is the go-modularize / go-release / go-ecosystem-upgrade split at the right
  granularity, and are the 4 deliberately-excluded skills still right to
  exclude? Includes: when does HARVEST run relative to ANNOTATE (timing
  canon).
- **cmdguard review depth** (`2026-10-17_00-52` §g, routed 2026-11-10):
  link-intent verification, review depth vs fix-on-sight balance, and whether
  the cmdguard skill's own review loop stays in-repo or upstream.
- **first-customers product choices** (`2026-10-24_17-28` §g, routed
  2026-11-10): worked-example product choice, trigger precedence vs
  offer-page after the split, and research-budget appetite.

## Non-goals

Things we are deliberately NOT pursuing and why:

- **A build system (Makefile, package.json, go.mod).** This is a content repo —
  the markdown IS the product. Adding compilable code would change the
  project's nature.
- **Tests or CI beyond the guard scripts.** No runnable code exists to test.
  Structural guards (`check-skills.sh`, `sync-html-kit.sh --check`,
  `link-skills-to-agents.sh --check`) are sufficient; content quality is
  enforced by the skills themselves (docs-health). A GitHub Action remains an
  open question above, not a plan.
- **Semantic versioning / git tags.** The repo evolves in session waves, not
  releases. The CHANGELOG uses date-based milestones because there is no
  release process to version against. Faking semver would be dishonest.
- **Renaming skill directories casually.** Crush matches directory name to
  frontmatter `name:` — renames require coordinated updates across all cross-
  references (see the `hierarchical-errors` → `go-error-modernization` rename).
