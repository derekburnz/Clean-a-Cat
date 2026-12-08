#!/usr/bin/env bash
# The store's codes (CodeRules, switch codes, issue 1769) in the DataStore entry Codes_v1 / codes, which servers read
# each 5 minutes. Run by .github/workflows/codes.yml; also works from Git Bash. Needs curl and jq.
# Codes are never written in the repo. They are for giving out (Growth decides when), so a run's log may show one.
#
#   ROBLOX_PUBLISH_KEY   Open Cloud key with universe-datastores.objects:read, :create and :update
#   UNIVERSE_ID          the experience id (not secret); the live one only with OWNER_GO_AHEAD
#   OWNER_GO_AHEAD       live only: Derek's own words that say this may change the live codes
#
# Usage:  codes.sh show
#         codes.sh add <CODE> coins <amount 1..100000> <last day YYYY-MM-DD>
#         codes.sh add <CODE> crate <kind> <count 1..10> <last day>
#         codes.sh add <CODE> supply <item> <uses 1..99> <last day>
#         codes.sh remove <CODE>
# A code is 3 to 20 capitals and digits. It pays once a player, through its last day (UTC). Rewards are free things
# only: coins, crates or spa supplies, never anything Robux buys only.
set -euo pipefail

: "${ROBLOX_PUBLISH_KEY:?set ROBLOX_PUBLISH_KEY (docs/setup-guide.md step 8)}"
: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"
LIVE_UNIVERSE_ID=${LIVE_UNIVERSE_ID:-10778773655}
entry=https://apis.roblox.com/cloud/v2/universes/$UNIVERSE_ID/data-stores/Codes_v1/entries/codes

action=${1:-show}
if [ "$action" != show ] && [ "$UNIVERSE_ID" = "$LIVE_UNIVERSE_ID" ] && [ -z "$(printf '%s' "${OWNER_GO_AHEAD:-}" | tr -d '[:space:]')" ]; then
	echo "Changing the live codes needs OWNER_GO_AHEAD: Derek's own words that say so. Nothing was changed." >&2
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
code_ok() { [[ $1 =~ ^[A-Z0-9]{3,20}$ ]]; }
date_ok() { [[ $1 =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && date -u -d "$1" >/dev/null 2>&1; }
num_ok() { [[ $1 =~ ^[0-9]+$ ]] && [ "$1" -ge 1 ] && [ "$1" -le "$2" ]; }
name_ok() { [[ $1 =~ ^[A-Za-z][A-Za-z0-9]{0,39}$ ]]; }

call GET "$entry"
value='{}'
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
add)
	code=${2:-}
	kind=${3:-}
	code_ok "$code" || { echo "a code is 3 to 20 capitals and digits" >&2; exit 2; }
	case "$kind" in
	coins)
		[ $# -eq 5 ] && num_ok "$4" 100000 && date_ok "$5" || { echo "usage: codes.sh add <CODE> coins <1..100000> <YYYY-MM-DD>" >&2; exit 2; }
		value=$(jq -c --arg c "$code" --argjson n "$4" --arg d "$5" '.[$c] = {coins: $n, ends: $d}' <<<"$value")
		;;
	crate | supply)
		max=$([ "$kind" = crate ] && echo 10 || echo 99)
		[ $# -eq 6 ] && name_ok "$4" && num_ok "$5" "$max" && date_ok "$6" || { echo "usage: codes.sh add <CODE> $kind <name> <1..$max> <YYYY-MM-DD>" >&2; exit 2; }
		value=$(jq -c --arg c "$code" --arg k "$kind" --arg i "$4" --argjson n "$5" --arg d "$6" '.[$c] = {($k): $i, count: $n, ends: $d}' <<<"$value")
		;;
	*)
		echo "the reward is coins, crate or supply" >&2
		exit 2
		;;
	esac
	;;
remove)
	code=${2:-}
	code_ok "$code" || { echo "usage: codes.sh remove <CODE>" >&2; exit 2; }
	value=$(jq -c --arg c "$code" 'del(.[$c])' <<<"$value")
	;;
*)
	echo "usage: codes.sh show | add <CODE> coins|crate|supply ... | remove <CODE>" >&2
	exit 2
	;;
esac

data=$(jq -cn --argjson v "$value" --arg e "$etag" 'if $e == "" then {value: $v} else {value: $v, etag: $e} end')
call PATCH "$entry?allowMissing=true" -H "Content-Type: application/json" --data "$data"
[ "$status" = 200 ] || fail
echo "The codes now (servers read them within 5 minutes):"
jq . <<<"$value"
