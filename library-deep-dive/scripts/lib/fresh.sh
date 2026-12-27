# shellcheck shell=bash
# fresh.sh: the `fresh` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/brief.sh (the dossiers, the trains and the import sites) and the
# facts layer of lib/triage.sh. fresh answers whether a report header still
# describes the code. `--stamp` writes the six evidence keys of the contract
# into the frontmatter of the complete reports of a project, so the model never
# types a hash: the library side (lib_tag, lib_api_hash) comes from the dossier
# of the train that owns the module of the report, the consumer side
# (consumer_imports_hash, consumer_files_hash, consumer_head) from the project,
# and reviewed_at from the clock. A report that is invalid, not complete, or
# whose evidence cannot be computed in the shape the contract demands is refused
# with a reason and stays as it is; the body is never touched. `--plan` recomputes
# the same evidence, touches no report and decides the state of every report in
# the order of the contract (STALE-LIB, STALE-IMPORTS, STALE-USAGE,
# UNREACHABLE-BASE, FRESH; UNKNOWN when a value cannot be recomputed): one line
# per report with the action of its state, the state table the index reads
# (~/.cache/libs-sweep/<project>/fresh.tsv), exit 0 when every report is FRESH.
declare -g -- project_dir json plan stamp reports root_dir # the option state of common.sh, named so shellcheck reads this file alone

# The evidence of the report being stamped: the new values keyed by header key,
# the keys its tier takes and those its header lacks (both in the order of the
# key table of the contract), and the reason of the last refusal.
declare -g -A FRESH_VAL=()
declare -g -a FRESH_KEYS=() FRESH_NEW=()
declare -g -- FRESH_WHY='' FRESH_VALUE=''

# The current facts of the report at hand, read by both halves: its library and
# checkout (fresh_facts), the import sites of its module (fresh_module_sites),
# its header (fresh_read_header) and the decision of the plan (fresh_plan).
declare -g -A FRESH_HDR=() FRESH_COUNT=()
declare -g -a FRESH_SITES=()
declare -g -- FRESH_LIB='' FRESH_CHECKOUT='' FRESH_STATE='' FRESH_EVIDENCE='' FRESH_ACTION=''
readonly -a FRESH_STATES=(STALE-LIB STALE-IMPORTS STALE-USAGE UNREACHABLE-BASE FRESH UNKNOWN)

# ---------- the evidence values ----------

# fresh_hash: the sha256 of the standard input, 64 lowercase hex characters.
fresh_hash() {
	sha256sum | cut -d ' ' -f1
}

# fresh_api_text DOSSIER: the `## API` section of a dossier reduced to its go
# doc text: the inside of every fenced block, in file order, byte for byte as
# the block holds it (for one imported package the `go doc -all` output). The
# `### package` headings, the info lines, the fence lines and every other
# section stay out; a fence of another length inside a block is content
# (brief_fence), and so is a heading line inside a block. Exit 1 when the
# section has no fence: the project imports no package of the train.
fresh_api_text() {
	awk '
		/^## API[ \t\r]*$/ { on = 1; next }
		!on { next }
		!fence && /^##? / { exit }
		!fence && /^`+text[ \t\r]*$/ { match($0, /^`+/); len = RLENGTH; fence = 1; any = 1; next }
		fence && /^`+[ \t\r]*$/ { match($0, /^`+/); if (RLENGTH == len) fence = 0; else print; next }
		fence { print }
		END { exit any ? 0 : 1 }
	' "$1"
}

# fresh_api_hash DOSSIER LIB: the sha256 of the go doc text of the imported
# packages (fresh_api_text). The hash comes from the pipe, never through a
# variable: a trailing empty line of the go doc output is part of the surface.
# Exit 1 with the reason in FRESH_WHY when the dossier has no such text.
fresh_api_hash() {
	local h
	if ! h="$(fresh_api_text "$1" | fresh_hash)"; then
		FRESH_WHY="the dossier of $2 has no go doc text of an imported package ($1); run: libs.sh brief $project_dir"
		return 1
	fi
	FRESH_VALUE="$h"
	return 0
}

