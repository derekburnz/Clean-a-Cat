#!/usr/bin/env bash
# board-updates.sh [repo root]: keeps the town Thank You board's update list current (issue 2605, switch boardUpdates).
#   1. checks every file in games/clean-a-cat/src/shared/BoardUpdates/: its picture is a real name in
#      src/client/UI/HUD/Icons.luau, its name is at most 24 letters, its file name starts with its date
#   2. lists the PRs merged since the newest update's date, so a thread (or the tidy pass) can add a file for each
#      player-facing one the PR missed. Needs gh (REST only).
# One update is one file: <YYYY-MM-DD>-<key>.luau returning { icon, name, date, flag?, startsAt?, endsAt? }. Kid words, no player names.
set -euo pipefail
root=${1:-$(git rev-parse --show-toplevel)}
dir=$root/games/clean-a-cat/src/shared/BoardUpdates
icons=$root/games/clean-a-cat/src/client/UI/HUD/Icons.luau
bad=0
newest=""
today=$(date -u +%F)
for f in "$dir"/*.luau; do
	base=$(basename "$f" .luau)
	icon=$(sed -n 's/.*icon = "\([A-Za-z0-9]*\)".*/\1/p' "$f")
	name=$(sed -n 's/.*name = "\([^"]*\)".*/\1/p' "$f")
	date=$(sed -n 's/.*date = "\([0-9-]*\)".*/\1/p' "$f")
	if ! grep -qE "^[[:space:]]+$icon = \"rbxassetid://[0-9]+\"" "$icons"; then
		echo "$base: picture '$icon' has no uploaded id in Icons.IMAGES" >&2
		bad=1
	fi
	if [ -z "$name" ] || [ "$(printf '%s' "$name" | wc -m)" -gt 24 ]; then
		echo "$base: name '$name' is empty or over 24 letters" >&2
		bad=1
	fi
	if [ "${base:0:10}" != "$date" ]; then
		echo "$base: file name does not start with its date $date" >&2
		bad=1
	fi
	# an update that starts later (startsAt, issue 4928) is dated ahead: it is not the newest one yet
	[[ "$date" > "$newest" && ! "$date" > "$today" ]] && newest=$date
done
echo "Newest update: $newest"
echo "PRs merged since then (add a file for each player-facing one):"
gh api -X GET search/issues -f q="repo:derekburnz/Clean-a-Cat is:pr is:merged merged:>=$newest" -f per_page=100 \
	--jq '.items[] | "  #\(.number) \(.closed_at[:10]) \(.title)"' || echo "  (GitHub could not be reached)"
exit $bad
