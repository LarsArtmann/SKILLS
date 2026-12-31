# Skill Forks & Third-Party Skill Provenance

> Extracted from AGENTS.md §5.5/§5.10 (2026-11-22, TODO T148) so the always-loaded
> context file stays lean. This file carries the FULL provenance of local forks
> and third-party skill relationships. AGENTS.md keeps one-line pointers.

## architecture-deepening — local fork of improve-codebase-architecture (2026-11-15)

`architecture-deepening` is a **local fork, not a wrapper** of the third-party
`improve-codebase-architecture` skill (mattpocock/skills), and that third-party
copy was removed from the skills-CLI install the same day (aggregation commit
`fa4aeec`). Three findings forced the fork:

1. **Missing siblings.** The upstream skill's first instruction is to call
   sibling skills `codebase-design`, `grilling`, and `domain-modeling`, which a
   per-skill `skills add` never installs — observed missing on this machine, so
   the skill had no vocabulary and no interview loop. **No new upstream issue
   (T141 closed 2026-11-24): verify-before-filing gate 5 found it 4x filed
   already** — #475 (the installer has no dependency concept; maintainer
   triage `ready-for-human`), #1012 §2 (this skill's docs page says "None to
   run it"; fix diff attached), #1393 and #1123 (the harness-specific `Skill`
   tool wording) — and #775 closed a dependency map as not planned. The one
   fact they lacked — `grilling` (`SKILL.md:64` at `abeeaf95`) is missing from
   #1012's table row and diff — went up as a comment on #1012
   (`issuecomment-7119048411`; draft in `docs/drafts/`).
2. **tmpdir artifact.** It hard-codes the report to the OS temp directory
   (`/tmp` on Linux, tmpfs), so the artifact dies at reboot — filed upstream as
   mattpocock/skills#1437. The local copy writes to `docs/architecture-understanding/`
   with `ARCH_DEEPENING_OUT` as override. Fork outcome commented on #1437
   2026-11-24 (T140, `issuecomment-7119034552`): fork link, in-repo
   destination, env override; the ask still stands for the published skill.
3. **CDN rendering.** It renders through CDN Tailwind + Mermaid, which conflicts
   with this repo's self-contained HTML doctrine (AGENTS §5.9); the local copy
   uses the vendored `html-report-kit`.

The three sibling skills' necessary content lives in the fork at
`references/deepening-vocabulary.md` (glossary including **port**, deletion
test, dependency categories with a worked internal-seam-vs-port example,
replace-don't-layer testing), `references/design-it-twice.md` (the
parallel-subagent interview), and SKILL.md step 5 (frontier-round grilling).
Do not re-install the upstream family without first reconciling, or the two
designs will diverge.

- Brief shape fixture: `architecture-deepening/assets/sample-candidate-brief.html`
- Routing evidence: `architecture-deepening/evals/probe-2026-11-17.md`
  (fresh-session probes after the removal: discovery + three routing prompts, 3/3 correct)
- Ownership boundary: `architecture-review` grades the whole structure,
  `architecture-visualization` draws current vs target with D2,
  `architecture-deepening` shortlists refactor candidates and grills the chosen
  one — all three share `docs/architecture-understanding/` and cross-reference
  each other in both directions.
- Open: T150 (stay upstream-synchronised via periodic diff vs freeze as
  owned-here), T151 (keep the third-party original removed globally or
  reinstall for other agents/machines).
- AGENTS.md §5.5 restated this section in condensed form until 2026-12-05
  (the date, the removal commit, the three findings in one parenthesis, then
  the ownership bullet word for word); the T198 size pass reduced it to one
  sentence — local fork, not wrapper; the three-way ownership boundary; the
  shared output directory — that points here (moved from AGENTS §5.5, T198).

## Third-party install channel: modern-web-guidance (MWG)

`modern-web-guidance` — Google Chrome's web-platform guide library
(`search` / `list` / `retrieve` over ~192 Baseline-aware use cases) — is a real
directory in `~/.agents/skills/`, installed by its own installer and lockfile
(`~/skills-lock.json`, NOT the skills-CLI lockfile): "third-party" means
upstream-owned, not "tracked by one particular tool". Install/update from
`$HOME`: `pnpx modern-web-guidance@latest install|update` (`pnpx` verified;
`npx -y …` fallback where pnpm is absent). Uninstall verified 2026-11-22
(TODO T60): removes the directory AND empties the lockfile entry; snapshot
restored byte-identical afterwards.

- The installer is **project-scoped**: running it inside a repo writes that
  repo's `./.agents/skills/<skill>` plus `skills-lock.json` (done by mistake
  2026-10-30; both trashed). `skills update -g` never touches the global copy.
