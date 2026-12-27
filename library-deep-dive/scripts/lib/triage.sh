# shellcheck shell=bash
# triage.sh: the `triage` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/common.sh, which owns every helper used here. triage is the facts layer
# of the sweep: it decides the tier of every library of the sweep set for one
# project, or for the whole fleet with --all, from three facts. Import: a Go import
# line or a direct go.mod require line names the module (an indirect require is no
# import). Declaration: a table row or a list item of STACK.md names the library.
# Signal: the pattern of the adopt-when table finds the concern built by hand. triage
# reads only; stub, brief and fresh read the T_* and AW_* arrays it fills. A library
# that is not imported, not declared, without a signal and not one of the 35 named
# is outside the sweep set. The fleet mode lives in lib/triage_fleet.sh.
declare -g -- project_dir json all root_dir LIB_DIR # option state from common.sh, named so shellcheck reads this file alone

ADOPT_WHEN="$(cd "$LIB_DIR/../../references" && pwd)/adopt-when.md"
readonly ADOPT_WHEN
# An import line names its path in double quotes; a comment that mentions a module
# path is no import, so the quotes belong to the expression.
readonly OWNER_RE='"github\.com/larsartmann/[a-z0-9_./-]+"'
readonly -a RG_GO=(--glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go')
# A wildcard library is imported by any path under its name; any other library by its root path only.
readonly -A WILDCARD_LIBS=(["go-appkit"]=1 ["go-cqrs-lite"]=1 ["cqrs-htmx"]=1 ["templ-components"]=1)
# The 32 named libraries in the order of the adopt-when table, then the three
# sub-module entries of the contract (httputil/server_timing, httputil/endpoints,
# go-appkit/appshell): each has a row and a tier of its own, like a named library.
readonly NAMED=$'go-error-family\ngo-idempotency\ngo-retry\ngo-business-rules\ngo-etag\nhttputil\ngo-codec\ngo-sse\ngo-htmx\ngo-datastar\ngo-atomic-write\ngo-filewatcher\ngo-daemon\ngo-output\ngo-health\ngo-health-dashboard\ngo-aichat\ngo-rating\ngo-birthday\ngo-credentials-store\ncmdguard\ntempl-components\ngo-appkit\ngo-cqrs-lite\ncqrs-htmx\ngo-finding\nlinter-autoconfigure-sdk\ngo-policy-dsl\ngo-dag-app\ngo-linter-sdk\ngo-compliance\ngo-finding/toolsdk\nhttputil/server_timing\nhttputil/endpoints\ngo-appkit/appshell'
mapfile -t NAMED_LIBS <<<"$NAMED"
readonly NAMED_LIBS
# A semver tag as the lib_tag rule of the contract allows it: its three numbers are
# the first three capture groups. HEAD anchors it at the start of a pin; TAG is a
# whole tag, behind the `<major>/` prefix some repositories put in front of a
# sub-module tag. A parenthesis in a literal of [[ =~ ]] is a syntax error, so every
# expression of a path or of an rg line is a variable too.
readonly SEMVER_RE='v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?'
readonly SEMVER_HEAD_RE="^${SEMVER_RE}"
readonly TAG_RE="^(v[0-9]+/)?(${SEMVER_RE})\$"
readonly -a LAG_NAMES=(major minor patch)
readonly RG_LINE_RE='^(.+):([0-9]+):(.*)$'
readonly RG_COUNT_RE='^(.+):([0-9]+)$'
readonly MAJOR_RE='^(.*)/v[0-9]+$'
readonly MAJOR_SEG_RE='^v[0-9]+(/|$)'
readonly STACK_ROW_RE='^[[:space:]]*(\||([-*+]|[0-9]+\.)[[:space:]])'

# The facts of the last triage_project: the state the later sub-command files read.
# T_LIBS is the sweep set: the named libraries, the meta libraries, then the other imported first-party modules.
declare -g -a T_LIBS=()
# Per library: tier (A, B or C; - for the own repository and for a library outside
# the sweep set), reason, true|false, packages, sites file:line, pin, newest tag, lag,
# signal counts, sub-modules.
declare -g -A T_TIER=() T_REASON=() T_IMPORTED=() T_PACKAGES=() T_SITES=() T_PINNED=() T_TAG=() T_LAG=() T_SIG_FILES=() T_SIG_LINES=() T_SUBMODULES=()
# Per library: prompt|meta|import, 1 when STACK.md names it, its consumer modules, and
# the module its pin and tag describe (root or a sub-module).
declare -g -A T_SOURCE=() T_DECLARED=() T_CONSUMERS=() T_TARGET=()
# The project directory and the summary line.
declare -g -- T_PROJECT='' T_SUMMARY=''
# The libraries of the adopt-when table, in table order.
declare -g -a AW_ORDER=()
# The five text cells of a row, keyed by library: the pattern without backticks, an
# escaped pipe read as a pipe.
declare -g -A AW_CONCERN=() AW_PATTERN=() AW_ADOPT=() AW_NEVER=() AW_COVERED=()
# The known libraries a Covered by cell names, comma separated (empty for a cell that starts with none).
declare -g -A AW_COVER_NAMES=()
# The names tagged lib in the inventory of meta.
declare -g -A META_LIBS=()
# Private state of this file: the sweep set before the imports, keyed by name.
declare -g -a KNOWN_LIBS=()
declare -g -A KNOWN_SEEN=() KNOWN_SOURCE=() NAMED_SEEN=()
# The fact maps, keyed by library, or by project|library in the fleet.
declare -g -A TR_OWN=() TR_OWN_PRE=() TR_MOD_OF=() TR_IMP=() TR_N_GO=() TR_IND=() TR_IND_SITE=() TR_N_ROOT=() TR_SUB=() TR_PKG=() TR_SITE=() TR_CONS=() TR_PIN=() TR_LIST_SEEN=() TR_SUB_OK=() TR_TAG_CACHE=()
declare -g -A TR_RANK=() # the print order of the libraries: 0 own repository, 1 A, 2 B, 3 C, 4 outside the sweep set
# Flags and the values of the last step: project without a go.mod, cover
# names done (the fleet mode is on when TR_F_ROOT of lib/triage_fleet.sh is set), the fleet project of the last file, the consumer module of the last import,
# the last split path, the counts of the last signal.
declare -g -- TR_EMPTY=0 TR_COVER_DONE=0 TR_PRE='' TR_CONSUMER='' TR_SPLIT_LIB='' TR_SPLIT_SUB='' TR_SPLIT_PATH='' TR_SPLIT_RAW='' TR_HIT_FILES=0 TR_HIT_LINES=0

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
		# shellcheck disable=SC2034  # the three text cells are read by the later sub-command files (stub, brief)
		AW_CONCERN[$lib]="$concern" AW_ADOPT[$lib]="$adopt" AW_NEVER[$lib]="$never"
		AW_PATTERN[$lib]="$pattern"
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
		# Whitespace goes; every brace, bracket, colon and comma becomes a token of
		# its own; a string stays one token. A project key sits at depth 1, its tags
		# at depth 3, so the format of the inventory (indented or not) does not matter.
		{
			gsub(/[ \t]/, "")
			gsub(/[][{}:,]/, "\n&\n")
			n = split($0, t, "\n")
			for (i = 1; i <= n; i++) {
				c = t[i]
				if (c == "") continue
				if (c == "{" || c == "[") {
					depth++
					if (c == "[" && depth == 3 && last == "\"tags\"") intags = 1
				} else if (c == "}" || c == "]") {
					if (c == "]") intags = 0
					depth--
				} else if (c == ":") {
					if (depth == 1) name = last
				} else if (c != ",") {
					if (intags && depth == 3 && c == "\"lib\"") print substr(name, 2, length(name) - 2)
					last = c
				}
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
	for n in "${NAMED_LIBS[@]}"; do
		KNOWN_SEEN[$n]=1
		KNOWN_SOURCE[$n]=prompt
		NAMED_SEEN[$n]=1
	done
	if ((${#META_LIBS[@]} > 0)); then
		while IFS= read -r n; do
			if [[ -z "${KNOWN_SEEN[$n]:-}" ]]; then
				KNOWN_LIBS+=("$n")
				KNOWN_SEEN[$n]=1
				KNOWN_SOURCE[$n]=meta
			fi
		done < <(printf '%s\n' "${!META_LIBS[@]}" | sort)
	fi
	return 0
}

# ---------- paths, lists and facts ----------

# triage_reset: clears the facts of the last triage_project and the private maps.
triage_reset() {
	T_LIBS=()
	T_TIER=() T_REASON=() T_IMPORTED=() T_PACKAGES=() T_SITES=() T_PINNED=() T_TAG=() T_LAG=() T_SIG_FILES=() T_SIG_LINES=() T_SUBMODULES=()
	T_SOURCE=() T_DECLARED=() T_CONSUMERS=() T_TARGET=() TR_RANK=()
	T_PROJECT='' T_SUMMARY=''
	TR_EMPTY=0
	triage_facts_reset
}

# triage_facts_reset: clears the private fact maps.
triage_facts_reset() {
	TR_OWN=() TR_OWN_PRE=() TR_MOD_OF=() TR_IMP=() TR_N_GO=() TR_IND=() TR_IND_SITE=() TR_N_ROOT=() TR_SUB=() TR_PKG=() TR_SITE=() TR_CONS=() TR_PIN=() TR_LIST_SEEN=() TR_SUB_OK=() TR_TAG_CACHE=()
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
# library keeps every path, and so does a library without a checkout; an entry of
# the sweep set is a module by definition.
triage_sub_ok() {
	local lib="$1" sub="$2" f k="$1|$2"
	if [[ -z "$sub" ]]; then return 0; fi
	if [[ -z "${TR_SUB_OK[$k]:-}" ]]; then
		TR_SUB_OK[$k]=0
		if [[ -n "${WILDCARD_LIBS[$lib]:-}" || -n "${KNOWN_SEEN[$lib / $sub]:-}" || ! -d "$root_dir/$lib" || -f "$root_dir/$lib/$sub/go.mod" ]]; then
			TR_SUB_OK[$k]=1
		else
			for f in "$root_dir/$lib/$sub"/v*/go.mod; do
				if [[ -f "$f" ]]; then TR_SUB_OK[$k]=1; fi
			done
		fi
	fi
	if [[ "${TR_SUB_OK[$k]}" == 1 ]]; then return 0; fi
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
	p="${p#github.com/larsartmann/}"
	TR_SPLIT_LIB="${p%%/*}"
	TR_SPLIT_SUB='' TR_SPLIT_PATH="$p"
	if [[ "$p" != */* ]]; then return 0; fi
	rest="$p"
	if [[ "$p" =~ $MAJOR_RE ]]; then rest="${BASH_REMATCH[1]}"; fi
	TR_SPLIT_PATH="$rest"
	if [[ "$rest" != */* ]]; then return 0; fi
	rest="${rest#*/}"
	if [[ "$rest" =~ $MAJOR_SEG_RE ]]; then rest="${rest#*/}"; fi
	if [[ -n "$rest" ]]; then
		TR_SPLIT_SUB="${rest%%/*}"
		if ! triage_sub_ok "$TR_SPLIT_LIB" "$TR_SPLIT_SUB"; then TR_SPLIT_SUB=''; fi
	fi
	return 0
}

# triage_fact PRE KIND PIN SITE: records, after triage_split, one use of the split
# path for its library. When `lib/sub` is itself an entry of the sweep set
# (go-finding/toolsdk, httputil/server_timing, httputil/endpoints, go-appkit/appshell),
# the entry is imported by its own path and the parent keeps its rule: a wildcard
# library is imported by any path under its name, any other library lists the
# sub-module and stays not imported by it. The pin belongs to the entry only.
triage_fact() {
	local pair="$TR_SPLIT_LIB/$TR_SPLIT_SUB" lib="$TR_SPLIT_LIB" sub="$TR_SPLIT_SUB"
	if [[ -z "$sub" || -z "${KNOWN_SEEN[$pair]:-}" ]]; then
		triage_import "$1" "$lib" "$sub" "$2" "$3" "$4"
		return 0
	fi
	TR_SPLIT_LIB="$pair" TR_SPLIT_SUB=''
	triage_import "$1" "$pair" '' "$2" "$3" "$4"
	TR_SPLIT_LIB="$lib" TR_SPLIT_SUB="$sub"
	triage_import "$1" "$lib" "$sub" "$2" '' "$4"
	return 0
}

# triage_is_own PRE LIB: exit 0 when the project is the library itself (a module
# path of the project equals the library path or lies under it). PRE is empty for
# triage_project, else the fleet project; TR_OWN_PRE holds every prefix of a module path.
triage_is_own() {
	local k
	k="${1:+$1|}$2"
	[[ -n "${TR_OWN_PRE[$k]:-}" ]]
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
# project. KIND is go (a Go import line), req (a direct require line) or ind (a
# require line marked indirect: no import, only a marker with its pin and its site,
# so the reason can name it). PIN is the required version, SITE the `file:line` of
# the project mode. An own repository is skipped. A sub-module path imports a
# wildcard library; of any other library it is a sub-module fact and the root stays
# not imported.
triage_import() {
	local pre="$1" lib="$2" sub="$3" kind="$4" pin="${5:-}" site="${6:-}"
	local key="${pre:+$pre|}$2" k n
	if [[ -z "${KNOWN_SEEN[$lib]:-}" ]]; then
		if [[ "$kind" == ind ]]; then return 0; fi
		if triage_is_own "$pre" "$lib"; then TR_OWN[$key]=1; fi
		if [[ -z "$pre" ]]; then
			if [[ -z "${T_SOURCE[$lib]:-}" ]]; then
				T_LIBS+=("$lib")
				T_SOURCE[$lib]=import
			fi
		else
			k="extra|$key"
			if [[ -z "${TR_OWN[$key]:-}" && -z "${TR_LIST_SEEN[$k]:-}" ]]; then
				TR_LIST_SEEN[$k]=1
				n=${TR_EXTRA[$pre]:-0}
				TR_EXTRA["$pre"]=$((n + 1))
			fi
		fi
	fi
	if [[ -n "${TR_OWN[$key]:-}" ]]; then return 0; fi
	if [[ "$kind" == ind ]]; then
		n=${TR_IND[$key]:-0}
		TR_IND["$key"]=$((n + 1))
		if [[ -n "$pin" ]]; then TR_PIN[$TR_SPLIT_PATH]="$pin"; fi
		if [[ -z "$pre" && -n "$site" ]]; then triage_list TR_IND_SITE "$key" "$site"; fi
		return 0
	fi
	if [[ -z "$sub" || -n "${WILDCARD_LIBS[$lib]:-}" ]]; then
		TR_IMP[$key]=1
		if [[ "$kind" == go ]]; then TR_N_GO[$key]=$((${TR_N_GO[$key]:-0} + 1)); fi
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

# triage_gomods ROOT FILE...: the go.mod files (the output of triage_gomod_lines)
# give their module path to TR_MOD_OF (keyed by directory), the own-repository
# prefixes, and one fact per first-party require line.
triage_gomods() {
	local root="$1" kind file ln path ver ind rest line
	local -a lines=()
	shift
	mapfile -t lines < <(triage_gomod_lines "$@")
	for line in "${lines[@]}"; do
		IFS=$'\t' read -r kind file path <<<"$line"
		if [[ "$kind" != mod ]]; then continue; fi
		triage_prefix "$file" "$root"
		if [[ "$TR_PRE" == skip ]]; then continue; fi
		TR_MOD_OF["${file%/*}"]="$path"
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
		TR_CONSUMER="${TR_MOD_OF[${file%/*}]:-}"
		kind=req
		if [[ "$ind" == i ]]; then kind=ind; fi
		if [[ -n "$TR_F_ROOT" ]]; then triage_fact "$TR_PRE" "$kind" '' ''; else triage_fact '' "$kind" "$ver" "${file#"$root"/}:$ln"; fi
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
		if [[ ! "$line" =~ $RG_LINE_RE ]]; then continue; fi
		file="${BASH_REMATCH[1]}" ln="${BASH_REMATCH[2]}" m="${BASH_REMATCH[3]//\"/}"
		TR_CONSUMER=''
		if [[ -n "$TR_F_ROOT" ]]; then
			triage_prefix "$file" "$root"
			if [[ "$TR_PRE" == skip ]]; then continue; fi
		else
			TR_PRE=''
			dir="${file%/*}"
			while [[ "$dir" == "$root"* && "$dir" != "$root" && -z "${TR_MOD_OF[$dir]:-}" ]]; do dir="${dir%/*}"; done
			TR_CONSUMER="${TR_MOD_OF[$dir]:-}"
		fi
		triage_split "$m"
		if [[ -n "$TR_F_ROOT" ]]; then triage_fact "$TR_PRE" go '' ''; else triage_fact '' go '' "${file#"$root"/}:$ln"; fi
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
		if [[ ! "$line" =~ $STACK_ROW_RE ]]; then continue; fi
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
	TR_HIT_FILES=0 TR_HIT_LINES=0
	while IFS= read -r line; do
		if [[ ! "$line" =~ $RG_COUNT_RE ]]; then continue; fi
		TR_HIT_FILES=$((TR_HIT_FILES + 1))
		TR_HIT_LINES=$((TR_HIT_LINES + BASH_REMATCH[2]))
	done < <(rg -c -e "$2" "$1" "${RG_GO[@]}" || true)
	return 0
}

# triage_how LIB: the detail of an imported library: Go imports of the root module
# print nothing; a direct require line without a Go import prints `go.mod require
# only`; sub-modules print `root and sub-modules: a, b` or `sub-modules: a, b`.
triage_how() {
	local lib="$1" what=''
	if ((${TR_N_GO[$lib]:-0} == 0)); then what='go.mod require only'; fi
	if [[ -n "${TR_SUB[$lib]:-}" ]]; then
		if [[ -n "$what" ]]; then what+='; '; fi
		if ((${TR_N_ROOT[$lib]:-0} > 0)); then what+="root and sub-modules: ${TR_SUB[$lib]}"; else what+="sub-modules: ${TR_SUB[$lib]}"; fi
	fi
	if [[ -n "$what" ]]; then printf ' (%s)' "$what"; fi
	return 0
}

# triage_covered PRE LIB: prints the imported libraries that the Covered by cell of
# LIB names, comma separated (PRE is empty for triage_project, else the fleet project).
triage_covered() {
	local k n hit=''
	local -a cov=()
	if [[ -z "${AW_COVER_NAMES[$2]:-}" ]]; then
		printf '%s' ''
		return 0
	fi
	IFS=, read -r -a cov <<<"${AW_COVER_NAMES[$2]}"
	for n in "${cov[@]}"; do
		k="${1:+$1|}$n"
		if [[ -n "${TR_IMP[$k]:-}" ]]; then hit="${hit:+$hit,}$n"; fi
	done
	printf '%s' "$hit"
	return 0
}

# triage_decide: the tier and the reason of every library of T_LIBS, and the summary
# line. Order: own repository (-); imported (A); declared in STACK.md (B, drift);
# covered by an imported library (C); signal fires at 2 or more files or 5 or more
# lines (B); a weaker hit is a weak signal (C, recorded); else C. A named entry
# (32 libraries, three sub-module entries) always gets A, B or C. Any other library
# that ends as C is outside the
# sweep set: tier `-`, `outside sweep set (index line only)`, no stub, one index
# line. TR_RANK is the print order: own repository, A, B, C, outside.
triage_decide() {
	local lib tier reason cover rank note
	T_COUNT_A=0 T_COUNT_B=0 T_COUNT_C=0 T_COUNT_OUTSIDE=0 T_DRIFT=0 T_WEAK=0
	TR_RANK=()
	for lib in "${T_LIBS[@]}"; do
		tier=C
		if [[ -n "${TR_OWN[$lib]:-}" ]]; then
			tier='-' reason='own repository'
		elif [[ -n "${TR_IMP[$lib]:-}" ]]; then
			tier=A
			reason="imported$(triage_how "$lib")"
		elif [[ -n "${T_DECLARED[$lib]:-}" ]]; then
			tier=B
			reason='declared in STACK.md, not imported (drift)'
			T_DRIFT=$((T_DRIFT + 1))
		else
			cover="$(triage_covered '' "$lib")"
			if [[ -n "$cover" ]]; then
				reason="covered by $cover"
			elif [[ -n "${AW_PATTERN[$lib]:-}" && "${AW_PATTERN[$lib]}" != none ]]; then
				triage_signal "$T_PROJECT" "${AW_PATTERN[$lib]}"
				if ((TR_HIT_FILES > 0)); then
					T_SIG_FILES[$lib]=$TR_HIT_FILES
					T_SIG_LINES[$lib]=$TR_HIT_LINES
				fi
				if ((TR_HIT_FILES >= 2 || TR_HIT_LINES >= 5)); then
					tier=B
					reason="signal fires: $TR_HIT_FILES files, $TR_HIT_LINES lines"
				elif ((TR_HIT_FILES > 0)); then
					reason="weak signal ($TR_HIT_FILES files, $TR_HIT_LINES lines)"
					T_WEAK=$((T_WEAK + 1))
				else
					reason='not imported, no signal, not declared'
				fi
			else
				reason='not imported, no signal, not declared'
			fi
		fi
		if [[ "$tier" == C && -z "${NAMED_SEEN[$lib]:-}" ]]; then
			tier='-'
			reason='outside sweep set (index line only)'
			T_COUNT_OUTSIDE=$((T_COUNT_OUTSIDE + 1))
		fi
		if [[ -z "${TR_IMP[$lib]:-}" && "$reason" != 'own repository' ]]; then
			if [[ -n "${TR_IND[$lib]:-}" ]]; then
				note="; indirect require only (${TR_IND_SITE[$lib]%%,*}"
				((${TR_IND[$lib]} > 1)) && note+=", +$((${TR_IND[$lib]} - 1))"
				reason+="$note)"
			fi
			if [[ -n "${TR_SUB[$lib]:-}" ]]; then reason+=", sub-modules imported: ${TR_SUB[$lib]}"; fi
		fi
		case "$tier" in
		A) T_COUNT_A=$((T_COUNT_A + 1)) ;;
		B) T_COUNT_B=$((T_COUNT_B + 1)) ;;
		C) T_COUNT_C=$((T_COUNT_C + 1)) ;;
		esac
		case "$tier:$reason" in
		'-:own repository') rank=0 ;;
		-:*) rank=4 ;;
		A:*) rank=1 ;;
		B:*) rank=2 ;;
		*) rank=3 ;;
		esac
		TR_RANK[$lib]=$rank
		T_TIER[$lib]="$tier"
		T_REASON[$lib]="$reason"
		if [[ -n "${TR_IMP[$lib]:-}" ]]; then T_IMPORTED[$lib]=true; else T_IMPORTED[$lib]=false; fi
	done
	T_SUMMARY="triage: A=$T_COUNT_A B=$T_COUNT_B C=$T_COUNT_C outside=$T_COUNT_OUTSIDE drift=$T_DRIFT weak=$T_WEAK"
	return 0
}

