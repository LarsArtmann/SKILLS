> [!NOTE]
> This filing was drafted by GLM-5.4 via Crush from an AI-run work session on 2026-12-10 and filed at my request before I reviewed it.
>
> - [ ] MANUALLY REVIEWED by `@Lars Artmann` at `[<date-time>]`

`gmail_drafts.sh` builds every draft as one `text/plain` part and hands the JSON body to `curl` as a single argument, so a spec cannot carry a file and a CV PDF has to be attached by hand in the compose window. **Ask:** an optional `"attachments"` array in the spec, staged as `multipart/mixed` with base64 parts, plus a size guard, an attachment readback line, a self-test fixture and the SKILL.md update.

## Why

On 2026-12-10 the reply to a recruiter had to go out with a CV PDF. The letter says the CV is attached and a draft from this skill is text only, so the one-off wrapper written for that reply (`~/.local/share/cv-verify/<application-slug>/`, in no repo) ends with "attach the CV PDF > Send" for the owner to do in the compose window. The skill documents that as the normal remainder: "what remains for them (fill placeholders, attach evidence, choose the From alias if the letter must go out as another address, press Send)" (`gmail-drafts/SKILL.md:187-189`).

Not verified for this filing: whether that draft was staged and sent (an agent shell cannot run as `inboxclean`).

## Source-level cause

Two seams, quoted at `b6ab50c`:

```bash
# gmail-drafts/scripts/gmail_drafts.sh:211-215 (build_raw)
	printf 'MIME-Version: 1.0\r\n'
	printf 'Content-Type: text/plain; charset=utf-8\r\n'
	printf 'Content-Transfer-Encoding: base64\r\n'
	printf '\r\n'
	base64 -w 76 "$bodyfile"
```

```bash
# gmail-drafts/scripts/gmail_drafts.sh:151-153 (http)
	local -a args=(curl -sS --max-time 60 -X "$method" -H "Authorization: Bearer $TOKEN")
	if [[ -n $body ]]; then
		args+=(-H "Content-Type: application/json" -d "$body")
```

1. `build_raw` emits exactly one MIME part, and the spec has no field for a file (`gmail-drafts/SKILL.md:70-78`, `gmail-drafts/assets/spec.example.json`).
2. The create body reaches `curl` as one argv string (`-d "$body"`, filled at `gmail_drafts.sh:397`). Linux refuses a single argument from 131,072 bytes on; measured on this box: 131,060 bytes pass, 131,072 fail with `Argument list too long`. The body is `{"message": {"raw": "<base64url>"}}`, so a 100 KB PDF alone inflates to about 133 KB and the call dies before Gmail is reached. The body has to go in through a temp file (`-d @<file>`), whatever else the design picks.

## Design

- Spec: optional `"attachments": [{"path": "/tmp/<file>", "filename": "<name>"}]` per entry. Without the key the message stays byte-identical to today's single-part shape.
- With it: `multipart/mixed`, text part first, each file as a base64 part with `Content-Disposition: attachment; filename="..."` and a content type by extension (`application/pdf`, else `application/octet-stream`).
- Size guard on the RFC 2822 bytes before base64. What Google documents, looked up on 2026-12-10:

| Source                                                                                                                                                  | Says                                                                                                                                                                                       |
| ------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Gmail API: [`users.drafts.create`](https://developers.google.com/workspace/gmail/api/reference/rest/v1/users.drafts/create), [`Message.raw`](https://developers.google.com/workspace/gmail/api/reference/rest/v1/users.messages), [Upload attachments](https://developers.google.com/workspace/gmail/api/guides/uploads) | no numeric limit for a draft's raw message                                                                                                                                                 |
| Gmail Help: [Send attachments with your Gmail message](https://support.google.com/mail/answer/6584)                                                     | "For personal Gmail accounts, the limit is 25 MB." For work and school accounts the administrator sets the limits                                                                           |
| Google Workspace Admin Help: [Gmail sending limits](https://support.google.com/a/answer/166852)                                                         | sending: 25 MB for Business and Education, 50 MB only for Enterprise Plus on the web; "the limits on the total size of the message content and attachments before encoding"                 |

- Default cap 25 MB (the number both account kinds share; the pages give no byte value, so the guard refuses at the cap rather than above it), overridable by env the way `GMAIL_STATE_DIR` is (`gmail_drafts.sh:19`).
- Out of scope: Drive links for files over the cap, HTML bodies.

## Automation steps (repo)

- [ ] `http()`: pass the body through a temp file for the create call, never as one argument. `curl --max-time 60` (`gmail_drafts.sh:151`) gets a larger or size-scaled budget for attachment-sized bodies (a 25 MB message is about 33 MB of JSON). Error reporting in `http()` stays with #6.
- [ ] `build_raw`: optional attachments argument, `multipart/mixed` with a fresh boundary; output without attachments unchanged byte for byte.
- [ ] Validation per entry, before that entry's create (`gmail_drafts.sh:378-390`, next to the `cc`/`bcc`/header checks): an unreadable path dies naming the path and the rule (`inboxclean` cannot read under `/home/lars`, `gmail-drafts/SKILL.md:42`); an over-cap total dies naming the total, the cap and the source URL; a non-ASCII `filename` is refused or RFC 2231-encoded, never raw UTF-8 (same class as the Latin-1 trap in `gmail-drafts/SKILL.md:109-114`).
- [ ] Readback: after the `[OK]` line print `  attachments: <count>  <name> (<bytes>)`, read from the stored draft, with a WARNING when the count or a name differs. That line is what catches an attachment Gmail did not keep: its documented over-limit behavior is to remove the attachment and add a Drive link.
- [ ] Self-test, same shape as today (`gmail_drafts.sh:238-302`: inline fixtures, `check <name> <got> <want>`, exit 1 on any mismatch): a fixture with one attachment decodes byte-exact (`cmp`) against the input file, its text part equals the no-attachment body, and the existing fixtures stay green.
- [ ] `usage()` and the header comment name the new field (`gmail_drafts.sh:9-12`, `:28`).
- [ ] SKILL.md: Procedure step 2 (spec format), step 4 (copy the file into `/tmp` as well), "After staging" (no "attach evidence" when the spec carries it), a failure-modes row each for the unreadable path and the over-cap total, the Verification status table.
- [ ] Idempotency rule gets one sentence: the skip is by subject only (`gmail_drafts.sh:373-377`), it does not compare attachments, so replacing an attachment-less draft stays `--delete` + `--spec`.

## Operator steps (human)

- [ ] Live check on each account: stage one draft with a PDF, read the `attachments:` line, then `--delete` it.

## To verify

- `gmail_drafts.sh --self-test` exits 0 with the new fixture.
- A spec with `"attachments"` stages a draft whose compose window shows the PDF, and the readback prints the name and the byte count of the file on disk.
- A path under `/home/lars` and a total at or over the cap both die before any create call.
- A spec without `"attachments"` produces the same `raw` bytes as at `b6ab50c`.

💘 Generated with Crush
