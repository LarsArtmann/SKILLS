# shellcheck shell=bash
# brief.sh: the `brief` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/stub.sh (stub_old_file finds the old report of a slug) and the facts
# layer of lib/triage.sh. A brief is what a writer sub-agent needs for one
# report: the tier, the template, the import sites or the signal sites of the
# project, the API of the imported packages, the open issues of the library and
# what the previous report left open. brief writes two kinds of file, both under
# ~/.cache and never inside a repository. A dossier per library and train: a
# train is the module of the checkout that owns the imported package path (the
# root module, or the directory of a nested go.mod such as event/v4 of
# go-cqrs-lite), so one train never pays for the other 90 modules. A brief per
# train under ~/.cache/libs-sweep/<project>/briefs/, followed by the dispatch
# line of the runbook. A library of tier C, of tier - or unknown is refused
# with a reason and exit 1. The script deletes nothing: a dossier of an old tag
# stays on disk for `fresh`.
declare -g -- project_dir libs root_dir # the option state of common.sh, named so shellcheck reads this file alone

# --refresh is an option of this sub-command only. parse_args in the entry point
# does not know it and would stop with `unknown option` before flag_ok runs, so
# the flag is taken out of the arguments here (this file is sourced ahead of the
# dispatch) and kept in `refresh`; flag_ok lists it for the day parse_args
# learns it. Then delete this block and add the variable to the declare line above.
refresh=0
if [[ "${1:-}" == brief ]]; then
	brief_args=()
	for brief_arg in "$@"; do
		if [[ "$brief_arg" == --refresh ]]; then refresh=1; else brief_args+=("$brief_arg"); fi
	done
	set -- "${brief_args[@]}"
	unset brief_args brief_arg
fi

readonly BRIEF_ROOT="${HOME}/.cache/libs-sweep" # the briefs go under <project>/briefs; the fixture HOME of the self-test redirects it
BRIEF_SKILL_DIR="$(cd "$LIB_DIR/../.." && pwd)"
readonly BRIEF_SKILL_DIR
readonly BRIEF_TEMPLATE_A="$BRIEF_SKILL_DIR/assets/libs-report-full.md" BRIEF_EXAMPLE_A="$BRIEF_SKILL_DIR/assets/examples/full-cmdguard-nextd.md"
readonly BRIEF_TEMPLATE_B="$BRIEF_SKILL_DIR/assets/libs-report-candidate.md" BRIEF_EXAMPLE_B="$BRIEF_SKILL_DIR/assets/examples/candidate-go-sse-nextd.md"
readonly BRIEF_CONTRACT="$BRIEF_SKILL_DIR/references/report-contract.md"
readonly BRIEF_MAX=450                 # the line cap of a brief
readonly BRIEF_GO_FLAGS=-mod=readonly  # go list and go doc never rewrite a go.mod or a go.sum of a checkout
BRIEF_RETRY_SECONDS="${BRIEF_RETRY_SECONDS:-2}" # the pause between two attempts of gh; the self-test exports 0
# The stderr of gh after a connection or DNS error: the only failure a second attempt cures.
readonly BRIEF_RETRY_RE='dial tcp|no such host|connection (refused|reset|aborted)|network is unreachable|i/o timeout|TLS handshake timeout|error connecting to|unexpected EOF|EOF'
# gh renders the issue lines itself: `- #<number> <title> [<labels>] (<date>)`.
readonly BRIEF_JQ='.[] | "- #" + (.number|tostring) + " " + .title + " [" + ([.labels[].name] | join(",")) + "] (" + .updatedAt[0:10] + ")"'
# The library being briefed: its checkout, its modules (the module path in lowercase to the directory of
# its go.mod, relative to the checkout, empty for the root), the packages of the train the project
# imports, the open issues per repository, the dossier of the last train and the slugs of this run.
declare -g -- BR_CHECKOUT='' BR_DOSSIER='' BR_TRAIN='' BR_TAG='' BR_HEAD='' BR_REUSED=0 BR_ISSUE_TEXT='' BR_REPO=''
declare -g -A BR_MOD_DIR=() BR_IMPORT=() BR_ISSUES=() BR_SLUGS=()
declare -g -a BR_SITES=() # one `file<TAB>line<TAB>path` per first-party Go import line of the project

# ---------- trains ----------

# brief_checkout LIBRARY: the directory of the library under root_dir, walked up
# to the directory that holds the .git of the checkout (go-finding/toolsdk lives
# in go-finding), or nothing without a checkout.
brief_checkout() {
	local name="$1"
	while [[ ! -e "$root_dir/$name/.git" && "$name" == */* ]]; do name="${name%/*}"; done
	if [[ -d "$root_dir/$name" ]]; then printf '%s\n' "$root_dir/$name"; fi
	return 0
}

# brief_modules CHECKOUT: BR_MOD_DIR maps the module path of every go.mod of the
# checkout to the directory of that go.mod, relative to the checkout (empty for
# the root). One rg pass finds them, one awk pass reads their module lines.
brief_modules() {
	local f m d
	local -a files=()
	BR_MOD_DIR=()
	mapfile -t files < <(rg --files --no-ignore --sort path -g go.mod -g '!**/vendor/**' -g '!**/node_modules/**' "$1" 2>/dev/null || true)
	((${#files[@]} > 0)) || return 0
	while IFS=$'\t' read -r f m; do
		d="${f%/*}"
		d="${d#"$1"}"
		BR_MOD_DIR["${m,,}"]="${d#/}"
	done < <(awk '/^[ \t]*module[ \t]+[^ \t]/ { m = $0; sub(/^[ \t]*module[ \t]+/, "", m); sub(/[ \t].*$/, "", m); print FILENAME "\t" m }' "${files[@]}")
	return 0
}

# brief_train_of PATH: the module directory of the train that owns a module or a
# package path, the module with the longest matching path; empty (the root
# train) when no go.mod of the checkout matches.
brief_train_of() {
	local p="${1,,}"
	while [[ -n "$p" ]]; do
		if [[ -n "${BR_MOD_DIR[$p]+x}" ]]; then printf '%s' "${BR_MOD_DIR[$p]}"; return 0; fi
		[[ "$p" == */* ]] || break
		p="${p%/*}"
	done
	return 0
}

# brief_train_name DIR: the name of the train of a module directory: empty for
# the root, else the directory without a trailing /v<n> (event/v4 is the event
# train) with every / turned into -.
brief_train_name() {
	local d="$1"
	if [[ "$d" =~ ^(.*)/v[0-9]+$ ]]; then d="${BASH_REMATCH[1]}"; fi
	printf '%s' "${d//\//-}"
}

# brief_train_module DIR LIBRARY: the module path as the go.mod of the train
# declares it; the default path of a library whose train has no go.mod.
brief_train_module() {
	local f="$BR_CHECKOUT/go.mod"
	if [[ -n "$1" ]]; then f="$BR_CHECKOUT/$1/go.mod"; fi
	if [[ ! -f "$f" ]]; then printf 'github.com/larsartmann/%s' "$2"; return 0; fi
	awk '/^[ \t]*module[ \t]/ { print $2; exit }' "$f"
}

# brief_entry_root LIBRARY: the train directory of the module a tier B library
# uses: the module github.com/larsartmann/<library> when the checkout has it
# (go-finding/toolsdk is the toolsdk train of go-finding), else the root module.
brief_entry_root() {
	local p="github.com/larsartmann/$1"
	if [[ -n "${BR_MOD_DIR[$p]+x}" ]]; then printf '%s' "${BR_MOD_DIR[$p]}"; fi
	return 0
}

# brief_train_packages LIBRARY DIR: the imported package paths of the triage
# (T_PACKAGES) that belong to the train in DIR, one per line.
brief_train_packages() {
	local p
	local -a all=()
	IFS=, read -r -a all <<<"${T_PACKAGES[$1]:-}"
	for p in "${all[@]}"; do
		if [[ "$(brief_train_of "$p")" == "$2" ]]; then printf '%s\n' "$p"; fi
	done
	return 0
}

