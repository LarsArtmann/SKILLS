# shellcheck shell=bash
# stub.sh: the `stub` sub-command and its self-test, sourced by scripts/libs.sh
# after lib/triage.sh, whose facts layer it reads: the tier C libraries of the
# last triage_project (T_LIBS, T_TIER, T_REASON, T_TAG, T_SIG_FILES,
# T_SIG_LINES) and the cells of the adopt-when table (AW_CONCERN, AW_PATTERN,
# AW_ADOPT, AW_NEVER, AW_COVERED). A stub is assets/libs-report-stub.md filled
# for one library: the evidence that the project does not import it, the signal
# that did not fire, the reason, the flip trigger and the open issues, and,
# when an old report exists, the commit it supersedes and, in one list line,
# its verdict and its first sentence (a stub that replaces a stub of the same
# kind carries nothing). A library that is imported (tier A), declared or has
# a firing signal (tier B), or lies outside the sweep set gets one refusal
# line and exit 1, never a stub. The dry run prints; --write writes under
# <project>/docs/review/libs/ only and renames an alias file name with git mv,
# its one write to git. The script never deletes a file.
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
for ((stub_i = 0; stub_i < ${#STUB_GLOBS[@]}; stub_i += 2)); do STUB_GLOB_TEXT+=" ${STUB_GLOBS[stub_i]} '${STUB_GLOBS[stub_i + 1]}'"; done
readonly STUB_GLOB_TEXT
# The lib_tag rule of the contract; a tag of the triage that is not a tag
# (`not checked out`) becomes none.
readonly STUB_TAG_RE='^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+(\.[0-9A-Za-z.-]+)*)?(\+[0-9A-Za-z.-]+(\.[0-9A-Za-z.-]+)*)?$'
# The cells of one stub, filled by stub_absence, stub_signal and stub_issues.
STUB_ABSENCE_COMMAND='' STUB_ABSENCE_RESULT='' STUB_LABEL='' STUB_COMMAND='' STUB_RESULT='' STUB_ISSUES='' STUB_GO=0 STUB_MOD=0
STUB_WRITTEN=() # the files of the last --write, validated at the end
unset stub_i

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
	local lib="$1" pattern hits first='' cover
	pattern="${AW_PATTERN[$lib]:-}"
	local line_re='^(.+):([0-9]+):(.*)$'
	STUB_COMMAND="rg -n -e '$pattern'$STUB_GLOB_TEXT ."
	if [[ -z "$pattern" || "$pattern" == none ]]; then
		STUB_LABEL='No signal' STUB_COMMAND="echo 'no signal pattern for this library'" STUB_RESULT='no pattern in the adopt-when table'
	elif [[ "${T_REASON[$lib]}" == 'covered by'* ]]; then
		cover="${T_REASON[$lib]#covered by }"
		cover="${cover%%;*}" # the reason may go on with an indirect require note
		triage_signal "$project_dir" "$pattern"
		STUB_LABEL='Signal, covered'
		STUB_RESULT="$(printf '%d file(s), %d line(s); covered by %s' "$TR_HIT_FILES" "$TR_HIT_LINES" "${cover//,/, }")"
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
# the contract or of the legacy SKIP, else `no verdict word`; without one, the
# sentence follows a `Verdict:` label, so a legacy word stays at its start),
# the first sentence after it with every em dash as a comma and a space
# (`no reason sentence` without either) and the issue URLs it cites (`no issue
# cited` without one). The frontmatter holds keys, not prose: a verdict found
# there reads the reason after its closing line.
stub_carry() {
	awk '
		BEGIN { n = split("USED ADOPTED UNDERUSED NOT-ADOPTED NOT-APPLICABLE SKIP", words, " "); for (i = 1; i <= n; i++) isverdict[words[i]] = 1 }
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
				else if (substr(s, 1, 3) == "\xe2\x80\x94" || substr(s, 1, 3) == "\xe2\x80\x93") s = substr(s, 4) # an em or en dash, three bytes each under LC_ALL=C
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
			gsub(/[ \t]*\xe2\x80\x94[ \t]*/, ", ", sent) # an em dash inside the sentence, with the spaces around it, reads as a comma and a space; the one after the verdict word was never part of it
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

# gfm_cell TEXT: TEXT for a cell of a Markdown table: every pipe becomes `\|`,
# which GFM renders as a pipe (a bare pipe would end the cell there). The text
# is split around the pipes, never put into the replacement of a pattern
# substitution, where `&` would expand to the match (patsub_replacement).
gfm_cell() {
	local text="$1" head=''
	while [[ "$text" == *'|'* ]]; do
		head+="${text%%|*}"'\|'
		text="${text#*|}"
	done
	printf '%s' "${head}${text}"
}

# stub_render LIBRARY MODULE SLUG TAG COMMIT CARRY: the stub from the template:
# its note line, its two comment lines and its trailing comment are gone, the
# supersedes comment line becomes the key when a commit exists, every
# placeholder is filled (a cell of the Evidence table goes through gfm_cell),
# the sentence of the concern names the module when the adopt-when table has
# no row for the library, and the three CARRY lines end the section `## Why
# this project does not use it` as one or two list lines: the previous report
# with its verdict and its first sentence, and the issues it cites when it
# cites any. The cells come from stub_absence, stub_signal and stub_issues.
# The stub ends with a newline and stays at or below 44 lines.
stub_render() {
	local lib="$1" module="$2" slug="$3" tag="$4" commit="$5" carry="$6" line text='' reviewed today covered concern at_paragraph i
	local -a lines=() pairs=()
	local paragraph='Nothing in this project needs {{CONCERN}}, and nothing hand-writes it.'
	# shellcheck disable=SC2016  # the placeholder in backticks is filled by stub_fill, not by the shell
	local no_row='Nothing in this project needs what `{{LIB_MODULE}}` offers, and nothing hand-writes it.'
	reviewed="$(date +%Y-%m-%dT%H:%M:%S%:z)"
	today="$(date +%Y-%m-%d)"
	concern="${AW_CONCERN[$lib]:-}"
	covered="${AW_COVERED[$lib]:-}"
	if [[ "$covered" == [Nn]one ]]; then covered='nothing first-party'; fi
	mapfile -t lines <"$STUB_TEMPLATE"
	for line in "${lines[@]}"; do
		at_paragraph=0
		case "$line" in
		'<!-- Template:'*) continue ;; # the note of the template
		'# lib_tag and reviewed_at are header keys'* | '# review_of: optional key'*) continue ;;
		'# supersedes: optional key'*)
			if [[ -n "$commit" ]]; then text+=$'supersedes: "{{SUPERSEDES_COMMIT}}"\n'; fi
			continue
			;;
		"$paragraph")
			# the carry lines follow this sentence
			at_paragraph=1
			if [[ -z "$concern" ]]; then
				# no adopt-when row: the sentence names the module instead
				line="$no_row"
			fi
			;;
		esac
		text+="$line"$'\n'
		if [[ "$at_paragraph" -eq 1 && -n "$carry" ]]; then
			mapfile -t pairs <<<"$carry"
			line='uncommitted'
			if [[ -n "$commit" ]]; then line="${commit:0:7}"; fi
			text+=$'\n- Previous report ('"$line"$'): '"${pairs[0]}"$'; '"${pairs[1]}"$'\n'
			if [[ "${pairs[2]}" != 'no issue cited' ]]; then text+=$'- Issues cited: '"${pairs[2]}"$'\n'; fi
		fi
	done
	if [[ "$text" == *$'\n\n<!-- supersedes:'* ]]; then text="${text%$'\n\n<!-- supersedes:'*}"$'\n'; fi # the trailing comment and the blank line before it
	text="${text%$'\n'}"
	pairs=(LIB_MODULE "$module" SLUG "$slug" LIB_TAG "$tag" REVIEWED_AT "$reviewed" LIB_NAME "$lib" CONCERN "$concern"
		ABSENCE_COMMAND "$(gfm_cell "$STUB_ABSENCE_COMMAND")" ABSENCE_RESULT "$(gfm_cell "$STUB_ABSENCE_RESULT")" SIGNAL_LABEL "$(gfm_cell "$STUB_LABEL")" SIGNAL_COMMAND "$(gfm_cell "$STUB_COMMAND")" SIGNAL_RESULT "$(gfm_cell "$STUB_RESULT")"
		REVIEWED_DATE "$today" FLIP_TRIGGER "${AW_ADOPT[$lib]:-}" NEVER_WHEN "${AW_NEVER[$lib]:-}" COVERED_BY "$covered" OPEN_ISSUES "$STUB_ISSUES" SUPERSEDES_COMMIT "$commit")
	for ((i = 0; i < ${#pairs[@]}; i += 2)); do text="$(stub_fill "$text" "${pairs[i]}" "${pairs[i + 1]}")"; done
	printf '%s\n' "$text"
}

# stub_rename OLD REL SLUG: git mv of the old report with an alias file name to
# REL, so its history stays; exit 1 with the instruction when the project is
# not a git repository or git mv fails (an untracked file).
stub_rename() {
	if git -C "$project_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 && git -C "$project_dir" mv "$1" "$2" 2>/dev/null; then
		printf 'stub: renamed %s to %s (git mv keeps the history)\n' "$1" "$2"
		return 0
	fi
	printf '%s: the old report %s has an alias file name; inside a git repository stub --write renames it with git mv, by hand: git -C %s mv %s %s\n' "$3" "$1" "$project_dir" "$1" "$2"
	return 1
}

# stub_refuse LIBRARY: one line that says why LIBRARY gets no stub and what to
# do instead.
stub_refuse() {
	local lib="$1"
	case "${T_TIER[$lib]:-}" in
	A) printf '%s: imported (tier A: a full report with the coverage ledger, not a stub)\n' "$lib" ;;
	B) printf '%s: %s (tier B: a sub-agent writes the adoption case, not a stub); run: libs.sh brief %s --lib %s\n' "$lib" "${T_REASON[$lib]}" "$project_dir" "$lib" ;;
	-)
		if [[ "${T_REASON[$lib]}" == 'own repository' ]]; then
			printf '%s: this project is the repository of the library (tier -), no stub\n' "$lib"
		else
			printf '%s: outside the sweep set (tier -: an index line only), no stub\n' "$lib"
		fi
		;;
	*) printf '%s: not a library of the triage of this project, no stub; the candidates are in: libs.sh triage %s\n' "$lib" "$project_dir" ;;
	esac
}

