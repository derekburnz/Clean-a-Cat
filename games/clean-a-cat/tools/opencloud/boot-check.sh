#!/usr/bin/env bash
# Boot check (issue 1437): start the whole server in a real Roblox server of one DEV place version, with no player,
# and report every error and warning it prints (tools/opencloud/Boot.luau, through run-luau.sh). It is the "no new
# console errors" part of a Studio playtest, with no Studio. Run by .github/workflows/nightly.yml and publish.yml.
#
# Dev only: Boot.luau starts the services for real, so the workflows never point this at the live experience, and
# this script refuses the live experience id (LIVE_UNIVERSE_ID, built in below).
#
#   ROBLOX_PUBLISH_KEY, UNIVERSE_ID, PLACE_ID   as for run-luau.sh
#
# Usage, from games/clean-a-cat:  tools/opencloud/boot-check.sh <place version | latest>
# Exit codes: 0 the server started and printed no errors (warnings are listed), 2 it printed errors, 1 the check could
# not run, 3 the key may not run Luau tasks here. The report goes to the log and to the run's summary.
set -uo pipefail
cd "$(dirname "$0")/../.."

VERSION=${1:?place version, or latest}
LIVE_UNIVERSE_ID=${LIVE_UNIVERSE_ID:-10778773655}
summary() {
	[ -z "${GITHUB_STEP_SUMMARY:-}" ] || echo "$1" >>"$GITHUB_STEP_SUMMARY"
}
if [ "${UNIVERSE_ID:-}" = "$LIVE_UNIVERSE_ID" ]; then
	echo "::error::The boot check starts the game's services for real, so it runs on the dev experience only."
	exit 1
fi

out=$(mktemp)
trap 'rm -f "$out"' EXIT
code=0
bash tools/opencloud/run-luau.sh tools/opencloud/Boot.luau "$VERSION" >"$out" 2>&1 || code=$?
cat "$out"
if [ "$code" = 3 ]; then
	summary "- Boot check **skipped**: the key lacks luau-execution-sessions Write on universe ${UNIVERSE_ID:-?}"
	exit 3
fi
errors=$(grep -oE 'BOOT_ERRORS=[0-9]+' "$out" | grep -oE '[0-9]+$' | tail -1)
warnings=$(grep -oE 'BOOT_WARNINGS=[0-9]+' "$out" | grep -oE '[0-9]+$' | tail -1)
if [ "$code" != 0 ] || [ -z "$errors" ]; then
	summary "- Boot check: **could not run** (see the log)"
	exit 1
fi
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
	{
		echo "- Boot check on version $VERSION: the server started with no player, **$errors errors** and ${warnings:-0} warnings"
		echo
		echo '```'
		sed -n '/boot check:/,$p' "$out" | grep -v -e '^BOOT_' -e '^== '
		echo '```'
	} >>"$GITHUB_STEP_SUMMARY"
fi
[ "$errors" -gt 0 ] && exit 2
exit 0