# brief_exported PACKAGE MODULE: exit 0 when PACKAGE is an exported package of
# the module: under its path, and not internal, testdata, vendor, a command or
# a test binary.
brief_exported() {
	local p="${1,,}" m="${2,,}"
	if [[ "$p" != "$m" && "$p" != "$m/"* ]]; then return 1; fi
	case "$p" in
	*/internal/* | */testdata/* | */vendor/* | */cmd/* | *.test) return 1 ;;
	esac
	return 0
}

# ---------- text reductions ----------

# brief_symbols TEXT PACKAGE: one `<package>.<Name>` per exported top-level
# declaration of the go doc output TEXT: every line that starts with func, type,
# var or const and an uppercase name, plus every member line of a `const (`,
# `var (` or `type (` block (one tab, then the name); methods, struct fields and
# comment lines are indented further and never match.
brief_symbols() {
	awk -v pkg="$2" '
		function item(n) { sub(/[^A-Za-z0-9_].*$/, "", n); print pkg "." n }
		/^(const|var|type) \($/ { block = 1; next }
		block && /^\)/ { block = 0; next }
		block { if ($0 ~ /^\t[A-Z][A-Za-z0-9_]*([ \t=]|$)/) { n = $0; sub(/^\t/, "", n); item(n) } next }
		/^(func|type|var|const) [A-Z][A-Za-z0-9_]*([^A-Za-z0-9_]|$)/ { item($2) }
	' <<<"$1"
}

# brief_field FILE KEY: the value of a `key: value` line of a dossier, or nothing.
brief_field() {
	awk -v k="$2" 'index($0, k ": ") == 1 { print substr($0, length(k) + 3); exit }' "$1" 2>/dev/null
}

# brief_section FILE HEADING [MAX]: the lines under the `## HEADING` of a
# dossier up to the next heading, blank lines left out, at most MAX (every line
# without MAX).
brief_section() {
	awk -v h="## $2" -v max="${3:-0}" '
		$0 == h { on = 1; next }
		on && /^#/ { exit }
		on && !/^[ \t]*$/ { if (max == 0 || n < max) { print; n++ } }
	' "$1"
}

# brief_doc_block DOSSIER PACKAGE MAX: the `### package` block of PACKAGE as the
# brief copies it: the go doc output cut after MAX lines (every line with 0),
# the fence closed and a last line that says where the rest is.
brief_doc_block() {
	awk -v pkg="$2" -v max="$3" -v file="$1" '
		$0 == "### package " pkg { on = 1; print; next }
		on && /^#/ { exit }
		on && /^```text$/ { fence = 1; print; next }
		on && fence && /^```$/ { fence = 0; print; next }
		on && fence { total++; if (max == 0 || total <= max) { print; next } cut = 1; next }
		on { print }
		END { if (cut) print "(" max " of " total " lines; the whole output is in the dossier: " file ")" }
	' "$1"
}

# brief_pkg_symbols DOSSIER NAME MAX: the `- <name>.<Symbol>` items of the
# dossier, at most MAX, then a line with the number left out.
brief_pkg_symbols() {
	awk -v p="- $2." -v max="$3" '
		/^## Exported symbols[ \t]*$/ { on = 1; next }
		on && /^#/ { exit }
		on && index($0, p) == 1 { if (n < max) { print; n++ } else cut++ }
		END { if (cut) print "(" cut " more items are in the dossier)" }
	' "$1"
}

# brief_main_name DOSSIER MODULE: the package name of the main package as the
# Packages section of the dossier names it, or nothing.
brief_main_name() {
	awk -v m="- $2 (package " 'index($0, m) == 1 { s = $0; sub(m, "", s); sub(/,.*/, "", s); print s; exit }' "$1"
}

# brief_changelog FILE MAX: the [Unreleased] section and the first three release
# sections of a keep-a-changelog file, blank lines left out, at most MAX lines.
brief_changelog() {
	awk -v max="$2" '
		/^## / { if (tolower($0) ~ /unreleased/) on = 1; else { rel++; on = (rel <= 3) }; next }
		on && !/^[ \t]*$/ && n < max { print; n++ }
	' "$1"
}

# brief_todo FILE MAX: the open headings and table rows of a TODO list: the
# lines that start with # or | and carry no strike-through; a separator row of a
# table is no row. At most MAX lines.
brief_todo() {
	awk -v max="$2" '
		/^(#|\|)/ {
			if ($0 ~ /~~/) next
			if ($0 ~ /^[ \t]*\|[ \t|:-]*\|[ \t]*$/) next
			if (n < max) { print; n++ }
		}
	' "$1"
}

# brief_file_readme FILE MAX: the headings of a README with their line numbers.
brief_file_readme() {
	rg -n '^#{1,3} ' "$1" | head -n "$2"
}

# brief_dossier_file TRAINDIR NAME MAX FILTER: the body of a section about a
# text file of the train directory, else of the checkout root: the file with
# its path, then its filtered lines in a fenced block, or `absent`.
brief_dossier_file() {
	local where="$1" label=''
	[[ -f "$where/$2" ]] || where="$BR_CHECKOUT"
	if [[ ! -f "$where/$2" ]]; then printf 'absent\n'; return 0; fi
	label="${where#"$BR_CHECKOUT"}"
	label="${label#/}"
	printf '%s%s, at most %s lines:\n\n```text\n' "${label:+$label/}" "$2" "$3"
	"$4" "$where/$2" "$3" || true
	printf '```\n'
	return 0
}

