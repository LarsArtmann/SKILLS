# shellcheck shell=bash
# triage.sh: the `triage` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/common.sh, which owns every helper used here. triage is the facts layer
# of the sweep: it decides the tier of every library of the sweep set for one
# project, or for the whole fleet with --all, from three facts. Import: a Go import
# line or a go.mod require line names the module. Declaration: a table row or a list
# item of STACK.md names the library. Signal: the pattern of the adopt-when table
# finds the concern built by hand. triage reads only; stub, brief and fresh read the
# T_* arrays and the AW_* arrays it fills.
declare -g -- project_dir json all root_dir LIB_DIR # option state from common.sh, named so shellcheck reads this file alone

ADOPT_WHEN="$(cd "$LIB_DIR/../../references" && pwd)/adopt-when.md"
readonly ADOPT_WHEN
declare -g FLEET_DIR="${HOME}/.cache/libs-sweep/fleet" # the fleet table goes here; the self-test redirects it
# An import line names its path in double quotes; a comment that mentions a module
# path is no import, so the quotes belong to the expression.
readonly OWNER_RE='"github\.com/larsartmann/[a-z0-9_./-]+"'
readonly -a RG_GO=(--glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go')
readonly -a SKIP_DIRS=(forks archived .bak research reports node_modules)
# A wildcard library is imported by any path under its name; any other library by its root path only.
readonly -A WILDCARD_LIBS=(["go-appkit"]=1 ["go-cqrs-lite"]=1 ["cqrs-htmx"]=1 ["templ-components"]=1)
# The 32 named libraries, in the order of the adopt-when table.
readonly NAMED=$'go-error-family\ngo-idempotency\ngo-retry\ngo-business-rules\ngo-etag\nhttputil\ngo-codec\ngo-sse\ngo-htmx\ngo-datastar\ngo-atomic-write\ngo-filewatcher\ngo-daemon\ngo-output\ngo-health\ngo-health-dashboard\ngo-aichat\ngo-rating\ngo-birthday\ngo-credentials-store\ncmdguard\ntempl-components\ngo-appkit\ngo-cqrs-lite\ncqrs-htmx\ngo-finding\nlinter-autoconfigure-sdk\ngo-policy-dsl\ngo-dag-app\ngo-linter-sdk\ngo-compliance\ngo-finding/toolsdk'
mapfile -t NAMED_LIBS <<<"$NAMED"
readonly NAMED_LIBS
# A semver tag as the lib_tag rule of the contract allows it, and the same behind the
# `<major>/` prefix some repositories put in front of a sub-module tag.
readonly SEMVER_RE='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$'
readonly TAG_RE='^(v[0-9]+/)?(v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?)$'
readonly -a LAG_NAMES=(major minor patch)

# The facts of the last triage_project: the state the later sub-command files read.
declare -g -a T_LIBS=() # the sweep set: the named libraries, the meta libraries, then the other imported first-party modules
declare -g -A T_TIER=() T_REASON=() T_IMPORTED=() T_PACKAGES=() T_SITES=() T_PINNED=() T_TAG=() T_LAG=() T_SIG_FILES=() T_SIG_LINES=() T_SUBMODULES=() # tier (A, B, C or - for the own repository), reason, true|false, packages, sites file:line, pin, newest tag, lag, signal counts, sub-modules
declare -g -A T_SOURCE=() T_DECLARED=() T_CONSUMERS=() T_TARGET=() # prompt|meta|import, 1 when STACK.md names the library, the consumer modules, the module the pin and the tag describe (root or a sub-module)
declare -g -- T_PROJECT='' T_SUMMARY='' # the project directory, the summary line
declare -g -a AW_ORDER=() # the libraries of the adopt-when table, in table order
declare -g -A AW_CONCERN=() AW_PATTERN=() AW_ADOPT=() AW_NEVER=() AW_COVERED=() # the five text cells of a row; the pattern without backticks, an escaped pipe read as a pipe
declare -g -A AW_COVER_NAMES=() # the known libraries a Covered by cell names, comma separated (none for a cell that starts with none)
declare -g -A META_LIBS=() # the names tagged lib in the inventory of meta
# Private state of this file.
declare -g -a KNOWN_LIBS=()
declare -g -A KNOWN_SEEN=() KNOWN_SOURCE=() NAMED_SEEN=() # the sweep set before the imports, keyed by name
declare -g -A TR_OWN=() TR_OWN_PRE=() TR_MOD_OF=() TR_IMP=() TR_N_GO=() TR_N_REQ=() TR_N_IND=() TR_N_ROOT=() TR_SUB=() TR_PKG=() TR_SITE=() TR_CONS=() TR_PIN=() TR_LIST_SEEN=() TR_SUB_OK=() TR_TAG_CACHE=() # the fact maps, keyed by library or by project|library in the fleet
declare -g -A TR_PROJ=() TR_EXTRA=() TR_SIG=() TR_SIGF=() TR_DECL_F=() TR_REP=() TR_CONTRACT=() # fleet only: the projects, the other imported first-party modules per project, signal lines and files, declared, report files, reports with a contract key
declare -g -a TR_ROWS=() TR_F_TOTALS=() triage_cov=()
declare -g -- TR_FLEET=0 TR_EMPTY=0 TR_COVER_DONE=0 TR_PRE='' TR_CONSUMER='' TR_SPLIT_LIB='' TR_SPLIT_SUB='' TR_SPLIT_PATH='' TR_SPLIT_RAW='' TR_SIG_FILES=0 TR_SIG_LINES='' TR_F_DATE='' TR_F_ROOT='' TR_F_COUNT=0 TR_F_SECONDS=0

# ---------- the adopt-when table and the sweep set ----------

# load_adopt_when: fills AW_ORDER, AW_CONCERN, AW_PATTERN, AW_ADOPT, AW_NEVER and
# AW_COVERED from the main table of the reference (one row per library; inside a
# cell an escaped pipe is a pipe). AW_COVER_NAMES waits for the known libraries.
load_adopt_when() {
	local lib concern pattern adopt never covered
	AW_ORDER=() AW_CONCERN=() AW_PATTERN=() AW_ADOPT=() AW_NEVER=() AW_COVERED=() AW_COVER_NAMES=()
	TR_COVER_DONE=0
	if [[ ! -r "$ADOPT_WHEN" ]]; then
		printf 'triage: cannot read the adopt-when table: %s\n' "$ADOPT_WHEN" >&2
		exit 1
	fi
	while IFS=$'\t' read -r lib concern pattern adopt never covered; do
		AW_ORDER+=("$lib")
		AW_CONCERN[$lib]="$concern"
		AW_PATTERN[$lib]="$pattern"
		AW_ADOPT[$lib]="$adopt"
		AW_NEVER[$lib]="$never"
		AW_COVERED[$lib]="$covered"
	done < <(awk '
		BEGIN { on = 0; mark = sprintf("%c", 1); bt = sprintf("%c", 96) }
		/^## / { on = ($0 ~ /^## Main table/); next }
		!on || !/^\|/ { next }
		{
			line = $0
			sub(/\r$/, "", line)
			gsub(/\\\|/, mark, line)
			if (split(line, c, "|") != 9) next
			for (i = 2; i <= 8; i++) { gsub(mark, "|", c[i]); gsub(/^[ \t]+|[ \t]+$/, "", c[i]) }
			if (c[2] !~ /^[a-z][a-z0-9\/-]*$/) next
			gsub(bt, "", c[4])
			print c[2] "\t" c[3] "\t" c[4] "\t" c[5] "\t" c[6] "\t" c[7]
		}
	' "$ADOPT_WHEN")
	return 0
}

# triage_cover_names: AW_COVER_NAMES, the known libraries each Covered by cell names
# (a cell that starts with none names none); runs once after triage_known.
triage_cover_names() {
	local entry cell lib re
	if [[ "$TR_COVER_DONE" == 1 ]]; then return 0; fi
	for entry in "${AW_ORDER[@]}"; do
		cell="${AW_COVERED[$entry]}"
		if [[ "$cell" == [Nn]one* ]]; then continue; fi
		for lib in "${KNOWN_LIBS[@]}"; do
			if [[ "$lib" == "$entry" || "$cell" != *"$lib"* ]]; then continue; fi
			re="(^|[^a-z0-9_/-])$lib([^a-z0-9_-]|$)"
			if [[ "$cell" =~ $re ]]; then AW_COVER_NAMES[$entry]="${AW_COVER_NAMES[$entry]:-}${AW_COVER_NAMES[$entry]:+,}$lib"; fi
		done
	done
	TR_COVER_DONE=1
	return 0
}

# triage_meta_libs: META_LIBS gets every name tagged lib in `meta list --format json`
# (feature detection: without meta on PATH, or without an answer, one notice goes to
# stderr and the sweep set is the named list). A name whose checkout declares a
# module of another owner is not first-party and is left out, with one notice.
triage_meta_libs() {
	local json n m
	local -a dropped=()
	META_LIBS=()
	if ! command -v meta >/dev/null 2>&1; then
		warn 'meta is not on PATH: the sweep set is the named list plus the imports'
		return 0
	fi
	json="$(meta list --format json 2>/dev/null || true)"
	if [[ -z "$json" ]]; then
		warn 'meta list --format json gave no answer: the sweep set is the named list plus the imports'
		return 0
	fi
	while IFS= read -r n; do META_LIBS[$n]=1; done < <(printf '%s\n' "$json" | awk '
		function token(s) {
			if (intags && depth == 3 && s == "lib") print name
			last = s
		}
		{
			line = $0
			while (length(line) > 0) {
				c = substr(line, 1, 1)
				if (c == " " || c == "\t") { line = substr(line, 2); continue }
				if (c == "\"") {
					line = substr(line, 2)
					s = ""
					while (length(line) > 0) {
						d = substr(line, 1, 1)
						line = substr(line, 2)
						if (d == "\\") { s = s substr(line, 1, 1); line = substr(line, 2); continue }
						if (d == "\"") break
						s = s d
					}
					token(s)
					continue
				}
				if (c == "{" || c == "[") {
					depth++
					if (c == "[" && depth == 3 && last == "tags") intags = 1
				} else if (c == "}" || c == "]") {
					if (c == "]") intags = 0
					depth--
				} else if (c == ":" && depth == 1) {
					name = last
				}
				line = substr(line, 2)
			}
		}
	')
	for n in "${!META_LIBS[@]}"; do
		[[ -f "$root_dir/$n/go.mod" ]] || continue
		m="$(awk '/^module[ \t]/ { print tolower($2); exit }' "$root_dir/$n/go.mod")"
		if [[ -n "$m" && "$m" != github.com/larsartmann/* ]]; then unset "META_LIBS[$n]" && dropped+=("$n"); fi
	done
	if ((${#dropped[@]} > 0)); then warn "tagged lib, but not a module of the owner (left out of the sweep set): ${dropped[*]}"; fi
	return 0
}

# triage_known: KNOWN_LIBS is the sweep set before the imports: the named libraries,
# then the meta libraries in sorted order; KNOWN_SEEN and KNOWN_SOURCE are keyed by name.
triage_known() {
	local n
	KNOWN_LIBS=("${NAMED_LIBS[@]}")
	KNOWN_SEEN=() KNOWN_SOURCE=() NAMED_SEEN=()
	for n in "${NAMED_LIBS[@]}"; do KNOWN_SEEN[$n]=1; KNOWN_SOURCE[$n]=prompt; NAMED_SEEN[$n]=1; done
	if ((${#META_LIBS[@]} > 0)); then
		while IFS= read -r n; do
			if [[ -z "${KNOWN_SEEN[$n]:-}" ]]; then KNOWN_LIBS+=("$n"); KNOWN_SEEN[$n]=1; KNOWN_SOURCE[$n]=meta; fi
		done < <(printf '%s\n' "${!META_LIBS[@]}" | sort)
	fi
	return 0
}

# ---------- paths, lists and facts ----------

# triage_reset: clears the facts of the last triage_project and the private maps.
triage_reset() {
	T_LIBS=()
	T_TIER=() T_REASON=() T_IMPORTED=() T_PACKAGES=() T_SITES=() T_PINNED=() T_TAG=() T_LAG=() T_SIG_FILES=() T_SIG_LINES=() T_SUBMODULES=()
	T_SOURCE=() T_DECLARED=() T_CONSUMERS=() T_TARGET=()
	T_PROJECT='' T_SUMMARY=''
	TR_EMPTY=0
	triage_facts_reset
}

# triage_facts_reset: clears the private fact maps.
triage_facts_reset() {
	TR_OWN=() TR_OWN_PRE=() TR_MOD_OF=() TR_IMP=() TR_N_GO=() TR_N_REQ=() TR_N_IND=() TR_N_ROOT=() TR_SUB=() TR_PKG=() TR_SITE=() TR_CONS=() TR_PIN=() TR_LIST_SEEN=() TR_SUB_OK=() TR_TAG_CACHE=()
	TR_PRE='' TR_CONSUMER='' TR_SPLIT_LIB='' TR_SPLIT_SUB='' TR_SPLIT_PATH='' TR_SPLIT_RAW=''
	return 0
}

# triage_list ARRAY KEY VALUE: appends VALUE to the comma list ARRAY[KEY], once.
triage_list() {
	local -n arr="$1"
	local k="$1|$2|$3"
	if [[ -n "${TR_LIST_SEEN[$k]:-}" ]]; then return 0; fi
	TR_LIST_SEEN[$k]=1
	arr["$2"]="${arr[$2]:-}${arr[$2]:+,}$3"
	return 0
}

# triage_sub_ok LIB SUB: exit 0 when SUB is a module of the library: a go.mod at
# <lib>/<sub>/ or <lib>/<sub>/v<n>/ in the checkout under root_dir. A wildcard
# library keeps every path, and so does a library without a checkout.
triage_sub_ok() {
	local lib="$1" sub="$2"
	if [[ -z "$sub" ]]; then return 0; fi
	if [[ -n "${TR_SUB_OK[$lib|$sub]:-}" ]]; then
		if [[ "${TR_SUB_OK[$lib|$sub]}" == 1 ]]; then return 0; fi
		return 1
	fi
	TR_SUB_OK[$lib|$sub]=0
	if [[ -n "${WILDCARD_LIBS[$lib]:-}" || ! -d "$root_dir/$lib" || -f "$root_dir/$lib/$sub/go.mod" ]]; then
		TR_SUB_OK[$lib|$sub]=1
	elif [[ -n "$(cd "$root_dir/$lib/$sub" 2>/dev/null && echo v*/go.mod)" ]]; then
		TR_SUB_OK[$lib|$sub]=1
	fi
	if [[ "${TR_SUB_OK[$lib|$sub]}" == 1 ]]; then return 0; fi
	return 1
}

# triage_split PATH: a first-party module path becomes TR_SPLIT_LIB (the library),
# TR_SPLIT_SUB (its sub-module, empty for the root) and TR_SPLIT_PATH (the path
# without owner and without a trailing /v<digits>); TR_SPLIT_RAW is the lowercased
# path as written. A segment after the library name is its sub-module only when it
# is a module of the checkout, else the package belongs to the root module.
triage_split() {
	local p="${1,,}" rest
	TR_SPLIT_RAW="$p"
	TR_SPLIT_PATH="$p"
	p="${p#github.com/larsartmann/}"
	TR_SPLIT_LIB="${p%%/*}"
	TR_SPLIT_SUB=''
	if [[ "$p" == */* ]]; then
		rest="$p"
		if [[ "$p" =~ ^(.*)/v[0-9]+$ ]]; then rest="${BASH_REMATCH[1]}"; fi
		TR_SPLIT_PATH="$rest"
		rest="${rest#*/}"
		if [[ "$rest" =~ ^v[0-9]+(/|$) ]]; then rest="${rest#*/}"; fi
		if [[ -n "$rest" ]]; then
			TR_SPLIT_SUB="${rest%%/*}"
			if ! triage_sub_ok "$TR_SPLIT_LIB" "$TR_SPLIT_SUB"; then TR_SPLIT_SUB=''; fi
		fi
	fi
	return 0
}

# triage_entry: after triage_split, a `lib/sub` path that is itself an entry of the
# sweep set (go-finding/toolsdk) counts for that entry, not for the parent.
triage_entry() {
	local pair="$TR_SPLIT_LIB/$TR_SPLIT_SUB"
	if [[ -n "$TR_SPLIT_SUB" && -n "${KNOWN_SEEN[$pair]:-}" ]]; then
		TR_SPLIT_LIB="$pair"
		TR_SPLIT_SUB=''
	fi
	return 0
}

# triage_is_own PRE LIB: exit 0 when the project is the library itself (a module
# path of the project equals the library path or lies under it). PRE is empty for
# triage_project, else the fleet project; TR_OWN_PRE holds every prefix of a module path.
triage_is_own() {
	[[ -n "${TR_OWN_PRE[${1:+$1|}$2]:-}" ]]
}

# triage_mark: marks the own repository of every known library of every project.
triage_mark() {
	local pre lib
	for pre in "${!TR_OWN_PRE[@]}"; do
		lib="${pre%|*}"
		if [[ -n "${KNOWN_SEEN[$lib]:-}" ]]; then TR_OWN["${pre%|}"]=1; fi
	done
	for pre in "${!TR_PROJ[@]}"; do
		for lib in "${KNOWN_LIBS[@]}"; do
			if triage_is_own "$pre" "$lib"; then TR_OWN["$pre|$lib"]=1; fi
		done
	done
	return 0
}

# triage_import PRE LIB SUB KIND PIN SITE: records one use of the first-party path
# split last by triage_split. PRE is empty for triage_project, else the fleet
# project. KIND is go (a Go import line), req (a require line) or ind (an indirect
# require line); PIN is the required version, SITE the `file:line` of the project
# mode. An own repository is skipped. A sub-module path imports a wildcard library;
# of any other library it is a sub-module fact and the root stays not imported.
triage_import() {
	local pre="$1" lib="$2" sub="$3" kind="$4" pin="${5:-}" site="${6:-}"
	local key="${pre:+$pre|}$2"
	if [[ -z "${KNOWN_SEEN[$lib]:-}" ]]; then
		if triage_is_own "$pre" "$lib"; then TR_OWN[$key]=1; fi
		if [[ -z "$pre" ]]; then
			if [[ -z "${T_SOURCE[$lib]:-}" ]]; then T_LIBS+=("$lib"); T_SOURCE[$lib]=import; fi
		elif [[ -z "${TR_OWN[$key]:-}" && -z "${TR_LIST_SEEN[extra|$key]:-}" ]]; then
			TR_LIST_SEEN["extra|$key"]=1
			TR_EXTRA[$pre]=$((${TR_EXTRA[$pre]:-0} + 1))
		fi
	fi
	if [[ -n "${TR_OWN[$key]:-}" ]]; then return 0; fi
	if [[ -z "$sub" || -n "${WILDCARD_LIBS[$lib]:-}" ]]; then
		TR_IMP[$key]=1
		case "$kind" in
		go) TR_N_GO[$key]=$((${TR_N_GO[$key]:-0} + 1)) ;;
		req) TR_N_REQ[$key]=$((${TR_N_REQ[$key]:-0} + 1)) ;;
		ind) TR_N_IND[$key]=$((${TR_N_IND[$key]:-0} + 1)) ;;
		esac
		if [[ -z "$sub" ]]; then TR_N_ROOT[$key]=$((${TR_N_ROOT[$key]:-0} + 1)); fi
	fi
	if [[ -n "$sub" ]]; then triage_list TR_SUB "$key" "$sub"; fi
	if [[ -n "$pin" ]]; then TR_PIN[$TR_SPLIT_PATH]="$pin"; fi
	if [[ -n "$pre" ]]; then return 0; fi
	triage_list TR_PKG "$key" "$TR_SPLIT_RAW"
	if [[ -n "$site" ]]; then triage_list TR_SITE "$key" "$site"; fi
	if [[ -n "$TR_CONSUMER" ]]; then triage_list TR_CONS "$key" "$TR_CONSUMER"; fi
	return 0
}

# triage_gomod_lines FILE...: one `mod<TAB>file<TAB>path` line per module line and
# one `req<TAB>file<TAB>line<TAB>path<TAB>version<TAB>i` line per require line of
# go.mod files (block and single-line form; i marks an indirect require).
triage_gomod_lines() {
	awk '
		function emit(pre,   s, n) {
			s = $0
			sub(pre, "", s)
			ind = (s ~ /\/\/[ \t]*indirect/) ? "i" : ""
			sub(/\/\/.*/, "", s)
			sub(/^[ \t]+/, "", s)
			sub(/[ \t]+$/, "", s)
			n = split(s, f, /[ \t]+/)
			if (n < 2) return
			print "req\t" FILENAME "\t" FNR "\t" f[1] "\t" f[2] "\t" ind
		}
		FNR == 1 { block = 0 }
		{
			sub(/\r$/, "")
			if ($0 ~ /^[ \t]*module[ \t]+[^ \t]/) {
				m = $0
				sub(/^[ \t]*module[ \t]+/, "", m)
				sub(/[ \t].*$/, "", m)
				print "mod\t" FILENAME "\t" m
				next
			}
			if ($0 ~ /^[ \t]*require[ \t]*\(/) { block = 1; next }
			if ($0 ~ /^[ \t]*require[ \t]+[^ \t]/) { emit("^[ \t]*require[ \t]+"); next }
			if (block && $0 ~ /^[ \t]*\)/) { block = 0; next }
			if (block && $0 ~ /^[ \t]*[^ \t]/) emit("^[ \t]+")
		}
	' "$@"
}

# triage_prefix FILE ROOT: TR_PRE is the fleet project of FILE (its first directory
# under ROOT) or skip when FILE lies outside the fleet projects; empty when not in the fleet mode.
triage_prefix() {
	TR_PRE=''
	if [[ "$TR_FLEET" == 1 ]]; then
		TR_PRE="${1#"$2"/}"
		TR_PRE="${TR_PRE%%/*}"
		if [[ -z "${TR_PROJ[$TR_PRE]:-}" ]]; then TR_PRE=skip; fi
	fi
	return 0
}

# triage_gomods ROOT FILE...: the go.mod files (the output of triage_gomod_lines)
# give their module path to TR_MOD_OF (keyed by directory), the own-repository
# prefixes, and one fact per first-party require line.
triage_gomods() {
	local root="$1" kind file ln path ver ind mdir rest line
	local -a lines=()
	shift
	mapfile -t lines < <(triage_gomod_lines "$@")
	for line in "${lines[@]}"; do
		IFS=$'\t' read -r kind file ln path ver ind <<<"$line"
		if [[ "$kind" != mod ]]; then continue; fi
		triage_prefix "$file" "$root"
		if [[ "$TR_PRE" == skip ]]; then continue; fi
		TR_MOD_OF["${file%/*}"]="${path,,}"
		rest="${path,,}"
		if [[ "$rest" == github.com/larsartmann/* ]]; then
			rest="${rest#github.com/larsartmann/}"
			while [[ -n "$rest" ]]; do
				TR_OWN_PRE["${TR_PRE:+$TR_PRE|}$rest"]=1
				if [[ "$rest" != */* ]]; then break; fi
				rest="${rest%/*}"
			done
		fi
	done
	triage_mark
	for line in "${lines[@]}"; do
		IFS=$'\t' read -r kind file ln path ver ind <<<"$line"
		if [[ "$kind" != req ]]; then continue; fi
		triage_prefix "$file" "$root"
		if [[ "$TR_PRE" == skip ]]; then continue; fi
		if [[ "$path" != [Gg]it[Hh]ub.com/[Ll]ars[Aa]rtmann/* ]]; then continue; fi
		triage_split "$path"
		triage_entry
		TR_CONSUMER="${TR_MOD_OF[${file%/*}]:-}"
		kind=req
		if [[ "$ind" == i ]]; then kind=ind; fi
		if [[ "$TR_FLEET" == 1 ]]; then
			triage_import "$TR_PRE" "$TR_SPLIT_LIB" "$TR_SPLIT_SUB" "$kind" ''
		else
			triage_import '' "$TR_SPLIT_LIB" "$TR_SPLIT_SUB" "$kind" "$ver" "${file#"$root"/}:$ln"
		fi
	done
	return 0
}

# @@PART2
