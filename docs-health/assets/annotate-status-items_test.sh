#!/usr/bin/env bash
# check-annotator.sh — fixture tests for annotate.go status-items (port of the annotate-status-items.py harness).
# Exercises: numbered/table/checkbox/any:/@-disambiguation strikes, duplicate-key
# refusal, banned-verdict refusal, atomicity (one miss = no write), --verify
# (prints, writes nothing), --emit-keys, and the `rows` writer on a task cell
# that carries an escaped pipe inside a code span, the per-cell strike of a table
# row (read back by check-rows, before and after a table realignment), and the
# warning for a key that matches more than one item. Exit 0 = all fixtures pass.
#
# Fixture doc line map (1-based):
#   3: "1. First item alpha"          8: "1. First item gamma" (restart list)
#  13: "| 3 | Table row three | open |"
#  16: "- [ ] checkbox one"           17: "- [ ] checkbox two" (stays bare)
#  19: "Free prose mentioning item beta for any-mode."
set -euo pipefail
cd "$(dirname "$0")"

GO="$PWD/annotate.go"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
pass=0

expect() { # expect <desc> <want> <got>
	if [ "$2" = "$3" ]; then
		pass=$((pass + 1))
	else
		echo "FIXTURE FAIL: $1" >&2
		echo "  want: $2" >&2
		echo "  got:  $3" >&2
		exit 1
	fi
}

cat >"$WORK/doc.md" <<'EOF'
## List one

1. First item alpha
2. Second item beta

## List two (restarts numbering)

1. First item gamma
2. Second item delta

| # | Task | Status |
| --- | --- | --- |
| 3 | Table row three | open |
| 4 | Table row four | open |

- [ ] checkbox one
- [ ] checkbox two

Free prose mentioning item beta for any-mode.
EOF
cp "$WORK/doc.md" "$WORK/doc.pristine"

# --- emit-keys: keys generated mechanically from line numbers ---
go run "$GO" emit-keys "$WORK/doc.md" 3 8 13 16 >"$WORK/keys.out" 2>"$WORK/keys.preview"
expect "emit-keys count" "4" "$(wc -l <"$WORK/keys.out")"
expect "emit-keys disambiguates restart" "1@First item gamma" "$(sed -n 2p "$WORK/keys.out")"
expect "emit-keys preview names line 8" "8: 1. First item gamma" "$(sed -n 2p "$WORK/keys.preview")"
expect "emit-keys checkbox shape" "checkbox one" "$(sed -n 4p "$WORK/keys.out")"

# --- build the real spec from emitted keys + hand verdicts ---
{
	sed -n '1p' "$WORK/keys.out" | sed 's/$/\t/'
	sed -n '2p' "$WORK/keys.out" | sed 's/$/\t/'
	sed -n '3p' "$WORK/keys.out" | sed 's/$/\tdone — table verdict/'
	sed -n '4p' "$WORK/keys.out" | sed 's/$/\t/'
	printf 'any:prose mentioning\t\n'
} >"$WORK/spec.tsv"

# --- duplicate-key refusal: BEFORE any file read, nothing written ---
cp "$WORK/doc.pristine" "$WORK/doc.md"
cat "$WORK/spec.tsv" >"$WORK/dup.tsv"
sed -n '1p' "$WORK/spec.tsv" >>"$WORK/dup.tsv"
rc=0
go run "$GO" status-items "$WORK/doc.md" "$WORK/dup.tsv" >"$WORK/dup.out" 2>&1 || rc=$?
expect "dup-key exit" "1" "$rc"
grep -q "duplicate spec key" "$WORK/dup.out"
expect "dup-key message" "0" "$?"
cmp -s "$WORK/doc.pristine" "$WORK/doc.md"
pass=$((pass + 1))

# --- banned-verdict refusal ---
printf 'checkbox two\topen\n' >"$WORK/banned.tsv"
rc=0
go run "$GO" status-items "$WORK/doc.md" "$WORK/banned.tsv" >/dev/null 2>&1 || rc=$?
expect "banned verdict refuses" "1" "$rc"
cmp -s "$WORK/doc.pristine" "$WORK/doc.md"
pass=$((pass + 1))