- Do not author a wrapper skill here: upstream's `SKILL.md` is the instruction
  set, and a local copy would stale against a library Google ships continuously.
  It shells out to the CLI for `search`/`retrieve` (the installed `guides/`
  tree is not read directly); `pnpx --offline … retrieve <id>` works without
  network thanks to pnpm caching.
- MWG policy (2026-10-30): one global install at `$HOME`; the installed tree
  is committed to the aggregation repo so it stays a complete machine
  inventory; telemetry off via `export DISABLE_TELEMETRY=1` in `~/.env.private`
  (sourced by home-manager's `~/.config/zsh/.zshenv`).

## skills-CLI operational findings (third-party skill management)

- **`skills update` can report a false green** (hit 2026-11-03): "All global
  skills are up to date" while `anthropics/skills` HEAD had evolved ~7 months
  past the installed `frontend-design`. Reliable refresh = re-add:
  `skills add <owner>/<repo>@<skill> -g -y`. Verify freshness by diffing the
  installed file against `gh api repos/<owner>/<repo>/contents/<path> -H
  "Accept: application/vnd.github.raw"`, never by trusting update output.
- **Mechanism caveat (2026-11-03, verify-before-filing pass):** the first
  diagnosis ("compares installed-folder hashes, no ref pin") was WRONG against
  the CLI source read the same evening (`vercel-labs/skills`, `src/update.ts` +
  AGENTS.md "Update Checking System"): the current check fetches the live
  upstream tree SHA per locked path and supports ref pinning; a live
  `skills check -g` run correctly flagged 6 stale skills. The actual trigger is
  unconfirmed — candidates: older CLI version, lock entry predating
  `skillFolderHash`/`skillPath` (silently skipped), transient tree-fetch
  failure. Do not file upstream on the old mechanism claim; if the false green
  recurs on the current CLI, capture `skills check -g` output + the lockfile
  entry first.
- **Upstream moves can strand local copies:** after upstream moved references
  from `hyperframes-core/` into `hyperframes/`, the CLI warned that 7
  hyperframes-suite skills "appear to have been deleted upstream" and skipped
  deletion in non-interactive mode — a future interactive `skills update -g`
  could remove locally-installed copies; re-add per skill if that happens.
- **Skill discovery is a session-start snapshot:** an install is invisible to
  already-running sessions. Verified 2026-10-30 via `crush logs` + a fresh
  `crush run` probe. Never judge an install by the current session's skill
  list — probe a new session.
- **Sandboxed probe battery (2026-11-23, T103; CLI pinned
  `pnpm dlx skills@1.5.22`, fake `$HOME` + `$XDG_STATE_HOME`):**
  - **`skills remove --all -g` is symlink-safe but lockfile-leaky.** The
    scan adds only `entry.isDirectory()` entries, so untracked symlinks
    (the repo-skill fan-out shape) are invisible to it: real-dir skills
    are removed from the canonical dir and per-agent dirs, symlinks in
    both `~/.agents/skills/` and agent config dirs survive, and the
    removed skill's LOCKFILE ENTRY SURVIVES too — `remove --all -g`
    leaves a stale entry (v1.5.22). Also: `remove` without `-g` scans
    the CWD, silently finding 0 — always pass `-g` for global work.
  - **The false-green trigger is REPRODUCED and confirmed: per-source
    tree-fetch failure.** With a lock entry whose source cannot be
    fetched, `update -g` prints `✗ Failed to fetch tree for <source>`
    and then concludes `✓ All global skills are up to date` — a fetch
    failure is treated as no-change, not an error. And `skillFolderHash`
    is never consulted by update (local mutations go undetected); the
    hash is bookkeeping, not a drift check. Update the 2026-11-03
    mechanism caveat above: "transient tree-fetch failure" is now the
    confirmed candidate, not just a hypothesis.
  - **"Well-known" providers decoded from source:** when `skills add
    <https-url>` gets a non-github/gitlab/huggingface URL, it probes
    `{origin}/.well-known/agent-skills/index.json` then
    `/.well-known/skills/index.json` (at the URL path and at the root;
    10s timeout; `X-Skills-Update-Check: 1` header) per the
    agentskills.io discovery schema 0.2.0 — i.e. any self-hosted site
    can be a skills source by publishing that index.
  - **Lockfile location:** `$XDG_STATE_HOME/skills/.skill-lock.json`,
    fallback `~/.agents/skill-lock.json` — a probe HOME alone does NOT
    relocate the lockfile; export `XDG_STATE_HOME` too (this machine's
    real path is `~/.local/state/skills/`, so the owner env sets it).

### 2026-11-26 — `diagram-design` install and lockfile drift

- **Install:** `npx -y skills@latest add cathrynlavery/diagram-design -g -a crush -y`
  (upstream `skills/diagram-design/SKILL.md`, MIT, upstream version 2.6,
  commit `b228c5d`). 326 files, 6.3 MB: 387-line SKILL.md (description 971
  chars, under the 1024 cap), 71 `references/` type + primitive + export
  guides, 245 `assets/` example pages (4.9 MB of the tree), and 9 Python
  scripts (`export_{png,svg,pdf}.py`,
  `{mermaid,drawio,excalidraw,plantuml}_extract.py`, `verify_geometry.py`,
  `self_check.py`).
- **Script audit vs artifact behaviour:** the scripts make no network
  calls and use no `subprocess`/`eval`; Playwright renders locally. The
  _artifacts_ are not offline-pure: upstream `PRIVACY.md` states that
  generated HTML and templates load Google Fonts
  (`fonts.googleapis.com`, `fonts.gstatic.com`) whenever a browser or the
  PNG/PDF export opens them, and brand onboarding fetches a site the user
  names. No telemetry, no accounts, no server. The CLI's Snyk badge reads
  "Med Risk"; that report was not opened, so no claim is made here about
  what it scores or why.
- **PNG/PDF export needs a provisioned browser:** `export_png.py` imports
  `playwright.sync_api` at module load and `references/export.md`
  instructs the agent to detect it and stop rather than install anything.
  This machine has no Python `playwright` module and no Chromium under
  `~/.cache/ms-playwright` (only `ffmpeg-1013`), so HTML/SVG output works
  and raster/PDF export does not until Playwright + Chromium are
  provisioned.
- **Layout correction:** `-a crush` copies a real directory into
  `~/.config/crush/skills/` and does NOT populate the `~/.agents/skills/`
  canonical root the summary line names. The fleet layout is real dir in
  `~/.agents/skills/` plus a symlink from the Crush root (the
  `copywriting`/`typesafe-ai` shape), so it was copied there, the Crush
  copy trashed, and the symlink made by hand. The aggregation repo
  (`agent-skills`) sees it as untracked until its topology commit lands.
  Integrity was verified _after_ the trash, not before: the installed
  SKILL.md sha256 matches upstream
  (`1a197a0a…f4600`) and the installed file count (326) equals upstream's
  blob count — the unsafe part was trashing on a count alone.
- **Lockfile drift discovered:** before this install,
  `~/.local/state/skills/.skill-lock.json` listed `"skills": {}`, and it
  now holds only `diagram-design`. Of the 20 real third-party directories
  in `~/.agents/skills/`, `modern-web-guidance` is tracked by its own
  lockfile (`~/skills-lock.json`), so **18 are installed but invisible to
  `skills update -g`**: `copywriting`, `find-skills`, `frontend-design`,
  `skill-creator`, `typesafe-ai`, the ten-skill HyperFrames/HeyGen suite,
  `general-video`, `style-sampling`, `reverse-any-video`. The AGENTS §5.10
  "15 entries as of 2026-09-13" claim is obsolete; treat the installed
  directories, not the lockfile, as the inventory. Restoring an entry
  means re-adding by source (with the false-green caveat above), never
  editing the lockfile.

## 2026-09-14 merge assessment — full record (moved from AGENTS §5.5, T148)

The assessment found NO further skill-directory merges warranted but closed
three gaps, in full detail:

1. **architecture-review ↔ architecture-visualization** — companion pair
   sharing the `docs/architecture-understanding/` output directory — review
   judges (rubric + roadmap), visualization draws (D2); two-way
   disambiguation added in both descriptions + Related Skills sections.
2. **status-report ↔ brutal-self-review** — trigger-collision zone ("what's
   fucked up" vs "what's stupid/could be better") and empirically blended
   (16 of 66 `docs/status/` reports are session self-reviews, e.g. the
   2026-09-13 report is literally both in one document) — kept separate
   (state inventory vs quality critique are different questions) with
   two-way disambiguation added; the blending frequency was measured once
   (2026-09-14: 16 of 66 reports carried "self-review" in the filename) —
   a point-in-time observation, not a maintained count.
3. **brutal-self-review/references/go-ecosystem.md** — an orphaned stale
   fork of `how-to-golang`'s library domain: it still recommended
   `LarsArtmann/uniflow` as the errors library after how-to-golang's
   2026-08-21 correction marked it uncompilable at @latest; deleted
   (SKILL.md's delegation to how-to-golang, line ~63, is the only path and
   was already in place).

## stack-selection — maintenance cadence and known traps (moved from AGENTS §5.5, T177)

- `stack-selection/scripts/stack-drift-check.sh` enforces go.mod ⊆ STACK.md
  (wired into the skill's done bar and full-code-review).
- `stack-selection/scripts/capability-map-diff.sh` re-verifies the capability
  map against `meta list` — re-run after every meta `lib`-tag or importance
  change batch (cadence decided 2026-10-27, T65).
- Known traps, encoded in the skill: `meta` tag hygiene is inconsistent
  (query all projects, intersect importance + keywords), and importance is
  aspiration, not maturity — verify README + go.mod + tags before selecting.

## Growth & Sales stack — sourcing doctrine detail (moved from AGENTS §5.5, T148)

- **first-customers**: page-conversion and PLG numbers are pinned to their
  sources inline. Full re-verification pass 2026-11-29 — 57 claim checks
  against raw page bytes (three independent reader passes plus spot greps);
  corrections landed in the references: the Indie Hackers channel
  ranking was mis-summarized (the article ranks SEO first, as a
  second channel), ProductLed's benchmark page is a 2025 update (not a 2022
  survey) and its 9% is an average, the 40-60% never-return figure lives in
  the Product-Led Playbook (not the pinned definition page), three stats with
  no traceable source were dropped ("150+ teardowns", "85% more loyal",
  "75% lost in week one"), the "94% design-related" first-impression claim
  was replaced by the Lindgaard 50 ms DOI, and the deleted live-chat block
  was restored with honest provenance. The payments reference records the
  market state with a verify-before-relying note — vendor fees and product
  boundaries shift quarterly (Lemon Squeezy closed to new sign-ups
  2026-11-16), so re-verify the payments block before advising a vendor.
- **offer-page**: every conversion number traces to a named primary
  (Unbounce CBR, Baymard, NN/g, Journal of Retailing / Marketing Science
  DOIs, EU DSA Art. 25, FTC 16 CFR 465) or carries an explicit
  unverified/secondary marker; `voice-and-gates.md` carries the
  unverified-number ledger (HubSpot "+202%", Crazy Egg "+64%", Basecamp
  "60 seconds", Spiegel "270%") and page-anatomy.md owns the corrected CTA
  myth (the circulating "+68%" is wrong; the corrected figure and its
  provenance live there).
- **copywriting (third-party, `coreyhaines31/marketingskills`)**: its
  "Related Skills" section points at six siblings that are NOT installed
  (`copy-editing`, `cro`, `emails`, `popups`, `ab-testing`, `offers`). Decided
  2026-11-29 not to install them: `offers` collides with first-customers'
  offer/pricing territory (AGENTS §5.5) and `cro` with offer-page's audit
  mode plus first-customers' funnel diagnosis — both would need a
  disambiguation our descriptions cannot impose on upstream text;
  `copy-editing`, `ab-testing`, `emails`, and `popups` sit outside the
  sales-page scope, and for sales pages the offer-page voice gates own
  line-level QA. If demand appears, install by source instead of wrapping
  (`npx skills add coreyhaines31/marketingskills@<skill> -g -y`), then record
  it here and in AGENTS §5.10.

## first-customers — strategy layer over third-party copywriting (moved from AGENTS §5.5, T198)

Moved from AGENTS.md §5.5 on 2026-12-05 (T198, the AGENTS.md size budget);
AGENTS.md keeps the rule in one sentence and points here.

`first-customers` (added 2026-10-24) is the strategy layer over the third-party
`copywriting` skill — the same layering as `github-voice` over
`verify-before-filing`: first-customers owns the 0→1 sales LOOP (stage
diagnosis, VoC research, positioning, offer/pricing, page architecture,
channels, activation, funnel metrics); `copywriting` owns the page PROSE once
structure and messaging are set. "Page architecture" is the 2026-10-24
wording: page assembly has been `offer-page`'s since 2026-11-10 (next
section).

- **Scope inventory.** Added 2026-10-24 as SKILL.md + 8 references (~1,400
  lines); depth wave 2 the same day added the page-teardown mode, the worked
  example, the cold-outreach + waitlist-email references and the
  launch-checklist + copy-brief assets. That inventory left AGENTS.md in the
  T177 pass (2026-12-04) without landing here; the full lists are the
  CHANGELOG entries "Added (2026-10-24 — first-customers: the 0→1 online
  sales playbook)" and "Changed (2026-10-24 — first-customers depth +
  verify-hygiene wave 2)". The copy-brief moved to `offer-page/assets/` on
  2026-11-10 (next section).
