#!/usr/bin/env bash
# Run a Luau file inside a real Roblox server for one place version (Open Cloud Luau Execution), print what it
# printed, and exit non-zero when the task fails. In a task the place's own scripts do not run and physics is off;
# the script can require any ModuleScript in the place. Changes it makes to the data model are thrown away, but
# DataStore calls are real, so the scripts here never start services.
#
#   ROBLOX_PUBLISH_KEY   Open Cloud API key with luau-execution-sessions Write on the experience (dev or live); the
#                        workflow passes the same secret it publishes with (ROBLOX_GROUP_KEY on dev, OWNER_KEY on live)
#   UNIVERSE_ID, PLACE_ID  the experience and its start place (publish.yml sets both)
#
# Usage, from games/clean-a-cat:  tools/opencloud/run-luau.sh tools/opencloud/Smoke.luau <place version | latest>
# "latest" runs against the place's newest version (the Open Cloud path with no version); the task path it prints
# names the version that ran.
# Needs curl and jq (both on GitHub's ubuntu runners).
# Exit codes: 0 the task completed, 1 it failed (or could not be followed), 3 the key may not run Luau tasks here
# (HTTP 401 or 403 when creating it), so the caller can tell a missing key scope from a broken build.
set -euo pipefail
cd "$(dirname "$0")/../.."

SCRIPT=${1:?script file}
VERSION=${2:?place version, as printed by publish.sh, or latest}
: "${UNIVERSE_ID:?set UNIVERSE_ID to the experience id}"
: "${PLACE_ID:?set PLACE_ID to the start place id}"
: "${ROBLOX_PUBLISH_KEY:?set ROBLOX_PUBLISH_KEY (docs/setup-guide.md step 8)}"
API=https://apis.roblox.com/cloud/v2

reply=$(mktemp)
trap 'rm -f "$reply"' EXIT
call() { # method url [json body] -> sets $status and $body
	if [ $# -ge 3 ]; then
		status=$(curl -sS -o "$reply" -w '%{http_code}' -X "$1" "$2" -H "x-api-key: $ROBLOX_PUBLISH_KEY" \
			-H "Content-Type: application/json" --data "$3")
	else
		status=$(curl -sS -o "$reply" -w '%{http_code}' -X "$1" "$2" -H "x-api-key: $ROBLOX_PUBLISH_KEY")
	fi
	body=$(cat "$reply")
}

request=$(jq -n --rawfile script "$SCRIPT" '{script: $script, timeout: "180s"}')
# Roblox answers 5xx or a busy 409 now and then, so those and 429 get
# three more tries over about two and a half minutes. A task started by one that went through anyway just runs on
# its own; this script follows the last one.
for wait in 20 40 80 0; do
	if [ "$VERSION" = latest ]; then
		call POST "$API/universes/$UNIVERSE_ID/places/$PLACE_ID/luau-execution-session-tasks" "$request"
	else
		call POST "$API/universes/$UNIVERSE_ID/places/$PLACE_ID/versions/$VERSION/luau-execution-session-tasks" "$request"
	fi
	case "$status" in
	5?? | 429 | 409) ;;
	*) break ;;
	esac
	[ "$wait" = 0 ] && break
	echo "Creating the task answered HTTP $status; trying again in ${wait}s." >&2
	sleep "$wait"
done
created=$body
if [ "$status" != 200 ]; then
	echo "Creating the task answered HTTP $status: $created" >&2
	if [ "$status" = 401 ] || [ "$status" = 403 ]; then
		echo "The key needs luau-execution-sessions Write on universe $UNIVERSE_ID." >&2
		exit 3
	fi
	exit 1
fi
task_path=$(jq -r .path <<<"$created")
echo "Task $task_path"

deadline=$((SECONDS + 240))
while :; do
	sleep 3
	call GET "$API/$task_path"
	task=$body
	state=$(jq -r '.state // "UNKNOWN"' <<<"$task" 2>/dev/null || echo "HTTP $status")
	case "$state" in
	COMPLETE | FAILED | CANCELLED) break ;;
	esac
	if [ "$SECONDS" -gt "$deadline" ]; then
		echo "Gave up waiting; last state $state" >&2
		exit 1
	fi
done

echo "== output of $SCRIPT"
# The logs call can answer a brief 5xx or 429 too (a 503 page in place of the output, issue 3644): try it again.
for wait in 5 10 0; do
	call GET "$API/$task_path/logs?maxPageSize=10000"
	case "$status" in
	5?? | 429) ;;
	*) break ;;
	esac
	[ "$wait" = 0 ] && break
	echo "Reading the task's output answered HTTP $status; trying again in ${wait}s." >&2
	sleep "$wait"
done
jq -r '.luauExecutionSessionTaskLogs[]?.messages[]?' <<<"$body" 2>/dev/null || printf '%s\n' "$body"

if [ "$state" = COMPLETE ]; then
	echo "== $state: $(jq -c '.output' <<<"$task")"
	exit 0
fi
echo "== $state: $(jq -c '.error' <<<"$task")" >&2
exit 1
