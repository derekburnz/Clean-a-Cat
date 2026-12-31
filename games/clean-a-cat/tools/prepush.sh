#!/usr/bin/env bash
# The one check every thread runs before `git push` (CLAUDE.md, "Before every push"). It runs what GitHub runs on a
# pull request, against the branch merged with the newest main, so a push that passes here passes there:
#   1. merges origin/main into the branch (GitHub tests the PR merged with main; stops on a conflict)
#   2. the gate job: check.sh with the exact tool versions pinned in rokit.toml (rojo, luau-lsp, selene, stylua)
#   3. the tests GitHub runs on a pull request (the quick set, issue 2095): strict types, unit tests, the rule checks.
#      --full adds what the nightly and pre-live runs add: the map check, the line checks and the UI gate.
#      --screens (issues 3702, 4271) adds the quick screen check instead: the UI gate scenes the change touches at every
#      gated size and a few more at six key sizes, picked from the diff (tools/cloudcheck/uigate-pick.mjs), side by
#      side with the tests (all but the scene and leak checks, which GitHub runs on the pull request), and the line
#      checks when the change touches effects or customers. It prints what it left out. What UI, effects and customer motion pull requests run.
#
# Works on a cloud thread with no Rokit: missing tools are fetched once from their GitHub release pages at the
# rokit.toml versions into ~/.cache/cleanacat-tools/<tool>-<version>. On a PC with Rokit, Rokit's own tools are used.
# Selene needs Roblox's API list (roblox.yml). Where the network blocks Selene's own fetch (cloud threads), the copy
# main keeps is downloaded; only when that fails too is Selene skipped with a warning. Every other step must pass.
#
#   bash games/clean-a-cat/tools/prepush.sh            # from anywhere in the repo
#   bash games/clean-a-cat/tools/prepush.sh --no-merge # skip step 1 (only when main was merged a moment ago)
#   bash games/clean-a-cat/tools/prepush.sh --screens  # also the quick screen check (UI, effects or customer motion work)
#   bash games/clean-a-cat/tools/prepush.sh --full     # also the map check, line checks and the whole UI gate (nightly, live)
#   bash games/clean-a-cat/tools/prepush.sh --quick    # the default since issue 2095; kept so old notes still work
set -euo pipefail

MERGE=1
FULL=0
SCREENS=0
for arg in "$@"; do
	case "$arg" in
	--no-merge) MERGE=0 ;;
	--quick) FULL=0 ;;
	--full) FULL=1 ;;
	--screens) SCREENS=1 ;;
	*)
		echo "unknown option $arg (--no-merge, --quick, --screens, --full)" >&2
		exit 2
		;;
	esac
done

ROOT=$(git rev-parse --show-toplevel)
GAME="$ROOT/games/clean-a-cat"
cd "$ROOT"

# The push guard (issue 1438): git runs tools/githooks/pre-push before every push from this clone. It refuses a push
# to main and a force push unless the owner's go-ahead is on the command. Set here, so every thread has it by its
# first push; the path is relative, so each worktree uses its own copy of the hook.
HOOKS=games/clean-a-cat/tools/githooks
if [ -f "$ROOT/$HOOKS/pre-push" ] && [ "$(git config --get core.hooksPath || true)" != "$HOOKS" ]; then
	git config core.hooksPath "$HOOKS"
	echo "Installed the push guard ($HOOKS/pre-push)."
fi

# GitHub tests the commit, not this folder: a change not committed (or a new file not added) would pass here only
if [ -n "$(git status --porcelain --untracked-files=normal)" ]; then
	echo "Uncommitted or untracked files. Commit (or stash) them first, so this checks what you will push:" >&2
	git status --short >&2
	exit 1
fi

# 1. Newest main, as GitHub will test it
if [ "$MERGE" = 1 ]; then
	echo "== merge origin/main"
	git fetch -q origin main
	if ! git merge --no-edit -q origin/main; then
		echo "Merge with main has conflicts. Resolve them (or git merge --abort), then run this again." >&2
		exit 1
	fi
fi

# The vault checks a script can catch (issue 3257): scratch files, vendored changes, files cut off mid line, a switch
# with no go-live line, a key added to the closed lists, a new UI file with no gate scene; since issue 4236 also key
# and id shapes, a remote one side never names, a function nobody calls and two trap patterns. Cheap (it reads only
# the changed files), so it runs first and on documents too. Each miss names its fix. The screen check line in the
# pull request body is checked on GitHub only (there is no body here); a UI or effects change gets a reminder.
if git rev-parse -q --verify origin/main >/dev/null; then
	echo "== vault checks"
	bash "$GAME/tools/vault-checks.sh"
