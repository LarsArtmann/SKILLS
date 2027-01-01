---
name: gmail-drafts
description: >-
  Use WHEN the user asks to stage emails as reviewable Gmail drafts — "put
  this as a draft in my Gmail / work account", "stage these emails as
  drafts", "create a Gmail draft for me to review", "draft this in Gmail
  via InboxClean", or wants case-file letters loaded into Gmail before
  sending. Also triggers when a staged draft shows mojibake (Ã³, Ä™) in its
  subject, or when asked which InboxClean surface can create drafts. The
  skill stages server-side drafts (never sent) via the Gmail drafts API
  using InboxClean's OAuth grants, handles the sudo -u inboxclean handoff,
  RFC 2047 header encoding, idempotent staging, and verification. Also
  covers exporting sent/received messages as forensic .eml files (read-only,
  "export the emails", "archive as .eml", "evidence layer") via
  scripts/gmail_eml_export.sh. NOT for sending email — drafts only; sending
  stays a human act.
metadata:
  tags: gmail, email, drafts, inboxclean
---

# Stage Gmail Drafts via InboxClean

Put finished letters into Lars's Gmail as **server-side drafts** — reviewable
and editable on every device, **never sent**. Sending stays a human act.

## When this is the right tool

The user wants drafts staged ("put this as a draft in my work account",
"stage the emails in Gmail for me to review") — not sent. If the user asks to
actually send mail, stop: this skill never sends.

## Terrain (verify before acting, paths drift)

