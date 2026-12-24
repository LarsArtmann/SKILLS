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
# with a reason and stays as it is; the body is never touched. `--plan`, the
# freshness states of the contract (STALE-LIB, STALE-IMPORTS, STALE-USAGE,
# UNREACHABLE-BASE, FRESH), is the work of a later worker: it answers and exits 2.
declare -g -- project_dir json plan stamp reports root_dir # the option state of common.sh, named so shellcheck reads this file alone

# The evidence of the report being stamped: the new values keyed by header key,
# the keys its tier takes and those its header lacks (both in the order of the
# key table of the contract), and the reason of the last refusal.
declare -g -A FRESH_VAL=()
declare -g -a FRESH_KEYS=() FRESH_NEW=()
declare -g -- FRESH_WHY=''

# ---------- the evidence values ----------

# fresh_hash: the sha256 of the standard input, 64 lowercase hex characters.
fresh_hash() {
	sha256sum | cut -d ' ' -f1
}

# fresh_api_text DOSSIER: the `## API` section of a dossier reduced to its go
# doc text: the inside of every fenced block, in file order. The `### package`
# headings, the info lines, the fence lines and every other section stay out; a
# fence of another length inside a block is content (brief_fence).
fresh_api_text() {
	awk '
		/^## API[ \t\r]*$/ { on = 1; next }
		!on { next }
		!fence && /^#/ { exit }
		!fence && /^`+text[ \t\r]*$/ { match($0, /^`+/); len = RLENGTH; fence = 1; next }
		fence && /^`+[ \t\r]*$/ { match($0, /^`+/); if (RLENGTH == len) fence = 0; else print; next }
		fence { print }
	' "$1"
}

