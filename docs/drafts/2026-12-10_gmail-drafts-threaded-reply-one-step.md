> [!NOTE]
> This filing was drafted by GLM-5.4 via Crush from an AI-run work session on 2026-12-10 and filed at my request before I reviewed it.
>
> - [ ] MANUALLY REVIEWED by `@Lars Artmann` at `[<date-time>]`

A threaded reply through `gmail-drafts` costs two owner-run `sudo -u inboxclean` steps plus a `Re:` subject, `In-Reply-To` and `References` copied into the spec by hand (`gmail-drafts/SKILL.md:130-135`), and nothing checks that the thread lives in the mailbox being staged into. **Ask:** fold a one-off wrapper's design into the skill as a documented helper with offline fixtures and a SKILL.md section, and put the personal account's address into the terrain table.

Related: #7 (attachments) and #9 (pre-flight probe, paste fallback, grant-state row). New here: the link between exporter and drafter, the abort on a wrong mailbox, the send-as alias, the register, the `main` row.

## Why

The documented flow for a reply into an existing conversation, at `49ab806`:

1. the owner runs `gmail_eml_export.sh` (`gmail-drafts/SKILL.md:174-178`), the first `sudo` step
2. the agent reads the parent's `Message-ID` and types `In-Reply-To` / `References` into the spec (`:74-77`); the listing prints `from:`, `to:` and `msg-id:` and no `References` (`gmail-drafts/scripts/gmail_eml_export.sh:307-309`), so that header is read in the `.eml`
3. the owner runs `gmail_drafts.sh --spec` (`:90-93`), the second `sudo` step

What stays open on that path:

- **Wrong mailbox.** The two steps take `--account` independently and nothing compares them; the check is a human reading `account mailbox:` (`:127-129`; printed at `gmail_drafts.sh:347-348` and `gmail_eml_export.sh:263-264`). The terrain table gives no reference value for `main`: the `Personal account` row carries the key alone (`:37`), while the `work` row carries its address (`:36`). Lived on 2026-11-12: a draft was one profile check away from a mailbox that was not the intended one (CV repo status note of that day, item "Wrong-mailbox near-miss"; the repo is private, not linked).
- **Send-as alias.** The skill documents the `from` field (`:136-140`), not where its value comes from.
- **Register.** A German reply has to match the sender's Sie or Du; the body is fixed when the spec is written and no step looks at the incoming mail.

