#!/usr/bin/env bash
# Remove every Send feedback entry one player sent (FeedbackRules, switch feedbackSender, issue 4603), for a Roblox
# data deletion request (right to erasure). Walks the day keys of Feedback_v1 and Feedback_v1_Studio from the first
# day a sender was kept to today and takes out the entries with that user id; everyone else's stay as they are.
# Run by .github/workflows/feedback-erase.yml; also works from Git Bash on a PC with the same variables set.
#
#   ROBLOX_PUBLISH_KEY   Open Cloud key with universe-datastores.objects read and update on the experience
#   UNIVERSE_ID          the experience id (not secret)
#   ERASE_USER_ID        the user id to remove. Never an argument and never printed: Actions logs are public (rule 13)
#
# Usage:  feedback-erase.sh [apply]
#   without apply it only counts what it would remove. An entry cannot be brought back in the game once removed.
#
# Each day is read, changed and written back with the entry's etag, so a feedback sent in between is never lost: the
# write is refused and the day is read again. Roblox itself drops the old version of a key after 30 days.
# Needs curl and jq.
set -euo pipefail

: "${ROBLOX_PUBLISH_KEY:?set ROBLOX_PUBLISH_KEY (docs/setup-guide.md step 8)}"
: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"
[[ ${ERASE_USER_ID:-} =~ ^[1-9][0-9]{0,15}$ ]] || {
	echo "ERASE_USER_ID must be a Roblox user id (digits only)" >&2
	exit 2
}
case "${1:-}" in
"" | apply) ;;
*)
	echo "usage: feedback-erase.sh [apply]" >&2
	exit 2
	;;
esac
APPLY=${1:-}
FIRST_DAY=${FIRST_DAY:-2026-12-25} # no entry before this day has a sender

reply=$(mktemp)
payload=$(mktemp)
trap 'rm -f "$reply" "$payload"' EXIT

# call method url [curl args]: sets $status, the answer is in $reply. 5xx and 429 get three more tries.
call() {
	local method=$1 url=$2 wait
	shift 2
	for wait in 5 10 20 0; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' -X "$method" "$url" -H "x-api-key: $ROBLOX_PUBLISH_KEY" "$@") ||
			status=000
		case "$status" in 5?? | 429 | 000) ;; *) return ;; esac
		[ "$wait" = 0 ] || sleep "$wait"
	done
}

# An answer can hold players' entries, so a failure names only the status and the day.
fail() {
	echo "Open Cloud answered HTTP $status for $1" >&2
	exit 1
}

today=$(date -u +%Y-%m-%d)
total=0
for store in Feedback_v1 Feedback_v1_Studio; do
	day=$FIRST_DAY
	while [[ ! $day > $today ]]; do
		url=https://apis.roblox.com/cloud/v2/universes/$UNIVERSE_ID/data-stores/$store/entries/$day
		for try in 1 2 3 4 5; do
			call GET "$url"
			[ "$status" = 404 ] && break
			[ "$status" = 200 ] || fail "$store $day"
			found=$(jq --arg id "$ERASE_USER_ID" \
				'[(.value | if type == "array" then .[] else empty end) | objects | select((.userId | tostring) == $id)] | length' "$reply")
			[ "$found" = 0 ] && break
			if [ "$APPLY" != apply ]; then
				total=$((total + found))
				break
			fi
			jq -c --arg id "$ERASE_USER_ID" \
				'{value: [.value[] | select((type == "object" and (.userId | tostring) == $id) | not)], etag: .etag}' \
				"$reply" >"$payload"
			jq -e '.etag | type == "string" and . != ""' "$payload" >/dev/null || {
				echo "$store $day came with no etag, so nothing was written" >&2
				exit 1
			}
			call PATCH "$url" -H 'content-type: application/json' --data-binary "@$payload"
			if [ "$status" = 200 ]; then
				total=$((total + found))
				break
			fi
			# someone sent feedback in between (the etag no longer fits): read the day again
			case "$status" in 400 | 409 | 412) [ "$try" -lt 5 ] || fail "$store $day (write)" ;; *) fail "$store $day (write)" ;; esac
		done
		day=$(date -u -d "$day + 1 day" +%Y-%m-%d)
	done
done

if [ "$APPLY" = apply ]; then
	echo "Removed $total entries of that user."
else
	echo "Found $total entries of that user. Nothing removed: run again with apply."
fi
