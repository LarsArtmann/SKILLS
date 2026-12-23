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
declare -g -- TR_FLEET=0 TR_EMPTY=0 TR_COVER_DONE=0 TR_PRE='' TR_CONSUMER='' TR_SPLIT_LIB='' TR_SPLIT_SUB='' TR_SPLIT_PATH='' TR_SPLIT_RAW='' TR_SIG_FILES=0 TR_SIG_LINES=0 TR_F_DATE='' TR_F_ROOT='' TR_F_COUNT=0 TR_F_SECONDS=0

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
	local lib="$1" sub="$2" f
	if [[ -z "$sub" ]]; then return 0; fi
	if [[ -z "${TR_SUB_OK[$lib|$sub]:-}" ]]; then
		TR_SUB_OK[$lib|$sub]=0
		if [[ -n "${WILDCARD_LIBS[$lib]:-}" || ! -d "$root_dir/$lib" || -f "$root_dir/$lib/$sub/go.mod" ]]; then
			TR_SUB_OK[$lib|$sub]=1
		else
			for f in "$root_dir/$lib/$sub"/v*/go.mod; do
				if [[ -f "$f" ]]; then TR_SUB_OK[$lib|$sub]=1; fi
			done
		fi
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

# triage_mark: marks the own repository of every known library (a key of TR_OWN_PRE
# that names a known library is such a prefix).
triage_mark() {
	local key lib
	for key in "${!TR_OWN_PRE[@]}"; do
		lib="${key#*|}"
		if [[ -n "${KNOWN_SEEN[$lib]:-}" ]]; then TR_OWN["$key"]=1; fi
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

# triage_scan_imports ROOT DIR...: ONE rg pass over the directories finds every Go
# import line that names a first-party module path (vendor and test files excluded);
# each becomes a fact with its site `file:line` and its consumer module.
triage_scan_imports() {
	local root="$1" line file ln m dir
	shift
	while IFS= read -r line; do
		if [[ "$line" != ^(.+):([0-9]+):(.*)$ ]]; then continue; fi
		file="${BASH_REMATCH[1]}" ln="${BASH_REMATCH[2]}" m="${BASH_REMATCH[3]//\"/}"
		TR_CONSUMER=''
		if [[ "$TR_FLEET" == 1 ]]; then
			triage_prefix "$file" "$root"
			if [[ "$TR_PRE" == skip ]]; then continue; fi
		else
			TR_PRE=''
			dir="${file%/*}"
			while [[ "$dir" == "$root"* && "$dir" != "$root" && -z "${TR_MOD_OF[$dir]:-}" ]]; do dir="${dir%/*}"; done
			TR_CONSUMER="${TR_MOD_OF[$dir]:-}"
		fi
		triage_split "$m"
		triage_entry
		if [[ "$TR_FLEET" == 1 ]]; then
			triage_import "$TR_PRE" "$TR_SPLIT_LIB" "$TR_SPLIT_SUB" go ''
		else
			triage_import '' "$TR_SPLIT_LIB" "$TR_SPLIT_SUB" go '' "${file#"$root"/}:$ln"
		fi
	done < <(rg -n -i -o -e "$OWNER_RE" "$@" "${RG_GO[@]}" || true)
	return 0
}

# triage_stack_names FILE: prints the known libraries that a table row or a list item
# of a STACK.md names (the name between non-name characters). A meta library counts
# only when the line is dependency shaped: its module path, `name v<digit>` or `name/`.
triage_stack_names() {
	local file="$1" line lib re low
	local -A found=()
	if [[ ! -f "$file" ]]; then return 0; fi
	while IFS= read -r line; do
		if [[ "$line" != ^[[:space:]]*(\||([-*+]|[0-9]+\.)[[:space:]]) ]]; then continue; fi
		line="${line//$'\x60'/}"
		for lib in "${KNOWN_LIBS[@]}"; do
			if [[ -n "${found[$lib]:-}" || "$line" != *"$lib"* ]]; then continue; fi
			re="(^|[^a-z0-9_/-])$lib([^a-z0-9_-]|$)"
			if [[ ! "$line" =~ $re ]]; then continue; fi
			if [[ -z "${NAMED_SEEN[$lib]:-}" ]]; then
				low="${line,,}"
				if [[ "$low" != *"github.com/larsartmann/$lib"* && "$line" != *"$lib v"[0-9]* && "$line" != *"$lib/"* ]]; then continue; fi
			fi
			found[$lib]=1
			printf '%s\n' "$lib"
		done
	done <"$file"
	return 0
}

# triage_signal DIR PATTERN: TR_SIG_FILES and TR_SIG_LINES count the files and the
# lines of DIR that match PATTERN (vendor and test files excluded).
triage_signal() {
	local line
	TR_SIG_FILES=0 TR_SIG_LINES=0
	while IFS= read -r line; do
		if [[ "$line" != ^(.+):([0-9]+)$ ]]; then continue; fi
		TR_SIG_FILES=$((TR_SIG_FILES + 1))
		TR_SIG_LINES=$((TR_SIG_LINES + BASH_REMATCH[2]))
	done < <(rg -c -e "$2" "$1" "${RG_GO[@]}" || true)
	return 0
}

# triage_how LIB: the detail of an imported library: Go imports of the root module
# print nothing; a require line only prints `go.mod require only` (`, indirect`
# without a direct one); sub-modules print `root and sub-modules: a, b` or `sub-modules: a, b`.
triage_how() {
	local lib="$1" what=''
	if ((${TR_N_GO[$lib]:-0} == 0)); then
		what='go.mod require only'
		if ((${TR_N_REQ[$lib]:-0} == 0)); then what+=', indirect'; fi
	fi
	if [[ -n "${TR_SUB[$lib]:-}" ]]; then
		if [[ -n "$what" ]]; then what+='; '; fi
		if ((${TR_N_ROOT[$lib]:-0} > 0)); then what+="root and sub-modules: ${TR_SUB[$lib]}"; else what+="sub-modules: ${TR_SUB[$lib]}"; fi
	fi
	if [[ -n "$what" ]]; then printf ' (%s)' "$what"; fi
	return 0
}

# triage_covered LIB: the imported libraries that the Covered by cell of LIB names,
# comma separated, in the order of the cell.
triage_covered() {
	local lib="$1" n found=''
	local -a cov=()
	if [[ -z "${AW_COVER_NAMES[$lib]:-}" ]]; then printf '%s' ''; return 0; fi
	IFS=, read -r -a cov <<<"${AW_COVER_NAMES[$lib]}"
	for n in "${cov[@]}"; do
		if [[ -n "${TR_IMP[$n]:-}" ]]; then found="${found:+$found,}$n"; fi
	done
	printf '%s' "$found"
	return 0
}

# triage_decide: the tier and the reason of every library of T_LIBS, and the summary
# line. Order: own repository; imported (A); declared in STACK.md (B, drift); covered
# by an imported library (C); signal fires at 2 or more files or 5 or more lines (B);
# a weaker hit is a weak signal (C, recorded); else C.
triage_decide() {
	local lib tier reason cover
	T_COUNT_A=0 T_COUNT_B=0 T_COUNT_C=0 T_DRIFT=0 T_WEAK=0
	for lib in "${T_LIBS[@]}"; do
		tier=C
		if [[ -n "${TR_OWN[$lib]:-}" ]]; then
			tier='-' reason='own repository'
		elif [[ -n "${TR_IMP[$lib]:-}" ]]; then
			tier=A
			reason="imported$(triage_how "$lib")"
			T_COUNT_A=$((T_COUNT_A + 1))
		elif [[ -n "${T_DECLARED[$lib]:-}" ]]; then
			tier=B
			reason='declared in STACK.md, not imported (drift)'
			T_COUNT_B=$((T_COUNT_B + 1))
			T_DRIFT=$((T_DRIFT + 1))
		else
			cover="$(triage_covered "$lib")"
			if [[ -n "$cover" ]]; then
				reason="covered by $cover"
			elif [[ -n "${AW_PATTERN[$lib]:-}" && "${AW_PATTERN[$lib]}" != none ]]; then
				triage_signal "$T_PROJECT" "${AW_PATTERN[$lib]}"
				T_SIG_FILES[$lib]=$TR_SIG_FILES
				T_SIG_LINES[$lib]=$TR_SIG_LINES
				if ((TR_SIG_FILES >= 2 || TR_SIG_LINES >= 5)); then
					tier=B
					reason="signal fires: $TR_SIG_FILES files, $TR_SIG_LINES lines"
				elif ((TR_SIG_FILES > 0)); then
					reason="weak signal ($TR_SIG_FILES files, $TR_SIG_LINES lines)"
					T_WEAK=$((T_WEAK + 1))
				else
					reason='not imported, no signal, not declared'
				fi
			else
				reason='not imported, no signal pattern, not declared'
			fi
			if [[ "$tier" == C ]]; then T_COUNT_C=$((T_COUNT_C + 1)); fi
		fi
		if [[ -z "${TR_IMP[$lib]:-}" && -n "${TR_SUB[$lib]:-}" && "$tier" != - ]]; then
			reason+=", sub-modules imported: ${TR_SUB[$lib]}"
		fi
		T_TIER[$lib]="$tier"
		T_REASON[$lib]="$reason"
		if [[ -n "${TR_IMP[$lib]:-}" ]]; then T_IMPORTED[$lib]=true; else T_IMPORTED[$lib]=false; fi
	done
	T_SUMMARY="triage: A=$T_COUNT_A B=$T_COUNT_B C=$T_COUNT_C drift=$T_DRIFT weak=$T_WEAK"
	return 0
}

# semver_lag PINNED NEWEST: prints current, behind patch, behind minor, behind major,
# or ahead (the pin is newer than the newest tag); `-` when either is not a semver tag.
semver_lag() {
	local re='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)' i d
	local -a pv=() nv=()
	if [[ ! "$1" =~ $re ]]; then printf '%s\n' -; return 0; fi
	pv=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")
	if [[ ! "$2" =~ $re ]]; then printf '%s\n' -; return 0; fi
	nv=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")
	for i in 0 1 2; do
		d=$((10#${pv[$i]} - 10#${nv[$i]}))
		if ((d > 0)); then printf 'ahead\n'; return 0; fi
		if ((d < 0)); then printf 'behind %s\n' "${LAG_NAMES[$i]}"; return 0; fi
	done
	printf 'current\n'
	return 0
}

# lib_newest_tag LIBRARY [SUBDIR]: prints the newest semver tag of the module of the
# library checkout under root_dir: the root module, or the sub-module SUBDIR (the
# first tag that starts with `<subdir>/v`, the prefix stripped). A release comes
# before a pre-release. Prints none when the checkout has no such tag, or not checked
# out when root_dir has no such directory.
lib_newest_tag() {
	local name="$1" sub="${2:-}" rel='' prefix tags tag first=''
	local cache_key="$1|$sub"
	if [[ -n "${TR_TAG_CACHE[$cache_key]:-}" ]]; then
		printf '%s\n' "${TR_TAG_CACHE[$cache_key]}"
		return 0
	fi
	while [[ ! -e "$root_dir/$name/.git" && "$name" == */* ]]; do
		rel="${name##*/}${rel:+/$rel}"
		name="${name%/*}"
	done
	if [[ ! -d "$root_dir/$name" ]]; then
		TR_TAG_CACHE[$cache_key]='not checked out'
	elif [[ ! -e "$root_dir/$name/.git" ]]; then
		TR_TAG_CACHE[$cache_key]=none
	else
		prefix="${rel:+$rel/}${sub:+$sub/}"
		tags="$(git -C "$root_dir/$name" tag --list --sort=-v:refname "${prefix}v*" 2>/dev/null || true)"
		while IFS= read -r tag; do
			tag="${tag#"$prefix"}"
			if [[ ! "$tag" =~ $TAG_RE ]]; then continue; fi
			tag="${BASH_REMATCH[2]}"
			if [[ -z "$first" ]]; then first="$tag"; fi
			if [[ "$tag" != *-* ]]; then first="$tag"; break; fi
		done <<<"$tags"
		TR_TAG_CACHE[$cache_key]="${first:-none}"
	fi
	printf '%s\n' "${TR_TAG_CACHE[$cache_key]}"
	return 0
}

# triage_pins: copies the fact lists into the T_* arrays and fills the pin, the
# target module, the newest tag and the lag of every library of T_LIBS. The pin is
# the require version of the root module, else of the first sub-module.
triage_pins() {
	local lib pinned target tag first
	local -a pkgs=()
	for lib in "${T_LIBS[@]}"; do
		pinned="${TR_PIN[$lib]:-}" target=''
		if [[ -z "$pinned" && -n "${TR_PKG[$lib]:-}" ]]; then
			IFS=, read -r -a pkgs <<<"${TR_PKG[$lib]}"
			for first in "${pkgs[@]}"; do
				first="${first#github.com/larsartmann/}"
				if [[ "$first" =~ ^(.*)/v[0-9]+$ ]]; then first="${BASH_REMATCH[1]}"; fi
				if [[ "$first" == "$lib" || -z "${TR_PIN[$first]:-}" ]]; then continue; fi
				pinned="${TR_PIN[$first]}"
				target="${first#"$lib"/}"
				break
			done
		fi
		tag="$(lib_newest_tag "$lib" "$target")"
		T_TARGET[$lib]="${target:-root}"
		T_PINNED[$lib]="${pinned:--}"
		T_TAG[$lib]="$tag"
		T_LAG[$lib]="$(semver_lag "${pinned:--}" "$tag")"
		T_PACKAGES[$lib]="${TR_PKG[$lib]:-}"
		T_SITES[$lib]="${TR_SITE[$lib]:-}"
		T_CONSUMERS[$lib]="${TR_CONS[$lib]:-}"
		T_SUBMODULES[$lib]="${TR_SUB[$lib]:-}"
	done
	return 0
}

# triage_sort_extras: the other imported first-party modules (the libraries after the
# known ones) in sorted order.
triage_sort_extras() {
	local -a extras=()
	local n=${#KNOWN_LIBS[@]}
	if ((${#T_LIBS[@]} <= n)); then return 0; fi
	mapfile -t extras < <(printf '%s\n' "${T_LIBS[@]:n}" | sort)
	T_LIBS=("${T_LIBS[@]:0:n}" "${extras[@]}")
	return 0
}

# ---------- one project ----------

# triage_project DIR: fills the T_* arrays with the facts of the project directory.
# Without any go.mod at depth 0 or 1 it prints `<dir>: no Go module, nothing to
# sweep`, sets TR_EMPTY and exits 0; a directory that does not exist exits 1.
triage_project() {
	local dir="$1" file lib
	local -a mods=()
	TR_FLEET=0
	triage_reset
	if [[ ! -d "$dir" ]]; then
		printf '%s: not a directory, nothing to triage\n' "$dir" >&2
		return 1
	fi
	dir="$(cd "$dir" && pwd)"
	T_PROJECT="$dir"
	for file in "$dir/go.mod" "$dir"/*/go.mod; do
		if [[ -f "$file" ]]; then mods+=("$file"); fi
	done
	if ((${#mods[@]} == 0)); then
		printf '%s: no Go module, nothing to sweep\n' "$dir"
		TR_EMPTY=1
		return 0
	fi
	T_LIBS=("${KNOWN_LIBS[@]}")
	for lib in "${T_LIBS[@]}"; do T_SOURCE[$lib]="${KNOWN_SOURCE[$lib]}"; done
	triage_gomods "$dir" "${mods[@]}"
	triage_scan_imports "$dir" "$dir"
	triage_sort_extras
	while IFS= read -r lib; do
		if [[ -n "$lib" ]]; then T_DECLARED[$lib]=1; fi
	done < <(triage_stack_names "$dir/STACK.md")
	triage_cover_names
	triage_decide
	triage_pins
	return 0
}

# ---------- output ----------

# triage_sites LIB: the first sites of the library, then `+n` for the rest.
triage_sites() {
	local -a s=()
	local IFS=,
	if [[ -n "${T_SITES[$1]:-}" ]]; then read -r -a s <<<"${T_SITES[$1]}"; fi
	if ((${#s[@]} > 4)); then printf '%s, +%d' "${s[*]:0:4}" $((${#s[@]} - 4)); else printf '%s' "${s[*]}"; fi
	return 0
}

# triage_signal_cell LIB: the signal counts as `files/lines`, or `-` without a run.
triage_signal_cell() {
	if [[ -z "${T_SIG_FILES[$1]:-}" ]]; then printf '%s' -; else printf '%s/%s' "${T_SIG_FILES[$1]}" "${T_SIG_LINES[$1]}"; fi
	return 0
}

# triage_print: the table (own repository first, then tiers A, B, C; inside a tier
# in the order of the sweep set) and the summary line.
triage_print() {
	local lib rank
	printf '| Library | Tier | Reason | Sites | Signal | Pinned | Newest tag | Lag |\n| --- | --- | --- | --- | --- | --- | --- | --- |\n'
	for rank in - A B C; do
		for lib in "${T_LIBS[@]}"; do
			if [[ "${T_TIER[$lib]}" != "$rank" ]]; then continue; fi
			printf '| %s | %s | %s | %s | %s | %s | %s | %s |\n' "$lib" "${T_TIER[$lib]}" "${T_REASON[$lib]}" "$(triage_sites "$lib")" "$(triage_signal_cell "$lib")" "${T_PINNED[$lib]}" "${T_TAG[$lib]}" "${T_LAG[$lib]}"
		done
	done
	printf '%s\n' "$T_SUMMARY"
	return 0
}

# triage_json_list LIST: a comma list as a JSON array of strings.
triage_json_list() {
	local -a items=()
	if [[ -n "$1" ]]; then IFS=, read -r -a items <<<"$1"; fi
	json_array "${items[@]}"
}

# triage_json: one JSON object, the libraries in the order of the sweep set.
triage_json() {
	local lib sep=''
	printf '{"project":%s,"libraries":[' "$(json_string "$T_PROJECT")"
	for lib in "${T_LIBS[@]}"; do
		printf '%s{"library":%s,"tier":%s,"reason":%s,"imported":%s,"packages":' "$sep" "$(json_string "$lib")" "$(json_string "${T_TIER[$lib]}")" "$(json_string "${T_REASON[$lib]}")" "${T_IMPORTED[$lib]}"
		triage_json_list "${T_PACKAGES[$lib]:-}"
		printf ',"sites":'
		triage_json_list "${T_SITES[$lib]:-}"
		printf ',"pinned":%s,"tag":%s,"lag":%s,"signal_files":%s,"signal_lines":%s,"sub_modules":' "$(json_string "${T_PINNED[$lib]}")" "$(json_string "${T_TAG[$lib]}")" "$(json_string "${T_LAG[$lib]}")" "${T_SIG_FILES[$lib]:-0}" "${T_SIG_LINES[$lib]:-0}"
		triage_json_list "${T_SUBMODULES[$lib]:-}"
		printf '}'
		sep=,
	done
	printf ']}\n'
	return 0
}

# ---------- the fleet ----------

# triage_skip NAME: exit 0 when a project directory of that name is skipped.
triage_skip() {
	local n
	for n in "${SKIP_DIRS[@]}"; do
		if [[ "$n" == "$1" ]]; then return 0; fi
	done
	return 1
}

# triage_fleet_signal PATTERN DIR...: ONE rg pass with per-file counts over the
# project directories; TR_SIG sums the lines and TR_SIGF the files per project and entry.
triage_fleet_signal() {
	local pattern="$1" line
	shift
	while IFS= read -r line; do
		if [[ "$line" != ^(.+):([0-9]+)$ ]]; then continue; fi
		triage_prefix "${BASH_REMATCH[1]}" "$TR_F_ROOT"
		if [[ "$TR_PRE" == skip ]]; then continue; fi
		TR_SIG[$TR_PRE|$TR_ENTRY]=$(( ${TR_SIG[$TR_PRE|$TR_ENTRY]:-0} + BASH_REMATCH[2] ))
		TR_SIGF[$TR_PRE|$TR_ENTRY]=$((${TR_SIGF[$TR_PRE|$TR_ENTRY]:-0} + 1))
	done < <(rg -c -e "$pattern" "$@" "${RG_GO[@]}" || true)
	return 0
}

# triage_covered_fleet PROJECT LIBRARY: exit 0 when the project imports a library
# that the Covered by cell of LIBRARY names.
triage_covered_fleet() {
	local n
	if [[ -z "${AW_COVER_NAMES[$2]:-}" ]]; then return 1; fi
	IFS=, read -r -a triage_cov <<<"${AW_COVER_NAMES[$2]}"
	for n in "${triage_cov[@]}"; do
		if [[ -n "${TR_IMP[$1|$n]:-}" ]]; then return 0; fi
	done
	return 1
}

# triage_fleet_table: the fleet table as a markdown file: heading, the root line, the
# ranked rows and the totals line.
triage_fleet_table() {
	local rank=0 _score p imported declared fired weak drift reports contract
	printf '# Fleet triage %s\n\n' "$TR_F_DATE"
	printf 'Root: %s, %d Go project(s), directories named %s are skipped, %d s.\n\n' "$TR_F_ROOT" "$TR_F_COUNT" "${SKIP_DIRS[*]}" "$TR_F_SECONDS"
	printf '| Rank | Project | Imported | Declared | Fired | Weak | Drift | Reports |\n| --- | --- | --- | --- | --- | --- | --- | --- |\n'
	while IFS=$'\t' read -r _score p imported declared fired weak drift reports contract; do
		rank=$((rank + 1))
		printf '| %d | %s | %d | %d | %d | %d | %d | %d (%d contract) |\n' "$rank" "$p" "$imported" "$declared" "$fired" "$weak" "$drift" "$reports" "$contract"
	done < <(printf '%s\n' "${TR_ROWS[@]}" | sort -t $'\t' -k1,1nr -k2,2)
	printf '\nfleet: %d project(s), imported %d, declared %d, fired %d, weak %d, drift %d, reports %d (%d contract), %d s\n' "$TR_F_COUNT" "${TR_F_TOTALS[0]}" "${TR_F_TOTALS[1]}" "${TR_F_TOTALS[2]}" "${TR_F_TOTALS[3]}" "${TR_F_TOTALS[4]}" "${TR_F_TOTALS[5]}" "${TR_F_TOTALS[6]}" "$TR_F_SECONDS"
	return 0
}

# triage_fleet: one row per Go project directory under root_dir (skipped: the names
# of SKIP_DIRS): imported, declared, fired, weak, drift and reports, ranked by
# imported plus fired, highest first. The table is printed and written to
# FLEET_DIR/triage-<date>.md. ONE import pass, one pass per signal pattern, one
# pass for the report files: no rg per project.
triage_fleet() {
	local root="${root_dir%/}" d p file lib entry key
	local n_imported n_declared n_fired n_weak n_drift n_files n_contract f l
	local -a dirs=() files=()
	local start=$SECONDS
	if [[ ! -d "$root" ]]; then
		printf 'triage: --root is not a directory: %s\n' "$root" >&2
		return 1
	fi
	TR_FLEET=1
	triage_facts_reset
	TR_PROJ=() TR_EXTRA=() TR_SIG=() TR_SIGF=() TR_DECL_F=() TR_REP=() TR_CONTRACT=() TR_ROWS=() TR_F_TOTALS=(0 0 0 0 0 0 0)
	TR_ENTRY=''
	for d in "$root"/*/; do
		d="${d%/}"
		p="${d##*/}"
		if triage_skip "$p"; then continue; fi
		if [[ ! -f "$d/go.mod" ]]; then continue; fi
		TR_PROJ[$p]=1
		dirs+=("$d")
	done
	TR_F_DATE="$(date +%F)"
	TR_F_ROOT="$root"
	TR_F_COUNT=${#TR_PROJ[@]}
	if ((${#dirs[@]} > 0)); then
		for file in "$root"/*/go.mod "$root"/*/*/go.mod; do
			if [[ -f "$file" ]]; then files+=("$file"); fi
		done
		triage_gomods "$root" "${files[@]}"
		triage_scan_imports "$root" "${dirs[@]}"
		for entry in "${AW_ORDER[@]}"; do
			TR_ENTRY="$entry"
			if [[ -n "${AW_PATTERN[$entry]}" && "${AW_PATTERN[$entry]}" != none ]]; then triage_fleet_signal "${AW_PATTERN[$entry]}" "${dirs[@]}"; fi
		done
		TR_ENTRY=''
		while IFS= read -r file; do
			triage_prefix "$file" "$root"
			if [[ "$TR_PRE" == skip ]]; then continue; fi
			TR_REP[$TR_PRE]=$(( ${TR_REP[$TR_PRE]:-0} + 1 ))
		done < <(rg --files "${dirs[@]}" --glob '**/docs/review/libs/*.md' || true)
		while IFS= read -r file; do
			triage_prefix "$file" "$root"
			if [[ "$TR_PRE" == skip ]]; then continue; fi
			TR_CONTRACT[$TR_PRE]=$(( ${TR_CONTRACT[$TR_PRE]:-0} + 1 ))
		done < <(rg -l -e '^contract: libs-report/' "${dirs[@]}" --glob '**/docs/review/libs/*.md' || true)
		for p in "${!TR_PROJ[@]}"; do
			while IFS= read -r lib; do
				if [[ -n "$lib" ]]; then TR_DECL_F[$p|$lib]=1; fi
			done < <(triage_stack_names "$root/$p/STACK.md")
		done
		for p in "${!TR_PROJ[@]}"; do
			n_imported=${TR_EXTRA[$p]:-0} n_declared=0 n_fired=0 n_weak=0 n_drift=0
			for lib in "${KNOWN_LIBS[@]}"; do
				key="$p|$lib"
				if [[ -n "${TR_OWN[$key]:-}" ]]; then continue; fi
				if [[ -n "${TR_IMP[$key]:-}" ]]; then n_imported=$((n_imported + 1)); continue; fi
				if [[ -n "${TR_DECL_F[$key]:-}" ]]; then
					n_declared=$((n_declared + 1))
					n_drift=$((n_drift + 1))
					continue
				fi
				if triage_covered_fleet "$p" "$lib"; then continue; fi
				if [[ -z "${AW_PATTERN[$lib]:-}" || "${AW_PATTERN[$lib]}" == none ]]; then continue; fi
				f=${TR_SIGF[$key]:-0} l=${TR_SIG[$key]:-0}
				if ((f >= 2 || l >= 5)); then n_fired=$((n_fired + 1)); elif ((f > 0)); then n_weak=$((n_weak + 1)); fi
			done
			n_files=${TR_REP[$p]:-0} n_contract=${TR_CONTRACT[$p]:-0}
			TR_ROWS+=("$((n_imported + n_fired))"$'\t'"$p"$'\t'"$n_imported"$'\t'"$n_declared"$'\t'"$n_fired"$'\t'"$n_weak"$'\t'"$n_drift"$'\t'"$n_files"$'\t'"$n_contract")
			TR_F_TOTALS=("$((TR_F_TOTALS[0] + n_imported))" "$((TR_F_TOTALS[1] + n_declared))" "$((TR_F_TOTALS[2] + n_fired))" "$((TR_F_TOTALS[3] + n_weak))" "$((TR_F_TOTALS[4] + n_drift))" "$((TR_F_TOTALS[5] + n_files))" "$((TR_F_TOTALS[6] + n_contract))")
		done
	fi
	TR_F_SECONDS=$((SECONDS - start))
	mkdir -p "$FLEET_DIR"
	triage_fleet_table | tee "$FLEET_DIR/triage-$TR_F_DATE.md"
	return 0
}

# ---------- the sub-command ----------

# cmd_triage: `triage <project-dir> [--all] [--json] [--root <dir>]`.
cmd_triage() {
	load_adopt_when
	triage_meta_libs
	triage_known
	if [[ "$all" -eq 1 ]]; then
		triage_fleet
		return 0
	fi
	if ! triage_project "$project_dir"; then exit 1; fi
	if [[ "$TR_EMPTY" == 1 ]]; then return 0; fi
	if [[ "$json" -eq 1 ]]; then triage_json; else triage_print; fi
	return 0
}

# ---------- the self-test ----------

# triage_fixture_tag DIR NAME: a tag ref written by hand into a repository that the
# self-test initialized (the git of this host refuses `git tag NAME COMMIT` without
# an editor); a name with a slash becomes a tag under a directory.
triage_fixture_tag() {
	local ref="$1/.git/refs/tags/$2"
	mkdir -p "${ref%/*}"
	printf '4b825dc642cb6eb9a060e54bf8d69288fbee4904\n' >"$ref"
	return 0
}

# self_test_triage: a fixture fleet under the cache directory: app (a root go.mod
# with three direct and two indirect requires, a nested module, an import with the
# owner spelled LarsArtmann, a signal that fires, a weak signal, a STACK.md with a
# drift and a report), cov (a library covered by an imported wildcard) and self (the
# go-retry repository itself); a fake meta on PATH; then the facts in-process and
# the sub-command through fixture_run.
self_test_triage() {
	local fx app cov own lib i
	fx="$(mktemp -d "${HOME}/.cache/libs-sweep/triage-fixture.XXXXXX" || mktemp -d)"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
	FIXTURE_HOME="$fx/home"
	root_dir="$fx/home/projects"
	FLEET_DIR="$fx/fleet"
	app="$root_dir/app"
	cov="$root_dir/cov"
	own="$root_dir/self"
	mkdir -p "$HOME/.cache/libs-sweep" "$fx/bin" "$app/sub/docs/review/libs" "$cov" "$own" "$root_dir/httputil/server_timing" "$fx/empty"
	PATH="$fx/bin:$PATH"
	cat >"$fx/bin/meta" <<'EOF'
#!/usr/bin/env bash
# The inventory of the fixture: two names tagged lib, one tagged lib? and one tagged docs.
cat <<JSON
{
  "docs": {"tags": ["docs"]},
  "go-retry": {"tags": ["go", "lib"]},
  "fixture-lib": {"tags": ["lib"], "domain": "x"},
  "a-tool": {"tags": ["tool", "lib?"]}
}
JSON
EOF
	chmod +x "$fx/bin/meta"
	cat >"$app/go.mod" <<'EOF'
module github.com/LarsArtmann/app

go 1.22

require (
	github.com/larsartmann/go-retry v0.9.0
	github.com/larsartmann/httputil v1.9.0
	github.com/larsartmann/go-health v0.2.0
	github.com/larsartmann/go-output v0.38.7 // indirect
	github.com/larsartmann/go-idempotency v0.6.0 // indirect
)
EOF
	cat >"$app/main.go" <<'EOF'
package main

import (
	"github.com/LarsArtmann/go-retry"
	"github.com/LarsArtmann/go-widget"
)

func main() { retry.Do(nil) }
EOF
	{
		printf 'package main\n\n'
		for i in 1 2 3 4 5 6; do printf '// text/event-stream update %d\n' "$i"; done
	} >"$app/events.go"
	printf 'package main\n\n// fsnotify is wired by hand\n' >"$app/watch.go"
	cat >"$app/sub/go.mod" <<'EOF'
module github.com/LarsArtmann/app/sub

go 1.22

require github.com/larsartmann/httputil/server_timing v1.0.3
EOF
	cat >"$app/sub/x.go" <<'EOF'
package sub

import (
	"github.com/LarsArtmann/go-output"
	"github.com/LarsArtmann/httputil/server_timing"
)
EOF
	{
		printf '# STACK\n\n## Chosen foundation\n\n| Category | Choice (first-party = star) | Why |\n| --- | --- | --- |\n'
		printf '| Retries | \xe2\x98\x85 go-retry v0.9.0 | exponential backoff |\n'
		printf '| Status page | \xe2\x98\x85 go-health-dashboard v0.1.0 | one operator |\n\n## Decision log\n\n'
		printf -- '- journal was asked for and declined.\n- fixture-lib is a name in prose only.\n'
	} >"$app/STACK.md"
	printf -- '---\ncontract: libs-report/v1\nmodule: github.com/larsartmann/go-retry\n---\n' >"$app/docs/review/libs/go-retry.md"
	printf '# Old notes\n\nNo frontmatter here.\n' >"$app/docs/review/libs/old-notes.md"
	cat >"$cov/go.mod" <<'EOF'
module github.com/larsArtmann/cov

go 1.22

require github.com/larsartmann/cqrs-htmx/v4 v4.19.1
EOF
	{
		printf 'package main\n\nimport "github.com/larsartmann/cqrs-htmx/v4"\n\n'
		for i in 1 2 3 4 5 6; do printf '// If-None-Match check %d\n' "$i"; done
	} >"$cov/x.go"
	printf 'module github.com/larsartmann/go-retry\n\ngo 1.22\n' >"$own/go.mod"
	{
		printf 'package retry\n\n'
		for i in 1 2 3 4 5 6; do printf '// backoff step %d\n' "$i"; done
	} >"$own/r.go"
	printf 'module github.com/larsartmann/httputil/server_timing\n\ngo 1.22\n' >"$root_dir/httputil/server_timing/go.mod"
	git init -q "$root_dir/go-retry" "$root_dir/httputil" "$root_dir/go-health"
	triage_fixture_tag "$root_dir/go-retry" v1.0.0
	triage_fixture_tag "$root_dir/go-retry" v0.9.0
	triage_fixture_tag "$root_dir/httputil" v1.9.1
	triage_fixture_tag "$root_dir/httputil" v1.9.0
	triage_fixture_tag "$root_dir/httputil" server_timing/v1.0.3
	triage_fixture_tag "$root_dir/httputil" server_timing/v1.0.0-rc.1

	load_adopt_when
	assert_eq 'load_adopt_when: the 32 rows in table order' 32 "${#AW_ORDER[@]}"
	assert_eq 'load_adopt_when: the pattern loses its backticks, an escaped pipe is a pipe' '(?i)backoff|maxretr(y|ies)|maxatttempts?' "${AW_PATTERN[go-retry]}"
	assert_eq 'load_adopt_when: the last row is the sub-module entry' 'go-finding/toolsdk' "${AW_ORDER[31]}"
	triage_meta_libs
	assert_eq 'triage_meta_libs: exactly the names tagged lib' 11 "${META_LIBS[go-retry]:-}${META_LIBS[fixture-lib]:-}"
	assert_eq 'triage_meta_libs: lib? and docs are not lib' '' "${META_LIBS[a-tool]:-}${META_LIBS[docs]:-}"
	triage_known
	assert_eq 'triage_known: the named list plus the meta names' '33 fixture-lib' "${#KNOWN_LIBS[@]} ${KNOWN_LIBS[32]}"
	triage_cover_names
	assert_eq 'triage_cover_names: the libraries a Covered by cell names' 'go-datastar,go-health-dashboard,go-aichat,go-appkit,cqrs-htmx' "${AW_COVER_NAMES[go-sse]}"
	assert_eq 'triage_cover_names: a cell that starts with none names none' '' "${AW_COVER_NAMES[go-error-family]:-}"
	assert_eq 'semver_lag: the same version' current "$(semver_lag v0.9.0 v0.9.0)"
	assert_eq 'semver_lag: a newer minor version' 'behind minor' "$(semver_lag v1.9.0 v1.10.2)"
	assert_eq 'semver_lag: a newer patch version' 'behind patch' "$(semver_lag v1.9.0 v1.9.1)"
	assert_eq 'semver_lag: a newer major version' 'behind major' "$(semver_lag v0.9.0 v1.0.0)"
	assert_eq 'semver_lag: a pin ahead of the newest tag' ahead "$(semver_lag v2.0.0 v1.9.9)"
	assert_eq 'semver_lag: an unknown side' - "$(semver_lag none v1.0.0)"
	assert_eq 'lib_newest_tag: the newest release of the root module' v1.0.0 "$(lib_newest_tag go-retry)"
	assert_eq 'lib_newest_tag: the prefix of a sub-module tag is stripped, a release beats a pre-release' v1.0.3 "$(lib_newest_tag httputil server_timing)"
	assert_eq 'lib_newest_tag: a checkout without a tag' none "$(lib_newest_tag go-health)"
	assert_eq 'lib_newest_tag: a library without a checkout' 'not checked out' "$(lib_newest_tag go-widget)"

	triage_project "$app"
	assert_eq 'triage_project: the summary line' 'triage: A=6 B=2 C=26 drift=1 weak=1' "$T_SUMMARY"
	assert_eq 'triage_project: an imported library is tier A with the reason imported' 'A imported' "${T_TIER[go-retry]} ${T_REASON[go-retry]}"
	assert_eq 'triage_project: the owner spelled LarsArtmann is the same module' true "${T_IMPORTED[go-retry]}"
	assert_has 'triage_project: the site of the import line is file:line' 'main.go:4' "${T_SITES[go-retry]}"
	assert_has 'triage_project: the require line is a site too' 'go.mod:6' "${T_SITES[go-retry]}"
	assert_eq 'triage_project: the pin comes from the require line, the lag from the tag' 'v0.9.0 v1.0.0 behind major' "${T_PINNED[go-retry]} ${T_TAG[go-retry]} ${T_LAG[go-retry]}"
	assert_has 'triage_project: the nested module is the consumer of its import' 'github.com/LarsArtmann/app/sub' "${T_CONSUMERS[go-output]}"
	assert_has 'triage_project: the site inside the nested module' 'sub/x.go:4' "${T_SITES[go-output]}"
	assert_eq 'triage_project: the root and the sub-module of httputil' 'server_timing github.com/larsartmann/httputil/server_timing' "${T_SUBMODULES[httputil]} ${T_PACKAGES[httputil]#*,}"
	assert_eq 'triage_project: the pin, the tag and the lag of the root module' 'v1.9.0 v1.9.1 behind patch' "${T_PINNED[httputil]} ${T_TAG[httputil]} ${T_LAG[httputil]}"
	assert_eq 'triage_project: a require line without an import is imported' 'A imported (go.mod require only)' "${T_TIER[go-health]} ${T_REASON[go-health]}"
	assert_eq 'triage_project: an indirect require line is imported and says so' 'A imported (go.mod require only, indirect)' "${T_TIER[go-idempotency]} ${T_REASON[go-idempotency]}"
	assert_eq 'triage_project: a checkout without a tag gives the lag unknown' 'none -' "${T_TAG[go-health]} ${T_LAG[go-health]}"
	assert_eq 'triage_project: a declared library without an import is tier B, a drift' 'B declared in STACK.md, not imported (drift)' "${T_TIER[go-health-dashboard]} ${T_REASON[go-health-dashboard]}"
	assert_eq 'triage_project: a signal on 5 or more lines fires' 'B signal fires: 1 files, 6 lines' "${T_TIER[go-sse]} ${T_REASON[go-sse]}"
	assert_eq 'triage_project: a weaker hit is a weak signal' 'C weak signal (1 files, 1 lines)' "${T_TIER[go-filewatcher]} ${T_REASON[go-filewatcher]}"
	assert_eq 'triage_project: nothing at all is tier C' 'C not imported, no signal, not declared' "${T_TIER[go-etag]} ${T_REASON[go-etag]}"
	assert_eq 'triage_project: a meta library has no pattern' 'C not imported, no signal pattern, not declared' "${T_TIER[fixture-lib]} ${T_REASON[fixture-lib]}"
	assert_eq 'triage_project: a first-party module that no list names is tier A' 'A imported' "${T_TIER[go-widget]} ${T_REASON[go-widget]}"
	assert_eq 'triage_project: the three sources of the sweep set' 'prompt meta import' "${T_SOURCE[go-retry]} ${T_SOURCE[fixture-lib]} ${T_SOURCE[go-widget]}"
	assert_eq 'triage_project: a meta library named in prose is not declared' '' "${T_DECLARED[fixture-lib]:-}"
	assert_eq 'triage_project: no signal runs for an imported library' '' "${T_SIG_FILES[go-health]:-}"

	triage_project "$cov"
	assert_eq 'triage_project: a library covered by an imported one is tier C' 'C covered by cqrs-htmx' "${T_TIER[go-etag]} ${T_REASON[go-etag]}"
	assert_eq 'triage_project: the versioned path imports the wildcard root module' 'A imported v4.19.1 github.com/larsartmann/cqrs-htmx/v4' "${T_TIER[cqrs-htmx]} ${T_REASON[cqrs-htmx]} ${T_PINNED[cqrs-htmx]} ${T_PACKAGES[cqrs-htmx]}"
	triage_project "$own"
	assert_eq 'triage_project: the project that is the library is skipped' '- own repository' "${T_TIER[go-retry]} ${T_REASON[go-retry]}"
	assert_eq 'triage_project: no signal runs for the own repository' '' "${T_SIG_FILES[go-retry]:-}"

	triage_fleet >"$fx/fleet.txt"
	assert_has 'triage_fleet: the first row ranks imported plus fired' '| 1 | app | 6 | 2 | 1 | 1 | 1 | 2 (1 contract) |' "$(cat "$fx/fleet.txt")"
	assert_has 'triage_fleet: the second row' '| 2 | cov | 1 | 0 | 0 | 0 | 0 | 0 (0 contract) |' "$(cat "$fx/fleet.txt")"
	assert_has 'triage_fleet: the own repository imports nothing' '| 3 | self | 0 | 0 | 0 | 0 | 0 | 0 (0 contract) |' "$(cat "$fx/fleet.txt")"
	assert_has 'triage_fleet: the totals line' 'fleet: 3 project(s), imported 7, declared 2, fired 1, weak 1, drift 1, reports 2 (1 contract),' "$(cat "$fx/fleet.txt")"
	assert_has 'triage_fleet: the dated file under the fleet directory' '| 1 | app | 6 | 2 |' "$(cat "$FLEET_DIR/triage-$(date +%F).md")"

	assert_exit 'triage: exit 0' 0 fixture_run triage "$app"
	assert_has 'triage: the row of an imported library' '| go-retry | A | imported | go.mod:6,main.go:4 | - | v0.9.0 | v1.0.0 | behind major |' "$CAPTURED"
	assert_has 'triage: the summary line' 'triage: A=6 B=2 C=26 drift=1 weak=1' "$CAPTURED"
	assert_exit 'triage: a directory that does not exist exits 1' 1 fixture_run triage "$fx/missing"
	assert_has 'triage: the error names the directory, on stderr' "$fx/missing: not a directory, nothing to triage" "$CAPTURED_ERR"
	assert_exit 'triage: a directory without a Go module exits 0' 0 fixture_run triage "$fx/empty"
	assert_eq 'triage: the no-module line' "$fx/empty: no Go module, nothing to sweep" "$CAPTURED"
	assert_exit 'triage --json: exit 0' 0 fixture_run triage "$app" --json
	assert_has 'triage --json: the object starts with the project and the sweep set' "{\"project\":\"$app\",\"libraries\":[{\"library\":\"go-error-family\",\"tier\":\"C\"" "$CAPTURED"
	assert_has 'triage --json: a tier B library with its signal' '"library":"go-sse","tier":"B","reason":"signal fires: 1 files, 6 lines"' "$CAPTURED"
	assert_has 'triage --json: the sub-modules of a library' '"sub_modules":["server_timing"]}' "$CAPTURED"
	assert_has 'triage --json: the last library closes the object' '"library":"go-widget","tier":"A"' "$CAPTURED"
	assert_has 'triage --json: the object closes' '"sub_modules":[]}]}' "$CAPTURED"
	assert_exit 'triage --all: exit 0' 0 fixture_run triage --all
	assert_has 'triage --all: the fleet table on stdout' '| 1 | app | 6 | 2 | 1 | 1 | 1 | 2 (1 contract) |' "$CAPTURED"
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