On 2026-12-10 a one-off wrapper outside this repo ran the steps as one owner-run command for a recruiter reply: a bash wrapper, a spec builder that writes `body_formal` and `body_informal` beside `body`, a stdlib-Python helper that rewrites the spec, and a fixture test. The wrapper is private (it hardcodes one correspondent); nothing of it is quoted here. Its fixture test, run offline for this filing: 21 checks over 6 scenarios, `ALL-PASS`. Not verified: a live run. The export step stopped on both accounts (#9), so the staging leg and the register detection are proven by the fixtures only.

## Source-level cause

`gmail-drafts/scripts/` ships the exporter and the drafter with no link between them: every reply-specific fact (which mailbox, which parent, which alias, which register) travels by hand from one script's output into the other's input file. Pinned at `49ab806`:

```bash
// gmail-drafts/scripts/gmail_drafts.sh:386,392,394-395 — from, headers and one body are read from the spec, never derived
	from=$(jq -r ".[$i].from // \"\"" "$SPEC")
	jq -r ".[$i].headers // {} | to_entries[] | \"\(.key): \(.value | tostring)\"" "$SPEC" >"$hdrfile"
	jq -j ".[$i].body // \"\"" "$SPEC" >"$bodyfile"
	raw=$(build_raw "$to" "$cc" "$bcc" "$subject" "$bodyfile" "$from" "$hdrfile")
```

```bash
// gmail-drafts/scripts/gmail_eml_export.sh:307-309 — the listing stops at msg-id
		echo "    from: $(rfc2047_decode "$(extract_header "$msgfile" From)")"
		echo "    to:   $(rfc2047_decode "$(extract_header "$msgfile" To)")"
		echo "    msg-id: $(extract_header "$msgfile" Message-ID)"
```

## Design

What the wrapper does, with its hardcoded sender domain and base subject turned into arguments:

| Step    | Behavior                                                                                                                                                                                                                                                                                                        |
| ------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Export  | `gmail_eml_export.sh --account <a> --query 'from:<sender domain> after:<date>' --outdir /tmp/<slug>-eml`, read-only; the `account mailbox:` line of its output is the mailbox for the steps below                                                                                                               |
| Abort   | No exported mail from the sender: exit 3, "The thread is not in this mailbox: rerun with the other account. Nothing was staged." Sender present, no mail with the base subject: exit 4                                                                                                                          |
| Parent  | The newest mail by `Date` from the sender that carries the base subject; headers RFC 2047-decoded                                                                                                                                                                                                               |
| Subject | `Re:` followed by a space, then the base subject; reply prefixes stripped (`Re:`, `AW:`, `WG:`, `TR:`, `FW:`, `FWD:`), so an `AW:` thread continues as `Re:`                                                                                                                                                    |
| Headers | `In-Reply-To` = the parent's `Message-ID`; `References` = the parent's `References` + its `Message-ID`                                                                                                                                                                                                          |
| `from`  | The one address the parent was sent to, when it differs from the mailbox and the spec sets no `from`                                                                                                                                                                                                            |
| Body    | The spec carries `body_formal` and `body_informal`. Sie/Ihnen/`Ihr*` markers are counted against du/dir/dich/`dein*` markers in the sender's own words only (text above the first quoted mail, HTML stripped). Informal wins with 2 or more markers and the lead, otherwise formal. One body survives as `body` |
| Re-run  | Unchanged: the drafter skips by subject (`gmail_drafts.sh:373-377`)                                                                                                                                                                                                                                             |

The helper is offline and tokenless: it runs as the normal user and only rewrites the spec (mode 644, which `inboxclean` has to read). The probe (#9), the export and the staging stay the scripts' own calls under `sudo -u inboxclean`, inside one owner-run wrapper.

## Automation steps (repo)

- [ ] a documented helper in `gmail-drafts/scripts/`, `<eml-dir> <spec> <mailbox> --from-domain <d> --subject <s>`: rewrites the spec to `to`, `from`, `subject`, `headers`, `body` and prints what it derived (reply subject, `in-reply-to`, number of `References` ids, the address the sender wrote to against the mailbox, the alias chosen, the register with both marker counts)
- [ ] exit 3 for "no mail from the sender" and exit 4 for "sender mail, other subject"; both print "Nothing was staged" and leave the spec untouched
- [ ] a wrapper that chains probe (#9), export, helper and stage, so the owner runs one command with one account argument
- [ ] offline fixture tests next to the two `--self-test`s, with synthetic specs (the one-off's tests copy a private one): the newest thread mail wins over a newer unrelated one; `AW:` subject; a multipart mail with informal text above a formal quote gives Du; an HTML-only formal mail whose quote carries du-text gives Sie; recipient equals mailbox gives no `from`; a single-id `References`; an RFC 2047-encoded subject and display name (the one-off's fixtures carry none); no mail from the sender exits 3; the sender with another subject only exits 4; an empty export exits 3; a rerun leaves the spec unchanged
- [ ] `gmail-drafts/SKILL.md`: a "Threaded reply in one step" section; the rule at `:130-135` points at it, "Verify the mailbox line first" (`:127-129`) names the abort as the proof, and the export section (`:174-178`) shows the one-command form

## Operator steps (human)

- [ ] terrain table: the personal account's address into the `main` row (`:37`), or it stays out of this public repo and the row names the place the expected address is read from instead (owner decision; the address is not in this issue)
- [ ] decide the helper's language: Python 3 stdlib as prototyped (`email.policy.default` decodes the headers and walks multipart and HTML bodies; a new runtime next to the bash-only requirement line, `gmail_drafts.sh:20`), or a bash port that reuses `extract_header` and `rfc2047_decode`
- [ ] one live run of the folded helper on a real thread, then `--delete` the draft

## To verify

- the helper's fixture tests exit 0; both `--self-test`s still pass (state at `49ab806`: they do)
- a thread that exists only in the other mailbox stops the run before `drafts.create`, with the "Nothing was staged" line and an untouched spec
- the mailbox that holds it: the draft sits inside the original conversation in Gmail and in an external client (headers, not subject grouping); the `[OK]` line and the `in-reply-to:` readback (`gmail_drafts.sh:409-415`) show the parent's id
- a second run prints `SKIP (subject exists as draft <id>)` (`gmail_drafts.sh:373-376`)
- a mail whose sender used `du` stages the informal body; quoted formal text below it does not flip it

💘 Generated with Crush
