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
#   every hidden directory (dot-prefixed component: .git/, trash, tool
#   state), archived/, ci-siblings/. --max-depth
#   is find's depth with the root at 0 (<project>/docs/DOMAIN_LANGUAGE.md is
#   depth 3, <group>/<project>/docs/... is depth 4) and defaults to 4, the
#   2026-11-21 baseline definition, kept so re-censuses stay comparable.
#   Glossaries nested deeper (multi-module repos) are a recorded blind spot
#   (9 files on 2026-12-03): pass --max-depth 0 to include every depth and
#   say so beside the numbers.
#
# REPOSITORIES, NOT DIRECTORIES
#   A fleet path is not a repository. `crm`, `crm-stage-hays`, ... are seven
#   checkouts of ONE repository (git worktrees), so counting top-level
#   directories called them seven projects and their identical glossaries
#   looked like duplicate debt: on 2026-12-04 five of six md5 groups were
#   worktree copies. Every pass therefore resolves each file to its
#   repository — the git common dir, one path shared by every checkout — and
#   reports that count as `repos`. `projects` (distinct top-level directories)
#   stays for comparability with the 2026-11-21 numbers; cite `repos`. A
#   directory outside any git repository is its own unit (its project
#   directory, the parent of docs/); without git on PATH every directory is.
#
# USAGE
#   census.sh corpus                  # one root-relative path per line
#   census.sh stats                   # files=N projects=N repos=N bytes=N
#   census.sh duplicates              # "N copies (<units>): path path ..." per md5 group
#   census.sh terms [--list] TERM...  # TERM<TAB>files=N<TAB>projects=N<TAB>repos=N per row
#   census.sh history TERM            # path<TAB>file_first_added<TAB>match_first_seen<TAB>commits_scanned, one row per repository
#   census.sh evidence [TERM...]      # every pass in one transcript; save it under evals/
#   census.sh selftest                # fixture tree; exit 1 on any mismatch
#   options for the four fleet passes: --root DIR, --max-depth N (0 = any depth)
#   options for duplicates only:
#     --since FILE    print only groups absent from a prior `duplicates`
#                     capture; say on stderr how many of its groups are gone
#     --cross-repo    omit groups whose copies all sit in one repository
#
#   `evidence` is the re-measure command: it runs stats, duplicates, the
#   any-depth stats (the blind spot), and `terms` for the TERMs given, each
#   under a "$ <command>" header, so a dated capture is one redirect instead
#   of hand-assembled output (three ad-hoc commands and two regenerations
#   on 2026-12-03). It is not a census: no reader pass.
#
#   `duplicates` labels each group with its units: "(same repository, K
#   checkouts)" for copies that live in worktrees of one repository, or
#   "(R repositories)" when the same text is tracked in R repositories — only
#   the latter is duplicate debt. `--since` matches groups by their member
#   paths, so a group that gained or lost a copy counts as new.
#
#   `terms` matches case-insensitive ripgrep regular expressions: pass
#   'Finding|Findings' for both forms and escape regex metacharacters in a
#   term. files = corpus files containing the match; projects = distinct
#   top-level directories among them; repos = distinct repositories among
#   them. Zero matches is an answer (files=0), not an error.
#
#   `history` dates a delta: for every repository whose glossary matches TERM
#   today it walks the representative file's git history, oldest commit
#   first, and prints when the file was added and when TERM first appeared
#   in it (author date). `no-git` marks a directory outside git. So "why did
#   this count move since the last census" is answered by dates — new
#   sections, new repositories, or nothing — not by guessing (2026-12-04:
#   the anti-language count moved 5 -> 35 because 20 repositories added the
#   section on 2026-11-22 and 4 were created with it; the baseline count was
#   right).
#
# EXIT CODES
#   0  ok
#   1  selftest failed
#   2  usage error, unreadable root, empty corpus, or a needed tool missing

set -euo pipefail

glossary_name="DOMAIN_LANGUAGE.md"
root="$HOME/projects"
max_depth=4
list=0
since_file=""
cross_repo=0
mode=""
terms=()

usage() {
	sed -n '/^# USAGE/,/^# EXIT CODES/p' "${BASH_SOURCE[0]}" |
		sed -e 's/^# \{0,1\}//' -e '/^EXIT CODES/d' >&2
}