| Fact                                   | Value                                                                                                                                                                                                                                                                                                                                             |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Work account                           | `lars@helpless.ai` (Google Workspace)                                                                                                                                                                                                                                                                                                             |
| Personal account                       | `main` — the address is deliberately not in this public repo (owner decision, #10); the probe's `mailbox:` line is the ground truth, and `reply.sh` compares the export against it automatically                                                                                                                                                  |
| Grant state (2026-12-10, dated per #9) | `work` refreshes, but the shared per-user quota `429`s under sibling load; `main` failed at the token refresh with the cause suppressed — the scripts now surface the endpoint body and the transport diagnostic (2026-12-31, #6/#9). The `main` address is deliberately not in this public repo; the probe's `mailbox:` line is the ground truth |
| OAuth grant files                      | `/var/lib/inboxclean/token[-work].json` + `credentials[-work].json`                                                                                                                                                                                                                                                                               |
| File permissions                       | mode 600, owned by the `inboxclean` system user                                                                                                                                                                                                                                                                                                   |
| InboxClean web (8099)                  | `POST /compose` **sends** — there is no draft route                                                                                                                                                                                                                                                                                               |
| InboxClean MCP mode                    | read-only v1 — `create_draft` is not exposed                                                                                                                                                                                                                                                                                                      |
| `/home/lars` perms                     | mode 750, ACL mask `---` — `inboxclean` CANNOT read under `/home/lars`; the script and spec must be staged in `/tmp`                                                                                                                                                                                                                              |

Consequence: an agent shell (user `lars`) **cannot read the OAuth tokens**,
and `sudo` is banned in agent shells anyway. The only clean draft path is the
Gmail API (`users.drafts.create`) using InboxClean's grant, executed **as the
`inboxclean` user** via a one-liner the user runs. Do not try to work around
the permission boundary — it is deliberate systemd hardening.

## Procedure

1. **Prepare the letters.** If a legal case repo is in play, start from its
   `drafts/` files (they are the reviewed, cited versions). Fill obvious
   placeholders (name, date); leave personal data placeholders (`[ADRES]`,
   `[IBAN]`) for the user to complete in the compose window. Standing client
   rule (2026-10-04): every outgoing email is **bilingual — English first,
   then the recipient's local language** (PL in Poland, DE in Germany) and
   **ends with the fixed signature block** (see `assets/spec.example.json`).
   No "language-prevails" preamble on unilateral notices — that clause is
   reserved for agreements (ugoda, settlements).

   ```text
   Mit freundlichen Grüßen | Best regards,
   Lars Artmann
   CEO of Artmann Holding GmbH & Artmann Technologies GmbH
   Tech-Consultant for over a decade.

   Tel: +49 173 155 9729 | +1 (408) 475-7593
   ```
2. **Probe the account first (`--probe`).** One token refresh + one profile GET, one verdict line, NOTHING staged or exported (2026-12-31, #9) — the cheap pre-flight before any staging or export call:

   ```bash
   cp /home/lars/projects/SKILLS/gmail-drafts/scripts/gmail_drafts.sh /tmp/gmail_drafts.sh
   sudo -u inboxclean /tmp/gmail_drafts.sh --account work --probe
   ```

   Healthy prints `mailbox: <address> — probe OK`. Blocked prints the cause and exits 1: a `429` carries the Retry-After timestamp converted to LOCAL time; a refresh refusal names the endpoint body (e.g. `invalid_grant`); a transport failure carries curl's own diagnostic line. Run it once per account before the staging one-liner below, and before the export one-liner in the `.eml` section.
3. **Write a spec file** `/tmp/gmail-drafts-spec-<case-slug>.json` (UNIQUE per staging wave, e.g. `-pea-inquiry`, `-glovo-letters`; the stem should match the persistent home's file stem): a JSON array of
   `{"to": "...", "cc": ["..."], "subject": "...", "body": "..."}` objects.
   `cc`/`bcc` are optional arrays; optional `"from": "..."` bakes a send-as
   alias into the draft (post-create readback warns if Gmail stored a different
   From - check the alias); optional `"headers": {"In-Reply-To": "...",
   "References": "..."}` makes the draft a true threaded reply (values must be
   single-line; get the parent Message-ID/References via
   `scripts/gmail_eml_export.sh`). Optional "attachments": [{"path":
   "/tmp/cv.pdf", "filename": "cv.pdf"}] turns the draft into multipart/mixed
   (2026-12-31, #7): paths must be readable by `inboxclean` (stage files in
   `/tmp` — under `/home/lars` they are unreadable), filenames plain ASCII
   (RFC 2231 is not built), and the WHOLE message is size-checked against the
   25 MB Gmail limit BEFORE the first create — a refusal names the entry, the
   bytes and the over-limit amount, so nothing is half-staged. Subjects are
   bilingual too (`EN subject / PL subject`).
4. **Syntax-check the script and the spec** (no bytecode, no root needed):

   ```bash
   bash -n /home/lars/projects/SKILLS/gmail-drafts/scripts/gmail_drafts.sh && jq empty /tmp/gmail-drafts-spec-<case-slug>.json && echo OK
   ```

5. **Hand the user the one-liner** (never run it yourself). The script and the
   spec must live in `/tmp` — `inboxclean` cannot traverse `/home/lars`
   (mode 750, ACL mask `---`; verified 2026-10-04), so referencing the repo
   copy directly fails with `Permission denied`:

   ```bash
   cp /home/lars/projects/SKILLS/gmail-drafts/scripts/gmail_drafts.sh /tmp/gmail_drafts.sh
   sudo -u inboxclean /tmp/gmail_drafts.sh --account work --spec /tmp/gmail-drafts-spec-<case-slug>.json
   ```

   NEVER reuse one fixed spec filename across waves: sibling sessions stage drafts on this box CONCURRENTLY, and a second write to the shared name silently replaces the first session's unsent spec (2026-11-10 CV session: the fixed-name design was flagged by the owner after two sessions used the identical path on the same day).
   `--account main` targets the personal mailbox. Useful companions:
   `--list` (draft id + subject), `--delete <id>...` (remove a staged draft).
   `--delete` and `--spec` combine in one run (deletes first, then stages) —
   the standard replace-stale-drafts flow. **Crash recovery:** `/tmp` is volatile;
   after a reboot re-`cp` the script and re-stage the spec from its persistent home
   (e.g. the case repo's `drafts/*-email-spec.json`) before handing over the one-liner.
6. **Read the output back.** Every created draft must print
   `[OK] <draftId> -> <recipient> :: '<subject>'` with the subject rendered
   correctly. Any `[MOJIBAKE!]` or `Ã`/`Ä` in the subject means the header
   encoding rule below was violated — delete the draft and fix before restaging.

## Rules earned the hard way (2026-10-04, case-glovo staging)

- **RFC 2047-encode non-ASCII headers.** The bundled builder
  (`rfc2047_encode` in `scripts/gmail_drafts.sh`) handles this; never hand-roll
  a `Subject:` line. Raw UTF-8 in a hand-rolled header: Gmail's
  raw parser reads those bytes as Latin-1 and the draft subject displays as
  `dowodÃ³w`. The body is safe once `charset=utf-8` is declared; headers are
  the trap.
- **`drafts.get` returns no `raw` field.** Fetch bytes via
  `messages/{id}?format=raw` instead — otherwise `KeyError: 'raw'` crashes
  verification mid-run.
- **`drafts.delete` answers `204 No Content`.** Never `json.loads` an empty
  response body; treat empty as `{}`.
- **The OAuth grant is read-only.** Refresh the access token in memory, never
  write the token files back, never print tokens or client secrets. The
  running InboxClean service owns those files' lifecycle.
- **Probe before every networked step (`--probe`); `--list` is NOT free.** The probe is one token refresh + one profile GET with one verdict line and nothing written; `--list` lists the drafts AND fetches each one's raw message — 3+ Gmail calls for a single existing draft (2026-12-31, #9). Run the probe once per account before staging AND before exporting; a `429` answer names the Retry-After timestamp converted to LOCAL time by the script itself — wait past it, then rerun unchanged (2026-11-10).
- **Idempotency by subject.** Skip creation when a draft with the same subject
  exists; reruns must not duplicate. Deleting before recreating a changed
  draft is explicit (`--delete`).
- **Verify the mailbox line first.** The script prints the account's address
  via `getProfile` before creating anything — confirm the drafts are landing
  in the intended mailbox. The one-step wrapper makes this mechanical: a
  thread that exists only in the OTHER mailbox stops the run with exit 3 and
  "Nothing was staged" before `drafts.create` is ever called.
- **Threaded replies**: run the one-step wrapper (section "Threaded reply in
  one step") — it derives the headers instead of hand-copying them and
  aborts on the wrong mailbox. Manual fallback (multi-entry waves, or when
  the wrapper does not fit): `In-Reply-To` = the parent's `Message-ID`;
  `References` = the parent's `References` + its `Message-ID`. Export the
  parent via `gmail_eml_export.sh` first — Gmail web UI pastes never show
  `Message-ID`. Same subject + `In-Reply-To` lands the draft in the original
  conversation; subject alone also groups in Gmail, but external clients rely
  on the headers.
- **Bake `from` when it matters** (legal sends, alias discipline): the spec's
  `from` field writes the header into the draft server-side, so the compose
  window cannot be sent from the wrong identity by a missed From-selector
  click. The `[OK]` line's `from:` readback is the verification - a WARNING
  there means Gmail rejected the alias and defaulted.
- **Never read a silent exit as failure — export and look.** The wrapper used
  to end its per-entry loop on a bare `[[ -n $stored_irt ]] && echo ...`, which
  fails under `set -e` whenever the spec carries no extra headers: the draft was
  created, printed `[OK] <id>`, and the run still exited 1. Fixed 2026-11-12
  (case-fuehrerschein-ersatz spent a day believing staging had failed while
  draft `r-8045025745069890554` sat in the mailbox). If a run looks ambiguous,
  `gmail_eml_export.sh --query 'in:drafts subject:(...)'` and read the body —
  that is also how you prove WHICH version is staged before replacing it.

## Failure modes

| Symptom                                                                       | Cause / fix                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| ----------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `... transport failure (curl exit N): curl: (N) ...`                          | Network problem at one API call (DNS, route, TLS) — the scripts die FAST with curl's own diagnostic (2026-12-31, #6; before, a dead resolver surfaced as `token refresh returned no access_token` and cost two runs a code read). Fix the network and re-run the SAME command unchanged                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| `attachment not readable (...)` / `must be plain ASCII` / `message too large` | Pass-A refusals, ALL before the first `drafts.create` (2026-12-31, #7): the attachment path is unreadable to `inboxclean` (stage the file in `/tmp` next to the spec, mode 644 — under `/home/lars` it is unreadable), the filename carries non-ASCII characters (rename it; RFC 2231 filenames are not built), or the whole RFC 2822 message exceeds the 25 MB limit (shrink an attachment; the limit applies BEFORE base64 encoding). Nothing is half-staged: the whole spec is validated, then — and only then — staged entry by entry (idempotency by subject still applies)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| `Permission denied` reading token file                                        | Script run as `lars` — must run via `sudo -u inboxclean` one-liner                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| `Permission denied` reading the script/spec                                   | Script or spec referenced under `/home/lars` — `inboxclean` cannot traverse it; stage both in `/tmp` first                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| `KeyError: 'raw'`                                                             | Used `drafts.get` for bytes — use `messages/{id}?format=raw`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Subject shows `Ã³`/`Ä™`                                                       | Raw UTF-8 headers — restage via the bundled `rfc2047_encode` builder, never a hand-rolled Subject line                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| `400` from drafts.create                                                      | Base64 not URL-safe or message not RFC 2822 — use the bundled builder                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| `401 invalid_grant`                                                           | Token expired/revoked (testing-mode tokens die after 7 days) — see the auth runbook in `SystemNix/modules/nixos/services/inboxclean.nix`; re-auth needs the user's browser                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| `429` User-rate limit exceeded (Retry-After in the error body)                | Gmail per-user quota, SHARED by everything API-active on the same mailbox: sibling sessions staging drafts AND the InboxClean timers running on the account (verified 2026-11-10 on the CV box: `inboxclean-canary-metrics` every ~2 min + `inboxclean-sync` every 30 min via `systemctl list-timers`), so a one-off create keeps colliding with a saturated window. The script renders the Retry-After timestamp in LOCAL time beside the error (2026-12-31, #6) — wait past it, then rerun the SAME command unchanged: staging is idempotent by subject, so a partial run needs no cleanup. Pre-probe with `--probe` (one call) before staging batches — `--list` is 3+ calls, not free (2026-11-10 CV session: first staging attempt died 429 after sibling sessions had staged several drafts into the same mailbox the same morning). `scripts/gmail_drafts_backoff.py` is a one-off, not a general tool: one hardcoded draft; it rewrites the token file against the read-only-grant rule. Copy only its `api()` 429 retry loop (needs sudo access, unlike the sh handoff) |
| Fixed shared `/tmp/gmail-drafts-spec.json` across waves                       | Cross-session CLOBBER: the next session's spec write silently replaces an unsent earlier spec under the name everyone copies from the template. Use `-<case-slug>`-suffixed names, keep the persistent-home stem identical, and `jq empty` the /tmp copy immediately before handing off the one-liner                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| `404 notFound` on `--delete`                                                  | Gmail **rotated the draft id**: heavy in-window editing re-saves the draft under a NEW id and the old entity vanishes. Recover the current id from the `SKIP (subject exists as draft <id>)` line or `--list`; have the user close the open compose window first (open windows re-save zombie drafts), then `--delete` the CURRENT id (2026-10-28, case-fuehrerschein-ersatz: `r3436467442618789518` → `r940217367725733071`)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Transient `5xx` or connection error mid-run                                   | Both shell scripts make **one attempt per API call, no automatic retries** (documented 2026-11-24; unlike the github-voice corpus collectors, which pace and retry). `http()` aborts the run on the first 4xx/5xx. Re-run the same command unchanged: staging is idempotent by subject (use `--list` to confirm what survived) and the `.eml` export is read-only. No bundled script retries a `5xx` or a connection error; for a `429`, the loop to copy is named in the row above                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |

## Blocked API path (paste-ready fallback, 2026-12-31 #9)

When the probe refuses (429 window, transport down, grant broken) and the mail
cannot wait for the wait-then-rerun: the text already exists in the spec — lift
it out and let the owner paste it into the thread's Reply by hand. Two commands,
no API:

```bash
jq -r '.[0].body' /tmp/gmail-drafts-spec-<case-slug>.json > /tmp/gmail-drafts-body.txt
wl-copy < /tmp/gmail-drafts-body.txt   # owner's own shell, then Ctrl+V into Reply
```

Under a deadline the paste-ready text goes FIRST and the API draft second —
but a manually sent reply makes the later draft moot, so decide which path
actually happened and note it in the case timeline.

What the manual path redoes BY HAND (an API draft would have carried them): the
thread headers (Reply inside the conversation sets `In-Reply-To`/`References`),
the `from` alias (choose the sender in the compose window), and attachments
(stage them in the compose window; #7 adds script support).

## Exporting messages as .eml (forensic evidence layer)

`scripts/gmail_eml_export.sh` is the read-only sibling of the drafter: it
searches Gmail and writes each match's full RFC822 raw form (`format=raw`,
complete DKIM/ARC headers) as a mode-644 `.eml`, printing per-message
sha256 for the evidence chain. Same permission terrain and same one-liner
handoff (stage in `/tmp` first — `inboxclean` cannot read under
`/home/lars`):

```bash
cp /home/lars/projects/SKILLS/gmail-drafts/scripts/gmail_eml_export.sh /tmp/
sudo -u inboxclean /tmp/gmail_eml_export.sh --account work --probe
sudo -u inboxclean /tmp/gmail_eml_export.sh --account work --outdir /tmp/glovo-eml
# custom queries: --query 'from:x.com after:2026/10/04' (repeatable)
```

The probe runs first — it is the export's first networked step, so a blocked
account stops there (2026-12-31, #9). For a REPLY, do not run the export by
hand: `scripts/reply.sh` chains probe → export → spec rewrite → stage as one
owner-run command (section "Threaded reply in one step"). After the user runs
it: review the printed listing (mailbox line first),
`cp` chosen files into the case `evidence/` folder, append their sha256 to
`evidence/SHA256SUMS.txt`, add evidence-log rows, and run the case gates.
The `.eml` bytes are the exported evidence — never reformat them.

## Threaded reply in one step (2026-12-31, #10)

A reply into an existing conversation used to cost two owner-run `sudo` steps
plus hand-copied `Re:`/`In-Reply-To`/`References` — and nothing checked that
the thread lives in the mailbox being staged into. `scripts/reply.sh` chains
the whole loop; the owner runs ONE command (never an agent shell):

```bash
/home/lars/projects/SKILLS/gmail-drafts/scripts/reply.sh \
  --account work --spec /tmp/gmail-drafts-spec-<case-slug>-reply.json \
  --from-domain <sender-domain> --subject <base subject> [--after 2026/12/01]
```

The spec is the usual single-entry JSON, but the body may carry BOTH register
variants — `body_formal` and `body_informal` — and everything reply-specific is
derived, not hand-copied:

1. **probe** — the one-call pre-flight of procedure step 2; a blocked account
   stops here.
2. **export** — read-only `gmail_eml_export.sh` for `from:<sender-domain>`.
3. **spec rewrite** — `scripts/reply_spec.go` (offline, tokenless,
   stdlib-only single-file Go — this repo converted its Python script assets
   to Go on 2026-10-11, so the helper is Go too; runs via `go run`) picks the
   newest mail from the sender that carries the base subject and rewrites the
   spec: `to` = the sender, `subject` = `Re: <base>` (reply prefixes
   `Re:/AW:/WG:/TR:/FW:/FWD:` stripped, so an `AW:` thread continues as
   `Re:`), `In-Reply-To`/`References` from the parent, `from` = the alias the
   parent was addressed to when it differs from the mailbox, and `body` =
   `body_formal` or `body_informal` by the sender's register. It prints every
   derived fact: reply subject, in-reply-to, references count, the address
   the sender wrote to against the mailbox, the alias chosen, the register
   with both marker counts, which body survived.
4. **stage** — the usual drafter run; idempotent by subject on a rerun.

Aborts BEFORE anything is staged: no mail from the sender in the export (incl.
an empty export) → exit 3, "The thread is not in this mailbox: rerun with the
other account. Nothing was staged."; sender mail present but none carries the
base subject → exit 4. The spec is left untouched in both cases — that abort
IS the wrong-mailbox check: the "Verify the mailbox line first" rule below is
enforced by the tooling now, not just by a human reading the mailbox line.

Register rule: the sender's own words only — text above the first quoted-mail
marker (`On ... wrote:` / `Am ... schrieb` / `-----Ursprüngliche
Nachricht-----` / header-line blocks), `>` lines excluded, HTML stripped. The
Sie-family markers (`sie`, `ihnen`, `ihr*`) count against the du-family
(`du`, `dir`, `dich`, `dein*`); informal wins with 2 or more markers AND the
lead, otherwise formal. The staged body is always the operator's
`body_formal`/`body_informal` text — the incoming mail is only read, never
staged. Fixture-tested offline by `reply_spec.go self-test` (the issue's ten
scenarios: newest-thread-wins, `AW:` subject, informal lead above a formal
quote, HTML-only formal, recipient==mailbox, single-id References, RFC 2047
subject and display name, exit 3 empty export, exit 4 other subject, rerun
leaves the spec unchanged).

## After staging

Report to the user: mailbox used, per-draft `[OK]` lines with subjects, the
`attachments:` readback line when the spec carried files (name + byte count
from the STORED message — the proof of what Gmail actually kept), and
what remains for them (fill placeholders, attach evidence, choose the From
alias if the letter must go out as another address, press Send). If a case
repo is involved, note the staged-drafts state in the case timeline so a
future session does not re-stage.

## Verification status

| Claim                                                                                                                                                                 | Status      | Source                                                                                                                                                                   |
| --------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| OAuth grants at `/var/lib/inboxclean/token[-work].json` (mode 600, `inboxclean` user)                                                                                 | ✅ Verified | `ls -l` on this machine (2026-11-12 repair session; paths re-checked in the terrain table above)                                                                         |
| `inboxclean` cannot read under `/home/lars` (mode 750, ACL mask `---`)                                                                                                | ✅ Verified | `getfacl /home/lars` on this machine (2026-11-12)                                                                                                                        |
| InboxClean web :8099 `POST /compose` sends; no draft route                                                                                                            | ✅ Verified | InboxClean source (owner project), checked 2026-10-04 staging session                                                                                                    |
| RFC 2047 encode/decode round-trips incl. chunked words + Q-form                                                                                                       | ✅ Verified | `gmail_drafts.sh --self-test` (no network; byte-exact fixtures, incl. trailing-newline body round-trip added 2026-11-22)                                                 |
| `attachments` multipart/mixed build, byte-identical attachment round-trip, readback from the STORED message, whole-spec size guard + refusals before the first create | ✅ Verified | `gmail_drafts.sh --self-test` offline fake-curl harness (direct build fixtures + full-run legs: unreadable path, non-ASCII filename, over-limit message; 2026-12-31, #7) |
| Gmail drafts API `users.drafts.create` raw+base64url format                                                                                                           | ✅ Verified | Gmail API docs + live staging runs (case-glovo, 2026-10-04; idempotent re-stage verified)                                                                                |
