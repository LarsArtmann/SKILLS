> [!NOTE]
> This filing was drafted by GLM-5.4 via Crush from an AI-run work session on 2026-12-10 and filed at my request before I reviewed it.
>
> - [ ] MANUALLY REVIEWED by `@Lars Artmann` at `[<date-time>]`

TL;DR: A threaded reply today takes two owner-run `sudo` steps and hand-copied headers (`gmail-drafts/SKILL.md:130-135`), and nothing proves the thread is in the mailbox being staged into. **Ask:** fold a one-off wrapper's design into the skill: one owner-run command that probes the API first, aborts before staging when the thread is not in the chosen mailbox, and derives the reply subject, the thread headers, the send-as alias and the Sie/Du body variant.

Related: #6 (masked transport diagnostics in `gmail_drafts.sh`). New here: the probe position, the export-script error site, the reply helper, the terrain rows.

## Why

The documented flow for a reply into an existing conversation:

1. the owner runs `gmail_eml_export.sh` (`gmail-drafts/SKILL.md:174-178`) — first `sudo -u inboxclean` step
2. the agent reads the parent's `Message-ID` and types `In-Reply-To` / `References` into the spec (`gmail-drafts/SKILL.md:74-77`: "get the parent Message-ID/References via `scripts/gmail_eml_export.sh`"); the listing prints `from:`, `to:` and `msg-id:` and no `References` line (`gmail-drafts/scripts/gmail_eml_export.sh:306-310`), so that header is looked up in the `.eml` file
3. the owner runs `gmail_drafts.sh --spec` (`gmail-drafts/SKILL.md:90-93`) — second `sudo` step

What stays open on that path:

- **Wrong mailbox.** The two steps take `--account` independently and nothing compares them; the check is a human reading `account mailbox:` (`gmail-drafts/SKILL.md:127-129`; printed at `gmail_drafts.sh:347-348` and `gmail_eml_export.sh:263-264`). The terrain table gives the agent no reference value for `main`: the row carries the key only (`gmail-drafts/SKILL.md:37`), the `work` row carries an address (`:36`). Lived on 2026-11-12: a draft was one profile check away from a mailbox that was not the intended one (CV repo, private: `docs/status/2026-11-12_16-09_systemnix-devops-cv-uplift-application.md`, section d item 3).
- **Send-as alias.** A recruiter writes to an alias; with `from` unset the compose window's From selector decides. The skill documents the field (`gmail-drafts/SKILL.md:136-140`), not where its value comes from.
- **Register.** A German reply has to match the sender's Sie or Du; the body is fixed when the spec is written and no step looks at the incoming mail.
- **A blocked API path is learned late and read raw.** The export is the first networked step, and its verdict is an error line — see below.

## Source-level cause

`gmail-drafts/scripts/` ships the drafter and the exporter with no glue between them: every reply-specific fact (which mailbox, which parent, which alias, which register) travels by hand from one script's output into the other's input file.

The two lines the 2026-12-10 owner-run hit (output as relayed from the session; not re-run for this filing), pinned at `b6ab50c`:

- `429` on the first Gmail call, the profile GET at `gmail_eml_export.sh:263`, through `http()`:

  ```bash
  # gmail-drafts/scripts/gmail_eml_export.sh:152-154
  if ((code >= 400)); then
      die "Gmail API $code: ${resp:0:300}"
  fi
  ```

  Answer as relayed: `429 User-rate limit exceeded. Retry after 2026-12-10T11:04:50.638Z`, wrapped by `die` as `ERROR: Gmail API 429: <first 300 characters of the body>`. The timestamp is there, as UTC (`Z`) inside JSON. At 11:50 CET it meant a 15-minute wait.

- token refresh failed on the personal account: `ERROR: token refresh returned no access_token`, from:

  ```bash
  # gmail-drafts/scripts/gmail_eml_export.sh:181-186
  resp=$(curl -sS --max-time 60 -X POST -H "Content-Type: application/json" \
      -d "<client id, secret, refresh token>" \
      https://oauth2.googleapis.com/token)
  TOKEN=$(jq -r '.access_token // empty' <<<"$resp")
  [[ -n $TOKEN ]] || die "token refresh returned no access_token"
  ```

  `$resp` is dropped. #6 tracks the transport masking in `gmail_drafts.sh`, where `curl` runs inside `http()`. This site behaves differently: `curl` sits in a plain assignment under `set -euo pipefail` (`gmail_eml_export.sh:20`), so a transport failure exits with curl's own code before the `die` line (checked offline with a stub standing in for `curl`, bash 5.3.20). Reaching the `die` means the token endpoint answered without an `access_token`: an OAuth error body or an empty answer (one candidate is the `401 invalid_grant` row at `gmail-drafts/SKILL.md:159`). None of it is printed.

## Design

The flow exists once as a throwaway wrapper outside this repo (2026-12-10, private copy on the CV box: a bash wrapper, a stdlib-Python helper, a fixture test). To fold in, parameterized by query, sender domain and base subject instead of the hardcoded values:

