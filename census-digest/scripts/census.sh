#!/usr/bin/env bash
#
# census.sh — the census-digest skill's mechanical passes over ONE corpus
# definition: file list, counts, md5 duplicate groups, term frequency.
#
# WHY THIS EXISTS
#   The skill's first version (2026-11-21) defined the corpus three times in
#   prose: a find in Phase 1, an rg in Phase 3 that named a flag ripgrep does
#   not have (`--include` exits 2 with "unrecognized flag"), and a
#   parenthetical exclude list. Two phases could therefore count different
#   file sets, and the skill's own cross-check ("two derived numbers
#   disagreeing means a derivation bug") had no shared derivation to break.
#   Every pass below reads the same file list, so the numbers agree by
#   construction. The `terms` pass is also the handoff target for skills that
#   need fleet evidence for a name (naming-review, architecture-review,
#   data-model-review, architecture-deepening, stack-selection): it runs
#   without loading the census procedure.
#
# CORPUS
#   Every DOMAIN_LANGUAGE.md under --root (default ~/projects), excluding
#   .git/, archived/, .Trash-1000/, .corpus-pins/, ci-siblings/. --max-depth
#   is find's depth with the root at 0 (<project>/docs/DOMAIN_LANGUAGE.md is
#   depth 3, <group>/<project>/docs/... is depth 4) and defaults to 4, the
#   2026-11-21 baseline definition, kept so re-censuses stay comparable.
#   Glossaries nested deeper (multi-module repos) are a recorded blind spot
#   (9 files on 2026-12-03): pass --max-depth 0 to include every depth and
#   say so beside the numbers.
#
# USAGE
#   census.sh corpus                  # one repo-relative path per line
#   census.sh stats                   # files=N projects=N bytes=N
#   census.sh duplicates              # "N copies: path path ..." per md5 group
#   census.sh terms [--list] TERM...  # TERM<TAB>files=N<TAB>projects=N per row
#   census.sh selftest                # fixture tree; exit 1 on any mismatch
#   options for the four fleet passes: --root DIR, --max-depth N (0 = any depth)
#
#   `terms` matches case-insensitive ripgrep regular expressions: pass
#   'Finding|Findings' for both forms and escape regex metacharacters in a
#   term. files = corpus files containing the match; projects = distinct
#   top-level directories among them. Zero matches is an answer (files=0),
#   not an error.
#
# EXIT CODES
#   0  ok
#   1  selftest failed
#   2  usage error, unreadable root, empty corpus, or ripgrep missing

set -euo pipefail

glossary_name="DOMAIN_LANGUAGE.md"
root="$HOME/projects"
max_depth=4
list=0
mode=""
terms=()

usage() {
	sed -n '/^# USAGE/,/^# EXIT CODES/p' "${BASH_SOURCE[0]}" |
		sed -e 's/^# \{0,1\}//' -e '/^EXIT CODES/d' >&2
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	-h | --help)
		usage
		exit 0
		;;
	--root)
		[[ $# -ge 2 ]] || {
			echo "ERROR: --root needs a directory" >&2
			exit 2
		}
		root="$2"
		shift 2
		;;
	--max-depth)
		[[ $# -ge 2 ]] || {
			echo "ERROR: --max-depth needs a number" >&2
			exit 2
		}
		max_depth="$2"
		shift 2
		;;
	--list)
		list=1
		shift
		;;
	--)
		shift
		while [[ $# -gt 0 ]]; do
			terms+=("$1")
			shift
		done
		;;
	-*)
		echo "ERROR: unknown option '$1'" >&2
		usage
		exit 2
		;;
	*)
		if [[ -z "$mode" ]]; then
			mode="$1"
		else
			terms+=("$1")
		fi
		shift
		;;
	esac
done

case "$mode" in
corpus | stats | duplicates | terms | selftest) ;;
*)
	echo "ERROR: mode must be corpus, stats, duplicates, terms, or selftest (got '${mode:-}')" >&2
	usage
	exit 2
	;;
