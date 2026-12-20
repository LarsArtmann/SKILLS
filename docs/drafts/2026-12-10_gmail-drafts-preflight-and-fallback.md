> [!NOTE]
> This filing was drafted by GLM-5.4 via Crush from an AI-run work session on 2026-12-10 and filed at my request before I reviewed it.
>
> - [ ] MANUALLY REVIEWED by `@Lars Artmann` at `[<date-time>]`

A blocked account shows up inside the run that needed it: a `429` dies with the raw error JSON and its UTC timestamp (`gmail-drafts/scripts/gmail_eml_export.sh:152-154`), a failed token refresh with a line that drops the cause (`:185-186`). **Ask:** a one-call pre-flight probe before any export or staging, a documented paste-ready fallback for a mail that cannot wait, and a dated grant-state row in the terrain table.

Related: #6 (transport diagnostics and the local-time rendering in `gmail_drafts.sh`) and #7 (attachments). New here: the probe as a step of its own, the fallback, the export script's refresh site, the terrain row.

## Symptom

Owner-run on 2026-12-10 at 11:48, four minutes into a ten-minute deadline. Lines as relayed from the session and not re-run for this filing (the scripts need the `inboxclean` user); the session log sits in a private repo and is not linked.

| Account           | Step                               | Output                                                                                            |
| ----------------- | ---------------------------------- | ------------------------------------------------------------------------------------------------- |
| personal (`main`) | first step, the export             | `ERROR: token refresh returned no access_token`                                                   |
| work              | token refresh OK, first Gmail call | `ERROR: Gmail API 429: ...` with `User-rate limit exceeded. Retry after 2026-12-10T11:04:50.638Z` |

- The retry time is UTC inside JSON. Local it is 12:04:50 CET, a 15-minute wait, and SKILL.md leaves the conversion to the reader (`gmail-drafts/SKILL.md:123` and `:160`, both "UTC!").
- The personal account's line names no cause.
- The mail could not wait, so the reply went out by hand from a plain body file, copied to the clipboard in the owner's own shell. SKILL.md names no such path: "After staging" (`:185-191`) starts from a staged draft.

## Root cause (source)

Pinned at `49ab806`.

```bash
// gmail-drafts/scripts/gmail_eml_export.sh:152-154 — every 4xx/5xx; the drafter's http() is the same at gmail_drafts.sh:159-161
	if ((code >= 400)); then
		die "Gmail API $code: ${resp:0:300}"
	fi
```

```bash
// gmail-drafts/scripts/gmail_eml_export.sh:181-186 — token refresh; the answer is never printed
	resp=$(curl -sS --max-time 60 -X POST -H "Content-Type: application/json" \
		-d "$(jq -n --arg id "$(jq -r .client_id <<<"$creds")" --arg secret "$(jq -r .client_secret <<<"$creds")" --arg rt "$token" \
			'{client_id: $id, client_secret: $secret, refresh_token: $rt, grant_type: "refresh_token"}')" \
		https://oauth2.googleapis.com/token)
	TOKEN=$(jq -r '.access_token // empty' <<<"$resp")
	[[ -n $TOKEN ]] || die "token refresh returned no access_token"
```

```bash
// gmail-drafts/scripts/gmail_drafts.sh:188-192 — the drafter refreshes through http()
	resp=$(http POST https://oauth2.googleapis.com/token \
		"$(jq -n --arg id "$(jq -r .client_id <<<"$creds")" --arg secret "$(jq -r .client_secret <<<"$creds")" --arg rt "$token" \
			'{client_id: $id, client_secret: $secret, refresh_token: $rt, grant_type: "refresh_token"}')")
	TOKEN=$(jq -r '.access_token // empty' <<<"$resp")
	[[ -n $TOKEN ]] || die "token refresh returned no access_token"
```

What the two sites print, reproduced offline at `49ab806`: each script ran with a stand-in `curl` that answers from files and with a synthetic state dir (no socket, no grant file touched).

