# charmbracelet Contribution Conventions

Load this file when the contribution target is any `github.com/charmbracelet/*`
repository (`bubbletea`, `lipgloss`, `bubbles`, `wish`, `vhs`, `soft-serve`,
...). The org centralizes defaults in the [`charmbracelet/.github`](https://github.com/charmbracelet/.github)
meta-repo; individual repos can override, so re-check the target repo's
`CONTRIBUTING.md` and `.github/PULL_REQUEST_TEMPLATE.md` before filing.

> Raw-verified 2026-09-08 via the GitHub API against `charmbracelet/.github`
> CONTRIBUTING.md, the org-level `.github/PULL_REQUEST_TEMPLATE.md`, and
> `bubbletea` merge history. Individual repos can override the org defaults —
> re-check the target repo before filing.

## Convention summary

| Concern          | charmbracelet convention                                                                                                                                                                                        |
| ---------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Merge strategy   | **Squash and merge.** The PR title becomes the sole commit on `main`.                                                                                                                                           |
| Commit/PR title  | **Conventional Commits** required — `feat:`, `fix:`, `chore:`, `docs:`, `ci:` — explicitly requested "to make it easier to generate release notes".                                                             |
| DCO / CLA        | **None.** Instead: by contributing you assert 100% authorship and agree the content may be provided under the project's MIT license. `Signed-off-by` trailers are not required.                                 |
| PR template      | Org-level template is **two checkboxes** (read CONTRIBUTING.md; maintainer-approved Discussion for new features). No enforced body sections; GitHub auto-inserts it in repos without their own template.        |
| Evidence bar     | CONTRIBUTING requires tests or a minimal reproducible example to review changes; bug PRs need before/after repro steps. Run the repo's CI commands (`go test ./...`, `go vet ./...`, lint) and show the output. |
| Review readiness | Only mark "Ready for Review" when complete; failing CI without a request for help is assumed to be WIP.                                                                                                         |
| New features     | **Open a Discussion first.** Feature PRs without prior maintainer buy-in are discouraged.                                                                                                                       |
| CI state         | Failing CI is read as work-in-progress. A PR with red CI stalls silently — keep every PR rebased and green (the sync loop in SKILL.md Phase 4 exists for exactly this).                                         |
| Language         | Go (core libs). Some tooling (`vhs`) mixes Go + TypeScript.                                                                                                                                                     |

## Applying the jj fork workflow here

1. **Fork + clone** exactly as SKILL.md Phase 1
   (`gh repo fork charmbracelet/<repo> --clone=false`, `jj git clone
   --colocate`, add `upstream`, `jj git fetch --all-remotes`).
2. **Title the PR in Conventional Commits** — it will be squashed verbatim
   into history. One logical concern per PR; split with `jj split` if needed.
3. **Write the PR body** — the org template only contributes two
   checkboxes. Take the skeleton from the `github-voice` skill (`## Why` =
   the problem, `## What changed` = the fix, evidence under each: CONTRIBUTING
   asks for before/after repro steps on bug fixes). When passing
   `gh pr create --body` explicitly, include the checkboxes yourself — GitHub
   only auto-inserts the template for empty bodies. In this repo the prose
   stays heading-light when the PR is one paragraph long:

   ```markdown
   `bubbletea` re-renders the full view on every mouse move, causing visible
   flicker at high report rates. Before: `go run examples/mouse/main.go`,
   move the mouse, observe flicker. After this change: no flicker.

   Fix: skip the repaint when the rendered frame is byte-identical to the
   previous one (`renderer.flush()` now early-returns on unchanged output).

   - `go test ./...` — pass
   - `go vet ./...` — pass
   - `golangci-lint run` — pass

   - [x] I have read [`CONTRIBUTING.md`](https://github.com/charmbracelet/.github/blob/main/CONTRIBUTING.md).
   - [ ] I have created a discussion that was approved by a maintainer (for new features).
   ```

4. **Never merge main into the PR branch** to update it — under squash-merge
   that pollutes the squash. Rebase via the sync loop instead
   (SKILL.md Phase 4).
5. **After merge**, run Phase 5 cleanup: the change rebases to `empty()`,
   review, `jj abandon`, delete the bookmark, `jj git push --deleted`.

## charmbracelet-specific gotchas

- **Discussions gate for features.** If the user asks to "add feature X to
  bubbletea", surface the Discussion requirement BEFORE writing code — the
  PR may be closed unread otherwise.
- **Their CI is the arbiter.** Local green is necessary, not sufficient;
  after every sync-loop push, check `gh pr checks` (run it in the clone — it
  selects the PR for the current branch; `owner/repo` is not a valid
  argument to it).
- **Rendering/TTY code needs manual evidence.** For TUI-affecting changes,
  the PR body should include a reproducible manual check (which example
  program, what to observe) — automated tests rarely cover terminal
  rendering.
- **First-PR CI sits behind an approval gate.** A contributor's first PR
  to a repo shows "no checks reported" while the workflow run sits at
  `conclusion: action_required` in the Actions API — a maintainer must
  click "Approve and run workflows" before CI executes. Detect it before
  wondering why `gh pr checks` is silent:
  `gh api "repos/OWNER/REPO/actions/runs?head_sha=$SHA" --jq '.workflow_runs[] | {name,status,conclusion}'`.
  Nothing is actionable from the fork side; say so in the PR so nobody
  waits on green that cannot start. Verified live 2027-01-02 (fang#123,
  LarsArtmann's first fang PR).

## Capturing terminal evidence

The before/after screenshots a styling PR needs — the recipe proven live
2027-01-02 producing the fang#123 set:

1. **Capture through a pty, not a pipe.** Fang-style error handlers check
   `term.IsTerminal` and print plain text when stderr is a pipe:
   `script -qec 'env CLICOLOR_FORCE=1 ./example help xxx' /dev/null > out.ans`.
2. **Strip the noise the capture picks up** — terminal queries and
   shell-init lines: `sed -e 's/\x1b\]11;?\x7//g' -e 's/\x1b\[c//g' -e '/NOISE/d'`.
3. **Render with charm's freeze — NOT `nixpkgs#freeze`**, which is an
   unrelated Windows shellcode-loader package that shares the name. Run
   it from source: `GOFLAGS= go run github.com/charmbracelet/freeze@latest
   --execute '<cmd>' -o shot.png --window --padding 12 --margin 20 --font.size 14`.
4. **freeze kills children that exit nonzero** — wrap so the shell exits
   0: `--execute 'bash -c "<cmd>; true"'`.
5. **Host screenshots off the PR branch** — a sibling `*-assets` branch on
   the fork keeps the PR diff code-only; reference the images via
   `raw.githubusercontent.com/<owner>/<fork>/<assets-branch>/<path>`.
   jj refuses to snapshot new files over 1 MiB (see SKILL.md pitfalls).