# need_value FLAG VALUE... — every option takes exactly one following argument.
need_value() {
	[[ $# -ge 2 ]] || {
		echo "ERROR: $1 needs a value" >&2
		exit 2
	}
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	-h | --help)
		usage
		exit 0
		;;
	--root)
		need_value "$@"
		root="$2"
		shift 2
		;;
	--max-depth)
		need_value "$@"
		max_depth="$2"
		shift 2
		;;
	--since)
		need_value "$@"
		since_file="$2"
		shift 2
		;;
	--cross-repo)
		cross_repo=1
		shift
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
corpus | stats | duplicates | terms | history | evidence | selftest) ;;
*)
	echo "ERROR: mode must be corpus, stats, duplicates, terms, history, evidence, or selftest (got '${mode:-}')" >&2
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
if [[ "$mode" == "history" && ${#terms[@]} -ne 1 ]]; then
	echo "ERROR: history needs exactly one TERM (got ${#terms[@]})" >&2
	exit 2
fi
if [[ "$mode" != "duplicates" && (-n "$since_file" || "$cross_repo" -eq 1) ]]; then
	echo "ERROR: --since and --cross-repo apply to duplicates only (mode is '$mode')" >&2
	exit 2
fi
if [[ -n "$since_file" ]]; then
	[[ -r "$since_file" && ! -d "$since_file" ]] || {
		echo "ERROR: --since needs a readable capture file (got '$since_file')" >&2
		exit 2
	}
fi
if [[ "$mode" != "selftest" && "$mode" != "evidence" ]]; then
	[[ -d "$root" ]] || {
		echo "ERROR: --root '$root' is not a directory" >&2
		exit 2
	}
	# Relative paths keep every output line root-relative, as the evidence
	# files are written.
	cd "$root"
fi

# run_evidence — the re-measure transcript: this script calls itself for
# every pass, so each block is byte-for-byte what the named command prints.
run_evidence() {
	local self pass_args out
	self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
	[[ -d "$root" ]] || {
		echo "ERROR: --root '$root' is not a directory" >&2
		exit 2
	}
	pass_args=(--root "$root" --max-depth "$max_depth")
	# The reproduce line is meant to be pasted, so every TERM is quoted.
	quoted_terms=""
	for term in "${terms[@]}"; do
		quoted_terms+=" $(printf '%q' "$term")"
	done

	# section ARGS... — print "$ <command>" and then its output; a failing
	# pass ends the transcript with that pass's exit code.
	section() {
		echo "\$ census.sh $*"
		if ! out="$("$self" "$@" 2>&1)"; then
			printf '%s\n' "$out"
			return 1
		fi
		printf '%s\n' "$out"
		echo
	}

	echo "# census.sh evidence, $(date '+%Y-%m-%d %H:%M %Z'), root=$root, default depth $max_depth"
	echo "# Reproduce: bash census-digest/scripts/census.sh evidence$quoted_terms"
	echo "# Not a census: the mechanical passes only, no reader pass. A count without its time is a rumor: the fleet is live."
	echo
	section stats "${pass_args[@]}"
	echo "# only groups labelled (R repositories) with R > 1 are cross-repository debt; (same repository, K checkouts) is one repository seen through its worktrees"
	section duplicates "${pass_args[@]}"
	section stats --root "$root" --max-depth 0
	echo "# ^ --max-depth 0 = every depth: the difference from the first stats line is the nested-module blind spot of the default corpus"
	echo
	if [[ ${#terms[@]} -gt 0 ]]; then
		section terms "${pass_args[@]}" "${terms[@]}"
	else
		echo "# no TERM given, so no terms pass"
		echo
	fi
	# The selftest runs this mode, so inside the selftest the section would
	# recurse; that run sets the flag.
	if [[ -z "${CENSUS_SELFTEST_NESTED:-}" ]]; then
		section selftest
	else
		echo "# selftest section skipped: this transcript runs inside the selftest"
		echo
	fi
}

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
		"$fx/zeta/packages/backend/docs" "$fx/empty" "$fx/.bf-jscpd-worktree/docs"
	printf 'alpha uses Finding\n' >"$fx/alpha/docs/$g"
	printf 'beta shares the Finding noun\n' >"$fx/beta/docs/$g"
	printf 'beta shares the Finding noun\n' >"$fx/eps/docs/$g"
	printf 'nested finding\n' >"$fx/gamma/sub/docs/$g"
	printf 'excluded: archived copy\n' >"$fx/delta/docs/archived/$g"
	printf 'excluded: trashed copy\n' >"$fx/.Trash-1000/x/docs/$g"
	printf 'excluded: staged worktree copy\n' >"$fx/.bf-jscpd-worktree/docs/$g"
	printf 'deeper than depth 4\n' >"$fx/zeta/packages/backend/docs/$g"

	# alpha becomes a git repository with one detached worktree, the fleet's
	# real shape (crm + six siblings); its copy is the ONLY other member of
	# alpha's md5 group, so a worktree group and a two-directory group (beta,
	# eps) exist side by side. User and system git config are masked so a
	# signed-commit or hooks setting on this machine cannot leak in.
	git_env=(env GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1)
	"${git_env[@]}" git -C "$fx/alpha" init -q
	"${git_env[@]}" git -C "$fx/alpha" add -A
	"${git_env[@]}" git -C "$fx/alpha" -c user.name=census -c user.email=census@example.invalid \
		commit -q -m init
	"${git_env[@]}" git -C "$fx/alpha" worktree add -q --detach "$fx/alpha-wt" HEAD

	# hist gets its match in a second commit, so `history` can date it.
	mkdir -p "$fx/hist/docs"
	printf 'hist uses Finding\n' >"$fx/hist/docs/$g"
	"${git_env[@]}" git -C "$fx/hist" init -q
	commit_in() {
		"${git_env[@]}" git -C "$1" add -A
		"${git_env[@]}" git -C "$1" -c user.name=census -c user.email=census@example.invalid \
			commit -q -m "$2"
	}
	commit_in "$fx/hist" before
	printf '\n## Anti-Language\n\n- Manager\n' >>"$fx/hist/docs/$g"
	commit_in "$fx/hist" after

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

	cross_group="2 copies (2 repositories): beta/docs/$g eps/docs/$g"
	worktree_group="2 copies (same repository, 2 checkouts): alpha-wt/docs/$g alpha/docs/$g"

	check "corpus: prunes archived/ and .Trash-1000/, keeps depth 4, lists worktree files" \
		"$(printf '%s\n' alpha-wt/docs/$g alpha/docs/$g beta/docs/$g eps/docs/$g gamma/sub/docs/$g hist/docs/$g)" \
		"$("$self" corpus --root "$fx")"
	check "corpus: --max-depth 0 reaches nested module glossaries" \
		"$(printf '%s\n' alpha-wt/docs/$g alpha/docs/$g beta/docs/$g eps/docs/$g gamma/sub/docs/$g hist/docs/$g zeta/packages/backend/docs/$g)" \
		"$("$self" corpus --root "$fx" --max-depth 0)"
	check "corpus: hidden directories are never projects; the visible sibling stays listed" \
		"alpha/docs/$g" \
		"$("$self" corpus --root "$fx" | grep -E '^(\.bf-jscpd-worktree|alpha)/' || true)"
	check "stats: counts only corpus files; repos folds the worktree into its repository" \
		"files=6 projects=6 repos=5 bytes=158" \
		"$("$self" stats --root "$fx")"
	check "duplicates: worktree copies labelled, cross-repository group counted, count desc then line asc" \
		"$(printf '%s\n' "$cross_group" "$worktree_group")" \
		"$("$self" duplicates --root "$fx")"
	check "duplicates --cross-repo: a group inside one repository is omitted" \
		"$cross_group" \
		"$("$self" duplicates --root "$fx" --cross-repo)"
	check "terms: case-insensitive, files / projects / repos, zero is an answer" \
		"$(printf 'term\tfiles\tprojects\trepos\nFinding\tfiles=6\tprojects=6\trepos=5\nfinding\tfiles=6\tprojects=6\trepos=5\nPurchase\tfiles=0\tprojects=0\trepos=0')" \
		"$("$self" terms --root "$fx" Finding finding Purchase)"
	check "terms --list: matching paths under each row" \
		"$(printf 'term\tfiles\tprojects\trepos\nPurchase\tfiles=0\tprojects=0\trepos=0\nFinding\tfiles=6\tprojects=6\trepos=5\n  alpha-wt/docs/%s\n  alpha/docs/%s\n  beta/docs/%s\n  eps/docs/%s\n  gamma/sub/docs/%s\n  hist/docs/%s' "$g" "$g" "$g" "$g" "$g" "$g")" \
		"$("$self" terms --list --root "$fx" Purchase Finding)"
	today="$(date +%F)"
	check "history: dates the match per repository, one walk for a repository with worktrees, no-git outside git" \
		"$(printf 'path\tfile_first_added\tmatch_first_seen\tcommits_scanned\nalpha-wt/docs/%s\t%s\t%s\t1\nbeta/docs/%s\tno-git\tno-git\t0\neps/docs/%s\tno-git\tno-git\t0\ngamma/sub/docs/%s\tno-git\tno-git\t0\nhist/docs/%s\t%s\t%s\t2' "$g" "$today" "$today" "$g" "$g" "$g" "$g" "$today" "$today")" \
		"$("$self" history --root "$fx" Finding)"
	check "history: a match added after the file existed is dated to the later commit" \
		"$(printf 'path\tfile_first_added\tmatch_first_seen\tcommits_scanned\nhist/docs/%s\t%s\t%s\t2' "$g" "$today" "$today")" \
		"$("$self" history --root "$fx" '^#{2,3}.*anti[- ]?(language|patterns|glossary)')"

	prior="$fx/prior-duplicates.txt"
	{
		echo "# md5 duplicate groups, 2026-11-21 03:19 CET, corpus: files=4 projects=4 bytes=82"
		echo "2 copies: beta/docs/$g eps/docs/$g"
		echo "7 copies: gone-a/docs/$g gone-b/docs/$g"
	} >"$prior"
	since_note="--since $prior: 1 new group(s); 1 group(s) from that capture no longer duplicate"
	check "duplicates --since: only groups absent from the prior capture (old line format read)" \
		"$worktree_group" \
		"$("$self" duplicates --root "$fx" --since "$prior" 2>/dev/null)"
	check "duplicates --since: stderr names new and gone counts" \
		"$since_note" \
		"$("$self" duplicates --root "$fx" --since "$prior" 2>&1 >/dev/null)"
	check "duplicates --since --cross-repo: the new group is same-repository, so it is not counted as new; gone count is unfiltered" \
		"--since $prior: 0 new group(s); 1 group(s) from that capture no longer duplicate" \
		"$("$self" duplicates --root "$fx" --since "$prior" --cross-repo 2>&1)"
	current="$fx/current-duplicates.txt"
	"$self" duplicates --root "$fx" >"$current"
	check "duplicates --since: a capture holding every current group prints nothing and says so" \
		"--since $current: 0 new group(s); 0 group(s) from that capture no longer duplicate" \
		"$("$self" duplicates --root "$fx" --since "$current" 2>&1)"
	# Comment lines carry no pass output, and a removed comment leaves a
	# second blank line, so drop the comments and squeeze the blanks.
	evidence_body="$(CENSUS_SELFTEST_NESTED=1 "$self" evidence --root "$fx" Finding | grep -v '^#' | cat -s | sed 1d)"
	check "evidence: every pass under its command header, selftest section skipped inside the selftest" \
		"$(printf '$ census.sh stats --root %s --max-depth 4\nfiles=6 projects=6 repos=5 bytes=158\n\n$ census.sh duplicates --root %s --max-depth 4\n%s\n%s\n\n$ census.sh stats --root %s --max-depth 0\nfiles=7 projects=7 repos=6 bytes=178\n\n$ census.sh terms --root %s --max-depth 4 Finding\nterm\tfiles\tprojects\trepos\nFinding\tfiles=6\tprojects=6\trepos=5\n' "$fx" "$fx" "$cross_group" "$worktree_group" "$fx" "$fx")" \
		"$evidence_body"
	expect_exit "unknown mode" 2 wat --root "$fx"
	expect_exit "unknown option" 2 corpus --root "$fx" --bogus
	expect_exit "terms without a TERM" 2 terms --root "$fx"
	expect_exit "history without a TERM" 2 history --root "$fx"
	expect_exit "history with two TERMs" 2 history --root "$fx" Finding Tombstone
	expect_exit "non-numeric --max-depth" 2 corpus --root "$fx" --max-depth x
	expect_exit "unreadable --root" 2 stats --root "$fx/does-not-exist"
	expect_exit "empty corpus" 2 stats --root "$fx/empty"
	expect_exit "--since on a non-duplicates mode" 2 terms --root "$fx" --since "$prior" Finding
	expect_exit "--cross-repo on a non-duplicates mode" 2 stats --root "$fx" --cross-repo
	expect_exit "--since without a value" 2 duplicates --root "$fx" --since
	expect_exit "--since with an unreadable capture" 2 duplicates --root "$fx" --since "$fx/missing.txt"

	printf 'census.sh selftest: PASS %d, FAIL %d\n' "$pass" "$fail"
	[[ "$fail" -eq 0 ]]
}

if [[ "$mode" == "selftest" ]]; then
	run_selftest
	exit 0
fi
if [[ "$mode" == "evidence" ]]; then
	run_evidence
	exit 0
fi

# corpus_files — the ONE definition of the census corpus, sorted, root-relative.
corpus_files() {
	local -a prune
	# Hidden directories under the root are tool state, never projects (.git,
	# trash, a staged worktree a build tool leaves behind); `meta list` skips
	# dot-directories the same way, so the census must too.
	prune=(
		-not -path '*/.*'
		-not -path '*/archived/*'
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

# unit_of FILE — "<checkout><TAB><repository><TAB>git|nogit>" for the directory
# holding FILE. A git checkout reports its worktree root and the common dir
# (relative to FILE's directory for a main checkout, absolute inside a
# worktree). Outside git, the project directory is both.
unit_of() {
	local dir top common vcs=nogit
	dir="$(dirname "$1")"
	mapfile -t git_dirs < <(git -C "$dir" rev-parse --show-toplevel --git-common-dir 2>/dev/null)
	if [[ ${#git_dirs[@]} -eq 2 ]]; then
		top="${git_dirs[0]}"
		common="${git_dirs[1]}"
		case "$common" in
		/*) ;;
		*) common="$dir/$common" ;;
		esac
		vcs=git
	else
		top="$dir/.."
		common="$dir/.."
	fi
	printf '%s\t%s\t%s\n' "$(realpath -m "$top")" "$(realpath -m "$common")" "$vcs"
}

# unit_map — one "path<TAB>checkout<TAB>repository<TAB>git|nogit" line per
# corpus file, in corpus order; every pass reads its counts from here.
unit_map=()
for file in "${files[@]}"; do
	unit_map+=("$file	$(unit_of "$file")")
done
unit_map_source() {
	printf '%s\n' "${unit_map[@]}"
}

# group_key LINE — the sorted member paths of one duplicates line, so a group
# can be matched across captures whatever its copy count or label.
group_key() {
	printf '%s\n' "${1#*: }" | tr ' ' '\n' | grep . | LC_ALL=C sort | tr '\n' ' '
}

# load_prior FILE — remember every group of a prior capture by member paths.
declare -A prior seen
prior_count=0
if [[ -n "$since_file" ]]; then
	while IFS= read -r line; do
		[[ "$line" =~ ^[0-9]+\ copies ]] || continue
		key="$(group_key "$line")"
		[[ -n "$key" ]] || continue
		prior["$key"]=1
		prior_count=$((prior_count + 1))
	done <"$since_file"
fi

# filter_groups — apply --cross-repo and --since to the duplicates stream and
# report the delta on stderr. "Gone" is counted before --cross-repo, so a
# same-repository group that is filtered from view is not reported as gone.
filter_groups() {
	local line key new_count=0 gone_count=0 key_
	while IFS= read -r line; do
		key="$(group_key "$line")"
		seen["$key"]=1
		if [[ -n "$since_file" && -n "${prior[$key]:-}" ]]; then
			continue
		fi
		if [[ "$cross_repo" -eq 1 && "$line" == *"(same repository,"* ]]; then
			continue
		fi
		new_count=$((new_count + 1))
		printf '%s\n' "$line"
	done
	if [[ -n "$since_file" ]]; then
		for key_ in "${!prior[@]}"; do
			[[ -n "${seen[$key_]:-}" ]] || gone_count=$((gone_count + 1))
		done
		printf -- '--since %s: %d new group(s); %d group(s) from that capture no longer duplicate\n' \
			"$since_file" "$new_count" "$gone_count" >&2
	fi
}

case "$mode" in
corpus)
	printf '%s\n' "${files[@]}"
	;;
stats)
	project_count="$(printf '%s\n' "${files[@]}" | cut -d/ -f1 | LC_ALL=C sort -u | grep -c . || true)"
	repo_count="$(unit_map_source | cut -f3 | LC_ALL=C sort -u | grep -c . || true)"
	byte_count="$(cat "${files[@]}" | wc -c)"
	printf 'files=%d projects=%d repos=%d bytes=%d\n' "${#files[@]}" "$project_count" "$repo_count" "$((byte_count))"
	;;
duplicates)
	md5sum "${files[@]}" |
		sed 's/^\([0-9a-f]\{32\}\)  /\1\t/' |
		awk -F'\t' '
			NR == FNR { repo[$1] = $3; checkout[$1] = $2; next }
			{ n[$1]++; p[$1] = p[$1] " " $2 }
			END {
				for (h in n) {
					if (n[h] < 2) continue
					split(p[h], member, " ")
					delete r; delete c
					repos = 0; checkouts = 0
					for (i in member) {
						if (member[i] == "") continue
						if (!((repo[member[i]]) in r)) { r[repo[member[i]]] = 1; repos++ }
						if (!((checkout[member[i]]) in c)) { c[checkout[member[i]]] = 1; checkouts++ }
					}
					label = (repos == 1) \
						? sprintf("same repository, %d checkout%s", checkouts, (checkouts == 1 ? "" : "s")) \
						: sprintf("%d repositories", repos)
					printf "%d copies (%s):%s\n", n[h], label, p[h]
				}
			}' <(unit_map_source) - |
		LC_ALL=C sort | LC_ALL=C sort -k1,1nr -s |
		filter_groups
	;;
terms)
	command -v rg >/dev/null 2>&1 || {
		echo "ERROR: terms needs ripgrep (rg) on PATH" >&2
		exit 2
	}
	printf 'term\tfiles\tprojects\trepos\n'
	for term in "${terms[@]}"; do
		# Sorted, because ripgrep prints matches in worker-completion order and
		# an evidence list has to be reproducible run to run.
		matches="$(rg -i -l --no-ignore --no-config -e "$term" -- "${files[@]}" | LC_ALL=C sort || true)"
		file_count="$(printf '%s\n' "$matches" | grep -c . || true)"
		project_count="$(printf '%s\n' "$matches" | grep . | cut -d/ -f1 | LC_ALL=C sort -u | grep -c . || true)"
		repo_count="$(printf '%s\n' "$matches" | grep . |
			awk -F'\t' 'NR == FNR { repo[$1] = $3; next } { print repo[$1] }' <(unit_map_source) - |
			LC_ALL=C sort -u | grep -c . || true)"
		printf '%s\tfiles=%d\tprojects=%d\trepos=%d\n' "$term" "$file_count" "$project_count" "$repo_count"
		if [[ "$list" -eq 1 ]]; then
			printf '%s\n' "$matches" | grep . | sed 's/^/  /' || true
		fi
	done
	;;
history)
	command -v rg >/dev/null 2>&1 || {
		echo "ERROR: history needs ripgrep (rg) on PATH" >&2
		exit 2
	}
	command -v git >/dev/null 2>&1 || {
		echo "ERROR: history needs git on PATH" >&2
		exit 2
	}
	term="${terms[0]}"
	declare -A represented
	printf 'path\tfile_first_added\tmatch_first_seen\tcommits_scanned\n'
	while IFS=$'\t' read -r file checkout repository vcs; do
		# One row per repository: the first matching file in corpus order is
		# its representative, so a repository with seven worktrees is walked once.
		rg -q -i -e "$term" -- "$file" || continue
		[[ -z "${represented[$repository]:-}" ]] || continue
		represented["$repository"]=1
		if [[ "$vcs" != "git" ]]; then
			printf '%s\tno-git\tno-git\t0\n' "$file"
			continue
		fi
		relative="$(realpath -m "$file")"
		relative="${relative#"$checkout"/}"
		mapfile -t commits < <(git -C "$checkout" log --reverse --format=%H -- "$relative" 2>/dev/null)
		if [[ ${#commits[@]} -eq 0 ]]; then
			printf '%s\tuntracked\tuntracked\t0\n' "$file"
			continue
		fi
		added="$(git -C "$checkout" log --diff-filter=A --format=%as -- "$relative" | tail -1)"
		first=""
		for commit in "${commits[@]}"; do
			if git -C "$checkout" show "$commit:$relative" 2>/dev/null | rg -q -i -e "$term"; then
				first="$(git -C "$checkout" log -1 --format=%as "$commit")"
				break
			fi
		done
		printf '%s\t%s\t%s\t%s\n' "$file" "${added:-unknown}" "${first:-unknown}" "${#commits[@]}"
	done < <(unit_map_source)
	;;
esac
