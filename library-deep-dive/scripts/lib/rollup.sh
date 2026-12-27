# shellcheck shell=bash
# rollup.sh: the `rollup` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/common.sh, which owns every helper and all the state used here. rollup
# reads every report under a root of projects in ONE awk pass (never one call per
# file) and prints three tables: the libraries by verdict and by projects, the
# capabilities that the tier A ledgers leave unused, and the issues the reports
# cite. It writes nothing but the file of --out.
declare -g -- root_dir json out_file # the option state of common.sh, named so shellcheck reads this file alone

# Project directories of these names are skipped, as in the fleet triage.
readonly -a RU_SKIP=(forks archived .bak research reports)
# The libraries with sub-module reports (the wildcard entries of the contract): a
# legacy file name that is one of them, or starts with one of them and a hyphen,
# rolls up to that library (go-appkit-appshell gives go-appkit).
readonly -a RU_FAMILIES=(templ-components go-cqrs-lite cqrs-htmx go-appkit go-finding httputil)
# File names of httputil sub-modules that predate the slug rule (report-contract.md).
readonly -a RU_HTTPUTIL_NAMES=(server_timing server-timing endpoints)
# The verdict words of the contract: a report counts under its word. A legacy
# line may add an uppercase suffix to it; NOT USED reads as NOT-ADOPTED.
readonly -a RU_VERDICTS=(USED ADOPTED UNDERUSED 'NOT-ADOPTED' 'NOT-APPLICABLE' CANDIDATE)
# The other columns of the first table: a tier C report, a legacy SKIP line, a
# report without a verdict word.
readonly -a RU_COLUMNS=(stub skip unknown)
# Stems, whatever their case, of documentation files that lie beside the reports.
readonly -a RU_NON_REPORT_NAMES=(readme format audit template)
readonly RU_VERDICT_LINES="${RU_VERDICTS[*]}" # joined by the first character of IFS, a newline: the text of has_line
readonly RU_MAX_LEAST=25
# The state of the last rollup_collect: the projects, the libraries with their
# reports per column and their projects, the library and tier of each contract
# file, the yes and no counts per library and symbol, the citing reports per URL.
declare -g -A RU_PROJECTS=() RU_LIBS=() RU_CNT=() RU_LP=() RU_FILE_LIB=() RU_FILE_TIER=() RU_FILE_ROWS=() RU_SYM_NO=() RU_SYM_YES=() RU_ISSUE_N=() RU_ISSUE_P=()
# The root, the counts of the summary line, the contract reports with a ledger
# row, the two values the helpers hand back, the report records (project, slug,
# kind, library, tier, verdict, exports_total, exports_used, status, version,
# issues; tab separated, `-` where a value is absent, so a tab split keeps its
# columns), the projects in name order, the three tables.
declare -g -- RU_ROOT='' RU_STEM_LIB='' RU_CELL='' RU_N_PROJECTS=0 RU_N_REPORTS=0 RU_N_CONTRACT=0 RU_N_LEGACY=0 RU_N_SKIPPED=0 RU_N_NONREPORT=0 RU_N_LEDGER=0
declare -g -a RU_REPORTS=() RU_PROJECT_ORDER=() RU_TABLE1=() RU_LEAST=() RU_TABLE3=()

# rollup_reset: clears the state.
rollup_reset() {
	RU_PROJECTS=() RU_LIBS=() RU_CNT=() RU_LP=() RU_FILE_LIB=() RU_FILE_TIER=() RU_FILE_ROWS=() RU_SYM_NO=() RU_SYM_YES=() RU_ISSUE_N=() RU_ISSUE_P=()
	RU_ROOT='' RU_STEM_LIB='' RU_CELL='' RU_N_PROJECTS=0 RU_N_REPORTS=0 RU_N_CONTRACT=0 RU_N_LEGACY=0 RU_N_SKIPPED=0 RU_N_NONREPORT=0 RU_N_LEDGER=0
	RU_REPORTS=() RU_PROJECT_ORDER=() RU_TABLE1=() RU_LEAST=() RU_TABLE3=()
	return 0
}

# rollup_skip NAME: exit 0 when a project directory of that name is skipped.
rollup_skip() {
	local n
	for n in "${RU_SKIP[@]}"; do
		if [[ "$n" == "$1" ]]; then return 0; fi
	done
	return 1
}

# rollup_stem_library STEM: RU_STEM_LIB is the library of the file name STEM of a
# legacy report. A sub-module slug rolls up to its library (the wildcard entries
# of the contract, and the httputil names that predate the slug rule); every
# other stem names its library, whatever its number of words (go-cqrs-lite and
# go-error-family are libraries of three words).
rollup_stem_library() {
	local stem="$1" fam
	RU_STEM_LIB="$stem"
	for fam in "${RU_FAMILIES[@]}"; do
		if [[ "$stem" == "$fam" || "$stem" == "$fam"-* ]]; then
			RU_STEM_LIB="$fam"
			return 0
		fi
	done
	for fam in "${RU_HTTPUTIL_NAMES[@]}"; do
		if [[ "$stem" == "$fam" ]]; then
			RU_STEM_LIB=httputil
			return 0
		fi
	done
	return 0
}

# rollup_non_report STEM: exit 0 when a legacy file of that stem is no report:
# the stem has an uppercase letter (FLEET-POSTURE, NOT_VERIFIED; every slug of
# the contract is lowercase) or is one of RU_NON_REPORT_NAMES, whatever its case.
rollup_non_report() {
	local stem="${1,,}" n
	if [[ "$1" =~ [A-Z] ]]; then return 0; fi
	for n in "${RU_NON_REPORT_NAMES[@]}"; do
		if [[ "$stem" == "$n" ]]; then return 0; fi
	done
	return 1
}

# rollup_cell TEXT: RU_CELL is TEXT with every pipe escaped, ready for a table cell.
rollup_cell() {
	RU_CELL="${1//|/\\|}"
}

