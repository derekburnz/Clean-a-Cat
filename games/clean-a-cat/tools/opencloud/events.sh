#!/usr/bin/env bash
# Read or change the live events list (src/shared/EventRules.luau; issue 1399). Every server reads it once a minute
# and starts and ends each event on the server clock, with no publish and no restart. A record outside EventRules'
# caps is dropped whole by the servers, so this script checks the same caps before it writes.
# Run by .github/workflows/events.yml; also works from Git Bash with the same variables. Needs curl and jq.
#
#   ROBLOX_PUBLISH_KEY   Open Cloud key with universe-datastores.objects:read, :create and :update
#   UNIVERSE_ID          the experience id (not secret)
#   STORE_SUFFIX         optional: "_dev" for the list Studio playtests read
#
# Usage:  events.sh show
#         events.sh add <id> <start> <hours> <effects>
#             start: "now" or a UTC time such as 2026-12-05T17:00Z; hours: 0.5 to 72
#             effects: comma split, e.g. "coins=2,visitors=1.5,freeBow"
#         events.sh remove <id>
#         events.sh tidy          (drops events that have ended)
set -euo pipefail

: "${ROBLOX_PUBLISH_KEY:?set ROBLOX_PUBLISH_KEY (docs/setup-guide.md step 8)}"
: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"

RULES=${RULES:-$(dirname "$0")/../../src/shared/EventRules.luau}
[ -f "$RULES" ] || { echo "EventRules.luau not found at $RULES" >&2; exit 1; }
read_const() { grep -oE "^EventRules\.$1 = \"[A-Za-z0-9_]+\"" "$RULES" | grep -oE '"[A-Za-z0-9_]+"' | tr -d '"'; }
STORE=$(read_const STORE)
ENTRY=$(read_const ENTRY)
[ -n "$STORE" ] && [ -n "$ENTRY" ] || { echo "EventRules.STORE or ENTRY not found in $RULES" >&2; exit 1; }
STORE=$STORE${STORE_SUFFIX:-}
entries=https://apis.roblox.com/cloud/v2/universes/$UNIVERSE_ID/data-stores/$STORE/entries

usage() {
	echo "usage: events.sh show | add <id> <start> <hours> <effects> | remove <id> | tidy" >&2
	exit 2
}

reply=$(mktemp)
trap 'rm -f "$reply"' EXIT
call() {
	local method=$1 url=$2 wait
	shift 2
	for wait in 5 10 20 0; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' -X "$method" "$url" -H "x-api-key: $ROBLOX_PUBLISH_KEY" "$@") ||
			status=000
		case "$status" in
		5?? | 429 | 000) ;;
		*) break ;;
		esac
		[ "$wait" = 0 ] && break
		echo "Open Cloud answered HTTP $status; trying again in ${wait}s." >&2
		sleep "$wait"
	done
	body=$(cat "$reply")
}
fail() {
	echo "Open Cloud answered HTTP $status: $body" >&2
	case "$status" in
	401 | 403) echo "The key needs universe-datastores.objects:read, :create and :update on universe $UNIVERSE_ID." >&2 ;;
	esac
	exit 1
}

