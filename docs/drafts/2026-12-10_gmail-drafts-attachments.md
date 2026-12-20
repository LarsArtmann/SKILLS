> [!NOTE]
> This filing was drafted by GLM-5.4 via Crush from an AI-run work session on 2026-12-10 and filed at my request before I reviewed it.
>
> - [ ] MANUALLY REVIEWED by `@Lars Artmann` at `[<date-time>]`

TL;DR: `build_raw` writes exactly one `text/plain` part (`gmail-drafts/scripts/gmail_drafts.sh:212`), so a spec can stage text only and a file such as a CV PDF stays a manual step in the compose window. **Ask:** an optional `"attachments"` array that builds a `multipart/mixed` draft, plus a size guard, a self-test fixture, a readback line and the SKILL.md spec update.

## Why

A recruiter reply prepared on 2026-12-10 says in both of its language halves that the CV is attached. The skill can put only the text into the draft, so the file is always the human's step. The one-off wrapper built for that reply ends with `Next: Gmail > Drafts (<mailbox>) > attach the CV PDF > Send.`, and the skill's own hand-off list names the same step: "what remains for them (fill placeholders, attach evidence, choose the From alias if the letter must go out as another address, press Send)" (`gmail-drafts/SKILL.md:187-189`). `attach evidence` in that list is the same gap for case letters.

## Root cause (source)

One MIME part, hard-coded — pinned at `b6ab50c`:

```bash
# gmail-drafts/scripts/gmail_drafts.sh:211-215
printf 'MIME-Version: 1.0\r\n'
printf 'Content-Type: text/plain; charset=utf-8\r\n'
printf 'Content-Transfer-Encoding: base64\r\n'
printf '\r\n'
base64 -w 76 "$bodyfile"
```

Nothing else is read from disk: the per-entry loop takes `to`, `subject`, `cc`, `bcc`, `from`, `headers` and `body` (`gmail_drafts.sh:368-394`), and the documented spec format is `{"to", "cc"?, "bcc"?, "subject", "body", "from"?, "headers"?}` (`gmail_drafts.sh:9-12`, `gmail-drafts/SKILL.md:70-78`, `gmail-drafts/assets/spec.example.json`).

## Design

Optional `"attachments"` array on a spec entry:

```json
{
  "to": "...",
  "subject": "...",
  "body": "...",
  "attachments": [{ "path": "/tmp/cv.pdf", "filename": "cv.pdf" }]
}
```

- **No `attachments`, same bytes.** Absent or empty keeps today's single-part message byte for byte, so the existing self-test fixtures `raw has To` and `raw body intact` (`gmail_drafts.sh:274-276`) stay valid.
- **With attachments: `multipart/mixed`.** Part 1 is today's `text/plain; charset=utf-8` block; each file is one part with `Content-Type: application/pdf` (else `application/octet-stream`), `Content-Transfer-Encoding: base64`, `Content-Disposition: attachment; filename="<name>"`, `base64 -w 76`. The boundary must not occur inside any part.
- **Readable as `inboxclean`.** An `[[ -r ]]` check per path inside the script, which runs as `inboxclean`; a path under `/home/lars` fails there (`gmail-drafts/SKILL.md:42` and the row at `:155`), so the error names the rule: stage the file in `/tmp` next to the spec, as the spec itself must be (`gmail_drafts.sh:363`).
- **Size guard, measured before encoding.** The REST reference for `users.drafts.create` lists no size limit (https://developers.google.com/workspace/gmail/api/reference/rest/v1/users.drafts/create); Google's product documentation does:
  - personal accounts: "For personal Gmail accounts, the limit is 25 MB." (https://support.google.com/mail/answer/6584)
  - Workspace: 25 MB for Business and Education, "Up to 50 MB for Enterprise Plus and 25 MB for Enterprise Standard" (web version only), and "These values are the limits on the total size of the message content and attachments before encoding." (https://support.google.com/a/answer/166852)

  So: one named constant, default 25 MB, both URLs in the comment beside it, checked on the RFC 2822 message before the base64url step at `gmail_drafts.sh:217` (base64 grows the payload by 4/3, and the Workspace limit is defined before encoding). Checked for every entry before the first `drafts.create`: the loop stages entry by entry (`gmail_drafts.sh:367-397`), so a `die` at entry `i` leaves entries `0..i-1` staged. Over the limit the guard refuses and names the file; a Drive link is not something this script produces.
- **Readback from the stored message.** The create path already re-reads what Gmail stored to print the `from:` and `in-reply-to:` lines (`gmail_drafts.sh:400-415`); add an `attachments: 1 (cv.pdf, 123456 bytes)` line built from the stored `Content-Disposition` headers, so it proves what Gmail kept.
- **Idempotency unchanged.** Still by subject (`gmail_drafts.sh:373-377`); a changed file is `--delete` then re-stage, same as a changed body (`gmail-drafts/SKILL.md:124-126`).
- **Open:** non-ASCII file names. The skill's RFC 2047 rule covers headers (`gmail-drafts/SKILL.md:109-114`); `filename=` needs either RFC 2231 `filename*=` or a refusal with a clear message.

Out of scope: HTML body alternative (`multipart/alternative`), inline images, Drive-link upload.

## Automation steps (repo)

- [ ] `build_raw`: optional attachments argument, `multipart/mixed`; no attachments means byte-identical output; no new runtime dependency (`printf` + `base64`, requirements line `gmail_drafts.sh:20`)
- [ ] spec reader: accept `"attachments": [{"path", "filename"}]` with the array-type check `cc`/`bcc` get (`gmail_drafts.sh:378-383`) and a readability check that carries the `/tmp` hint
- [ ] size guard: named constant (25 MB, both doc URLs), whole-spec check before the first create; the message names entry, file and size
- [ ] readback: `attachments:` line from the stored raw message
- [ ] `self_test` (`gmail_drafts.sh:238-302`): one small attachment, then `multipart/mixed` and the `Content-Disposition` name are present and the attachment bytes are `cmp`-equal to the fixture; plus a refusal fixture each for the size guard and an unreadable path
- [ ] `gmail-drafts/SKILL.md`: spec format in Procedure step 2 (`:70-78`), "After staging" (`:187-189`), a failure-modes row for the size guard; one `attachments` entry in `assets/spec.example.json`

## To verify

- `bash -n gmail-drafts/scripts/gmail_drafts.sh && gmail-drafts/scripts/gmail_drafts.sh --self-test` prints `gmail_drafts self-test: all passed` (state today at `b6ab50c`: passes)
- a spec without `attachments` yields the same stored raw message as before the change
- a staged draft opens in the compose window with the file attached, and the `attachments:` readback names it
- an over-limit spec is refused with nothing staged: `--list` shows no new draft
- an attachment path under `/home/lars` is refused with the `/tmp` hint, with nothing staged

💘 Generated with Crush