- **The dangling `offers` pointer.** `copywriting`'s description ends "For
  the offer underneath the copy (bonuses, guarantees, value framing), see
  offers" — a sibling skill that was never installed;
  `first-customers/references/offer-and-pricing.md` is the de-facto answer to
  that pointer, so do not author a separate `offers/` skill without first
  reconciling with it (the 2026-11-29 decision not to install the sibling is
  under "Growth & Sales stack" above). Checked 2026-12-05: no `offers`
  directory in the repo or in `~/.agents/skills/`.
- **Neighbours `website-launch` and `product-launch-video`.** first-customers
  disambiguates against `website-launch` (docs-site deployment) and
  `product-launch-video` (promo video asset) because it is the broader
  funnel. Direction, checked 2026-12-05: first-customers' description and
  its Related skills section name both, while neither `website-launch/` nor
  the installed third-party `product-launch-video` names first-customers (the
  only hits under `website-launch/` are trigger-eval artifacts). AGENTS.md
  §5.5 worded it the other way round ("those two reference it, not vice
  versa") until this pass; its sentence now carries the checked direction.
- **Sourcing doctrine.** Sources are pinned inline; the payments reference
  carries a verify-before-relying note (re-verify before advising a vendor).
  The detail is the first-customers bullet under "Growth & Sales stack"
  above.
- Session records (archived):
  `docs/status/archived/2026-10-24_17-28_first-customers-session-full-status-self-review.md`,
  `docs/status/archived/2026-10-24_17-57_first-customers-depth-verify-hygiene-evals.md`,
  `docs/status/archived/2026-10-24_18-49_first-customers-wave2-full-status-self-review.md`
  and `docs/status/archived/2026-10-24_first-customers-skill-research-and-authoring.md`.

## offer-page — the page-layer split out of first-customers (moved from AGENTS §5.5, T198)

Moved from AGENTS.md §5.5 on 2026-12-04 (T198, the AGENTS.md size budget);
AGENTS.md keeps the rule in one sentence and points here.

`offer-page` (added 2026-11-10) splits the page layer OUT of first-customers,
making the Growth & Sales stack three layers: first-customers (strategy: what
to sell, to whom, at what price) → offer-page (page assembly: 9-section arc,
cut list, voice gates, page QA, page audit) → copywriting (third-party;
line-level prose via offer-page's copy-brief).

- **Page knowledge has exactly ONE owner.** The anatomy and the copy-brief
  were git-mv'd into `offer-page/` the day the skill was added (`bb6059f`):
  `first-customers/references/sales-page-anatomy.md` →
  `offer-page/references/page-anatomy.md` and
  `first-customers/assets/copy-brief.md` → `offer-page/assets/copy-brief.md`.
- **Hand off BY SKILL NAME, never by cross-skill file path.** Per-skill
  installs make `../offer-page/...` dangle — the same rule as the
  html-report-kit vendoring (AGENTS §5.9). first-customers Step 4 and its
  page-teardown mode name the skill (checked 2026-12-04: neither skill
  carries a `../offer-page/` or `../first-customers/` path outside `evals/`).
- **Both descriptions disambiguate two-way.** first-customers routes
  page-build and teardown requests to offer-page; offer-page routes missing
  offer, positioning, and proof inputs back to first-customers.
- **Sourcing doctrine.** Every conversion number traces to a named primary or
  carries an explicit unverified/secondary marker; the ledger and the
  corrected "+68%" CTA myth live in the skill's references — the offer-page
  bullet under "Growth & Sales stack" above carries the detail.
- Session record: `docs/status/2026-11-10_01-01_offer-page-self-review-and-status.md`
  and the CHANGELOG entry "Added (2026-11-10 — offer-page skill ...)".

## design-to-code — engineering layer under frontend-design (moved from AGENTS §5.5, T198)

Moved from AGENTS.md §5.5 on 2026-12-04 (T198, the AGENTS.md size budget);
AGENTS.md keeps the two rules in one sentence and points here.

`design-to-code` (added 2026-11-03) is the engineering layer under the
third-party `frontend-design` skill: frontend-design owns aesthetic direction
and ends where code begins; design-to-code owns the bridge — token encoding
(`@theme` vs `:root`, promote criteria), the utility-first abstraction ladder,
Tailwind v4 mechanics (verified against the official docs, with a
verification-status table), and quality-floor audits.

- **The disambiguation is one-way by necessity.** `frontend-design` and
  `modern-web-guidance` are upstream-owned (AGENTS §5.10) and cannot name it
  back; `website-launch` and `html-report-kit` scopes don't collide.
  design-to-code's own description names all four neighbours (checked
  2026-12-04: neither installed upstream skill mentions `design-to-code`).
- **"Install, don't wrap" (T62; the canon is that section of
  `how-to-write-skills/SKILL.md`).** Nothing from frontend-design's SKILL.md
  is restated — every section adds mechanics that file does not contain.
- Session record:
  `docs/status/2026-11-03_20-39_design-to-code-skill-and-frontend-design-upstream-refresh.md`
  and the CHANGELOG entry "Added (2026-11-03 — design-to-code skill ...)".

## census-digest integration — graph, seams, and the corpus script (2026-12-03; detail kept here per the AGENTS.md size budget)

`census-digest` (added 2026-11-21) is the only skill in this repo whose unit
of work is the fleet, not one repo: it reads every `docs/DOMAIN_LANGUAGE.md`
under `~/projects`. Until 2026-12-03 it was linked to nothing — no skill
named it, it named no skill by name ("HARVEST", "the fleet's styled-report
convention"), it had no `README.md` row, and its term probe could not run.
Every edge below is tier 1 (hand off BY SKILL NAME; per-skill installs make
`../census-digest/...` dangle) and is pinned in the cross-skill handoff
guard (`scripts/check-skills.sh`, the `handoffs` array; the census ↔
docs-health, census ↔ stack-selection, and review-skill edges both ways).
AGENTS.md §5.5 lists the same edges as one sentence and points here —
condensed 2026-12-05 (T198, the AGENTS.md size budget), which dropped its
"(integrated 2026-12-03)" date because this section already carries it.

| Edge                              | What flows                                                                                                                                                                                                                               | Where it is written                                                              |
| --------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| `docs-health` → census            | one repo's glossary vs the fleet: "do other repos use this term?" routes away from docs-health                                                                                                                                           | docs-health "Which mode?" table, last row                                        |
| census → `docs-health` HARVEST    | the report's forward items; HARVEST's default scan is `docs/status/` and the report is HTML under `docs/research/`, so the census skill itself names it as the source (census-digest Phase 4). HARVEST's own selection rule is unchanged | census-digest Phase 4                                                            |
| `stack-selection` → census        | Phase 1's third adoption signal: a library whose terms the fleet's glossaries inherit                                                                                                                                                    | stack-selection Phase 1, last bullet                                             |
| census → `stack-selection`        | the report's "vocabulary supply chain" section, kept in every report as the stable target for that citation                                                                                                                              | census-digest Phase 4                                                            |
| `naming-review` → census          | a contested name (`Finding` vs `Issue`): `scripts/census.sh terms --list` counts the glossaries per candidate                                                                                                                            | naming-review Domain Alignment + Related Skills                                  |
| `architecture-review` → census    | the same probe behind a domain-alignment finding                                                                                                                                                                                         | review-methodology.md → Domain alignment check, step 3; SKILL.md Related Skills  |
| `data-model-review` → census      | before redesigning identity, money, time, deletion, or error types, read the fleet report's matching sections; a deviation is a Decision Log entry                                                                                       | data-model-review Step 4                                                         |
| `architecture-deepening` → census | glossary missing, scaffold, or silent: `duplicates` says whether the file is a byte-identical copy, `terms` says which name the fleet uses                                                                                               | architecture-deepening §0, §6, and the §7 hand-off table                         |
| census → `pareto-planning`        | more than a handful of recommendations → a follow-up plan (2026-11-21 precedent: M01–M26, executed the same day)                                                                                                                         | census-digest Phase 4                                                            |
| census → `html-report-kit`        | the report shell; editorial variant, because the 2026-11-21 report is Bauhaus Light and a series keeps its variant                                                                                                                       | kit guide `variant-assignments` row; vendored copy under `census-digest/assets/` |
| `collector-extraction` → census   | a new sibling repo's `docs/DOMAIN_LANGUAGE.md` joins the census by path, not by `meta` tag; a copied file lands in the md5 duplicate groups                                                                                              | collector-extraction extraction procedure, step 3                                |

### What the integration fixed, with the evidence

- **The term probe did not run.** Phase 3 of the first version said
  `rg -li '<term>' --include='DOMAIN_LANGUAGE.md' ~/projects`; ripgrep has no
  `--include` flag (verified 2026-12-03: exit 2, "unrecognized flag
  --include"). The corpus was also spelled three times (a `find` in Phase 1
  with five path excludes and `-maxdepth 4`, an `rg` with none in Phase 3, a
  parenthetical list), so two phases could count different file sets.
- **One corpus definition.** `census-digest/scripts/census.sh` (shfmt and
  shellcheck clean at full severity; `selftest` 26 checks since 2026-12-04,
  12 at the 2026-12-03 integration) owns it: `corpus` (file list), `stats`
  (files, top-level projects, repositories, bytes), `duplicates`
  (`N copies (<units>): ...` md5 groups, `--cross-repo`, `--since FILE`),
  `terms [--list] TERM...` (case-insensitive ripgrep regex; files, distinct
  top-level projects, and distinct repositories per term; zero is an answer),
  `history TERM` (when the term first appeared, per repository), `evidence`
  (every pass in one dated transcript). `--max-depth` defaults to 4 to stay
  comparable with the 2026-11-21 baseline; 9 glossaries sit deeper,
  `--max-depth 0` includes them.
- **The report named no kit.** "HTML per the fleet's styled-report
  convention" is now a vendored template link: `census-digest` is the 13th
  consumer in `scripts/sync-html-kit.sh --list` and has its
  `variant-assignments` row (`editorial`).
- **A false claim in `collector-extraction`.** It listed "census tooling"
  among the tag-reading queries (`meta list`, stack-selection). The census
  finds glossaries by path; the claim is removed and the real consequence
  stated.
- **No README row.** `census-digest` had a `FEATURES.md` row but no
  `README.md` inventory row (check 14 gates FEATURES only).

### 2026-12-03 script re-measure (depth-4 corpus) — corrected 2026-12-04, see the next section

`files=251 projects=236 bytes=3278412` at 22:55 CET (250 / 235 at 22:10 the
same evening — the fleet gains glossaries while a session runs, so stamp
every count with its time; raw output:
`census-digest/evals/remeasure-2026-12-03.txt`) (`projects` = distinct
top-level directories; the 2026-11-21 "169 unique projects" counted unique
docs after folding duplicates — different units, do not subtract). Duplicates:
6 groups /
22 paths — a 12-copy group of the unfilled DDD scaffold (project name still
`.`; `CV/primitives`, `CreditReformBilanzampel/core`,
`auto-deduplicate/test-go-project`, `cqrs-htmx/usermgmt`,
`cqrs-htmx-w3/usermgmt`, `games/KeyCountdown`,
`go-composable-business-types/examples`, `go-output/graph`,
`project-dependency-graph/graph`, `project-dependency-graph/renderer`,
`templates/github-issue-graph`, `templates/repo-validation`) plus five pairs
(`GoReleaser-Wizard` + `-plan`, `cqrs-htmx` + `-w3`, `crm-stage-reasons` +
`2`, `go-cqrs-lite` + `-issues`, `project-discovery-sdk` + `-rel`). Probes:
`Finding` 54 files, `branded` 68, `idempoten` 36,
`CQRS|event.sourcing|event-sourced` 66, the anti-language header regex 33
files. Not a re-census: single-pattern rows with no reader pass; the standing
numbers in `census-digest/SKILL.md` are what a real re-census must explain.

### 2026-12-04 correction: a fleet path is not a repository

The paragraph above counted top-level directories and read six of its seven
md5 groups as duplicate debt. They are not: `GoReleaser-Wizard-plan`,
`cqrs-htmx-w3`, `crm-stage-reasons`, `crm-stage-reasons2`, `crm-stage-cities`,
`crm-stage-hays`, `go-cqrs-lite-issues`, and `project-discovery-sdk-rel` are
git worktrees (`git rev-parse --git-common-dir` resolves each to its main
checkout's `.git`), so "five pairs plus a triple" is five repositories and a
six-repository group seen twice or three times. Only the scaffold group spans
repositories: 13 copies in 10. Consequences, all in the script now:

- Every pass reports `repos` (git common dir; a directory outside git is its
  own). `projects` stays for comparability; consumers cite `files=` and
  `repos=`. The inflation was real: 239 projects are 231 repositories, the
  anti-language header is in 35 files but 28 repositories, `idempoten` in 38
  files but 31.
- `duplicates` labels each group `(same repository, K checkouts)` or
  `(R repositories)`; `--cross-repo` keeps only the second kind;
  `--since <prior capture>` prints only groups that capture lacks and counts
  the ones it lost (against the 2026-11-21 capture: 7 new, 5 gone).
- `history TERM` dates, per repository, the first commit whose glossary
  matched — the mechanical answer to "explain every delta". Run on the
  anti-language header it settles T176: of 28 repositories, 5 carried the
  header before the census (the baseline's count was right and counted the
  same header class), 19 added it on 2026-11-22 in the writing wave, one on
  the census day, three were created with it afterwards
  (`census-digest/evals/anti-language-delta-2026-12-04.txt`).
- `evidence [TERM...]` writes the whole re-measure as one dated transcript;
  `census-digest/evals/remeasure-2026-12-04.txt` is the first.
- The scaffold copies are May–June 2026 boilerplate in nested modules,
  templates, an example module, a test fixture and two plain projects, older
  than the census and outside its depth-3 corpus — not new debt, and not one
  bulk-fill job (`census-digest/evals/duplicates-delta-2026-12-04.txt`).

### Deliberately not linked

`go-modularize`, `full-code-review`, `brutal-self-review`, `how-to-golang`,
`library-deep-dive`, and `status-report` have no glossary touchpoint; a
handoff there would be noise. They reach the census through its description
(trigger phrases "shared vocabulary", "adoption map"), which is the
integration surface for every skill without a seam. `docs-health`'s
description sits at about 1,023 characters, so its side of the
disambiguation lives in the body ("Which mode?" table), not the description.

## library-deep-dive: the libs sweep v2 (2026-12-27)

`library-deep-dive` sweeps a whole project by import fact (sweep v2, live since
2026-12-27). Tiers: A, a library the project imports, gets a full report with a
capability coverage ledger; B, not imported but a tested signal fires or the
project's `STACK.md` declares it, gets the should-we-use adoption case; C gets
a stub of at most 44 lines, script-written, so the inventory stays complete
without prose debt. 35 entries are named (32 prompt libraries plus
`httputil/server_timing`, `httputil/endpoints`, `go-appkit/appshell`); other
`lib`-tagged libraries get one index line. Every report carries the
`libs-report/v1` header contract (20 keys, six stamped by the script):
[report-contract](../library-deep-dive/references/report-contract.md). One
script owns the mechanics, [`../library-deep-dive/scripts/libs.sh`](../library-deep-dive/scripts/libs.sh)
(`triage`, `stub`, `brief`, `fresh`, `check`, `index`, `rollup`; `--self-test`:
607 ok lines); the signals it tests are tabulated in
[adopt-when](../library-deep-dive/references/adopt-when.md), the multi-project
run in [fleet-run](../library-deep-dive/references/fleet-run.md). Reports
render through `html-report-kit` (the kit's variant table carries two rows for
this skill: the editorial deep dive and the dark generated index), and the
citation gate ships once in the kit itself
(`html-report-kit/scripts/check-report-citations.sh`, run by check 21 of
`scripts/check-skills.sh`), so consumer projects no longer keep private copies
(their retirement is TODO_LIST T243). The `index` command builds the report
index at `docs/review/libs/index.html` inside each swept project.

Pilot, measured 2026-12-27 on business-networking: 35 contract reports (28
stubs, 7 written reports), 0 invalid, 0 legacy, 470 of 470 unique citations
resolve; `fresh --plan` reads 30 FRESH and 2 STALE-LIB after two days.

Handoffs (per-skill installs make `../<skill>/...` paths dangle, so these go
by skill name): `stack-selection` is the two-way SELECT stage of the
dependency-lifecycle chain and this skill is its AUDIT stage; `how-to-golang`
owns policy; `go-ecosystem-upgrade` owns the upgrade stage; a library request
the sweep proposes is filed through `verify-before-filing` (the diagnosis
gate) and `github-voice` (the prose); `library-policy` (its own repository) is
the scanner that will carry the triage facts.

The library-policy slice (plan P17 to P26), state 2026-12-27: P17 done (banner
off stdout for machine formats), P18 done (first-party inventory from `meta`:
80 lib-tagged repositories, 441 module roots), P19 done (import table per
nested `go.mod`, `--show-first-party-imports`), P20 written (version lag and
unused sibling sub-modules as findings), its spec suite being made green; P21
to P26 open. TODO_LIST rows T240 and T241 carry the repo-side and the
scanner-side status.

## jj-fork-pr-workflow: the PR-body skeleton defers to github-voice (moved from AGENTS §5.5, 2026-12-27)

Moved from AGENTS.md §5.5 on 2026-12-27 (the AGENTS.md size budget); AGENTS.md
keeps the pair rule in one sentence and points here. The moved sentence:

Its Phase 3 writes the PR body but hands the prose to `github-voice`: the
PR-body skeleton has exactly one owner (`github-voice/references/voice-profile.md`
§5), and the skill and its `references/charmbracelet.md` defer to it by skill
name instead of restating it.

## github-voice: the raw corpus lives outside the repo (moved from AGENTS §5.5, 2026-12-27)

Moved from AGENTS.md §5.5 on 2026-12-27 (the AGENTS.md size budget). The moved
sentence:

Its raw corpus lives OUTSIDE the repo at `~/.cache/github-voice-corpus/`
(refreshable via its `scripts/`, rate-limit aware) — the repo carries only the
distilled profile, and the GitHub-API findings live only in its corpus
collector.