# --- atomicity: one unmatched key aborts the whole spec set ---
cp "$WORK/doc.pristine" "$WORK/doc.md"
{
	cat "$WORK/spec.tsv"
	printf '999\t\n'
} >"$WORK/atomic.tsv"
rc=0
go run "$GO" status-items "$WORK/doc.md" "$WORK/atomic.tsv" >/dev/null 2>&1 || rc=$?
expect "atomic aborts" "1" "$rc"
cmp -s "$WORK/doc.pristine" "$WORK/doc.md"
pass=$((pass + 1))

# --- verify mode: resolves and prints, writes nothing ---
go run "$GO" status-items --verify "$WORK/doc.md" "$WORK/spec.tsv" >"$WORK/verify.out" 2>&1
expect "verify exit" "0" "$?"
expect "verify resolves 5 keys" "VERIFY OK doc.md: 5 keys resolved (nothing written)" \
	"$(tail -1 "$WORK/verify.out")"
cmp -s "$WORK/doc.pristine" "$WORK/doc.md"
pass=$((pass + 1))

# --- strike mode: all five keys land, restart list disambiguated ---
go run "$GO" status-items "$WORK/doc.md" "$WORK/spec.tsv" >"$WORK/strike.out" 2>&1
expect "strike exit" "0" "$?"
expect "strike reports 5" "OK doc.md: annotated 5 items" "$(cat "$WORK/strike.out")"
expect "list-one 1 struck, marker outside" "1. ~~First item alpha~~" "$(sed -n 3p "$WORK/doc.md" | sed 's/\t.*//')"
expect "list-two restart struck, marker outside" "1. ~~First item gamma~~" "$(sed -n 8p "$WORK/doc.md" | sed 's/\t.*//')"
# A table row is struck cell by cell (2026-12-22). The whole-row span the
# writer emitted before took the row out of the tables check-rows scans (the
# line starts with the span, not with a pipe), so the table read as complete
# while its other rows were open; a formatter's re-padding broke the span
# into bare `~~` cells as well.
expect "table row verdict" "| ~~3~~ done — table verdict | ~~Table row three~~ | ~~open~~ |" \
	"$(sed -n 13p "$WORK/doc.md" | sed 's/ $//')"
expect "checkbox struck" "~~- [ ] checkbox one~~" "$(sed -n 16p "$WORK/doc.md" | sed 's/\t.*//')"
expect "unspecified checkbox stays bare" "- [ ] checkbox two" "$(sed -n 17p "$WORK/doc.md")"
expect "any-mode prose struck" "~~Free prose mentioning item beta for any-mode.~~" \
	"$(sed -n 19p "$WORK/doc.md" | sed 's/\t.*//')"

# --- a row struck by status-items reads as STRUCK, before and after a table
# realignment (2026-12-22): a formatter re-pads cells, and per-cell spans
# survive that where the whole-row span did not.
go run "$GO" check-rows "$WORK/doc.md" >"$WORK/struck-check.out" 2>&1 || true
if grep -q "PARTIAL row" "$WORK/struck-check.out"; then
	echo "FIXTURE FAIL: a row struck by status-items reads as PARTIAL" >&2
	cat "$WORK/struck-check.out" >&2
	exit 1
fi
pass=$((pass + 1))
grep -q "1/2 rows struck" "$WORK/struck-check.out"
expect "a row struck by status-items counts as struck" "0" "$?"
sed 's#| ~~Table row three~~ |#| ~~Table row three~~        |#' "$WORK/doc.md" >"$WORK/repadded.md"
go run "$GO" check-rows "$WORK/repadded.md" >"$WORK/repadded-check.out" 2>&1 || true
if grep -q "PARTIAL row" "$WORK/repadded-check.out"; then
	echo "FIXTURE FAIL: a re-padded row struck by status-items reads as PARTIAL" >&2
	cat "$WORK/repadded-check.out" >&2
	exit 1
fi
pass=$((pass + 1))
grep -q "1/2 rows struck" "$WORK/repadded-check.out"
expect "a re-padded row struck by status-items still counts as struck" "0" "$?"