# rollup_scan FILE...: ONE awk pass over the files: one record per file, then its
# ledger rows, tab separated. `FILE<TAB>contract` when a line starts with
# `contract: libs-report/` (the test of list_reports, so check, index and rollup
# sort the same files); else `FILE<TAB>legacy<TAB>verdict<TAB>version`: the
# verdict of the first of the first 60 lines that carries a verdict expression.
# On that line the expressions are tried in this order: `NOT USED` or `NOT
# ADOPTED`, whole words with a blank, a hyphen or an underscore between, read as
# NOT-ADOPTED; `ADOPT-LATER` (a hyphen, a blank or an underscore between) reads as NOT-ADOPTED too; then the leftmost of the words USED, ADOPTED, UNDERUSED,
# NOT-ADOPTED and NOT-APPLICABLE, each a whole word where a hyphen belongs to
# the word, with or without a hyphen and an uppercase suffix behind it
# (NOT-ADOPTED-JUSTIFIED is NOT-ADOPTED); then SKIP as a whole word; UNKNOWN
# without one of them. The version is the first `v?<digits>.<digits>.<digits>`
# of a line with `ersion` in the first 80 lines (`-` without one). A contract
# file adds `FILE<TAB>ledger<TAB>yes|no<TAB>name` per data row of its
# `## Capability coverage` table, the name after its last dot. An empty file
# gives no record.
rollup_scan() {
	awk -F '|' '
		function word_char(c) { return c ~ /[A-Za-z0-9_-]/ }
		function cell(c) { gsub(/^[ \t`]+|[ \t`]+$/, "", c); return c }
		function bare(tok) { sub(/[^A-Za-z0-9_.\/].*/, "", tok); sub(/.*\./, "", tok); return tok }
		function token_at(line, w, at, rest, n) {
			if (at > 1 && word_char(substr(line, at - 1, 1))) return 0
			rest = substr(line, at + length(w))
			if (rest == "" || !word_char(substr(rest, 1, 1))) return 1
			if (substr(rest, 1, 1) != "-") return 0
			n = match(rest, /^-[A-Z]+(-[A-Z]+)*/)
			return n && !word_char(substr(rest, RLENGTH + 1, 1))
		}
		# token_pos(line, w): the position of the first verdict token w of the line, 0 without one.
		function token_pos(line, w, rest, p, off, start) {
			rest = line
			off = 0
			while ((p = index(rest, w)) > 0) {
				start = off + p
				if (token_at(line, w, start)) return start
				rest = substr(rest, p + 1)
				off = start
			}
			return 0
		}
		function flush() {
			if (name == "") return
			if (contract) print name "\tcontract"
			else print name "\tlegacy\t" verdict "\t" version
			for (i = 1; i <= rows; i++) print name "\tledger\t" used[i] "\t" sym[i]
			name = ""
		}
		BEGIN { nw = split("USED ADOPTED UNDERUSED NOT-ADOPTED NOT-APPLICABLE SKIP", word, " ") }
		FNR == 1 {
			flush()
			name = FILENAME
			contract = 0
			verdict = "UNKNOWN"
			version = "-"
			want = 0
			seen = 0
			sep = 0
			rows = 0
		}
		{
			sub(/\r$/, "")
			if ($0 ~ /^contract: libs-report\//) contract = 1
			if (contract) {
				if ($0 ~ /^## Capability coverage[ \t]*$/) { want = 1; next }
				if (want && $0 ~ /^#/) want = 0
				if (want && $0 ~ /^[ \t]*\|/) {
					if (!seen) { seen = 1; next }
					if (!sep) { sep = 1; next }
					u = cell($4)
					s = bare(cell($2))
					if ((u == "yes" || u == "no") && s != "") { rows++; used[rows] = u; sym[rows] = s }
				}
				next
			}
			if (FNR > 80) next
			# The first line with an expression decides; a later line never replaces it.
			# On that line: NOT USED or NOT ADOPTED in either spelling, ADOPT-LATER, the leftmost word, then SKIP.
			if (FNR <= 60 && verdict == "UNKNOWN") {
				if ($0 ~ /(^|[^A-Za-z0-9_-])(NOT[-_ \t]+(USED|ADOPTED)|ADOPT[-_ \t]+LATER)([^A-Za-z0-9_-]|$)/) verdict = "NOT-ADOPTED"
				else {
					best = 0
					for (i = 1; i < nw; i++) {
						p = token_pos($0, word[i])
						if (p && (best == 0 || p < best)) {
							best = p
							found = word[i]
						}
					}
					if (best) verdict = found
					else if (token_pos($0, word[nw])) verdict = word[nw]
				}
			}
			if (version == "-" && index($0, "ersion") && match($0, /v?[0-9]+\.[0-9]+\.[0-9]+/)) version = substr($0, RSTART, RLENGTH)
		}
		END { flush() }
	' "$@"
}

# rollup_count PROJECT LIBRARY COLUMN: one report of LIBRARY in PROJECT counts in
# its column, and the project once per library (the column `projects`).
rollup_count() {
	local n
	RU_LIBS["$2"]=1
	n=${RU_CNT["$2|$3"]:-0}
	RU_CNT["$2|$3"]=$((n + 1))
	if [[ -z "${RU_LP["$2|$1"]:-}" ]]; then
		RU_LP["$2|$1"]=1
		n=${RU_CNT["$2|projects"]:-0}
		RU_CNT["$2|projects"]=$((n + 1))
	fi
}

# rollup_collect ROOT: the state of every report under ROOT, one level of project
# directories, the names of RU_SKIP left out. A directory counts as a project
# when its report directory holds a *.md entry. An empty or unreadable entry, and
# a contract report whose header does not parse, is skipped and counted; a legacy
# file that is no report (rollup_non_report) is counted apart. A file with a
# contract line gives its header values through parse_header: the library is the
# first path segment of its module after the owner, a tier C report counts as a
# stub, a verdict word of the contract counts under that word, anything else as
# unknown. Every other file is legacy: the library from its file name, the
# verdict word (SKIP under skip) and the version from its first lines.
rollup_collect() {
	local root="$1" d p f file kind a b stem lib module tier verdict col key raw parsed k v rec issues url n
	local -a files=() scan=() urls=() list=()
	local -A val=()
	rollup_reset
	RU_ROOT="$root"
	for d in "$root"/*/; do
		d="${d%/}"
		p="${d##*/}"
		if rollup_skip "$p"; then continue; fi
		files=("$d/docs/review/libs"/*.md)
		[[ -e "${files[0]}" ]] || continue
		RU_PROJECTS["$p"]=1
		for f in "${files[@]}"; do
			if [[ ! -f "$f" || ! -r "$f" || ! -s "$f" ]]; then
				RU_N_SKIPPED=$((RU_N_SKIPPED + 1))
				continue
			fi
			scan+=("$f")
		done
	done
	RU_N_PROJECTS=${#RU_PROJECTS[@]}
	if ((${#RU_PROJECTS[@]} > 0)); then
		mapfile -t RU_PROJECT_ORDER < <(printf '%s\n' "${!RU_PROJECTS[@]}" | sort)
	fi
	((${#scan[@]} > 0)) || return 0
	if ! raw="$(rollup_scan "${scan[@]}")"; then
		printf 'rollup: the scan over %s failed\n' "$root" >&2
		return 1
	fi
	# The records come in the order of the glob: the C collation of project, then file name.
	while IFS=$'\t' read -r file kind a b; do
		p="${file#"$root"/}"
		p="${p%%/*}"
		stem="${file##*/}"
		stem="${stem%.md}"
		case "$kind" in
		ledger)
			if [[ "${RU_FILE_TIER["$file"]:-}" == A ]]; then
				key="${RU_FILE_LIB["$file"]}|$b"
				n=${RU_FILE_ROWS["$file"]:-0}
				RU_FILE_ROWS["$file"]=$((n + 1))
				if [[ "$a" == yes ]]; then
					n=${RU_SYM_YES["$key"]:-0}
					RU_SYM_YES["$key"]=$((n + 1))
				else
					n=${RU_SYM_NO["$key"]:-0}
					RU_SYM_NO["$key"]=$((n + 1))
				fi
			fi
			;;
		legacy)
			if rollup_non_report "$stem"; then
				RU_N_NONREPORT=$((RU_N_NONREPORT + 1))
				continue
			fi
			rollup_stem_library "$stem"
			col=unknown
			if [[ "$a" == SKIP ]]; then col=skip; elif has_line "$RU_VERDICT_LINES" "$a"; then col="$a"; fi
			RU_N_REPORTS=$((RU_N_REPORTS + 1))
			RU_N_LEGACY=$((RU_N_LEGACY + 1))
			rollup_count "$p" "$RU_STEM_LIB" "$col"
			# The record writes `-` for a value the file does not carry: the JSON prints null.
			[[ "$a" != UNKNOWN ]] || a=-
			printf -v rec '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s' "$p" "$stem" legacy "$RU_STEM_LIB" - "$a" - - - "$b" '[]'
			RU_REPORTS+=("$rec")
			;;
		contract)
			if ! parsed="$(parse_header "$file")"; then
				RU_N_SKIPPED=$((RU_N_SKIPPED + 1))
				warn "skipped: unparsable report: $parsed"
				continue
			fi
			val=()
			while IFS=$'\t' read -r k v; do val[$k]="$v"; done <<<"$parsed"
			module="${val[module]:-}"
			lib="$(library_of "$module")"
			if [[ -z "$lib" ]]; then
				rollup_stem_library "$stem"
				lib="$RU_STEM_LIB"
			fi
			tier="${val[tier]:-}"
			verdict="${val[verdict]:-}"
			col=unknown
			if [[ "$tier" == C ]]; then col=stub; elif has_line "$RU_VERDICT_LINES" "$verdict"; then col="$verdict"; fi
			RU_N_REPORTS=$((RU_N_REPORTS + 1))
			RU_N_CONTRACT=$((RU_N_CONTRACT + 1))
			rollup_count "$p" "$lib" "$col"
			RU_FILE_LIB["$file"]="$lib"
			RU_FILE_TIER["$file"]="$tier"
			# parse_header joins a block list with commas; a flow list keeps its brackets.
			urls=()
			issues="${val[issues]:-}"
			if [[ "$issues" == \[*\] ]]; then issues="${issues:1:${#issues}-2}"; fi
			if [[ -n "${issues//[[:space:]]/}" ]]; then
				IFS=',' read -r -a list <<<"$issues"
				for url in "${list[@]}"; do
					url="${url#"${url%%[![:space:]]*}"}"
					url="${url%"${url##*[![:space:]]}"}"
					[[ -n "$url" ]] || continue
					urls+=("$url")
					n=${RU_ISSUE_N["$url"]:-0}
					RU_ISSUE_N["$url"]=$((n + 1))
					RU_ISSUE_P["$url|$p"]=1
				done
			fi
			printf -v rec '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s' "$p" "${val[slug]:-$stem}" contract "$lib" "${tier:--}" "${verdict:--}" "${val[exports_total]:--}" "${val[exports_used]:--}" "${val[status]:--}" - "$(json_array "${urls[@]}")"
			RU_REPORTS+=("$rec")
			;;
		esac
	done <<<"$raw"
	RU_N_LEDGER=${#RU_FILE_ROWS[@]}
	return 0
}

# rollup_libraries: the rows of the first table, sorted by projects, highest
# first, then by library: `library<TAB>USED<TAB>ADOPTED<TAB>UNDERUSED<TAB>NOT-ADOPTED<TAB>NOT-APPLICABLE<TAB>CANDIDATE<TAB>stub<TAB>skip<TAB>unknown<TAB>projects`.
rollup_libraries() {
	local lib v line
	local -a rows=()
	for lib in "${!RU_LIBS[@]}"; do
		line="$lib"
		for v in "${RU_VERDICTS[@]}" "${RU_COLUMNS[@]}" projects; do
			line+=$'\t'"${RU_CNT["$lib|$v"]:-0}"
		done
		rows+=("$line")
	done
	if ((${#rows[@]} == 0)); then return 0; fi
	printf '%s\n' "${rows[@]}" | sort -t $'\t' -k11,11nr -k1,1
}

# rollup_least: the rows of the second table: every symbol that at least 2 tier A
# ledgers mark as no, sorted by that count, highest first, then by the yes count,
# lowest first, then by library and symbol: `library<TAB>symbol<TAB>no<TAB>yes`.
rollup_least() {
	local key n
	local -a rows=()
	for key in "${!RU_SYM_NO[@]}"; do
		n=${RU_SYM_NO["$key"]}
		if ((n < 2)); then continue; fi
		rows+=("${key%%|*}"$'\t'"${key#*|}"$'\t'"$n"$'\t'"${RU_SYM_YES["$key"]:-0}")
	done
	if ((${#rows[@]} == 0)); then return 0; fi
	printf '%s\n' "${rows[@]}" | sort -t $'\t' -k3,3nr -k4,4n -k1,1 -k2,2
}

# rollup_issues: the rows of the third table, sorted by citing reports, highest
# first, then by URL: `url<TAB>citing reports<TAB>projects`, the projects of the
# citing reports comma separated in name order.
rollup_issues() {
	local url p projs sep
	local -a rows=()
	if ((${#RU_ISSUE_N[@]} == 0)); then return 0; fi
	for url in "${!RU_ISSUE_N[@]}"; do
		projs='' sep=''
		for p in "${RU_PROJECT_ORDER[@]}"; do
			if [[ -n "${RU_ISSUE_P["$url|$p"]:-}" ]]; then
				projs+="${sep}$p"
				sep=', '
			fi
		done
		rows+=("$url"$'\t'"${RU_ISSUE_N["$url"]}"$'\t'"$projs")
	done
	printf '%s\n' "${rows[@]}" | sort -t $'\t' -k2,2nr -k1,1
}

# rollup_build: the three tables as sorted rows: RU_TABLE1, RU_LEAST (at most
# RU_MAX_LEAST rows) and RU_TABLE3.
rollup_build() {
	RU_TABLE1=() RU_LEAST=() RU_TABLE3=()
	mapfile -t RU_TABLE1 < <(rollup_libraries)
	mapfile -t -n "$RU_MAX_LEAST" RU_LEAST < <(rollup_least)
	mapfile -t RU_TABLE3 < <(rollup_issues)
	return 0
}

# rollup_summary: the counts line, the last line of the Markdown.
rollup_summary() {
	printf 'rollup: %d project(s), %d report(s) (%d with contract, %d legacy, %d skipped, %d non-report)' "$RU_N_PROJECTS" "$RU_N_REPORTS" "$RU_N_CONTRACT" "$RU_N_LEGACY" "$RU_N_SKIPPED" "$RU_N_NONREPORT"
}

# rollup_markdown: the three tables, each under its heading with a one-line
# intro, then the summary line. No clock and no path: two runs on the same
# reports print the same bytes.
rollup_markdown() {
	local rec lib used adopted underused not_adopted not_applicable candidate stub skip unknown projects sym n_no n_yes url n projs
	printf '## Library by projects and verdict\n\n'
	# shellcheck disable=SC2016  # the backticks mark code in the Markdown, they are no command substitution
	printf 'One row per library: its reports under each verdict (a tier C stub counts as Stub, a legacy SKIP line as Skip, a legacy `NOT USED` or `NOT ADOPTED`, in either spelling, and a legacy `ADOPT-LATER` count as NOT-ADOPTED, a file without a verdict word as Unknown) and the number of projects that hold a report of it; the most projects first, then by name.\n\n'
	if ((${#RU_TABLE1[@]} == 0)); then
		printf 'no report found\n'
	else
		printf '| Library | USED | ADOPTED | UNDERUSED | NOT-ADOPTED | NOT-APPLICABLE | CANDIDATE | Stub | Skip | Unknown | Projects |\n| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n'
		for rec in "${RU_TABLE1[@]}"; do
			IFS=$'\t' read -r lib used adopted underused not_adopted not_applicable candidate stub skip unknown projects <<<"$rec"
			rollup_cell "$lib"
			printf '| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n' "$RU_CELL" "$used" "$adopted" "$underused" "$not_adopted" "$not_applicable" "$candidate" "$stub" "$skip" "$unknown" "$projects"
		done
	fi
	printf '\n## Least-used capabilities\n\n'
	# shellcheck disable=SC2016  # the backticks mark code in the Markdown, they are no command substitution
	printf 'Exported symbols that at least 2 tier A coverage ledgers mark as unused (`no`), with the reports that use them (`yes`); the most unused first, then the least used; at most %d rows.\n\n' "$RU_MAX_LEAST"
	if ((RU_N_CONTRACT == 0)); then
		printf 'no coverage ledger yet (0 contract reports)\n'
	elif ((RU_N_LEDGER == 0)); then
		printf 'no coverage ledger yet (%d contract reports)\n' "$RU_N_CONTRACT"
	elif ((${#RU_LEAST[@]} == 0)); then
		printf 'no capability unused in 2 or more reports (%d contract reports)\n' "$RU_N_CONTRACT"
	else
		printf '| Library | Symbol | Not used in | Used in |\n| --- | --- | --- | --- |\n'
		for rec in "${RU_LEAST[@]}"; do
			IFS=$'\t' read -r lib sym n_no n_yes <<<"$rec"
			rollup_cell "$lib"
			printf '| %s | ' "$RU_CELL"
			rollup_cell "$sym"
			printf '%s | %s | %s |\n' "$RU_CELL" "$n_no" "$n_yes"
		done
	fi
	printf '\n## Open issue by citing reports\n\n'
	# shellcheck disable=SC2016  # the backticks mark code in the Markdown, they are no command substitution
	printf 'Issue URLs of the `issues` lists of the contract reports, with the number of citing reports and their projects; the most cited first.\n\n'
	if ((RU_N_CONTRACT == 0)); then
		printf 'no issue cited yet (0 contract reports)\n'
	elif ((${#RU_TABLE3[@]} == 0)); then
		printf 'no issue cited by a report (%d contract reports)\n' "$RU_N_CONTRACT"
	else
		printf '| Issue | Citing reports | Projects |\n| --- | --- | --- |\n'
		for rec in "${RU_TABLE3[@]}"; do
			IFS=$'\t' read -r url n projs <<<"$rec"
			rollup_cell "$url"
			printf '| %s | %s | %s |\n' "$RU_CELL" "$n" "$projs"
		done
	fi
	printf '\n'
	rollup_summary
	printf '\n'
}

# rollup_null TEXT: TEXT as a JSON string, or null when it is empty or the stand-in `-`.
rollup_null() {
	if [[ -z "$1" || "$1" == - ]]; then printf 'null'; else json_string "$1"; fi
}

# rollup_number TEXT: TEXT as a JSON number when it is a non-negative integer,
# as a JSON string when it is other text, else null.
rollup_number() {
	if [[ "$1" =~ ^[0-9]+$ ]]; then printf '%s' "$1"; else rollup_null "$1"; fi
}

# rollup_json: the tables and the summary as one JSON object: `summary`, then
# `libraries`, `least_used` and `issues` (the rows of the three tables), then
# `reports`, one record per report in project and file order.
rollup_json() {
	local rec sep lib used adopted underused not_adopted not_applicable candidate stub skip unknown projects sym n_no n_yes url n projs p slug kind tier verdict total status version issues
	local -a plist=()
	printf '{"summary":{"root":%s,"projects":%d,"reports":%d,"contract":%d,"legacy":%d,"skipped":%d,"non_report":%d},"libraries":[' "$(json_string "$RU_ROOT")" "$RU_N_PROJECTS" "$RU_N_REPORTS" "$RU_N_CONTRACT" "$RU_N_LEGACY" "$RU_N_SKIPPED" "$RU_N_NONREPORT"
	sep=''
	for rec in "${RU_TABLE1[@]}"; do
		IFS=$'\t' read -r lib used adopted underused not_adopted not_applicable candidate stub skip unknown projects <<<"$rec"
		printf '%s{"library":%s,"used":%s,"adopted":%s,"underused":%s,"not_adopted":%s,"not_applicable":%s,"candidate":%s,"stub":%s,"skip":%s,"unknown":%s,"projects":%s}' \
			"$sep" "$(json_string "$lib")" "$used" "$adopted" "$underused" "$not_adopted" "$not_applicable" "$candidate" "$stub" "$skip" "$unknown" "$projects"
		sep=,
	done
	printf '],"least_used":['
	sep=''
	for rec in "${RU_LEAST[@]}"; do
		IFS=$'\t' read -r lib sym n_no n_yes <<<"$rec"
		printf '%s{"library":%s,"symbol":%s,"not_used_in":%s,"used_in":%s}' "$sep" "$(json_string "$lib")" "$(json_string "$sym")" "$n_no" "$n_yes"
		sep=,
	done
	printf '],"issues":['
	sep=''
	for rec in "${RU_TABLE3[@]}"; do
		IFS=$'\t' read -r url n projs <<<"$rec"
		plist=()
		if [[ -n "$projs" ]]; then mapfile -t plist <<<"${projs//, /$'\n'}"; fi
		printf '%s{"issue":%s,"citing_reports":%s,"projects":%s}' "$sep" "$(json_string "$url")" "$n" "$(json_array "${plist[@]}")"
		sep=,
	done
	printf '],"reports":['
	sep=''
	for rec in "${RU_REPORTS[@]}"; do
		IFS=$'\t' read -r p slug kind lib tier verdict total used status version issues <<<"$rec"
		printf '%s{"project":%s,"slug":%s,"kind":%s,"library":%s,"tier":%s,"verdict":%s,"exports_total":%s,"exports_used":%s,"status":%s,"version":%s,"issues":%s}' \
			"$sep" "$(json_string "$p")" "$(json_string "$slug")" "$(json_string "$kind")" "$(json_string "$lib")" "$(rollup_null "$tier")" "$(rollup_null "$verdict")" \
			"$(rollup_number "$total")" "$(rollup_number "$used")" "$(rollup_null "$status")" "$(rollup_null "$version")" "$issues"
		sep=,
	done
	printf ']}\n'
}

# rollup_write FILE: the Markdown of the last collect in FILE, its directory created.
rollup_write() {
	mkdir -p "$(dirname "$1")"
	if ! rollup_markdown >"$1"; then
		printf 'rollup: cannot write %s\n' "$1" >&2
		exit 1
	fi
}

# cmd_rollup: `rollup [--root <dir>] [--json] [--out <file>]`. Markdown on stdout
# (the three tables and the summary line); --out writes that Markdown to the file,
# creating its directory, and leaves stdout with the summary line and the name of
# the file; --json prints one JSON object instead (and still writes the file of
# --out, with its notice on stderr). The skipped and the non-report files are
# counted in the summary line and on stderr. Exit 1 when --root is not a
# directory or the scan fails; a skipped file is a notice, never a failure.
cmd_rollup() {
	local root="${root_dir%/}" n skip=''
	if [[ -z "$root" ]]; then root=/; fi
	if [[ ! -d "$root" ]]; then
		printf 'rollup: --root is not a directory: %s\n' "$root_dir" >&2
		exit 1
	fi
	rollup_collect "$root"
	rollup_build
	if [[ "$RU_N_REPORTS" -eq 0 ]]; then
		for n in "${RU_SKIP[@]}"; do skip+="${skip:+, }$n"; done
		warn "no report found under $root (one level of project directories, the names $skip skipped)"
	fi
	if [[ "$RU_N_SKIPPED" -gt 0 ]]; then printf 'skipped: %d file(s)\n' "$RU_N_SKIPPED" >&2; fi
	if [[ "$RU_N_NONREPORT" -gt 0 ]]; then printf 'non-report: %d file(s)\n' "$RU_N_NONREPORT" >&2; fi
	if [[ "$json" -eq 1 ]]; then
		if [[ -n "$out_file" ]]; then
			rollup_write "$out_file"
			printf 'rollup: written %s\n' "$out_file" >&2
		fi
		rollup_json
	elif [[ -z "$out_file" ]]; then
		rollup_markdown
	else
		rollup_write "$out_file"
		rollup_summary
		printf '\nrollup: written %s\n' "$out_file"
	fi
}

# rollup_assert_absent LABEL TEXT NEEDLE: one ok line when TEXT does not contain
# NEEDLE, one FAIL line naming it otherwise.
rollup_assert_absent() {
	if [[ "$2" == *"$3"* ]]; then
		assert_fail "$1: found '$3'" '(absent from the text)' "$3"
	else
		ok "$1"
	fi
}

# self_test_rollup: a fixture root with three projects: one holds the tier A and
# the tier B example, one the stub example, one a legacy file, a second copy of
# the tier A example (both copies cite the same issue URL) and an empty file; a
# project under a skipped directory name is left out. Then --out, --json, the
# legacy rules on a second root (a verdict word with an uppercase suffix, SKIP, a
# lowercase suffix, NOT USED, documentation files beside the reports), the empty
# tables, an unreadable and an unparsable file, the scan rules, the file name
# rules, the row cap and the usage.
self_test_rollup() {
	local fx examples url root one two three legacy out1 j mark stem want entry locked expected i
	local -a stems=() names=()
	mkdir -p "$HOME/.cache/libs-sweep"
	fx="$(mktemp -d "${HOME}/.cache/libs-sweep/rollup-fixture.XXXXXX")"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
	FIXTURE_HOME="$fx/home"
	examples="$(cd "$LIB_DIR/../../assets/examples" && pwd)"
	root="$fx/root"
	one="$root/one/docs/review/libs"
	two="$root/two/docs/review/libs"
	three="$root/three/docs/review/libs"
	legacy="$fx/legacy-root/solo/docs/review/libs"
	mkdir -p "$one" "$two" "$three" "$fx/home" "$fx/scan"
	url=https://github.com/LarsArtmann/cmdguard/issues/7
	# The tier A example with one issue URL, in two projects: the same ledger twice.
	awk -v u="$url" '/^issues: \[\]$/ { print "issues:"; print "  - " u; next } { print }' "$examples/full-cmdguard-nextd.md" >"$one/cmdguard.md"
	cp "$one/cmdguard.md" "$three/cmdguard.md"
	cp "$examples/candidate-go-sse-nextd.md" "$one/go-sse.md"
	cp "$examples/stub-go-rating-pim-sync.md" "$two/go-rating.md"
	printf '# go-appkit: adoption review for three\n\nVerdict: **NOT-ADOPTED**, a CLI needs no HTTP service framework; ADOPTED is not the word of this file.\n\nVersion reviewed: v1.2.3\n' >"$three/go-appkit.md"
	: >"$three/broken.md"
	mkdir -p "$root/forks/hidden/docs/review/libs"
	printf '# go-retry\n\nADOPTED in a skipped directory\n' >"$root/forks/hidden/docs/review/libs/go-retry.md"

	# The Markdown: 6 files, 5 reports (4 with contract, 1 legacy) and 1 skipped.
	assert_exit 'rollup: the three-project fixture exits 0' 0 fixture_run rollup --root "$root"
	out1="$CAPTURED"
	assert_has 'rollup: an empty file is skipped and counted on stderr' "$CAPTURED_ERR" 'skipped: 1 file(s)'
	assert_eq 'rollup: the output starts with the first table' '## Library by projects and verdict' "${out1%%$'\n'*}"
	assert_has 'rollup: the summary counts projects, reports and their kinds' "$out1" 'rollup: 3 project(s), 5 report(s) (4 with contract, 1 legacy, 1 skipped, 0 non-report)'
	assert_eq 'rollup: the summary line closes the output' 'rollup: 3 project(s), 5 report(s) (4 with contract, 1 legacy, 1 skipped, 0 non-report)' "${out1##*$'\n'}"
	rollup_assert_absent 'rollup: without a non-report file the notice stays away' "$CAPTURED_ERR" 'non-report:'
	assert_has 'rollup: the cmdguard row: two projects, both ADOPTED' "$out1" $'| cmdguard | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 |\n'
	assert_has 'rollup: the go-sse row: one NOT-ADOPTED' "$out1" $'| go-sse | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |\n'
	assert_has 'rollup: the go-rating row: one stub' "$out1" $'| go-rating | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 1 |\n'
	assert_has 'rollup: the go-appkit row: the legacy verdict word, never the ADOPTED beside it' "$out1" $'| go-appkit | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |\n'
	assert_has 'rollup: the rows follow the project count, then the name' "$out1" $'| cmdguard | 0 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 2 |\n| go-appkit | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |\n| go-rating |'
	printf -v mark ' --- |%.0s' {1..11}
	mark="|$mark"
	assert_has 'rollup: the header carries eleven columns, Skip between Stub and Unknown' "$out1" $'| CANDIDATE | Stub | Skip | Unknown | Projects |\n'"$mark"$'\n'
	rollup_assert_absent 'rollup: a project under a skipped directory name is not read' "$out1" '| go-retry |'
	rollup_assert_absent 'rollup: a skipped file is no row' "$out1" 'broken'
	assert_has 'rollup: a symbol unused in both ledgers leads the least-used table' "$out1" $'| cmdguard | DoctorCommand | 2 | 0 |\n'
	assert_has 'rollup: the least-used table counts every no row of the two ledgers' "$out1" $'| cmdguard | ExitCode | 2 | 0 |\n'
	rollup_assert_absent 'rollup: a yes row of the ledgers is no least-used row' "$out1" '| ArgsFromContext |'
	assert_has 'rollup: the issue table cites the URL from both copies' "$out1" "| $url | 2 | one, three |"
	rollup_assert_absent 'rollup: no path of this machine is in the tables' "$out1" "$fx"

	# A second run prints the same bytes; --out writes them into a new directory.
	assert_exit 'rollup: a second run exits 0' 0 fixture_run rollup --root "$root"
	assert_eq 'rollup: two runs print the same bytes' "$out1" "$CAPTURED"
	assert_exit 'rollup --out: exit 0' 0 fixture_run rollup --root "$root" --out "$fx/out-file/nested/rollup.md"
	assert_has 'rollup --out: names the written file' "$CAPTURED" "rollup: written $fx/out-file/nested/rollup.md"
	assert_has 'rollup --out: prints the summary line' "$CAPTURED" 'rollup: 3 project(s), 5 report(s) (4 with contract, 1 legacy, 1 skipped, 0 non-report)'
	rollup_assert_absent 'rollup --out: the tables go to the file, not to stdout' "$CAPTURED" '## Library by projects and verdict'
	if [[ -f "$fx/out-file/nested/rollup.md" ]]; then mark=present; else mark=absent; fi
	assert_eq 'rollup --out: creates the directory and the file' present "$mark"
	assert_eq 'rollup --out: the file is the Markdown of the plain run' "$out1" "$(<"$fx/out-file/nested/rollup.md")"

	# --json: one object, the three tables as arrays, the summary and the report records.
	assert_exit 'rollup --json: exit 0' 0 fixture_run rollup --root "$root" --json
	j="$CAPTURED"
	assert_has 'rollup --json: the summary and the first library row' "$j" '{"summary":{"root":"'"$root"'","projects":3,"reports":5,"contract":4,"legacy":1,"skipped":1,"non_report":0},"libraries":[{"library":"cmdguard","used":0,"adopted":2,"underused":0,"not_adopted":0,"not_applicable":0,"candidate":0,"stub":0,"skip":0,"unknown":0,"projects":2},'
	assert_has 'rollup --json: the legacy library row' "$j" '{"library":"go-appkit","used":0,"adopted":0,"underused":0,"not_adopted":1,"not_applicable":0,"candidate":0,"stub":0,"skip":0,"unknown":0,"projects":1}'
	assert_has 'rollup --json: the stub row' "$j" '{"library":"go-rating","used":0,"adopted":0,"underused":0,"not_adopted":0,"not_applicable":0,"candidate":0,"stub":1,"skip":0,"unknown":0,"projects":1}'
	assert_has 'rollup --json: the first least-used row' "$j" '"least_used":[{"library":"cmdguard","symbol":"DoctorCommand","not_used_in":2,"used_in":0}'
	assert_has 'rollup --json: the issue row with its projects' "$j" '{"issue":"'"$url"'","citing_reports":2,"projects":["one","three"]}'
	assert_has 'rollup --json: a contract report record' "$j" '{"project":"one","slug":"cmdguard","kind":"contract","library":"cmdguard","tier":"A","verdict":"ADOPTED","exports_total":329,"exports_used":17,"status":"complete","version":null,"issues":["'"$url"'"]}'
	assert_has 'rollup --json: a legacy report record' "$j" '{"project":"three","slug":"go-appkit","kind":"legacy","library":"go-appkit","tier":null,"verdict":"NOT-ADOPTED","exports_total":null,"exports_used":null,"status":null,"version":"v1.2.3","issues":[]}'
	assert_has 'rollup --json: the object closes' "$j" ']}'
	if [[ "$j" == *$'\n'* ]]; then mark=several; else mark=one; fi
	assert_eq 'rollup --json: one line' one "$mark"
	mark="${j//\{/}"
	stem="${j//\}/}"
	assert_eq 'rollup --json: as many opening as closing braces' "$((${#j} - ${#mark}))" "$((${#j} - ${#stem}))"
	assert_exit 'rollup --json --out: exit 0' 0 fixture_run rollup --root "$root" --json --out "$fx/out-file/json.md"
	assert_eq 'rollup --json --out: stdout is the same object' "$j" "$CAPTURED"
	assert_has 'rollup --json --out: the notice goes to stderr' "$CAPTURED_ERR" "rollup: written $fx/out-file/json.md"

	# The legacy rules on a second root: a verdict word with an uppercase suffix
	# counts under its word, a lowercase suffix does not, SKIP is its own column,
	# NOT USED and ADOPT-LATER are NOT-ADOPTED (also before a Fit: SKIP line) while
	# a real USED stays USED, and documentation files beside the reports are no reports.
	mkdir -p "$legacy" "$fx/one-root/solo/docs/review/libs"
	printf '# go-retry\n\nADOPTED after the first read\n' >"$legacy/go-retry.md"
	printf '# go-htmx\n\n**Verdict:** UNDERUSED-MODERATE, 2 of 9 rows leveraged\n' >"$legacy/go-htmx.md"
	printf '# go-daemon\n\n## Verdict: NOT-ADOPTED-JUSTIFIED, the flip trigger follows\n' >"$legacy/go-daemon.md"
	printf '# go-etag\n\n> Verdict: **SKIP**, a run-and-exit CLI has no HTTP surface\n' >"$legacy/go-etag.md"
	printf '# go-eventstore\n\n> **Verdict:** ADOPT-LATER, when a second write model appears\n' >"$legacy/go-eventstore.md"
	printf '# go-output\n\n**Verdict:** UNDERUSED-moderate, the suffix is not uppercase\n' >"$legacy/go-output.md"
	printf '# go-atomic-write\n\nUtilization audit\n\n> **Verdict:** NOT USED and correct\n> **Fit: SKIP** (revisit trigger below)\n' >"$legacy/go-atomic-write.md"
	printf '# go-sql\n\n**Verdict:** USED by the parser\n' >"$legacy/go-sql.md"
	printf '# notes beside the reports\n' >"$legacy/README.md"
	printf '# notes beside the reports\n' >"$legacy/FLEET-POSTURE.md"
	printf '# notes beside the reports\n' >"$legacy/template.md"
	cp "$examples/candidate-go-sse-nextd.md" "$fx/one-root/solo/docs/review/libs/go-sse.md"
	assert_exit 'rollup: a root of legacy files only exits 0' 0 fixture_run rollup --root "$fx/legacy-root"
	assert_eq 'rollup: the summary counts the non-report files apart from the reports' 'rollup: 1 project(s), 8 report(s) (0 with contract, 8 legacy, 0 skipped, 3 non-report)' "${CAPTURED##*$'\n'}"
	assert_has 'rollup: the non-report files are counted on stderr' "$CAPTURED_ERR" 'non-report: 3 file(s)'
	assert_has 'rollup: a verdict word with an uppercase suffix counts under its word' "$CAPTURED" $'| go-htmx | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |\n| go-output | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 1 |\n'
	assert_has 'rollup: NOT-ADOPTED with an uppercase suffix counts under NOT-ADOPTED' "$CAPTURED" $'| go-daemon | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |\n| go-etag |'
	assert_has 'rollup: a legacy SKIP line counts under Skip' "$CAPTURED" $'| go-etag | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 1 |\n'
	assert_has 'rollup: a legacy ADOPTED counts under ADOPTED' "$CAPTURED" $'| go-retry | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |\n| go-sql |'
	assert_has 'rollup: NOT USED is not USED: it counts as NOT-ADOPTED' "$CAPTURED" $'| go-atomic-write | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |\n| go-daemon |'
	rollup_assert_absent 'rollup: a NOT USED report never counts under USED or Skip' "$CAPTURED" $'| go-atomic-write | 1 |'
	assert_has 'rollup: NOT USED on line 4 wins over Fit: SKIP on line 5' "$CAPTURED" $'| go-atomic-write | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |'
	assert_has 'rollup: a legacy ADOPT-LATER line counts as NOT-ADOPTED' "$CAPTURED" $'| go-eventstore | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 1 |\n| go-htmx |'
	assert_has 'rollup: a real Verdict: USED stays USED' "$CAPTURED" $'| go-sql | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 |\n'
	# shellcheck disable=SC2016  # the backticks mark code in the Markdown, they are no command substitution
	assert_has 'rollup: the intro line names the spellings and ADOPT-LATER' "$CAPTURED" 'a legacy `NOT USED` or `NOT ADOPTED`, in either spelling, and a legacy `ADOPT-LATER` count as NOT-ADOPTED'
	rollup_assert_absent 'rollup: a file with an uppercase name is no row' "$CAPTURED" '| FLEET-POSTURE |'
	rollup_assert_absent 'rollup: README is no row' "$CAPTURED" '| README |'
	rollup_assert_absent 'rollup: a lowercase documentation name is no row' "$CAPTURED" '| template |'
	assert_has 'rollup: without a contract report the least-used table says so' "$CAPTURED" 'no coverage ledger yet (0 contract reports)'
	assert_has 'rollup: without a contract report the issue table says so' "$CAPTURED" 'no issue cited yet (0 contract reports)'
	assert_exit 'rollup --json: the legacy rules exit 0' 0 fixture_run rollup --root "$fx/legacy-root" --json
	assert_has 'rollup --json: the summary with the non-report count and the first rows' "$CAPTURED" '"legacy":8,"skipped":0,"non_report":3},"libraries":[{"library":"go-atomic-write","used":0,"adopted":0,"underused":0,"not_adopted":1,"not_applicable":0,"candidate":0,"stub":0,"skip":0,"unknown":0,"projects":1},{"library":"go-daemon","used":0,"adopted":0,"underused":0,"not_adopted":1,"not_applicable":0,"candidate":0,"stub":0,"skip":0,"unknown":0,"projects":1},{"library":"go-etag","used":0,"adopted":0,"underused":0,"not_adopted":0,"not_applicable":0,"candidate":0,"stub":0,"skip":1,"unknown":0,"projects":1}'
	assert_has 'rollup --json: the record of a NOT USED report carries NOT-ADOPTED' "$CAPTURED" '{"project":"solo","slug":"go-atomic-write","kind":"legacy","library":"go-atomic-write","tier":null,"verdict":"NOT-ADOPTED","exports_total":null,"exports_used":null,"status":null,"version":null,"issues":[]}'
	assert_has 'rollup --json: the record of a real USED report carries USED' "$CAPTURED" '{"project":"solo","slug":"go-sql","kind":"legacy","library":"go-sql","tier":null,"verdict":"USED","exports_total":null,"exports_used":null,"status":null,"version":null,"issues":[]}'
	assert_has 'rollup --json: the record of a suffixed verdict carries its word' "$CAPTURED" '{"project":"solo","slug":"go-daemon","kind":"legacy","library":"go-daemon","tier":null,"verdict":"NOT-ADOPTED","exports_total":null,"exports_used":null,"status":null,"version":null,"issues":[]}'
	assert_has 'rollup --json: the record of a SKIP line' "$CAPTURED" '{"project":"solo","slug":"go-etag","kind":"legacy","library":"go-etag","tier":null,"verdict":"SKIP","exports_total":null,"exports_used":null,"status":null,"version":null,"issues":[]}'
	rollup_assert_absent 'rollup --json: a non-report file is no record' "$CAPTURED" '"slug":"template"'
	assert_exit 'rollup: a root with one tier B report exits 0' 0 fixture_run rollup --root "$fx/one-root"
	assert_has 'rollup: contract reports without a ledger row leave the least-used table empty' "$CAPTURED" 'no coverage ledger yet (1 contract reports)'
	assert_has 'rollup: contract reports without an issue leave the issue table empty' "$CAPTURED" 'no issue cited by a report (1 contract reports)'

	# An unparsable and an unreadable file are skipped; root reads what it cannot.
	locked=1
	if [[ "$(id -u)" -eq 0 ]]; then locked=0; fi
	mkdir -p "$fx/perm-root/solo/docs/review/libs"
	printf 'contract: libs-report/v1\n' >"$fx/perm-root/solo/docs/review/libs/no-header.md"
	if [[ "$locked" -eq 1 ]]; then
		printf '# locked\n\nADOPTED\n' >"$fx/perm-root/solo/docs/review/libs/locked.md"
		chmod 000 "$fx/perm-root/solo/docs/review/libs/locked.md"
	fi
	expected="rollup: 1 project(s), 0 report(s) (0 with contract, 0 legacy, $((1 + locked)) skipped, 0 non-report)"
	assert_exit 'rollup: an unparsable and an unreadable file are skipped, exit 0' 0 fixture_run rollup --root "$fx/perm-root"
	assert_eq 'rollup: the summary counts the skipped files and no report' "$expected" "${CAPTURED##*$'\n'}"
	assert_has 'rollup: the skipped files are counted on stderr' "$CAPTURED_ERR" "skipped: $((1 + locked)) file(s)"
	assert_has 'rollup: the first table says that no report was found' "$CAPTURED" 'no report found'
	assert_has 'rollup: an unparsable header is named on stderr' "$CAPTURED_ERR" "warn: skipped: unparsable report: $fx/perm-root/solo/docs/review/libs/no-header.md:1: no YAML frontmatter"
	rollup_assert_absent 'rollup: a file without a frontmatter is no row' "$CAPTURED" '| no-header |'
	if [[ "$locked" -eq 1 ]]; then chmod 644 "$fx/perm-root/solo/docs/review/libs/locked.md"; fi

	# The scan rules, in process.
	printf 'plain notes\nVerdict: ADOPTED on line 2\n' >"$fx/scan/adopted.md"
	for ((i = 1; i <= 60; i++)); do printf 'filler %d\n' "$i"; done >"$fx/scan/late.md"
	printf 'Verdict: USED, but on line 61\n' >>"$fx/scan/late.md"
	printf 'pinned v9.9.9 at a line without the word\nVersion reviewed: v1.2.3\n' >"$fx/scan/version.md"
	printf '# late version\n' >"$fx/scan/late-version.md"
	for ((i = 2; i <= 80; i++)); do printf 'filler %d\n' "$i"; done >>"$fx/scan/late-version.md"
	printf 'Version reviewed: v3.0.0\n' >>"$fx/scan/late-version.md"
	printf 'plain notes\nVerdict: NOT-ADOPTED-JUSTIFIED, the reason follows\n' >"$fx/scan/suffixed.md"
	printf 'plain notes\nStatus: SKIP, nothing to review here\n' >"$fx/scan/skip.md"
	printf 'plain notes\nVerdict: UNDERUSED-moderate and NOT-ADOPTED-Gap\n' >"$fx/scan/lower.md"
	printf 'Verdict: NOT-ADOPTED at the first line\nA later line names USED, ADOPTED and SKIP\n' >"$fx/scan/first-wins.md"
	printf 'plain notes\nVerdict: NOT USED, the CLI has no HTTP surface\n' >"$fx/scan/not-used.md"
	printf 'plain notes\nVerdict: NOT ADOPTED, the CLI has no HTTP surface\n' >"$fx/scan/not-adopted.md"
	printf 'plain notes\n**Verdict:** NOT_USED (no call site)\n' >"$fx/scan/not-used-underscore.md"
	printf '# go-atomic-write\n\nHeader lines follow.\n\n> **Verdict:** NOT USED and correct\n> **Fit: SKIP** (revisit trigger below)\n' >"$fx/scan/fit-skip.md"
	printf 'Verdict: USED by the parser\n' >"$fx/scan/real-used.md"
	printf 'Verdict: ADOPTED after the first read\nThe logger is NOT USED at night\n' >"$fx/scan/later-not-used.md"
	printf 'Verdict: USED, a note says it is not used everywhere\n' >"$fx/scan/lower-not-used.md"
	: >"$fx/scan/empty.md"
	assert_has 'rollup_scan: the verdict word of the first 60 lines, UNKNOWN without one and after them' "$(rollup_scan "$fx/scan/adopted.md" "$fx/scan/late.md")" $'adopted.md\tlegacy\tADOPTED\t-\n'"$fx"$'/scan/late.md\tlegacy\tUNKNOWN\t-'
	assert_has 'rollup_scan: the version is the first one of a line with ersion, up to line 80' "$(rollup_scan "$fx/scan/version.md" "$fx/scan/late-version.md")" $'version.md\tlegacy\tUNKNOWN\tv1.2.3\n'"$fx"$'/scan/late-version.md\tlegacy\tUNKNOWN\t-'
	assert_has 'rollup_scan: an uppercase suffix gives the word of a verdict, SKIP is a word, a lowercase suffix is none' "$(rollup_scan "$fx/scan/suffixed.md" "$fx/scan/skip.md" "$fx/scan/lower.md")" $'suffixed.md\tlegacy\tNOT-ADOPTED\t-\n'"$fx"$'/scan/skip.md\tlegacy\tSKIP\t-\n'"$fx"$'/scan/lower.md\tlegacy\tUNKNOWN\t-'
	assert_eq 'rollup_scan: the token of the first line wins over a later line' $'legacy\tNOT-ADOPTED\t-' "$(rollup_scan "$fx/scan/first-wins.md" | cut -f2-)"
	assert_eq 'rollup_scan: NOT USED is not USED, it gives NOT-ADOPTED' $'legacy\tNOT-ADOPTED\t-' "$(rollup_scan "$fx/scan/not-used.md" | cut -f2-)"
	assert_eq 'rollup_scan: NOT USED before Fit: SKIP reads NOT-ADOPTED' $'legacy\tNOT-ADOPTED\t-' "$(rollup_scan "$fx/scan/fit-skip.md" | cut -f2-)"
	assert_eq 'rollup_scan: NOT ADOPTED is NOT-ADOPTED, not ADOPTED' $'legacy\tNOT-ADOPTED\t-' "$(rollup_scan "$fx/scan/not-adopted.md" | cut -f2-)"
	assert_eq 'rollup_scan: NOT_USED is NOT-ADOPTED, not USED' $'legacy\tNOT-ADOPTED\t-' "$(rollup_scan "$fx/scan/not-used-underscore.md" | cut -f2-)"
	assert_eq 'rollup_scan: a real Verdict: USED stays USED' $'legacy\tUSED\t-' "$(rollup_scan "$fx/scan/real-used.md" | cut -f2-)"
	assert_eq 'rollup_scan: a NOT USED of a later line never replaces the verdict of the first line' $'legacy\tADOPTED\t-' "$(rollup_scan "$fx/scan/later-not-used.md" | cut -f2-)"
	assert_eq 'rollup_scan: lowercase prose (not used) is no expression' $'legacy\tUSED\t-' "$(rollup_scan "$fx/scan/lower-not-used.md" | cut -f2-)"
	assert_eq 'rollup_scan: an empty file gives no record' '' "$(rollup_scan "$fx/scan/empty.md")"

	# The file name rules of legacy reports.
	stems=(
		$'go-cqrs-lite\tgo-cqrs-lite'
		$'go-error-family\tgo-error-family'
		$'httputil-server-timing\thttputil'
		$'server_timing\thttputil'
		$'go-appkit-appshell\tgo-appkit'
		$'go-finding-toolsdk\tgo-finding'
		$'cmdguard\tcmdguard'
	)
	for entry in "${stems[@]}"; do
		IFS=$'\t' read -r stem want <<<"$entry"
		rollup_stem_library "$stem"
		assert_eq "rollup_stem_library: $stem gives $want" "$want" "$RU_STEM_LIB"
	done
	names=(
		$'README\tnon-report'
		$'FLEET-POSTURE\tnon-report'
		$'NOT_VERIFIED\tnon-report'
		$'template\tnon-report'
		$'go-htmx\treport'
		$'gobl.ubl\treport'
	)
	for entry in "${names[@]}"; do
		IFS=$'\t' read -r stem want <<<"$entry"
		if rollup_non_report "$stem"; then mark=non-report; else mark=report; fi
		assert_eq "rollup_non_report: $stem is a $want" "$want" "$mark"
	done

	# The row cap of the least-used table and the JSON number rule.
	rollup_reset
	for ((i = 1; i <= 30; i++)); do RU_SYM_NO["cap|Symbol$i"]=2; done
	rollup_build
	assert_eq 'rollup: the least-used table stops at 25 rows' "$RU_MAX_LEAST" "${#RU_LEAST[@]}"
	assert_eq 'rollup: the cut keeps the rows that sort first' $'cap\tSymbol1\t2\t0' "${RU_LEAST[0]}"
	assert_eq 'rollup_number: an integer is a number, other text a string, empty null' '12 "x" null' "$(rollup_number 12) $(rollup_number x) $(rollup_number '')"

	# Usage.
	assert_exit 'rollup: a project directory is a usage error' 2 fixture_run rollup "$root"
	assert_exit 'rollup: --write is not an option of rollup' 2 fixture_run rollup --root "$root" --write
	assert_exit 'rollup: a --root that is not a directory exits 1' 1 fixture_run rollup --root "$fx/missing"
	assert_has 'rollup: the missing root is named on stderr' "$CAPTURED_ERR" "rollup: --root is not a directory: $fx/missing"
	assert_exit 'rollup: without --root the root is the projects directory under the HOME of the caller' 1 fixture_run rollup
	assert_has 'rollup: the default root is named' "$CAPTURED_ERR" "rollup: --root is not a directory: $fx/home/projects"
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