# stub_is_stub FILE: 0 when FILE is itself a stub of the contract (its header
# says `contract: libs-report/` and `tier: C`), 1 otherwise.
stub_is_stub() {
	awk 'NR > 1 && /^---[ \t]*$/ { exit } /^contract: libs-report\// { c = 1 } /^tier: C$/ { t = 1 } END { exit !(c && t) }' "$1" 2>/dev/null
}

# stub_library LIBRARY: the stub of the tier C library LIBRARY: printed (dry
# run) or written under docs/review/libs/ (--write). Exit 1 after one line when
# an old report conflicts with the import fact, when an alias file name cannot
# be renamed, or when an old report has no commit that keeps its body (the
# stub would replace its only copy). A re-stub, where the old file is itself a
# stub of the contract, replaces it without a carry line and whatever commit
# it has: nothing of a stub is carried, its body comes from the same facts
# again, and supersedes keeps naming the commit of the report the chain
# started from.
stub_library() {
	local lib="$1" module slug tag old='' commit='' carry='' verdict text rel restub=0
	module="$(stub_module "$lib")"
	slug="$(slug_of "$module")"
	tag="${T_TAG[$lib]:-}"
	if [[ "$tag" != none && ! "$tag" =~ $STUB_TAG_RE ]]; then
		warn "$lib: '$tag' is not a semver tag (no checkout under --root?), lib_tag says none"
		tag=none
	fi
	old="$(stub_old_file "$project_dir" "$slug")"
	if [[ -n "$old" ]]; then
		if [[ -r "$project_dir/$old" ]] && stub_is_stub "$project_dir/$old"; then
			restub=1
			commit="$(awk '/^supersedes: "/ { sub(/^supersedes: "/, ""); sub(/"[ \t]*$/, ""); print; exit }' "$project_dir/$old")" # the pointer the stub keeps, empty without one
		else
			commit="$(stub_last_commit "$project_dir" "$old")"
			carry="$(stub_carry "$project_dir/$old")"
			verdict="${carry%%$'\n'*}"
			case "$verdict" in
			USED | ADOPTED | UNDERUSED)
				printf '%s: previous verdict %s conflicts with the import fact (not imported), review by hand\n' "$slug" "$verdict"
				return 1
				;;
			esac
		fi
	fi
	stub_absence "$lib"
	stub_signal "$lib"
	stub_issues "$lib" "$tag"
	text="$(stub_render "$lib" "$module" "$slug" "$tag" "$commit" "$carry")"
	rel="docs/review/libs/$slug.md"
	if [[ "$write" -eq 0 ]]; then
		if [[ -n "$old" && "$old" != "$rel" ]]; then printf 'stub: --write renames %s to %s first (git mv)\n' "$old" "$rel"; fi
		if [[ "$restub" -eq 0 && -n "$old" && -z "$commit" ]]; then printf 'stub: --write refuses %s: the old report %s has no commit in this project\n' "$slug" "$old"; fi
		printf 'stub: would write %s/%s\n%s\n' "$project_dir" "$rel" "$text"
		return 0
	fi
	if [[ -n "$old" && "$old" != "$rel" ]]; then
		stub_rename "$old" "$rel" "$slug" || return 1
	fi
	if [[ "$restub" -eq 0 && -n "$old" && -z "$commit" ]]; then
		printf '%s: the old report %s has no commit in this project, so nothing would keep its body; commit it or move it away by hand, then run stub --write again\n' "$slug" "$old"
		return 1
	fi
	mkdir -p "$project_dir/docs/review/libs"
	printf '%s\n' "$text" >"$project_dir/$rel"
	printf 'stub: written %s/%s\n' "$project_dir" "$rel"
	STUB_WRITTEN+=("$project_dir/$rel")
}

