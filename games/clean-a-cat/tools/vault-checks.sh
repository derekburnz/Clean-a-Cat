#!/usr/bin/env bash
# vault-checks.sh: the lines of library/vault/checks.md that a script can catch (issue 3257). A miss fails here, in
# prepush and on the pull request, with a message naming the fix, so no thread or reviewer has to remember the line.
# It reads only the files a change touches, between two commits, straight from git (never the working folder):
#
#   bash games/clean-a-cat/tools/vault-checks.sh               # the branch against its merge base with origin/main
#   bash games/clean-a-cat/tools/vault-checks.sh BASE [HEAD]   # any two commits (CI: the pull request's merge commit
#                                                              # against its first parent; tests: an old miss)
#   bash games/clean-a-cat/tools/vault-checks.sh --selftest    # builds small repos with each miss and each right
#                                                              # change and checks the verdicts
#
# The checks (each names its vault page under library/vault/recurring/):
#   stray     a new file with a scratch name (tmp-, scratch, .orig, .rej, .bak)             stray-or-cut-files
#   vendored  any change under src/server/Vendor/                                           stray-or-cut-files
#   cut       a changed code file that ends mid line (no newline at its end), or a
#             changed Luau file that ends in a comment (a write that stopped early)         stray-or-cut-files
#   switch    a new src/shared/LiveFlagSwitches/<key>.luau without docs/growth/go-live/<key>.md;
#             a key added to the closed lists in LiveFlags.luau                             switch-rules-missed
#   scene     a new Luau file under src/client/UI/ in a change that adds or changes no
#             UI gate scene                                                                 new-screen-no-gate-scene
# One warning, never a failure: a new switch whose key no code-map line names (12 of the 110 pull requests merged
# before this check had none, so it starts as a warning; on GitHub it shows as a notice on the pull request).
#
# A change that is right although a check says no (a real vendor update, a UI helper that draws nothing, a window an
# existing scene already draws) adds one line to tools/vault-checks-allow.txt in the same pull request:
# "<check> <path> <reason>". Review-QA reads the reason. Exit codes: 0 pass, 1 a check failed, 2 bad usage or git
# could not answer.
set -euo pipefail

GAME_REL=games/clean-a-cat
SWITCH_DIR=$GAME_REL/src/shared/LiveFlagSwitches
FLAGS_FILE=$GAME_REL/src/shared/LiveFlags.luau
VENDOR_DIR=$GAME_REL/src/server/Vendor
UI_DIR=$GAME_REL/src/client/UI
SCENE_DIR=$GAME_REL/tools/cloudcheck/uigate-scenes
ALLOW_FILE=$GAME_REL/tools/vault-checks-allow.txt
GOLIVE_DIR=docs/growth/go-live
CODEMAP_DIR=library/_shared/code-map
CODEMAP_FILE=library/_shared/code-map.md
# code files whose last line must end with a newline (documents are left alone: a cut document breaks nothing)
CUT_EXT='\.(luau|lua|json|sh|mjs|js|py|yml|yaml|toml|ps1)$'
STRAY_NAME='^(tmp[-_.].*|scratch.*|.*\.(orig|rej|bak|swp)|.*~)$'