# LIST is the list as JSON ("[]" when there is none), ETAG its etag.
load() {
	call GET "$entries/$ENTRY"
	LIST="[]" ETAG=""
	if [ "$status" = 200 ]; then
		if jq -e '.value | type == "array"' <<<"$body" >/dev/null; then
			LIST=$(jq -c '.value' <<<"$body")
		fi
		ETAG=$(jq -r '.etag // empty' <<<"$body")
	elif [ "$status" != 404 ]; then
		fail
	fi
}
# Writes $1 as the list; with an etag, Open Cloud refuses it if the list changed since it was read.
write() {
	local data
	data=$(jq -cn --argjson v "$1" --arg e "$ETAG" 'if $e == "" then {value: $v} else {value: $v, etag: $e} end')
	call PATCH "$entries/$ENTRY?allowMissing=true" -H "Content-Type: application/json" --data "$data"
	if [ "$status" != 200 ]; then
		echo "Could not write the list. If Open Cloud says it changed since it was read, run the workflow again." >&2
		fail
	fi
	LIST=$1
}
show() {
	local now
	now=$(date -u +%s)
	echo "== $STORE, entry $ENTRY (servers pick a change up within about 60 s)"
	if [ "$LIST" = "[]" ]; then
		echo "(no events)"
	fi
	jq -r --argjson now "$now" '.[] | "\(.id): \(.start | todate) to \(.["end"] | todate), \(.effects | to_entries | map("\(.key)=\(.value)") | join(", ")) (\(if .["end"] <= $now then "ended" elif .start <= $now then "RUNNING" else "later" end))"' <<<"$LIST"
	if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
		jq -r '.[] | "- `\(.id)`: \(.start | todate) to \(.["end"] | todate), \(.effects | to_entries | map("\(.key)=\(.value)") | join(", "))"' <<<"$LIST" >>"$GITHUB_STEP_SUMMARY"
	fi
}

# effects "coins=2,freeBow" as a checked JSON object (the caps in EventRules.EFFECTS).
effects_json() {
	local out='{}' part name value
	IFS=',' read -ra parts <<<"$1"
	for part in "${parts[@]}"; do
		part=$(echo "$part" | tr -d '[:space:]')
		[ -n "$part" ] || continue
		name=${part%%=*}
		value=${part#*=}
		case "$name" in
		coins | rareRush) max=2 ;;
		visitors) max=3 ;;
		freeBow)
			out=$(jq -c '.freeBow = true' <<<"$out")
			continue
			;;
		*) echo "unknown effect $name (coins, visitors, rareRush, freeBow)" >&2; exit 2 ;;
		esac
		if ! jq -en --arg v "$value" --argjson max "$max" '($v | tonumber) as $n | $n >= 1 and $n <= $max' >/dev/null 2>&1; then
			echo "$name=$value is outside 1 to $max" >&2
			exit 2
		fi
		out=$(jq -c --arg k "$name" --arg v "$value" '.[$k] = ($v | tonumber)' <<<"$out")
	done
	[ "$out" != '{}' ] || { echo "no effects given" >&2; exit 2; }
	echo "$out"
}

case "${1:-}" in
show)
	load
	show
	;;
add)
	id=${2:-} start=${3:-} hours=${4:-} effects=${5:-}
	[[ "$id" =~ ^[A-Za-z0-9_-]{1,40}$ ]] || { echo "the id is 1 to 40 letters, digits, _ or -" >&2; usage; }
	[ -n "$start" ] && [ -n "$hours" ] && [ -n "$effects" ] || usage
	if [ "$start" = now ]; then
		from=$(date -u +%s)
	else
		from=$(date -u -d "$start" +%s) || { echo "cannot read the start time $start" >&2; exit 2; }
	fi
	jq -en --arg h "$hours" '($h | tonumber) as $n | $n >= 0.5 and $n <= 72' >/dev/null 2>&1 ||
		{ echo "hours must be 0.5 to 72" >&2; exit 2; }
	to=$(jq -n --argjson f "$from" --arg h "$hours" '$f + (($h | tonumber) * 3600 | floor)')
	fx=$(effects_json "$effects")
	load
	record=$(jq -cn --arg id "$id" --argjson s "$from" --argjson e "$to" --argjson fx "$fx" '{id: $id, start: $s, end: $e, effects: $fx}')
	write "$(jq -c --arg id "$id" --argjson r "$record" 'map(select(.id != $id)) + [$r]' <<<"$LIST")"
	echo "Added $id"
	show
	;;
remove)
	id=${2:-}
	[ -n "$id" ] || usage
	load
	write "$(jq -c --arg id "$id" 'map(select(.id != $id))' <<<"$LIST")"
	echo "Removed $id"
	show
	;;
tidy)
	load
	write "$(jq -c --argjson now "$(date -u +%s)" 'map(select(.["end"] > $now))' <<<"$LIST")"
	echo "Dropped the events that have ended"
	show
	;;
*) usage ;;
esac