esac
[[ "$max_depth" =~ ^[0-9]+$ ]] || {
	echo "ERROR: --max-depth must be a non-negative integer (got '$max_depth')" >&2
	exit 2
}
if [[ "$mode" == "terms" && ${#terms[@]} -eq 0 ]]; then
	echo "ERROR: terms needs at least one TERM" >&2
	exit 2
fi
if [[ "$mode" != "selftest" ]]; then
	[[ -d "$root" ]] || {
		echo "ERROR: --root '$root' is not a directory" >&2
		exit 2
	}
	# Relative paths keep every output line repo-relative, as the evidence
	# files are written.
	cd "$root"
fi

# run_selftest — drive this script as a subprocess against a fixture tree, so
# the test covers argument parsing, pruning, and exit codes, not just helpers.
run_selftest() {
	local self fx pass fail g
	self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
	fx="$(mktemp -d)"
	trap 'rm -rf "$fx"' RETURN
	pass=0
	fail=0
	g="$glossary_name"

	mkdir -p "$fx/alpha/docs" "$fx/beta/docs" "$fx/eps/docs" "$fx/gamma/sub/docs" \
		"$fx/delta/docs/archived" "$fx/.Trash-1000/x/docs" \
		"$fx/zeta/packages/backend/docs" "$fx/empty"
	printf 'alpha uses Finding\n' >"$fx/alpha/docs/$g"
	printf 'beta shares the Finding noun\n' >"$fx/beta/docs/$g"
	printf 'alpha uses Finding\n' >"$fx/eps/docs/$g"
	printf 'nested finding\n' >"$fx/gamma/sub/docs/$g"
	printf 'excluded: archived copy\n' >"$fx/delta/docs/archived/$g"
	printf 'excluded: trashed copy\n' >"$fx/.Trash-1000/x/docs/$g"
	printf 'deeper than depth 4\n' >"$fx/zeta/packages/backend/docs/$g"

	# check LABEL EXPECTED ACTUAL — string equality; a mismatch prints both.
	check() {
		if [[ "$2" == "$3" ]]; then
			pass=$((pass + 1))
		else
			fail=$((fail + 1))
			printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$1" "$2" "$3" >&2
		fi
	}

	# expect_exit LABEL CODE ARGS... — run and compare only the exit code.
	expect_exit() {
		local label="$1" want="$2" got=0 out
		shift 2
		if out="$("$self" "$@" 2>&1)"; then
			got=0
		else
			got=$?
		fi
		check "$label (first output line: $(printf '%s' "$out" | head -1))" "$want" "$got"
	}

	check "corpus: prunes archived/ and .Trash-1000/, keeps depth 4" \
		"$(printf '%s\n' alpha/docs/$g beta/docs/$g eps/docs/$g gamma/sub/docs/$g)" \
		"$("$self" corpus --root "$fx")"
	check "corpus: --max-depth 0 reaches nested module glossaries" \
		"$(printf '%s\n' alpha/docs/$g beta/docs/$g eps/docs/$g gamma/sub/docs/$g zeta/packages/backend/docs/$g)" \
		"$("$self" corpus --root "$fx" --max-depth 0)"
	check "stats: counts only corpus files (19 + 29 + 19 + 15 bytes)" \
		"files=4 projects=4 bytes=82" \
		"$("$self" stats --root "$fx")"
	check "duplicates: one md5 group, member paths sorted" \
		"2 copies: alpha/docs/$g eps/docs/$g" \
		"$("$self" duplicates --root "$fx")"
	check "terms: case-insensitive, files and distinct projects, zero is an answer" \
		"$(printf 'term\tfiles\tprojects\nFinding\tfiles=4\tprojects=4\nfinding\tfiles=4\tprojects=4\nPurchase\tfiles=0\tprojects=0')" \
		"$("$self" terms --root "$fx" Finding finding Purchase)"
	check "terms --list: matching paths under each row" \
		"$(printf 'term\tfiles\tprojects\nPurchase\tfiles=0\tprojects=0\nFinding\tfiles=4\tprojects=4\n  alpha/docs/%s\n  beta/docs/%s\n  eps/docs/%s\n  gamma/sub/docs/%s' "$g" "$g" "$g" "$g")" \
		"$("$self" terms --list --root "$fx" Purchase Finding)"
	expect_exit "unknown mode" 2 wat --root "$fx"
	expect_exit "unknown option" 2 corpus --root "$fx" --bogus
	expect_exit "terms without a TERM" 2 terms --root "$fx"
	expect_exit "non-numeric --max-depth" 2 corpus --root "$fx" --max-depth x
	expect_exit "unreadable --root" 2 stats --root "$fx/does-not-exist"
	expect_exit "empty corpus" 2 stats --root "$fx/empty"

	printf 'census.sh selftest: PASS %d, FAIL %d\n' "$pass" "$fail"
	[[ "$fail" -eq 0 ]]
}

if [[ "$mode" == "selftest" ]]; then
	run_selftest
	exit 0
fi

# corpus_files — the ONE definition of the census corpus, sorted, repo-relative.
corpus_files() {
	local -a prune
	prune=(
		-not -path '*/.git/*'
		-not -path '*/archived/*'
		-not -path '*/.Trash-1000/*'
		-not -path '*/.corpus-pins/*'
		-not -path '*/ci-siblings/*'
	)
	if [[ "$max_depth" -eq 0 ]]; then
		find . -name "$glossary_name" "${prune[@]}"
	else
		find . -maxdepth "$max_depth" -name "$glossary_name" "${prune[@]}"
	fi | sed 's|^\./||' | LC_ALL=C sort
}

mapfile -t files < <(corpus_files)
if [[ ${#files[@]} -eq 0 ]]; then
	echo "ERROR: no $glossary_name under $root (max depth $max_depth)" >&2
	exit 2
fi

case "$mode" in
corpus)
	printf '%s\n' "${files[@]}"
	;;
stats)
	project_count="$(printf '%s\n' "${files[@]}" | cut -d/ -f1 | LC_ALL=C sort -u | grep -c .)"
	byte_count="$(cat "${files[@]}" | wc -c)"
	printf 'files=%d projects=%d bytes=%d\n' "${#files[@]}" "$project_count" "$((byte_count))"
	;;
duplicates)
	md5sum "${files[@]}" |
		awk '{ n[$1]++; p[$1] = p[$1] " " $2 } END { for (h in n) if (n[h] > 1) print n[h] " copies:" p[h] }' |
		LC_ALL=C sort -k1,1nr -k3,3
	;;
terms)
	command -v rg >/dev/null 2>&1 || {
		echo "ERROR: terms needs ripgrep (rg) on PATH" >&2
		exit 2
	}
	printf 'term\tfiles\tprojects\n'
	for term in "${terms[@]}"; do
		# Sorted, because ripgrep prints matches in worker-completion order and
		# an evidence list has to be reproducible run to run.
		matches="$(rg -i -l --no-ignore --no-config -e "$term" -- "${files[@]}" | LC_ALL=C sort || true)"
		file_count="$(printf '%s\n' "$matches" | grep -c . || true)"
		project_count="$(printf '%s\n' "$matches" | grep . | cut -d/ -f1 | LC_ALL=C sort -u | grep -c . || true)"
		printf '%s\tfiles=%d\tprojects=%d\n' "$term" "$file_count" "$project_count"
		if [[ "$list" -eq 1 ]]; then
			printf '%s\n' "$matches" | grep . | sed 's/^/  /' || true
		fi
	done
	;;
esac
