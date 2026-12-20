> [!NOTE]
> This filing was drafted by GLM-5.4 via Crush from an AI-run work session on 2026-12-10 and filed at my request before I reviewed it.
>
> - [ ] MANUALLY REVIEWED by `@Lars Artmann` at `[<date-time>]`

A threaded reply through `gmail-drafts` costs two `sudo -u inboxclean` runs plus `In-Reply-To`, `References` and the `Re:` subject copied into the spec by hand, and nothing checks that the thread lives in the mailbox being written to. **Ask:** fold the export, derive and stage flow, proven once in a one-off wrapper, into the skill as a helper with offline fixtures and a SKILL.md section, and put the personal account's address into the terrain table.

## Why

Today's path for a reply into an existing thread:

1. The owner runs `gmail_eml_export.sh` (`gmail-drafts/SKILL.md:174-178`).
2. The listing prints `from`, `to` and `msg-id` but no `References` (`gmail-drafts/scripts/gmail_eml_export.sh:306-310`), so the agent opens the `.eml` and types `In-Reply-To`, `References` and the `Re:` subject into the spec (`gmail-drafts/SKILL.md:74-77`).
3. The owner runs `gmail_drafts.sh` (`gmail-drafts/SKILL.md:90-93`).

Both scripts print `account mailbox: <address>` before the first write (`gmail_drafts.sh:347-348`, `gmail_eml_export.sh:263-264`), but comparing it with the intended mailbox is left to the reader, and for `--account main` the skill gives no address to compare against: the Personal account row whose mailbox cell reads `main`, while the work row carries its address (`gmail-drafts/SKILL.md:36-37`). The 2026-11-12 session hit exactly that: a draft was nearly staged into a mailbox that was not the intended one, caught only by a profile check inside that session's own script (CV repo, private: `docs/status/2026-11-12_16-09_systemnix-devops-cv-uplift-application.md`, section d, item 3).

On 2026-12-10 a one-off wrapper outside the repos ran the three steps as one owner-run command for a reply to a recruiter (`~/.local/share/cv-verify/<application-slug>/`). Its offline fixture suite passes here: 6 scenarios, 21 checks. Not verified for this filing: a live run of the wrapper against the API.

## Source-level cause

The skill has the pieces and no connection between them, quoted at `b6ab50c`:

```bash
# gmail-drafts/scripts/gmail_drafts.sh:386,392,395 (from and headers are read from the spec, never derived)
	from=$(jq -r ".[$i].from // \"\"" "$SPEC")
	jq -r ".[$i].headers // {} | to_entries[] | \"\(.key): \(.value | tostring)\"" "$SPEC" >"$hdrfile"
	raw=$(build_raw "$to" "$cc" "$bcc" "$subject" "$bodyfile" "$from" "$hdrfile")
```

```bash
# gmail-drafts/scripts/gmail_eml_export.sh:307-309 (listing stops at msg-id)
	echo "    from: $(rfc2047_decode "$(extract_header "$msgfile" From)")"
	echo "    to:   $(rfc2047_decode "$(extract_header "$msgfile" To)")"
	echo "    msg-id: $(extract_header "$msgfile" Message-ID)"
```

## Design

What the wrapper does, generalized (its sender domain and base subject are hardcoded; the skill's version takes them as arguments):

| Step     | Behavior                                                                                                                                                                                                                              |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Export   | `gmail_eml_export.sh --account <a> --query 'from:<sender domain> after:<date>' --outdir /tmp/<slug>-eml`, read-only. The `account mailbox:` line of its output is the mailbox for the steps below                                     |
| Abort    | No exported mail from the sender: exit 3, "the thread is not in this mailbox, rerun with the other account", nothing staged. Sender present but no mail with the base subject: exit 4                                                 |
| Parent   | The newest mail by `Date` that carries the base subject; headers RFC 2047-decoded                                                                                                                                                     |
| Subject  | `Re:` plus a space, then the base subject, reply prefixes stripped (`Re:`, `AW:`, `WG:`, `FW:`, ...), so an `AW:` thread continues as `Re:` plus a space                                                                              |
| Headers  | `In-Reply-To` = the parent's `Message-ID`; `References` = the parent's `References` + its `Message-ID`                                                                                                                                |
| `from`   | The one address the parent was sent to, when it differs from the mailbox: the send-as alias the recipient wrote to. Left out when it equals the mailbox or the spec already sets `from`                                               |
| Register | The spec carries `body_formal` and `body_informal`. Sie/Ihnen markers are counted against du/dir/dich markers in the recipient's own words only (text above the first quoted mail, HTML stripped); one body survives. Formal on a tie |
| Re-run   | Unchanged: the drafter skips by subject (`gmail_drafts.sh:373-377`)                                                                                                                                                                   |

## Automation steps (repo)

- [ ] Helper `scripts/gmail_fill_headers.sh <eml-dir> <spec> <mailbox> --from-domain <d> --subject <s>`: bash and self-contained like the two scripts (the repo converted its Python away on 2026-10-11), reusing their `extract_header` and `rfc2047_decode` shape. Runs as the normal user, offline, no token.
- [ ] It rewrites the spec to `to`, `from`, `subject`, `headers`, `body`, leaves it mode 644 (`inboxclean` has to read it) and prints what it derived: reply subject, `in-reply-to`, number of `References` ids, the address the recipient wrote to against the mailbox, the alias chosen, the register with both marker counts.
- [ ] A wrapper chains export, helper and stage, so the owner runs one command. Sender domain, base subject, account and spec path are the only inputs.
- [ ] `--self-test` for the helper with the wrapper's scenarios as inline fixtures: the newest thread mail wins over a newer unrelated one; `AW:` subject; a multipart mail with informal text above a formal quote gives Du; an HTML-only formal mail whose quote carries du-text gives Sie; recipient equals mailbox gives no `from`; a single-id `References`; no mail from the sender exits 3; the sender with another subject only exits 4; an empty export exits 3; a rerun leaves the spec unchanged.
- [ ] SKILL.md: the rule "Threaded replies" (`gmail-drafts/SKILL.md:130-135`) points at the helper, "Verify the mailbox line first" (`:127-129`) names the abort as the proof, and the export section shows the one-command form.

## Operator steps (human)

- [ ] Terrain table: put the personal account's address into the `main` row (`gmail-drafts/SKILL.md:37`), or decide that it stays out of a public repo and name the place the expected address is read from instead.
- [ ] One live run of the folded helper on a real thread, then `--delete` the draft.

## To verify

- The helper's `--self-test` exits 0; both existing self-tests stay green.
- A thread that exists only in the other mailbox stops the run before `drafts.create`, with the "nothing was staged" line.
- The staged draft opens inside the original conversation in Gmail and in an external client (headers, not subject grouping).
- A mail whose sender used `du` stages the informal body; quoted formal text below it does not flip it.

💘 Generated with Crush
