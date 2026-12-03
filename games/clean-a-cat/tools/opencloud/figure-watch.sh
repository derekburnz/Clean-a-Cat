#!/usr/bin/env bash
# Read what the dev game counted about its own customers (switch figureWatch, issue 1579, src/shared/WatchRules.luau).
# Each device measures every customer at a door and the server keeps the day's totals in the DataStore
# WatchRules.STORE, one entry a UTC day: customers measured and customers found split, apart for customers the
# device built (switch localCustomers on) and customers the server built. This prints the last days, newest first.
# Read only: it never writes. Run by .github/workflows/watch.yml; also works from Git Bash. Needs curl and jq.
#
#   ROBLOX_PUBLISH_KEY   Open Cloud key with universe-datastores.objects:read
#   UNIVERSE_ID          the experience id (not secret)
#
# Usage, from games/clean-a-cat:  tools/opencloud/figure-watch.sh [days, default 3]
# Exit code 0 also when no entry exists yet (nobody played with the switch on); 1 when Open Cloud refuses.
set -euo pipefail

: "${ROBLOX_PUBLISH_KEY:?set ROBLOX_PUBLISH_KEY (docs/setup-guide.md step 8)}"
: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"
DAYS=${1:-3}
case "$DAYS" in '' | *[!0-9]*) echo "usage: figure-watch.sh [days]" >&2; exit 2 ;; esac

RULES=${RULES:-$(dirname "$0")/../../src/shared/WatchRules.luau}
STORE=$(grep -oE '^WatchRules\.STORE = "[A-Za-z0-9_]+"' "$RULES" | grep -oE '"[A-Za-z0-9_]+"' | tr -d '"')
[ -n "$STORE" ] || { echo "WatchRules.STORE not found in $RULES" >&2; exit 1; }
entries=https://apis.roblox.com/cloud/v2/universes/$UNIVERSE_ID/data-stores/$STORE/entries

reply=$(mktemp)
trap 'rm -f "$reply"' EXIT
call() { # url -> sets $status and $body; 5xx and 429 get three more tries
	local wait
	for wait in 5 10 20 0; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' "$1" -H "x-api-key: $ROBLOX_PUBLISH_KEY") || status=000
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

line() { # label, counts object
	jq -r --arg label "$1" '"  \($label): \(.looks // 0) customers measured in \(.reports // 0) reports, \(.splits // 0) split" + (if (.splits // 0) > 0 then " (worst part \(.worst // 0) studs out of reach)" else "" end)' <<<"$2"
}

echo "Customers the dev game measured on players' devices (store $STORE, universe $UNIVERSE_ID)"
found=0
splitsOwn=0
for back in $(seq 0 $((DAYS - 1))); do
	day=$(date -u -d "-$back day" +%Y-%m-%d)
	call "$entries/$day"
	case "$status" in
	200)
		value=$(jq -c '.value' <<<"$body")
		found=$((found + 1))
		echo "$day (place version $(jq -r '.version // "?"' <<<"$value"), last written $(date -u -d "@$(jq -r '.at // 0' <<<"$value")" +%H:%M) UTC)"
		line "built on the device (localCustomers on)" "$(jq -c '.device // {}' <<<"$value")"
		line "built by the server (localCustomers off)" "$(jq -c '.server // {}' <<<"$value")"
		splitsOwn=$((splitsOwn + $(jq -r '.device.splits // 0' <<<"$value")))
		;;
	404) echo "$day: nothing counted" ;;
	*)
		echo "Open Cloud answered HTTP $status: $body" >&2
		case "$status" in
		401 | 403) echo "The key needs universe-datastores.objects:read on universe $UNIVERSE_ID for the store $STORE." >&2 ;;
		esac
		exit 1
		;;
	esac
done
if [ "$found" = 0 ]; then
	echo "No entry in the last $DAYS days: nobody stood at a door with figureWatch on, or no server has written yet (they write every two minutes)."
fi
echo "WATCH_DEVICE_SPLITS=$splitsOwn"
