#!/usr/bin/env bash
# The street board's words (BoardRules, switch streetBoard, issue 1767) in the DataStore entry Board_v1 / board, which
# every server reads each 10 minutes. Run by .github/workflows/board.yml; also works from Git Bash. Needs curl and jq.
#
#   ROBLOX_PUBLISH_KEY   Open Cloud key with universe-datastores.objects:read, :create and :update
#   UNIVERSE_ID          the experience id (not secret); the live one only with OWNER_GO_AHEAD
#   OWNER_GO_AHEAD       live only: Derek's own words that say this may change the live board
#
# Usage:  board.sh show
#         board.sh add-news <icon> <name> <YYYY-MM-DD>     an update, the newest shows first
#         board.sh add-idea <icon> <name>                  a player's idea that shipped (never a player name or id)
#         board.sh set-next <icon> <YYYY-MM-DD>            the next update's day and peek picture (boardNext)
#         board.sh remove <name>                           takes every news or idea entry with that name out
#
# <icon> is the name of one of our own icons (src/client/UI/HUD/Icons.luau, Icons.IMAGES), never an asset id. A name
# is at most 24 letters, our own words. The script refuses anything else, so the board only shows what the team wrote.
set -euo pipefail

: "${ROBLOX_PUBLISH_KEY:?set ROBLOX_PUBLISH_KEY (docs/setup-guide.md step 8)}"
: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"
LIVE_UNIVERSE_ID=${LIVE_UNIVERSE_ID:-10778773655}
ICONS=${ICONS:-$(dirname "$0")/../../src/client/UI/HUD/Icons.luau}
STORE=Board_v1
KEY=board
entry=https://apis.roblox.com/cloud/v2/universes/$UNIVERSE_ID/data-stores/$STORE/entries/$KEY

action=${1:-show}
if [ "$action" != show ] && [ "$UNIVERSE_ID" = "$LIVE_UNIVERSE_ID" ] && [ -z "$(printf '%s' "${OWNER_GO_AHEAD:-}" | tr -d '[:space:]')" ]; then
	echo "Changing the live board needs OWNER_GO_AHEAD: Derek's own words that say so. Nothing was changed." >&2
	exit 1
fi

reply=$(mktemp)
trap 'rm -f "$reply"' EXIT
call() {
	local method=$1 url=$2 wait
	shift 2
	for wait in 5 10 20 0; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' -X "$method" "$url" -H "x-api-key: $ROBLOX_PUBLISH_KEY" "$@") ||
			status=000
		case "$status" in 5?? | 429 | 000) ;; *) break ;; esac
		[ "$wait" = 0 ] && break
		sleep "$wait"
	done
	body=$(cat "$reply")
}
fail() {
	echo "Open Cloud answered HTTP $status: $body" >&2
	exit 1
}
icon_ok() {
	[[ $1 =~ ^[A-Za-z][A-Za-z0-9]*$ ]] && grep -qE "^[[:space:]]+$1 = \"rbxassetid://" "$ICONS"
}
name_ok() {
	local n
	n=$(printf '%s' "$1" | sed 's/^ *//; s/ *$//')
	[ -n "$n" ] && [ "$(printf '%s' "$n" | wc -m)" -le 24 ]
}
date_ok() {
	[[ $1 =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && date -u -d "$1" >/dev/null 2>&1
}

call GET "$entry"
value='{"news":[],"ideas":[]}'
etag=""
if [ "$status" = 200 ]; then
	jq -e '.value | type == "object"' <<<"$body" >/dev/null && value=$(jq -c '.value' <<<"$body")
	etag=$(jq -r '.etag // empty' <<<"$body")
elif [ "$status" != 404 ]; then
	fail
fi

case "$action" in
show)
	jq . <<<"$value"
	exit 0
	;;
add-news)
	[ $# -eq 4 ] || { echo "usage: board.sh add-news <icon> <name> <YYYY-MM-DD>" >&2; exit 2; }
	icon_ok "$2" || { echo "unknown icon $2 (use a name from Icons.IMAGES)" >&2; exit 2; }
	name_ok "$3" || { echo "the name must be 1 to 24 letters" >&2; exit 2; }
	date_ok "$4" || { echo "the date must be YYYY-MM-DD" >&2; exit 2; }
	value=$(jq -c --arg i "$2" --arg n "$3" --arg d "$4" '.news = ([{icon: $i, name: $n, date: $d}] + (.news // []))' <<<"$value")
	;;
add-idea)
	[ $# -eq 3 ] || { echo "usage: board.sh add-idea <icon> <name>" >&2; exit 2; }
	icon_ok "$2" || { echo "unknown icon $2 (use a name from Icons.IMAGES)" >&2; exit 2; }
	name_ok "$3" || { echo "the name must be 1 to 24 letters" >&2; exit 2; }
	value=$(jq -c --arg i "$2" --arg n "$3" '.ideas = ([{icon: $i, name: $n}] + (.ideas // []))' <<<"$value")
	;;
set-next)
	[ $# -eq 3 ] || { echo "usage: board.sh set-next <icon> <YYYY-MM-DD>" >&2; exit 2; }
	icon_ok "$2" || { echo "unknown icon $2 (use a name from Icons.IMAGES)" >&2; exit 2; }
	date_ok "$3" || { echo "the date must be YYYY-MM-DD" >&2; exit 2; }
	value=$(jq -c --arg i "$2" --arg d "$3" '.next = {icon: $i, date: $d}' <<<"$value")
	;;
remove)
	[ $# -eq 2 ] || { echo "usage: board.sh remove <name>" >&2; exit 2; }
	value=$(jq -c --arg n "$2" '.news = [(.news // [])[] | select(.name != $n)] | .ideas = [(.ideas // [])[] | select(.name != $n)]' <<<"$value")
	;;
*)
	echo "usage: board.sh show | add-news <icon> <name> <date> | add-idea <icon> <name> | set-next <icon> <date> | remove <name>" >&2
	exit 2
	;;
esac

# keep the twelve newest of each, as the game shows at most twelve
value=$(jq -c '.news = (.news[:12]) | .ideas = (.ideas[:12])' <<<"$value")
data=$(jq -cn --argjson v "$value" --arg e "$etag" 'if $e == "" then {value: $v} else {value: $v, etag: $e} end')
call PATCH "$entry?allowMissing=true" -H "Content-Type: application/json" --data "$data"
[ "$status" = 200 ] || fail
echo "The board now holds (servers read it within 10 minutes):"
jq . <<<"$value"