fi

# Python: pick the interpreter by running it, not by `command -v` (issue 2693). On Windows `python3` is often the
# Microsoft Store alias, which is on PATH but prints a hint and exits non-zero; the launcher `py -3` or `python` works.
# Sets PY to the command words that ran, or leaves it empty when none runs.
PY=""
for cand in "python3" "py -3" "python"; do
	# shellcheck disable=SC2086
	if $cand -c 1 >/dev/null 2>&1; then
		PY="$cand"
		break
	fi
done
need_python() {
	if [ -z "$PY" ]; then
		echo "No working Python found (tried python3, py -3, python). On Windows install Python 3 from python.org or turn off the Store alias for python3 (Settings, Apps, Advanced app settings, App execution aliases). $1 needs it." >&2
		exit 1
	fi
}

# Routing checks (issue 3266): a skill or tool no guide names is never used. Every skill folder needs a row in
# library/_shared/skills.md, and every tool script and workflow a row in library/_shared/tools.md. Both run in well
# under a second and read only file names and those two pages.
for lookup in skills tools; do
	if [ -f "$ROOT/library/_tools/$lookup.py" ]; then
		need_python "The $lookup routing check"
		# shellcheck disable=SC2086
		if ! $PY -I "$ROOT/library/_tools/$lookup.py"; then
			echo "Pre-push check failed: fix the lines above in library/_shared/$lookup.md (a new skill, script or workflow needs its row there in the same pull request)." >&2
			exit 1
		fi
	fi
done

# Documents only (issue 2084, 2026-12-08): when every file that differs from main is a document (docs/, library/,
# .claude/, root *.md; the list is .github/scripts/docs-paths.sh), no check reads the change, and CI skips its game
# checks the same way (check-inputs.sh). Only the library link check runs, as a warning.
# shellcheck source=../../../.github/scripts/docs-paths.sh
source "$ROOT/.github/scripts/docs-paths.sh"
if git rev-parse -q --verify origin/main >/dev/null && git diff --name-only origin/main HEAD | docs_only; then
	echo "== documents only: $(git diff --name-only origin/main HEAD | wc -l | tr -d ' ') files differ from main, none the game checks read"
	if [ -f "$ROOT/library/_tools/links.py" ]; then
		need_python "The library link check"
		# shellcheck disable=SC2086
		$PY -I "$ROOT/library/_tools/links.py" "$ROOT" --skip docs games assets ||
			echo "WARNING: broken library links above. Fix them before pushing if they are yours."
	fi
	echo "Pre-push check passed (documents only). Push now, before main moves again."
	exit 0
fi

# 2. The pinned tools
pinned() { grep -E "^$1 *=" "$ROOT/rokit.toml" | sed -E 's/.*@([0-9.]+)".*/\1/'; }
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/cleanacat-tools"
fetch() { # tool version url binary
	local dir="$CACHE/$1-$2"
	if [ ! -x "$dir/$4" ]; then
		echo "Fetching $1 $2 (once)..."
		mkdir -p "$dir"
		curl -fsSL -o "$dir/tool.zip" "$3"
		(cd "$dir" && unzip -oq tool.zip && rm -f tool.zip && chmod +x "$4")
	fi
	PATH="$dir:$PATH"
}
want() { # tool version: true when the tool on PATH is missing or another version
	! command -v "$1" >/dev/null 2>&1 || ! "$1" --version 2>/dev/null | grep -qFw "$2"
}
OS=$(uname -s)
if [ "$OS" = "Linux" ]; then
	V=$(pinned rojo)
	want rojo "$V" && fetch rojo "$V" "https://github.com/rojo-rbx/rojo/releases/download/v$V/rojo-$V-linux-x86_64.zip" rojo
	V=$(pinned luau-lsp)
	want luau-lsp "$V" && fetch luau-lsp "$V" "https://github.com/JohnnyMorganz/luau-lsp/releases/download/$V/luau-lsp-linux-x86_64.zip" luau-lsp
	V=$(pinned selene)
	want selene "$V" && fetch selene "$V" "https://github.com/Kampfkarren/selene/releases/download/$V/selene-$V-linux.zip" selene
	V=$(pinned stylua)
	want stylua "$V" && fetch stylua "$V" "https://github.com/JohnnyMorganz/StyLua/releases/download/v$V/stylua-linux-x86_64.zip" stylua
	export PATH