# fresh_imports_hash: the sha256 of the import sites of the project, one
# `file<TAB>line<TAB>path` line per first-party import line (BR_SITES), sorted.
fresh_imports_hash() {
	{ if ((${#BR_SITES[@]} > 0)); then printf '%s\n' "${BR_SITES[@]}"; fi; } | sort | fresh_hash
}

# fresh_files_hash: the sha256 over the sha256 sum of every importing file: the
# files of BR_SITES, once each and sorted, summed relative to the project.
# Exit 1 with the reason in FRESH_WHY without an importing file, or when one
# of them cannot be read.
fresh_files_hash() {
	local -A seen=()
	local -a files=()
	local s f sums
	for s in "${BR_SITES[@]}"; do
		IFS=$'\t' read -r f _ <<<"$s"
		if [[ -z "$f" || -n "${seen[$f]:-}" ]]; then continue; fi
		seen[$f]=1
		files+=("$f")
	done
	if ((${#files[@]} == 0)); then
		FRESH_WHY='no Go file of the project imports a first-party module, so there is no importing file to sum'
		return 1
	fi
	mapfile -t files < <(printf '%s\n' "${files[@]}" | sort)
	if ! sums="$(cd "$T_PROJECT" && sha256sum -- "${files[@]}")"; then
		FRESH_WHY="an importing file of $T_PROJECT could not be read"
		return 1
	fi
	printf '%s\n' "$sums" | fresh_hash
}

# fresh_consumer_head PROJECT: the commit of PROJECT, 40 lowercase hex
# characters; exit 1 with the reason in FRESH_WHY outside a git repository.
fresh_consumer_head() {
	local head=''
	if head="$(git -C "$1" rev-parse --verify HEAD 2>/dev/null)" && [[ "$head" =~ ^[0-9a-f]{40}$ ]]; then
		printf '%s\n' "$head"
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

# ---------- the frontmatter ----------

# fresh_header FILE: the frontmatter of FILE up to its closing `---` line. A
# key of FRESH_KEYS keeps its line and its quoting and gets the value of
# FRESH_VAL; a key of FRESH_NEW, which the header lacks, is inserted after the
# `contract:` line in the order it is named, quoted as that line is. A carriage
# return at the end of a rewritten line stays.
fresh_header() {
	local keys='' vals='' k
	for k in "${FRESH_KEYS[@]}"; do
		keys+="${keys:+$'\n'}$k"
		vals+="${vals:+$'\n'}${FRESH_VAL[$k]}"
	done
	awk -v keys="$keys" -v vals="$vals" -v new="${FRESH_NEW[*]}" -v dq='"' -v sq="'" '
		function quote(v) { return (substr(v, 1, 1) == dq) ? dq : (substr(v, 1, 1) == sq) ? sq : "" }
		function line(k, q, c) { return k ": " q value[k] q c }
		BEGIN {
			n = split(keys, K, "\n")
			m = split(vals, V, "\n")
			for (i = 1; i <= n; i++) { want[K[i]] = 1; value[K[i]] = (i <= m) ? V[i] : "" }
			nn = split(new, N, "\n")
		}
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
	local file="$1" head close tmp dir="${file%/*}"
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
	if ! { printf '%s\n' "$head"; tail -n +"$((close + 1))" "$file"; } >"$tmp"; then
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
# them is what the stamp replaces. Any other problem (a missing judgment key, a
# ledger count, a status outside the contract) refuses the report: those lines
# are printed unless --json and the reason lands in FRESH_WHY. Exit 0 when
# nothing else is wrong.
fresh_preflight() {
	local file="$1" before=${#PROBLEMS[@]} keep="$json" good=0 p msg
	local -a rest=()
	local re='^[0-9]+: (missing key )?(lib_tag|lib_api_hash|consumer_imports_hash|consumer_files_hash|consumer_head|reviewed_at)([ :]|$)'
	json=1 # fail only collects here; the verdict below decides what is printed
	if validate_report "$file"; then good=1; fi
	json="$keep"
	if [[ "$good" -eq 1 ]]; then return 0; fi
	for p in "${PROBLEMS[@]:before}"; do
		msg="${p#"$file":}"
		if [[ ! "$msg" =~ $re ]]; then rest+=("$p"); fi
	done
	if ((${#rest[@]} == 0)); then return 0; fi
	for p in "${rest[@]}"; do
		if [[ "$json" -eq 0 ]]; then printf '%s\n' "$p"; fi
	done
	FRESH_WHY="invalid report: $(fresh_join '; ' "${rest[@]}")"
	return 1
}

# fresh_stamp FILE: the evidence keys of one report, computed and written.
# Exit 0 when the file is stamped and validates again; exit 1 with the reason
# in FRESH_WHY when the report is refused (nothing is written) or does not
# validate after the stamp (its problem lines went through fail).
fresh_stamp() {
	local file="$1" before tier lib checkout dir tag text value key='' line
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
	lib="$(library_of "${val[module]:-}")"
	checkout="$(brief_checkout "$lib")"
	FRESH_KEYS=(lib_tag reviewed_at)
	if [[ "$tier" == A ]]; then
		FRESH_KEYS=()
		while IFS= read -r key; do FRESH_KEYS+=("$key"); done <<<"$EVIDENCE_KEYS"
	fi
	if [[ -z "$checkout" ]]; then
		if [[ "$tier" == A ]]; then
			fresh_refuse "$file" 1 "lib_api_hash cannot be stamped: no checkout of $lib under $root_dir"
			return 1
		fi
		BR_TAG=none
	else
		BR_CHECKOUT="$checkout"
		brief_modules "$checkout"
		dir="$(brief_train_of "${val[module]:-}")"
		BR_IMPORT=()
		while IFS= read -r key; do BR_IMPORT["$key"]=1; done < <(brief_train_packages "$lib" "$dir")
		brief_dossier "$lib" "$dir"
		if [[ "$BR_REUSED" -eq 1 ]]; then printf 'dossier: reused %s\n' "$BR_DOSSIER" >&2; else printf 'dossier: generated %s\n' "$BR_DOSSIER" >&2; fi
	fi
	tag="$BR_TAG"
	if ! fresh_value_ok lib_tag "$tag"; then tag=none; fi # not checked out is no tag
	FRESH_VAL[lib_tag]="$tag"
	FRESH_VAL[reviewed_at]="$(date +%Y-%m-%dT%H:%M:%S%:z)"
	if [[ "$tier" == A ]]; then
		text="$(fresh_api_text "$BR_DOSSIER")" || text=''
		if [[ -z "$text" ]]; then
			fresh_refuse "$file" 1 "lib_api_hash cannot be stamped: the dossier of $lib has no go doc text of an imported package ($BR_DOSSIER); run: libs.sh brief $project_dir"
			return 1
		fi
		FRESH_VAL[lib_api_hash]="$(printf '%s\n' "$text" | fresh_hash)"
		FRESH_VAL[consumer_imports_hash]="$(fresh_imports_hash)"
		if ! value="$(fresh_files_hash)"; then
			fresh_refuse "$file" 1 "consumer_files_hash cannot be stamped: $FRESH_WHY"
			return 1
		fi
		FRESH_VAL[consumer_files_hash]="$value"
		if ! value="$(fresh_consumer_head "$T_PROJECT")"; then
			fresh_refuse "$file" 1 "consumer_head cannot be stamped: $FRESH_WHY"
			return 1
		fi
		FRESH_VAL[consumer_head]="$value"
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

# ---------- the sub-command ----------

# fresh_abs DIR: DIR as an absolute path, or as given when it is no directory.
fresh_abs() {
	local p
	if p="$(cd "$1" 2>/dev/null && pwd)"; then printf '%s\n' "$p"; else printf '%s\n' "$1"; fi
}

# fresh_json_stamped SLUG PATH TAG AT: the JSON object of one stamped report.
fresh_json_stamped() {
	printf '{"slug":%s,"path":%s,"lib_tag":%s,"reviewed_at":%s}' "$(json_string "$1")" "$(json_string "$2")" "$(json_string "$3")" "$(json_string "$4")"
}

# fresh_json_refused SLUG REASON: the JSON object of one refused report.
fresh_json_refused() {
	printf '{"slug":%s,"reason":%s}' "$(json_string "$1")" "$(json_string "$2")"
}

# cmd_fresh: `fresh <project-dir> (--plan | --stamp) [--report <file>]... [--json]`.
# The reports are the --report files, else every contract report of the
# project; the facts layer runs once. Per report: the stamp of fresh_stamp, or
# the refusal. Findings and the summary line go to stdout, notices to stderr;
# with --json stdout is one object. Exit 0 when every report is stamped and
# validates, else 1.
cmd_fresh() {
	local file slug api imports project rc=0 stamped=0 total=0 s_list='' r_list=''
	local -A seen=()
	local -a files=()
	if [[ "$plan" -eq 1 ]]; then
		if [[ "$stamp" -eq 1 ]]; then die_usage 'fresh takes --plan or --stamp, not both'; fi
		printf 'not implemented yet: fresh --plan\n' >&2
		exit 2
	fi
	if [[ "$stamp" -ne 1 ]]; then die_usage 'fresh takes --plan or --stamp'; fi
	PROBLEMS=()
	if ((${#reports[@]} > 0)); then
		for file in "${reports[@]}"; do
			if [[ -z "${seen[$file]:-}" ]]; then seen[$file]=1; files+=("$file"); fi
		done
	else
		mapfile -t files < <(list_reports "$project_dir")
	fi
	project="$project_dir"
	if [[ -d "$project" ]]; then project="$(cd "$project" && pwd)"; fi
	if ((${#files[@]} == 0)); then
		if [[ "$json" -eq 1 ]]; then
			printf 'fresh: no report with a contract header in %s\n' "$project" >&2
			printf '{"project":%s,"stamped":[],"refused":[]}\n' "$(json_string "$project")"
		else
			printf 'fresh: no report with a contract header in %s\n' "$project"
		fi
		return 1
	fi
	load_adopt_when
	triage_meta_libs
	triage_known
	triage_project "$project_dir" >&2 || exit 1 # its one stdout line (no Go module) is a notice
	project_dir="$T_PROJECT" # the canonical absolute path
	brief_scan_sites
	for file in "${files[@]}"; do
		total=$((total + 1))
		slug="$(header_get "$file" slug)"
		if [[ -z "$slug" ]]; then slug="${file##*/}"; slug="${slug%.md}"; fi
		if fresh_stamp "$file"; then
			stamped=$((stamped + 1))
			s_list+="${s_list:+,}$(fresh_json_stamped "$slug" "$file" "${FRESH_VAL[lib_tag]}" "${FRESH_VAL[reviewed_at]}")"
			if [[ "$json" -eq 0 ]]; then
				api="${FRESH_VAL[lib_api_hash]:0:8}"
				imports="${FRESH_VAL[consumer_imports_hash]:0:8}"
				if [[ -z "$api" ]]; then api=-; fi
				if [[ -z "$imports" ]]; then imports=-; fi
				printf 'stamp: %s lib_tag=%s api=%s imports=%s\n' "$slug" "${FRESH_VAL[lib_tag]}" "$api" "$imports"
			fi
		else
			rc=1
			r_list+="${r_list:+,}$(fresh_json_refused "$slug" "$FRESH_WHY")"
		fi
	done
	if [[ "$json" -eq 1 ]]; then
		printf '{"project":%s,"stamped":[%s],"refused":[%s]}\n' "$(json_string "$project_dir")" "$s_list" "$r_list"
	else
		printf 'fresh: stamped %d of %d report(s) in %s\n' "$stamped" "$total" "$project_dir"
	fi
	return "$rc"
}

# SELF_TEST_PLACEHOLDER