# fresh_site_in MODULE PATH: exit 0 when the import site PATH belongs to MODULE:
# the module path itself or a sub-package of it, never the path of a nested
# module (the longest match rule of the contract; the modules of the checkout
# are known once fresh_facts ran). Case does not matter.
fresh_site_in() {
	local m="${1,,}" p="${2,,}"
	[[ "$p" == "$m" || "$p" == "$m"/* ]] || return 1
	((${#BR_MOD_DIR[@]} > 0)) || return 0
	[[ "$(brief_train_of "$p")" == "$(brief_train_of "$m")" ]]
}

# fresh_module_sites MODULE: FRESH_SITES, the lines of BR_SITES whose path
# belongs to MODULE (fresh_site_in), in file order.
fresh_module_sites() {
	local s p
	FRESH_SITES=()
	for s in "${BR_SITES[@]}"; do
		IFS=$'\t' read -r _ _ p <<<"$s"
		if fresh_site_in "$1" "$p"; then FRESH_SITES+=("$s"); fi
	done
	return 0
}

# fresh_imports_hash MODULE: the sha256 of the import sites of MODULE in the
# project, one `file<TAB>line<TAB>path` line per first-party import line that
# names the module (fresh_module_sites), sorted; the value is in FRESH_VALUE.
fresh_imports_hash() {
	fresh_module_sites "$1"
	FRESH_VALUE="$({ if ((${#FRESH_SITES[@]} > 0)); then printf '%s\n' "${FRESH_SITES[@]}"; fi; } | sort | fresh_hash)"
}

# fresh_files_hash MODULE: the sha256 over the sha256 sum of every importing
# file of MODULE: the files of its import sites, once each and sorted, summed
# relative to the project; the value is in FRESH_VALUE. Exit 1 with the reason
# in FRESH_WHY without an importing file, or when one of them cannot be read.
fresh_files_hash() {
	local -A seen=()
	local -a files=()
	local s f sums
	fresh_module_sites "$1"
	for s in "${FRESH_SITES[@]}"; do
		IFS=$'\t' read -r f _ <<<"$s"
		if [[ -z "$f" || -n "${seen[$f]:-}" ]]; then continue; fi
		seen[$f]=1
		files+=("$f")
	done
	if ((${#files[@]} == 0)); then
		FRESH_WHY='no Go file of the project imports a package of the module, so there is no importing file to sum'
		return 1
	fi
	mapfile -t files < <(printf '%s\n' "${files[@]}" | sort)
	if ! sums="$(cd "$T_PROJECT" && sha256sum -- "${files[@]}")"; then
		FRESH_WHY="an importing file of $T_PROJECT could not be read"
		return 1
	fi
	FRESH_VALUE="$(printf '%s\n' "$sums" | fresh_hash)"
	return 0
}

# fresh_consumer_head PROJECT: the commit of PROJECT, 40 lowercase hex
# characters, in FRESH_VALUE; exit 1 with the reason in FRESH_WHY outside a git
# repository (a reason set in a $(...) would be lost, so nothing is printed).
fresh_consumer_head() {
	local head=''
	FRESH_WHY=''
	if head="$(git -C "$1" rev-parse --verify HEAD 2>/dev/null)" && [[ "$head" =~ ^[0-9a-f]{40}$ ]]; then
		FRESH_VALUE="$head"
		return 0
	fi
	FRESH_WHY="$1 is not a git repository, so there is no commit to record"
	return 1
}

# fresh_value_ok KEY VALUE: exit 0 when VALUE keeps the format rule of KEY (a
# row of KEY_RULES), or when KEY has no rule.
fresh_value_ok() {
	local keys re _
	while IFS=$'\t' read -r keys re _; do
		if [[ ",$keys," != *",$1,"* ]]; then continue; fi
		[[ "$2" =~ $re ]]
		return
	done <<<"$KEY_RULES"
	return 0
}

# fresh_join SEP TEXT...: the texts joined with SEP.
fresh_join() {
	local sep="$1" s='' p
	shift
	for p in "$@"; do s+="${s:+$sep}$p"; done
	printf '%s' "$s"
}

# ---------- the facts of a report ----------

# fresh_facts MODULE TIER: the current library side of a report, for both
# halves: FRESH_LIB the library of MODULE and FRESH_CHECKOUT its checkout (empty
# without one, BR_TAG none then: not checked out is no tag). With a checkout
# BR_TAG is the newest tag of the train that owns MODULE (lib_newest_tag, as
# brief_dossier reads it). A tier A report also gets the dossier of the train
# from brief_dossier (BR_DOSSIER, BR_MOD_DIR, BR_IMPORT); a tier B or C report
# compares its tag alone and builds none (BR_DOSSIER stays empty): the go doc
# pass of a dossier is the cost of a plan.
fresh_facts() {
	local dir sub key
	FRESH_LIB="$(library_of "$1")"
	FRESH_CHECKOUT="$(brief_checkout "$FRESH_LIB")"
	if [[ -z "$FRESH_CHECKOUT" ]]; then
		BR_MOD_DIR=() BR_TAG=none
		return 0
	fi
	brief_modules "$FRESH_CHECKOUT"
	dir="$(brief_train_of "$1")"
	if [[ "$2" != A ]]; then
		sub="$dir" # the module directory without its major version (event/v4 is tagged event/v4.1.0), as brief_dossier reads it
		if [[ "$sub" =~ ^(.*)/v[0-9]+$ ]]; then sub="${BASH_REMATCH[1]}"; fi
		BR_TAG="$(lib_newest_tag "$FRESH_LIB" "$sub")" BR_DOSSIER=''
		printf 'dossier: skipped (tier %s compares its tag only)\n' "$2" >&2
		return 0
	fi
	# shellcheck disable=SC2034  # read by brief_dossier and its text functions in brief.sh
	BR_CHECKOUT="$FRESH_CHECKOUT"
	BR_IMPORT=()
	# shellcheck disable=SC2034  # read by brief_train_packages and the dossier text in brief.sh
	while IFS= read -r key; do BR_IMPORT["$key"]=1; done < <(brief_train_packages "$FRESH_LIB" "$dir")
	brief_dossier "$FRESH_LIB" "$dir"
	if [[ "$BR_REUSED" -eq 1 ]]; then printf 'dossier: reused %s\n' "$BR_DOSSIER" >&2; else printf 'dossier: generated %s\n' "$BR_DOSSIER" >&2; fi
	return 0
}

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

# ---------- the frontmatter ----------

# fresh_header FILE: the frontmatter of FILE up to its closing `---` line. A
# key of FRESH_KEYS keeps its line and its quoting and gets the value of
# FRESH_VAL; a key of FRESH_NEW, which the header lacks, is inserted after the
# `contract:` line in the order it is named, quoted as that line is. A carriage
# return at the end of a rewritten line stays.
fresh_header() {
	local keys='' vals='' news='' k
	for k in "${FRESH_KEYS[@]}"; do
		keys+="${keys:+$'\n'}$k"
		vals+="${vals:+$'\n'}${FRESH_VAL[$k]}"
	done
	for k in "${FRESH_NEW[@]}"; do news+="${news:+$'\n'}$k"; done
	awk -v keys="$keys" -v vals="$vals" -v new="$news" -v dq='"' -v sq="'" '
		function quote(v) { return (substr(v, 1, 1) == dq) ? dq : (substr(v, 1, 1) == sq) ? sq : "" }
		function line(k, q, c) { return k ": " q value[k] q c }
		BEGIN {
			n = split(keys, K, "\n")
			m = split(vals, V, "\n")
			for (i = 1; i <= n; i++) { want[K[i]] = 1; value[K[i]] = (i <= m) ? V[i] : "" }
			nn = split(new, N, "\n")
		}
		NR > 1 && /^---[ \t\r]*$/ { print; exit }
		{
			cr = ($0 ~ /\r$/) ? "\r" : ""
			if (match($0, /^[A-Za-z_][A-Za-z0-9_]*:/)) {
				key = substr($0, 1, RLENGTH - 1)
				v = substr($0, RLENGTH + 1)
				sub(/^[ \t]+/, "", v)
				if (key in want) {
					seen[key] = 1
					print line(key, quote(v), cr)
					next
				}
				if (key == "contract") {
					print
					for (j = 1; j <= nn; j++) {
						if (N[j] != "" && !(N[j] in seen)) { seen[N[j]] = 1; print line(N[j], quote(v), cr) }
					}
					next
				}
			}
			print
		}
	' "$1"
}

# fresh_write FILE: the frontmatter of FILE rewritten with fresh_header, written
# atomically: a temporary file in the same directory, then mv onto the report.
# The closing `---` line and every byte after it are copied as they are. Exit 1
# with the reason in FRESH_WHY when the file cannot be rewritten.
fresh_write() {
	local file="$1" head close tmp
	local dir="${file%/*}"
	if [[ "$dir" == "$file" ]]; then dir=.; fi
	close="$(awk 'NR > 1 && /^---[ \t\r]*$/ { print NR; exit }' "$file")"
	if [[ -z "$close" ]]; then
		FRESH_WHY="no closing --- line in $file"
		return 1
	fi
	if ! head="$(fresh_header "$file")"; then
		FRESH_WHY="the frontmatter of $file could not be rewritten"
		return 1
	fi
	if ! tmp="$(mktemp "$dir/.fresh.XXXXXX")"; then
		FRESH_WHY="no temporary file could be made in $dir"
		return 1
	fi
	if ! {
		printf '%s\n' "$head"
		tail -n +"$((close + 1))" "$file"
	} >"$tmp"; then
		FRESH_WHY="$file could not be rewritten; the unfinished temporary file is $tmp"
		return 1
	fi
	chmod --reference="$file" "$tmp" 2>/dev/null || true
	if ! mv -f "$tmp" "$file"; then
		FRESH_WHY="$file could not be replaced; the rewritten file is $tmp"
		return 1
	fi
	return 0
}

# ---------- one report ----------

# fresh_refuse FILE LINE MESSAGE: the problem line of a refusal, on stdout
# unless --json (as fail prints), and the reason in FRESH_WHY.
fresh_refuse() {
	if [[ "$json" -eq 0 ]]; then printf '%s:%s: %s\n' "$1" "$2" "$3"; fi
	FRESH_WHY="$3"
}

# fresh_preflight FILE: validate_report before the stamp, with the six evidence
# keys left out of the verdict: SCRIPT, a missing key or an old value of one of
# them is what the stamp replaces. The symbol set of the ledger (rule 7) is left
# out too: validate_report judges it against the dossier of the old lib_tag of
# the header, the stamp against the dossier of the newest tag (fresh_symbols).
# Any other problem (a missing judgment key, a ledger count, a status outside
# the contract) refuses the report: those lines are printed unless --json and
# the reason lands in FRESH_WHY. Exit 0 when nothing else is wrong.
fresh_preflight() {
	local file="$1" before=${#PROBLEMS[@]} keep="$json" good=0 p msg
	local -a rest=()
	local re='^[0-9]+: (missing key )?(lib_tag|lib_api_hash|consumer_imports_hash|consumer_files_hash|consumer_head|reviewed_at)([ :]|$)'
	local re7='^[0-9]+: symbols (missing from the coverage table|unknown to the dossier): '
	json=1 # fail only collects here; the verdict below decides what is printed
	if validate_report "$file"; then good=1; fi
	json="$keep"
	if [[ "$good" -eq 1 ]]; then return 0; fi
	for p in "${PROBLEMS[@]:before}"; do
		msg="${p#"$file":}"
		if [[ ! "$msg" =~ $re && ! "$msg" =~ $re7 ]]; then rest+=("$p"); fi
	done
	if ((${#rest[@]} == 0)); then return 0; fi
	for p in "${rest[@]}"; do
		if [[ "$json" -eq 0 ]]; then printf '%s\n' "$p"; fi
	done
	FRESH_WHY="invalid report: $(fresh_join '; ' "${rest[@]}")"
	return 1
}

# fresh_symbols FILE DOSSIER TAG: rule 7 of the contract (validate_report)
# against DOSSIER, the dossier of TAG that the stamp writes, not the one of the
# old lib_tag of the header: every exported symbol of the dossier is in the
# coverage ledger of FILE once and every ledger name is exported. Exit 0 when
# the sets agree or no dossier file exists (as validate_report); else the
# refusal line (fresh_refuse) and exit 1.
fresh_symbols() {
	local name item missing='' unknown=''
	local -a items=() syms=()
	local -A exported=() listed=()
	[[ -f "$2" ]] || return 0
	mapfile -t syms < <(ledger_stats "$1" | awk -F '\t' '$1 == "sym" { print $3 }') # the ledger names, in file order
	for name in "${syms[@]}"; do listed["$name"]=1; done
	while IFS= read -r item; do
		name="$(symbol_name "$item")"
		if [[ -n "$name" ]]; then exported[$name]=1; fi
		[[ -z "$name" || -n "${listed[$name]:-}" ]] || missing+="$item, "
	done < <(dossier_symbols "$2")
	for name in "${syms[@]}"; do [[ -n "${exported[$name]:-}" ]] || unknown+="$name, "; done
	[[ -z "$missing" ]] || items+=("symbols missing from the coverage table: ${missing%, }")
	[[ -z "$unknown" ]] || items+=("symbols unknown to the dossier: ${unknown%, }")
	((${#items[@]} == 0)) && return 0
	fresh_refuse "$1" 1 "the coverage ledger against the dossier of $3, the newest tag: $(fresh_join '; ' "${items[@]}")"
	return 1
}

# fresh_stamp FILE: the evidence keys of one report, computed and written.
# Exit 0 when the file is stamped and validates again; exit 1 with the reason
# in FRESH_WHY when the report is refused (nothing is written) or does not
# validate after the stamp (its problem lines went through fail).
fresh_stamp() {
	local file="$1" before tier tag key='' line
	local -A val=() at=()
	FRESH_WHY='' FRESH_VAL=() FRESH_KEYS=() FRESH_NEW=()
	if ! fresh_preflight "$file"; then return 1; fi
	while IFS=$'\t' read -r line key value; do
		if [[ -z "${val[$key]+x}" ]]; then val[$key]="$value" at[$key]="$line"; fi # the first line of a key wins, as header_get reads
	done < <(header_lines "$file")
	tier="${val[tier]:-}"
	if [[ "${val[status]:-}" != complete ]]; then
		fresh_refuse "$file" "${at[status]:-1}" "status is ${val[status]:-?}: a draft gets no stamp, finish the report first"
		return 1
	fi
	FRESH_KEYS=(lib_tag reviewed_at)
	if [[ "$tier" == A ]]; then
		FRESH_KEYS=()
		while IFS= read -r key; do FRESH_KEYS+=("$key"); done <<<"$EVIDENCE_KEYS"
	fi
	fresh_facts "${val[module]:-}" "$tier"
	if [[ -z "$FRESH_CHECKOUT" && "$tier" == A ]]; then
		fresh_refuse "$file" 1 "lib_api_hash cannot be stamped: no checkout of $FRESH_LIB under $root_dir"
		return 1
	fi
	tag="$BR_TAG"
	if ! fresh_value_ok lib_tag "$tag"; then tag=none; fi # not checked out is no tag
	FRESH_VAL[lib_tag]="$tag"
	FRESH_VAL[reviewed_at]="$(date +%Y-%m-%dT%H:%M:%S%:z)"
	if [[ "$tier" == A ]]; then
		# Every helper leaves its value in FRESH_VALUE and the reason of a failure in FRESH_WHY (in this shell, never in a $(...)).
		fresh_symbols "$file" "$DOSSIER_ROOT/$FRESH_LIB/$tag.md" "$tag" || return 1 # the ledger against the dossier of the newest tag
		if ! fresh_api_hash "$BR_DOSSIER" "$FRESH_LIB"; then
			fresh_refuse "$file" 1 "lib_api_hash cannot be stamped: $FRESH_WHY"
			return 1
		fi
		FRESH_VAL[lib_api_hash]="$FRESH_VALUE"
		fresh_imports_hash "${val[module]:-}"
		FRESH_VAL[consumer_imports_hash]="$FRESH_VALUE"
		if ! fresh_files_hash "${val[module]:-}"; then
			fresh_refuse "$file" 1 "consumer_files_hash cannot be stamped: $FRESH_WHY"
			return 1
		fi
		FRESH_VAL[consumer_files_hash]="$FRESH_VALUE"
		if ! fresh_consumer_head "$T_PROJECT"; then
			fresh_refuse "$file" 1 "consumer_head cannot be stamped: $FRESH_WHY"
			return 1
		fi
		FRESH_VAL[consumer_head]="$FRESH_VALUE"
	fi
	# The stamp never writes a value that breaks the format rule of its key.
	FRESH_NEW=()
	for key in "${FRESH_KEYS[@]}"; do
		if ! fresh_value_ok "$key" "${FRESH_VAL[$key]}"; then
			fresh_refuse "$file" "${at[$key]:-1}" "$key cannot be stamped: '${FRESH_VAL[$key]}' is not a value of its format rule"
			return 1
		fi
		if [[ -z "${val[$key]+x}" ]]; then FRESH_NEW+=("$key"); fi
	done
	if ! fresh_write "$file"; then
		fresh_refuse "$file" 1 "$FRESH_WHY"
		return 1
	fi
	before=${#PROBLEMS[@]}
	if ! validate_report "$file"; then
		FRESH_WHY="invalid after the stamp: $(fresh_join '; ' "${PROBLEMS[@]:before}")"
		return 1
	fi
	return 0
}

# ---------- the plan ----------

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
# CELL names as `file:line` exists and mentions NAME anywhere (a type is used
# through its constructor, `NewBuilder` names `Builder`; a method chain never
# spells the type), or the file is missing and git does not track it (generated,
# the output of `templ generate`, absent on a fresh clone): a generated file is
# no evidence of absence, so the row is kept. Exit 1 when the file exists and
# does not name NAME, or is missing and tracked: the symbol is gone.
fresh_evidence_has() {
	local f text
	if [[ ! "$1" =~ ([A-Za-z0-9_./-]+\.go):[0-9]+ ]]; then return 1; fi
	f="${BASH_REMATCH[1]#./}"
	[[ -f "$T_PROJECT/$f" ]] || ! git -C "$T_PROJECT" ls-files --error-unmatch -- "$f" >/dev/null 2>&1 || return 1 # missing and tracked: the symbol is gone
	[[ -f "$T_PROJECT/$f" ]] || return 0 # missing and untracked (generated): the row stands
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
# package name; BR_SITES holds the sites); a `yes` row is also kept when the
# file of its evidence cell still mentions the name, or is missing and untracked
# (fresh_evidence_has keeps the row for a generated file). A row that disagrees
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

# ---------- the sub-command ----------

# fresh_json_stamped SLUG PATH TAG AT: the JSON object of one stamped report.
fresh_json_stamped() {
	printf '{"slug":%s,"path":%s,"lib_tag":%s,"reviewed_at":%s}' "$(json_string "$1")" "$(json_string "$2")" "$(json_string "$3")" "$(json_string "$4")"
}

# fresh_json_refused SLUG REASON: the JSON object of one refused report.
fresh_json_refused() {
	printf '{"slug":%s,"reason":%s}' "$(json_string "$1")" "$(json_string "$2")"
}

# fresh_short KEY: the first 8 characters of the stamped value of KEY, else `-`
# (a tier B or C report carries no hash).
fresh_short() {
	local v="${FRESH_VAL[$1]:-}"
	if [[ -z "$v" ]]; then printf -- -; else printf '%s' "${v:0:8}"; fi
}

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

# cmd_fresh: `fresh <project-dir> (--plan | --stamp) [--report <file>]... [--json]`.
# The reports are the --report files, else every contract report of the
# project; the facts layer runs once (its only writes are the dossiers of the
# cache). Then cmd_fresh_plan or cmd_fresh_stamp. Findings and the summary
# line go to stdout, notices to stderr; with --json stdout is one object.
# Exit 0 when every report is FRESH, or stamped and validates; else 1.
cmd_fresh() {
	local file project
	local -A seen=()
	local -a files=()
	if [[ "$plan" -eq 1 && "$stamp" -eq 1 ]]; then die_usage 'fresh takes --plan or --stamp, not both'; fi
	if [[ "$plan" -ne 1 && "$stamp" -ne 1 ]]; then die_usage 'fresh takes --plan or --stamp'; fi
	PROBLEMS=()
	if ((${#reports[@]} > 0)); then
		for file in "${reports[@]}"; do
			if [[ -z "${seen[$file]:-}" ]]; then
				seen[$file]=1
				files+=("$file")
			fi
		done
	else
		mapfile -t files < <(list_reports "$project_dir")
	fi
	project="$project_dir"
	if [[ -d "$project" ]]; then project="$(cd "$project" && pwd)"; fi
	if ((${#files[@]} == 0)); then
		if [[ "$json" -eq 1 ]]; then printf 'fresh: no report with a contract header in %s\n' "$project" >&2; else printf 'fresh: no report with a contract header in %s\n' "$project"; fi
		if [[ "$plan" -eq 1 ]]; then
			fresh_count_reset
			if [[ "$json" -eq 1 ]]; then printf '{"project":%s,"reports":[],"summary":%s}\n' "$(json_string "$project")" "$(fresh_summary_json 0)"; else fresh_summary_line 0; fi
		elif [[ "$json" -eq 1 ]]; then
			printf '{"project":%s,"stamped":[],"refused":[]}\n' "$(json_string "$project")"
		fi
		return 1
	fi
	load_adopt_when
	triage_meta_libs
	triage_known
	triage_project "$project_dir" >&2 || exit 1 # its one stdout line (no Go module) is a notice
	project_dir="$T_PROJECT"                    # the canonical absolute path
	brief_scan_sites
	if [[ "$plan" -eq 1 ]]; then cmd_fresh_plan "${files[@]}"; else cmd_fresh_stamp "${files[@]}"; fi
}

# cmd_fresh_stamp FILES...: the stamp of every report (fresh_stamp) or its
# refusal; one stamp line per report, then the summary line, or one object
# with --json. Exit 0 when every report is stamped and validates, else 1.
cmd_fresh_stamp() {
	local file slug rc=0 stamped=0 s_list='' r_list=''
	for file in "$@"; do
		slug="$(header_get "$file" slug)"
		if [[ -z "$slug" ]]; then
			slug="${file##*/}"
			slug="${slug%.md}"
		fi
		if fresh_stamp "$file"; then
			stamped=$((stamped + 1))
			s_list+="${s_list:+,}$(fresh_json_stamped "$slug" "$file" "${FRESH_VAL[lib_tag]}" "${FRESH_VAL[reviewed_at]}")"
			if [[ "$json" -eq 0 ]]; then
				printf 'stamp: %s lib_tag=%s api=%s imports=%s\n' "$slug" "${FRESH_VAL[lib_tag]}" "$(fresh_short lib_api_hash)" "$(fresh_short consumer_imports_hash)"
			fi
		else
			rc=1
			r_list+="${r_list:+,}$(fresh_json_refused "$slug" "$FRESH_WHY")"
		fi
	done
	if [[ "$json" -eq 1 ]]; then
		printf '{"project":%s,"stamped":[%s],"refused":[%s]}\n' "$(json_string "$project_dir")" "$s_list" "$r_list"
	else
		printf 'fresh: stamped %d of %d report(s) in %s\n' "$stamped" "$#" "$project_dir"
	fi
	return "$rc"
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

# fresh_fixture_close FILE: the line of the closing `---` line of the frontmatter of FILE.
fresh_fixture_close() {
	awk 'NR > 1 && /^---[ \t\r]*$/ { print NR; exit }' "$1"
}

# self_test_fresh: a fixture library (a root module with one exported function,
# in a git repository, tagged v0.1.0), a fixture candidate the consumer does not
# import (tagged v0.2.0) and a fixture consumer in its own git repository that
# imports the library from one Go file and carries a tier A report whose header
# is the one of the tier A example and, later on, a tier B report from the tier
# B example; the helpers in-process, then the sub-command through fixture_run,
# always under the fixture HOME.
self_test_fresh() {
	local fx home lib cand app bin dossier report candrep gonerep copies mod cmod imp f f4 n close at1 at2
	local exp_api exp_imports exp_files exp_head
	local tsv c1 c2 c3 # the state table of the plan, the heads of the consumer before and after its commits
	local sum_all_fresh='fresh: 3 report(s): FRESH 3, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local sum_lib='fresh: 1 report(s): FRESH 0, STALE-LIB 1, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local sum_imp='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 1, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local sum_use='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 1, UNREACHABLE-BASE 0'
	local sum_base='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 1'
	local sum_unknown='fresh: 1 report(s): FRESH 0, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0, UNKNOWN 1'
	local sum_fresh='fresh: 1 report(s): FRESH 1, STALE-LIB 0, STALE-IMPORTS 0, STALE-USAGE 0, UNREACHABLE-BASE 0'
	local re64='^[0-9a-f]{64}$' re40='^[0-9a-f]{40}$' re_ts='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(Z|[+-][0-9]{2}:[0-9]{2})$'
	local bt=$'\x60'    # a backtick, kept out of the source so no lint takes it for code
	f="${bt}${bt}${bt}" # the fence of a block
	f4="${f}${bt}"      # a fence one backtick longer: content inside a block
	mkdir -p "$HOME/.cache/libs-sweep"
	fx="$(mktemp -d "${HOME}/.cache/libs-sweep/fresh-fixture.XXXXXX")"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
	FIXTURE_HOME="$fx/home"
	home="$fx/home"
	mod=github.com/larsartmann/fixture-lib
	cmod=github.com/larsartmann/fixture-cand
	imp=github.com/LarsArtmann/fixture-lib
	lib="$home/projects/fixture-lib"
	cand="$home/projects/fixture-cand"
	app="$home/projects/fixture-app"
	bin="$fx/bin"
	copies="$fx/copies"
	dossier="$home/.cache/libs-dossier"
	report="$app/docs/review/libs/fixture-lib.md"
	candrep="$app/docs/review/libs/fixture-cand.md"
	gonerep="$app/docs/review/libs/fixture-gone.md"
	mkdir -p "$bin" "$cand" "$app/docs/review/libs" "$copies" "$fx/empty" "$fx/nogit/docs/review/libs" "$fx/files/sub"
	PATH="$bin:$PATH"
	# meta lists the fixture library tagged lib, so it is in the sweep set whatever the host has.
	printf '#!/usr/bin/env bash\ncat <<JSON\n{"fixture-lib": {"tags": ["lib"]}}\nJSON\n' >"$bin/meta"
	chmod +x "$bin/meta"
	# The candidate: a library the consumer does not import, tagged v0.2.0.
	printf 'module %s\n\ngo 1.22\n' "$cmod" >"$cand/go.mod"
	printf 'package cand\n\n// Hello greets.\nfunc Hello() string { return "hello" }\n' >"$cand/cand.go"
	git -c init.defaultBranch=main init -q "$cand"
	brief_fixture_git "$cand" add -A
	brief_fixture_git "$cand" commit -q -m 'the candidate'
	brief_fixture_git "$cand" tag -a -m 'v0.2.0' v0.2.0
	# The consumer: one Go file with one import site, in its own git repository.
	printf 'module github.com/LarsArtmann/fixture-app\n\ngo 1.22\n\nrequire %s v0.1.0\n' "$mod" >"$app/go.mod"
	cat >"$app/main.go" <<EOF
package main

import "$imp"

func main() { println(fixturelib.Add(1, 2)) }
EOF
	git -c init.defaultBranch=main init -q "$app"
	brief_fixture_git "$app" add -A
	brief_fixture_git "$app" commit -q -m 'the consumer'
	# The tier A report: the header of the tier A example with the module of the fixture; lib_tag and
	# reviewed_at are left out (the stamp inserts them), lib_api_hash and consumer_head are the SCRIPT
	# of the template (one quoted, one bare), the counts fit the one exported function.
	awk 'NR > 1 && /^---[ \t\r]*$/ { exit } { print }' "$BRIEF_EXAMPLE_A" | sed \
		-e "s|^module: .*|module: $mod|" \
		-e 's|^slug: .*|slug: fixture-lib|' \
		-e 's|^verdict: .*|verdict: USED|' \
		-e 's|^score_leveraged: .*|score_leveraged: 1|' \
		-e 's|^score_applicable: .*|score_applicable: 1|' \
		-e 's|^exports_total: .*|exports_total: 1|' \
		-e 's|^exports_used: .*|exports_used: 1|' \
		-e 's|^lib_api_hash: .*|lib_api_hash: "SCRIPT"|' \
		-e 's|^consumer_head: .*|consumer_head: SCRIPT|' \
		-e '/^lib_tag: /d' \
		-e '/^reviewed_at: /d' \
		-e 's|^  - github.com/LarsArtmann/nextd$|  - github.com/LarsArtmann/fixture-app|' \
		>"$report"
	{
		printf -- '---\n\nTier A report: fixture-app imports fixture-lib, so this file reviews how far the project leverages it.\n\n'
		printf '## Capability coverage\n\nOne row for the one exported declaration of the package.\n\n| Symbol | Kind | Used | Evidence or reason |\n| --- | --- | --- | --- |\n'
		printf '| %sfixturelib.Add%s | func | yes | %smain.go:5%s |\n\n' "$bt" "$bt" "$bt" "$bt"
		printf '## How to verify this report\n\n%sbash\n(cd %s && go doc -all . | sha256sum)\n%s\n\n' "$f" "$lib" "$f"
		# The last line has no final newline: the body must come back byte for byte, its end included.
		printf '<!-- stamp: bash scripts/libs.sh fresh --stamp writes the dated re-verification line here -->'
	} >>"$report"
	close="$(fresh_fixture_close "$report")"
	tail -n +"$((close + 1))" "$report" >"$copies/body.before"
	exp_imports="$(printf 'main.go\t3\t%s\n' "$mod" | fresh_hash)"
	exp_files="$(cd "$app" && sha256sum main.go | fresh_hash)"
	exp_head="$(git -C "$app" rev-parse HEAD)"

	# Without a checkout of the library under the projects directory the tier A report is refused before anything is written.
	cp "$report" "$copies/before-checkout"
	assert_exit 'fresh: a tier A report without a checkout of its library is refused' 1 fixture_run fresh "$app" --stamp
	assert_has 'fresh: the refusal names the library and the projects directory' "$CAPTURED" "lib_api_hash cannot be stamped: no checkout of fixture-lib under $home/projects"
	assert_eq 'fresh: the refused report is not modified' same "$(cmp -s "$report" "$copies/before-checkout" && printf same || printf differs)"
	# The library: a root module with one exported function, tagged v0.1.0.
	mkdir -p "$lib"
	printf 'module %s\n\ngo 1.22\n' "$mod" >"$lib/go.mod"
	printf 'package fixturelib\n\n// Add returns the sum of a and b.\nfunc Add(a, b int) int { return a + b }\n' >"$lib/lib.go"
	printf '# Fixture lib\n' >"$lib/README.md"
	git -c init.defaultBranch=main init -q "$lib"
	brief_fixture_git "$lib" add -A
	brief_fixture_git "$lib" commit -q -m 'the library'
	brief_fixture_git "$lib" tag -a -m 'v0.1.0' v0.1.0
	exp_api="$(cd "$lib" && GOFLAGS=-mod=readonly go doc -all . 2>&1 | fresh_hash)"

	assert_exit 'fresh: --stamp exits 0' 0 fixture_run fresh "$app" --stamp
	assert_eq 'fresh: one stamp line, then the summary' "stamp: fixture-lib lib_tag=v0.1.0 api=${exp_api:0:8} imports=${exp_imports:0:8}"$'\n'"fresh: stamped 1 of 1 report(s) in $app" "$CAPTURED"
	assert_has 'fresh: the generated dossier is named on stderr' "$CAPTURED_ERR" "dossier: generated $dossier/fixture-lib/root--v0.1.0.md"
	assert_eq 'fresh: lib_tag is the newest tag of the library, inserted after contract' 'lib_tag: v0.1.0' "$(sed -n '/^lib_tag: /p' "$report")"
	assert_eq 'fresh: reviewed_at is inserted after lib_tag' $'2:contract\n3:lib_tag\n4:reviewed_at\n5:module' "$(header_lines "$report" | awk -F '\t' 'NR <= 4 { print $1 ":" $2 }')"
	assert_eq 'fresh: reviewed_at is an RFC 3339 timestamp with a zone offset' yes "$([[ "$(header_get "$report" reviewed_at)" =~ $re_ts ]] && printf yes || printf no)"
	n=0
	for key in lib_api_hash consumer_imports_hash consumer_files_hash; do
		if [[ "$(header_get "$report" "$key")" =~ $re64 ]]; then n=$((n + 1)); fi
	done
	assert_eq 'fresh: the three hashes are 64 lowercase hex characters' 3 "$n"
	assert_eq 'fresh: consumer_head is 40 lowercase hex characters' yes "$([[ "$(header_get "$report" consumer_head)" =~ $re40 ]] && printf yes || printf no)"
	assert_eq 'fresh: lib_api_hash is the sha256 of the go doc text of the dossier' "$exp_api" "$(header_get "$report" lib_api_hash)"
	assert_eq 'fresh: a quoted value keeps its quotes' "lib_api_hash: \"$exp_api\"" "$(sed -n '/^lib_api_hash: /p' "$report")"
	assert_eq 'fresh: consumer_imports_hash is the sha256 of the sorted import sites' "$exp_imports" "$(header_get "$report" consumer_imports_hash)"
	assert_eq 'fresh: consumer_files_hash is the sha256 over the sums of the importing files' "$exp_files" "$(header_get "$report" consumer_files_hash)"
	assert_eq 'fresh: consumer_head is the commit of the consumer' "$exp_head" "$(header_get "$report" consumer_head)"
	assert_eq 'fresh: an unquoted value stays unquoted' "consumer_head: $exp_head" "$(sed -n '/^consumer_head: /p' "$report")"
	assert_eq 'fresh: the body after the closing line is byte for byte the body before the stamp' same "$(tail -n +"$(($(fresh_fixture_close "$report") + 1))" "$report" | cmp -s - "$copies/body.before" && printf same || printf differs)"
	assert_eq 'fresh: a body without a final newline keeps it' '-->' "$(tail -c 3 "$report")"

	cp "$report" "$copies/stamped.1"
	sleep 1 # reviewed_at has a resolution of one second
	assert_exit 'fresh: the second stamp exits 0' 0 fixture_run fresh "$app" --stamp
	assert_has 'fresh: the dossier is reused the second time' "$CAPTURED_ERR" "dossier: reused $dossier/fixture-lib/root--v0.1.0.md"
	assert_eq 'fresh: the second stamp changes reviewed_at only' same "$(sed '/^reviewed_at: /d' "$copies/stamped.1" | cmp -s - <(sed '/^reviewed_at: /d' "$report") && printf same || printf differs)"
	assert_eq 'fresh: reviewed_at is the time of the second stamp' yes "$([[ "$(header_get "$copies/stamped.1" reviewed_at)" != "$(header_get "$report" reviewed_at)" ]] && printf yes || printf no)"
	assert_exit 'fresh: check passes after the stamp' 0 fixture_run check "$app"
	assert_eq 'fresh: check counts the report as valid' 'valid: 1, invalid: 0, legacy: 0' "$CAPTURED"
	cp "$report" "$copies/stamped.2"

	# An invalid report is refused and stays as it is.
	sed -i 's/^exports_used: 1$/exports_used: 2/' "$report"
	cp "$report" "$copies/broken"
	assert_exit 'fresh: an invalid report is refused with exit 1' 1 fixture_run fresh "$app" --stamp
	assert_has 'fresh: the problem line of the invalid report' "$CAPTURED" "$report:$(header_lines "$report" | awk -F '\t' '$2 == "exports_used" { print $1; exit }'): exports_used must equal its yes rows: expected 1, found 2"
	assert_has 'fresh: the invalid report is not stamped' "$CAPTURED" 'fresh: stamped 0 of 1 report(s) in'
	assert_eq 'fresh: the invalid report is not modified' same "$(cmp -s "$report" "$copies/broken" && printf same || printf differs)"
	cp "$copies/stamped.2" "$report"

	# A draft is refused: a status outside the contract by validate_report, a partial one by the stamp.
	sed -i 's/^status: complete$/status: draft/' "$report"
	cp "$report" "$copies/draft"
	assert_exit 'fresh: a report with status draft is refused with exit 1' 1 fixture_run fresh "$app" --stamp
	assert_has 'fresh: the draft is refused by the validation of the contract' "$CAPTURED" "status must be complete or partial (got 'draft')"
	assert_exit 'fresh: --json refuses the draft with exit 1' 1 fixture_run fresh "$app" --stamp --json
	assert_eq 'fresh: --json prints one object with the refusal' "{\"project\":\"$app\",\"stamped\":[],\"refused\":[{\"slug\":\"fixture-lib\",\"reason\":\"invalid report: $report:$(header_lines "$report" | awk -F '\t' '$2 == "status" { print $1; exit }'): status must be complete or partial (got 'draft')\"}]}" "$CAPTURED"
	assert_eq 'fresh: the draft is not modified' same "$(cmp -s "$report" "$copies/draft" && printf same || printf differs)"
	cp "$copies/stamped.2" "$report"
	sed -i 's/^status: complete$/status: partial/' "$report"
	assert_exit 'fresh: a report with status partial is refused with exit 1' 1 fixture_run fresh "$app" --stamp
	assert_has 'fresh: the partial report is refused as a draft' "$CAPTURED" ': status is partial: a draft gets no stamp, finish the report first'
	cp "$copies/stamped.2" "$report"

	# A run without --plan or --stamp, or with both, is a usage error; a project without a report has nothing to plan.
	assert_exit 'fresh: without --plan or --stamp it is a usage error' 2 fixture_run fresh "$app"
	assert_exit 'fresh: with --plan and --stamp it is a usage error' 2 fixture_run fresh "$app" --plan --stamp
	assert_exit 'fresh: a project without a contract report exits 1' 1 fixture_run fresh "$fx/empty" --stamp
	assert_eq 'fresh: the no-report line' "fresh: no report with a contract header in $fx/empty" "$CAPTURED"
	assert_exit 'fresh: --plan --json without a report exits 1' 1 fixture_run fresh "$fx/empty" --plan --json
	assert_eq 'fresh: --plan --json without a report prints the empty object' "{\"project\":\"$fx/empty\",\"reports\":[],\"summary\":{\"total\":0,\"STALE-LIB\":0,\"STALE-IMPORTS\":0,\"STALE-USAGE\":0,\"UNREACHABLE-BASE\":0,\"FRESH\":0}}" "$CAPTURED"

	# A tier B report: the header of the tier B example with the module of the candidate.
	awk 'NR > 1 && /^---[ \t\r]*$/ { exit } { print }' "$BRIEF_EXAMPLE_B" | sed \
		-e "s|^module: .*|module: $cmod|" \
		-e 's|^slug: .*|slug: fixture-cand|' \
		>"$candrep"
	printf -- '---\n\nTier B adoption case: fixture-app does not import fixture-cand.\n' >>"$candrep"
	cp "$candrep" "$copies/cand.orig"
	assert_exit 'fresh: --report stamps the named file alone' 0 fixture_run fresh "$app" --stamp --report "$report"
	assert_eq 'fresh: one stamp line for the named file' "stamp: fixture-lib lib_tag=v0.1.0 api=${exp_api:0:8} imports=${exp_imports:0:8}"$'\n'"fresh: stamped 1 of 1 report(s) in $app" "$CAPTURED"
	assert_eq 'fresh: the other report of the project is not touched' same "$(cmp -s "$candrep" "$copies/cand.orig" && printf same || printf differs)"
	assert_exit 'fresh: a tier A and a tier B report are both stamped' 0 fixture_run fresh "$app" --stamp
	assert_eq 'fresh: a stamp line per report, in file order, then the summary' "stamp: fixture-cand lib_tag=v0.2.0 api=- imports=-"$'\n'"stamp: fixture-lib lib_tag=v0.1.0 api=${exp_api:0:8} imports=${exp_imports:0:8}"$'\n'"fresh: stamped 2 of 2 report(s) in $app" "$CAPTURED"
	assert_has 'fresh: a tier B report builds no dossier, it compares its tag only' "$CAPTURED_ERR" 'dossier: skipped (tier B compares its tag only)'
	assert_eq 'fresh: a tier B report gets the newest tag of its library' 'lib_tag: v0.2.0' "$(sed -n '/^lib_tag: /p' "$candrep")"
	assert_exit 'fresh: a tier B report carries no lib_api_hash' 1 header_has "$candrep" lib_api_hash
	assert_exit 'fresh: check counts both reports as valid' 0 fixture_run check "$app"
	assert_eq 'fresh: two valid reports' 'valid: 2, invalid: 0, legacy: 0' "$CAPTURED"
	assert_exit 'fresh: --json exits 0' 0 fixture_run fresh "$app" --stamp --json
	at1="$(header_get "$report" reviewed_at)"
	at2="$(header_get "$candrep" reviewed_at)"
	assert_eq 'fresh: --json prints one object with the stamped array' "{\"project\":\"$app\",\"stamped\":[{\"slug\":\"fixture-cand\",\"path\":\"$candrep\",\"lib_tag\":\"v0.2.0\",\"reviewed_at\":\"$at2\"},{\"slug\":\"fixture-lib\",\"path\":\"$report\",\"lib_tag\":\"v0.1.0\",\"reviewed_at\":\"$at1\"}],\"refused\":[]}" "$CAPTURED"

	# Evidence the stamp cannot compute in the shape of the contract refuses the report before anything is written.
	cp "$app/go.mod" "$app/main.go" "$fx/nogit/"
	cp "$report" "$fx/nogit/docs/review/libs/fixture-lib.md"
	assert_exit 'fresh: a tier A report of a project outside git is refused' 1 fixture_run fresh "$fx/nogit" --stamp
	assert_has 'fresh: the refusal names the missing repository' "$CAPTURED" "consumer_head cannot be stamped: $fx/nogit is not a git repository, so there is no commit to record"
	# A tier C report, a stub, compares its tag alone as well: its stamp builds no dossier.
	printf -- "---\ncontract: libs-report/v1\nmodule: %s\nslug: fixture-cand\ntier: C\nlib_tag: v0.2.0\nreviewed_at: 2026-01-01T00:00:00Z\nstatus: complete\n---\n\nTier C stub.\n" "$cmod" >"$fx/nogit/docs/review/libs/fixture-cand.md"
	assert_exit 'fresh: a tier C report is stamped' 0 fixture_run fresh "$fx/nogit" --stamp --report "$fx/nogit/docs/review/libs/fixture-cand.md"
	assert_has 'fresh: a tier C report builds no dossier, it compares its tag only' "$CAPTURED_ERR" 'dossier: skipped (tier C compares its tag only)'
	assert_exit 'fresh: the library of the tier B and the tier C report has no dossier on disk' 1 test -e "$dossier/fixture-cand"
	# A tier B report of a library without a checkout gets lib_tag none, the value the contract allows for a library without a tag.
	awk 'NR > 1 && /^---[ \t\r]*$/ { exit } { print }' "$BRIEF_EXAMPLE_B" | sed \
		-e 's|^module: .*|module: github.com/larsartmann/fixture-gone|' \
		-e 's|^slug: .*|slug: fixture-gone|' \
		>"$gonerep"
	printf -- '---\n\nTier B adoption case: fixture-app does not import fixture-gone.\n' >>"$gonerep"
	assert_exit 'fresh: a tier B report without a checkout is stamped' 0 fixture_run fresh "$app" --stamp --report "$gonerep"
	assert_eq 'fresh: the stamp line of a report whose library is not checked out' 'stamp: fixture-gone lib_tag=none api=- imports=-' "${CAPTURED%%$'\n'*}"
	assert_eq 'fresh: lib_tag none is written for a library that is not checked out' 'lib_tag: none' "$(sed -n '/^lib_tag: /p' "$gonerep")"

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
	mkdir -p "$copies/nowhere"
	sed 's/fixturelib.Mul/fixturelib.Nop/' "$report" >"$copies/nowhere/fixture-lib.md"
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

	# The helpers in-process.
	{
		printf '## Exported symbols\n\n- a.A\n\n## API\n\n### package a\n\ngo doc -all .: 3 lines, sha256 x\n\n'
		printf '%stext\nline one\n# a heading inside the fence\n%s\n\n### package b\n\n%stext\nline two\n%s\n%s\n\n## README\n\n%stext\nafter the section\n%s\n' "$f" "$f" "$f" "$f4" "$f" "$f" "$f"
	} >"$fx/sample-dossier.md"
	assert_eq 'fresh_api_text: the inside of every fence of the API section, in file order, nothing else' $'line one\n# a heading inside the fence\nline two\n'"$f4" "$(fresh_api_text "$fx/sample-dossier.md")"
	printf '## API\n\nThe project imports no package of this train: the surface is the symbol list above.\n\n## README\n\n' >"$fx/sample-nofence.md"
	assert_exit 'fresh_api_text: a section without a fence fails' 1 fresh_api_text "$fx/sample-nofence.md"
	assert_exit 'fresh_api_text: a section with a fence exits 0' 0 fresh_api_text "$fx/sample-dossier.md"
	BR_SITES=($'main.go\t9\tgithub.com/larsartmann/z' $'a.go\t3\tgithub.com/larsartmann/y')
	BR_MOD_DIR=()
	assert_exit 'fresh_site_in: a sub-package of the module belongs to it, whatever the case' 0 fresh_site_in github.com/LarsArtmann/y github.com/larsartmann/y/sub
	assert_exit 'fresh_site_in: a module that only shares the prefix does not' 1 fresh_site_in github.com/larsartmann/y github.com/larsartmann/yx
	fresh_imports_hash github.com/larsartmann/y
	assert_eq 'fresh_imports_hash: the sorted site lines of the module alone' "$(printf 'a.go\t3\tgithub.com/larsartmann/y\n' | fresh_hash)" "$FRESH_VALUE"
	assert_eq 'fresh_module_sites: the sites of the module' 1 "${#FRESH_SITES[@]}"
	# A nested module is another module: its sites do not count for the parent (the longest match rule of the contract).
	BR_MOD_DIR=(["github.com/larsartmann/httputil"]='' ["github.com/larsartmann/httputil/server_timing"]=server_timing)
	BR_SITES=($'a.go\t3\tgithub.com/larsartmann/httputil/client' $'b.go\t3\tgithub.com/larsartmann/httputil/server_timing/x' $'b.go\t9\tgithub.com/larsartmann/httputil')
	fresh_imports_hash github.com/larsartmann/httputil
	assert_eq 'fresh_imports_hash: the sites of a nested module are left out' "$(printf 'a.go\t3\tgithub.com/larsartmann/httputil/client\nb.go\t9\tgithub.com/larsartmann/httputil\n' | fresh_hash)" "$FRESH_VALUE"
	fresh_imports_hash github.com/larsartmann/httputil/server_timing
	assert_eq 'fresh_imports_hash: a module of its own counts its sites' "$(printf 'b.go\t3\tgithub.com/larsartmann/httputil/server_timing/x\n' | fresh_hash)" "$FRESH_VALUE"
	fresh_imports_hash github.com/larsartmann/nothing
	assert_eq 'fresh_imports_hash: without a site the hash is the one of the empty text' "$(fresh_hash </dev/null)" "$FRESH_VALUE"
	BR_MOD_DIR=()
	printf 'one\n' >"$fx/files/sub/a.go"
	printf 'two\n' >"$fx/files/b.go"
	BR_SITES=($'sub/a.go\t1\tgithub.com/larsartmann/y' $'b.go\t2\tgithub.com/larsartmann/y' $'sub/a.go\t7\tgithub.com/larsartmann/y' $'b.go\t5\tgithub.com/larsartmann/z')
	T_PROJECT="$fx/files"
	fresh_files_hash github.com/larsartmann/y
	assert_eq 'fresh_files_hash: every importing file of the module once, sorted, their sums hashed' "$(cd "$fx/files" && sha256sum b.go sub/a.go | fresh_hash)" "$FRESH_VALUE"
	assert_eq 'fresh_files_hash: only the files of the module' "$(cd "$fx/files" && sha256sum b.go | fresh_hash)" "$(
		fresh_files_hash github.com/larsartmann/z
		printf '%s' "$FRESH_VALUE"
	)"
	BR_SITES=($'b.go\t5\tgithub.com/larsartmann/z')
	FRESH_WHY=''
	assert_exit 'fresh_files_hash: without an importing file of the module it fails' 1 fresh_files_hash github.com/larsartmann/y
	assert_has 'fresh_files_hash: the reason names the missing importing file' "$FRESH_WHY" 'no importing file to sum'
	BR_SITES=()
	assert_exit 'fresh_files_hash: without any import site it fails too' 1 fresh_files_hash github.com/larsartmann/y
	assert_exit 'fresh_consumer_head: a directory outside git fails' 1 fresh_consumer_head "$fx/empty"
	assert_has 'fresh_consumer_head: the reason names the directory' "$FRESH_WHY" "$fx/empty is not a git repository"
	assert_exit 'fresh_value_ok: a semver tag keeps the rule of lib_tag' 0 fresh_value_ok lib_tag v0.1.0
	assert_exit 'fresh_value_ok: not checked out breaks the rule of lib_tag' 1 fresh_value_ok lib_tag 'not checked out'
	assert_exit 'fresh_value_ok: a key without a rule passes' 0 fresh_value_ok slug anything
	# fresh_usage_evidence reads the ledger with ledger_stats, the code of the project and the dossier.
	T_PROJECT="$app"
	brief_scan_sites # the import sites of the project: the usage of a symbol is searched behind the qualifier of its import line
	fresh_read_header "$report"
	assert_eq 'fresh_read_header: the header values keyed by key' v0.2.0 "${FRESH_HDR[lib_tag]}"
	assert_eq 'fresh_usage_evidence: nothing when the ledger matches the code and the dossier' '' "$(fresh_usage_evidence "$report" "$dossier/fixture-lib/v0.2.0.md")"
	sed -e "s#^| ${bt}fixturelib.Mul${bt} | func | no | not used |\$#| ${bt}fixturelib.Mul${bt} | func | yes | ${bt}main.go:5${bt} |#" -e 's/^exports_total: 2$/exports_total: 1/' "$report" >"$copies/usage.md"
	fresh_read_header "$copies/usage.md"
	assert_eq 'fresh_usage_evidence: a flipped row, the count, the total' 'Mul: yes, now no; exports_used 1, now 2 yes rows; exports_total 1, now 2 exported' "$(fresh_usage_evidence "$copies/usage.md" "$dossier/fixture-lib/v0.2.0.md")"
	# A generated evidence file is no evidence of absence: a yes row whose file is missing and untracked is skipped; a missing tracked one (extra.go, moved away) counts as gone.
	mv "$app/extra.go" "$fx/extra.go.away"
	sed -e "s#^| ${bt}fixturelib.Mul${bt} | func | no | not used |\$#| ${bt}fixturelib.Mul${bt} | func | yes | ${bt}gen/templ.go:5${bt} |#" -e 's/^exports_used: 1$/exports_used: 2/' "$report" >"$copies/usage.gen.md"
	sed 's#gen/templ.go#extra.go#' "$copies/usage.gen.md" >"$copies/usage.tracked.md"
	fresh_read_header "$copies/usage.gen.md" # the header of both variants: the counts of their two yes rows
	assert_eq 'fresh_usage_evidence: a yes row whose evidence file is missing and untracked (generated) is skipped, not gone' '' "$(fresh_usage_evidence "$copies/usage.gen.md" "$dossier/fixture-lib/v0.2.0.md")"
	assert_eq 'fresh_usage_evidence: a yes row whose evidence file is missing but tracked counts as gone' 'Mul: yes, now no' "$(fresh_usage_evidence "$copies/usage.tracked.md" "$dossier/fixture-lib/v0.2.0.md")"
	printf -- "---\ncontract: 'libs-report/v1'\nmodule: github.com/x/y\nlib_tag: 'v0.0.1'\nstatus: complete\n---\nbody line\n" >"$fx/sample.md"
	FRESH_KEYS=(lib_tag reviewed_at)
	FRESH_NEW=(reviewed_at)
	FRESH_VAL=([lib_tag]=v9.9.9 [reviewed_at]=2026-01-01T00:00:00Z)
	assert_eq 'fresh_header: a key is replaced in place with its quoting, a missing one inserted after contract as contract is quoted' "---"$'\n'"contract: 'libs-report/v1'"$'\n'"reviewed_at: '2026-01-01T00:00:00Z'"$'\n'"module: github.com/x/y"$'\n'"lib_tag: 'v9.9.9'"$'\n'"status: complete"$'\n'"---" "$(fresh_header "$fx/sample.md")"
	cp "$fx/sample.md" "$copies/sample.md"
	assert_exit 'fresh_write: the copy is rewritten' 0 fresh_write "$copies/sample.md"
	assert_eq 'fresh_write: the frontmatter is rewritten and the body copied as it was' "---"$'\n'"contract: 'libs-report/v1'"$'\n'"reviewed_at: '2026-01-01T00:00:00Z'"$'\n'"module: github.com/x/y"$'\n'"lib_tag: 'v9.9.9'"$'\n'"status: complete"$'\n'"---"$'\n'"body line" "$(cat "$copies/sample.md")"
	assert_eq 'fresh_write: no temporary file is left behind' 0 "$(find "$copies" -name '.fresh.*' | wc -l)"
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