fi
for t in rojo luau-lsp selene stylua; do
	V=$(pinned "$t")
	if want "$t" "$V"; then
		echo "$t $V is not on PATH. On a PC run 'rokit install' in the repo root (docs/setup-guide.md)." >&2
		exit 1
	fi
done

# The gate job, as CI runs it. Selene alone may be skipped when Roblox's API list cannot be fetched.
cd "$GAME"
# a cloud thread cannot generate Selene's Roblox list itself: take the copy main's check run keeps as the asset
# roblox.yml of the GitHub release selene-std (check.yml, job keep-selene-std; run artifacts are not reachable from a
# cloud thread). Taken again once a day, and an old copy is replaced only when the new download worked.
if ! [ -f roblox.yml ] || [ -n "$(find roblox.yml -mmin +1440 2>/dev/null)" ]; then
	if command -v gh >/dev/null 2>&1; then
		ASSET=$(gh api repos/derekburnz/Clean-a-Cat/releases/tags/selene-std \
			-q '.assets[] | select(.name == "roblox.yml") | .url' 2>/dev/null || true)
		if [ -n "$ASSET" ]; then
			NEW=$(mktemp)
			if gh api -H "Accept: application/octet-stream" "$ASSET" >"$NEW" 2>/dev/null && [ -s "$NEW" ]; then
				mv "$NEW" roblox.yml
			else
				rm -f "$NEW"
			fi
		fi
	fi
fi
if ! [ -f roblox.yml ] && ! selene generate-roblox-std >/dev/null 2>&1; then
	echo "WARNING: Selene skipped (no Roblox list: blocked here and none kept on main yet); GitHub runs it, so a lint error can still go red."
	TMP_CHECK=$(mktemp)
	trap 'rm -f "$TMP_CHECK"' EXIT
	sed -e 's/^step "selene" selene src$/echo "== selene skipped"/' -e "s|^cd \"\$(dirname \"\$0\")\"\$|cd \"$GAME\"|" check.sh >"$TMP_CHECK"
	bash "$TMP_CHECK"
else
	bash ./check.sh
fi

# 3. The tests job
cd "$GAME/tools/cloudcheck"
# a fresh install when the lock file changed (for example with the merge of main) since the last one
if [ ! -d node_modules ] || [ package-lock.json -nt node_modules/.package-lock.json ]; then
	npm ci --silent
