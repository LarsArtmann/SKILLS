# shellcheck shell=bash
# fresh_plan.sh: the `--plan` half of the `fresh` sub-command, sourced by
# scripts/libs.sh after lib/fresh.sh (the facts, the stamp and cmd_fresh, which
# dispatches here and whose self_test_fresh calls the plan half of the self-test
# below). `--plan` recomputes the evidence of the stamp, touches no report and
# decides the state of every report in the order of the contract (STALE-LIB,
# STALE-IMPORTS, STALE-USAGE, UNREACHABLE-BASE, FRESH; UNKNOWN when a value
# cannot be recomputed): one line per report with the action of its state, the
# state table the index reads (~/.cache/libs-sweep/<project>/fresh.tsv), exit 0
# when every report is FRESH.
declare -g -- project_dir json root_dir # the option state of common.sh, named so shellcheck reads this file alone

# The header of the report at hand (fresh_read_header) and the decision of the
# plan over it (fresh_plan): the state, its evidence and its action.
declare -g -A FRESH_HDR=()
declare -g -- FRESH_STATE='' FRESH_EVIDENCE='' FRESH_ACTION=''

# The states of the contract in their order, and the count of each over the
# reports of a run (fresh_count_reset, cmd_fresh_plan).
declare -g -A FRESH_COUNT=()
readonly -a FRESH_STATES=(STALE-LIB STALE-IMPORTS STALE-USAGE UNREACHABLE-BASE FRESH UNKNOWN)

# ---------- the header of a report ----------

# fresh_read_header FILE: FRESH_HDR, the header values of FILE keyed by header
# key (the first line of a key wins, as header_get reads); exit 1 with the
# reason in FRESH_WHY when the file cannot be read or has no frontmatter.
fresh_read_header() {
	local parsed='' key value
	FRESH_HDR=() FRESH_WHY=''
	if [[ ! -f "$1" || ! -r "$1" ]]; then
		FRESH_WHY="invalid report: $1 is not a readable file"
		return 1
	fi
	if ! parsed="$(header_lines "$1")"; then
		FRESH_WHY="invalid report: ${parsed:-$1 has no YAML frontmatter}"
		return 1
	fi
	while IFS=$'\t' read -r _ key value; do
		if [[ -n "$key" && -z "${FRESH_HDR[$key]+x}" ]]; then FRESH_HDR[$key]="$value"; fi
	done <<<"$parsed"
	return 0
}

# ---------- the state of one report ----------

# fresh_set STATE EVIDENCE ACTION: the decision of fresh_plan.
fresh_set() {
	FRESH_STATE="$1" FRESH_EVIDENCE="$2" FRESH_ACTION="$3"
}

# fresh_sites_then HEAD MODULE: the number of import sites of MODULE in the
# tree of HEAD of the project (git grep with the pass and the expression of
# the triage, the site rule of fresh_site_in), or ? when git cannot answer:
# the project is no repository, or the commit is gone.
fresh_sites_then() {
	local head="$1" module="$2" out l p rc=0 n=0
	local -a sites=()
	out="$(git -C "$T_PROJECT" grep -n -i -o -E -e "$OWNER_RE" "$head" -- ':(glob)**/*.go' ':(exclude,glob)**/vendor/**' ':(exclude,glob)**/*_test.go' 2>/dev/null)" || rc=$?
	if [[ "$rc" -gt 1 ]]; then
		printf '?'
		return 0
	fi
	while IFS= read -r l; do
		if [[ "$l" =~ ^[^:]+:(.+):([0-9]+):(.*)$ ]]; then sites+=("${BASH_REMATCH[1]}"$'\t'"${BASH_REMATCH[2]}"$'\t'"${BASH_REMATCH[3]//\"/}"); fi
	done <<<"$out"
	for l in "${sites[@]}"; do
		IFS=$'\t' read -r _ _ p <<<"$l"
		if fresh_site_in "$module" "$p"; then n=$((n + 1)); fi
	done
	printf '%d' "$n"
}

# fresh_evidence_has CELL NAME: exit 0 when the `yes` row that cites CELL, the
# last cell of a `yes` row of the coverage table, still stands: the project file
# CELL names as `file:line`, a `.go` file or a hand-written `.templ` source (the
# site scan reads `.go` files only, so a templ source reaches a row only through
# its evidence cell), exists and mentions NAME anywhere (a type is used through
# its constructor, `NewBuilder` names `Builder`), or is missing and untracked
# (generated, the output of `templ generate`, absent on a fresh clone): a
# generated file is no evidence of absence. Exit 1 when the file exists and does
# not name NAME, or is missing and tracked: the symbol is gone.
fresh_evidence_has() {
	local f text
	if [[ ! "$1" =~ ([A-Za-z0-9_./-]+\.(go|templ)):[0-9]+ ]]; then return 1; fi
	f="${BASH_REMATCH[1]#./}"
	[[ -f "$T_PROJECT/$f" ]] || ! git -C "$T_PROJECT" ls-files --error-unmatch -- "$f" >/dev/null 2>&1 || return 1 # missing and tracked: the symbol is gone
	[[ -f "$T_PROJECT/$f" ]] || return 0                                                                           # missing and untracked (generated): the row stands
	text="$(<"$T_PROJECT/$f")"
	[[ "$text" == *"$2"* ]]
}

