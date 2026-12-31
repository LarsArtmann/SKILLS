---
contract: libs-report/v1
module: github.com/larsartmann/go-sse
slug: go-sse
tier: B
verdict: NOT-ADOPTED
score_leveraged: 0
score_applicable: 4
lib_tag: v0.7.0
reviewed_at: 2026-12-23T23:25:25+01:00
issues: []
status: complete
---

Tier B adoption case: nextd does not import go-sse, so this file decides whether it should. Verified 2026-12-23 against go-sse v0.7.0: no `.go` file of the project names the module; it appears only as the `// indirect` require at `go.mod:84`.

## Bottom line

- Verdict: NOT-ADOPTED, because the old report's justification still holds: the hand roll is working and pinned by race-tested contract tests (`daemon_test.go:498-560`), the dependency law stands (`AGENTS.md:179`) and none of its triggers has fired. It stays the strongest adoption candidate of the audited five.
- Capabilities: 0 of 4 applicable rows are leveraged; the project hand-writes them (see The signal).
- Next step: ship the two no-dep stopgaps (capture the write error at `daemon.go:143`, reject a newline in `daemonEvent.Data` at `daemon.go:86`), adopt when a flip trigger fires.

## The signal

| Evidence                                              | file:line       | What the project hand-writes                                                                                                                                                                                                        |
| ----------------------------------------------------- | --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `w.Header().Set("Content-Type", "text/event-stream")` | `daemon.go:127` | the whole producer: the fan-out hub `eventHub` (`daemon.go:60-116`), the stream loop with headers, `: connected` and `retry: 5000` banners and per-event flush (`daemon.go:119-147`), the heartbeat publisher (`daemon.go:725-736`) |
| `req.Header.Set("Accept", "text/event-stream")`       | `watch.go:199`  | a hand-rolled client parser for nextd's own stream (`parseSSEStream`, `watch.go:37`); consumer-side, not counted by the adopt-when row (the parser half of go-sse lives in the separate `sseparse` module)                          |

## What the library would replace

Concern: Server-Sent Events: wire format, `Stream` connection, heartbeat, `Broadcaster` fan-out, reconnection replay.

- `NewBroadcaster` (`Broadcaster[T]`, `Subscribe`, `Broadcast`): replaces `eventHub` (`daemon.go:60-116`) with the same drop-on-full semantics; `WithBufferSize` keeps the per-subscriber cap at 16 (`daemon.go:38`).
- `NewStream` (`Stream.Send`, `Stream.Context`, `Stream.Close`): replaces `hub.serve` (`daemon.go:119-147`): headers and 200, mutex-serialized writes with flush, teardown on request context.
- `WriteEvent` (`Event`): replaces the hand frame at `daemon.go:143`: one `Write` per frame, multi-line `data:` splitting, `io.ErrShortWrite` on partial writes, all absent today.
- `Health` (`BroadcasterHealth`) and `OnDrop`: replace the hand-counted drop counter (`daemon.go:63`, `daemon.go:94`, `daemon.go:111-116`) that `/health` surfaces.

## Adopt when, never when

Adopt when: A handler sets `text/event-stream` (live tail, progress stream, notifications), a second concurrent client must see updates, or reconnects need replay. Here: the first two hold: `GET /events` sets the header (`daemon.go:127`) and fans out to every subscriber (`daemon.go:90-96`), and `nextd watch` is a second concurrent consumer (`watch.go:199`).

Never when: Polling every few seconds serves one reader, the project only consumes SSE as a client, or go-datastar, go-appkit/realtime or cqrs-htmx brings the transport. Here: none holds: the daemon is a producer (`daemon.go:119-147`), the only client reads nextd's own stream (`watch.go:193-213`), and cqrs-htmx serves the dashboard, not `/events` (`ui/ui.go:41-59`).

Covered by: go-datastar, go-appkit/realtime, go-health-dashboard, go-aichat/ssehub, cqrs-htmx; none covers the daemon path: cqrs-htmx is imported for the UI security chain only (`ui/ui.go:13`, `ui/ui.go:59`), which is also why go-sse sits in the module graph as `// indirect` (`go.mod:84`).

## Cost of adoption

- Modules to add: none: `github.com/larsartmann/go-sse v0.7.0` is already in the graph (`go.mod:84`) and every require of `go-sse/go.mod:5-9` is too (`go.mod:7`, `go.mod:57`, `go.mod:68`); adoption moves the module from the indirect to the direct require block.
- Code to change: `daemon.go:402` (register a go-sse handler instead of `p.hub.serve`); `daemon.go:60-147` (delete `eventHub`, build `NewBroadcaster[sse.Event]` with `WithBufferSize(16)`, rewrite `serve` as `NewStream` plus a `Subscribe`/`Send` loop); `daemon.go:254`, `daemon.go:339`, `daemon.go:343`, `daemon.go:366`, `daemon.go:734` (`publish` calls become `Broadcast`); re-run `daemon_test.go:498-560` under `-race`.
- Estimated size: 4 hours (port 2, wire-equivalence tests 1, review 1).
- Risk: go-sse's per-stream `Heartbeat` writes an unnamed comment frame while nextd's wire contract is a named `heartbeat` event (`daemon.go:45`); mitigation: the heartbeat stays a hub `Broadcast` (`daemon.go:734`) and `Heartbeat` stays unused.

## Decision and flip trigger

Decision: do not adopt: the hub is small, working and pinned by race-tested contract tests, the dependency law (`AGENTS.md:179`) admits a new deliberate dependency only behind an owner nod, and no trigger of the old report has fired.

Flip trigger: any of: a payload that can contain a newline (`daemonEvent.Data` is single-line JSON today, `daemon.go:52-55`), a consumer that needs clean-disconnect signals or event IDs with replay, a second socket daemon duplicating `eventHub`, or a second fleet project adopting go-sse.

## Library improvements to request

- none: the free-text report asked the library for nothing and this re-review found no verified gap (the header difference, `Connection: keep-alive` versus nextd's `X-Accel-Buffering: no` at `daemon.go:129`, is cosmetic over a unix socket): not filed.

## How to verify this report

```
rg -n -i -F -e 'github.com/larsartmann/go-sse' --glob '*.go' /home/lars/projects/nextd  # expect: no output, exit 1; a .go hit means tier A, not B
rg -n -F -e 'larsartmann/go-sse' /home/lars/projects/nextd/go.mod; (cd /home/lars/projects/nextd && go mod why github.com/larsartmann/go-sse)  # expect: one hit, the `// indirect` require at go.mod:84, then the chain ui, cqrs-htmx/v4, go-sse
rg -n -F -e 'text/event-stream' --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' /home/lars/projects/nextd  # expect: exactly daemon.go:127 and watch.go:199, exit 0
cd /home/lars/projects/go-sse && go doc -all . | rg -n 'NewBroadcaster|NewStream|WriteEvent|WithBufferSize|Health|OnDrop'; git tag --list --sort=-v:refname | head -n 1  # expect: the symbols of the replace section, then v0.7.0
bash scripts/libs.sh fresh /home/lars/projects/nextd --plan --report docs/review/libs/go-sse.md; bash scripts/libs.sh check /home/lars/projects/nextd --report docs/review/libs/go-sse.md  # expect: FRESH for go-sse (tier B compares lib_tag only), then exit 0
```

## Re-review history

| Date       | Commit  | Change                                                                                        |
| ---------- | ------- | --------------------------------------------------------------------------------------------- |
| 2026-12-23 | 66f971b | first report in this format; it replaces the free-text audit last changed in commit `66f971b` |