# brief_owner_repo URL: `owner<TAB>repo` of a git remote URL (scp, https or ssh
# form, with or without .git), or nothing without one.
brief_owner_repo() {
	local u="${1%.git}"
	local -a parts=()
	[[ -n "$1" ]] || return 0
	u="${u#*://}"
	u="${u#*@}"
	u="${u%/}"
	u="${u//:/\/}"
	IFS=/ read -r -a parts <<<"$u"
	if ((${#parts[@]} < 3)); then return 0; fi
	printf '%s\t%s\n' "${parts[-2]}" "${parts[-1]}"
}

# brief_gh_list OWNER/REPO: the open issues of the repository, one line each
# (`- #<number> <title> [<labels>] (<date>)`), `none`, or `not checked (gh
# unavailable)`. Up to three attempts, BRIEF_RETRY_SECONDS apart, and only
# after a connection or DNS error.
brief_gh_list() {
	local attempt=0 rc=0 text
	if ! command -v gh >/dev/null 2>&1; then printf 'not checked (gh unavailable)\n'; return 0; fi
	while :; do
		attempt=$((attempt + 1))
		text="$(gh issue list -R "$1" --state open --limit 100 --json number,title,labels,updatedAt --jq "$BRIEF_JQ" 2>&1)" || rc=$?
		if [[ "$rc" -eq 0 ]]; then
			text="$(printf '%s\n' "$text" | rg -e '^- #' || true)"
			if [[ -n "$text" ]]; then printf '%s\n' "$text"; else printf 'none\n'; fi
			return 0
		fi
		if [[ "$attempt" -lt 3 && "$text" =~ $BRIEF_RETRY_RE ]]; then sleep "$BRIEF_RETRY_SECONDS"; continue; fi
		printf 'not checked (gh unavailable)\n'
		return 0
	done
}

# ---------- the dossier ----------

# brief_dossier_text LIB DIR TRAIN TAG HEAD: the dossier of one train, its
# sections in the order of the header comment. BR_CHECKOUT is the checkout,
# BR_IMPORT the packages the project imports, BR_ISSUE_TEXT the open issues.
# A sentinel after every go doc output keeps its trailing newlines, so the hash
# of a package is the hash of the bytes go doc wrote.
brief_dossier_text() {
	local lib="$1" dir="$2" train="$3" tag="$4" head="$5" td="$BR_CHECKOUT" mod=absent go='-' pkg rel doc name rc i any=0 total=0
	local -a pkgs=() keep=() rels=() docs=() errs=() names=() counts=() hashes=() lines=() items=() syms=()
	[[ -n "$dir" ]] && td="$BR_CHECKOUT/$dir"
	if [[ -f "$td/go.mod" ]]; then
		mod="$(awk '/^[ \t]*module[ \t]/ { print $2; exit }' "$td/go.mod")"
		go="$(awk '/^go[ \t]/ { print $2; exit }' "$td/go.mod")"
		mapfile -t pkgs < <( (cd "$td" && GOFLAGS="${GOFLAGS:+$GOFLAGS }$BRIEF_GO_FLAGS" go list ./... 2>/dev/null) || true)
	fi
	for pkg in "${pkgs[@]}"; do
		brief_exported "$pkg" "$mod" || continue
		rel=".${pkg#"$mod"}"
		doc="$( (cd "$td" && GOFLAGS="${GOFLAGS:+$GOFLAGS }$BRIEF_GO_FLAGS" go doc -all "$rel" 2>&1; printf '\001%s' "$?") )"
		rc="${doc##*$'\001'}"
		doc="${doc%$'\001'*}"
		keep+=("$pkg") rels+=("$rel") docs+=('') errs+=('') names+=('') counts+=(0) hashes+=('') lines+=(0) items+=('')
		if [[ "$rc" != 0 ]]; then
			errs[-1]="${doc%%$'\n'*}"
			[[ -n "${errs[-1]}" ]] || errs[-1]="exit status $rc"
			continue
		fi
		name="${pkg##*/}"
		if [[ "${doc%%$'\n'*}" =~ ^package[[:space:]]+([A-Za-z_][A-Za-z0-9_]*) ]]; then name="${BASH_REMATCH[1]}"; fi
		mapfile -t syms < <(brief_symbols "$doc" "$name")
		docs[-1]="$doc" names[-1]="$name" counts[-1]=${#syms[@]} hashes[-1]="$(printf '%s' "$doc" | sha256sum | cut -d ' ' -f1)" lines[-1]="$(printf '%s' "$doc" | wc -l)"
		((${#syms[@]} > 0)) && items[-1]="$(printf '%s\n' "${syms[@]}")"
		total=$((total + ${#syms[@]}))
	done
	printf 'Dossier: facts only, generated by libs.sh brief; never edited by hand.\n\n'
	printf 'library: %s\ntrain: %s\ntag: %s\nhead: %s\ngenerated: %s\n\n' "$lib" "$train" "$tag" "$head" "$(date +%F)"
	printf '## Module\n\nmodule: %s\ngo: %s\n\n' "$mod" "$go"
	printf '## Packages\n\n'
	if [[ "$mod" == absent ]]; then printf 'none (no go.mod in %s)\n' "$td"; elif ((${#keep[@]} == 0)); then printf 'none (go list ./... named no exported package in %s)\n' "$td"; fi
	for i in "${!keep[@]}"; do
		if [[ -n "${errs[i]}" ]]; then
			printf -- '- %s: go doc failed (%s)\n' "${keep[i]}" "${errs[i]}"
			continue
		fi
		printf -- '- %s (package %s, %d symbols' "${keep[i]}" "${names[i]}" "${counts[i]}"
		if [[ -n "${BR_IMPORT["${keep[i],,}"]+x}" ]]; then printf ', imported'; fi
		printf ')\n'
	done
	printf '\n## Exported symbols\n\n'
	for i in "${!keep[@]}"; do
		if [[ -n "${errs[i]}" ]]; then
			printf -- '- ERROR: %s: %s\n' "${keep[i]}" "${errs[i]}"
		elif [[ -n "${items[i]}" ]]; then
			printf '%s\n' "${items[i]}"
		fi
	done
	printf 'count: %d\n' "$total"
	printf '\n## API\n\n'
	for i in "${!keep[@]}"; do
		if [[ -z "${errs[i]}" && -n "${BR_IMPORT["${keep[i],,}"]+x}" ]]; then
			any=1
			printf '### package %s\n\ngo doc -all %s: %s lines, sha256 %s\n\n```text\n%s```\n\n' "${keep[i]}" "${rels[i]}" "${lines[i]}" "${hashes[i]}" "${docs[i]}"
		fi
	done
	if [[ "$any" -eq 0 ]]; then printf 'The project imports no package of this train: the surface is the symbol list above.\n\n'; fi
	printf '## README\n\n'
	brief_dossier_file "$td" README.md 40 brief_file_readme
	printf '\n## CHANGELOG\n\n'
	brief_dossier_file "$td" CHANGELOG.md 60 brief_changelog
	printf '\n## TODO\n\n'
	brief_dossier_file "$td" TODO_LIST.md 30 brief_todo
	printf '\n## Open issues\n\n%s\n\n' "${BR_ISSUE_TEXT:-not checked (gh unavailable)}"
	printf '## Tags\n\n'
	if [[ "$tag" == none ]]; then
		printf 'untagged\n'
		return 0
	fi
	printf -- '- newest tag: %s (%s)\n' "$tag" "$(git -C "$BR_CHECKOUT" log -1 --format=%cs "$tag" 2>/dev/null || printf unknown)"
	if [[ "$(git -C "$BR_CHECKOUT" rev-parse --verify -q "$tag^{commit}" 2>/dev/null)" != "$(git -C "$BR_CHECKOUT" rev-parse HEAD 2>/dev/null)" ]]; then
		# A sub-module train counts the commits since its tag that touch its directory: the other
		# modules of the repository move HEAD without moving this train.
		printf -- '- unreleased: %s commit(s) since %s\n' "$(git -C "$BR_CHECKOUT" rev-list --count "$tag..HEAD" ${dir:+"$dir"} 2>/dev/null || printf unknown)" "$tag"
	fi
	return 0
}

# brief_dossier LIB DIR: BR_DOSSIER is the dossier of the train of LIB in DIR,
# BR_TRAIN, BR_TAG and BR_HEAD its facts. A dossier whose `head:` equals the
# HEAD of the checkout is reused as is (BR_REUSED is 1); else it is generated,
# always with --refresh. Every dossier also lives under the contract name
# <tag>.md, the file `check` and `stub` read; a tag that two trains share
# stays with the root train, else with the train that took it first.
brief_dossier() {
	local lib="$1" dir="$2" sub="$dir" copy text owner='' repo='' other
	BR_TRAIN="$(brief_train_name "$dir")"
	BR_TRAIN="${BR_TRAIN:-root}"
	if [[ "$sub" =~ ^(.*)/v[0-9]+$ ]]; then sub="${BASH_REMATCH[1]}"; fi
	BR_TAG="$(lib_newest_tag "$lib" "$sub")"
	BR_HEAD="$(git -C "$BR_CHECKOUT" rev-parse --short HEAD 2>/dev/null || printf none)"
	BR_DOSSIER="$DOSSIER_ROOT/$lib/$BR_TRAIN--$BR_TAG.md"
	BR_REUSED=0
	if [[ "$refresh" -eq 0 && -f "$BR_DOSSIER" && "$(brief_field "$BR_DOSSIER" head)" == "$BR_HEAD" ]]; then
		BR_REUSED=1
	else
		BR_ISSUE_TEXT='not checked (no origin remote)'
		BR_REPO="$(git -C "$BR_CHECKOUT" remote get-url origin 2>/dev/null || true)"
		if [[ -n "$BR_REPO" ]] && IFS=$'\t' read -r owner repo <<<"$(brief_owner_repo "$BR_REPO")" && [[ -n "$owner" ]]; then
			BR_REPO="$owner/$repo"
			if [[ -z "${BR_ISSUES[$BR_REPO]+x}" ]]; then BR_ISSUES["$BR_REPO"]="$(brief_gh_list "$BR_REPO")"; fi
			BR_ISSUE_TEXT="${BR_ISSUES[$BR_REPO]}"
		else
			BR_REPO=''
		fi
		text="$(brief_dossier_text "$lib" "$dir" "$BR_TRAIN" "$BR_TAG" "$BR_HEAD")"
		mkdir -p "${BR_DOSSIER%/*}"
		printf '%s\n' "$text" >"$BR_DOSSIER"
	fi
	copy="$DOSSIER_ROOT/$lib/$BR_TAG.md"
	other="$(brief_field "$copy" train)"
	if [[ "$BR_TRAIN" == root || ! -f "$copy" || "$other" == "$BR_TRAIN" ]]; then
		if ! cmp -s "$BR_DOSSIER" "$copy"; then cat "$BR_DOSSIER" >"$copy" || warn "dossier: cannot write $copy"; fi
	else
		warn "dossier: $copy is the dossier of the $other train; the $BR_TRAIN train keeps $BR_DOSSIER only"
	fi
	return 0
}

# ---------- the brief ----------

# brief_scan_sites: BR_SITES holds one `file<TAB>line<TAB>path` per first-party
# Go import line of the project (the pass and the expression of the triage), so
# a brief can name the sites of one train.
brief_scan_sites() {
	local l f n m
	BR_SITES=()
	while IFS= read -r l; do
		if [[ ! "$l" =~ $RG_LINE_RE ]]; then continue; fi
		f="${BASH_REMATCH[1]}" n="${BASH_REMATCH[2]}" m="${BASH_REMATCH[3]//\"/}"
		BR_SITES+=("${f#"$T_PROJECT"/}"$'\t'"$n"$'\t'"${m,,}")
	done < <(rg -n -i -o -e "$OWNER_RE" "$T_PROJECT" "${RG_GO[@]}" || true)
	return 0
}

# brief_train_sites LIB DIR PACKAGES...: the import sites of the train as
# `file:line<TAB>what`: every Go import line of its packages and every require
# line of its module, in file order.
brief_train_sites() {
	local lib="$1" dir="$2" s p f n m site
	local -A want=()
	local -a reqs=()
	shift 2
	for p in "$@"; do want["$p"]=1; done
	{
		for s in "${BR_SITES[@]}"; do
			IFS=$'\t' read -r f n m <<<"$s"
			if [[ -n "${want[$m]:-}" ]]; then printf '%s:%s\t%s\n' "$f" "$n" "$m"; fi
		done
		IFS=, read -r -a reqs <<<"${T_SITES[$lib]:-}"
		for site in "${reqs[@]}"; do
			case "$site" in
			go.mod:* | */go.mod:*) ;;
			*) continue ;;
			esac
			f="${site%:*}" n="${site##*:}"
			m="$(sed -n "${n}p" "$T_PROJECT/$f" 2>/dev/null | awk '{ print tolower($1) }')"
			if [[ -n "$m" && "$(brief_train_of "$m")" == "$dir" ]]; then printf '%s:%s\trequires %s\n' "$f" "$n" "$m"; fi
		done
	} | sort
	return 0
}

# brief_section_imports LIB TIER DIR: what the triage saw: for tier A the
# packages of the train, the consumer modules, the pin and the import sites;
# for tier B the reason, the cells of the adopt-when row and the signal sites.
brief_section_imports() {
	local lib="$1" tier="$2" dir="$3" p pat l s what dirs=$'\n' n left
	local -a pkgs=() sites=() hits=() rows=() all=() others=()
	mapfile -t pkgs < <(brief_train_packages "$lib" "$dir")
	if [[ "$tier" == B ]]; then
		printf '## What the project imports\n\nThe project does not import %s: %s.\n\n' "$lib" "${T_REASON[$lib]}"
		pat="${AW_PATTERN[$lib]:-}"
		printf -- '- concern: %s\n' "${AW_CONCERN[$lib]:-}"
		if [[ -z "$pat" || "$pat" == none ]]; then
			printf -- '- signal: no pattern in the adopt-when table\n'
		else
			printf -- '- signal pattern: `%s`; the triage counted %s file(s), %s line(s)\n' "$pat" "${T_SIG_FILES[$lib]:-0}" "${T_SIG_LINES[$lib]:-0}"
			mapfile -t hits < <(rg -c --sort path -e "$pat" "$T_PROJECT" "${RG_GO[@]}" || true)
			printf -- '- signal sites (file: matching lines of the non-test Go files outside vendor):\n\n```text\n'
			for l in "${hits[@]:0:40}"; do printf '%s\n' "${l#"$T_PROJECT/"}"; done
			printf '```\n'
		fi
		if [[ -n "${T_DECLARED[$lib]:-}" ]]; then
			mapfile -t rows < <(rg -n -F -e "$lib" "$T_PROJECT/STACK.md" | head -n 12 || true)
			printf -- '- STACK.md names the library:\n\n```text\n'
			for l in "${rows[@]}"; do printf 'STACK.md:%s\n' "$l"; done
			printf '```\n'
		fi
		printf -- '- adopt when: %s\n- never when: %s\n- covered by: %s\n' "${AW_ADOPT[$lib]:-}" "${AW_NEVER[$lib]:-}" "${AW_COVERED[$lib]:-}"
		return 0
	fi
	mapfile -t sites < <(brief_train_sites "$lib" "$dir" "${pkgs[@]}")
	printf '## What the project imports\n\n'
	printf -- '- packages of this train that the project imports (%d):' "${#pkgs[@]}"
	for p in "${pkgs[@]}"; do printf ' `%s`' "$p"; done
	printf '\n'
	printf -- '- consumer modules (the modules key of the header): %s\n' "${T_CONSUMERS[$lib]:-none}"
	printf -- '- pinned %s; newest tag of the library %s; lag %s\n' "${T_PINNED[$lib]}" "${T_TAG[$lib]}" "${T_LAG[$lib]}"
	printf -- '- import sites (%d; file:line, then the package or the require line):\n\n```text\n' "${#sites[@]}"
	for s in "${sites[@]:0:60}"; do
		IFS=$'\t' read -r s what <<<"$s"
		printf '%-24s %s\n' "$s" "$what"
	done
	printf '```\n'
	if ((${#sites[@]} > 60)); then printf -- '- %d more sites: libs.sh triage %s\n' "$((${#sites[@]} - 60))" "$project_dir"; fi
	IFS=, read -r -a all <<<"${T_PACKAGES[$lib]:-}"
	for p in "${all[@]}"; do dirs+="$(brief_train_of "$p")"$'\n'; done
	for p in "${!BR_MOD_DIR[@]}"; do
		n="$(brief_train_of "$p")"
		if [[ "$n" != "$dir" ]] && ! has_line "$dirs" "$n"; then others+=("$p"); fi
	done
	if ((${#others[@]} > 0)); then
		mapfile -t others < <(printf '%s\n' "${others[@]}" | sort)
		left=$((${#others[@]} - 30))
		((left < 0)) && left=0
		printf -- '- modules of the library the project leaves out (%d):' "${#others[@]}"
		for p in "${others[@]:0:30}"; do printf ' %s' "$p"; done
		((left == 0)) || printf ' and %d more' "$left"
		printf '\n'
	fi
	return 0
}

# brief_section_api LIB TIER DIR MODULE BUDGET: the API section of the brief
# within BUDGET lines: for tier A the `### package` blocks of the imported
# packages, each with its fair share of the budget and a pointer to the dossier
# for the rest; else the symbol list of the main package.
brief_section_api() {
	local lib="$1" tier="$2" dir="$3" mod="$4" budget="$5" p name share r block n left
	local -a pkgs=() rows=()
	printf '## API of the imported packages\n\n'
	if [[ "$tier" == A ]]; then mapfile -t pkgs < <(brief_train_packages "$lib" "$dir"); fi
	if ((${#pkgs[@]} > 0)); then
		left=$((budget - 2))
		r=${#pkgs[@]}
		for p in "${pkgs[@]}"; do
			share=$(((left - 8) / r))
			((share >= 5)) || share=5
			block="$(brief_doc_block "$BR_DOSSIER" "$p" "$share")"
			printf '%s\n\n' "$block"
			left=$((left - $(brief_nlines "$block") - 1))
			r=$((r - 1))
		done
		return 0
	fi
	name="$(brief_main_name "$BR_DOSSIER" "$mod")"
	if [[ -z "$name" ]]; then
		printf 'The project imports no package of this train and its module `%s` has no exported package; see the dossier.\n' "$mod"
		return 0
	fi
	mapfile -t rows < <(brief_pkg_symbols "$BR_DOSSIER" "$name" $((budget - 4)))
	printf 'The project imports no package of this train; these are the exported top-level declarations of its main package `%s`:\n\n```text\n' "$mod"
	if ((${#rows[@]} > 0)); then printf '%s\n' "${rows[@]}"; fi
	printf '```\n'
	return 0
}

# brief_section_issues: the issue lines of the dossier, or its single answer.
brief_section_issues() {
	local -a rows=()
	mapfile -t rows < <(brief_section "$BR_DOSSIER" 'Open issues' 30)
	printf '## Open issues to cite\n\n'
	if [[ ${#rows[@]} -eq 0 ]]; then printf 'none\n'; return 0; fi
	case "${rows[0]}" in
	not\ checked* | none) printf '%s\n' "${rows[0]}" ;;
	*)
		printf 'The open issues of %s when the dossier was written; cite one as `%s#<number>`:\n\n```text\n' "$BR_REPO" "$BR_REPO"
		printf '%s\n' "${rows[@]}"
		printf '```\n'
		;;
	esac
	return 0
}

# brief_old_open FILE MAX: the lines under the headings Gaps, Ranked
# opportunities and Library improvements of an old report, at most MAX; without
# such a heading the 30 lines after the first heading of the legacy file that
# names a gap or an opportunity; nothing when the file says neither.
brief_old_open() {
	local text
	text="$(awk -v max="$2" '
		/^## / { on = (tolower($0) ~ /^## (gaps|ranked opportunities|library improvements)/); if (on) found = 1; next }
		on && /^[ \t]*$/ { next }
		on && /^[ \t]*<!--/ { next }
		on && total < max { print; total++; next }
		on && total == max { print "(cut at " max " lines; the file has more)"; total++ }
		END { exit found ? 0 : 1 }
	' "$1" 2>/dev/null)" || text=''
	if [[ -n "$text" ]]; then printf '%s' "$text"; return 0; fi
	awk '
		!on && /^#/ { on = (tolower($0) ~ /gap|opportunit/); next }
		on && /^#/ { exit }
		on && /^[ \t]*$/ { next }
		on && /^[ \t]*<!--/ { next }
		on && n < 30 { print; n++ }
	' "$1" 2>/dev/null
	return 0
}

# brief_section_previous SLUG: what the old report of the slug (or of an alias
# file name) left open, or none.
brief_section_previous() {
	local old text
	old="$(stub_old_file "$project_dir" "$1")"
	printf '## What the previous report left open\n\n'
	if [[ -z "$old" ]]; then
		printf 'none: no report for %s exists under docs/review/libs\n' "$1"
		return 0
	fi
	text="$(brief_old_open "$project_dir/$old" 50)"
	if [[ -z "$text" ]]; then
		printf 'none: `%s` has no section Gaps, Ranked opportunities or Library improvements, and no heading that names a gap or an opportunity\n' "$old"
		return 0
	fi
	printf 'From `%s`:\n\n```text\n%s\n```\n' "$old" "$text"
	return 0
}

# brief_section_rules: the five rules every writer prompt carries.
brief_section_rules() {
	printf '%s\n' '## Rules' '' \
		'- Every claim carries a `file:line`, a command or a number.' \
		'- The report starts with the `---` line of its header; replace every placeholder and delete every template comment.' \
		'- Gate order: finish the body, run `bash scripts/libs.sh fresh --stamp`, then `bash scripts/libs.sh check`; fix what each names and run both again.' \
		'- No commit: never `git commit`, `git add`, `git push`, `git reset` or `git checkout`; never `rm`, use `trash`.' \
		'- A file of another repository is cited as `<repo>/<path>:line`, never as a bare file name.'
	return 0
}

# brief_nlines TEXT: the number of lines of TEXT (0 for nothing).
brief_nlines() {
	if [[ -z "$1" ]]; then printf '0\n'; else awk 'END { print NR }' <<<"$1"; fi
}

# brief_render LIB TIER SLUG DIR MODULE: the brief of one train, at most
# BRIEF_MAX lines: the API block yields when the fixed parts leave little room.
brief_render() {
	local lib="$1" tier="$2" slug="$3" dir="$4" mod="$5" template example head imports api issues previous rules text n budget
	if [[ "$tier" == A ]]; then template="$BRIEF_TEMPLATE_A" example="$BRIEF_EXAMPLE_A"; else template="$BRIEF_TEMPLATE_B" example="$BRIEF_EXAMPLE_B"; fi
	head="Brief for $slug: a tier $tier report of ${T_PROJECT##*/}, written by libs.sh brief on $(date +%F). Everything below is fact (the triage, the checkouts, the dossier); the report adds the judgment and the verdict."
	head+=$'\n\n- tier: '"$tier"
	head+=$'\n- template: '"$template"
	head+=$'\n- example: '"$example"
	head+=$'\n- contract: '"$BRIEF_CONTRACT"
	head+=$'\n- report: '"$project_dir/docs/review/libs/$slug.md"
	head+=$'\n- dossier: '"$BR_DOSSIER"
	head+=$'\n- library: '"$lib"$', train '"$BR_TRAIN"$', module '"$mod"$', tag '"$BR_TAG"
	head+=$'\n- project: '"$project_dir"
	imports="$(brief_section_imports "$lib" "$tier" "$dir")"
	issues="$(brief_section_issues)"
	previous="$(brief_section_previous "$slug")"
	rules="$(brief_section_rules)"
	n=$(( $(brief_nlines "$head") + $(brief_nlines "$imports") + $(brief_nlines "$issues") + $(brief_nlines "$previous") + $(brief_nlines "$rules") + 9 ))
	budget=$((BRIEF_MAX - n))
	((budget >= 20)) || budget=20
	api="$(brief_section_api "$lib" "$tier" "$dir" "$mod" "$budget")"
	text="$head"$'\n\n'"$imports"$'\n\n'"$api"$'\n\n'"$issues"$'\n\n'"$previous"$'\n\n'"$rules"
	n="$(brief_nlines "$text")"
	if ((n > BRIEF_MAX)); then
		text="$(printf '%s\n' "$text" | head -n $((BRIEF_MAX - 1)))"$'\n'"(cut at $BRIEF_MAX lines by libs.sh brief; the dossier and the triage have the rest)"
	fi
	printf '%s\n' "$text"
}

# ---------- the sub-command ----------

# brief_refuse LIBRARY: one line that says why LIBRARY gets no brief.
brief_refuse() {
	local lib="$1"
	case "${T_TIER[$lib]:-}" in
	C) printf '%s: %s (tier C: a stub from libs.sh stub, not a brief)\n' "$lib" "${T_REASON[$lib]}" ;;
	-)
		if [[ "${T_REASON[$lib]}" == 'own repository' ]]; then
			printf '%s: this project is the repository of the library (tier -), no brief\n' "$lib"
		else
			printf '%s: outside the sweep set (tier -: an index line only), no brief\n' "$lib"
		fi
		;;
	*) printf '%s: not a library of the triage of this project, no brief; the candidates are in: libs.sh triage %s\n' "$lib" "$project_dir" ;;
	esac
}

# brief_brief LIB TIER DIR NAME: the dossier and the brief of one train of the
# library, the summary line and the dispatch line on stdout, the dossier
# notice on stderr. BR_IMPORT names the packages of the train the project imports.
brief_brief() {
	local lib="$1" tier="$2" dir="$3" name="$4" mod slug path text start=$SECONDS
	brief_dossier "$lib" "$dir"
	mod="$(brief_train_module "$dir" "$lib")"
	slug="$(slug_of "$mod")"
	path="$BRIEF_ROOT/$name/briefs/$slug.md"
	if [[ -n "${BR_SLUGS[$slug]+x}" ]]; then warn "brief: two trains of $lib map to the slug $slug; the brief of the train $BR_TRAIN replaces the earlier one"; fi
	BR_SLUGS[$slug]=1
	text="$(brief_render "$lib" "$tier" "$slug" "$dir" "$mod")"
	mkdir -p "${path%/*}"
	printf '%s\n' "$text" >"$path"
	printf 'brief: %s %s -> %s\n' "$tier" "$slug" "$path"
	printf 'agent_dispatch label %s-%s provider zai model glm-5.3-flash prompt: "Read %s and write exactly one file: %s. Follow the template and the example named in the brief. Report in 5 lines."\n' "$name" "$slug" "$path" "$project_dir/docs/review/libs/$slug.md"
	if [[ "$BR_REUSED" -eq 1 ]]; then
		printf 'dossier: reused %s\n' "$BR_DOSSIER" >&2
	else
		printf 'dossier: generated %s (%d s)\n' "$BR_DOSSIER" "$((SECONDS - start))" >&2
	fi
	return 0
}

# cmd_brief: `brief <project-dir> [--lib <name>]... [--refresh]`. The targets
# are the tier A and tier B libraries of the triage of the project, tier A
# first, or the --lib names alone; every other --lib name is refused. One
# dossier per train of a target (a tier A library has a train per imported
# module, a tier B library uses its root module) and one brief per train.
# Without any go.mod at depth 0 or 1 the triage prints its no-module line and
# nothing else happens.
cmd_brief() {
	local lib tier checkout dir p dirs rc=0 n=0 a=0 b=0 name
	local -A seen=()
	local -a cands=() ta=() tb=() trains=() pkgs=()
	load_adopt_when
	triage_meta_libs
	triage_known
	triage_project "$project_dir" || exit 1
	if [[ "$TR_EMPTY" -eq 1 ]]; then return 0; fi
	project_dir="$T_PROJECT" # the canonical absolute path: every path the brief prints names it
	name="${T_PROJECT##*/}"
	BR_ISSUES=() BR_SLUGS=()
	if [[ ${#libs[@]} -gt 0 ]]; then
		for lib in "${libs[@]}"; do
			if [[ -n "${seen[$lib]:-}" ]]; then continue; fi
			seen[$lib]=1
			cands+=("$lib")
		done
	else
		for lib in "${T_LIBS[@]}"; do
			case "${T_TIER[$lib]}" in
			A) ta+=("$lib") ;;
			B) tb+=("$lib") ;;
			esac
		done
		cands=("${ta[@]}" "${tb[@]}")
	fi
	for lib in "${cands[@]}"; do
		if [[ "${T_TIER[$lib]:-}" == A ]]; then brief_scan_sites; break; fi
	done
	for lib in "${cands[@]}"; do
		tier="${T_TIER[$lib]:-}"
		if [[ "$tier" != A && "$tier" != B ]]; then
			brief_refuse "$lib"
			rc=1
			continue
		fi
		checkout="$(brief_checkout "$lib")"
		if [[ -z "$checkout" ]]; then
			printf '%s: no checkout under --root (%s), no dossier and no brief\n' "$lib" "$root_dir/$lib"
			rc=1
			continue
		fi
		BR_CHECKOUT="$checkout"
		brief_modules "$checkout"
		trains=() dirs=$'\n'
		if [[ "$tier" == A ]]; then
			IFS=, read -r -a pkgs <<<"${T_PACKAGES[$lib]:-}"
			for p in "${pkgs[@]}"; do
				dir="$(brief_train_of "$p")"
				if ! has_line "$dirs" "$dir"; then dirs+="$dir"$'\n'; trains+=("$dir"); fi
			done
		fi
		if ((${#trains[@]} == 0)); then trains=("$(brief_entry_root "$lib")"); fi
		for dir in "${trains[@]}"; do
			BR_IMPORT=()
			while IFS= read -r p; do BR_IMPORT["$p"]=1; done < <(brief_train_packages "$lib" "$dir")
			if brief_brief "$lib" "$tier" "$dir" "$name"; then
				n=$((n + 1))
				if [[ "$tier" == A ]]; then a=$((a + 1)); else b=$((b + 1)); fi
			else
				rc=1
			fi
		done
	done
	printf 'brief: %d brief(s) for %s (%d tier A, %d tier B)\n' "$n" "$project_dir" "$a" "$b"
	return "$rc"
}

# ---------- the self-test ----------

# brief_fixture_git DIR ARGS...: git inside a fixture repository, with a fixture
# identity, no signature and no hooks; the self-test commits nowhere else.
brief_fixture_git() {
	git -C "$1" -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false -c tag.gpgSign=false -c core.hooksPath=/dev/null "${@:2}"
}

# brief_count TEXT REGEX: the number of lines of TEXT that match the awk regex.
brief_count() {
	awk -v re="$2" '$0 ~ re { n++ } END { print n + 0 }' <<<"$1"
}

# brief_there PATH: there when PATH exists, else gone.
brief_there() {
	if [[ -e "$1" ]]; then printf there; else printf gone; fi
}

# self_test_brief: a fixture library (a root module that exports a function, a
# type with a method and a variable, a nested module with one constant and a
# third module nobody imports, in a git repository with two annotated tags and
# a commit after them), a fixture consumer that imports both packages and
# fires the go-sse signal, a fake meta and a fake gh; then the functions
# in-process and the sub-command through fixture_run, always under the fixture HOME.
self_test_brief() {
	local fx lib app bin home dossier briefs text gen list_before i
	mkdir -p "$HOME/.cache/libs-sweep"
	fx="$(mktemp -d "${HOME}/.cache/libs-sweep/brief-fixture.XXXXXX")"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
	FIXTURE_HOME="$fx/home"
	root_dir="$fx/home/projects"
	project_dir=. refresh=0
	export BRIEF_RETRY_SECONDS=0
	home="$fx/home"
	lib="$root_dir/fixture-lib"
	app="$root_dir/app"
	bin="$fx/bin"
	dossier="$home/.cache/libs-dossier"
	briefs="$home/.cache/libs-sweep/app/briefs"
	mkdir -p "$bin" "$lib/nested" "$lib/extra" "$app/docs/review/libs" "$root_dir/go-sse" "$fx/empty"
	PATH="$bin:$PATH"
	# meta lists the fixture library tagged lib; gh counts its calls and fails as its mode file says.
	printf '#!/usr/bin/env bash\ncat <<JSON\n{"fixture-lib": {"tags": ["lib"]}}\nJSON\n' >"$bin/meta"
	cat >"$bin/gh" <<EOF
	#!/usr/bin/env bash
	n=\$(cat '$fx/gh-count' 2>/dev/null || echo 0)
	echo \$((n + 1)) >'$fx/gh-count'
	printf '%s\n' "\$*" >'$fx/gh-args'
	case "\$(cat '$fx/gh-mode' 2>/dev/null)" in
	down) echo 'gh: error connecting to api.github.com: dial tcp: lookup api.github.com: no such host' >&2; exit 1 ;;
	auth) echo 'gh: HTTP 401: Bad credentials' >&2; exit 4 ;;
	retry) [[ \$n -lt 2 ]] && { echo 'gh: error connecting to api.github.com: dial tcp: lookup api.github.com: no such host' >&2; exit 1; } ;;
	esac
	echo '- #12 Add is slow [bug] (2026-12-01)'
	echo '- #7 Missing Sub [enhancement] (2026-11-30)'
EOF
	chmod +x "$bin/meta" "$bin/gh"
	# The library: the package comment has 520 lines, so the go doc output of the root package outgrows a brief.
	printf 'module github.com/larsartmann/fixture-lib\n\ngo 1.22\n' >"$lib/go.mod"
	{
		printf '// Package fixturelib is the root package of the fixture library.\n'
		for ((i = 1; i <= 520; i++)); do printf '// Filler line %d of the package comment.\n' "$i"; done
		printf 'package fixturelib\n\n// Version is the version.\nvar Version = "0.1.0"\n\n// Add returns the sum.\nfunc Add(a, b int) int { return a + b }\n\n// Counter counts.\ntype Counter struct{ N int }\n\n// Inc raises the counter; a method is never an item.\nfunc (c *Counter) Inc() { c.N++ }\n'
	} >"$lib/lib.go"
	printf '# Fixture lib\n\n## Usage\n\n## API\n' >"$lib/README.md"
	printf 'module github.com/larsartmann/fixture-lib/nested\n\ngo 1.22\n' >"$lib/nested/go.mod"
	printf 'package nested\n\n// Max is the cap.\nconst Max = 10\n' >"$lib/nested/nested.go"
	printf 'module github.com/larsartmann/fixture-lib/extra\n\ngo 1.22\n' >"$lib/extra/go.mod"
	printf 'package extra\n\n// Pi is a number.\nconst Pi = 3\n' >"$lib/extra/extra.go"
	printf '# Changelog\n\nAll notable changes.\n\n## [Unreleased]\n\n- unreleased item\n\n## [0.1.0] - 2026-12-01\n\n- first release\n\n## [0.0.2] - 2026-11-01\n\n- second\n\n## [0.0.1] - 2026-10-01\n\n- third\n\n## [0.0.0] - 2026-09-01\n\n- fourth, cut\n' >"$lib/CHANGELOG.md"
	printf '# TODO List\n\n## Open\n\n| # | Task | Status |\n| --- | --- | --- |\n| 1 | An open row | TODO |\n| 2 | ~~a struck row~~ | done |\n' >"$lib/TODO_LIST.md"
	git -c init.defaultBranch=main init -q "$lib"
	brief_fixture_git "$lib" add -A
	brief_fixture_git "$lib" commit -q -m 'the library'
	brief_fixture_git "$lib" tag -a -m 'v0.1.0' v0.1.0
	brief_fixture_git "$lib" tag -a -m 'nested/v0.0.1' nested/v0.0.1
	printf 'notes\n' >"$lib/NOTES.md"
	brief_fixture_git "$lib" add -A
	brief_fixture_git "$lib" commit -q -m 'after the tags'
	git -C "$lib" remote add origin git@github.com:LarsArtmann/fixture-lib.git
	# go-sse is the tier B library of the fixture: a checkout without git and without a remote.
	printf 'module github.com/larsartmann/go-sse\n\ngo 1.22\n' >"$root_dir/go-sse/go.mod"
	printf 'package sse\n\n// New makes a stream.\nfunc New() {}\n' >"$root_dir/go-sse/sse.go"
	# The consumer: one import site per package, the require lines, the go-sse signal and two old reports.
	cat >"$app/go.mod" <<'EOF'
module github.com/LarsArtmann/app

go 1.22

require (
	github.com/larsartmann/fixture-lib v0.1.0
	github.com/larsartmann/fixture-lib/nested v0.0.1
)
EOF
	cat >"$app/main.go" <<'EOF'
package main

import (
	"github.com/LarsArtmann/fixture-lib"
	"github.com/LarsArtmann/fixture-lib/nested"
)

func main() {
	_ = fixturelib.Add(1, nested.Max)
	(&fixturelib.Counter{}).Inc()
	_ = fixturelib.Version
}
EOF
	{
		printf 'package main\n\n'
		for ((i = 1; i <= 6; i++)); do printf '// text/event-stream update %d\n' "$i"; done
	} >"$app/events.go"
	printf -- '---\ncontract: libs-report/v1\nmodule: github.com/larsartmann/fixture-lib\n---\n\n## Gaps\n\n- `main.go:20`: the old gap.\n\n## Ranked opportunities\n\n1. the old opportunity.\n\n## Library improvements to request\n\n- `fixturelib.Add`: the old request.\n' >"$app/docs/review/libs/fixture-lib.md"
	printf '# Old notes\n\n## Opportunities found\n\n- legacy opportunity one\n- legacy opportunity two\n\n## Other\n\n- not carried\n' >"$app/docs/review/libs/fixture-lib-nested.md"
	list_before="$(rg --files --no-ignore --hidden "$app" | sort)"

	text=$'package retry // import "github.com/larsartmann/go-retry"\n\nVARIABLES\n\nvar ErrCanceled error = errorfamily.NewInfrastructure(\n\tcodeCanceled,\n)\n    ErrCanceled is returned by Do.\n\nconst (\n\t// JitterAdditive adds.\n\tJitterAdditive JitterStrategy = iota\n\n\tJitterNone\n)\nfunc Do(ctx context.Context) error\n    Do runs fn.\n    func sample() {}\nfunc DoWithValue[T any](ctx context.Context) (T, error)\ntype Config struct {\n\tField int\n}\n    func (c *Config) Method() {}\n'
	assert_eq 'brief_symbols: the keyword lines and the members of a const block; methods, fields and comment lines stay out' $'- retry.ErrCanceled\n- retry.JitterAdditive\n- retry.JitterNone\n- retry.Do\n- retry.DoWithValue\n- retry.Config' "$(brief_symbols "$text" retry)"
	assert_eq 'brief_train_name: the root train has no name' '' "$(brief_train_name '')"
	assert_eq 'brief_train_name: the /v<n> of a module directory is gone, / becomes -' 'event' "$(brief_train_name event/v4)"
	assert_eq 'brief_train_name: a deeper directory' 'a-b' "$(brief_train_name a/b)"
	assert_eq 'brief_owner_repo: the scp form of a remote' $'LarsArtmann\tfixture-lib' "$(brief_owner_repo git@github.com:LarsArtmann/fixture-lib.git)"
	assert_eq 'brief_owner_repo: the https form without .git' $'LarsArtmann\tgo-retry' "$(brief_owner_repo https://github.com/LarsArtmann/go-retry)"
	assert_eq 'brief_owner_repo: the ssh form' $'lars\tx' "$(brief_owner_repo ssh://git@github.com/lars/x.git)"
	assert_eq 'brief_owner_repo: no remote' '' "$(brief_owner_repo '')"
	printf 'down' >"$fx/gh-mode"
	printf 0 >"$fx/gh-count"
	assert_eq 'brief_gh_list: a DNS error on every attempt is tried three times, then not checked' $'not checked (gh unavailable)\n3' "$(brief_gh_list LarsArtmann/fixture-lib)"$'\n'"$(cat "$fx/gh-count")"
	printf 'auth' >"$fx/gh-mode"
	printf 0 >"$fx/gh-count"
	assert_eq 'brief_gh_list: an authentication error is not retried' $'not checked (gh unavailable)\n1' "$(brief_gh_list LarsArtmann/fixture-lib)"$'\n'"$(cat "$fx/gh-count")"
	printf 'retry' >"$fx/gh-mode"
	printf 0 >"$fx/gh-count"
	assert_eq 'brief_gh_list: a DNS error is retried until the third attempt answers' $'- #12 Add is slow [bug] (2026-12-01)\n- #7 Missing Sub [enhancement] (2026-11-30)\n3' "$(brief_gh_list LarsArtmann/fixture-lib)"$'\n'"$(cat "$fx/gh-count")"
	assert_has 'brief_gh_list: the call names the repository and the four JSON fields' "$(cat "$fx/gh-args")" 'issue list -R LarsArtmann/fixture-lib --state open --limit 100 --json number,title,labels,updatedAt'

	printf 'ok' >"$fx/gh-mode"
	printf 0 >"$fx/gh-count"
	assert_exit 'brief: a tier A library with two trains exits 0' 0 fixture_run brief "$app" --lib fixture-lib
	assert_eq 'brief: one summary line and one dispatch line per train, then the closing line' "brief: A fixture-lib -> $briefs/fixture-lib.md"$'\n'"agent_dispatch label app-fixture-lib provider zai model glm-5.3-flash prompt: \"Read $briefs/fixture-lib.md and write exactly one file: $app/docs/review/libs/fixture-lib.md. Follow the template and the example named in the brief. Report in 5 lines.\""$'\n'"brief: A fixture-lib-nested -> $briefs/fixture-lib-nested.md"$'\n'"agent_dispatch label app-fixture-lib-nested provider zai model glm-5.3-flash prompt: \"Read $briefs/fixture-lib-nested.md and write exactly one file: $app/docs/review/libs/fixture-lib-nested.md. Follow the template and the example named in the brief. Report in 5 lines.\""$'\n'"brief: 2 brief(s) for $app (2 tier A, 0 tier B)" "$CAPTURED"
	assert_has 'brief: the dossier of the root train was generated, on stderr' "$CAPTURED_ERR" "dossier: generated $dossier/fixture-lib/root--v0.1.0.md"
	assert_has 'brief: the dossier of the nested train too' "$CAPTURED_ERR" "dossier: generated $dossier/fixture-lib/nested--v0.0.1.md"
	assert_eq 'brief: the dossier of the root train under its train and its tag' there "$(brief_there "$dossier/fixture-lib/root--v0.1.0.md")"
	assert_eq 'brief: the dossier of the nested train under its own tag' there "$(brief_there "$dossier/fixture-lib/nested--v0.0.1.md")"
	text="$(cat "$dossier/fixture-lib/root--v0.1.0.md")"
	assert_eq 'brief: the banner line, then the header' 'Dossier: facts only, generated by libs.sh brief; never edited by hand.' "${text%%$'\n'*}"
	assert_has 'brief: the header names library, train and tag' "$text" $'library: fixture-lib\ntrain: root\ntag: v0.1.0\n'
	assert_eq 'brief: exactly the three root declarations; the method is no item' $'- fixturelib.Version\n- fixturelib.Add\n- fixturelib.Counter\ncount: 3' "$(brief_section "$dossier/fixture-lib/root--v0.1.0.md" 'Exported symbols' 0)"
	assert_eq 'brief: the nested dossier lists the constant' $'- nested.Max\ncount: 1' "$(brief_section "$dossier/fixture-lib/nested--v0.0.1.md" 'Exported symbols' 0)"
	assert_has 'brief: the module of the train and the Go version' "$text" $'module: github.com/larsartmann/fixture-lib\ngo: 1.22\n'
	assert_has 'brief: the nested dossier names the module of the nested go.mod' "$(cat "$dossier/fixture-lib/nested--v0.0.1.md")" $'module: github.com/larsartmann/fixture-lib/nested\n'
	assert_has 'brief: the root package is marked imported' "$text" $'\n- github.com/larsartmann/fixture-lib (package fixturelib, 3 symbols, imported)\n'
	assert_eq 'brief: the API block of the imported package carries its line count and the sha256 of the go doc output' 1 "$(brief_count "$text" '^go doc -all \.: [0-9]+ lines, sha256 [0-9a-f]{64}$')"
	assert_has 'brief: the newest tag with its date' "$text" $'\n- newest tag: v0.1.0 ('"$(date +%F))"')\n"assert_has 'brief: the unreleased commit' "$text" $'\n- unreleased: 1 commit(s) since v0.1.0\n'
	assert_has 'brief: the issues of the library' "$text" $'\n- #12 Add is slow [bug] (2026-12-01)\n- #7 Missing Sub [enhancement] (2026-11-30)\n'
	assert_eq 'brief: gh ran once for the repository of the two trains' 1 "$(cat "$fx/gh-count")"
	assert_has 'brief: the README headings with their line numbers' "$text" $'README.md, at most 40 lines:\n\n```text\n3:## Usage\n5:## API\n'
	assert_has 'brief: the changelog keeps Unreleased and three releases' "$text" $'## [Unreleased]\n- unreleased item\n'
	assert_eq 'brief: the third release is in' 1 "$(brief_count "$text" '^## \[0\.0\.1\]')"
	assert_eq 'brief: the fourth release of the changelog is cut' 0 "$(brief_count "$text" '\[0\.0\.0\]')"
	assert_has 'brief: the open row of the TODO list' "$text" $'| 1 | An open row | TODO |\n'
	assert_eq 'brief: the struck row and the separator row of the TODO list stay out' 0 "$(brief_count "$text" '~~|\| --- \|')"
	assert_eq 'brief: the root dossier also under the contract name that check and stub read' same "$(cmp -s "$dossier/fixture-lib/root--v0.1.0.md" "$dossier/fixture-lib/v0.1.0.md" && printf same || printf differs)"
	assert_eq 'brief: the nested train takes the contract name of its own tag' same "$(cmp -s "$dossier/fixture-lib/nested--v0.0.1.md" "$dossier/fixture-lib/v0.0.1.md" && printf same || printf differs)"
	text="$(cat "$briefs/fixture-lib.md")"
	assert_has 'brief: the template, the example and the report path of a tier A brief' "$text" "- template: $BRIEF_TEMPLATE_A"$'\n- example: '"$BRIEF_EXAMPLE_A"$'\n'
	assert_has 'brief: the report path of the brief' "$text" $'\n- report: '"$app/docs/review/libs/fixture-lib.md\n"
	assert_eq 'brief: the import site of the root package as file:line' 1 "$(brief_count "$text" '^main\.go:4 +github\.com/larsartmann/fixture-lib$')"
	assert_eq 'brief: the go.mod require line of the train' 1 "$(brief_count "$text" '^go\.mod:6 +requires github\.com/larsartmann/fixture-lib$')"
	assert_has 'brief: the module the project leaves out' "$text" 'modules of the library the project leaves out (1): github.com/larsartmann/fixture-lib/extra'
	text="$(cat "$briefs/fixture-lib-nested.md")"
	assert_eq 'brief: the nested brief names the import site of the nested package alone' 1 "$(brief_count "$text" '^main\.go:5 +github\.com/larsartmann/fixture-lib/nested$')"
	assert_eq 'brief: the site of the root package stays out of the nested brief' 0 "$(brief_count "$text" '^main\.go:4 ')"
	assert_has 'brief: the legacy rule carries the lines after the first heading that names an opportunity' "$text" $'```text\n- legacy opportunity one\n- legacy opportunity two\n'
	text="$(cat "$briefs/fixture-lib.md")"
	assert_has 'brief: what the old report left open' "$text" $'- the old gap.\n1. the old opportunity.\n'
	assert_has 'brief: the API block is cut and points at the dossier' "$text" 'lines; the whole output is in the dossier:'
	assert_has 'brief: the open issues to cite' "$text" $'## Open issues to cite\n\nThe open issues of LarsArtmann/fixture-lib when the dossier was written'
	assert_has 'brief: the rules carry the gate order' "$text" 'run `bash scripts/libs.sh fresh --stamp`, then `bash scripts/libs.sh check`'
	assert_eq 'brief: the rules are five lines' 5 "$(brief_count "$text" '^- (Every claim|The report starts|Gate order|No commit|A file of another)')"
	assert_eq 'brief: the brief stays at or below 450 lines although the package comment has 520 lines' yes "$([[ $(brief_nlines "$text") -le 450 ]] && printf yes || printf no)"

	printf 'marker\n' >>"$dossier/fixture-lib/root--v0.1.0.md"
	gen="$(brief_field "$dossier/fixture-lib/root--v0.1.0.md" generated)"
	assert_exit 'brief: the second run exits 0' 0 fixture_run brief "$app" --lib fixture-lib
	assert_has 'brief: a dossier whose head matches the checkout is reused' "$CAPTURED_ERR" "dossier: reused $dossier/fixture-lib/root--v0.1.0.md"
	assert_eq 'brief: the generated date of the reused dossier did not change' "$gen" "$(brief_field "$dossier/fixture-lib/root--v0.1.0.md" generated)"
	assert_has 'brief: the reused dossier is the same file, marker included' "$(cat "$dossier/fixture-lib/root--v0.1.0.md")" $'\nmarker'
	assert_exit 'brief: --refresh exits 0' 0 fixture_run brief "$app" --lib fixture-lib --refresh
	assert_has 'brief: --refresh regenerates the dossier' "$CAPTURED_ERR" "dossier: generated $dossier/fixture-lib/root--v0.1.0.md"
	assert_eq 'brief: the regenerated dossier lost the hand-written marker' 0 "$(brief_count "$(cat "$dossier/fixture-lib/root--v0.1.0.md")" '^marker$')"
	printf 'down' >"$fx/gh-mode"
	printf 0 >"$fx/gh-count"
	assert_exit 'brief: gh down exits 0 all the same' 0 fixture_run brief "$app" --lib fixture-lib --refresh
	assert_has 'brief: the dossier says not checked' "$(cat "$dossier/fixture-lib/nested--v0.0.1.md")" $'\n## Open issues\n\nnot checked (gh unavailable)\n'
	assert_eq 'brief: three attempts, then the answer is kept for the second train of the repository' 3 "$(cat "$fx/gh-count")"

	assert_exit 'brief: a tier B library exits 0' 0 fixture_run brief "$app" --lib go-sse
	assert_has 'brief: the tier B summary line and its dispatch line' "$CAPTURED" "brief: B go-sse -> $briefs/go-sse.md"$'\n'"agent_dispatch label app-go-sse provider zai model glm-5.3-flash"
	assert_has 'brief: the closing line counts the tiers' "$CAPTURED" "brief: 1 brief(s) for $app (0 tier A, 1 tier B)"
	text="$(cat "$briefs/go-sse.md")"
	assert_has 'brief: the tier B template and the tier B example' "$text" "- template: $BRIEF_TEMPLATE_B"$'\n- example: '"$BRIEF_EXAMPLE_B"$'\n'
	assert_has 'brief: the reason of the triage' "$text" 'The project does not import go-sse: signal fires: 1 files, 6 lines.'
	assert_has 'brief: the signal sites with their line counts' "$text" $'events.go:6\n'
	assert_has 'brief: the adopt-when cells' "$text" $'- adopt when: '
	assert_has 'brief: the symbol list of the main package' "$text" $'\n- sse.New\n'
	assert_has 'brief: an untagged checkout' "$(cat "$dossier/go-sse/root--none.md")" $'\n## Tags\n\nuntagged\n'
	assert_has 'brief: no remote, so the issues were not checked' "$(cat "$dossier/go-sse/root--none.md")" $'\n## Open issues\n\nnot checked (no origin remote)\n'

	assert_exit 'brief: without --lib every tier A and tier B library, tier A first, exits 0' 0 fixture_run brief "$app"
	assert_eq 'brief: the closing line of the whole project' "brief: 3 brief(s) for $app (2 tier A, 1 tier B)" "${CAPTURED##*$'\n'}"
	assert_exit 'brief: a tier C library and an unknown name are refused with exit 1' 1 fixture_run brief "$app" --lib go-etag --lib nope
	assert_has 'brief: the refusal of tier C names the reason' "$CAPTURED" 'go-etag: not imported, no signal, not declared (tier C: a stub from libs.sh stub, not a brief)'
	assert_has 'brief: a name the triage does not know' "$CAPTURED" "nope: not a library of the triage of this project, no brief; the candidates are in: libs.sh triage $app"
	assert_has 'brief: the refusals end with zero briefs' "$CAPTURED" "brief: 0 brief(s) for $app (0 tier A, 0 tier B)"
	assert_eq 'brief: the refusals wrote nothing' 'gone gone' "$(brief_there "$briefs/go-etag.md") $(brief_there "$briefs/nope.md")"
	assert_exit 'brief: a directory without go.mod exits 0' 0 fixture_run brief "$fx/empty"
	assert_eq 'brief: the no-module line, nothing else' "$fx/empty: no Go module, nothing to sweep" "$CAPTURED"
	assert_exit 'brief: a flag of another sub-command is a usage error' 2 fixture_run brief "$app" --json
	assert_eq 'brief: nothing was written inside the project' "$list_before" "$(rg --files --no-ignore --hidden "$app" | sort)"
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
