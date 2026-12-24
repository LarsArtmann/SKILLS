# shellcheck shell=bash
# triage_fleet.sh: the fleet mode of triage (`triage --all [--root <dir>]`), sourced
# by scripts/libs.sh right after lib/triage.sh, whose constants, fact functions and
# private state it uses. One row per Go project directory under root_dir: imported,
# declared, fired, weak, drift and reports, ranked by imported plus fired, highest
# first. ONE import pass, one pass per signal pattern and one pass for the report
# files over the whole root: no rg per project, the facts are grouped in memory.
declare -g -- root_dir # the option state of common.sh, named so shellcheck reads this file alone

declare -g FLEET_DIR="${HOME}/.cache/libs-sweep/fleet" # the self-test redirects it
readonly -a SKIP_DIRS=(forks archived .bak research reports node_modules)
# Private fleet state: the projects; per project the other imported first-party
# modules, the signal lines and files per project and entry, the libraries STACK.md
# declares, the report files, the reports with a contract key.
declare -g -A TR_PROJ=() TR_EXTRA=() TR_SIG=() TR_SIGF=() TR_DECL_F=() TR_REP=() TR_CONTRACT=()
# The rows before the ranking (tab separated) and the seven totals.
declare -g -a TR_ROWS=() TR_F_TOTALS=()
# The entry of the signal pass, the date of the table, the root, the project count, the runtime in seconds.
declare -g -- TR_ENTRY='' TR_F_DATE='' TR_F_ROOT='' TR_F_COUNT=0 TR_F_SECONDS=0

# triage_fleet_reset: clears the private fleet state.
triage_fleet_reset() {
	TR_PROJ=() TR_EXTRA=() TR_SIG=() TR_SIGF=() TR_DECL_F=() TR_REP=() TR_CONTRACT=()
	TR_ROWS=() TR_F_TOTALS=(0 0 0 0 0 0 0)
	TR_ENTRY='' TR_F_DATE='' TR_F_ROOT='' TR_F_COUNT=0 TR_F_SECONDS=0
	return 0
}

# triage_skip NAME: exit 0 when a project directory of that name is skipped.
triage_skip() {
	local n
	for n in "${SKIP_DIRS[@]}"; do
		if [[ "$n" == "$1" ]]; then return 0; fi
	done
	return 1
}

# triage_prefix FILE ROOT: TR_PRE is the fleet project of FILE (its first directory
# under ROOT) or skip when FILE lies outside the fleet projects; empty when not in the fleet mode.
triage_prefix() {
	TR_PRE=''
	if [[ -n "$TR_F_ROOT" ]]; then
		TR_PRE="${1#"$2"/}"
		TR_PRE="${TR_PRE%%/*}"
		if [[ -z "${TR_PROJ[$TR_PRE]:-}" ]]; then TR_PRE=skip; fi
	fi
	return 0
}

# triage_fleet_signal PATTERN DIR...: ONE rg pass with per-file counts over the
# project directories: TR_SIG sums the matching lines, TR_SIGF the matching files,
# per fleet project and per entry TR_ENTRY.
triage_fleet_signal() {
	local pattern="$1" line n k
	shift
	while IFS= read -r line; do
		if [[ ! "$line" =~ $RG_COUNT_RE ]]; then continue; fi
		n="${BASH_REMATCH[2]}"
		triage_prefix "${BASH_REMATCH[1]}" "$TR_F_ROOT"
		if [[ "$TR_PRE" == skip ]]; then continue; fi
		k="$TR_PRE|$TR_ENTRY"
		TR_SIG[$k]=$((${TR_SIG[$k]:-0} + n))
		TR_SIGF[$k]=$((${TR_SIGF[$k]:-0} + 1))
	done < <(rg -c -e "$pattern" "$@" "${RG_GO[@]}" || true)
	return 0
}

# triage_fleet_table: the fleet table as a markdown file: the heading, the root line,
# the ranked rows and the totals line.
triage_fleet_table() {
	local rank=0 _score p imported declared fired weak drift reports contract n skip=''
	for n in "${SKIP_DIRS[@]}"; do skip+="${skip:+, }$n"; done
	printf '# Fleet triage %s\n\n' "$TR_F_DATE"
	printf 'Root: %s, %d Go project(s), directories named %s are skipped, %d s.\n\n' "$TR_F_ROOT" "$TR_F_COUNT" "$skip" "$TR_F_SECONDS"
	printf '| Rank | Project | Imported | Declared | Fired | Weak | Drift | Reports |\n| --- | --- | --- | --- | --- | --- | --- | --- |\n'
	while IFS=$'\t' read -r _score p imported declared fired weak drift reports contract; do
		rank=$((rank + 1))
		printf '| %d | %s | %d | %d | %d | %d | %d | %d (%d contract) |\n' "$rank" "$p" "$imported" "$declared" "$fired" "$weak" "$drift" "$reports" "$contract"
	done < <(printf '%s\n' "${TR_ROWS[@]}" | sort -t $'\t' -k1,1nr -k2,2)
	printf '\nfleet: %d project(s), imported %d, declared %d, fired %d, weak %d, drift %d, reports %d (%d contract), %d s\n' "$TR_F_COUNT" "${TR_F_TOTALS[0]}" "${TR_F_TOTALS[1]}" "${TR_F_TOTALS[2]}" "${TR_F_TOTALS[3]}" "${TR_F_TOTALS[4]}" "${TR_F_TOTALS[5]}" "${TR_F_TOTALS[6]}" "$TR_F_SECONDS"
	return 0
}