fi
# The tests in two halves, so --screens can run both beside the screen check (issue 4271); else one after the other.
# (issue 4538) the line the pull request body needs after a screen check that passed: the code of this very change,
# taken now and again at the end, because a commit made while the checks ran is code they never saw
PROOF_START=$(bash "$GAME/tools/vault-checks.sh" --proof)
proof_line() {
	local code
	code=$(bash "$GAME/tools/vault-checks.sh" --proof)
	if [ "$code" != "$PROOF_START" ]; then
		echo "No proof code: client or shared code changed while this ran. Run it again for the line the pull request needs."
		return
	fi
	[ -z "$code" ] || echo "Put this line in the pull request body (and in place of an old one, before you push again): prepush --$1 passed, proof $code"
}
need_python "The store setup self test and the flat model gate"
tests_one() {
	bash "$GAME/tools/check-parts-test.sh"
	bash "$GAME/tools/check-sizes-test.sh"
	bash "$GAME/tools/event-names-check.sh"
	bash "$GAME/tools/automerge-test.sh"
	bash "$GAME/tools/publish-watch-test.sh"
	bash "$GAME/tools/full-watch-test.sh"
	bash "$GAME/tools/live-when-ready-test.sh"
	bash "$GAME/tools/install-rokit-test.sh"
	# (issue 4243) a store sale price run that names no keys changes nothing (no network)
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/opencloud/store-setup.py" --selftest
	# (issue 4362) the health read's public log holds words, never a player number (no network)
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/opencloud/health.py" --selftest
	# (issue 4556) the night report calls work cut off only when it is, and leaves no part out (no network)
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/night-report.py" --selftest
	# (issue 4624) the list of old switches reads the logs right and holds back what must stay (no network)
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/switch-age.py" --selftest
	# (issue 4541) the same for the ads read: an order in words, never a rate, a count or money
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/opencloud/ads.py" --selftest
	# (issue 4540) the errors read names our scripts and lines, never an error's text, which can hold a player's name
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/opencloud/errors.py" --selftest
	# (issue 4825) one system against the others: words only, and a gap of the clock told from one of the steps
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/opencloud/system_gap.py" --selftest
	# (issue 4841) one place version against the ones before it: words only
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/opencloud/push.py" --selftest
	$PY -I "$GAME/tools/opencloud/sales.py" --selftest
	$PY -I "$GAME/tools/opencloud/memory.py" --selftest
	# (issue 5413) notify-key install saves only a key that sends notifications and does nothing else (no network)
	# shellcheck disable=SC2086
	$PY -I "$GAME/tools/opencloud/notify-key.py" --selftest
	# (issue 4361) GitHub refuses a label whose description is over 100 characters, after the merge
	# shellcheck disable=SC2086
	$PY -I "$ROOT/.github/scripts/labels-check.py"
	bash "$GAME/tools/vault-checks.sh" --selftest
	node uigate-switch-test.mjs
	echo "== strict types"
	node analyze.mjs --tests
	echo "== unit tests"
	node run-tests.mjs
	# (issue 4242) the UI gate's words-only button rule on made-up buttons (under a second)
	node uigate-wordsonly-test.mjs
	# (issue 3593) every town station ring walked onto and off: its window opens and closes (about 50 seconds)
	echo "== ring check"
	node ringcheck.mjs
	# (issues 4354, 4355) what every client holds in ReplicatedStorage stays small, hour after hour (about 15 seconds)
	echo "== stash check"
	node stashcheck.mjs
}
heavy_tests() {
	# (issue 3944) the camera of every build finish scene and Spa Level scene in the clear, on three screens side by side:
	# six sides of each build as GitHub runs on a pull request (about 3 minutes), twelve with --full
	echo "== scene check"
	if [ "$FULL" = 1 ]; then
		node scenecheck.mjs
	else
		node scenecheck.mjs --quick
	fi
	# (issue 4031) menus opened, closed and redrawn over and over: no instance, connection, thread or tween count may keep
	# growing. Five rounds a case as GitHub runs on a pull request (about 2 minutes), twenty with --full
	echo "== leak check"
	if [ "$FULL" = 1 ]; then
		node leakcheck.mjs
	else
		node leakcheck.mjs --quick
	fi
}
tests_two() {
	# (issue 4241) every controller started, nothing tapped, four minutes passed: no window opens by itself (about 2 minutes)
	echo "== join check"
	node joincheck.mjs
	# (issue 4542) the game's own start, counted: no frame of a join does so much that a slow phone stands still (about 45 seconds)
	echo "== freeze check"
	node freezecheck.mjs
	# (issue 4457) the whole server played at random against sums of its own (about a minute)
	echo "== play check"
	node playcheck.mjs
	# the two heaviest tests here, more than half of the tests' time: --screens leaves them to the pull request's
	# required check, which runs both before anything merges (issue 4271)
	if [ "$FULL" = 0 ] && [ "$SCREENS" = 1 ]; then
		echo "Scene check and leak check left out: GitHub runs both on the pull request (here: node scenecheck.mjs --quick, node leakcheck.mjs --quick)."
	else
		heavy_tests
	fi
	# the flat models: a model that is not flat would be drawn short of a part (Model-Agent's gate, no Blender in it)
	# shellcheck disable=SC2086
	$PY "$ROOT/assets/clean-a-cat/blender/flat_gate.py"
}
if [ "$FULL" = 1 ] || [ "$SCREENS" = 0 ]; then
	tests_one
	tests_two
