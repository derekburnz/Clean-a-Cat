#!/usr/bin/env bash
# Print what players sent with Send feedback (Settings and the spa feedback stand; FeedbackRules, FeedbackService,
# issues 1081, 1766 and 2046) from the DataStore Feedback_v1 through Open Cloud, so a thread or Derek reads it
# without Studio or Creator Hub. Read only: it never writes or deletes an entry.
# Run by .github/workflows/feedback.yml; also works from Git Bash on a PC with the same variables set.
#
#   ROBLOX_PUBLISH_KEY   Open Cloud key with universe-datastores.objects:read on the experience
#   UNIVERSE_ID          the experience id (not secret)
#
# Usage:  feedback.sh [day] [days] [studio]
#   day     the last UTC day to read, YYYY-MM-DD (default today)
#   days    how many days to read, ending on that day (default 1, at most 31)
#   studio  read Studio playtests' feedback (Feedback_v1_Studio) instead of the players'
#
# Each entry is the tap choice (love, hard, bug or idea, or "text" when words were sent with no choice, issue 5033), the note when one was kept, the time, the build and, since
# issue 4603 (switch feedbackSender), the sender's username and user id. Since issue 4710 (switch feedbackNoteKept) an
# entry whose typed text could not be kept says why: "note lost: empty" (Roblox's filter answered nothing), "error" (it
# could not be asked) or "hidden" (it hid all of the text). "(no note)" then means nothing was typed; on an older entry
# it can be either. Prints one line per entry, then the counts per choice. Needs curl and jq.
#
# Notes and senders: the server keeps a note only after Roblox's text filter, but the filter does not stop a child
# typing a username ("add me bob123"), and every Actions log on a public repo is public (rule 13). So in GitHub
# Actions a note or a sender shows only when SHOW_NOTES=1, which feedback.yml sets only while the repo is private;
# otherwise each line only says "note kept" and "sender kept", never what or who, and both are read in Creator
# Hub > the game > Data Stores, or with this script on the PC, where they always show.
set -euo pipefail

: "${ROBLOX_PUBLISH_KEY:?set ROBLOX_PUBLISH_KEY (docs/setup-guide.md step 8)}"
: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"
DAY=${1:-}
DAY=${DAY:-$(date -u +%Y-%m-%d)}
DAYS=${2:-}
DAYS=${DAYS:-1}
STORE=Feedback_v1
if [ "${3:-}" = studio ]; then
	STORE=Feedback_v1_Studio
fi

[[ $DAY =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && date -u -d "$DAY" >/dev/null 2>&1 || {
	echo "day must be YYYY-MM-DD, got: $DAY" >&2
	exit 2
}
[[ $DAYS =~ ^[1-9][0-9]*$ ]] && [ "$DAYS" -le 31 ] || {
	echo "days must be 1 to 31, got: $DAYS" >&2
	exit 2
}

notes=1
if [ "${GITHUB_ACTIONS:-}" = true ] && [ "${SHOW_NOTES:-0}" != 1 ]; then
	notes=0
fi

reply=$(mktemp)
all=$(mktemp)
trap 'rm -f "$reply" "$all"' EXIT
echo '[]' >"$all"
# get url -> sets $status and $body. Roblox answers 5xx or 429 now and then, so those get three more tries.
get() {
	local url=$1 wait
	for wait in 5 10 20 0; do
		status=$(curl -sS -o "$reply" -w '%{http_code}' "$url" -H "x-api-key: $ROBLOX_PUBLISH_KEY") || status=000
		case "$status" in 5?? | 429 | 000) ;; *) break ;; esac
		[ "$wait" = 0 ] && break
		sleep "$wait"
	done
	body=$(cat "$reply")
}

out() {
	echo "$1"
	if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
		echo "$1" >>"$GITHUB_STEP_SUMMARY"
	fi
}

out "## Player feedback ($STORE, universe $UNIVERSE_ID)"
if [ "$notes" = 0 ]; then
	out "Notes and senders are hidden here because this log is public. Read them in Creator Hub > the game > Data Stores > $STORE, or run feedback.sh on the PC."
fi
# Throwaway look (issue 4710), never merged: is the store or a key marked as removed? Read only, no text or name printed.
base=https://apis.roblox.com/cloud/v2/universes/$UNIVERSE_ID/data-stores
get "$base?maxPageSize=100&showDeleted=true"
echo "LOOK stores HTTP $status"
jq -r '.dataStores[]? | select(.id | startswith("Feedback")) | "LOOK store \(.id) state \(.state // "?") removed \(.deleteTime // "-") gone for good \(.expireTime // "-")"' <<<"$body" || true
jq -r '"LOOK stores listed \(.dataStores | length), marked removed: \([.dataStores[]? | select((.state // "") == "DELETED") | .id] | join(" "))"' <<<"$body" || true
get "$base/$STORE/entries?maxPageSize=100&showDeleted=true"
echo "LOOK keys HTTP $status $(jq -c '{code, error: (.error.code? // null)}' <<<"$body" 2>/dev/null | head -c 150)"
jq -r '.dataStoreEntries[]? | "LOOK key \(.id) state \(.state // "?")"' <<<"$body" || true
for key in 2026-12-28 2026-12-27 2026-12-26 2026-12-25 2026-12-24 2026-12-23 2026-12-22 2026-12-21 2026-12-20; do
	get "$base/$STORE/entries/$key:listRevisions?maxPageSize=20"
	echo "LOOK versions of $key HTTP $status"
	jq -r '.dataStoreEntries[]? | "LOOK version \(.revisionCreateTime) state \(.state // "?")"' <<<"$body" || true
done
for ((back = DAYS - 1; back >= 0; back--)); do
	key=$(date -u -d "$DAY - $back day" +%Y-%m-%d) # FeedbackRules.dayKey
	get "https://apis.roblox.com/cloud/v2/universes/$UNIVERSE_ID/data-stores/$STORE/entries/$key"
	if [ "$status" = 404 ]; then
		out ""
		out "### $key: nothing sent"
		continue
	fi
	if [ "$status" != 200 ]; then
		echo "Open Cloud answered HTTP $status for $key: $body" >&2
		exit 1
	fi
	list=$(jq -c '[(.value // []) | if type == "array" then .[] else empty end | select(type == "object")]' <<<"$body")
	out ""
	out "### $key: $(jq length <<<"$list") sent"
	# time UTC, choice, build, note, sender (only where notes show); a note's line breaks and pipes become spaces so one entry stays one line
	while IFS= read -r line; do
		out "- $line"
	done < <(jq -r --argjson show "$notes" '.[] | "\((.at // 0) | strftime("%H:%M")) UTC  \(.choice // "?")  build \(.placeVersion // "?")  \(if (.noteLost | IN("empty", "error", "hidden")) then "(note lost: \(.noteLost))" elif (.note | type) != "string" then "(no note)" elif $show == 1 then (.note | gsub("[\\r\\n|]"; " ")) else "(note kept)" end)\(if $show == 1 and (.name | type) == "string" then "  from \(.name) (\(.userId // "?"))" elif (.name | type) == "string" and (.userId | type) == "number" then "  (sender kept)" else "" end)"' <<<"$list")
	jq -c --argjson add "$list" '. + $add' "$all" >"$all.next" && mv "$all.next" "$all"
done

out ""
out "### Counts"
out "$(jq -r 'length as $n | "total \($n), with a note \([.[] | select((.note | type) == "string")] | length), note lost \([.[] | select(.noteLost | IN("empty", "error", "hidden"))] | length)", (group_by(.choice) | map("\(.[0].choice // "?"): \(length)") | join(", "))' "$all")"
