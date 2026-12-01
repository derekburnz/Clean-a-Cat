#!/usr/bin/env bash
# Writes tests/specs/fixtures/LiveSaveSchema.luau: the save reader (src/shared/SaveSchema.luau) exactly as the build
# on LIVE has it, for tests/specs/SaveCompat.spec.luau (issue 1447).
#
# Why: a publish reaches new servers only, so servers of the live build keep running beside newer ones and load
# saves that newer code wrote. The spec feeds a save written by main to the live build's own migrate() and fails when
# anything in it would be changed or lost.
#
# Run it right after every promotion to live, with the sha that was promoted, and commit the result:
#   bash games/clean-a-cat/tools/live-save-fixture.sh <full sha now on live>
# The only line changed from the original is the require of CrateRules, which is given by its full path because the
# copy does not sit in src/shared.
set -euo pipefail

SHA=${1:?the full sha of the build on live}
ROOT=$(git rev-parse --show-toplevel)
SRC=games/clean-a-cat/src/shared/SaveSchema.luau
OUT="$ROOT/games/clean-a-cat/tests/specs/fixtures/LiveSaveSchema.luau"
git -C "$ROOT" cat-file -e "$SHA:$SRC" 2>/dev/null || {
	echo "No $SRC at $SHA. Fetch it first (git fetch origin $SHA)." >&2
	exit 1
}
full=$(git -C "$ROOT" rev-parse "$SHA^{commit}")
mkdir -p "$(dirname "$OUT")"
{
	echo "--!strict"
	echo "-- FIXTURE, not game code: src/shared/SaveSchema.luau as the build on live has it."
	echo "-- Live build: $full"
	echo "-- Written by tools/live-save-fixture.sh; never edit by hand. tests/specs/SaveCompat.spec.luau reads it."
	git -C "$ROOT" show "$full:$SRC" |
		sed '1{/^--!strict$/d}' |
		sed 's#require(script\.Parent:WaitForChild("CrateRules"))#require(game:GetService("ReplicatedStorage").Shared.CrateRules)#'
} >"$OUT"
if grep -q 'script\.Parent' "$OUT"; then
	echo "The live SaveSchema requires something else through script.Parent; add it to the sed line in this script:" >&2
	grep -n 'script\.Parent' "$OUT" >&2
	exit 1
fi
echo "Wrote $OUT from $full"