# ---------- the sub-command ----------

# cmd_stub: `stub <project-dir> [--lib <name>]... [--issues] [--write]`. The
# candidates are the tier C libraries of the triage of the project, or the
# --lib names alone; every other --lib name is refused. Without any go.mod at
# depth 0 or 1 the triage prints its no-module line and nothing else happens.
cmd_stub() {
	local lib f rc=0 n=0
	local -a cands=()
	local -A seen=()
	load_adopt_when
	triage_meta_libs
	triage_known
	triage_project "$project_dir" || exit 1
	if [[ "$TR_EMPTY" -eq 1 ]]; then return 0; fi
	project_dir="$T_PROJECT" # the canonical absolute path: every path the stub prints names it
	stub_counts
	if [[ ${#libs[@]} -gt 0 ]]; then
		cands=("${libs[@]}")
	else
		for lib in "${T_LIBS[@]}"; do
			if [[ "${T_TIER[$lib]}" == C ]]; then cands+=("$lib"); fi
		done
	fi
	STUB_WRITTEN=()
	for lib in "${cands[@]}"; do
		if [[ -n "${seen[$lib]:-}" ]]; then continue; fi
		seen[$lib]=1
		if [[ "${T_TIER[$lib]:-}" != C ]]; then
			stub_refuse "$lib"
			rc=1
		elif stub_library "$lib"; then
			n=$((n + 1))
		else
			rc=1
		fi
	done
	if [[ "$write" -eq 1 ]]; then
		PROBLEMS=()
		for f in "${STUB_WRITTEN[@]}"; do
			if ! validate_report "$f"; then rc=1; fi
		done
		printf 'stub: %d stub(s) written for %s\n' "$n" "$project_dir"
	else
		printf 'stub: %d stub(s) for %s (dry run; --write writes them)\n' "$n" "$project_dir"
	fi
	return "$rc"
}

# ---------- the self-test ----------

# stub_fixture_git DIR ARGS...: git inside a fixture repository, with a fixture
# identity, no signature and no hooks; the self-test commits nowhere else.
stub_fixture_git() {
	git -C "$1" -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "${@:2}"
}

# stub_count TEXT REGEX: the number of lines of TEXT that match the awk regex.
stub_count() {
	awk -v re="$2" '$0 ~ re { n++ } END { print n + 0 }' <<<"$1"
}

# stub_longest OUTPUT: the number of lines of the longest stub in the captured
# output of a dry run (a stub runs from its `stub: would write` line up to the
# next `stub:` line, both left out).
stub_longest() {
	awk '/^stub: / { if (on && n > longest) longest = n; on = ($0 ~ /^stub: would write /); n = 0; next } on { n++ } END { if (on && n > longest) longest = n; print longest + 0 }' <<<"$1"
}

# stub_text_of OUTPUT [SLUG]: the stub in the captured output of a dry run: the
# lines after the `stub: would write` line of SLUG.md (of the first stub
# without SLUG) up to the next `stub:` line, without both.
stub_text_of() {
	local -a lines=()
	local i start=-1 pat='stub: would write *.md'
	if [[ -n "${2:-}" ]]; then pat="stub: would write */$2.md"; fi
	mapfile -t lines <<<"$1"
	for i in "${!lines[@]}"; do
		if [[ $start -lt 0 ]]; then
			# shellcheck disable=SC2053  # the pattern is meant to glob: any path, ending in the slug file
			if [[ "${lines[i]}" == $pat ]]; then start=$((i + 1)); fi
		elif [[ "${lines[i]}" == 'stub: '* ]]; then
			break
		fi
	done
	if [[ $start -lt 0 ]]; then return 0; fi
	printf '%s\n' "${lines[@]:start:i-start}"
}

# stub_there PATH: there when PATH exists, else gone.
stub_there() {
	if [[ -e "$1" ]]; then printf there; else printf gone; fi
}

# self_test_stub: a fixture fleet under the cache directory, the layout of the
# triage self-test. app imports go-retry and go-cqrs-lite, declares
# go-health-dashboard in STACK.md, fires the go-sse signal, has a weak go-appkit
# signal and an indirect require of go-idempotency, and carries four old
# reports in a git repository (a long one for go-etag with a verdict word, an
# ADOPTED one for go-birthday, one without a verdict for go-daemon, an alias
# file named server_timing for the httputil/server_timing entry); then the
# functions in-process and the sub-command through fixture_run.
self_test_stub() {
	local fx app libsdir bin old_commit short text text2 status=0 lib entry name i longest
	local bt=$'\x60' # a backtick, kept out of the source so no lint takes it for code
	local -a tagged=(go-retry:1.0.0 go-cqrs-lite:4.15.3 go-business-rules:2.2.1 go-etag:0.8.0 go-daemon:0.5.0 go-rating:1.2.0) files=()
	mkdir -p "$HOME/.cache/libs-sweep"
	fx="$(mktemp -d "${HOME}/.cache/libs-sweep/stub-fixture.XXXXXX")"
	# shellcheck disable=SC2034  # read by fixture_run and run_capture in common.sh
	SELF_TEST_LOG="$fx/run"
	# shellcheck disable=SC2034  # read by fixture_run in common.sh
	FIXTURE_HOME="$fx/home"
	root_dir="$fx/home/projects"
	project_dir=. issues=0 write=0
	app="$root_dir/app"
	libsdir="$app/docs/review/libs"
	bin="$fx/bin"
	mkdir -p "$bin" "$app/cmd/app" "$libsdir" "$fx/empty" "$fx/home/.cache/libs-dossier/go-daemon" "$fx/home/.cache/libs-dossier/go-rating" \
		"$root_dir/go-retry" "$root_dir/go-cqrs-lite" "$root_dir/go-business-rules" "$root_dir/go-etag" "$root_dir/go-daemon" "$root_dir/go-rating" "$root_dir/go-policy-dsl" \
		"$root_dir/httputil/server_timing"
	PATH="$bin:$PATH"
	# meta lists one library tagged lib; gh records its arguments and answers 3 for go-etag.
	printf '#!/usr/bin/env bash\ncat <<JSON\n{"fixture-lib": {"tags": ["lib"]}}\nJSON\n' >"$bin/meta"
	cat >"$bin/gh" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >'$fx/gh-args'
case "\$*" in *go-etag*) echo 3 ;; *) echo 0 ;; esac
EOF
	chmod +x "$bin/meta" "$bin/gh"
	# The library checkouts: a module line and a tag each; go-policy-dsl declares another owner, so its stub cannot validate.
	printf 'module github.com/larsartmann/go-retry\n\ngo 1.22\n' >"$root_dir/go-retry/go.mod"
	printf 'module github.com/larsartmann/go-cqrs-lite\n\ngo 1.22\n' >"$root_dir/go-cqrs-lite/go.mod"
	printf 'module github.com/LarsArtmann/go-business-rules/v2\n\ngo 1.22\n' >"$root_dir/go-business-rules/go.mod"
	printf 'module github.com/larsartmann/go-etag\n\ngo 1.22\n' >"$root_dir/go-etag/go.mod"
	printf 'module github.com/larsartmann/go-daemon\n\ngo 1.22\n' >"$root_dir/go-daemon/go.mod"
	printf 'module github.com/larsartmann/go-rating\n\ngo 1.22\n' >"$root_dir/go-rating/go.mod"
	printf 'module example.com/go-policy-dsl\n\ngo 1.22\n' >"$root_dir/go-policy-dsl/go.mod"
	printf 'module github.com/larsartmann/httputil/server_timing\n\ngo 1.22\n' >"$root_dir/httputil/server_timing/go.mod"
	for entry in "${tagged[@]}"; do
		name="${entry%%:*}"
		git -c init.defaultBranch=main init -q "$root_dir/$name"
		triage_fixture_tag "$root_dir/$name" "v${entry##*:}"
	done
	cat >"$app/go.mod" <<'EOF'
module github.com/LarsArtmann/app

go 1.22

require (
	github.com/larsartmann/go-retry v0.9.0
	github.com/larsartmann/go-cqrs-lite v4.15.3
	github.com/larsartmann/go-idempotency v0.6.0 // indirect
)
EOF
	printf 'package main\n\nimport (\n\t"github.com/LarsArtmann/go-retry"\n\t"github.com/LarsArtmann/go-cqrs-lite"\n)\n\nfunc main() { retry.Do(nil) }\n' >"$app/cmd/app/main.go"
	{
		printf 'package main\n\n'
		for i in 1 2 3 4 5 6; do printf '// text/event-stream update %d\n' "$i"; done
	} >"$app/cmd/app/events.go"
	printf 'package main\n\n// http.Server{ on loopback\n' >"$app/cmd/app/server.go"
	printf '# STACK\n\n## Chosen foundation\n\n| Category | Choice | Why |\n| --- | --- | --- |\n| Status page | go-health-dashboard v0.1.0 | one operator |\n' >"$app/STACK.md"
	# Four old reports, one commit: the reason of go-etag ends before its issue URL; the one of server_timing holds an ampersand, a pipe and a second dash.
	{
		printf '# go-etag -- adoption review for app\n\n> Review date: 2026-11-10, module github.com/larsartmann/go-etag\n'
		printf '> Verdict: **NOT-ADOPTED** \xe2\x80\x94 app serves nothing large, so no validator pays off. The follow-up question is https://github.com/LarsArtmann/go-etag/issues/12.\n\n## What the library is\n\nETag middleware.\n'
	} >"$libsdir/go-etag.md"
	printf '# go-birthday -- adoption review for app\n\n> Verdict: **ADOPTED** \xe2\x80\x94 the birth date parsing is worth it.\n' >"$libsdir/go-birthday.md"
	printf '# server_timing -- adoption review for app\n\n> Verdict: **SKIP** \xe2\x80\x94 app serves no HTML & registers no HTTP route (a|b) \xe2\x80\x94 nothing else.\n' >"$libsdir/server_timing.md"
	printf '# go-daemon -- adoption review for app\n\nNo unix socket in app, see https://github.com/LarsArtmann/go-daemon/issues/3 and https://github.com/LarsArtmann/go-daemon/issues/4.\n' >"$libsdir/go-daemon.md"
	git -c init.defaultBranch=main init -q "$app"
	stub_fixture_git "$app" add -A
	stub_fixture_git "$app" commit -q -m 'the old reports'
	old_commit="$(stub_fixture_git "$app" log -1 --format=%H -- docs/review/libs/go-etag.md)"
	short="${old_commit:0:7}"
	printf '## Open issues\n\n- one\n- two\n' >"$fx/home/.cache/libs-dossier/go-daemon/v0.5.0.md"
	printf '## Open issues\n\n_None open._\n' >"$fx/home/.cache/libs-dossier/go-rating/v1.2.0.md"

	assert_eq 'report_aliases: the old names of the server_timing slug' $'server_timing\nserver-timing\nhttputil-server_timing' "$(report_aliases httputil-server-timing)"
	assert_eq 'report_aliases: endpoints belongs to httputil-endpoints' endpoints "$(report_aliases httputil-endpoints)"
	assert_eq 'report_aliases: a slug without an alias names nothing' '' "$(report_aliases go-retry)"
	assert_eq 'stub_fill: every placeholder, inside quotes too; the value is literal' $'a: "p|q\\1&"\nb \\1 & p|q\\1&' "$(stub_fill $'a: "{{X}}"\nb \\1 & {{X}}' X $'p|q\\1&')"
	assert_eq 'stub_module: the module line of the checkout, whatever its case' github.com/LarsArtmann/go-business-rules/v2 "$(stub_module go-business-rules)"
	assert_eq 'stub_module: without a checkout the default path' github.com/larsartmann/go-htmx "$(stub_module go-htmx)"
	assert_eq 'gfm_cell: a pipe in a table cell is escaped; an ampersand and a backslash stay' 'rg -n -e (y\|ies) a & b \1' "$(gfm_cell 'rg -n -e (y|ies) a & b \1')"
	assert_eq 'gfm_cell: text without a pipe is unchanged' 'a & b' "$(gfm_cell 'a & b')"
	assert_eq 'stub_carry: a verdict word, the sentence after it, the issue URLs' $'NOT-ADOPTED\napp serves nothing large, so no validator pays off.\nhttps://github.com/LarsArtmann/go-etag/issues/12' "$(stub_carry "$libsdir/go-etag.md")"
	assert_eq 'stub_carry: SKIP is a verdict word; its sentence keeps the ampersand and the pipe, an em dash inside it becomes a comma' $'SKIP\napp serves no HTML & registers no HTTP route (a|b), nothing else.\nno issue cited' "$(stub_carry "$libsdir/server_timing.md")"
	printf '# go-x -- adoption review for app\n\n> Verdict: **ADOPT-LATER** \xe2\x80\x94 keep the option \xe2\x80\x94 revisit in Q2.\n' >"$fx/legacy-later.md"
	assert_eq 'stub_carry: a word that is no verdict stays in the sentence, both dashes become commas' $'no verdict word\nADOPT-LATER, keep the option, revisit in Q2.\nno issue cited' "$(stub_carry "$fx/legacy-later.md")"
	assert_eq 'stub_carry: a report without a verdict carries its issue URLs' $'no verdict word\nno reason sentence\nhttps://github.com/LarsArtmann/go-daemon/issues/3, https://github.com/LarsArtmann/go-daemon/issues/4' "$(stub_carry "$libsdir/go-daemon.md")"
	fixture_report "$fx/tier-a.md" A github.com/larsartmann/go-retry
	assert_eq 'stub_carry: a verdict in the frontmatter, the reason after the header' $'ADOPTED\ntier: not read after the closing line\nno issue cited' "$(stub_carry "$fx/tier-a.md")"

	assert_exit 'stub: a dry run of the project, one conflict among the tier C libraries, exits 1' 1 fixture_run stub "$app"
	assert_has 'stub: the conflict line' "$CAPTURED" 'go-birthday: previous verdict ADOPTED conflicts with the import fact (not imported), review by hand'
	assert_has 'stub: the summary line' "$CAPTURED" "stub: 30 stub(s) for $app (dry run; --write writes them)"
	assert_eq 'stub: one would-write line per stub' 30 "$(stub_count "$CAPTURED" '^stub: would write ')"
	assert_eq 'stub: every stub opens and closes its header' 60 "$(stub_count "$CAPTURED" '^---$')"
	assert_eq 'stub: no placeholder in 30 stubs' 0 "$(stub_count "$CAPTURED" '[{][{]')"
	assert_eq 'stub: the longest stub of the dry run has 43 lines' 43 "$(stub_longest "$CAPTURED")"
	files=("$libsdir"/*)
	assert_eq 'stub: the dry run leaves the four old reports as they were' 4 "${#files[@]}"

	assert_exit 'stub --lib: a dry run of two libraries, one named twice, exits 0' 0 fixture_run stub "$app" --lib go-business-rules --lib go-htmx --lib go-htmx
	assert_has 'stub --lib: the summary counts the stubs' "$CAPTURED" "stub: 2 stub(s) for $app (dry run; --write writes them)"
	text="$(stub_text_of "$CAPTURED" go-business-rules)"
	assert_eq 'stub: 39 lines without a previous report' 39 "$(printf '%s\n' "$text" | wc -l)"
	assert_eq 'stub: starts with the --- line' '---' "${text%%$'\n'*}"
	assert_has 'stub: the module line of the checkout and its slug, in the quoted values of the template' "$text" $'\nmodule: "github.com/LarsArtmann/go-business-rules/v2"\nslug: "go-business-rules"\n'
	assert_has 'stub: the newest tag' "$text" $'\nlib_tag: "v2.2.1"\n'
	assert_has 'stub: the absence command and its result' "$text" "| Not imported | ${bt}rg -n -i -F -e 'github.com/larsartmann/go-business-rules' --glob '*.go' --glob 'go.mod' .${bt} | no import in 3 Go files and 1 go.mod files |"
	assert_has 'stub: the signal command with the pattern of the table, its pipes escaped for the cell, and no match' "$text" "| No signal | ${bt}rg -n -e '(?i)(validat(e\|ion))\w*.{0,40}\bwarn\|warn\w*.{0,40}validat(e\|ion)' --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' .${bt}  | no match  |"
	assert_has 'stub: the flip trigger' "$text" 'Validation needs more than pass/fail'
	assert_has 'stub: the sentence of the template carries the concern of the adopt-when row' "$text" $'\nNothing in this project needs Severity-aware validation (error, warning, info) behind one rule builder with a typed result, and nothing hand-writes it.\n'
	assert_has 'stub: the Covered by cell of the row' "$text" "Covered by: cqrs-htmx ${bt}ValidateCommand${bt} (pass/fail only)."
	assert_has 'stub: open issues not checked names the command' "$text" "not checked (run: libs.sh brief $app --lib go-business-rules)"
	assert_eq 'stub: no comment line of the template and no placeholder left' 0 "$(($(stub_count "$text" '^# (lib_tag|review_of|supersedes)') + $(stub_count "$text" '[{][{]')))"
	# The second stub and the stderr of the run are read before the next run_capture replaces them.
	text2="$(stub_text_of "$CAPTURED" go-htmx)"
	assert_has 'stub: a library without a checkout says lib_tag none' "$text2" $'\nlib_tag: "none"\n'
	assert_has 'stub: the missing checkout is a notice on stderr' "$CAPTURED_ERR" "go-htmx: 'not checked out' is not a semver tag"
	printf '%s\n' "$text" >"$fx/go-business-rules.md"
	PROBLEMS=()
	assert_exit 'validate_report: the stub is a valid tier C report' 0 validate_report "$fx/go-business-rules.md"
	assert_eq 'validate_report: without a problem' 0 "${#PROBLEMS[@]}"

	assert_exit 'stub --lib go-appkit: a weak signal stays tier C' 0 fixture_run stub "$app" --lib go-appkit
	assert_has 'stub: the weak signal names its counts and its first site; the pipe of its pattern is escaped in the cell' "$CAPTURED" "| Weak signal (stays tier C) | ${bt}rg -n -e 'http\.Server\{\|signal\.NotifyContext\(' --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' .${bt}  | weak signal: 1 file(s), 1 line(s), below 2 files or 5 lines: cmd/app/server.go:3  |"
	assert_exit 'stub --lib go-idempotency: covered by an imported library, an indirect require' 0 fixture_run stub "$app" --lib go-idempotency
	assert_has 'stub: a covered library runs its pattern and names the cover' "$CAPTURED" '| Signal, covered |'
	assert_has 'stub: the result cell of a covered library' "$CAPTURED" '| 0 file(s), 0 line(s); covered by go-cqrs-lite  |'
	assert_has 'stub: an indirect require line is named' "$CAPTURED" 'no import in 3 Go files and 1 go.mod files; indirect require only (go.mod:8) |'

	assert_exit 'stub --lib: five libraries without a stub exit 1' 1 fixture_run stub "$app" --lib go-retry --lib go-sse --lib go-health-dashboard --lib fixture-lib --lib nope
	assert_has 'stub: an imported library gets a full report' "$CAPTURED" 'go-retry: imported (tier A: a full report with the coverage ledger, not a stub)'
	assert_has 'stub: a firing signal names the tier B way' "$CAPTURED" "go-sse: signal fires: 1 files, 6 lines (tier B: a sub-agent writes the adoption case, not a stub); run: libs.sh brief $app --lib go-sse"
	assert_has 'stub: a declared library is tier B too' "$CAPTURED" 'go-health-dashboard: declared in STACK.md, not imported (drift) (tier B: a sub-agent writes the adoption case, not a stub)'
	assert_has 'stub: a library outside the sweep set' "$CAPTURED" 'fixture-lib: outside the sweep set (tier -: an index line only), no stub'
	assert_has 'stub: a name the triage does not know' "$CAPTURED" "nope: not a library of the triage of this project, no stub; the candidates are in: libs.sh triage $app"
	assert_has 'stub: five refusals, no stub' "$CAPTURED" "stub: 0 stub(s) for $app (dry run; --write writes them)"
	assert_exit 'stub --lib ... --write: a refusal with --write exits 1' 1 fixture_run stub "$app" --lib go-retry --lib go-sse --write
	assert_eq 'stub --lib ... --write: a refusal writes nothing' 'gone gone' "$(stub_there "$libsdir/go-retry.md") $(stub_there "$libsdir/go-sse.md")"

	assert_exit 'stub --lib go-etag: an old report is carried forward' 0 fixture_run stub "$app" --lib go-etag
	assert_has 'stub: supersedes holds the commit of the old report' "$CAPTURED" "supersedes: \"$old_commit\""
	assert_has 'stub: the carried lines end the section Why this project does not use it' "$CAPTURED" $'\n\n- Previous report ('"$short"$'): NOT-ADOPTED; app serves nothing large, so no validator pays off.\n- Issues cited: https://github.com/LarsArtmann/go-etag/issues/12\n\n## Evidence'
	text="$(stub_text_of "$CAPTURED" go-etag)"
	assert_eq 'stub: 43 lines with a supersedes commit and the two carried lines' 43 "$(printf '%s\n' "$text" | wc -l)"
	assert_eq 'stub: the separate section of the first draft is gone' 0 "$(stub_count "$text" '^## What the previous report said$')"
	printf '%s\n' "$text" >"$fx/go-etag.md"
	assert_exit 'validate_report: the stub with supersedes is valid' 0 validate_report "$fx/go-etag.md"

	assert_exit 'stub --issues: exit 0' 0 fixture_run stub "$app" --lib go-etag --issues
	assert_has 'stub --issues: the count GitHub reported' "$CAPTURED" '3 open: https://github.com/LarsArtmann/go-etag/issues'
	assert_eq 'stub --issues: the gh call' 'issue list -R LarsArtmann/go-etag --state open --limit 100 --json number --jq length' "$(cat "$fx/gh-args")"
	assert_exit 'stub --issues: zero open issues' 0 fixture_run stub "$app" --lib go-daemon --issues
	assert_has 'stub --issues: zero is none' "$CAPTURED" 'none: https://github.com/LarsArtmann/go-daemon/issues'
	assert_exit 'stub --lib: the dossier cache answers without --issues' 0 fixture_run stub "$app" --lib go-daemon --lib go-rating
	assert_has 'stub: the items of the dossier list' "$CAPTURED" '2 open: https://github.com/LarsArtmann/go-daemon/issues'
	assert_has 'stub: an empty dossier list is none' "$CAPTURED" 'none: https://github.com/LarsArtmann/go-rating/issues'

	assert_exit 'stub --write: an old ADOPTED for a library that is not imported exits 1' 1 fixture_run stub "$app" --lib go-birthday --write
	assert_has 'stub --write: the conflict line' "$CAPTURED" 'go-birthday: previous verdict ADOPTED conflicts with the import fact (not imported), review by hand'
	assert_has 'stub --write: the go-etag report is untouched by the conflict' "$(cat "$libsdir/go-etag.md")" '# go-etag -- adoption review for app'
	assert_has 'stub --write: the conflicting report is untouched' "$(cat "$libsdir/go-birthday.md")" '> Verdict: **ADOPTED**'

	assert_exit 'stub --write: two stubs are written and validate' 0 fixture_run stub "$app" --lib go-business-rules --lib go-etag --write
	assert_eq 'stub --write: one written line per file, then the summary' "stub: written $app/docs/review/libs/go-business-rules.md"$'\n'"stub: written $app/docs/review/libs/go-etag.md"$'\n'"stub: 2 stub(s) written for $app" "$CAPTURED"
	assert_exit 'check: the written stubs pass the sub-command' 0 fixture_run check "$app"
	assert_eq 'check: two valid stubs, the other old files are legacy' 'valid: 2, invalid: 0, legacy: 3' "$CAPTURED"
	text="$(stub_fixture_git "$app" show HEAD:docs/review/libs/go-etag.md)"
	assert_eq 'stub --write: the old body stays in the git history' '# go-etag -- adoption review for app' "${text%%$'\n'*}"
	assert_exit 'stub --write: a stub that does not validate exits 1' 1 fixture_run stub "$app" --lib go-policy-dsl --write
	assert_has 'stub --write: the file is written before the validation' "$CAPTURED" "stub: written $app/docs/review/libs/example.com-go-policy-dsl.md"
	assert_has 'stub --write: the problem of the stub is printed' "$CAPTURED" "$app/docs/review/libs/example.com-go-policy-dsl.md:3: module must start with github.com/ and contain no space (got 'example.com/go-policy-dsl')"
	assert_has 'stub --write: the summary comes last' "$CAPTURED" "stub: 1 stub(s) written for $app"

	# The alias file name: httputil/server_timing is not one of the 32 named
	# libraries, so the triage never makes it a candidate; the step of one
	# library runs in-process with its facts set by hand. slug_of turns the
	# underscore of the module into a dash, so the stub gets the canonical name.
	load_adopt_when
	lib='httputil/server_timing'
	# shellcheck disable=SC2004  # T_TIER and the AW_* arrays are associative, declared in lib/triage.sh
	T_TIER[$lib]=C T_REASON[$lib]='not imported, no signal pattern, not declared' T_TAG[$lib]=v1.0.3 T_SIG_FILES[$lib]='' T_SIG_LINES[$lib]=0
	# shellcheck disable=SC2004  # same
	AW_CONCERN[$lib]='W3C Server-Timing response headers' AW_PATTERN[$lib]='servertiming|server_timing' AW_ADOPT[$lib]='A handler latency question appears' AW_NEVER[$lib]='No HTTP response is served & no header is timed' AW_COVERED[$lib]=None
	project_dir="$app" write=1 STUB_WRITTEN=()
	stub_counts
	stub_library "$lib" >"$fx/alias.txt" || status=$?
	write=0
	assert_eq 'stub_library: an alias file name is renamed, then the stub is written' 0 "$status"
	assert_eq 'stub_library: the rename line, the written line' 'stub: renamed docs/review/libs/server_timing.md to docs/review/libs/httputil-server-timing.md (git mv keeps the history)'$'\n'"stub: written $app/docs/review/libs/httputil-server-timing.md" "$(cat "$fx/alias.txt")"
	assert_has 'stub_library: git holds the rename in its index' "$(stub_fixture_git "$app" status --porcelain)" 'docs/review/libs/server_timing.md -> docs/review/libs/httputil-server-timing.md'
	assert_eq 'stub_library: the alias file is gone, the canonical file is there' 'gone there' "$(stub_there "$libsdir/server_timing.md") $(stub_there "$libsdir/httputil-server-timing.md")"
	text="$(cat "$libsdir/httputil-server-timing.md")"
	assert_has 'stub_library: the commit of the alias file' "$text" "supersedes: \"$old_commit\""
	assert_has 'stub_library: module and slug of the sub-module, the canonical file name' "$text" $'\nmodule: "github.com/larsartmann/httputil/server_timing"\nslug: "httputil-server-timing"\n'
	assert_has 'stub_library: the carried line reads SKIP with the old sentence; its pipe stays bare outside a table cell, its ampersand stays, its inner dash is a comma' "$text" $'\n- Previous report ('"$short"$'): SKIP; app serves no HTML & registers no HTTP route (a|b), nothing else.\n'
	assert_eq 'stub_library: no issues line without an issue URL' 0 "$(stub_count "$text" '^- Issues cited')"
	assert_has 'stub_library: a signal pattern with a pipe is escaped in the cell' "$text" "| No signal | ${bt}rg -n -e 'servertiming\|server_timing' --glob '*.go' --glob '!**/vendor/**' --glob '!**/*_test.go' .${bt}  | no match  |"
	assert_has 'stub_library: an ampersand in a paragraph of the table stays' "$text" 'Never when: No HTTP response is served & no header is timed.'
	assert_has 'stub_library: a Covered by cell that says None' "$text" 'Covered by: nothing first-party.'
	assert_exit 'validate_report: the renamed stub is valid' 0 validate_report "$libsdir/httputil-server-timing.md"
	# Without an adopt-when row (a sub-module entry) the concern is empty: the sentence names the module instead.
	lib='go-appkit/appshell'
	# shellcheck disable=SC2004  # same
	T_TIER[$lib]=C AW_CONCERN[$lib]='' AW_ADOPT[$lib]='' AW_NEVER[$lib]='' AW_COVERED[$lib]=''
	text="$(stub_render "$lib" 'github.com/larsartmann/go-appkit/appshell' go-appkit-appshell v0.2.0 '' '')"
	assert_has 'stub_render: without an adopt-when row the sentence names the module' "$text" $'\nNothing in this project needs what `github.com/larsartmann/go-appkit/appshell` offers, and nothing hand-writes it.\n'
	assert_eq 'stub_render: the sentence never starts with a blank' 0 "$(stub_count "$text" '^Nothing in this project needs ,')"
	# The rename committed as it stands (the index holds the old body under the new name) keeps the history: git log --follow walks through it to the old commit. A commit of the rename together with the new body is a delete plus an add for git, and the walk stops there.
	stub_fixture_git "$app" commit -q -m 'the rename'
	text="$(stub_fixture_git "$app" log --follow --format=%H -- docs/review/libs/httputil-server-timing.md)"
	assert_eq 'stub_library: git log --follow walks through the rename, two commits' 2 "$(stub_count "$text" '^[0-9a-f]{40}$')"
	assert_has 'stub_library: the walk ends at the old commit' "$text" "$old_commit"
	longest=0
	for entry in "$libsdir"/*.md; do
		n=$(wc -l <"$entry")
		if [[ "$n" -gt "$longest" ]]; then longest=$n; fi
	done
	assert_eq 'stub: every written stub stays at or below 44 lines, the longest has 43' 43 "$longest"
	assert_exit 'check: the invalid go-policy-dsl stub makes the project exit 1' 1 fixture_run check "$app"
	assert_has 'check: three valid, one invalid, two legacy' "$CAPTURED" 'valid: 3, invalid: 1, legacy: 2'

	# A re-stub: the files on disk are stubs of the contract, two of them without a commit.
	assert_exit 'stub --write: a re-stub replaces written stubs, also ones without a commit' 0 fixture_run stub "$app" --lib go-etag --lib go-business-rules --write
	assert_eq 'stub --write: the re-stub writes the two files again' "stub: written $app/docs/review/libs/go-etag.md"$'\n'"stub: written $app/docs/review/libs/go-business-rules.md"$'\n'"stub: 2 stub(s) written for $app" "$CAPTURED"
	text="$(cat "$libsdir/go-etag.md")"
	assert_eq 'stub --write: a re-stub carries no previous report line and no issues line' 0 "$(stub_count "$text" '^- (Previous report|Issues cited)')"
	assert_has 'stub --write: a re-stub keeps supersedes at the commit of the report the chain started from' "$text" "supersedes: \"$old_commit\""
	assert_eq 'stub --write: a re-stub with supersedes has 40 lines' 40 "$(wc -l <"$libsdir/go-etag.md")"
	text="$(cat "$libsdir/go-business-rules.md")"
	assert_eq 'stub --write: a re-stub of a stub without supersedes has 39 lines and no key' '39 0' "$(wc -l <"$libsdir/go-business-rules.md") $(stub_count "$text" '^supersedes:')"
	assert_exit 'check: the re-stubs pass the sub-command' 1 fixture_run check "$app"
	assert_has 'check: still three valid, one invalid, two legacy' "$CAPTURED" 'valid: 3, invalid: 1, legacy: 2'
	# The guard stays for an old report that is no stub and has no commit.
	printf '# go-rating -- adoption review for app\n\nNo verdict here, the body must survive.\n' >"$libsdir/go-rating.md"
	assert_exit 'stub --write: an old report without a commit is not overwritten, exit 1' 1 fixture_run stub "$app" --lib go-rating --write
	assert_has 'stub --write: the guard names the report and the way out' "$CAPTURED" 'go-rating: the old report docs/review/libs/go-rating.md has no commit in this project, so nothing would keep its body; commit it or move it away by hand, then run stub --write again'
	assert_has 'stub --write: the body of the report is still there' "$(cat "$libsdir/go-rating.md")" 'the body must survive'
	assert_exit 'stub: the dry run names the coming refusal' 0 fixture_run stub "$app" --lib go-rating
	assert_has 'stub: the refusal notice of the dry run' "$CAPTURED" 'stub: --write refuses go-rating: the old report docs/review/libs/go-rating.md has no commit in this project'

	assert_exit 'stub --write: a directory without go.mod exits 0' 0 fixture_run stub "$fx/empty" --write
	assert_eq 'stub --write: the no-module line, nothing else' "$fx/empty: no Go module, nothing to sweep" "$CAPTURED"
	assert_eq 'stub --write: nothing is created' gone "$(stub_there "$fx/empty/docs")"
	assert_exit 'stub: a directory that does not exist exits 1' 1 fixture_run stub "$fx/missing"
	assert_exit 'stub --json: a flag of another sub-command is a usage error' 2 fixture_run stub "$app" --json
	[[ "$ASSERT_FAILED" -eq 0 ]]
}
