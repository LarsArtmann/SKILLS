# shellcheck shell=bash
# index.sh: the `index` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/common.sh, which owns every helper and all the state used here. index
# renders the report directory of one project as one self-contained page: a row
# per *.md (the header values of a contract report, or the verdict word of a
# legacy file), the lag of the triage, the freshness state of the fresh cache and
# six stat cards. The body is spliced by the kit's splice script into the
# vendored dashboard template, never copied or counted by hand.
declare -g -- project_dir json write # option state from common.sh, named so shellcheck reads this file alone

# The dashboard template of the vendored kit (Bauhaus Dark: status dashboards and
# metric tables); the kit ships no file called report-template-dashboard.html.
readonly INDEX_TEMPLATE=report-template.html
# The state of the last index_collect: the rows (one tab separated record each:
# slug, file, library, tier, verdict, coverage, tag, lag, reviewed, freshness,
# status), the counts behind the cards, the libraries outside the sweep set.
IX_TRIAGE=0
IX_PROJECT_DIR='' IX_PROJECT='' IX_COVERAGE=''
declare -a IX_ROWS=() IX_OUTSIDE=()
declare -A IX_CARDS=() IX_FILES=() IX_FRESH=()

# html_escape TEXT: TEXT with the five characters of markup (&, <, >, ", ') as
# entities, safe as element text and inside a double quoted attribute. Since
# bash 5.2 a `&` in the replacement of a pattern substitution expands to the
# match (the option patsub_replacement, on by default), which would turn `&lt;`
# into `<lt;`: the option goes off for the five substitutions and comes back.
html_escape() {
	local s="$1" q="'" on=0
	if shopt -q patsub_replacement 2>/dev/null; then
		shopt -u patsub_replacement
		on=1
	fi
	s="${s//&/&amp;}"
	s="${s//</&lt;}"
	s="${s//>/&gt;}"
	s="${s//\"/&quot;}"
	s="${s//$q/&#39;}"
	if [[ "$on" -eq 1 ]]; then shopt -s patsub_replacement; fi
	printf '%s' "$s"
}

# index_kit_dir: the assets directory of the vendored kit, or exit 1 with a message.
index_kit_dir() {
	local skill kit
	skill="$(cd "$LIB_DIR/../.." && pwd)"
	kit="$skill/assets/html-report-kit/assets"
	if [[ ! -f "$kit/splice-report.sh" || ! -f "$kit/$INDEX_TEMPLATE" ]]; then
		printf 'index: the html-report-kit is not vendored under %s\n' "$skill" >&2
		exit 1
	fi
	printf '%s\n' "$kit"
}