# triage_fleet: the projects are the directories under root_dir with a top-level
# go.mod, minus the names of SKIP_DIRS. Imported counts the libraries of the sweep
# set and the other first-party modules the project imports or directly requires (a
# require line marked indirect is no import); declared the libraries STACK.md names,
# drift those of them without an import; fired and weak the signals of the libraries
# that are neither imported nor declared nor covered; reports are the files under
# docs/review/libs/*.md, with the count of those that carry the contract key. A
# project that is itself a library is that library's own repository and imports
# nothing of it. The table is printed and written to FLEET_DIR/triage-<date>.md.
triage_fleet() {
	local root="${root_dir%/}" d p file lib entry key cover
	local n_imported n_declared n_fired n_weak n_drift n_files n_contract f l
	local -a dirs=() files=()
	local start=$SECONDS
	if [[ ! -d "$root" ]]; then
		printf 'triage: --root is not a directory: %s\n' "$root" >&2
		return 1
	fi
	triage_facts_reset
	triage_fleet_reset
	TR_F_ROOT="$root"
	for d in "$root"/*/; do
		d="${d%/}"
		p="${d##*/}"
		if triage_skip "$p"; then continue; fi
		if [[ ! -f "$d/go.mod" ]]; then continue; fi
		TR_PROJ[$p]=1
		dirs+=("$d")
	done
	TR_F_DATE="$(date +%F)"
	TR_F_COUNT=${#TR_PROJ[@]}
	if ((${#dirs[@]} > 0)); then
		for file in "$root"/*/go.mod "$root"/*/*/go.mod; do
			if [[ -f "$file" ]]; then files+=("$file"); fi
		done
		triage_gomods "$root" "${files[@]}"
		triage_scan_imports "$root" "${dirs[@]}"
		for entry in "${AW_ORDER[@]}"; do
			if [[ -n "${AW_PATTERN[$entry]}" && "${AW_PATTERN[$entry]}" != none ]]; then
				TR_ENTRY="$entry"
				triage_fleet_signal "${AW_PATTERN[$entry]}" "${dirs[@]}"
			fi
		done
		TR_ENTRY=''
		while IFS= read -r file; do
			triage_prefix "$file" "$root"
			if [[ "$TR_PRE" == skip ]]; then continue; fi
			TR_REP[$TR_PRE]=$((${TR_REP[$TR_PRE]:-0} + 1))
		done < <(rg --files "${dirs[@]}" --glob '**/docs/review/libs/*.md' || true)
		while IFS= read -r file; do
			triage_prefix "$file" "$root"
			if [[ "$TR_PRE" == skip ]]; then continue; fi
			TR_CONTRACT[$TR_PRE]=$((${TR_CONTRACT[$TR_PRE]:-0} + 1))
		done < <(rg -l -e '^contract: libs-report/' "${dirs[@]}" --glob '**/docs/review/libs/*.md' || true)
		for p in "${!TR_PROJ[@]}"; do
			while IFS= read -r lib; do
				if [[ -n "$lib" ]]; then TR_DECL_F["$p|$lib"]=1; fi
			done < <(triage_stack_names "$root/$p/STACK.md")
		done
		for p in "${!TR_PROJ[@]}"; do
			n_imported=${TR_EXTRA[$p]:-0} n_declared=0 n_fired=0 n_weak=0 n_drift=0
			for lib in "${KNOWN_LIBS[@]}"; do
				key="$p|$lib"
				if [[ -n "${TR_OWN[$key]:-}" ]]; then continue; fi
				if [[ -n "${TR_DECL_F[$key]:-}" ]]; then n_declared=$((n_declared + 1)); fi
				if [[ -n "${TR_IMP[$key]:-}" ]]; then
					n_imported=$((n_imported + 1))
					continue
				fi
				if [[ -n "${TR_DECL_F[$key]:-}" ]]; then
					n_drift=$((n_drift + 1))
					continue
				fi
				cover="$(triage_covered "$p" "$lib")"
				if [[ -n "$cover" ]]; then continue; fi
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