# fresh_usage_evidence FILE DOSSIER: the evidence of STALE-USAGE of a tier A
# report, at most three items, nothing when the usage matches. The ledger is
# read by ledger_stats alone (the parser of check); the Used cell of a row
# comes from the line ledger_stats names. (1) A row that disagrees with the
# code of the project: a symbol `<package>.<Name>` of a row is used now when
# a file that imports one of the packages called <package> in the dossier
# names it through the qualifier of its import line (the alias, else the
# package name; a single-line `import "path"` names no alias; BR_SITES holds
# the sites); a `yes` row is also kept when the file of its evidence cell, a
# `.go` file or a hand-written `.templ` source, still mentions the name, or is
# missing and untracked (fresh_evidence_has keeps the row for a generated
# file). A row that disagrees
# gives `<Name>: yes, now no` or `<Name>: no, now yes`.
# A dot import hides every qualifier, so a report with one gets no row
# evidence. (2) exports_used against the recomputed ledger. (3) exports_total
# against the symbols of the dossier, with the names that differ; a report
# whose body declares `coverage: partial` may leave the set open (rule 7 of
# check) and skips this.
fresh_usage_evidence() {
	local file="$1" dossier="$2" k a b c line used name text pkg item m p q s f n l pair i ev re_pkg
	local -i found_yes=-1 found_rows=-1 declared=0 dot=0
	re_pkg='^- (github\.com/[^[:space:]]+) \(package ([A-Za-z0-9_-]+), '
	local -A now=() pks=() known=() pkg_of=() qmap=() fileq=() seenf=() exported=() listed=()
	local -a items=() syms=() keys=() useds=() evs=() rows=() files=()
	while IFS=$'\t' read -r k a b c; do
		case "$k" in
		found)
			case "$a" in yes) found_yes="$b" ;; rows) found_rows="$b" ;; declared) declared="$b" ;; esac
			;;
		sym) syms+=("$a"$'\t'"$b"$'\t'"$c") ;;
		esac
	done < <(ledger_stats "$file")
	if [[ "$found_rows" -lt 0 ]]; then
		printf 'no coverage table'
		return 0
	fi
	mapfile -t rows <"$file"
	for pair in "${syms[@]}"; do
		IFS=$'\t' read -r line name text <<<"$pair"
		IFS='|' read -r _ _ _ used ev _ <<<"${rows[$((line - 1))]}"
		used="${used#"${used%%[![:space:]]*}"}"
		used="${used%"${used##*[![:space:]]}"}"
		pkg="${text%.*}"
		if [[ "$used" != yes && "$used" != no ]] || [[ ! "$text" == *.* ]]; then continue; fi
		if [[ ! "$pkg" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then continue; fi # no package qualifier in the row: nothing to search for
		keys+=("${pkg,,}.$name") useds+=("$used") evs+=("$ev") pks[$pkg]=1
	done
	if ((${#pks[@]} > 0)); then
		while IFS= read -r l; do
			if [[ "$l" =~ $re_pkg ]]; then pkg_of["${BASH_REMATCH[1],,}"]="${BASH_REMATCH[2]}"; fi
		done < <(awk '/^## Packages[ \t\r]*$/ { on = 1; next } on && /^#/ { exit } on && /^- /' "$dossier")
		for p in "${!pkg_of[@]}"; do known["${pkg_of[$p]}"]=1; done
		for s in "${BR_SITES[@]}"; do
			IFS=$'\t' read -r f n p <<<"$s"
			pkg="${pkg_of[$p]:-}"
			if [[ -z "$pkg" || -z "${pks[$pkg]:-}" ]]; then continue; fi # not a package this report has rows for
			l="$(sed -n "${n}p" "$T_PROJECT/$f" 2>/dev/null)"
			if [[ "$l" != *\"* ]]; then continue; fi
			q="${l%%\"*}"
			q="${q#"${q%%[![:space:]]*}"}"
			q="${q%"${q##*[![:space:]]}"}"
			if [[ "$q" == . ]]; then
				dot=1
				continue
			fi
			if [[ "$q" == _ ]]; then continue; fi                          # a blank import references nothing
			if [[ ! "$q" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then q="$pkg"; fi # no alias: the qualifier is the package name
			if [[ "$q" == import ]]; then q="$pkg"; fi                     # the single-line `import "path"` of a generated templ file names no alias
			k="$f|$q"                                                      # the key is built apart: shfmt would space the pipe inside the subscript
			qmap["$k"]="$pkg"
			if [[ -z "${seenf[$f]:-}" ]]; then seenf[$f]=1 files+=("$f"); fi
			fileq[$f]+="${fileq[$f]:+|}$q"
		done
		if [[ "$dot" -eq 0 ]]; then
			for f in "${files[@]}"; do
				while IFS= read -r m; do
					q="${m%%.*}"
					k="$f|$q"
					now["${qmap[$k]:-?}.${m#*.}"]=1
				done < <(rg -o --no-filename -e "\b(${fileq[$f]})\.[A-Z][A-Za-z0-9_]*" "$T_PROJECT/$f" 2>/dev/null || true)
			done
			for i in "${!keys[@]}"; do
				if [[ -z "${known[${keys[$i]%.*}]:-}" ]]; then continue; fi # the qualifier of the row is no package of the dossier
				case "${useds[$i]}" in
				yes) if [[ -z "${now[${keys[$i]}]:-}" ]] && ! fresh_evidence_has "${evs[$i]}" "${keys[$i]#*.}"; then items+=("${keys[$i]#*.}: yes, now no"); fi ;;
				no) if [[ -n "${now[${keys[$i]}]:-}" ]]; then items+=("${keys[$i]#*.}: no, now yes"); fi ;;
				esac
			done
		fi
	fi
	if [[ "${FRESH_HDR[exports_used]:-}" != "$found_yes" ]]; then items+=("exports_used ${FRESH_HDR[exports_used]:-?}, now $found_yes yes rows"); fi
	if [[ "$declared" -eq 0 || "${FRESH_HDR[status]:-}" != partial ]] && [[ -f "$dossier" ]]; then
		for pair in "${syms[@]}"; do
			IFS=$'\t' read -r _ name _ <<<"$pair"
			listed[$name]=1
		done
		while IFS= read -r item; do
			name="$(symbol_name "$item")"
			[[ -z "$name" ]] || exported[$name]=1
		done < <(dossier_symbols "$dossier")
		if [[ "${FRESH_HDR[exports_total]:-}" != "${#exported[@]}" ]]; then
			ev="exports_total ${FRESH_HDR[exports_total]:-?}, now ${#exported[@]} exported"
			for name in "${!exported[@]}"; do if [[ -z "${listed[$name]:-}" ]]; then ev+="; $name: absent, now exported"; fi; done
			for name in "${!listed[@]}"; do if [[ -z "${exported[$name]:-}" ]]; then ev+="; $name: listed, now gone"; fi; done
			items+=("$ev")
		fi
	fi
	if ((${#items[@]} == 0)); then return 0; fi
	items=("${items[@]:0:3}")
	fresh_join '; ' "${items[@]}"
}

# fresh_plan FILE: the state of one report in FRESH_STATE: the first state of
# the contract whose condition holds, in the order of its table; UNKNOWN when
# the header cannot be read, an evidence key is not stamped, or a value cannot
# be recomputed while nothing else differs. The evidence is in FRESH_EVIDENCE,
# the action of the state in FRESH_ACTION (empty for FRESH). Nothing is written.
fresh_plan() {
	local file="$1" tier module tag old head key n api='' ev=''
	local -a keys missing=() reasons=()
	FRESH_STATE='' FRESH_EVIDENCE='' FRESH_ACTION=''
	if ! fresh_read_header "$file"; then
		fresh_set UNKNOWN "invalid report: $FRESH_WHY" 'fix the header, then run: libs.sh check'
		return 0
	fi
	tier="${FRESH_HDR[tier]:-}" module="${FRESH_HDR[module]:-}"
	if [[ "$tier" != [ABC] || -z "$module" ]]; then
		fresh_set UNKNOWN 'tier or module is missing from the header' 'fix the header, then run: libs.sh check'
		return 0
	fi
	keys=(lib_tag)
	if [[ "$tier" == A ]]; then keys+=(lib_api_hash consumer_imports_hash consumer_head); fi
	for key in "${keys[@]}"; do
		if [[ -z "${FRESH_HDR[$key]:-}" || "${FRESH_HDR[$key]}" == SCRIPT ]]; then missing+=("$key"); fi
	done
	if ((${#missing[@]} > 0)); then
		fresh_set UNKNOWN "$(fresh_join ', ' "${missing[@]}") not stamped" 'stamp the report: libs.sh fresh --stamp'
		return 0
	fi
	# The facts run as a condition: the dossier generation of brief_dossier tolerates its failing helpers
	# only where errexit is ignored (the stamp calls it the same way, inside its own condition).
	if ! fresh_facts "$module" "$tier"; then
		fresh_set UNKNOWN "the facts of $module could not be computed" "run: libs.sh brief $project_dir"
		return 0
	fi
	tag="$BR_TAG"
	if ! fresh_value_ok lib_tag "$tag"; then tag=none; fi # not checked out is no tag
	api=''
	if [[ "$tier" != A ]]; then
		: # tier B and C reports carry no API hash
	elif [[ -z "$FRESH_CHECKOUT" ]]; then
		reasons+=("lib_api_hash cannot be recomputed: no checkout of $FRESH_LIB under $root_dir")
	elif fresh_api_hash "$BR_DOSSIER" "$FRESH_LIB"; then
		api="$FRESH_VALUE"
	else
		reasons+=("lib_api_hash cannot be recomputed: $FRESH_WHY")
	fi
	# STALE-LIB: the newest tag of the train differs, or the API hash.
	old="${FRESH_HDR[lib_tag]}"
	if [[ "$old" != "$tag" ]]; then
		FRESH_EVIDENCE="lib_tag $old, newest $tag"
		if [[ -z "$FRESH_CHECKOUT" ]]; then
			FRESH_EVIDENCE+=" ($FRESH_LIB is not checked out under $root_dir)"
		elif [[ "$old" != none && "$tag" != none ]] && n="$(git -C "$FRESH_CHECKOUT" rev-list --count "$old..$tag" 2>/dev/null)" && [[ "$n" =~ ^[0-9]+$ ]]; then
			FRESH_EVIDENCE+=", $n commit$( ((n == 1)) || printf s) between the two tags"
		fi
		if [[ -n "$api" && "$api" != "${FRESH_HDR[lib_api_hash]}" ]]; then FRESH_EVIDENCE+=", api changed at $tag"; fi
		fresh_set STALE-LIB "$FRESH_EVIDENCE" "re-review the library at $tag"
		return 0
	fi
	if [[ "$tier" != A ]]; then
		fresh_set FRESH "lib_tag $tag, nothing differs" ''
		return 0
	fi
	if [[ -n "$api" && "$api" != "${FRESH_HDR[lib_api_hash]}" ]]; then
		fresh_set STALE-LIB "api changed at $tag" "re-review the library at $tag"
		return 0
	fi
	# STALE-IMPORTS: the import lines that name the module.
	head="${FRESH_HDR[consumer_head]}"
	fresh_imports_hash "$module"
	# shellcheck disable=SC2153  # FRESH_SITES is filled by fresh_module_sites in lib/fresh.sh
	if [[ "$FRESH_VALUE" != "${FRESH_HDR[consumer_imports_hash]}" ]]; then
		fresh_set STALE-IMPORTS "import sites: $(fresh_sites_then "$head" "$module") at ${head:0:8}, ${#FRESH_SITES[@]} now" 're-verify the import sites, then stamp'
		return 0
	fi
	# STALE-USAGE: the coverage ledger against the code and the dossier.
	ev="$(fresh_usage_evidence "$file" "$BR_DOSSIER")" || ev="the usage could not be recomputed"
	if [[ -n "$ev" ]]; then
		fresh_set STALE-USAGE "$ev" 'recount the coverage ledger, then stamp'
		return 0
	fi
	# UNREACHABLE-BASE: the commit of the stamp is gone from the history of the project.
	if [[ "$head" != none ]] && ! git -C "$T_PROJECT" merge-base --is-ancestor "$head" HEAD 2>/dev/null; then
		n="$(git -C "$T_PROJECT" rev-parse --verify HEAD 2>/dev/null || printf none)"
		fresh_set UNREACHABLE-BASE "consumer_head ${head:0:8}, HEAD ${n:0:8}" 'rebase is not possible: the base commit is gone, compare consumer_files_hash by hand'
		return 0
	fi
	if ((${#reasons[@]} > 0)); then
		fresh_set UNKNOWN "$(fresh_join '; ' "${reasons[@]}")" 'recompute the evidence by hand, then stamp'
		return 0
	fi
	fresh_set FRESH "lib_tag $tag, nothing differs" ''
	return 0
}

# ---------- the plan over the reports ----------

# fresh_json_state SLUG: the JSON object of the planned report (the FRESH_* decision of fresh_plan).
fresh_json_state() {
	printf '{"slug":%s,"state":%s,"evidence":%s,"action":%s}' "$(json_string "$1")" "$(json_string "$FRESH_STATE")" "$(json_string "$FRESH_EVIDENCE")" "$(json_string "$FRESH_ACTION")"
}

# fresh_count_reset: FRESH_COUNT, one zero per state.
fresh_count_reset() {
	local s
	FRESH_COUNT=()
	for s in "${FRESH_STATES[@]}"; do FRESH_COUNT[$s]=0; done
}

# fresh_summary_line TOTAL: the summary line of the plan from FRESH_COUNT;
# UNKNOWN, the state outside the contract, is named only when a report has it.
fresh_summary_line() {
	printf 'fresh: %d report(s): FRESH %d, STALE-LIB %d, STALE-IMPORTS %d, STALE-USAGE %d, UNREACHABLE-BASE %d' "$1" "${FRESH_COUNT[FRESH]}" "${FRESH_COUNT["STALE-LIB"]}" "${FRESH_COUNT["STALE-IMPORTS"]}" "${FRESH_COUNT["STALE-USAGE"]}" "${FRESH_COUNT["UNREACHABLE-BASE"]}"
	[[ "${FRESH_COUNT[UNKNOWN]}" -eq 0 ]] || printf ', UNKNOWN %d' "${FRESH_COUNT[UNKNOWN]}"
	printf '\n'
}

# fresh_summary_json TOTAL: the same counts as a JSON object keyed by state.
fresh_summary_json() {
	local s text="{\"total\":$1"
	for s in "${FRESH_STATES[@]}"; do
		if [[ "$s" != UNKNOWN || "${FRESH_COUNT[$s]}" -ne 0 ]]; then text+=",$(json_string "$s"):${FRESH_COUNT[$s]}"; fi
	done
	printf '%s}' "$text"
}

# cmd_fresh_plan FILES...: the plan over the reports: one line per report with
# the action line of its state, then the summary line; with --json one object.
# The state table of the index, <cache>/libs-sweep/<project>/fresh.tsv, is
# rewritten atomically in both modes: the states of this run, then the lines
# of the last run for the reports it did not plan (a --report run plans a
# part). Exit 0 when every report is FRESH, else 1.
cmd_fresh_plan() {
	local file slug state tsv tmp rc=0 j_list=''
	local -A planned=()
	local -a lines=() rows=() order=()
	fresh_count_reset
	for file in "$@"; do
		fresh_plan "$file"
		state="$FRESH_STATE"
		slug="$(header_get "$file" slug)"
		if [[ -z "$slug" ]]; then
			slug="${file##*/}"
			slug="${slug%.md}"
		fi
		FRESH_COUNT[$state]=$((${FRESH_COUNT[$state]} + 1))
		if [[ "$state" != FRESH ]]; then rc=1; fi
		lines+=("fresh: $state $slug: $FRESH_EVIDENCE")
		if [[ -n "$FRESH_ACTION" ]]; then lines+=("  action: $FRESH_ACTION"); fi
		j_list+="${j_list:+,}$(fresh_json_state "$slug")"
		planned[$slug]="$state"
		order+=("$slug")
	done
	tsv="$HOME/.cache/libs-sweep/${project_dir##*/}/fresh.tsv"
	if [[ -f "$tsv" ]]; then
		while IFS=$'\t' read -r slug state; do
			if [[ -n "$slug" && -z "${planned[$slug]+x}" && "$state" == [A-Z]* ]]; then rows+=("$slug"$'\t'"$state"); fi
		done <"$tsv"
	fi
	for slug in "${order[@]}"; do rows+=("$slug"$'\t'"${planned[$slug]}"); done
	if mkdir -p "${tsv%/*}" && tmp="$(mktemp "${tsv%/*}/.fresh.XXXXXX")" && printf '%s\n' "${rows[@]}" >"$tmp" && mv -f "$tmp" "$tsv"; then
		:
	else
		warn "fresh: $tsv could not be written"
	fi
	if [[ "$json" -eq 1 ]]; then
		printf '{"project":%s,"reports":[%s],"summary":%s}\n' "$(json_string "$project_dir")" "$j_list" "$(fresh_summary_json "$#")"
	else
		if ((${#lines[@]} > 0)); then printf '%s\n' "${lines[@]}"; fi
		fresh_summary_line "$#"
	fi
	return "$rc"
}

# ---------- the self-test ----------

# self_test_fresh_plan HOME LIB APP IMP REPORT CANDREP COPIES: the plan half of
# the self-test of fresh, the states of the contract in their order, through
# fixture_run on the fixture self_test_fresh of lib/fresh.sh built and stamped
# before the call (a local of that function is invisible here, so its paths come
# as parameters). Nothing is written into a report.
self_test_fresh_plan() {
	local home="$1" lib="$2" app="$3" imp="$4" report="$5" candrep="$6" copies="$7"
	local tsv c1 c2 c3 # the state table of the plan, the heads of the consumer before and after its commits
	local sum_all_fresh='fresh: 3 report(s): FRESH 3, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local sum_lib='fresh: 1 report(s): FRESH 0, STALE-LIB 1, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local sum_imp='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 1, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local sum_use='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 1, UNREACHABLE-BASE 0'
	local sum_base='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 1'
	local sum_unknown='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0, UNKNOWN 1'
	local sum_fresh='fresh: 1 report(s): FRESH 1, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local bt=$'\x60' # a backtick, kept out of the source so no lint takes it for code
	# --plan: the states of the contract in its order. Most runs plan the tier A report alone (--report);
	# the other reports keep their state in fresh.tsv. Nothing is written into a report.
	tsv="$home/.cache/libs-sweep/fixture-app/fresh.tsv"
	assert_exit 'fresh: --plan exits 0 when every report is FRESH' 0 fixture_run fresh "$app" --plan
	assert_eq 'fresh: --plan prints one line per report, then the summary' "fresh: FRESH fixture-cand: lib_tag v0.2.0, nothing differs"$'\n'"fresh: FRESH fixture-gone: lib_tag none, nothing differs"$'\n'"fresh: FRESH fixture-lib: lib_tag v0.1.0, nothing differs"$'\n'"$sum_all_fresh" "$CAPTURED"
	assert_has 'fresh: --plan builds no dossier for a tier B report either' "$CAPTURED_ERR" 'dossier: skipped (tier B compares its tag only)'
	assert_eq 'fresh: fresh.tsv has one line per report with its state' $'fixture-cand\tFRESH\nfixture-gone\tFRESH\nfixture-lib\tFRESH' "$(cat "$tsv")"
	cp "$candrep" "$copies/cand.stamped"
	sed -i '/^lib_tag: /d' "$candrep"
	assert_exit 'fresh: --plan exits 1 for a report without a stamp' 1 fixture_run fresh "$app" --plan --report "$candrep"
	assert_eq 'fresh: an unstamped report is UNKNOWN with the way out' "fresh: UNKNOWN fixture-cand: lib_tag not stamped"$'\n'"  action: stamp the report: libs.sh fresh --stamp"$'\n'"$sum_unknown" "$CAPTURED"
	cp "$copies/cand.stamped" "$candrep"

	# STALE-LIB: the API hash alone, then the tag of the library, which moves to v0.2.0 with a new function.
	sed -i 's/^lib_api_hash: .*/lib_api_hash: 0000000000000000000000000000000000000000000000000000000000000000/' "$report"
	assert_exit 'fresh: --plan exits 1 for a changed API hash' 1 fixture_run fresh "$app" --plan --report "$report"
	assert_eq 'fresh: STALE-LIB on the API hash alone' "fresh: STALE-LIB fixture-lib: api changed at v0.1.0"$'\n'"  action: re-review the library at v0.1.0"$'\n'"$sum_lib" "$CAPTURED"
	cp "$copies/stamped.2" "$report"
	printf 'package fixturelib\n\n// Mul returns the product of a and b.\nfunc Mul(a, b int) int { return a * b }\n' >"$lib/mul.go"
	brief_fixture_git "$lib" add -A
	brief_fixture_git "$lib" commit -q -m 'the second function'
	brief_fixture_git "$lib" tag -a -m 'v0.2.0' v0.2.0
	assert_exit 'fresh: --plan exits 1 after the tag of the library moved' 1 fixture_run fresh "$app" --plan --report "$report"
	assert_eq 'fresh: STALE-LIB names both tags, the commits between them and the API' "fresh: STALE-LIB fixture-lib: lib_tag v0.1.0, newest v0.2.0, 1 commit between the two tags, api changed at v0.2.0"$'\n'"  action: re-review the library at v0.2.0"$'\n'"$sum_lib" "$CAPTURED"
	# The re-review: the ledger lists the new symbol with its counts and lib_tag stays at the old tag, because the stamp
	# judges the ledger against the dossier of the newest tag (fresh_symbols); a ledger name of no tag is still refused.
	sed -i -e 's/^verdict: USED$/verdict: ADOPTED/' -e 's/^score_applicable: 1$/score_applicable: 2/' -e 's/^exports_total: 1$/exports_total: 2/' -e "s#^| ${bt}fixturelib.Add${bt} | func | yes | ${bt}main.go:5${bt} |\$#&\\n| ${bt}fixturelib.Mul${bt} | func | no | not used |#" "$report"
	mkdir -p "$copies/nowhere" && sed 's/fixturelib.Mul/fixturelib.Nop/' "$report" >"$copies/nowhere/fixture-lib.md"
	assert_exit 'fresh: a ledger name that exists at no tag is refused' 1 fixture_run fresh "$app" --stamp --report "$copies/nowhere/fixture-lib.md"
	assert_has 'fresh: the refusal names the symbol unknown to the dossier of the newest tag' "$CAPTURED" 'the coverage ledger against the dossier of v0.2.0, the newest tag: symbols missing from the coverage table: fixturelib.Mul; symbols unknown to the dossier: Nop'
	assert_exit 'fresh: the re-reviewed report is stamped with the old lib_tag still in its header' 0 fixture_run fresh "$app" --stamp --report "$report"
	assert_eq 'fresh: the stamp moves lib_tag to the newest tag' 'lib_tag: v0.2.0' "$(sed -n '/^lib_tag: /p' "$report")"
	assert_exit 'fresh: --plan exits 0 again after the stamp' 0 fixture_run fresh "$app" --plan --report "$report"
	assert_eq 'fresh: a re-stamped report is FRESH' "fresh: FRESH fixture-lib: lib_tag v0.2.0, nothing differs"$'\n'"$sum_fresh" "$CAPTURED"

	# STALE-IMPORTS: a second import site of the module, then its commit and the stamp.
	printf 'package main\n\nimport "%s"\n\nvar _ = fixturelib.Add\n' "$imp" >"$app/extra.go"
	c1="$(git -C "$app" rev-parse HEAD)"
	assert_exit 'fresh: --plan exits 1 after a new import site of the module' 1 fixture_run fresh "$app" --plan --report "$report"
	assert_eq 'fresh: STALE-IMPORTS names the sites then and now' "fresh: STALE-IMPORTS fixture-lib: import sites: 1 at ${c1:0:8}, 2 now"$'\n'"  action: re-verify the import sites, then stamp"$'\n'"$sum_imp" "$CAPTURED"
	brief_fixture_git "$app" add -A
	brief_fixture_git "$app" commit -q -m 'the second site'
	c2="$(git -C "$app" rev-parse HEAD)"
	assert_exit 'fresh: the report is stamped with the second site' 0 fixture_run fresh "$app" --stamp --report "$report"
	cp "$report" "$copies/plan.fresh"

	# STALE-USAGE: one ledger row flipped; the header stays consistent, so check alone sees nothing.
	sed -i -e 's/^verdict: ADOPTED$/verdict: USED/' -e 's/^score_leveraged: 1$/score_leveraged: 2/' -e 's/^exports_used: 1$/exports_used: 2/' -e "s#^| ${bt}fixturelib.Mul${bt} | func | no | not used |\$#| ${bt}fixturelib.Mul${bt} | func | yes | ${bt}main.go:5${bt} |#" "$report"
	assert_exit 'fresh: check alone passes the flipped row' 0 fixture_run check "$app"
	assert_eq 'fresh: check counts the flipped report as valid' 'valid: 3, invalid: 0, legacy: 0' "$CAPTURED"
	assert_exit 'fresh: --plan exits 1 after a ledger row is flipped' 1 fixture_run fresh "$app" --plan --report "$report"
	assert_eq 'fresh: STALE-USAGE names the symbol' "fresh: STALE-USAGE fixture-lib: Mul: yes, now no"$'\n'"  action: recount the coverage ledger, then stamp"$'\n'"$sum_use" "$CAPTURED"
	cp "$copies/plan.fresh" "$report"

	# UNREACHABLE-BASE: the commit of the stamp is amended away.
	brief_fixture_git "$app" commit -q --amend -m 'the second site, amended'
	c3="$(git -C "$app" rev-parse HEAD)"
	assert_exit 'fresh: --plan exits 1 after an amend in the consumer' 1 fixture_run fresh "$app" --plan --report "$report"
	assert_eq 'fresh: UNREACHABLE-BASE names both heads' "fresh: UNREACHABLE-BASE fixture-lib: consumer_head ${c2:0:8}, HEAD ${c3:0:8}"$'\n'"  action: rebase is not possible: the base commit is gone, compare consumer_files_hash by hand"$'\n'"$sum_base" "$CAPTURED"

	# The order of the contract: a report stale on both sides reads STALE-LIB.
	sed -i -e 's/^lib_tag: .*/lib_tag: v0.1.0/' -e 's/^consumer_imports_hash: .*/consumer_imports_hash: 0000000000000000000000000000000000000000000000000000000000000000/' "$report"
	assert_exit 'fresh: --plan exits 1 for a report stale on both sides' 1 fixture_run fresh "$app" --plan --report "$report"
	assert_eq 'fresh: a report stale on both sides reads STALE-LIB, the first state of the contract' 'fresh: STALE-LIB fixture-lib: lib_tag v0.1.0, newest v0.2.0, 1 commit between the two tags' "${CAPTURED%%$'\n'*}"
	cp "$copies/plan.fresh" "$report"

	# Every report at once: the state table, the JSON object, the index.
	assert_exit 'fresh: --plan over every report exits 1 while one is not FRESH' 1 fixture_run fresh "$app" --plan
	assert_eq 'fresh: fresh.tsv carries the state of every report' $'fixture-cand\tFRESH\nfixture-gone\tFRESH\nfixture-lib\tUNREACHABLE-BASE' "$(cat "$tsv")"
	assert_exit 'fresh: --stamp after the amend exits 0' 0 fixture_run fresh "$app" --stamp
	assert_exit 'fresh: --plan --json exits 0' 0 fixture_run fresh "$app" --plan --json
	assert_eq 'fresh: --plan --json prints the reports array and the summary' "{\"project\":\"$app\",\"reports\":[{\"slug\":\"fixture-cand\",\"state\":\"FRESH\",\"evidence\":\"lib_tag v0.2.0, nothing differs\",\"action\":\"\"},{\"slug\":\"fixture-gone\",\"state\":\"FRESH\",\"evidence\":\"lib_tag none, nothing differs\",\"action\":\"\"},{\"slug\":\"fixture-lib\",\"state\":\"FRESH\",\"evidence\":\"lib_tag v0.2.0, nothing differs\",\"action\":\"\"}],\"summary\":{\"total\":3,\"STALE-LIB\":0,\"STALE-IMPORTS\":0,\"STALE-USAGE\":0,\"UNREACHABLE-BASE\":0,\"FRESH\":3}}" "$CAPTURED"
	assert_exit 'fresh: index --write exits 0 over the state table' 0 fixture_run index "$app" --write
	assert_eq 'fresh: the index shows the Freshness column from fresh.tsv' 3 "$(rg -c '<td>FRESH</td>' "$app/docs/review/libs/index.html")"
}

# self_test_fresh_plan_usage FX APP DOSSIER REPORT COPIES: the plan half of the
# self-test of fresh between the helpers in-process of the stamp:
# fresh_read_header and fresh_usage_evidence against the code of the fixture
# consumer and the dossier of its library.
self_test_fresh_plan_usage() {
	local fx="$1" app="$2" dossier="$3" report="$4" copies="$5"
	local bt=$'\x60' # a backtick, kept out of the source so no lint takes it for code
	# fresh_usage_evidence reads the ledger with ledger_stats, the code of the project and the dossier.
	T_PROJECT="$app"
	brief_scan_sites # the import sites of the project: the usage of a symbol is searched behind the qualifier of its import line
	fresh_read_header "$report"
	assert_eq 'fresh_read_header: the header values keyed by key' v0.2.0 "${FRESH_HDR[lib_tag]}"
	assert_eq 'fresh_usage_evidence: nothing when the ledger matches the code and the dossier' '' "$(fresh_usage_evidence "$report" "$dossier/fixture-lib/v0.2.0.md")"
	sed -e "s#^| ${bt}fixturelib.Mul${bt} | func | no | not used |\$#| ${bt}fixturelib.Mul${bt} | func | yes | ${bt}main.go:5${bt} |#" -e 's/^exports_total: 2$/exports_total: 1/' "$report" >"$copies/usage.md"
	fresh_read_header "$copies/usage.md"
	assert_eq 'fresh_usage_evidence: a flipped row, the count, the total' 'Mul: yes, now no; exports_used 1, now 2 yes rows; exports_total 1, now 2 exported' "$(fresh_usage_evidence "$copies/usage.md" "$dossier/fixture-lib/v0.2.0.md")"
	mv "$app/extra.go" "$fx/extra.go.away" # a tracked file that is missing; gen/templ.go below is untracked and missing
	sed -e "s#^| ${bt}fixturelib.Mul${bt} | func | no | not used |\$#| ${bt}fixturelib.Mul${bt} | func | yes | ${bt}gen/templ.go:5${bt} |#" -e 's/^exports_used: 1$/exports_used: 2/' "$report" >"$copies/usage.gen.md"
	sed 's#gen/templ.go#extra.go#' "$copies/usage.gen.md" >"$copies/usage.tracked.md"
	fresh_read_header "$copies/usage.gen.md" # the header of both variants: the counts of their two yes rows
	assert_eq 'fresh_usage_evidence: a yes row whose evidence file is missing and untracked (generated) is skipped, not gone' '' "$(fresh_usage_evidence "$copies/usage.gen.md" "$dossier/fixture-lib/v0.2.0.md")"
	assert_eq 'fresh_usage_evidence: a yes row whose evidence file is missing but tracked counts as gone' 'Mul: yes, now no' "$(fresh_usage_evidence "$copies/usage.tracked.md" "$dossier/fixture-lib/v0.2.0.md")"
	# A templ consumer: the usage of a row sits in a hand-written .templ source, and the generated
	# Go file imports the package with the single-line `import "path"`.
	printf 'package page\n\n// fixturelib.Mul renders here.\n' >"$app/page.templ"
	sed -e "s#^| ${bt}fixturelib.Mul${bt} | func | no | not used |\$#| ${bt}fixturelib.Mul${bt} | func | yes | ${bt}page.templ:3${bt} |#" -e 's/^exports_used: 1$/exports_used: 2/' "$report" >"$copies/usage.templ.md"
	fresh_read_header "$copies/usage.templ.md"
	assert_eq 'fresh_usage_evidence: a yes row that cites a hand-written .templ line stands while that file names the symbol' '' "$(fresh_usage_evidence "$copies/usage.templ.md" "$dossier/fixture-lib/v0.2.0.md")"
	printf 'package page\n\n// nothing of the library here.\n' >"$app/blank.templ"
	sed 's#page\.templ:3#blank.templ:3#' "$copies/usage.templ.md" >"$copies/usage.templ.gone.md"
	fresh_read_header "$copies/usage.templ.gone.md"
	assert_eq 'fresh_usage_evidence: a yes row that cites a .templ line is gone once that file no longer names the symbol' 'Mul: yes, now no' "$(fresh_usage_evidence "$copies/usage.templ.gone.md" "$dossier/fixture-lib/v0.2.0.md")"
	mkdir -p "$app/gen"
	printf 'package main\n\nimport "github.com/larsartmann/fixture-lib"\n\nvar _ = fixturelib.Mul\n' >"$app/gen/single.go" # untracked, like the output of templ generate
	brief_scan_sites
	sed -e "s#^| ${bt}fixturelib.Mul${bt} | func | no | not used |\$#| ${bt}fixturelib.Mul${bt} | func | yes | ${bt}extra.go:9${bt} |#" -e 's/^exports_used: 1$/exports_used: 2/' "$report" >"$copies/usage.single.md"
	fresh_read_header "$copies/usage.single.md"
	assert_eq 'fresh_usage_evidence: a reference in a generated file behind a single-line import is found through the package name' '' "$(fresh_usage_evidence "$copies/usage.single.md" "$dossier/fixture-lib/v0.2.0.md")"
}
