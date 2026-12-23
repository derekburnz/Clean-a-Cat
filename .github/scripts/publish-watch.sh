#!/usr/bin/env bash
# One look at main (called by .github/workflows/publish-watch.yml every 20 minutes, issue 2093). A merge to main
# normally starts check.yml, and a green check starts the automatic dev publish. Twice that chain never started
# (GitHub startup failures, PR 2013 on 2026-12-07), and the dev game stayed behind until someone noticed. This puts
# the chain back by itself:
#   - the newest commit on main is under 15 minutes old: wait (the normal chain gets its time);
#   - nothing the game reads changed since the last dev publish (docs-only-since-publish.sh): nothing to do;
#   - a publish run started after that commit: nothing to do;
#   - main's required checks on that commit: running, wait; red, say so and stop (a person must look);
#     missing, wait if a check.yml run on that commit is still in the queue (it has no check runs yet), else start
#     check.yml on main with the quick set (issue 4085: full ones piled up and held every check back);
#     green, start publish.yml for dev with new_switches (as an automatic run).
# Dev only, and only when the repo variable AUTO_PUBLISH is "true". Never live, never a restart.
# Needs GH_TOKEN (actions: write, checks: read, contents: read) and GITHUB_REPOSITORY.
set -uo pipefail
cd "$(dirname "$0")"
REPO=${GITHUB_REPOSITORY:?}
REQUIRED=("Rojo sourcemap, luau-lsp, Selene, StyLua" "Unit tests, strict types, UI gate")
WAIT_MINUTES=${WAIT_MINUTES:-15}
now=${NOW:-$(date -u +%s)}

if [ "${AUTO_PUBLISH:-}" != true ]; then
	echo "AUTO_PUBLISH is not true: the automatic dev publish is off, nothing to watch."
	exit 0
fi

commit=$(gh api "repos/$REPO/commits/main") || { echo "::warning::main could not be read."; exit 0; }
tip=$(jq -r .sha <<<"$commit")
when=$(jq -r .commit.committer.date <<<"$commit")
when_s=$(date -u -d "$when" +%s)
age=$(((now - when_s) / 60))
if [ "$age" -lt "$WAIT_MINUTES" ]; then
	echo "main (${tip:0:7}) is $age minutes old; the normal chain gets $WAIT_MINUTES."
	exit 0
fi

if bash ./docs-only-since-publish.sh; then
	exit 0
fi

started=$(gh api "repos/$REPO/actions/workflows/publish.yml/runs?per_page=20&created=%3E%3D$when" --jq '.workflow_runs | length') ||
	{ echo "::warning::publish runs could not be read."; exit 0; }
if [ "${started:-0}" -gt 0 ]; then
	echo "A publish run started after ${tip:0:7}; nothing to do."
	exit 0
fi

runs=$(gh api "repos/$REPO/commits/$tip/check-runs?per_page=100" --jq '.check_runs') || { echo "::warning::check runs could not be read."; exit 0; }
missing=0
for name in "${REQUIRED[@]}"; do
	line=$(jq -r --arg n "$name" '[.[] | select(.name == $n)] | sort_by(.started_at) | last // empty | "\(.status) \(.conclusion // "")"' <<<"$runs")
	case "$line" in
	"") missing=1 ;;
	"completed success") ;;
	completed*)
		echo "::warning::main's \"$name\" on ${tip:0:7} is $line. No publish until a person fixes main."
		exit 0
		;;
	*)
		echo "\"$name\" on ${tip:0:7} is $line; waiting."
		exit 0
		;;
	esac
done

if [ "$missing" = 1 ]; then
	# a run waiting for a machine has made none of its check runs yet: that is not a chain that never started
	queued=$(gh api "repos/$REPO/actions/workflows/check.yml/runs?head_sha=$tip&per_page=100" --jq '[.workflow_runs[] | select(.status != "completed")] | length') ||
		{ echo "::warning::check runs in the queue could not be read."; exit 0; }
	if [ "${queued:-0}" -gt 0 ]; then
		echo "main's checks on ${tip:0:7} are still in the queue; waiting."
		exit 0
	fi
	echo "main's checks never ran on ${tip:0:7}; starting check.yml on main (quick set)."
	gh workflow run check.yml --repo "$REPO" --ref main -f quick=true
	exit 0
fi
echo "main (${tip:0:7}) passed its checks $age minutes ago and no dev publish started; starting one."
gh workflow run publish.yml --repo "$REPO" --ref main -f target=dev -f version_type=Published -f new_switches=true