0. **Probe first.** One `users.getProfile` call (both scripts already make it their first Gmail call: `gmail_drafts.sh:347`, `gmail_eml_export.sh:263`), reported as one of three lines: `mailbox: <address>` (auth and quota OK), `429: retry after <local time>`, `token refresh failed: <cause>`. A blocked outcome exits non-zero before anything is exported and says that the manual path is next. The documented pre-probe `--list` (`gmail-drafts/SKILL.md:123`) works too but fetches the raw message of every existing draft (`gmail_drafts.sh:225-232`), so the profile GET is the smaller call. The local-time rendering of `Retry-After` is #6's second ask; new here is the position (before the export) and the verdict line.
1. **Export, read-only.** `gmail_eml_export.sh --account <a> --query <q>`, as today.
2. **Abort on a mailbox mismatch.** No exported mail from the sender, or sender mail with another subject: exit non-zero, print "Nothing was staged", leave the spec untouched.
3. **Derive from the newest parent mail** — headers RFC 2047-decoded by the parser, re-encoded for the draft by `rfc2047_encode` (`gmail_drafts.sh:52-64`):
   - subject: strip reply prefixes (`Re:`, `AW:`, …) iteratively, then `Re: <base>` — never `AW: Re:`
   - `In-Reply-To` = parent `Message-ID`; `References` = parent `References` + parent `Message-ID`
   - `from` = the single `To` address of that mail when it differs from the mailbox and the spec does not already set `from`
   - body: a spec may carry two variants, `body_formal` and `body_informal`; count informal (`du`, `dir`, `dich`, `dein*`) against formal (`Sie`, `Ihnen`, `Ihr*`) markers in the sender's own words only (everything from the first quoted block down is ignored) and write the winner into `body`, dropping both variant keys
4. **Stage** with `gmail_drafts.sh --spec`, as today. Idempotency stays by subject (`gmail_drafts.sh:373-377`), so a rerun of the whole step is a no-op.

The helper itself is offline (no network, no credentials); the probe, the export and the staging call are the scripts' own, run as `inboxclean`.

Open decision: language. The helper is Python 3 stdlib (`email.policy.default` does the header decoding and walks multipart and HTML bodies); the skill's scripts are deliberate bash ports of Python originals (`gmail_drafts.sh:3`, `gmail_eml_export.sh:3`) with a hand-rolled `rfc2047_decode`, and `gmail_drafts.sh:20` lists no Python.

Status of the throwaway version: 21 offline fixture checks, `ALL-PASS` on 2026-12-10. Fixtures to carry over: an informal newest mail with a formal quoted reply below it and an alias recipient; an HTML-only formal mail whose quoted part carries du-text; a formal mail to the mailbox address (no `from`); no mail from the sender (exit 3); sender mail with another subject (exit 4); empty export directory (exit 3); rerun leaves the spec unchanged. The 2026-12-10 live run stopped inside step 1 on both accounts (the two lines above), so its staging leg is proven by the fixtures only.

## Operator steps (human)

- [ ] one command instead of two: `bash /tmp/<case-slug>-stage-reply.sh <main|work>`, one `sudo` prompt; the probe line comes first
- [ ] open the draft: it sits inside the original conversation, From shows the alias the sender used, the German half uses the sender's register; then Send — drafts only, as ever

## Automation steps (repo)

- [ ] `gmail-drafts/scripts/`: a documented helper for steps 0-3 (parameters: account, query, sender domain, base subject, spec path)
- [ ] probe line: mailbox address, or `429` with the local retry time, or the token-refresh cause; non-zero exit before any export
- [ ] export-script token refresh: print the response body on failure instead of dropping it — sibling of #6's ask on the drafts script
- [ ] distinct exit codes for "no mail from the sender" and "sender mail, other subject"; both say "Nothing was staged"
- [ ] spec contract: optional `body_formal` / `body_informal` keys resolved into `body` by the helper; `gmail_drafts.sh` keeps reading `body` only (`gmail_drafts.sh:394`)
- [ ] offline fixture tests for the helper next to the two `--self-test`s (the fixtures listed under Design)
- [ ] `gmail-drafts/SKILL.md`: a "Threaded reply in one step" section; the rule at `:130-135` points at it
- [ ] `gmail-drafts/SKILL.md` terrain table: the `main` row (`:37`) gets the account's address (public repo; the value is deliberately not in this issue), plus a dated grant-status note for 2026-12-10: `work` refreshes and answers with `429` on the first call; `main` fails at the refresh with the masked message, cause not shown (#6)

## To verify

- fixture tests print `ALL-PASS`; `bash -n` and `--self-test` of both scripts still pass (state today at `b6ab50c`: both print `self-test: all passed`)
- `--account` set to the mailbox that does not hold the thread: non-zero exit, "Nothing was staged", `--list` unchanged
- the mailbox that holds it: the draft sits inside the original conversation in the Gmail UI; the `[OK]` line and the `in-reply-to:` readback (`gmail_drafts.sh:409-415`) show the parent's id; a second run prints `SKIP (subject exists as draft ...)`
- a blocked probe prints the local retry time or the refresh cause and exits before anything is exported
- sender on Sie picks `body_formal`, sender on Du picks `body_informal`, quoted opposite-register text is ignored — decided in the fixture tests, not by rewriting the spec

💘 Generated with Crush