# --- bold-wrapped key cell (sweep-6 emitter bug, fixed 2026-10-04): a row
# whose key cell is `**C34**` must key and strike like a bare `C34` row.
# Before the fix both --emit-keys and resolve() saw no row pattern here,
# forcing hand-written `any:` anchors.
cat >"$WORK/bold.md" <<'EOF'
| Item | Detail | Status |
| --- | --- | --- |
| **C34** | Health-architecture hardening batch (R1-R6) | open |
EOF
cp "$WORK/bold.md" "$WORK/bold.pristine"
go run "$GO" emit-keys "$WORK/bold.md" 3 >"$WORK/bold.keys" 2>"$WORK/bold.err"
expect "bold-cell emit-key" "C34@Health-architecture hardening ba" "$(cat "$WORK/bold.keys")"
printf 'C34@Health-architecture hardening ba\tDONE — struck via bold cell\n' >"$WORK/bold.tsv"
go run "$GO" status-items --verify "$WORK/bold.md" "$WORK/bold.tsv" >"$WORK/bold.verify" 2>&1
expect "bold-cell verify" "VERIFY OK bold.md: 1 keys resolved (nothing written)" "$(tail -1 "$WORK/bold.verify")"
go run "$GO" status-items "$WORK/bold.md" "$WORK/bold.tsv" >"$WORK/bold.strike" 2>&1
expect "bold-cell strike" "OK bold.md: annotated 1 items" "$(cat "$WORK/bold.strike")"
expect "bold-cell struck line, cell by cell" \
	"| ~~**C34**~~ DONE — struck via bold cell | ~~Health-architecture hardening batch (R1-R6)~~ | ~~open~~ |" \
	"$(sed -n 3p "$WORK/bold.md" | sed 's/ $//')"
cmp -s "$WORK/bold.pristine" "$WORK/bold.md" && {
	echo "bold-cell strike did not write" >&2
	exit 1
}

# --- check-rows exit contract (2026-10-13 fix): a PARTIAL table row must
# exit 1, a uniformly-open table must exit 0 — gate consumers
# (docs-archive-sweep) branch on the exit code, and silent-exit-0 had them
# archiving files the tool had just flagged.
cat >"$WORK/partial.md" <<'EOF'
| # | Item | Verdict |
| --- | --- | --- |
| 1 | half-done | open |
| 2 | done-thing | ~~struck~~ |
EOF
rc=0
go run "$GO" check-rows "$WORK/partial.md" >"$WORK/checkrows.out" 2>&1 || rc=$?
expect "check-rows PARTIAL exits 1" "1" "$rc"
grep -q "PARTIAL row" "$WORK/checkrows.out"
expect "check-rows names the partial row" "0" "$?"
pass=$((pass + 1))

cat >"$WORK/open-table.md" <<'EOF'
| Item | Status |
| --- | --- |
| legitimately open | pending |
EOF
go run "$GO" check-rows "$WORK/open-table.md" >/dev/null 2>&1
expect "check-rows untouched table exits 0" "0" "$?"
pass=$((pass + 1))

# --- check-rows --strict + bare-rows (2026-11-04 corpus sweep gates): a
# wholly-unstruck table is UNTOUCHED under --strict (default mode keeps
# passing it — bare rows in struck tables are OPEN by design), and
# bare-rows lists every CLEAN data row outside ledger tables, exiting 1 —
# the moved-file archive gate.
cat >"$WORK/gates.md" <<'EOF'
| # | Task | Status |
| --- | --- | --- |
| 1 | open item one | open |
| 2 | open item two | open |

<!-- check-rows:ledger -->

| # | Note |
| --- | --- |
| 1 | narrative ledger row stays open |
EOF
rc=0
go run "$GO" check-rows "$WORK/gates.md" >"$WORK/gates.out" 2>&1 || rc=$?
expect "check-rows default passes untouched table" "0" "$rc"
rc=0
go run "$GO" check-rows --strict "$WORK/gates.md" >"$WORK/strict.out" 2>&1 || rc=$?
expect "check-rows strict flags untouched table" "1" "$rc"
grep -q "UNTOUCHED (0/2 rows struck)" "$WORK/strict.out"
expect "strict output names UNTOUCHED with counts" "0" "$?"
pass=$((pass + 1))
rc=0
go run "$GO" bare-rows "$WORK/gates.md" >"$WORK/bare.out" 2>&1 || rc=$?
expect "bare-rows exits 1 on bare rows" "1" "$rc"
grep -q "gates.md:3: BARE row:" "$WORK/bare.out"
expect "bare-rows names line 3" "0" "$?"
grep -q "2 bare row(s)" "$WORK/bare.out"
expect "bare-rows counts only non-ledger rows" "0" "$?"
pass=$((pass + 1))

