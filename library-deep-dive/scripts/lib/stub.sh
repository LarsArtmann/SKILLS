# shellcheck shell=bash
# stub.sh: the `stub` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/triage.sh, whose facts layer it reads: the tier C libraries of the
# last triage_project (T_LIBS, T_TIER, T_REASON, T_TAG, T_SIG_FILES,
# T_SIG_LINES) and the cells of the adopt-when table (AW_CONCERN, AW_PATTERN,
# AW_ADOPT, AW_NEVER, AW_COVERED). A stub is assets/libs-report-stub.md filled
# for one library: the evidence that the project does not import it, the signal
# that did not fire, the reason, the flip trigger and the open issues, and,
# when an old report exists, the commit it supersedes and what it said. A
# library that is imported (tier A), declared or has a firing signal (tier B),
# or lies outside the sweep set gets one refusal line and exit 1, never a
# stub. The dry run prints; --write writes under <project>/docs/review/libs/
# only and renames an alias file name with git mv, its one write to git. The
# script never deletes a file.
declare -g -- project_dir write libs root_dir # the option state of common.sh, named so shellcheck reads this file alone

# --issues is an option of this sub-command only. parse_args in the entry point
# does not know it and would stop with `unknown option` before flag_ok runs, so
# the flag is taken out of the arguments here (this file is sourced ahead of
# the dispatch) and kept in `issues`. When parse_args learns --issues, delete
# this block and add the variable to the declare line above.
issues=0
if [[ "${1:-}" == stub ]]; then
	stub_args=()
	for stub_arg in "$@"; do
		if [[ "$stub_arg" == --issues ]]; then issues=1; else stub_args+=("$stub_arg"); fi
	done
	set -- "${stub_args[@]}"
	unset stub_args stub_arg
fi

STUB_TEMPLATE="$(cd "$LIB_DIR/../../assets" && pwd)/libs-report-stub.md"
readonly STUB_TEMPLATE
# The files the signal command searches: as the stub runs it and as it prints it.
readonly -a STUB_GLOBS=(--glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go')
STUB_GLOB_TEXT=''
for stub_glob in "${STUB_GLOBS[@]}"; do STUB_GLOB_TEXT+=" --glob '$stub_glob'"; done
readonly STUB_GLOB_TEXT
# The lib_tag rule of the contract; a tag of the triage that is not a tag
# (`not checked out`) becomes none.
readonly STUB_TAG_RE='^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+(\.[0-9A-Za-z.-]+)*)?(\+[0-9A-Za-z.-]+(\.[0-9A-Za-z.-]+)*)?$'
# The cells of one stub, filled by stub_absence, stub_signal and stub_issues.
STUB_ABSENCE_COMMAND='' STUB_ABSENCE_RESULT='' STUB_LABEL='' STUB_COMMAND='' STUB_RESULT='' STUB_ISSUES='' STUB_GO=0 STUB_MOD=0
STUB_WRITTEN=() # the files of the last --write, validated at the end

# ---------- the facts of one library ----------

# stub_module LIBRARY: the module the stub covers: the module line of the go.mod
# of the library checkout under root_dir, else github.com/larsartmann/<library>.
stub_module() {
	local m=''
	if [[ -f "$root_dir/$1/go.mod" ]]; then m="$(awk '/^module[ \t]/ { print $2; exit }' "$root_dir/$1/go.mod")"; fi
	printf '%s\n' "${m:-github.com/larsartmann/$1}"
}

# report_aliases SLUG: the old file names (without .md) of the report of SLUG,
# the alias table of the contract; nothing for a slug without an alias.
report_aliases() {
	case "$1" in
	httputil-server-timing) printf '%s\n' server_timing server-timing httputil-server_timing ;;
	httputil-endpoints) printf '%s\n' endpoints ;;
	esac
}

# stub_old_file PROJECT SLUG: the report of SLUG inside PROJECT, as a path
# relative to it: the file of the slug, else the first alias file that exists;
# nothing when the project has no such report.
stub_old_file() {
	local a
	if [[ -f "$1/docs/review/libs/$2.md" ]]; then
		printf '%s\n' "docs/review/libs/$2.md"
		return 0
	fi
	while IFS= read -r a; do
		if [[ -f "$1/docs/review/libs/$a.md" ]]; then
			printf '%s\n' "docs/review/libs/$a.md"
			return 0
		fi
	done < <(report_aliases "$2")
	return 0
}