run_checks() { # BASE HEAD: prints each miss, returns 1 when there is one
	local base=$1 head=$2 fails=0 status path name key allow=""
	allow=$(git show "$head:$ALLOW_FILE" 2>/dev/null | grep -v '^[[:space:]]*#' || true)
	allowed() { # check path
		printf '%s\n' "$allow" | awk -v c="$1" -v p="$2" '$1 == c && $2 == p && NF >= 3 { ok = 1 } END { exit ok ? 0 : 1 }'
	}
	miss() { # check path message
		if allowed "$1" "$2"; then
			echo "allowed ($1): $2"
			return 0
		fi
		echo "FAIL ($1): $3"
		fails=$((fails + 1))
	}
	warn() { # path message: said, never a failure; GitHub shows it on the pull request
		echo "WARNING: $2"
		if [ -n "${GITHUB_ACTIONS:-}" ]; then
			echo "::warning file=$1::$2"
		fi
	}
	last_line() { git show "$head:$1" | grep -v '^[[:space:]]*$' | tail -n 1; }

	local changed scene_touched=0 new_ui=()
	# A = added, M = changed, R = renamed (the new path counts as changed, not as new). Deleted files need no check.
	changed=$(git diff --name-status --no-renames --diff-filter=AM "$base" "$head")
	if printf '%s\n' "$changed" | grep -q "	$SCENE_DIR/"; then
		scene_touched=1
	fi

	while IFS=$'\t' read -r status path; do
		[ -n "$path" ] || continue
		name=${path##*/}

		if [ "$status" = A ] && printf '%s\n' "$name" | grep -qE "$STRAY_NAME"; then
			miss stray "$path" "$path looks like a scratch file. Fix: git rm it (keep scratch work in /tmp), or rename it if it is real."
		fi

		case "$path" in
		"$VENDOR_DIR"/*)
			miss vendored "$path" "$path is a vendored file and must not change. Fix: git checkout origin/main -- '$path' (StyLua runs only from $GAME_REL with --respect-ignores)."
			continue
			;;
		esac

		if printf '%s\n' "$path" | grep -qE "$CUT_EXT"; then
			if [ -n "$(git show "$head:$path" | tail -c 1)" ]; then
				miss cut "$path" "$path ends mid line (no newline at its end), as a write that stopped early does. Fix: open it, finish it, end the last line."
			elif [ "${path##*.}" = luau ] && case "$path" in "$GAME_REL"/src/*) true ;; *) false ;; esac &&
				last_line "$path" | grep -qE '^[[:space:]]*--'; then
				miss cut "$path" "$path ends in a comment, as a write that stopped early does. Fix: open it and finish it (a module ends with its return)."
			fi
		fi

		if [ "$status" = A ]; then
			case "$path" in
			"$SWITCH_DIR"/*.luau)
				key=${name%.luau}
				if ! git cat-file -e "$head:$GOLIVE_DIR/$key.md" 2>/dev/null; then
					miss switch "$path" "switch $key has no go-live line. Fix: add $GOLIVE_DIR/$key.md (copy $GOLIVE_DIR/exampleFeature.md: key, issue, what it needs, when it may go live)."
				fi
				if ! git grep -qwF -e "$key" "$head" -- "$CODEMAP_DIR" "$CODEMAP_FILE" 2>/dev/null; then
					warn "$path" "switch $key has no code-map line. Add a file $CODEMAP_DIR/<feature>.md with one line naming $key and the files of the feature (or add $key to the feature's line there)."
				fi
				;;
			"$UI_DIR"/*.luau)
				new_ui+=("$path")
				;;
			esac
		fi
	done <<<"$changed"

	# the closed lists (issue 2246): no key may be added to KEYS or OFF_BY_DEFAULT in LiveFlags.luau
	if printf '%s\n' "$changed" | grep -q "	$FLAGS_FILE\$"; then
		local list before after
		for list in KEYS OFF_BY_DEFAULT; do
			before=$(list_keys "$base" "$list")
			after=$(list_keys "$head" "$list")
			key=$(comm -13 <(printf '%s\n' "$before") <(printf '%s\n' "$after") | head -n 3 | tr '\n' ' ')
			if [ -n "${key// /}" ]; then
				miss switch "$FLAGS_FILE" "LiveFlags.$list is a closed list and gained: $key. Fix: take the line out and add a file $SWITCH_DIR/<key>.luau instead (copy exampleFeature.luau)."
			fi
		done
	fi

	if [ "${#new_ui[@]}" -gt 0 ] && [ "$scene_touched" = 0 ]; then
		for path in "${new_ui[@]}"; do
			miss scene "$path" "$path is a new UI file and this change adds or changes no UI gate scene. Fix: add $SCENE_DIR/<Name>.luau drawing it with its switch on, at phone, tablet and desktop (copy a scene file there). A helper that draws nothing, or a piece an existing scene already draws: add the line 'scene $path <why>' to $ALLOW_FILE."
		done
	fi

	if [ "$fails" -gt 0 ]; then
		echo "Vault checks FAILED: $fails (the lines are in library/vault/checks.md). A change that is right all the same adds a line to $ALLOW_FILE."
		return 1
	fi
	echo "Vault checks passed ($(printf '%s\n' "$changed" | grep -c . || true) changed files read)."
}

# The keys of one closed list in LiveFlags.luau at a commit, sorted: the quoted names of KEYS, the `name = true`
# names of OFF_BY_DEFAULT. The list runs from its opening line to the first line that starts with "}".
list_keys() { # commit list
	git show "$1:$FLAGS_FILE" 2>/dev/null | awk -v list="$2" '
		$0 ~ "^LiveFlags\\." list " = \\{" { on = 1; next }
		on && /^\}/ { exit }
		on && match($0, /^\t"[A-Za-z0-9_]+"/) { print substr($0, 3, RLENGTH - 3); next }
		on && match($0, /^\t[A-Za-z0-9_]+ = true/) { print substr($0, 2, RLENGTH - 8) }
	' | sort -u
}

selftest() {
	local dir bad=0 n=0
	dir=$(mktemp -d)
	trap 'rm -rf "$dir"' RETURN
	git init -q "$dir"
	(
		cd "$dir"
		git config user.email selftest@example.invalid
		git config user.name selftest
		git config commit.gpgsign false
		mkdir -p "$SWITCH_DIR" "$VENDOR_DIR" "$UI_DIR" "$SCENE_DIR" "$GOLIVE_DIR" "$CODEMAP_DIR"
		printf 'LiveFlags.KEYS = {\n\t"oldKey", -- old\n}\n\nLiveFlags.OFF_BY_DEFAULT = {\n\toldKey = true,\n} :: { [string]: boolean }\nreturn LiveFlags\n' >"$FLAGS_FILE"
		printf 'return {}\n' >"$VENDOR_DIR/Lib.luau"
		printf 'return {}\n' >"$UI_DIR/OldWindow.luau"
		printf '# allow list\n' >"$ALLOW_FILE"
		git add -A && git commit -qm base
	)
	# each case: name, expected exit, the shell lines that make the change
	try() {
		local name=$1 want=$2 got=0 out
		n=$((n + 1))
		(
			cd "$dir"
			git checkout -q -B "case$n" "$(git rev-list --max-parents=0 HEAD)"
			mkdir -p "$SWITCH_DIR" "$VENDOR_DIR" "$UI_DIR" "$SCENE_DIR" "$GOLIVE_DIR" "$CODEMAP_DIR" # git keeps no empty folder
			eval "$3"
			git add -A && git commit -qm "$name"
		)
		out=$(cd "$dir" && run_checks "$(git -C "$dir" rev-list --max-parents=0 HEAD)" HEAD 2>&1) || got=$?
		if [ "$got" != "$want" ]; then
			echo "selftest FAILED: $name gave exit $got, expected $want"
			printf '%s\n' "$out" | sed 's/^/    /'
			bad=1
		fi
	}
	try "a plain change passes" 0 'printf "return { a = 1 }\n" >"$UI_DIR/OldWindow.luau"'
	try "a tmp- file fails" 1 'printf "x\n" >"$GAME_REL/tools/tmp-showme.mjs"'
	try "a vendored change fails" 1 'printf "return { 1 }\n" >"$VENDOR_DIR/Lib.luau"'
	try "an allowed vendored change passes" 0 'printf "return { 1 }\n" >"$VENDOR_DIR/Lib.luau"; printf "vendored %s update to 1.2 (issue 1)\n" "$VENDOR_DIR/Lib.luau" >>"$ALLOW_FILE"'
	try "a file cut mid line fails" 1 'printf "local a = 1\nlocal b =" >"$UI_DIR/OldWindow.luau"'
	try "a module ending in a comment fails" 1 'printf "local a = 1\n-- next: the part that\n" >"$UI_DIR/OldWindow.luau"'
	try "a switch with no go-live line fails" 1 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- New thing (newKey)\n" >"$CODEMAP_DIR/new-thing.md"'
	try "a switch with no code-map line only warns" 0 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"'
	try "a switch with both passes" 0 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"; printf -- "- New thing (newKey)\n" >"$CODEMAP_DIR/new-thing.md"'
	try "a key added to KEYS fails" 1 'sed -i.bak "s/^\t\"oldKey\", -- old$/\t\"oldKey\", -- old\n\t\"added\", -- new/" "$FLAGS_FILE"; rm -f "$FLAGS_FILE.bak"'
	try "a key added to OFF_BY_DEFAULT fails" 1 'sed -i.bak "s/^\toldKey = true,$/\toldKey = true,\n\tadded = true,/" "$FLAGS_FILE"; rm -f "$FLAGS_FILE.bak"'
	try "a comment changed in KEYS passes" 0 'sed -i.bak "s/-- old$/-- older/" "$FLAGS_FILE"; rm -f "$FLAGS_FILE.bak"'
	try "a new window with no scene fails" 1 'printf "return {}\n" >"$UI_DIR/GiftWindow.luau"'
	try "a new window with a scene passes" 0 'printf "return {}\n" >"$UI_DIR/GiftWindow.luau"; printf "return {}\n" >"$SCENE_DIR/GiftWindow.luau"'
	try "a new helper module with an allow line passes" 0 'printf "return {}\n" >"$UI_DIR/ButtonInk.luau"; printf "scene %s draws nothing by itself\n" "$UI_DIR/ButtonInk.luau" >>"$ALLOW_FILE"'
	try "an allow line with no reason does not count" 1 'printf "return {}\n" >"$UI_DIR/ButtonInk.luau"; printf "scene %s\n" "$UI_DIR/ButtonInk.luau" >>"$ALLOW_FILE"'
	if [ "$bad" != 0 ]; then
		return 1
	fi
	echo "vault-checks selftest passed ($n cases)."
}

case "${1:-}" in
--selftest)
	selftest
	exit $?
	;;
-h | --help)
	sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
	exit 0
	;;
esac

cd "$(git rev-parse --show-toplevel)"
HEAD_REF=${2:-HEAD}
if [ -n "${1:-}" ]; then
	BASE_REF=$1
else
	git rev-parse -q --verify origin/main >/dev/null || {
		echo "vault-checks: no origin/main here. Run: git fetch origin main" >&2
		exit 2
	}
	BASE_REF=$(git merge-base origin/main "$HEAD_REF")
fi
git rev-parse -q --verify "$BASE_REF^{commit}" >/dev/null && git rev-parse -q --verify "$HEAD_REF^{commit}" >/dev/null || {
	echo "vault-checks: cannot read $BASE_REF or $HEAD_REF." >&2
	exit 2
}
run_checks "$BASE_REF" "$HEAD_REF"