| Answer given to the stand-in                        | `gmail_eml_export.sh`                                                | `gmail_drafts.sh --list`                                                                      |
| --------------------------------------------------- | -------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| token endpoint `401 {"error":"invalid_grant", ...}` | `ERROR: token refresh returned no access_token`; the body is dropped | `ERROR: Gmail API 401: {"error":"invalid_grant", ...}`                                        |
| profile `429`                                       | `ERROR: Gmail API 429: <body, first 300 characters>`                 | same                                                                                          |
| `curl` exits 6 at the token URL                     | curl's stderr line, exit 6, no `ERROR` line                          | curl's stderr line, then `ERROR: Gmail API: no HTTP status in response:` and that stderr text |

The run's first step is the export script, so the personal account's line is its `die` at `:186`: the token endpoint's answer carried no `access_token`, an OAuth error body or an empty one, and the answer was thrown away. #6 covers the drafter's site, where an answer of `400` or more is printed. In the same run a `200 {}` from the token endpoint made the drafter print `token refresh returned no access_token`.

Two gaps on the SKILL.md side:

- **The documented probe is neither one call nor placed before an export.** The pre-probe rule names `--list` and calls it free (`:123`), ahead of the create call only. `draft_subjects()` lists the drafts and fetches each one's raw message (`gmail_drafts.sh:225-232`): the stand-in's call log for one existing draft shows 3 Gmail calls beside the token refresh. The profile GET, the first Gmail call of both scripts (`gmail_drafts.sh:347`, `gmail_eml_export.sh:263`), is 1. Nothing tells the agent to probe before an export, which is the first networked step of a threaded reply (`:130-135`).
- **No fallback.** The text exists only inside the spec, and the skill never says how to lift it out when the API path is blocked.

## Design

1. **Pre-flight probe, one call.** A `--probe` mode in both scripts: token refresh plus `users.getProfile`, nothing else. One verdict line: `mailbox: <address>`, `429: retry after <local time>` or `token refresh failed: <cause>`; the last two exit non-zero. Run once per account before anything is exported or staged. The local-time rendering is #6's second ask and is not asked again here.
2. **Paste-ready fallback.** When the probe is blocked and the mail cannot wait, the text leaves through the spec the agent already wrote: `jq -r '.[0].body' <spec> > body.txt`, then the owner pastes it into the thread's Reply (`wl-copy < body.txt` in his own shell). SKILL.md names this path and what it does not carry over: the thread headers (Reply inside the conversation sets them), the `from` alias (choose the sender), attachments (#7). Under a deadline the paste-ready text goes first and the API draft second. Alternative to the documented `jq` line: a `--body-file <path>` flag on `gmail_drafts.sh` that returns before the token refresh (`:344-345`), so it runs as the normal user.
3. **Terrain row, dated.** Grant state on 2026-12-10: `work` refreshes, the API answers `429` under the shared per-user quota (`:160`); `main` fails at the refresh with `token refresh returned no access_token`, cause not shown (#6).

## Automation steps (repo)

- [ ] `--probe` in both scripts: token refresh and profile GET only, the three verdict lines, non-zero exit on a blocked account, nothing exported or staged
- [ ] the probe's `token refresh failed: <cause>` line needs the token endpoint's answer at the export script's site (`gmail_eml_export.sh:181-186`); #6 names the drafter's `http()` site only
- [ ] the verdict lines covered in `--self-test` (no network)
- [ ] SKILL.md: the probe as the first step of the procedure and of the export section (`:174-178`); `:123` stops calling `--list` free
- [ ] SKILL.md: a "Blocked API path" section with the two commands, what the manual path redoes by hand, and the deadline order
- [ ] SKILL.md terrain table: a dated grant-state row (`work` refreshes; `main` fails at the refresh, #6)

## Operator steps (human)

- [ ] run the probe once per account and confirm the terrain row from its output (agent shells cannot read the grants, `:44-48`)
- [ ] pick the fallback form: the documented `jq` line (no new code) or the `--body-file <path>` flag

## To verify

- `--probe` on a healthy account prints `mailbox: <address>` and leaves 1 Gmail call in the stand-in's log
- `--probe` on a `429` account prints the local retry time and exits non-zero
- `--probe` on the personal account prints the refresh cause and exits non-zero
- both `--self-test`s still pass (state at `49ab806`: they do)
- `jq -r '.[0].body' <spec>` equals the spec's `body` (checked on `assets/spec.example.json`: 365 bytes, plus the trailing newline `-r` adds)

💘 Generated with Crush