cat >"$WORK/ledgeronly.md" <<'EOF'
<!-- check-rows:ledger -->

| # | Note |
| --- | --- |
| 1 | narrative ledger row stays open |
EOF
go run "$GO" check-rows --strict "$WORK/ledgeronly.md" >/dev/null 2>&1
expect "strict passes ledger-marked untouched table" "0" "$?"
go run "$GO" bare-rows "$WORK/ledgeronly.md" >"$WORK/bareledger.out" 2>&1
expect "bare-rows passes ledger table" "0" "$?"
grep -q "1 file(s) clean" "$WORK/bareledger.out"
expect "bare-rows clean summary present" "0" "$?"
pass=$((pass + 1))

cat >"$WORK/strucktable.md" <<'EOF'
| # | Task |
| --- | --- |
| ~~1~~ | ~~done~~ |
EOF
go run "$GO" check-rows --strict "$WORK/strucktable.md" >/dev/null 2>&1
expect "strict passes struck table" "0" "$?"
rc=0
go run "$GO" bare-rows "$WORK/strucktable.md" >"$WORK/barestruck.out" 2>&1 || rc=$?
expect "bare-rows passes struck table" "0" "$rc"
pass=$((pass + 1))

# --- rows writer vs an escaped pipe inside a code span (bug fixed
# 2026-12-04): `rows` resolved a row by its id, then cut the task cell at
# `\|`, so the verdict landed mid-span. The reader path (splitCells) had a
# fixture; the writer path had none — a dry-run on a live report caught it.
# The Go self-test covers strikeRow/routeRow directly; this goes through the
# subcommand: resolve by row id, dry-run, route on one copy, strike on another.
cat >"$WORK/pipe.md" <<'EOF'
## f) Up to 50 things

| # | Task | Impact | Effort |
| -- | ---- | ------ | ----- |
| 1 | probe `^#{2,3}.*anti[- ]?(language\|patterns\|glossary)` over the fleet | Medium | S |
| 2 | plain row | High | M |
EOF
cp "$WORK/pipe.md" "$WORK/pipe.pristine"
go run "$GO" rows --dry-run "$WORK/pipe.md" '1:r:T176' >"$WORK/pipe.dry" 2>&1
expect "rows dry-run exits 0 on an escaped-pipe row" "0" "$?"
cmp -s "$WORK/pipe.pristine" "$WORK/pipe.md"
expect "rows dry-run writes nothing" "0" "$?"
go run "$GO" rows "$WORK/pipe.md" '1:r:T176' >"$WORK/pipe.route" 2>&1
expect "rows route exits 0" "0" "$?"
# The expected text is literal markdown with backticks; it must not expand.
# shellcheck disable=SC2016
expect "routed verdict lands after the task cell; the escaped pipe stays inside the span" \
	'| 1 | probe `^#{2,3}.*anti[- ]?(language\|patterns\|glossary)` over the fleet **→ T176** | Medium | S |' \
	"$(sed -n 5p "$WORK/pipe.md")"
expect "routing leaves the other cells alone" '| 2 | plain row | High | M |' "$(sed -n 6p "$WORK/pipe.md")"
cp "$WORK/pipe.pristine" "$WORK/pipe.md"
go run "$GO" rows "$WORK/pipe.md" '1:h:abc1234' >"$WORK/pipe.strike" 2>&1
expect "rows strike exits 0" "0" "$?"
# shellcheck disable=SC2016
expect "struck row: every cell struck, verdict after the task cell, span intact" \
	'| ~~1~~ | ~~probe `^#{2,3}.*anti[- ]?(language\|patterns\|glossary)` over the fleet~~ done at `abc1234` | ~~Medium~~ | ~~S~~ |' \
	"$(sed -n 5p "$WORK/pipe.md")"
