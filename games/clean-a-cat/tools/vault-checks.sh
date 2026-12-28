#!/usr/bin/env bash
# vault-checks.sh: the lines of library/vault/checks.md that a script can catch (issue 3257). A miss fails here, in
# prepush and on the pull request, with a message naming the fix, so no thread or reviewer has to remember the line.
# It reads only the files a change touches, between two commits, straight from git (never the working folder):
#
#   bash games/clean-a-cat/tools/vault-checks.sh               # the branch against its merge base with origin/main
#   bash games/clean-a-cat/tools/vault-checks.sh BASE [HEAD]   # any two commits (CI: the pull request's merge commit
#                                                              # against its first parent; tests: an old miss)
#   bash games/clean-a-cat/tools/vault-checks.sh --body FILE BASE [HEAD]   # the same, plus the check of the pull
#                                                              # request's body in FILE (CI passes it; `screens` below)
#   bash games/clean-a-cat/tools/vault-checks.sh --proof [BASE HEAD]       # prints the change's proof code (issue 4538):
#                                                              # prepush.sh --screens prints it after a pass
#   bash games/clean-a-cat/tools/vault-checks.sh --selftest    # builds small repos with each miss and each right
#                                                              # change and checks the verdicts
#
# The checks (each names its vault page under library/vault/recurring/):
#   stray     a new file with a scratch name (tmp-, scratch, .orig, .rej, .bak)             stray-or-cut-files
#   vendored  any change under src/server/Vendor/                                           stray-or-cut-files
#   cut       a changed code file that ends mid line (no newline at its end), or a
#             changed Luau file that ends in a comment (a write that stopped early)         stray-or-cut-files
#   switch    a new src/shared/LiveFlagSwitches/<key>.luau without docs/growth/go-live/<key>.md
#             or with no code-map line naming the key; a key added to the closed lists
#             in LiveFlags.luau                                                             switch-rules-missed
#   scene     a new Luau file under src/client/UI/ in a change that adds or changes no
#             UI gate scene                                                                 new-screen-no-gate-scene
# Added by issue 4236 (these read only the lines a change adds, never what main already holds):
#   leak      an added line with the shape of a key or token, a private key, a Roblox
#             login cookie, a Roblox user id or profile link, or an email address.
#             The message names the file and the kind, never the value (logs are public)    public-repo-leaks
#   remote    a new name in src/shared/Remotes.luau that the server or the client side
#             never names (a name kept as a constant in a shared module counts as named)    state-not-carried
#   caller    a new module function (function Module.name or Module:name) under src/ that
#             no code line in src/, tools/ or tests/ names                                  state-not-carried
#   screens   a change under src/client/UI/ or src/client/Effects/ whose pull request body
#             has no "prepush --screens passed, proof <code>" line, or one whose code is of
#             another version of the change (issue 4538). Only with --body, so only on the
#             pull request check; prepush prints a reminder                                 full-check-missing
#   savekey   (issue 4249) a changed module under src/shared whose `clean` function gains a
#             key it did not name before: a server one build older rebuilds that table
#             without the key, so a once-ever mark kept there is wiped                      save-mark-in-cleaned-table
#   twice     (issue 4249) a Luau file under src/ that declares the same top-level
#             `local function` twice where it did not before: after a clean merge of two
#             changes the later one wins silently (PR 4155)                                 merge-conflicts-hot-files
#   trap      a pattern Review-QA met more than once: a gate scene that calls :Fire() on a
#             button signal (the stand-in signals have none, and the scene errors at every
#             size although CI is green)                                                    new-screen-no-gate-scene
# Added by issue 4598:
#   xray      an added code line that uses AdornShading.XRay or XRayShaded: reported to
#             turn iPhone and iPad screens black or pink and lock them up                   fix-did-not-hold
# Added by issue 4538:
#   proven    a new switch whose code-map line names no spec, gate scene or check that is
#             really there, and does not say "By eye: <how it was looked at>" either        fix-did-not-hold
# Added by issue 4607:
#   arrow     a client file that draws its own arrow without ArrowGateRules, shows one with no
#             answer to "can the player do it now, is it done", or gives an answer that is
#             always the same                                       areas/ui/traps/hud-join-and-flow
# Added by issue 4808:
#   decision  a change that adds an entry to docs/decisions.md, which is closed: each
#             decision is a file of its own in docs/decisions/                              merge-conflicts-hot-files
# The code-map line was a warning for one pull request (12 of the 110 merged before this check had none) and is a
# failure since Review-QA's call on PR 3276: prepush runs this first, so a thread sees it before any push.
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
FX_DIR=$GAME_REL/src/client/Effects
SRC_DIR=$GAME_REL/src
# what a screen check can see of a change: the client, and the shared rules it draws from (issue 4538)
PROOF_DIRS=("$SRC_DIR/client" "$SRC_DIR/shared")
REMOTES_FILE=$GAME_REL/src/shared/Remotes.luau
SCENE_DIR=$GAME_REL/tools/cloudcheck/uigate-scenes
ALLOW_FILE=$GAME_REL/tools/vault-checks-allow.txt
GOLIVE_DIR=docs/growth/go-live
CODEMAP_DIR=library/_shared/code-map
CODEMAP_FILE=library/_shared/code-map.md
DECISIONS_FILE=docs/decisions.md
# code files whose last line must end with a newline (documents are left alone: a cut document breaks nothing)
CUT_EXT='\.(luau|lua|json|sh|mjs|js|py|yml|yaml|toml|ps1)$'
STRAY_NAME='^(tmp[-_.].*|scratch.*|.*\.(orig|rej|bak|swp)|.*~)$'
# The pull request's body, when CI hands it over with --body (empty: no body check).
BODY_FILE=""
# leak: "<kind><TAB><extended regex>" per line, tried on each added line. Kinds whose regex ends in /i ignore case.
# Shapes only, picked so that the last 100 merges show none: a real one found here is taken out of the change AND
# rotated or reported, since the branch is already public once pushed.
LEAK_RULES=$(
	cat <<'RULES'
a key or token	(gh[pousr]_|github_pat_)[A-Za-z0-9_]{30,}|sk-ant-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|xox[baprs]-[A-Za-z0-9-]{10,}
a private key	-----BEGIN [A-Z ]*PRIVATE KEY-----
a Roblox login cookie	_\|WARNING:-DO-NOT-SHARE
a signed token	eyJ[A-Za-z0-9_-]{15,}\.eyJ[A-Za-z0-9_-]{15,}\.
a key or password written out	(api[_-]?key|secret|token|password|passwd)["']?[[:space:]]*[:=][[:space:]]*["'][A-Za-z0-9+/=_-]{24,}["']/i
a Roblox profile link	roblox\.com/users/[0-9]{4,}
a Roblox user id	user_?id["']?[[:space:]]*(==|~=|=|:)[[:space:]]*["']?[0-9]{6,}/i
an email address	[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.(com|net|org|io|gg|dev|co|me)([^A-Za-z0-9.-]|$)
RULES
)
# email addresses that are nobody's: commit trailers, examples, GitHub's own
LEAK_EMAIL_OK='@(example\.|users\.noreply\.github\.com|noreply\.|[A-Za-z0-9.-]*\.invalid)|noreply@|git@github\.com'

# The proof code of a change (issue 4538): 12 characters worked out from its own added and removed lines under
# PROOF_DIRS. A screen check that passed prints it, the pull request body carries it, and the pull request check works
# it out again: any code changed after the check gives another code. Line numbers, blank lines and lines that are only
# a comment do not count, and neither does main merged in (its lines are on both sides), so none of these asks for a
# new run. Empty when nothing is left to prove.
proof_code() { # BASE HEAD
	local lines
	if ! lines=$(set -o pipefail; git -c core.quotePath=false diff --no-ext-diff --no-color --no-renames --diff-algorithm=myers --indent-heuristic \
		--src-prefix=a/ --dst-prefix=b/ -U0 "$1" "$2" -- "${PROOF_DIRS[@]}" | awk '
			/^diff --git / { file = $0; head = 1; next }
			/^@@ / { head = 0; next }
			head || !/^[+-]/ { next }
			/^[+-][ \t\r]*$/ || (/^[+-][ \t]*--/ && !/^[+-][ \t]*--\[(\[|=)/) { next }
			{ if (file != "") { print file; file = "" } print }
		'); then
		echo "vault-checks.sh: the proof code could not be worked out" >&2 # never an empty code, which asks for no proof
		return 1
	fi
	[ -n "$lines" ] || return 0
	printf '%s\n' "$lines" | git hash-object --stdin | cut -c1-12
}

# Branches made before issue 4538 pass by the old rules, so no open pull request goes red over a line its thread was
# never asked for. HEAD is GitHub's merge commit there: its second parent is the branch. A branch gets the new rules
# with its next merge of main (prepush.sh does that), and its thread sees them then.
# The second argument is the function that came with the rule asked about.
older_branch() { # HEAD FUNCTION
	local tip
	tip=$(git rev-parse -q --verify "$1^2^{commit}" 2>/dev/null) || return 1
	! git show "$tip:$GAME_REL/tools/vault-checks.sh" 2>/dev/null | grep -q "^$2()"
}

# How many lines the closed decisions file holds from its first entry on, blank ones left out (issue 4808). The words
# above the entries may change, and so may an old entry in place (a link put right); a new one makes the count grow.
decision_lines() { # commit
	git show "$1:$DECISIONS_FILE" 2>/dev/null | sed -n '/^## Decided/,$p' | grep -c '[^[:space:]]' || true
}

# Does a switch's code-map line name something that proves it, and is that file there? A spec, a gate scene or one of
# the cloud checks, or the words "By eye:" with how it was looked at.
proven() { # HEAD KEY
	local lines file
	lines=$(git grep -hwF -e "$2" "$1" -- "$CODEMAP_DIR" "$CODEMAP_FILE" 2>/dev/null || true)
	if grep -qiE 'by eye: *[^ ]+ +[^ ]+' <<<"$lines"; then
		return 0
	fi
	while IFS= read -r file; do
		[ -n "$file" ] || continue
		case "$file" in
		*.spec) file=$file.luau ;;
		esac
		if [ -n "$(git ls-tree -r --name-only "$1" -- "$GAME_REL/tests" "$GAME_REL/tools/cloudcheck" | grep -E "(^|/)${file//./\\.}\$" | head -n 1)" ]; then
			return 0
		fi
	done < <(grep -oE '[A-Za-z0-9_]+\.spec(\.luau)?|(uigate-scenes|playcheck-plays)/[A-Za-z0-9_]+\.luau|[a-z]+checks?\.(mjs|luau)' <<<"$lines" | sort -u)
	return 1
}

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
	last_line() { git show "$head:$1" | grep -v '^[[:space:]]*$' | tail -n 1; }

	local older=0
	if older_branch "$head" proof_code; then
		older=1
	fi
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
					miss switch "$path" "switch $key has no code-map line. Fix: add a file $CODEMAP_DIR/<feature>.md with one line naming $key and the files of the feature (or add $key to the feature's own file there)."
				elif [ "$older" = 0 ] && ! proven "$head" "$key"; then
					miss proven "$path" "the code-map line of switch $key names nothing that proves it works. Fix: name its spec (tests/specs/<Name>.spec.luau), gate scene (tools/cloudcheck/uigate-scenes/<Name>.luau) or cloud check (<name>check.mjs) on that line, a file that is there. When no script can show it, write 'By eye: <where and how it was looked at>'."
				fi
				;;
			"$UI_DIR"/*.luau)
				new_ui+=("$path")
				;;
			esac
		fi
	done <<<"$changed"

	# ---- issue 4236: checks on the lines the change adds ("<path><TAB><line>", from a diff with no context) ----
	local added
	added=$(git diff --no-renames --diff-filter=AM -U0 "$base" "$head" |
		awk '/^\+\+\+ b\// { p = substr($0, 7); next } /^\+\+\+ / { p = ""; next } /^\+/ && p != "" { print p "\t" substr($0, 2) }')

	# leak: one miss per file and kind; the value itself is never printed
	local kind rule flag hit
	while IFS=$'\t' read -r kind rule; do
		[ -n "$kind" ] || continue
		flag=""
		case "$rule" in */i) rule=${rule%/i} flag=-i ;; esac
		hit=$(printf '%s\n' "$added" | grep -E $flag -e "	.*($rule)" || true)
		if [ "$kind" = "an email address" ]; then
			hit=$(printf '%s\n' "$hit" | grep -vE "$LEAK_EMAIL_OK" || true)
		fi
		while IFS=$'\t' read -r path _; do
			[ -n "$path" ] || continue
			miss leak "$path" "$path adds a line that looks like $kind, and this repo and its logs are public (the value is not printed here; search the file's added lines). Fix: take it out, read it from an environment variable or a GitHub secret, keep ids and names of people in the shared folder; a real key that was pushed must also be replaced, tell the coordinator. A made-up value in a test: add the line 'leak $path <why>' to $ALLOW_FILE."
		done < <(printf '%s\n' "$hit" | cut -f1 | sort -u)
	done <<<"$LEAK_RULES"

	# remote: a name new in Remotes.luau must be quoted on both sides
	if printf '%s\n' "$changed" | grep -q "	$REMOTES_FILE\$"; then
		local side lacks shared before_remotes
		before_remotes=$(git show "$base:$REMOTES_FILE" 2>/dev/null || true)
		while IFS= read -r name; do
			[ -n "$name" ] || continue
			if grep -qF "\"$name\"" <<<"$before_remotes"; then
				continue # was there before (a moved line)
			fi
			# a name kept as a constant in a shared rules module reaches both sides through it: the name then counts
			# as carried (12 of the remotes added in 700 merges go that way)
			shared=$(git grep -lF -e "\"$name\"" "$head" -- "$SRC_DIR/shared" 2>/dev/null | grep -vc '/Remotes\.luau$' || true)
			if [ "${shared:-0}" != 0 ]; then
				continue
			fi
			lacks=""
			for side in server client; do
				git grep -qF -e "\"$name\"" "$head" -- "$SRC_DIR/$side" 2>/dev/null || lacks="$lacks $side"
			done
			if [ -n "$lacks" ]; then
				miss remote "$REMOTES_FILE" "remote $name is new in Remotes.luau and nothing under src/${lacks# } names it (\"$name\"), so it is never sent or never heard. Fix: add the missing side (server: NetService.on or NetService.fire; client: Remotes.event(\"$name\")), or take the remote out."
			fi
		done < <(printf '%s\n' "$added" | awk -F'\t' -v f="$REMOTES_FILE" '$1 == f && match($3, /^"[A-Za-z0-9_]+",/) { print substr($3, 2, RLENGTH - 3) }')
	fi

	# caller: a new function Module.name or Module:name under src/ that no code line names
	local fn uses
	while IFS=$'\t' read -r path fn; do
		[ -n "$fn" ] || continue
		uses=$(git grep -nwF -e "$fn" "$head" -- "$SRC_DIR" "$GAME_REL/tools" "$GAME_REL/tests" 2>/dev/null |
			grep -vE "function [A-Za-z_][A-Za-z0-9_]*[.:]$fn\(" | grep -vcE '^[^:]+:[^:]+:[0-9]+:[[:space:]]*--' || true)
		if [ "${uses:-0}" = 0 ]; then
			miss caller "$path" "$path adds the function $fn and no code line under src/, tools/ or tests/ names it: a new function nobody calls never reaches the screen. Fix: call it where the feature needs it (check every hop: service, snapshot, remote, controller, UI), or take it out. Called by name from a string or kept for a later pull request: add the line 'caller $path <why>' to $ALLOW_FILE."
		fi
	done < <(printf '%s\n' "$added" | awk -F'\t' -v d="$SRC_DIR/" '
		index($1, d) == 1 && $1 ~ /\.luau$/ && match($2, /^function [A-Za-z_][A-Za-z0-9_]*[.:][A-Za-z_][A-Za-z0-9_]*\(/) {
			fn = substr($2, 10, RLENGTH - 10); sub(/^[^.:]*[.:]/, "", fn); print $1 "\t" fn
		}' | sort -u)

	# savekey and twice (issue 4249): read each changed Luau file under src/ before and after
	local keys_new twice_new
	while IFS=$'\t' read -r status path; do
		case "$path" in "$SRC_DIR"/*.luau) ;; *) continue ;; esac
		twice_new=$(comm -13 <(twice_names "$base" "$path") <(twice_names "$head" "$path") | tr '\n' ' ')
		if [ -n "${twice_new// /}" ]; then
			miss twice "$path" "$path declares the same top-level local function twice: ${twice_new% }. The later one wins silently, as after a merge of two changes that each added it. Fix: keep one (join the two bodies if both are needed) and rename the other."
		fi
		case "$path" in "$SRC_DIR"/shared/*) ;; *) continue ;; esac
		[ "$status" = M ] || continue
		keys_new=$(comm -13 <(clean_keys "$base" "$path") <(clean_keys "$head" "$path") | tr '\n' ' ')
		if [ -n "${keys_new// /}" ] && [ -n "$(clean_keys "$base" "$path")" ]; then
			miss savekey "$path" "the clean function in $path gains: ${keys_new% }. A server one build older rebuilds that table without it and writes it back, so a mark kept there (gift taken, free item taken) is wiped and can be taken again. Fix: keep a new save field at the top level of the save, as its own key in SaveSchema.luau, and say in the pull request what a server one build older does with it. Not a saved table, or losing the field on an old server does no harm: add the line 'savekey $path <why>' to $ALLOW_FILE."
		fi
	done <<<"$changed"

	# xray: the adornment shading that locks up iPhones and iPads (comment lines may name it)
	while IFS= read -r path; do
		[ -n "$path" ] || continue
		miss xray "$path" "$path uses AdornShading.XRay or XRayShaded, which is reported to turn iPhone and iPad screens black or pink and lock them up (issue 4598). Fix: draw it with an ordinary part, or an adornment with AlwaysOnTop."
	done < <(printf '%s\n' "$added" | grep -E "^$SRC_DIR/[^	]*	.*AdornShading.*XRay" | grep -vE "^[^	]*	[[:space:]]*--" | cut -f1 | sort -u)

	# trap: a pattern met more than once
	while IFS= read -r path; do
		[ -n "$path" ] || continue
		miss trap "$path" "$path calls :Fire() on a button signal in a gate scene. The gate's stand-in signals have no :Fire(), so the scene errors at every size although CI can stay green. Fix: press with h.UIShim.fire(h.UIShim.eventOf(button, \"Activated\"))."
	done < <(printf '%s\n' "$added" | grep -E "^$GAME_REL/tools/cloudcheck/uigate-scenes[^	]*	.*\.(Activated|MouseButton1Click|MouseButton1Down|MouseButton1Up|InputBegan|InputEnded|Triggered)[[:space:]]*:Fire\(" | cut -f1 | sort -u)

	# arrow (issue 4607): every arrow is shown with its two answers, can the player do it now and is it done. The type
	# check fails a typed call without them; this catches an arrow drawn round the shared drawers, a drawer required as
	# `any`, and an answer that is always the same
	local drawn body
	while IFS=$'\t' read -r path drawn; do
		[ -n "$path" ] || continue
		body=$(git show "$head:$path")
		if [ "$drawn" = draw ] && ! grep -qF 'ArrowGateRules' <<<"$body"; then
			miss arrow "$path" "$path draws its own arrow (the Pointer picture) without ArrowGateRules, so nothing makes it go when the task is done or cannot be done. Fix: show it with GuideArrow.point, FloorTrail.show, PickupPointer.show or TapArrow.make, or watch it with ArrowGateRules.watch(why, LiveFlags.isOn). A pointer that is no guide to a task: add the line 'arrow $path <why>' to $ALLOW_FILE."
		elif [ "$drawn" = call ] && ! grep -qE 'can = |during\(|: ArrowGateRules\.Why' <<<"$body"; then
			miss arrow "$path" "$path shows an arrow and hands over no answer (ArrowGateRules.Why): with the switch arrowGate on it never shows. Fix: pass { can = <can the player do this now>, done = <is it done> }, or ArrowGateRules.during(<is it still to do>)."
		elif [ "$drawn" = same ]; then
			miss arrow "$path" "$path gives an arrow an answer that never changes (can is always true, or done always false), so it stays after the task or points at what cannot be done. Fix: read the fact the task ends on (the attribute, the row's state, the place)."
		fi
	done < <(printf '%s\n' "$added" | awk -F'\t' -v d="$SRC_DIR/client/" '
		index($1, d) != 1 || $1 !~ /\.luau$/ { was = ""; next }
		{ line = substr($0, length($1) + 2) }
		line ~ /^[[:space:]]*--/ { next }
		line ~ /draw\("Pointer"/ { print $1 "\tdraw" }
		line ~ /(FloorTrail|PickupPointer|StuckPointer)\.show\(|Arrow\.point\(|TapArrow\.make\(/ && line !~ /^(local )?function / { print $1 "\tcall" }
		was == $1 "can" && line ~ /^[[:space:]]*return true[[:space:]]*$/ { print $1 "\tsame" }
		was == $1 "done" && line ~ /^[[:space:]]*return false[[:space:]]*$/ { print $1 "\tsame" }
		{ was = "" }
		line ~ /can = function\(|\.during\(function\(/ { was = $1 "can" }
		line ~ /done = function\(/ { was = $1 "done" }
	' | sort -u)

	# screens: the pull request body of a UI or effects change names its screen check (only when CI hands the body over)
	if printf '%s\n' "$changed" | grep -qE "	($UI_DIR|$FX_DIR)/"; then
		if [ -z "$BODY_FILE" ]; then
			echo "note (screens): this change touches $UI_DIR or $FX_DIR. Run prepush.sh --screens and put the line it prints after a pass ('prepush --screens passed, proof <code>') in the pull request body; the pull request check fails without it, or when client code changed after the check."
		elif [ "$older" = 1 ]; then
			if ! grep -qE -e '--(screens|full)' "$BODY_FILE"; then
				miss screens pr-body "this change touches $UI_DIR or $FX_DIR and the pull request body names no screen check. Fix: run bash $GAME_REL/tools/prepush.sh --screens on the pushed head and put the line it prints at the end in the pull request body, then run the failed job again (it reads the body afresh)."
			fi
		else
			local want_code named
			want_code=$(proof_code "$base" "$head") || exit 1
			named=$(grep -oiE 'proof[ :`]+[0-9a-f]{12}([^0-9a-z]|$)' "$BODY_FILE" | grep -oiE '[0-9a-f]{12}' | tr 'A-F' 'a-f' | sort -u | tr '\n' ' ' || true)
			if [ -z "$want_code" ]; then
				echo "note (screens): only comments or blank lines changed on the client, no screen check needed."
			elif [ -z "$named" ]; then
				miss screens pr-body "this change touches $UI_DIR or $FX_DIR and the pull request body carries no proof code. Fix: run bash $GAME_REL/tools/prepush.sh --screens on the pushed head, put the line it prints after a pass ('prepush --screens passed, proof <code>') in the pull request body, then run the failed job again (it reads the body afresh). A run that did not finish or did not pass prints no code."
			elif ! grep -qwF "$want_code" <<<"$named"; then
				miss screens pr-body "the proof code in the pull request body (${named% }) is of another version of this change: client or shared code changed after that screen check. Fix: run bash $GAME_REL/tools/prepush.sh --screens on the pushed head, put the new line in the pull request body in place of the old one, then run the failed job again (it reads the body afresh)."
			fi
		fi
	fi

	# decision (issue 4808): the old decisions file is closed, a new entry is a file of its own
	if printf '%s\n' "$changed" | grep -q "	$DECISIONS_FILE\$" && ! older_branch "$head" decision_lines &&
		[ "$(decision_lines "$head")" -gt "$(decision_lines "$base")" ]; then
		miss decision "$DECISIONS_FILE" "$DECISIONS_FILE is closed and gained an entry: two pull requests that add to it conflict. Fix: git checkout origin/main -- $DECISIONS_FILE, and put the entry in a new file docs/decisions/<date>-<issue>-<key>.md (docs/decisions/README.md)."
	fi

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

# The names a file's function `clean` gives a value to at a commit, sorted: every `name = ` inside the body of
# `function Module.clean(` up to its `end` at the line start, locals left out. Empty when the file has no such function.
clean_keys() { # commit path
	git show "$1:$2" 2>/dev/null | awk '
		/^function [A-Za-z_][A-Za-z0-9_]*[.:]clean\(/ { on = 1; next }
		on && /^end/ { on = 0; next }
		on {
			line = $0
			sub(/^[ \t]*local [^=]*=/, "", line)
			while (match(line, /[A-Za-z_][A-Za-z0-9_]* = /)) {
				print substr(line, RSTART, RLENGTH - 3)
				line = substr(line, RSTART + RLENGTH)
			}
		}
	' | sort -u
}

# The top-level `local function` names a file declares more than once at a commit, sorted.
twice_names() { # commit path
	git show "$1:$2" 2>/dev/null | awk '
		match($0, /^local function [A-Za-z_][A-Za-z0-9_]*\(/) { n[substr($0, 16, RLENGTH - 16)] += 1 }
		END { for (k in n) if (n[k] > 1) print k }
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
		mkdir -p "$SWITCH_DIR" "$VENDOR_DIR" "$UI_DIR" "$FX_DIR" "$SCENE_DIR" "$GOLIVE_DIR" "$CODEMAP_DIR" "$SRC_DIR/server" docs
		printf 'local Remotes = {}\nRemotes.ClientToServer = {\n\t"OldAsk", -- ()\n}\nreturn Remotes\n' >"$REMOTES_FILE"
		printf 'local S = {}\nfunction S.start()\n\tNet.on("OldAsk")\nend\nS.start()\nreturn S\n' >"$SRC_DIR/server/OldService.luau"
		printf 'local R = {}\nfunction R.clean(raw)\n\tlocal out = { wins = {} }\n\tout.crew = { key = raw.key, pets = raw.pets }\n\treturn out\nend\nreturn R\n' >"$SRC_DIR/shared/TripRules.luau"
		printf 'LiveFlags.KEYS = {\n\t"oldKey", -- old\n}\n\nLiveFlags.OFF_BY_DEFAULT = {\n\toldKey = true,\n} :: { [string]: boolean }\nreturn LiveFlags\n' >"$FLAGS_FILE"
		printf 'return {}\n' >"$VENDOR_DIR/Lib.luau"
		printf 'return {}\n' >"$UI_DIR/OldWindow.luau"
		printf '# allow list\n' >"$ALLOW_FILE"
		printf '# Decisions\n\nHow it works.\n\n## Decided\n2026-01-01: a\n2026-01-02: b\n' >"$DECISIONS_FILE"
		git add -A && git commit -qm base
	)
	# each case: name, expected exit, the shell lines that make the change
	# a fourth argument is the pull request body handed over with --body (none: no body check, as in prepush)
	try() {
		local name=$1 want=$2 got=0 out
		BODY_FILE=""
		if [ $# -ge 4 ]; then
			BODY_FILE=$dir.body
			printf '%s\n' "$4" >"$BODY_FILE"
		fi
		n=$((n + 1))
		(
			cd "$dir"
			git checkout -q -B "case$n" "$(git rev-list --max-parents=0 HEAD)"
			mkdir -p "$SWITCH_DIR" "$VENDOR_DIR" "$UI_DIR" "$FX_DIR" "$SCENE_DIR" "$GOLIVE_DIR" "$CODEMAP_DIR" # git keeps no empty folder
			eval "$3"
			git add -A && git commit -qm "$name"
		)
		out=$(cd "$dir" && run_checks "$(git -C "$dir" rev-list --max-parents=0 HEAD)" HEAD 2>&1) || got=$?
		[ -z "${VAULT_SELFTEST_SHOW:-}" ] || printf "%s -> %s\n%s\n" "$name" "$got" "$(printf "%s\n" "$out" | grep -E "^(FAIL|allowed|note)" | cut -c1-150)"
		if [ "$got" != "$want" ]; then
			echo "selftest FAILED: $name gave exit $got, expected $want"
			printf '%s\n' "$out" | sed 's/^/    /'
			bad=1
		fi
	}
	case_code() { # the shell lines that make a change: prints its proof code
		(
			cd "$dir"
			git checkout -q -B proofcase "$(git rev-list --max-parents=0 HEAD)"
			mkdir -p "$UI_DIR"
			eval "$1"
			git add -A && git commit -qm proofcase
			proof_code "$(git rev-list --max-parents=0 HEAD)" HEAD
		)
	}
	try "a plain change passes" 0 'printf "return { a = 1 }\n" >"$UI_DIR/OldWindow.luau"'
	try "a tmp- file fails" 1 'printf "x\n" >"$GAME_REL/tools/tmp-showme.mjs"'
	try "a vendored change fails" 1 'printf "return { 1 }\n" >"$VENDOR_DIR/Lib.luau"'
	try "an allowed vendored change passes" 0 'printf "return { 1 }\n" >"$VENDOR_DIR/Lib.luau"; printf "vendored %s update to 1.2 (issue 1)\n" "$VENDOR_DIR/Lib.luau" >>"$ALLOW_FILE"'
	try "a file cut mid line fails" 1 'printf "local a = 1\nlocal b =" >"$UI_DIR/OldWindow.luau"'
	try "a module ending in a comment fails" 1 'printf "local a = 1\n-- next: the part that\n" >"$UI_DIR/OldWindow.luau"'
	try "a switch with no go-live line fails" 1 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- New thing (newKey)\n" >"$CODEMAP_DIR/new-thing.md"'
	try "a switch with no code-map line fails" 1 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"'
	try "a switch with both passes" 0 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"; printf -- "- New thing (newKey): By eye: the shop at phone size\n" >"$CODEMAP_DIR/new-thing.md"'
	try "a switch whose line names no proof fails" 1 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"; printf -- "- New thing (newKey): Thing.luau\n" >"$CODEMAP_DIR/new-thing.md"'
	try "a switch whose line names a spec that is not there fails" 1 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"; printf -- "- New thing (newKey): spec tests/specs/Thing.spec.luau\n" >"$CODEMAP_DIR/new-thing.md"'
	try "a switch whose line names its spec passes" 0 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"; printf -- "- New thing (newKey): spec tests/specs/Thing.spec.luau\n" >"$CODEMAP_DIR/new-thing.md"; mkdir -p "$GAME_REL/tests/specs"; printf "return {}\n" >"$GAME_REL/tests/specs/Thing.spec.luau"'
	try "a switch whose line names its gate scene passes" 0 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"; printf -- "- New thing (newKey): scene tools/cloudcheck/uigate-scenes/Thing.luau\n" >"$CODEMAP_DIR/new-thing.md"; printf "return {}\n" >"$SCENE_DIR/Thing.luau"'
	try "a switch whose line names its play passes" 0 'printf "return { default = \"off\" }\n" >"$SWITCH_DIR/newKey.luau"; printf -- "- newKey\n" >"$GOLIVE_DIR/newKey.md"; printf -- "- New thing (newKey): play tools/cloudcheck/playcheck-plays/thing.luau\n" >"$CODEMAP_DIR/new-thing.md"; mkdir -p "$GAME_REL/tools/cloudcheck/playcheck-plays"; printf "return {}\n" >"$GAME_REL/tools/cloudcheck/playcheck-plays/thing.luau"'
	try "a key added to KEYS fails" 1 'sed -i.bak "s/^\t\"oldKey\", -- old$/\t\"oldKey\", -- old\n\t\"added\", -- new/" "$FLAGS_FILE"; rm -f "$FLAGS_FILE.bak"'
	try "a key added to OFF_BY_DEFAULT fails" 1 'sed -i.bak "s/^\toldKey = true,$/\toldKey = true,\n\tadded = true,/" "$FLAGS_FILE"; rm -f "$FLAGS_FILE.bak"'
	try "a comment changed in KEYS passes" 0 'sed -i.bak "s/-- old$/-- older/" "$FLAGS_FILE"; rm -f "$FLAGS_FILE.bak"'
	try "a new window with no scene fails" 1 'printf "return {}\n" >"$UI_DIR/GiftWindow.luau"'
	try "a new window with a scene passes" 0 'printf "return {}\n" >"$UI_DIR/GiftWindow.luau"; printf "return {}\n" >"$SCENE_DIR/GiftWindow.luau"'
	try "a new helper module with an allow line passes" 0 'printf "return {}\n" >"$UI_DIR/ButtonInk.luau"; printf "scene %s draws nothing by itself\n" "$UI_DIR/ButtonInk.luau" >>"$ALLOW_FILE"'
	try "an allow line with no reason does not count" 1 'printf "return {}\n" >"$UI_DIR/ButtonInk.luau"; printf "scene %s\n" "$UI_DIR/ButtonInk.luau" >>"$ALLOW_FILE"'
	# issue 4236. The made-up values are put together here so that this file holds none of the shapes itself.
	local long36 fake_key fake_id
	long36=$(printf 'a1B2%.0s' 1 2 3 4 5 6 7 8 9)
	fake_key="ghp""_$long36"
	fake_id="User""Id = 1234567890"
	try "a line with the shape of a token fails" 1 "printf '# key %s\\n' '$fake_key' >docs/notes.md"
	try "a key written out in a workflow fails" 1 "printf 'env:\\n  API_KEY: \"%s\"\\n' '$long36' >docs/job.yml"
	try "a key read from a secret passes" 0 'printf "env:\n  API_KEY: \${{ secrets.API_KEY }}\n" >docs/job.yml'
	try "a Roblox user id fails" 1 "printf 'local owner = { %s }\\nreturn owner\\n' '$fake_id' >'$SRC_DIR/server/Owner.luau'"
	try "a user id read from the player passes" 0 'printf "local S = {}\nlocal userId = player.UserId\nreturn S\n" >"$SRC_DIR/server/Owner.luau"'
	try "a profile link fails" 1 "printf 'see https://www.roblox%s/12345678/profile\\n' '.com/users' >docs/notes.md"
	try "an email address fails" 1 "printf 'ask someone%sgmail.com\\n' '@' >docs/notes.md"
	try "a noreply address passes" 0 "printf 'Co-Authored-By: X <noreply%santhropic.com>\\n' '@' >docs/notes.md"
	try "an allowed made-up token passes" 0 "printf '# key %s\\n' '$fake_key' >docs/notes.md; printf 'leak docs/notes.md a made-up value for a test\\n' >>'$ALLOW_FILE'"
	try "a new remote only the server names fails" 1 'sed -i.bak "s/^\t\"OldAsk\", -- ()$/\t\"OldAsk\", -- ()\n\t\"NewAsk\", -- ()/" "$REMOTES_FILE"; rm -f "$REMOTES_FILE.bak"; printf "Net.on(\"NewAsk\")\n" >>"$SRC_DIR/server/OldService.luau"'
	try "a new remote both sides name passes" 0 'sed -i.bak "s/^\t\"OldAsk\", -- ()$/\t\"OldAsk\", -- ()\n\t\"NewAsk\", -- ()/" "$REMOTES_FILE"; rm -f "$REMOTES_FILE.bak"; printf "Net.on(\"NewAsk\")\n" >>"$SRC_DIR/server/OldService.luau"; printf "Remotes.event(\"NewAsk\"):FireServer()\nreturn {}\n" >"$UI_DIR/OldWindow.luau"'
	try "a new remote named through a shared constant passes" 0 'sed -i.bak "s/^\t\"OldAsk\", -- ()$/\t\"OldAsk\", -- ()\n\t\"NewAsk\", -- ()/" "$REMOTES_FILE"; rm -f "$REMOTES_FILE.bak"; printf "local R = {}\nR.ASK_REMOTE = \"NewAsk\"\nreturn R\n" >"$SRC_DIR/shared/AskRules.luau"'
	try "a new remote nothing names fails" 1 'sed -i.bak "s/^\t\"OldAsk\", -- ()$/\t\"OldAsk\", -- ()\n\t\"NewAsk\", -- ()/" "$REMOTES_FILE"; rm -f "$REMOTES_FILE.bak"'
	try "a new function nobody calls fails" 1 'printf "local S = {}\nfunction S.start()\nend\nfunction S.lonelyThing()\nend\nS.start()\nreturn S\n" >"$SRC_DIR/server/OldService.luau"'
	try "a new function named only in a comment fails" 1 'printf "local S = {}\nfunction S.start()\nend\n-- lonelyThing comes later\nfunction S.lonelyThing()\nend\nS.start()\nreturn S\n" >"$SRC_DIR/server/OldService.luau"'
	try "a new function with a caller passes" 0 'printf "local S = {}\nfunction S.start()\n\tS.usedThing()\nend\nfunction S.usedThing()\nend\nS.start()\nreturn S\n" >"$SRC_DIR/server/OldService.luau"'
	try "an allowed function with no caller passes" 0 'printf "local S = {}\nfunction S.start()\nend\nfunction S.lonelyThing()\nend\nS.start()\nreturn S\n" >"$SRC_DIR/server/OldService.luau"; printf "caller %s called by name from a string\n" "$SRC_DIR/server/OldService.luau" >>"$ALLOW_FILE"'
	try "an x-ray shaded adornment fails" 1 'printf "nail.Shading = Enum.AdornShading.XRayShaded\nreturn {}\n" >"$SRC_DIR/client/Nail.luau"'
	try "a comment that names the x-ray shading passes" 0 'printf "%s\nreturn {}\n" "-- never AdornShading.XRayShaded" >"$SRC_DIR/client/Nail.luau"'
	try "a scene that fires a button signal fails" 1 'printf "button.Activated:Fire()\nreturn {}\n" >"$SCENE_DIR/OldWindow.luau"'
	try "a scene that presses through the shim passes" 0 'printf "h.UIShim.fire(h.UIShim.eventOf(button, \"Activated\"))\nreturn {}\n" >"$SCENE_DIR/OldWindow.luau"'
	# issue 4607: an arrow and its two answers
	try "an arrow drawn on its own fails" 1 'printf "local F = {}\nIcons.draw(\"Pointer\", F)\nreturn F\n" >"$FX_DIR/Hint.luau"'
	try "an arrow drawn on its own and watched passes" 0 'printf "local F = {}\nIcons.draw(\"Pointer\", F)\nF.stays = ArrowGateRules.watch(F.why, isOn)\nreturn F\n" >"$FX_DIR/Hint.luau"'
	try "an arrow drawn on its own with an allow line passes" 0 'printf "local F = {}\nIcons.draw(\"Pointer\", F)\nreturn F\n" >"$FX_DIR/Hint.luau"; printf "arrow %s a picture on a card, no guide\n" "$FX_DIR/Hint.luau" >>"$ALLOW_FILE"'
	try "an arrow shown with no answer fails" 1 'printf "local F = {}\nFloorTrail.show(F.spot)\nreturn F\n" >"$FX_DIR/Hint.luau"'
	try "an arrow shown with its answers passes" 0 'printf "local F = {}\nFloorTrail.show(\n\tF.spot,\n\tArrowGateRules.during(function(): boolean\n\t\treturn F.todo\n\tend)\n)\nreturn F\n" >"$FX_DIR/Hint.luau"'
	try "an arrow whose answer never changes fails" 1 'printf "local F = {}\nFloorTrail.show(F.spot, {\n\tcan = function(): boolean\n\t\treturn true\n\tend,\n\tdone = F.done,\n})\nreturn F\n" >"$FX_DIR/Hint.luau"'
	try "a UI change with no screen check in the body fails" 1 'printf "return { a = 2 }\n" >"$UI_DIR/OldWindow.luau"' "Fixes the window. prepush quick set passed."
	# issue 4538: the body carries the code of the very change the screen check ran on
	local code other
	code=$(case_code 'printf "return { a = 2 }\n" >"$UI_DIR/OldWindow.luau"')
	other=$(case_code 'printf "return { a = 3 }\n" >"$UI_DIR/OldWindow.luau"')
	if [ -z "$code" ] || [ "$code" = "$other" ]; then
		echo "selftest FAILED: two different changes gave the proof codes '$code' and '$other'"
		bad=1
	fi
	try "a UI change with its proof code in the body passes" 0 'printf "return { a = 2 }\n" >"$UI_DIR/OldWindow.luau"' "- prepush --screens passed, proof \`$code\`"
	try "a UI change with a commit but no code fails" 1 'printf "return { a = 2 }\n" >"$UI_DIR/OldWindow.luau"' "prepush --screens passed at abc1234"
	try "a screen check that did not finish fails" 1 'printf "return { a = 2 }\n" >"$UI_DIR/OldWindow.luau"' "prepush.sh --screens did NOT finish: the time limit stopped it."
	try "code changed after the screen check fails" 1 'printf "return { a = 3 }\n" >"$UI_DIR/OldWindow.luau"' "prepush --screens passed, proof $code"
	try "a shared rule changed after the screen check fails" 1 'printf "return { a = 2 }\n" >"$UI_DIR/OldWindow.luau"; printf "return { b = 1 }\n" >"$SRC_DIR/shared/MoreRules.luau"' "prepush --screens passed, proof $code"
	try "a comment added after the screen check passes" 0 'printf -- "-- why it is two\n\nreturn { a = 2 }\n" >"$UI_DIR/OldWindow.luau"' "prepush --screens passed, proof $code"
	try "a server file changed after the screen check passes" 0 'printf "return { a = 2 }\n" >"$UI_DIR/OldWindow.luau"; printf "return { 1 }\n" >"$SRC_DIR/server/More.luau"' "prepush --screens passed, proof $code"
	try "a UI change that is only a comment needs no code" 0 'printf -- "-- a window\nreturn {}\n" >"$UI_DIR/OldWindow.luau"' "No screens here."
	# main merged in, as GitHub does it: the base is the newer main, the head a merge commit. The branch without this
	# script (made before the rule) passes by its old line; with the script in it, only the code counts.
	try_merged() { # name expected-exit body with-script [a further shell line for the branch]
		local got=0 out main
		n=$((n + 1))
		BODY_FILE=$dir.body
		printf '%s\n' "$3" >"$BODY_FILE"
		(
			cd "$dir"
			git checkout -q -B "side$n" "$(git rev-list --max-parents=0 HEAD)"
			printf 'return { a = 2 }\n' >"$UI_DIR/OldWindow.luau"
			if [ "$4" = 1 ]; then
				printf 'proof_code() {\n}\n' >"$GAME_REL/tools/vault-checks.sh"
			fi
			eval "${5:-}"
			git add -A && git commit -qm side
			git checkout -q -B "main$n" "$(git rev-list --max-parents=0 HEAD)"
			mkdir -p "$UI_DIR"
			printf 'return { z = 9 }\n' >"$UI_DIR/OtherWindow.luau"
			git add -A && git commit -qm main
			git merge -q --no-ff --no-edit "side$n"
		)
		out=$(cd "$dir" && run_checks HEAD^1 HEAD 2>&1) || got=$?
		if [ "$got" != "$2" ]; then
			echo "selftest FAILED: $1 gave exit $got, expected $2"
			printf '%s\n' "$out" | sed 's/^/    /'
			bad=1
		fi
	}
	try_merged "main merged in keeps the code" 0 "prepush --screens passed, proof $code" 1
	try_merged "main merged in, with no code, fails" 1 "prepush --screens passed at abc1234" 1
	try_merged "a branch older than the rule passes by its old line" 0 "prepush --screens passed at abc1234" 0
	try_merged "a branch older than the rule with no line fails" 1 "Fixes the window." 0
	try "an effects change with no body handed over passes (prepush)" 0 'printf "return { a = 2 }\n" >"$FX_DIR/Sparkle.luau"'
	try "a server change needs no screen check" 0 'printf "local S = {}\nfunction S.start()\n\treturn 1\nend\nS.start()\nreturn S\n" >"$SRC_DIR/server/OldService.luau"' "No screens here."
	# issue 4249
	try "a key added to a clean function fails" 1 'printf "local R = {}\nfunction R.clean(raw)\n\tlocal out = { wins = {} }\n\tout.crew = {\n\t\tkey = raw.key,\n\t\tpets = raw.pets,\n\t\tsure = raw.sure == true,\n\t}\n\treturn out\nend\nreturn R\n" >"$SRC_DIR/shared/TripRules.luau"'
	try "a clean function only laid out anew passes" 0 'printf "local R = {}\nfunction R.clean(raw)\n\tlocal out = { wins = {} }\n\tlocal crew = raw.crew\n\tout.crew = {\n\t\tkey = raw.key,\n\t\tpets = raw.pets,\n\t}\n\treturn out\nend\nreturn R\n" >"$SRC_DIR/shared/TripRules.luau"'
	try "an allowed key in a clean function passes" 0 'printf "local R = {}\nfunction R.clean(raw)\n\tlocal out = { wins = {} }\n\tout.crew = { key = raw.key, pets = raw.pets, sure = raw.sure }\n\treturn out\nend\nreturn R\n" >"$SRC_DIR/shared/TripRules.luau"; printf "savekey %s a view table, never saved\n" "$SRC_DIR/shared/TripRules.luau" >>"$ALLOW_FILE"'
	try "a new module with a clean function passes" 0 'printf "local R = {}\nfunction R.clean(raw)\n\treturn { a = raw.a }\nend\nR.clean({})\nreturn R\n" >"$SRC_DIR/shared/NewRules.luau"'
	try "the same local function twice fails" 1 'printf "local S = {}\nlocal function firstLine()\n\treturn 1\nend\nlocal function firstLine()\n\treturn 2\nend\nfunction S.start()\n\treturn firstLine()\nend\nS.start()\nreturn S\n" >"$SRC_DIR/server/OldService.luau"'
	try "two different local functions pass" 0 'printf "local S = {}\nlocal function firstLine()\n\treturn 1\nend\nlocal function lastLine()\n\treturn 2\nend\nfunction S.start()\n\treturn firstLine() + lastLine()\nend\nS.start()\nreturn S\n" >"$SRC_DIR/server/OldService.luau"'
	# issue 4808
	try "an entry added to the closed decisions file fails" 1 'printf "2026-01-03: c\n" >>"$DECISIONS_FILE"'
	try "an entry put between the old ones fails" 1 'sed -i.bak "s/^2026-01-02: b$/2026-01-03: c\n2026-01-02: b/" "$DECISIONS_FILE"; rm -f "$DECISIONS_FILE.bak"'
	try "a decision in a file of its own passes" 0 'mkdir -p docs/decisions; printf "2026-01-03: c\n" >docs/decisions/2026-01-03-1-c.md'
	try "an old entry put right in place passes" 0 'sed -i.bak "s/^2026-01-02: b$/2026-01-02: b, link fixed/" "$DECISIONS_FILE"; rm -f "$DECISIONS_FILE.bak"'
	try "new words above the entries pass" 0 'sed -i.bak "s/^How it works.$/Closed.\n\nHow it worked./" "$DECISIONS_FILE"; rm -f "$DECISIONS_FILE.bak"'
	try_merged "an entry from a branch older than the rule passes" 0 "prepush --screens passed, proof $code" 1 'printf "2026-01-03: c\n" >>"$DECISIONS_FILE"'
	BODY_FILE=""
	rm -f "$dir.body"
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
	sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'
	exit 0
	;;
esac

if [ "${1:-}" = --body ]; then
	[ -n "${2:-}" ] && [ -r "$2" ] || {
		echo "vault-checks: --body needs a file that can be read." >&2
		exit 2
	}
	BODY_FILE=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
	shift 2
fi

PROOF_ONLY=0
if [ "${1:-}" = --proof ]; then
	PROOF_ONLY=1
	shift
fi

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
if [ "$PROOF_ONLY" = 1 ]; then
	proof_code "$BASE_REF" "$HEAD_REF"
	exit 0
fi
run_checks "$BASE_REF" "$HEAD_REF"