# semver_lag PINNED NEWEST: prints current, behind patch, behind minor, behind major,
# or ahead (the pin is newer than the newest tag); `-` when either is not a semver tag.
semver_lag() {
	local i d
	local -a pv=() nv=()
	if [[ ! "$1" =~ $SEMVER_HEAD_RE ]]; then
		printf '%s\n' -
		return 0
	fi
	pv=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")
	if [[ ! "$2" =~ $SEMVER_HEAD_RE ]]; then
		printf '%s\n' -
		return 0
	fi
	nv=("${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}")
	for i in 0 1 2; do
		d=$((10#${pv[$i]} - 10#${nv[$i]}))
		if ((d > 0)); then
			printf 'ahead\n'
			return 0
		fi
		if ((d < 0)); then
			printf 'behind %s\n' "${LAG_NAMES[$i]}"
			return 0
		fi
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
			if [[ "$tag" != *-* ]]; then
				first="$tag"
				break
			fi
		done <<<"$tags"
		TR_TAG_CACHE[$cache_key]="${first:-none}"
	fi
	printf '%s\n' "${TR_TAG_CACHE[$cache_key]}"
	return 0
}

# triage_pins: copies the fact lists into the T_* arrays and fills the pin, the
# target module, the newest tag and the lag of every library of T_LIBS that has a
# tier. The pin is the require version of the root module, else of the first
# sub-module. A library without a tier (outside the sweep set, the own repository)
# gets an index line without versions: `-` for all four.
triage_pins() {
	local lib pinned target tag first
	local -a pkgs=()
	for lib in "${T_LIBS[@]}"; do
		if [[ "${T_TIER[$lib]}" == - ]]; then
			T_TARGET[$lib]=root T_PINNED[$lib]=- T_TAG[$lib]=- T_LAG[$lib]=- T_PACKAGES[$lib]=${TR_PKG[$lib]:-} T_SITES[$lib]=${TR_SITE[$lib]:-} T_CONSUMERS[$lib]=${TR_CONS[$lib]:-} T_SUBMODULES[$lib]=${TR_SUB[$lib]:-}
			continue
		fi
		pinned="${TR_PIN[$lib]:-}" target=''
		if [[ -z "$pinned" && -n "${TR_PKG[$lib]:-}" ]]; then
			IFS=, read -r -a pkgs <<<"${TR_PKG[$lib]}"
			for first in "${pkgs[@]}"; do
				first="${first#github.com/larsartmann/}"
				if [[ "$first" =~ $MAJOR_RE ]]; then first="${BASH_REMATCH[1]}"; fi
				if [[ "$first" == "$lib" || -z "${TR_PIN[$first]:-}" ]]; then continue; fi
				pinned="${TR_PIN[$first]}"
				target="${first#"$lib"/}"
				break
			done
		fi
		tag="$(lib_newest_tag "$lib" "$target")"
		# shellcheck disable=SC2034  # read by the later sub-command files (stub, fresh)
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
	TR_F_ROOT=''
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
	if ((${#s[@]} == 0)); then printf '%s' -; elif ((${#s[@]} > 4)); then printf '%s, +%d' "${s[*]:0:4}" $((${#s[@]} - 4)); else printf '%s' "${s[*]}"; fi
}

# triage_signal_cell LIB: the signal counts as `files/lines`, or `-` without a run.
triage_signal_cell() {
	if [[ -z "${T_SIG_FILES[$1]:-}" ]]; then printf '%s' -; else printf '%s/%s' "${T_SIG_FILES[$1]}" "${T_SIG_LINES[$1]}"; fi
	return 0
}

# triage_print: the table in the order of TR_RANK (own repository, tiers A, B, C, then
# the libraries outside the sweep set; inside a group in the order of the sweep set) and the summary line.
triage_print() {
	local lib rank
	printf '| Library | Tier | Reason | Sites | Signal | Pinned | Newest tag | Lag |\n| --- | --- | --- | --- | --- | --- | --- | --- |\n'
	for rank in 0 1 2 3 4; do
		for lib in "${T_LIBS[@]}"; do
			if [[ "${TR_RANK[$lib]}" != "$rank" ]]; then continue; fi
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
# with three direct and three indirect requires, a nested module, an import with the
# owner spelled LarsArtmann, a signal that fires on an indirectly required library,
# a weak signal, a STACK.md with a drift and a report), cov (a library covered by an
# imported wildcard) and self (the go-retry repository itself); a fake meta on PATH;
# then the facts in-process and the sub-command through fixture_run.
self_test_triage() {
	local fx app cov own i
	mkdir -p "$HOME/.cache/libs-sweep"
	fx="$(mktemp -d "${HOME}/.cache/libs-sweep/triage-fixture.XXXXXX")"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
	FIXTURE_HOME="$fx/home"
	root_dir="$fx/home/projects"
	FLEET_DIR="$fx/fleet"
	app="$root_dir/app"
	cov="$root_dir/cov"
	own="$root_dir/self"
	mkdir -p "$fx/bin" "$app/sub" "$app/docs/review/libs" "$cov" "$own" "$root_dir/httputil/server_timing" "$root_dir/httputil/endpoints" "$fx/empty"
	PATH="$fx/bin:$PATH"
	# The inventory of the fixture, printed on one line to show that its format does
	# not matter: two names tagged lib, one tagged lib? and one tagged docs.
	printf '#!/usr/bin/env bash\ncat <<JSON\n{"docs": {"tags": ["docs"]}, "go-retry": {"tags": ["go", "lib"]}, "fixture-lib": {"tags": ["lib"], "domain": "x"}, "a-tool": {"tags": ["tool", "lib?"]}}\nJSON\n' >"$fx/bin/meta"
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
	github.com/larsartmann/go-sse v0.7.0 // indirect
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
	# The nested module requires and imports a sub-module of httputil (line 5) and imports go-output (line 4).
	printf 'module github.com/LarsArtmann/app/sub\n\ngo 1.22\n\nrequire github.com/larsartmann/httputil/server_timing v1.0.3\n' >"$app/sub/go.mod"
	printf 'package sub\n\nimport (\n\t"github.com/LarsArtmann/go-output"\n\t"github.com/larsartmann/httputil/server_timing"\n)\n' >"$app/sub/x.go"
	{
		printf '# STACK\n\n## Chosen foundation\n\n| Category | Choice (first-party = star) | Why |\n| --- | --- | --- |\n'
		printf '| Retries | \xe2\x98\x85 go-retry v0.9.0 | exponential backoff |\n'
		printf '| Status page | \xe2\x98\x85 go-health-dashboard v0.1.0 | one operator |\n\n## Decision log\n\n'
		printf -- '- journal was asked for and declined.\n- fixture-lib is a name in prose only.\n'
	} >"$app/STACK.md"
	printf -- '---\ncontract: libs-report/v1\nmodule: github.com/larsartmann/go-retry\n---\n' >"$app/docs/review/libs/go-retry.md"
	printf '# Old notes\n\nNo frontmatter here.\n' >"$app/docs/review/libs/old-notes.md"
	# cov imports a wildcard library through its versioned path and hand-writes the ETag concern it covers.
	# cov imports a wildcard library through its versioned path, two sub-module entries, and hand-writes the ETag concern it covers.
	printf 'module github.com/larsArtmann/cov\n\ngo 1.22\n\nrequire github.com/larsartmann/cqrs-htmx/v4 v4.19.1\n' >"$cov/go.mod"
	{
		printf 'package main\n\nimport (\n\t"github.com/larsartmann/cqrs-htmx/v4"\n\t"github.com/larsartmann/httputil/endpoints"\n\t"github.com/larsartmann/go-appkit/appshell"\n)\n\n'
		for i in 1 2 3 4 5 6; do printf '// If-None-Match check %d\n' "$i"; done
	} >"$cov/x.go"
	# self is the go-retry repository itself: its own signal must not count.
	printf 'module github.com/larsartmann/go-retry\n\ngo 1.22\n' >"$own/go.mod"
	{
		printf 'package retry\n\n'
		for i in 1 2 3 4 5 6; do printf '// backoff step %d\n' "$i"; done
	} >"$own/r.go"
	printf 'module github.com/larsartmann/httputil/server_timing\n\ngo 1.22\n' >"$root_dir/httputil/server_timing/go.mod"
	printf 'module github.com/larsartmann/httputil/endpoints\n\ngo 1.22\n' >"$root_dir/httputil/endpoints/go.mod"
	# Three checkouts as git repositories: tags for two, none for the third.
	for i in "$root_dir/go-retry" "$root_dir/httputil" "$root_dir/go-health"; do git init -q "$i"; done
	triage_fixture_tag "$root_dir/go-retry" v1.0.0
	triage_fixture_tag "$root_dir/go-retry" v0.9.0
	triage_fixture_tag "$root_dir/httputil" v1.9.1
	triage_fixture_tag "$root_dir/httputil" v1.9.0
	triage_fixture_tag "$root_dir/httputil" server_timing/v1.0.3
	triage_fixture_tag "$root_dir/httputil" server_timing/v1.0.0-rc.1

	load_adopt_when
	assert_eq 'load_adopt_when: the 32 rows in table order' 32 "${#AW_ORDER[@]}"
	assert_eq 'load_adopt_when: the pattern loses its backticks, an escaped pipe is a pipe' '(?i)backoff|maxretr(y|ies)|maxatttempts?' "${AW_PATTERN["go-retry"]}"
	assert_eq 'load_adopt_when: the last row is the sub-module entry' 'go-finding/toolsdk' "${AW_ORDER[31]}"
	triage_meta_libs
	assert_eq 'triage_meta_libs: exactly the names tagged lib' 11 "${META_LIBS["go-retry"]:-}${META_LIBS["fixture-lib"]:-}"
	assert_eq 'triage_meta_libs: lib? and docs are not lib' '' "${META_LIBS["a-tool"]:-}${META_LIBS[docs]:-}"
	triage_known
	assert_eq 'triage_known: the 35 named entries plus the meta names' '36 fixture-lib' "${#KNOWN_LIBS[@]} ${KNOWN_LIBS[35]}"
	triage_cover_names
	assert_eq 'triage_cover_names: the libraries a Covered by cell names' 'go-datastar,go-health-dashboard,go-aichat,go-appkit,cqrs-htmx' "${AW_COVER_NAMES["go-sse"]}"
	assert_eq 'triage_cover_names: a cell that starts with none names none' '' "${AW_COVER_NAMES["go-error-family"]:-}"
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
	assert_eq 'triage_project: the summary line counts the sub-module entries among the named' 'triage: A=6 B=2 C=28 outside=1 drift=1 weak=1' "$T_SUMMARY"
	assert_eq 'triage_project: an imported library is tier A with the reason imported' 'A imported' "${T_TIER["go-retry"]} ${T_REASON["go-retry"]}"
	assert_eq 'triage_project: the owner spelled LarsArtmann is the same module' true "${T_IMPORTED["go-retry"]}"
	assert_has 'triage_project: the site of the import line is file:line' "${T_SITES["go-retry"]}" 'main.go:4'
	assert_has 'triage_project: the require line is a site too' "${T_SITES["go-retry"]}" 'go.mod:6'
	assert_eq 'triage_project: the pin comes from the require line, the lag from the tag' 'v0.9.0 v1.0.0 behind major' "${T_PINNED["go-retry"]} ${T_TAG["go-retry"]} ${T_LAG["go-retry"]}"
	assert_has 'triage_project: the nested module is the consumer of its import' "${T_CONSUMERS["go-output"]}" 'github.com/LarsArtmann/app/sub'
	assert_has 'triage_project: the site inside the nested module' "${T_SITES["go-output"]}" 'sub/x.go:4'
	assert_eq 'triage_project: a Go import makes a library imported, whatever its require line says' 'A imported' "${T_TIER["go-output"]} ${T_REASON["go-output"]}"
	assert_eq 'triage_project: the root and the sub-module of httputil' 'server_timing github.com/larsartmann/httputil/server_timing' "${T_SUBMODULES[httputil]} ${T_PACKAGES[httputil]#*,}"
	assert_eq 'triage_project: the pin, the tag and the lag of the root module' 'v1.9.0 v1.9.1 behind patch' "${T_PINNED[httputil]} ${T_TAG[httputil]} ${T_LAG[httputil]}"
	assert_eq 'triage_project: a sub-module entry is imported by its own path, with its own pin and tag' 'A imported v1.0.3 v1.0.3 current' "${T_TIER["httputil/server_timing"]} ${T_REASON["httputil/server_timing"]} ${T_PINNED["httputil/server_timing"]} ${T_TAG["httputil/server_timing"]} ${T_LAG["httputil/server_timing"]}"
	assert_eq 'triage_project: a direct require line without an import is imported' 'A imported (go.mod require only)' "${T_TIER["go-health"]} ${T_REASON["go-health"]}"
	assert_eq 'triage_project: a checkout without a tag gives the lag unknown' 'none -' "${T_TAG["go-health"]} ${T_LAG["go-health"]}"
	assert_eq 'triage_project: an indirect require is no import, a firing signal gives tier B' 'B signal fires: 1 files, 6 lines; indirect require only (go.mod:11)' "${T_TIER["go-sse"]} ${T_REASON["go-sse"]}"
	assert_eq 'triage_project: an indirect require alone keeps the pin and nothing else' 'false C v0.6.0' "${T_IMPORTED["go-idempotency"]} ${T_TIER["go-idempotency"]} ${T_PINNED["go-idempotency"]}"
	assert_has 'triage_project: the reason of an indirect require only names it' "${T_REASON["go-idempotency"]}" '; indirect require only (go.mod:10)'
	assert_eq 'triage_project: an indirect require only has no site and no package' '' "${T_SITES["go-idempotency"]:-}${T_PACKAGES["go-idempotency"]:-}"
	assert_eq 'triage_project: a declared library without an import is tier B, a drift' 'B declared in STACK.md, not imported (drift)' "${T_TIER["go-health-dashboard"]} ${T_REASON["go-health-dashboard"]}"
	assert_eq 'triage_project: a weaker hit is a weak signal' 'C weak signal (1 files, 1 lines)' "${T_TIER["go-filewatcher"]} ${T_REASON["go-filewatcher"]}"
	assert_eq 'triage_project: a named library with nothing at all is tier C' 'C not imported, no signal, not declared' "${T_TIER["go-etag"]} ${T_REASON["go-etag"]}"
	assert_eq 'triage_project: a tagged library with nothing at all is outside the sweep set, no versions looked up' '- outside sweep set (index line only) - -' "${T_TIER["fixture-lib"]} ${T_REASON["fixture-lib"]} ${T_PINNED["fixture-lib"]} ${T_TAG["fixture-lib"]}"
	assert_eq 'triage_project: a first-party module that no list names is tier A when imported' 'A imported' "${T_TIER["go-widget"]} ${T_REASON["go-widget"]}"
	assert_eq 'triage_project: the three sources of the sweep set' 'prompt meta import' "${T_SOURCE["go-retry"]} ${T_SOURCE["fixture-lib"]} ${T_SOURCE["go-widget"]}"
	assert_eq 'triage_project: a meta library named in prose is not declared' '' "${T_DECLARED["fixture-lib"]:-}"
	assert_eq 'triage_project: no signal runs for an imported library' '' "${T_SIG_FILES["go-health"]:-}"

	triage_project "$cov"
	assert_eq 'triage_project: a library covered by an imported one is tier C' 'C covered by go-appkit,cqrs-htmx' "${T_TIER["go-etag"]} ${T_REASON["go-etag"]}"
	assert_eq 'triage_project: the versioned path imports the wildcard root module' 'A imported v4.19.1 github.com/larsartmann/cqrs-htmx/v4' "${T_TIER["cqrs-htmx"]} ${T_REASON["cqrs-htmx"]} ${T_PINNED["cqrs-htmx"]} ${T_PACKAGES["cqrs-htmx"]}"
	assert_eq 'triage_project: a wildcard sub-module entry is A and its parent keeps the wildcard rule' 'A imported A imported (sub-modules: appshell)' "${T_TIER["go-appkit/appshell"]} ${T_REASON["go-appkit/appshell"]} ${T_TIER["go-appkit"]} ${T_REASON["go-appkit"]}"
	assert_has 'triage_project: the site of a sub-module entry import' "${T_SITES["go-appkit/appshell"]}" 'x.go:6'
	assert_eq 'triage_project: an imported sub-module entry is A and does not make its parent A' 'A imported C covered by go-appkit,cqrs-htmx, sub-modules imported: endpoints' "${T_TIER["httputil/endpoints"]} ${T_REASON["httputil/endpoints"]} ${T_TIER[httputil]} ${T_REASON[httputil]}"
	assert_eq 'triage_project: an unimported sub-module entry is C, never outside' 'C not imported, no signal, not declared' "${T_TIER["httputil/server_timing"]} ${T_REASON["httputil/server_timing"]}"
	triage_project "$own"
	assert_eq 'triage_project: the project that is the library is skipped' '- own repository' "${T_TIER["go-retry"]} ${T_REASON["go-retry"]}"
	assert_eq 'triage_project: no signal runs for the own repository' '' "${T_SIG_FILES["go-retry"]:-}"

	triage_fleet >"$fx/fleet.txt"
	assert_has 'triage_fleet: the first row ranks imported plus fired' "$(cat "$fx/fleet.txt")" '| 1 | app | 6 | 2 | 1 | 1 | 1 | 2 (1 contract) |'
	assert_has 'triage_fleet: the second row counts an imported sub-module entry' "$(cat "$fx/fleet.txt")" '| 2 | cov | 4 | 0 | 0 | 0 | 0 | 0 (0 contract) |'
	assert_has 'triage_fleet: the own repository imports nothing' "$(cat "$fx/fleet.txt")" '| 3 | self | 0 | 0 | 0 | 0 | 0 | 0 (0 contract) |'
	assert_has 'triage_fleet: an indirect require is no import in the fleet either' "$(cat "$fx/fleet.txt")" 'fleet: 3 project(s), imported 10, declared 2, fired 1, weak 1, drift 1, reports 2 (1 contract),'
	assert_has 'triage_fleet: the dated file under the fleet directory' "$(cat "$FLEET_DIR/triage-$(date +%F).md")" '| 1 | app | 6 | 2 |'

	assert_exit 'triage: exit 0' 0 fixture_run triage "$app"
	assert_has 'triage: the row of an imported library' "$CAPTURED" '| go-retry | A | imported | go.mod:6,main.go:4 | - | v0.9.0 | v1.0.0 | behind major |'
	assert_has 'triage: the row of an indirect require with a firing signal' "$CAPTURED" '| go-sse | B | signal fires: 1 files, 6 lines; indirect require only (go.mod:11) | - | 1/6 | v0.7.0 | not checked out | - |'
	assert_has 'triage: the rows of the sub-module entries' "$CAPTURED" '| httputil/server_timing | A | imported | sub/go.mod:5,sub/x.go:5 | - | v1.0.3 | v1.0.3 | current |'
	assert_has 'triage: the row of a library outside the sweep set comes last, without versions' "$CAPTURED" '| fixture-lib | - | outside sweep set (index line only) | - | - | - | - | - |'
	assert_has 'triage: the summary line' "$CAPTURED" 'triage: A=6 B=2 C=28 outside=1 drift=1 weak=1'
	assert_exit 'triage on the second project: exit 0' 0 fixture_run triage "$cov"
	assert_has 'triage: the rows of a wildcard sub-module entry and its parent' "$CAPTURED" '| go-appkit/appshell | A | imported | x.go:6 | - | - | not checked out | - |'
	assert_has 'triage: an unimported sub-module entry is tier C' "$CAPTURED" '| httputil/server_timing | C | not imported, no signal, not declared |'
	assert_exit 'triage: a directory that does not exist exits 1' 1 fixture_run triage "$fx/missing"
	assert_has 'triage: the error names the directory, on stderr' "$CAPTURED_ERR" "$fx/missing: not a directory, nothing to triage"
	assert_exit 'triage: a directory without a Go module exits 0' 0 fixture_run triage "$fx/empty"
	assert_eq 'triage: the no-module line' "$fx/empty: no Go module, nothing to sweep" "$CAPTURED"
	assert_exit 'triage --json: exit 0' 0 fixture_run triage "$app" --json
	assert_has 'triage --json: the object starts with the project and the sweep set' "$CAPTURED" "{\"project\":\"$app\",\"libraries\":[{\"library\":\"go-error-family\",\"tier\":\"C\""
	assert_has 'triage --json: an indirect require is not imported, the reason names the signal' "$CAPTURED" '"library":"go-sse","tier":"B","reason":"signal fires: 1 files, 6 lines; indirect require only (go.mod:11)","imported":false'
	assert_has 'triage --json: a sub-module entry is an object of its own' "$CAPTURED" '"library":"httputil/server_timing","tier":"A","reason":"imported","imported":true'
	assert_has 'triage --json: a library outside the sweep set' "$CAPTURED" '"library":"fixture-lib","tier":"-","reason":"outside sweep set (index line only)"'
	assert_has 'triage --json: the sub-modules of a library' "$CAPTURED" '"sub_modules":["server_timing"]}'
	assert_eq 'triage --json: the object closes after the last library' '"sub_modules":[]}]}' "${CAPTURED: -19}"
	assert_exit 'triage --all: exit 0' 0 fixture_run triage --all
	assert_has 'triage --all: the fleet table on stdout' "$CAPTURED" '| 1 | app | 6 | 2 | 1 | 1 | 1 | 2 (1 contract) |'
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