rc=0
go run "$GO" check-rows "$WORK/pipe.md" >"$WORK/pipe.check" 2>&1 || rc=$?
expect "check-rows flags the row still open" "1" "$rc"
go run "$GO" rows "$WORK/pipe.md" '2:r:T177' >"$WORK/pipe.route2" 2>&1
expect "rows route works beside an already struck row" "0" "$?"
rc=0
go run "$GO" check-rows "$WORK/pipe.md" >"$WORK/pipe.check2" 2>&1 || rc=$?
expect "check-rows passes once every row carries a verdict" "0" "$rc"

# --- ordered marker stays outside the strikes (2026-12-06 fix): striking
# `6. text~~` makes dprint renumber the list, shifting every later number.
# The marker must stay bare, and the following item must keep its number.
cat >"$WORK/ordered.md" <<'EOF'
## Inbox

5. InboxClean: fix mail sync
6. InboxClean: re-run lint
7. InboxClean: archive sweep
EOF
printf 'any:InboxClean: re-run lint\tdone 2026-12-05\n' >"$WORK/ordered.tsv"
go run "$GO" status-items "$WORK/ordered.md" "$WORK/ordered.tsv" >"$WORK/ordered.strike" 2>&1
expect "ordered strike exit" "0" "$?"
expect "ordered item 6 struck, number outside" "6. ~~InboxClean: re-run lint~~ done 2026-12-05" \
	"$(sed -n 4p "$WORK/ordered.md")"
expect "ordered item 5 before it unchanged" "5. InboxClean: fix mail sync" "$(sed -n 3p "$WORK/ordered.md")"
expect "ordered item 7 after it keeps its number" "7. InboxClean: archive sweep" "$(sed -n 5p "$WORK/ordered.md")"

# --- a key that matches more than one item warns and strikes the first
# (2026-12-22): it struck the first in silence before, so a number that
# appears twice (a list that restarts, a table beside a list) decided by
# file order which item was struck.
cat >"$WORK/twice.md" <<'EOF'
## Section one

1. Same first words here

## Section two

1. Same first words here
EOF
printf '1\tdone — the first one\n' >"$WORK/twice.tsv"
go run "$GO" status-items "$WORK/twice.md" "$WORK/twice.tsv" >"$WORK/twice.out" 2>"$WORK/twice.err"
expect "ambiguous key still annotates" "OK twice.md: annotated 1 items" "$(cat "$WORK/twice.out")"
want_warn="WARN twice.md: spec key \"1\" matches 2 items (lines 3, 7); line 3 is struck, the others stay open. Disambiguate: a numbered or table key takes \`@<text of the item>\`, a checkbox or \`any:\` key a longer text."
expect "ambiguous key warns" "$want_warn" "$(cat "$WORK/twice.err")"
expect "ambiguous key struck the first" "1. ~~Same first words here~~ done — the first one" "$(sed -n 3p "$WORK/twice.md")"
expect "ambiguous key left the second alone" "1. Same first words here" "$(sed -n 7p "$WORK/twice.md")"

# --- a unique key warns nothing ---
cat >"$WORK/unique.md" <<'EOF'
1. Only one has this number
EOF
printf '1\tdone\n' >"$WORK/unique.tsv"
go run "$GO" status-items "$WORK/unique.md" "$WORK/unique.tsv" >"$WORK/unique.out" 2>"$WORK/unique.err"
expect "a unique key annotates" "OK unique.md: annotated 1 items" "$(cat "$WORK/unique.out")"
expect "a unique key warns nothing" "" "$(cat "$WORK/unique.err")"

# --- --verify warns the same way and still writes nothing ---
cat >"$WORK/twice.md" <<'EOF'
## Section one

1. Same first words here

## Section two

1. Same first words here
EOF
go run "$GO" status-items --verify "$WORK/twice.md" "$WORK/twice.tsv" >"$WORK/twice-verify.out" 2>"$WORK/twice-verify.err"
expect "ambiguous key: verify still resolves" "VERIFY OK twice.md: 1 keys resolved (nothing written)" "$(tail -1 "$WORK/twice-verify.out")"
expect "ambiguous key: verify warns too" "1" "$(grep -c 'matches 2 items' "$WORK/twice-verify.err")"

echo "annotator fixtures OK ($pass assertions)"