# stub_last_commit PROJECT RELPATH: the commit that last changed RELPATH inside
# PROJECT, or nothing without a git history for it.
stub_last_commit() {
	git -C "$1" log -1 --format=%H -- "$2" 2>/dev/null || true
}

# stub_counts: STUB_GO is the number of Go files of the project outside vendor
# and test files, STUB_MOD the number of its go.mod files at depth 0 and 1 (the
# scan scope of the contract); the absence command names both.
stub_counts() {
	local f
	local -a files=()
	mapfile -t files < <(rg --files --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' "$project_dir" || true)
	STUB_GO=${#files[@]}
	files=("$project_dir/go.mod" "$project_dir"/*/go.mod)
	STUB_MOD=0
	for f in "${files[@]}"; do
		if [[ -f "$f" ]]; then STUB_MOD=$((STUB_MOD + 1)); fi
	done
}

# stub_absence LIBRARY: the absence cells: the command a reader re-runs from the
# project root, and what it finds: no import in the files of the scan scope,
# then what triage saw besides an import (an indirect require line, an imported
# sub-module).
stub_absence() {
	local reason="${T_REASON[$1]}"
	local ind_re='; indirect require only \(([^)]*)\)' sub_re=', sub-modules imported: (.+)$'
	STUB_ABSENCE_COMMAND="rg -n -i -F -e 'github.com/larsartmann/$1' --glob '*.go' --glob 'go.mod' ."
	STUB_ABSENCE_RESULT="no import in $STUB_GO Go files and $STUB_MOD go.mod files"
	if [[ "$reason" =~ $ind_re ]]; then STUB_ABSENCE_RESULT+="; indirect require only (${BASH_REMATCH[1]})"; fi
	if [[ "$reason" =~ $sub_re ]]; then STUB_ABSENCE_RESULT+="; sub-modules imported: ${BASH_REMATCH[1]}"; fi
}

# stub_signal LIBRARY: the three signal cells by the case of the library: the
# adopt-when table has no pattern for it; an imported library covers it (the
# pattern runs here, the triage skipped it); the triage found a weak hit (its
# first site is looked up here); or the pattern found nothing.
stub_signal() {
	local lib="$1" pattern="${AW_PATTERN[$lib]:-}" hits first=''
	local line_re='^(.+):([0-9]+):(.*)$'
	STUB_COMMAND="rg -n -e '$pattern'$STUB_GLOB_TEXT ."
	if [[ -z "$pattern" || "$pattern" == none ]]; then
		STUB_LABEL='No signal' STUB_COMMAND="echo 'no signal pattern for this library'" STUB_RESULT='no pattern in the adopt-when table'
	elif [[ "${T_REASON[$lib]}" == 'covered by'* ]]; then
		triage_signal "$project_dir" "$pattern"
		STUB_LABEL='Signal, covered'
		STUB_RESULT="$(printf '%d file(s), %d line(s); covered by %s' "$TR_HIT_FILES" "$TR_HIT_LINES" "${T_REASON[$lib]#covered by}")"
	elif [[ -n "${T_SIG_FILES[$lib]:-}" ]]; then
		hits="$(cd "$project_dir" && rg -n --sort path -e "$pattern" "${STUB_GLOBS[@]}" . || true)"
		first="${hits%%$'\n'*}"
		if [[ "$first" =~ $line_re ]]; then first="${BASH_REMATCH[1]#./}:${BASH_REMATCH[2]}"; else first=-; fi
		STUB_LABEL='Weak signal (stays tier C)'
		STUB_RESULT="weak signal: ${T_SIG_FILES[$lib]} file(s), ${T_SIG_LINES[$lib]} line(s), below 2 files or 5 lines: $first"
	else
		STUB_LABEL='No signal' STUB_RESULT='no match'
	fi
}

# stub_issues_word COUNT: none for 0, else `<n> open`.
stub_issues_word() {
	if [[ "$1" -eq 0 ]]; then printf none; else printf '%s open' "$1"; fi
}

# stub_issues LIBRARY TAG: the open issues line: the count GitHub reports
# (--issues), else the items of the `## Open issues` list of the dossier in the
# cache, else what was not checked and the command that does. The issues of a
# sub-module entry live in the repository of its library.
stub_issues() {
	local lib="$1" repo="${1%%/*}" n dossier="$DOSSIER_ROOT/$1/$2.md"
	local url="https://github.com/LarsArtmann/$repo/issues"
	if [[ "$issues" -eq 1 ]]; then
		n="$(gh issue list -R "LarsArtmann/$repo" --state open --limit 100 --json number --jq length 2>/dev/null || true)"
		if [[ "$n" =~ ^[0-9]+$ ]]; then
			STUB_ISSUES="$(printf '%s: %s' "$(stub_issues_word "$n")" "$url")"
			return 0
		fi
		warn "$lib: gh issue list gave no count, the dossier cache is read instead"
	fi
	if [[ -f "$dossier" ]]; then
		n="$(awk '/^## Open issues[ \t\r]*$/ { on = 1; next } on && /^#/ { exit } on && /^[ \t]*[-*][ \t]+/ { c++ } END { print c + 0 }' "$dossier")"
		STUB_ISSUES="$(printf '%s: %s' "$(stub_issues_word "$n")" "$url")"
	else
		STUB_ISSUES="not checked (run: libs.sh brief $project_dir --lib $lib)"
	fi
}

# stub_carry FILE: three lines about an old report, read from its first 60
# lines: its verdict (the first whole-word token of the six verdict words of
# the contract, else `no verdict word`), the first sentence after it (after a
# `Verdict:` label when no verdict word appears, so a report that says SKIP
# still carries its reason; `no reason sentence` without either) and the issue
# URLs it cites (`no issue cited` without one). The frontmatter holds keys,
# not prose: a verdict found there reads the reason after its closing line.
stub_carry() {
	awk '
		BEGIN { n = split("USED ADOPTED UNDERUSED NOT-ADOPTED NOT-APPLICABLE", words, " "); for (i = 1; i <= n; i++) isverdict[words[i]] = 1 }
		NR > 60 { exit }
		{
			sub(/\r$/, "")
			L[NR] = $0
			last = NR
			t = $0
			while (match(t, /https:\/\/github\.com\/[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+\/issues\/[0-9]+/)) {
				u = substr(t, RSTART, RLENGTH)
				if (!(u in seen)) { seen[u] = 1; issues = issues (issues == "" ? "" : ", ") u }
				t = substr(t, RSTART + RLENGTH)
			}
		}
		# the decorations in front of a sentence: bold, a dash, a label colon
		function lead(s) {
			gsub(/\*\*/, "", s)
			for (;;) {
				if (match(s, /^[ \t>*_:;,|.()~"-]/)) s = substr(s, RLENGTH + 1)
				else if (substr(s, 1, 3) == "—" || substr(s, 1, 3) == "–") s = substr(s, 4)
				else break
			}
			return s
		}
		function tail(s) {
			sub(/[ \t)*_\x60"\x27]+$/, "", s)
			gsub(/[ \t]{2,}/, " ", s)
			return s
		}
		# one piece of text (the rest of the verdict line, or a line after it); 1 once the sentence is complete
		function feed(x) {
			sub(/[ \t]+$/, "", x)
			sub(/^[ \t]*>+/, "", x)
			if (sent == "") {
				if (x ~ /^[ \t]*$/ || x ~ /^[ \t]*(#|\||\x60\x60\x60|~~~|<!--)/) return 0
				sub(/^[ \t]*([-*+]|[0-9]+\.)[ \t]+/, "", x)
				sent = lead(x)
				if (sent == "") return 0
			} else {
				if (x ~ /^[ \t]*$/ || x ~ /^[ \t]*(#|\||\x60\x60\x60|~~~)/) return 1
				sent = sent " " x
			}
			if (match(sent " ", /[.!?][)"\x27*\x60\]]* /)) { sent = substr(sent, 1, RSTART + RLENGTH - 2); return 1 }
			return 0
		}
		END {
			n = last
			for (i = 1; i <= n && !vline; i++) {
				t = L[i]
				while (match(t, /[A-Za-z0-9_-]+/)) {
					tok = substr(t, RSTART, RLENGTH)
					if (tok in isverdict) { verdict = tok; vline = i; after = substr(t, RSTART + RLENGTH); break }
					t = substr(t, RSTART + RLENGTH)
				}
			}
			if (!vline) {
				for (i = 1; i <= n; i++) {
					if (L[i] ~ /^[> \t]*(\*\*)?[Vv]erdict(\*\*)?[ \t]*:/) {
						vline = i
						after = L[i]
						sub(/^[> \t]*(\*\*)?[Vv]erdict(\*\*)?[ \t]*:/, "", after)
						break
					}
				}
			}
			fm = 0
			if (n > 0 && L[1] ~ /^---[ \t]*$/) {
				fm = 1
				for (i = 2; i <= vline; i++) if (L[i] ~ /^---[ \t]*$/) fm = 0
			}
			sent = ""
			if (vline) {
				if (feed(after)) done = 1
				for (i = vline + 1; i <= n && !done; i++) {
					if (fm) { if (L[i] ~ /^---[ \t]*$/) fm = 0; continue }
					if (feed(L[i])) done = 1
				}
			}
			print (verdict == "" ? "no verdict word" : verdict)
			print (sent == "" ? "no reason sentence" : tail(sent))
			print (issues == "" ? "no issue cited" : issues)
		}
	' "$1"
}

# ---------- the stub ----------

# stub_fill TEXT NAME VALUE: TEXT with every {{NAME}} replaced by VALUE, taken
# literally (a backslash, an ampersand or a brace in VALUE stays as it is).
stub_fill() {
	local text="$1" tag='{{'"$2"'}}' head=''
	while [[ "$text" == *"$tag"* ]]; do
		head+="${text%%"$tag"*}$3"
		text="${text#*"$tag"}"
	done
	printf '%s' "${head}${text}"
}

# stub_render LIBRARY MODULE SLUG TAG COMMIT CARRY: the stub from the template:
# its note line, its two comment lines and its trailing comment are gone, the
# supersedes comment line becomes the key when a commit exists, every
# placeholder is filled and the three CARRY lines follow the title as the
# section `## What the previous report said`. The cells come from
# stub_absence, stub_signal and stub_issues. The stub ends with a newline.
stub_render() {
	local lib="$1" module="$2" slug="$3" tag="$4" commit="$5" carry="$6" line text='' reviewed today
	local -a lines=() pairs=()
	reviewed="$(date +%Y-%m-%dT%H:%M:%S%:z)"
	today="$(date +%Y-%m-%d)"
	mapfile -t lines <"$STUB_TEMPLATE"
	for line in "${lines[@]}"; do
		case "$line" in
		'<!-- Template:'*) continue ;; # the note of the template
		'# lib_tag and reviewed_at are header keys'* | '# review_of: optional key'*) continue ;;
		'# supersedes: optional key'*)
			if [[ -n "$commit" ]]; then text+=$'supersedes: "{{SUPERSEDES_COMMIT}}"\n'; fi
			continue ;;
		esac
		text+="$line"$'\n'
		if [[ "$line" == '# {{LIB_NAME}}: not used here' && -n "$carry" ]]; then
			mapfile -t pairs <<<"$carry"
			text+=$'\n## What the previous report said\n\n- Verdict: '"${pairs[0]}"$'\n- Reason: '"${pairs[1]}"$'\n- Issues: '"${pairs[2]}"$'\n'
		fi
	done
	if [[ "$text" == *$'\n\n<!-- supersedes:'* ]]; then text="${text%$'\n\n<!-- supersedes:'*}"$'\n'; fi # the trailing comment and the blank line before it
	text="${text%$'\n'}"
	pairs=(LIB_MODULE "$module" SLUG "$slug" LIB_TAG "$tag" REVIEWED_AT "$reviewed" LIB_NAME "$lib" CONCERN "${AW_CONCERN[$lib]:-}"
		ABSENCE_COMMAND "$STUB_ABSENCE_COMMAND" ABSENCE_RESULT "$STUB_ABSENCE_RESULT" SIGNAL_LABEL "$STUB_LABEL" SIGNAL_COMMAND "$STUB_COMMAND" SIGNAL_RESULT "$STUB_RESULT"
		REVIEWED_DATE "$today" FLIP_TRIGGER "${AW_ADOPT[$lib]:-}" NEVER_WHEN "${AW_NEVER[$lib]:-}" COVERED_BY "${AW_COVERED[$lib]:-}" OPEN_ISSUES "$STUB_ISSUES" SUPERSEDES_COMMIT "$commit")
	for ((i = 0; i < ${#pairs[@]}; i += 2)); do text="$(stub_fill "$text" "${pairs[i]}" "${pairs[i + 1]}")"; done
	printf '%s\n' "$text"
}
readonly COVERED_NONE=nothing
`` nexus