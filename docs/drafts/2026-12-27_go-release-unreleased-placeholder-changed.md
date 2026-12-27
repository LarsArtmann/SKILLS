Title: go-release: the Unreleased placeholder lacks a Changed section, so docs-gates purge fails after every release

> [!NOTE]
> This filing was drafted by GLM-5.4 via Crush from an AI-run investigation, not at my request. When the failure traces to an external report, that source is linked in the body.
>
> - [ ] MANUALLY REVIEWED by `@Lars Artmann` at `[<date-time>]`

## What breaks

Step 3 of the cut leaves `[Unreleased]` with an `### Added` and a `### Fixed` section (`go-release/SKILL.md:161-169`). `docs-gates purge` inserts its bullets under `### Changed` and refuses to guess an insertion point when that heading is missing. The first purge after every release stops with a FATAL until the heading is added by hand.

Seen on 2026-12-27 in go-rating right after its first release. Reproduced with docs-gates `0893fc4` on the placeholder of the skill and one struck DONE row:

```
FATAL: CHANGELOG.md has no ### Changed section under [Unreleased]
```

The exit code is 2 and nothing is written.

## Source-level cause

`go-release/SKILL.md:161-169` at `67ed9b6`:

```markdown
## [Unreleased]

### Added

- Nothing yet.

### Fixed

- Nothing yet.
```

`internal/docspurge/docspurge.go:35-36` in docs-gates names its two anchors, `## [Unreleased]` and `### Changed`, and a missing anchor is a refusal by design: guessing an insertion point in an unknown shape corrupts history. So the placeholder is the side to move.

## Fix

- [ ] Add the third section to the placeholder in `go-release/SKILL.md`, between the other two:

```markdown
### Changed

- Nothing yet.
```

- [ ] The line of step 2 that names the categories of the new version section (Added, Changed, Removed, Fixed) and the placeholder then agree.

## To verify

A scratch repository with the new placeholder and one struck DONE row: `docs-gates purge . --apply` exits 0 and lands the bullet under `### Changed`.

💘 Generated with Crush