fi
if [ "$FULL" = 0 ] && [ "$SCREENS" = 1 ]; then
	# (issue 3702) the scenes this change reaches at every gated size; the whole gate stays nightly and before live
	# (issue 4271) the tests run in the background meanwhile, their lines printed when the screens are done
	TESTS_LOG=$(mktemp -d)
	(
		set -e
		tests_one
	) >"$TESTS_LOG/one" 2>&1 &
	ONE_PID=$!
	(
		set -e
		tests_two
	) >"$TESTS_LOG/two" 2>&1 &
	TWO_PID=$!
	echo "== screen check (UI gate scenes picked from the diff; the tests run beside it)"
	PICK_STATUS=0
	node uigate-pick.mjs --out "${TMPDIR:-/tmp}/uigate-pick" || PICK_STATUS=$?
	ONE_STATUS=0
	wait "$ONE_PID" || ONE_STATUS=$?
	cat "$TESTS_LOG/one"
	TWO_STATUS=0
	wait "$TWO_PID" || TWO_STATUS=$?
	cat "$TESTS_LOG/two"
	rm -rf "$TESTS_LOG"
	if [ "$PICK_STATUS" != 0 ] || [ "$ONE_STATUS" != 0 ] || [ "$TWO_STATUS" != 0 ]; then
		echo "Pre-push check FAILED: screen check exit $PICK_STATUS, tests exit $ONE_STATUS and $TWO_STATUS (0 is a pass; their lines are above)." >&2
		exit 1
	fi
	# the line checks read effects and the customers each device builds: only a change there needs them (about 4 min)
	if git -C "$ROOT" diff --name-only origin/main HEAD | grep -qE '^games/clean-a-cat/src/client/Effects/|Customer'; then
		echo "== line checks (the change touches effects or customers)"
		node linechecks.mjs
	fi
	# (issue 4016) one builder seen at every build: only a change to the builder or the spa's draw needs it (90 s)
	if git -C "$ROOT" diff --name-only origin/main HEAD | grep -qE 'Effects/Builder|Effects/Build(Moment|Open|Scene)|Services/StationService|buildercheck'; then
		echo "== builder check (the change touches the builder)"
		node buildercheck.mjs
	fi
	# (issue 4142) the first build's finish shows from the tap to the last frame: only a change to the scene needs it; every offered build is played (issue 4159, about 4 min)
	if git -C "$ROOT" diff --name-only origin/main HEAD | grep -qE 'Effects/Builder|Effects/Build(Moment|Open|Scene)|Effects/GainPop|Services/StationService|finishcheck'; then
		echo "== finish check (the change touches the finish scene)"
		node finishcheck.mjs
	fi
	proof_line screens
	echo "Pre-push check passed (quick set and the screen check; GitHub runs the scene and leak checks on the pull request, and the whole UI gate nightly). Push now, before main moves again."
	exit 0
fi
if [ "$FULL" = 0 ]; then
	echo "Pre-push check passed (quick set, as GitHub runs on a pull request; the UI gate and line checks run nightly, or here with --full). Push now, before main moves again."
	exit 0
fi
# (issue 1803 item 16, kept 2026-12-15 in issue 3133) every spa walkable from its spawn, and the self test that proves it catches a block
node mapcheck.mjs
node mapcheck.mjs --selftest
node ringcheck.mjs --selftest
node stashcheck.mjs --hours 3
node stashcheck.mjs --selftest
node joincheck.mjs --selftest
node freezecheck.mjs --selftest
node playcheck.mjs --full
node playcheck.mjs --selftest
node scenecheck.mjs --selftest
# (issue 4016) one builder seen at every build, and the self test that proves it catches a second one
node buildercheck.mjs
node buildercheck.mjs --selftest
# (issue 4142) the first build's finish shows, and the self test that proves it catches a finish with nothing
node finishcheck.mjs
node finishcheck.mjs --selftest
node leakcheck.mjs --selftest
# GitHub runs the line checks and each set of UI gate sizes on machines of their own (check.yml). Here there is one
# machine, so its cores are kept full instead: the three line checks run behind the UI gate (their lines are
# printed when it ends), and the gate runs all fourteen gated sizes as one run, one size per core.
# Same scenes, same sizes, same checks and baseline as GitHub's; about 7 minutes where it took 15 (2026-12-06).
LINES_LOG=$(mktemp)
node linechecks.mjs >"$LINES_LOG" 2>&1 &
LINES_PID=$!
echo "== UI gate (the line checks run behind it)"
UI_STATUS=0
node uigate.mjs --gated --out "${TMPDIR:-/tmp}/uigate" || UI_STATUS=$?
LINES_STATUS=0
wait "$LINES_PID" || LINES_STATUS=$?
cat "$LINES_LOG"
rm -f "$LINES_LOG"
if [ "$UI_STATUS" != 0 ] || [ "$LINES_STATUS" != 0 ]; then
	echo "Pre-push check FAILED: UI gate exit $UI_STATUS, line checks exit $LINES_STATUS." >&2
	exit 1
fi
proof_line full
echo "Pre-push check passed. Push now, before main moves again."