# index_triage: the facts of the triage sub-command for the project, when that
# sub-command exists (feature detection: the T_* arrays are read only after this
# found it). The triage reads the project; its table is dropped, its notices stay
# on stderr. A project without a go.mod leaves the arrays empty.
index_triage() {
	IX_TRIAGE=0
	declare -F triage_project >/dev/null && declare -F cmd_triage >/dev/null || return 0
	# shellcheck disable=SC2034  # read by cmd_triage of lib/triage.sh: one project, its table unformatted, whatever the options of index are
	local all=0 json=0
	cmd_triage >/dev/null
	IX_TRIAGE=1
	if ((${#T_LIBS[@]} == 0)); then
		warn "index: the triage found no Go module in $project_dir: the lag column and the outside line stay empty"
	fi
	return 0
}

# index_lag MODULE: the lag of the triage for the library of MODULE (the path
# after the owner, without its major version, else its first segment), or `-`
# without the triage or without a fact for that library.
index_lag() {
	local m="${1,,}" lag
	if [[ "$IX_TRIAGE" -eq 0 || -z "$m" ]]; then
		printf '%s\n' -
		return 0
	fi
	m="${m#github.com/*/}"
	if [[ "$m" =~ ^(.*)/v[0-9]+$ ]]; then m="${BASH_REMATCH[1]}"; fi
	lag="${T_LAG[$m]:-${T_LAG[${m%%/*}]:-}}"
	printf '%s\n' "${lag:--}"
}

# index_library MODULE: the last path segment of the module without its major
# version (cmdguard/v5 gives cmdguard, go-appkit/appshell gives appshell), or `-`.
index_library() {
	local m="${1#github.com/*/}"
	if [[ -z "$1" ]]; then
		printf '%s\n' -
		return 0
	fi
	if [[ "$m" =~ ^(.*)/v[0-9]+$ ]]; then m="${BASH_REMATCH[1]}"; fi
	printf '%s\n' "${m##*/}"
}

# index_reviewed TIMESTAMP: the date part of reviewed_at (before the T), or `-`.
index_reviewed() {
	local d="${1%%T*}"
	printf '%s\n' "${d:--}"
}

# index_legacy_verdict FILE: the first verdict word of the first 60 lines of a
# legacy file (USED, ADOPTED, UNDERUSED, NOT-ADOPTED, NOT-APPLICABLE), read as a
# whole word where a hyphen belongs to the word, so NOT-ADOPTED never reads as
# ADOPTED; `-` without one.
index_legacy_verdict() {
	awk '
		function is_word_char(c) { return c ~ /[A-Za-z0-9_-]/ }
		BEGIN { n = split("USED ADOPTED UNDERUSED NOT-ADOPTED NOT-APPLICABLE", word, " ") }
		NR > 60 { exit }
		{
			best = 0
			for (i = 1; i <= n; i++) {
				rest = $0
				off = 0
				while ((p = index(rest, word[i])) > 0) {
					start = off + p
					stop = start + length(word[i])
					before = start > 1 ? substr($0, start - 1, 1) : ""
					after = substr($0, stop, 1)
					if (!is_word_char(before) && !is_word_char(after)) {
						if (best == 0 || start < best) {
							best = start
							found = word[i]
						}
						break
					}
					rest = substr(rest, p + 1)
					off = start
				}
			}
			if (best) { printed = 1; print found; exit }
		}
		END { if (!printed) print "-" }
	' "$1"
}

# index_freshness FILE: IX_FRESH, the state per slug from the lines
# `<slug><TAB><state>` of the fresh cache; the first line of a slug wins.
index_freshness() {
	local slug state
	IX_FRESH=()
	[[ -f "$1" ]] || return 0
	while IFS=$'\t' read -r slug state; do
		if [[ -n "$slug" && -z "${IX_FRESH[$slug]:-}" ]]; then IX_FRESH[$slug]="$state"; fi
	done <"$1"
	return 0
}

# index_collect DIR: the IX_* state of the report directory DIR. A file with a
# contract line (the test of list_reports, so `check` and `index` count the same
# legacy files) gives its header values and its validation state; every other
# file is a legacy row. The rows are sorted by tier A, B, C, other, legacy, then
# by slug. The problem lines of an invalid report go to stderr as notices.
index_collect() {
	local dir="$1" f base parsed k v p state rank rec slug library tier verdict coverage tag lag reviewed freshness
	local used total tenths
	local -a files=() contract=() keys=()
	local -A is_contract=() val=()
	IX_PROJECT_DIR="$dir"
	IX_PROJECT="${dir##*/}"
	IX_ROWS=() IX_OUTSIDE=() IX_FILES=() IX_FRESH=()
	IX_CARDS=([files]=0 [a]=0 [b]=0 [c]=0 [legacy]=0 [partial]=0 [invalid]=0 [used]=0 [total]=0)
	IX_COVERAGE=''
	index_freshness "$HOME/.cache/libs-sweep/$IX_PROJECT/fresh.tsv"
	mapfile -t contract < <(list_reports "$dir" 2>/dev/null)
	for f in "${contract[@]}"; do is_contract["${f##*/}"]=1; done
	files=("$(report_dir "$dir")"/*.md)
	[[ -e "${files[0]}" ]] || files=()
	IX_CARDS[files]=${#files[@]}
	for f in "${files[@]}"; do
		base="${f##*/}"
		IX_FILES["${base%.md}"]=1
		# The record: slug, file, library, tier, verdict, coverage, tag, lag,
		# reviewed, freshness, status; the sort key before it is the rank and the
		# slug. No field is empty (a `-` stands in), so a tab split keeps its columns.
		if [[ -z "${is_contract[$base]:-}" ]]; then
			slug="${base%.md}"
			library=- tier=- tag=- lag=- reviewed=-
			verdict="$(index_legacy_verdict "$f")"
			coverage=-
			state=legacy
			rank=4
			IX_CARDS[legacy]=$((IX_CARDS[legacy] + 1))
		else
			parsed="$(parse_header "$f")" || parsed=''
			val=()
			while IFS=$'\t' read -r k v; do val[$k]="$v"; done <<<"$parsed"
			PROBLEMS=()
			state=valid
			if validate_report "$f" >/dev/null; then
				if [[ "${val[status]:-}" == partial ]]; then
					state=partial
					IX_CARDS[partial]=$((IX_CARDS[partial] + 1))
				fi
			else
				state=invalid
				IX_CARDS[invalid]=$((IX_CARDS[invalid] + 1))
				for p in "${PROBLEMS[@]}"; do printf 'invalid: %s\n' "$p" >&2; done
			fi
			slug="${val[slug]:-${base%.md}}"
			library="$(index_library "${val[module]:-}")"
			tier="${val[tier]:--}"
			used="${val[exports_used]:-}" total="${val[exports_total]:-}"
			coverage=-
			case "$tier" in
			A) rank=0 ;;
			B) rank=1 ;;
			C) rank=2 ;;
			*) rank=3 ;;
			esac
			if [[ "$state" != invalid ]]; then
				case "$tier" in
				A) IX_CARDS[a]=$((IX_CARDS[a] + 1)) ;;
				B) IX_CARDS[b]=$((IX_CARDS[b] + 1)) ;;
				C) IX_CARDS[c]=$((IX_CARDS[c] + 1)) ;;
				esac
				if [[ "$tier" == A && "$used" =~ ^[0-9]+$ && "$total" =~ ^[0-9]+$ ]]; then
					coverage="$used/$total"
					IX_CARDS[used]=$((IX_CARDS[used] + 10#$used))
					IX_CARDS[total]=$((IX_CARDS[total] + 10#$total))
				fi
			fi
			verdict="${val[verdict]:--}"
			tag="${val[lib_tag]:--}"
			lag="$(index_lag "${val[module]:-}")"
			reviewed="$(index_reviewed "${val[reviewed_at]:-}")"
		fi
		rec="$slug"$'\t'"$base"$'\t'"$library"$'\t'"$tier"$'\t'"$verdict"$'\t'"$coverage"$'\t'"$tag"$'\t'"$lag"$'\t'"$reviewed"
		keys+=("$rank"$'\t'"$slug"$'\t'"$rec"$'\t'"${IX_FRESH[$slug]:--}"$'\t'"$state")
	done
	if ((${#keys[@]} > 0)); then
		mapfile -t IX_ROWS < <(printf '%s\n' "${keys[@]}" | sort | cut -f 3-)
	fi
	if ((IX_CARDS[total] > 0)); then
		tenths=$(((1000 * IX_CARDS[used] + IX_CARDS[total] / 2) / IX_CARDS[total]))
		IX_COVERAGE="$((tenths / 10)).$((tenths % 10))"
	fi
	return 0
}

# index_outside: IX_OUTSIDE, the libraries of the triage whose tier is `-`
# (outside the sweep set: no file, one line on the page), in the order of the
# sweep set. The own repository of the project carries that tier too and is left
# out, as is a library that has a report file after all.
index_outside() {
	local lib
	IX_OUTSIDE=()
	[[ "$IX_TRIAGE" -eq 1 ]] || return 0
	for lib in "${T_LIBS[@]}"; do
		if [[ "${T_TIER[$lib]:-}" != - ]]; then continue; fi
		if [[ "${T_REASON[$lib]:-}" == 'own repository' ]]; then continue; fi
		if [[ -n "${IX_FILES[$lib]:-}" ]]; then continue; fi
		IX_OUTSIDE+=("$lib")
	done
	return 0
}

# index_count_word NUMBER: `report` for 1, `reports` otherwise.
index_count_word() {
	if [[ "$1" -eq 1 ]]; then printf 'report'; else printf 'reports'; fi
}

# index_title: the document title of the page (one line, no path of this machine).
index_title() {
	printf 'Library index: %s (%s %s)' "$IX_PROJECT" "${IX_CARDS[files]}" "$(index_count_word "${IX_CARDS[files]}")"
}

# index_stat VALUE LABEL [CLASS]: one stat card; CLASS is a state class of the kit
# (stat-good, stat-warn, stat-bad) or empty.
index_stat() {
	local cls='stat-card'
	if [[ -n "${3:-}" ]]; then cls="$cls $3"; fi
	printf '          <div class="%s">\n            <div class="stat-value">%s</div>\n            <div class="stat-label">%s</div>\n          </div>\n' "$cls" "$(html_escape "$1")" "$(html_escape "$2")"
}

# index_td TEXT: one table cell with escaped text.
index_td() {
	printf '                <td>%s</td>\n' "$(html_escape "$1")"
}

# index_body: the body fragment of the page on stdout (top bar, layout, sidebar,
# main); its last line is the main close line the kit's splice script requires.
index_body() {
	local rec slug file library tier verdict coverage tag lag reviewed freshness status cls sep='' lib attention
	local n="${IX_CARDS[files]}"
	# shellcheck disable=SC2153  # CONTRACT is the readonly constant of lib/common.sh
	printf '    <header class="top-bar">\n      <span>Library index</span>\n      <span>%s</span>\n      <span>%s</span>\n    </header>\n\n' "$(html_escape "$IX_PROJECT")" "$CONTRACT"
	printf '    <div class="layout">\n      <aside class="sidebar" data-nav>\n        <nav aria-label="Sections">\n          <div class="label">Contents</div>\n          <a href="#summary">Summary</a>\n          <a href="#reports">Reports</a>\n'
	if ((${#IX_OUTSIDE[@]} > 0)); then printf '          <a href="#outside">Outside the sweep set</a>\n'; fi
	printf '        </nav>\n      </aside>\n\n'
	printf '      <main class="main">\n        <div class="hero">\n          <div class="hero-badge">Library index</div>\n'
	printf '          <h1>%s: %s %s</h1>\n' "$(html_escape "$IX_PROJECT")" "$n" "$(index_count_word "$n")"
	printf '          <p class="hero-subtitle">\n            Every report under <code>docs/review/libs</code> of the project, one row per file, built from the report headers by <code>libs.sh index</code>.\n          </p>\n        </div>\n\n'
	printf '        <h2 id="summary" tabindex="-1"><span class="num" aria-hidden="true">00</span>Summary</h2>\n'
	printf '        <div class="stat-grid">\n'
	index_stat "${IX_CARDS[a]}" 'Tier A'
	index_stat "${IX_CARDS[b]}" 'Tier B'
	index_stat "${IX_CARDS[c]}" 'Tier C'
	index_stat "${IX_CARDS[legacy]}" 'Legacy files'
	attention=$((IX_CARDS[partial] + IX_CARDS[invalid]))
	if ((attention > 0)); then
		index_stat "$attention" 'Partial or invalid' stat-warn
	else
		index_stat "$attention" 'Partial or invalid'
	fi
	if [[ -n "$IX_COVERAGE" ]]; then
		index_stat "${IX_COVERAGE}%" 'Coverage of tier A' stat-good
	else
		index_stat - 'Coverage of tier A'
	fi
	printf '        </div>\n\n'
	printf '        <h2 id="reports" tabindex="-1"><span class="num" aria-hidden="true">01</span>Reports</h2>\n'
	printf '        <p>\n          Tier A, B and C follow the report contract; a legacy file predates it. Coverage is <code>exports_used/exports_total</code>, lag is the pinned version behind the newest tag (from the triage), freshness is the state of <code>fresh</code>. Every slug links to its report file.\n        </p>\n'
	printf '        <div class="table-wrap">\n          <table>\n            <thead>\n              <tr>\n'
	printf '                <th scope="col">Slug</th>\n                <th scope="col">Library</th>\n                <th scope="col">Tier</th>\n                <th scope="col">Verdict</th>\n                <th scope="col">Coverage</th>\n'
	printf '                <th scope="col">Tag</th>\n                <th scope="col">Lag</th>\n                <th scope="col">Reviewed</th>\n                <th scope="col">Freshness</th>\n                <th scope="col">Status</th>\n'
	printf '              </tr>\n            </thead>\n            <tbody>\n'
	if ((${#IX_ROWS[@]} == 0)); then
		printf '              <tr>\n                <td colspan="10">No report under docs/review/libs yet.</td>\n              </tr>\n'
	fi
	for rec in "${IX_ROWS[@]}"; do
		IFS=$'\t' read -r slug file library tier verdict coverage tag lag reviewed freshness status <<<"$rec"
		printf '              <tr>\n'
		printf '                <td><a href="%s">%s</a></td>\n' "$(html_escape "$file")" "$(html_escape "$slug")"
		index_td "$library"
		index_td "$tier"
		index_td "$verdict"
		index_td "$coverage"
		index_td "$tag"
		index_td "$lag"
		index_td "$reviewed"
		index_td "$freshness"
		case "$status" in
		valid) cls='badge badge-fixed' ;;
		partial) cls='badge badge-high' ;;
		invalid) cls='badge badge-critical' ;;
		*) cls=badge ;;
		esac
		printf '                <td><span class="%s">%s</span></td>\n' "$cls" "$(html_escape "$status")"
		printf '              </tr>\n'
	done
	printf '            </tbody>\n          </table>\n        </div>\n\n'
	if ((${#IX_OUTSIDE[@]} > 0)); then
		printf '        <p id="outside">\n          <strong>Outside the sweep set (index line only):</strong> '
		for lib in "${IX_OUTSIDE[@]}"; do
			printf '%s<code>%s</code>' "$sep" "$(html_escape "$lib")"
			sep=', '
		done
		printf '\n        </p>\n\n'
	fi
	printf '        <footer class="footer">\n          Built by <code>libs.sh index</code> from the report headers; a second run on the same reports writes the same bytes.\n        </footer>\n'
	printf '      </main>\n'
}

# index_json HASH: the page facts as one JSON object; `outside` is the one key
# beyond the contract of the sub-command (the libraries without a file).
index_json() {
	local rec slug _file library tier verdict coverage tag lag reviewed freshness status sep='' pct=null
	printf '{"project":%s,"reports":[' "$(json_string "$IX_PROJECT_DIR")"
	for rec in "${IX_ROWS[@]}"; do
		IFS=$'\t' read -r slug _file library tier verdict coverage tag lag reviewed freshness status <<<"$rec"
		printf '%s{"slug":%s,"tier":%s,"verdict":%s,"coverage":%s,"tag":%s,"lag":%s,"reviewed":%s,"freshness":%s,"status":%s}' "$sep" \
			"$(json_string "$slug")" "$(json_string "$tier")" "$(json_string "$verdict")" "$(json_string "$coverage")" "$(json_string "$tag")" \
			"$(json_string "$lag")" "$(json_string "$reviewed")" "$(json_string "$freshness")" "$(json_string "$status")"
		sep=,
	done
	if [[ -n "$IX_COVERAGE" ]]; then pct="$IX_COVERAGE"; fi
	printf '],"cards":{"tier_a":%d,"tier_b":%d,"tier_c":%d,"legacy":%d,"partial_or_invalid":%d,"used":%d,"total":%d,"coverage_pct":%s},"sha256":%s,"outside":' \
		"${IX_CARDS[a]}" "${IX_CARDS[b]}" "${IX_CARDS[c]}" "${IX_CARDS[legacy]}" "$((IX_CARDS[partial] + IX_CARDS[invalid]))" "${IX_CARDS[used]}" "${IX_CARDS[total]}" "$pct" "$(json_string "$1")"
	json_array "${IX_OUTSIDE[@]}"
	printf '}\n'
}

# index_summary: the counts line of the plain output.
index_summary() {
	printf 'reports: %d (tier A %d, tier B %d, tier C %d, legacy %d, partial %d, invalid %d' \
		"${IX_CARDS[files]}" "${IX_CARDS[a]}" "${IX_CARDS[b]}" "${IX_CARDS[c]}" "${IX_CARDS[legacy]}" "${IX_CARDS[partial]}" "${IX_CARDS[invalid]}"
	if [[ "$IX_TRIAGE" -eq 1 ]]; then printf ', outside %d' "${#IX_OUTSIDE[@]}"; fi
	printf ')\n'
}

# index_splice BODY PAGE: the page assembled by the kit's splice script (the body
# fragment spliced into the dashboard template, with the document title). The
# stdout line of the splice names the paths of this machine and is dropped.
index_splice() {
	local kit
	kit="$(index_kit_dir)"
	if ! bash "$kit/splice-report.sh" "$kit/$INDEX_TEMPLATE" "$2" "$1" --title "$(index_title)" >/dev/null; then
		printf 'index: the splice into %s failed\n' "$INDEX_TEMPLATE" >&2
		exit 1
	fi
}

# cmd_index: `index <project-dir> [--write] [--json]`. A dry run prints the path
# it would write and the hash of the generated page; --write writes the page only
# when its bytes differ from the file. No other file of the project is touched:
# the body fragment and the page are scratch files under the project's cache
# directory. Exit 1 after the page when a report is invalid.
cmd_index() {
	local dir cache target page hash written=''
	if [[ ! -d "$project_dir" ]]; then
		printf 'index: not a directory: %s\n' "$project_dir" >&2
		exit 1
	fi
	index_triage
	dir="$(cd "$project_dir" && pwd)"
	index_collect "$dir"
	index_outside
	cache="$HOME/.cache/libs-sweep/$IX_PROJECT"
	mkdir -p "$cache"
	index_body >"$cache/index-body.html"
	page="$cache/index-page.html"
	index_splice "$cache/index-body.html" "$page"
	target="$(report_dir "$dir")/index.html"
	if [[ "$write" -eq 1 ]]; then
		if [[ -f "$target" ]] && cmp -s "$target" "$page"; then
			written=unchanged
		else
			mkdir -p "$(dirname "$target")"
			cat "$page" >"$target"
			written=written
		fi
		hash="$(sha256sum <"$target" | cut -d' ' -f1)"
	else
		hash="$(sha256sum <"$page" | cut -d' ' -f1)"
	fi
	if [[ "$json" -eq 1 ]]; then
		index_json "$hash"
	else
		index_summary
		case "$written" in
		written) printf 'index: written %s\n' "$target" ;;
		unchanged) printf 'index: unchanged %s\n' "$target" ;;
		*) printf 'index: would write %s\n' "$target" ;;
		esac
		printf 'sha256: %s\n' "$hash"
	fi
	if ((IX_CARDS[invalid] > 0)); then
		printf 'index: %d invalid report(s), run libs.sh check for the problem lines\n' "${IX_CARDS[invalid]}" >&2
		exit 1
	fi
}

# index_assert_absent LABEL TEXT NEEDLE...: one ok line when TEXT contains none of
# the NEEDLEs, one FAIL naming the first one it contains.
index_assert_absent() {
	local label="$1" text="$2" needle
	shift 2
	for needle in "$@"; do
		if [[ "$text" == *"$needle"* ]]; then
			assert_fail "$label: found '$needle'" '(absent from the text)' "$needle"
			return 0
		fi
	done
	ok "$label"
}

# self_test_index: a fixture project with the three example reports of the skill
# (one per tier) and one legacy file; then a second one with a partial, an invalid
# and a late-verdict legacy file. The lag and outside columns read arrays that
# are filled by hand, as the triage of a fixture without a go.mod is empty.
self_test_index() {
	local fx app libs bad esc examples kit cache page hash dry mark entry label needle json_page expected i q
	mkdir -p "$HOME/.cache/libs-sweep"
	fx="$(mktemp -d "${HOME}/.cache/libs-sweep/index-fixture.XXXXXX")"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
	FIXTURE_HOME="$fx/home"
	examples="$(cd "$LIB_DIR/../../assets/examples" && pwd)"
	app="$fx/fixture-app"
	libs="$app/docs/review/libs"
	bad="$fx/bad-app/docs/review/libs"
	cache="$fx/home/.cache/libs-sweep/fixture-app"
	kit="$(index_kit_dir)"
	mkdir -p "$libs" "$bad" "$cache"
	cp "$examples/full-cmdguard-nextd.md" "$libs/cmdguard.md"
	cp "$examples/candidate-go-sse-nextd.md" "$libs/go-sse.md"
	cp "$examples/stub-go-rating-pim-sync.md" "$libs/go-rating.md"
	printf '# go-retry: adoption review for fixture-app\n\nVerdict: **NOT-ADOPTED** after the first read; ADOPTED is not the word of this file.\n' >"$libs/old-notes.md"
	printf 'cmdguard\tFRESH\ngo-sse\tSTALE-LIB\n' >"$cache/fresh.tsv"

	# The dry run: counts, the path, the hash, nothing written.
	assert_exit 'index: three reports and one legacy file exit 0' 0 fixture_run index "$app"
	dry="$CAPTURED"
	assert_has 'index: the counts line names every card' "$CAPTURED" 'reports: 4 (tier A 1, tier B 1, tier C 1, legacy 1, partial 0, invalid 0'
	assert_has 'index: the dry run names the path it would write' "$CAPTURED" "index: would write $libs/index.html"
	hash="$(sha256sum <"$cache/index-page.html" | cut -d' ' -f1)"
	assert_has 'index: the dry run prints the hash of the generated page' "$CAPTURED" "sha256: $hash"
	if [[ -e "$libs/index.html" ]]; then mark=present; else mark=absent; fi
	assert_eq 'index: the dry run writes nothing into the project' absent "$mark"

	# --write: the file, then unchanged; the hash is the hash of the file.
	assert_exit 'index --write: exit 0' 0 fixture_run index "$app" --write
	assert_has 'index --write: names the written file' "$CAPTURED" "index: written $libs/index.html"
	assert_has 'index --write: prints the hash' "$CAPTURED" "sha256: $hash"
	if cmp -s "$libs/index.html" "$cache/index-page.html"; then mark=same; else mark=different; fi
	assert_eq 'index --write: the file equals the generated page byte for byte' same "$mark"
	assert_exit 'index --write: a second run exits 0' 0 fixture_run index "$app" --write
	assert_has 'index --write: a second run prints unchanged' "$CAPTURED" 'index: unchanged'
	assert_has 'index: the hash equals sha256sum of the file' "$CAPTURED" "sha256: $(sha256sum <"$libs/index.html" | cut -d' ' -f1)"
	assert_exit 'index: a dry run after the write exits 0' 0 fixture_run index "$app"
	assert_eq 'index: a second run on the same reports prints the same lines' "$dry" "$CAPTURED"

	# The page.
	page="$(<"$libs/index.html")"
	assert_has 'index: the title line names the project and the report count' "$page" '<h1>fixture-app: 4 reports</h1>'
	assert_has 'index: the document title is rewritten' "$page" '<title>Library index: fixture-app (4 reports)</title>'
	assert_has 'index: the page lists the tier A report' "$page" '<a href="cmdguard.md">cmdguard</a>'
	assert_has 'index: the page lists the tier B report' "$page" '<a href="go-sse.md">go-sse</a>'
	assert_has 'index: the page lists the tier C report' "$page" '<a href="go-rating.md">go-rating</a>'
	assert_has 'index: the page lists the legacy file and links it' "$page" '<a href="old-notes.md">old-notes</a>'
	if [[ "$page" == *'>cmdguard</a>'*'>go-sse</a>'*'>go-rating</a>'*'>old-notes</a>'* ]]; then mark=ordered; else mark=other; fi
	assert_eq 'index: the rows follow the tiers, the legacy file comes last' ordered "$mark"
	assert_has 'index: the tier A row carries its header values' "$page" $'<td>17/329</td>\n                <td>v5.1.0</td>\n                <td>-</td>\n                <td>2026-12-23</td>\n                <td>FRESH</td>'
	assert_has 'index: the freshness state comes from the fresh cache' "$page" $'<td>2026-12-23</td>\n                <td>STALE-LIB</td>'
	assert_has 'index: a valid report shows the badge valid' "$page" '<span class="badge badge-fixed">valid</span>'
	assert_has 'index: the legacy row shows its verdict word, not ADOPTED' "$page" $'>old-notes</a></td>\n                <td>-</td>\n                <td>-</td>\n                <td>NOT-ADOPTED</td>'
	assert_has 'index: the legacy row shows the badge legacy' "$page" '<span class="badge">legacy</span>'
	# One `label<TAB>needle` per stat card: its value line and its label line.
	local -a cards=(
		$'tier A\t<div class="stat-value">1</div>\n            <div class="stat-label">Tier A</div>'
		$'tier B\t<div class="stat-value">1</div>\n            <div class="stat-label">Tier B</div>'
		$'tier C\t<div class="stat-value">1</div>\n            <div class="stat-label">Tier C</div>'
		$'legacy files\t<div class="stat-value">1</div>\n            <div class="stat-label">Legacy files</div>'
		$'partial or invalid\t<div class="stat-value">0</div>\n            <div class="stat-label">Partial or invalid</div>'
		$'coverage\t<div class="stat-value">5.2%</div>\n            <div class="stat-label">Coverage of tier A</div>'
	)
	for entry in "${cards[@]}"; do
		IFS=$'\t' read -r label needle <<<"$entry"
		assert_has "index: the ${label} card counts its rows" "$page" "$needle"
	done
	assert_has 'index: the shell supplies the main landmark' "$page" '<main class="main">'
	assert_has 'index: the shell supplies the sidebar' "$page" 'class="sidebar" data-nav'
	assert_has 'index: the shell supplies its tokens' "$page" '--accent: var(--color-amber);'
	assert_has 'index: the shell supplies the scrollspy script' "$page" '<script>'
	index_assert_absent 'index: no placeholder of the template is left' "$page" 'Report Title' 'YYYY' 'SUPERB_NAME' 'TODO:' 'One-sentence description' 'Total Items' 'Migration Plan' 'AUTHOR / TEAM' 'REPORT TYPE'
	index_assert_absent 'index: the page loads no script and no external URL' "$page" '<script src=' 'http://' 'https://'
	assert_exit 'index: the kit lint passes on the page' 0 bash "$kit/splice-report.sh" --lint-report "$libs/index.html"

	# --json: the same facts as one object, and nothing else on stdout.
	expected='{"project":"'"$app"'","reports":[{"slug":"cmdguard","tier":"A","verdict":"ADOPTED","coverage":"17/329","tag":"v5.1.0","lag":"-","reviewed":"2026-12-23","freshness":"FRESH","status":"valid"},{"slug":"go-sse","tier":"B","verdict":"NOT-ADOPTED","coverage":"-","tag":"v0.7.0","lag":"-","reviewed":"2026-12-23","freshness":"STALE-LIB","status":"valid"},{"slug":"go-rating","tier":"C","verdict":"-","coverage":"-","tag":"none","lag":"-","reviewed":"2026-12-23","freshness":"-","status":"valid"},{"slug":"old-notes","tier":"-","verdict":"NOT-ADOPTED","coverage":"-","tag":"-","lag":"-","reviewed":"-","freshness":"-","status":"legacy"}],"cards":{"tier_a":1,"tier_b":1,"tier_c":1,"legacy":1,"partial_or_invalid":0,"used":17,"total":329,"coverage_pct":5.2},"sha256":"'"$hash"'","outside":[]}'
	assert_exit 'index --json: exit 0' 0 fixture_run index "$app" --json
	assert_eq 'index --json: the object with the four rows, the cards and the hash' "$expected" "$CAPTURED"
	assert_exit 'index --json --write: exit 0' 0 fixture_run index "$app" --json --write
	assert_eq 'index --json --write: the object only, the page is already current' "$expected" "$CAPTURED"

	# The lag column and the outside line read the triage arrays, in-process.
	if declare -F triage_project >/dev/null; then
		IX_TRIAGE=1
		T_LIBS=(go-retry fixture-lib own-lib cmdguard)
		T_TIER=(["go-retry"]=A ["fixture-lib"]=- ["own-lib"]=- ["cmdguard"]=A)
		T_REASON=(["go-retry"]=imported ["fixture-lib"]='outside sweep set (index line only)' ["own-lib"]='own repository' ["cmdguard"]=imported)
		T_LAG=(["go-retry"]='behind minor' ["fixture-lib"]=- ["own-lib"]=- ["cmdguard"]='behind patch')
		HOME="$FIXTURE_HOME" index_collect "$app"
		index_outside
		index_body >"$fx/body-triage.html"
		assert_has 'index: the lag cell is the lag of the triage for the library of the module' "$(cat "$fx/body-triage.html")" $'<td>v5.1.0</td>\n                <td>behind patch</td>'
		assert_has 'index: the closing line names the libraries outside the sweep set' "$(cat "$fx/body-triage.html")" 'Outside the sweep set (index line only):</strong> <code>fixture-lib</code>'
		index_assert_absent 'index: the own repository and a library with a tier are not outside the sweep set' "$(cat "$fx/body-triage.html")" '<code>own-lib</code>' '<code>go-retry</code>'
		IX_TRIAGE=0
	fi

	# A partial, an invalid and a late legacy file: exit 1 after the page.
	sed 's/^status: complete$/status: partial/' "$examples/full-cmdguard-nextd.md" >"$bad/cmdguard.md"
	sed 's/^verdict: NOT-ADOPTED$/verdict: NOPE/' "$examples/candidate-go-sse-nextd.md" >"$bad/go-sse.md"
	cp "$examples/stub-go-rating-pim-sync.md" "$bad/go-rating.md"
	for ((i = 1; i <= 74; i++)); do printf 'filler line %d\n' "$i"; done >"$bad/old-late.md"
	printf 'Verdict: USED, but only on line 75\n' >>"$bad/old-late.md"
	assert_exit 'index: an invalid report exits 1' 1 fixture_run index "$fx/bad-app"
	assert_has 'index: the counts name the partial and the invalid report' "$CAPTURED" 'reports: 4 (tier A 1, tier B 0, tier C 1, legacy 1, partial 1, invalid 1'
	assert_has 'index: an invalid report is not counted in its tier' "$CAPTURED" 'tier B 0'
	assert_has 'index: the problem line of the invalid report goes to stderr' "$CAPTURED_ERR" "$bad/go-sse.md:6: verdict 'NOPE' is not one of USED, ADOPTED, UNDERUSED, NOT-ADOPTED, NOT-APPLICABLE, CANDIDATE"
	assert_has 'index: the dry run still names the page it would build' "$CAPTURED" "index: would write $bad/index.html"
	if [[ -e "$bad/index.html" ]]; then mark=present; else mark=absent; fi
	assert_eq 'index: the dry run on an invalid project writes nothing' absent "$mark"
	assert_exit 'index --json: an invalid report exits 1 after the object' 1 fixture_run index "$fx/bad-app" --json
	json_page="$CAPTURED"
	assert_has 'index: a partial report keeps its tier and shows partial' "$json_page" '{"slug":"cmdguard","tier":"A","verdict":"ADOPTED","coverage":"17/329","tag":"v5.1.0","lag":"-","reviewed":"2026-12-23","freshness":"-","status":"partial"}'
	assert_has 'index: an invalid report shows its header values and invalid' "$json_page" '{"slug":"go-sse","tier":"B","verdict":"NOPE","coverage":"-","tag":"v0.7.0","lag":"-","reviewed":"2026-12-23","freshness":"-","status":"invalid"}'
	assert_has 'index: the card counts the partial and the invalid report' "$json_page" '"cards":{"tier_a":1,"tier_b":0,"tier_c":1,"legacy":1,"partial_or_invalid":2,"used":17,"total":329,"coverage_pct":5.2}'
	assert_has 'index: a verdict word after line 60 of a legacy file is not read' "$json_page" '{"slug":"old-late","tier":"-","verdict":"-","coverage":"-","tag":"-","lag":"-","reviewed":"-","freshness":"-","status":"legacy"}'

	# Markup characters in a file name and in a header value: escaped in the page.
	q="'"
	assert_eq 'html_escape: the five markup characters become entities' '&amp;&lt;&gt;&quot;&#39;' "$(html_escape "&<>\"$q")"
	esc="$fx/esc-app/docs/review/libs"
	mkdir -p "$esc"
	printf '# old notes\n' >"$esc/a&b <c>\"d'.md"
	sed 's#^module: github.com/larsartmann/go-sse$#module: github.com/larsartmann/go-sse/v2"#' "$examples/candidate-go-sse-nextd.md" >"$esc/go-sse.md"
	assert_exit 'index --write: markup characters give one invalid report, exit 1 after the page' 1 fixture_run index "$fx/esc-app" --write
	page="$(<"$esc/index.html")"
	assert_has 'index: the markup characters of a file name are escaped in the link and the slug' "$page" '<a href="a&amp;b &lt;c&gt;&quot;d&#39;.md">a&amp;b &lt;c&gt;&quot;d&#39;</a></td>'
	assert_has 'index: the markup characters of a header value are escaped' "$page" '<td>v2&quot;</td>'
	assert_exit 'index: the kit lint passes on the escaped page' 0 bash "$kit/splice-report.sh" --lint-report "$esc/index.html"
	index_assert_absent 'index: an escaped file name never reaches the page raw' "$page" '<c>"d' "d'.md"

	# Usage.
	assert_exit 'index: a flag of another sub-command is a usage error' 2 fixture_run index "$app" --all
	assert_exit 'index: a missing project directory exits 1' 1 fixture_run index "$fx/missing"
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
