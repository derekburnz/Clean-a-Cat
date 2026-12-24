#!/usr/bin/env bash
# full-pass.sh: which commit of main can go live right now (issue 4248).
#
# A live publish needs a full check pass of its commit's files (publish.yml). The full check watch
# (.github/workflows/full-watch.yml) keeps one ready, so a live push takes the commit this prints and starts no
# 90 minute run of its own:
#
#   bash games/clean-a-cat/tools/full-pass.sh          newest commit of main with a full pass, and what it leaves out
#   bash games/clean-a-cat/tools/full-pass.sh --sha    only that commit's full sha (for a script)
#   bash games/clean-a-cat/tools/full-pass.sh --max 60 look further back than the newest 30 commits
#
# A commit counts when check.yml kept a pass for it (artifact full-check-passed-<sha>) or for the very same files
# (full-check-passed-inputs-<hash of tools/check-inputs.sh>: a commit that differs from a passed one only in
# documents). It also says whether a full run is going and whether the tip's files went red, so nobody starts a
# second run beside one that is half done. Read only. Exit 0 with a commit, 1 when none of the commits looked at has
# a pass, 2 when GitHub or git could not be read.
# Needs the `gh` CLI (REST calls only, so it works on a cloud thread) and a clone that can fetch main.
set -uo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
REPO=${FULL_PASS_REPO:-derekburnz/Clean-a-Cat}
MAX=30
ONLY_SHA=0
while [ $# -gt 0 ]; do
	case "$1" in
	--sha) ONLY_SHA=1 ;;
	--max) MAX=${2:?--max needs a number}; shift ;;
	*) echo "usage: full-pass.sh [--sha] [--max N]" >&2; exit 64 ;;
	esac
	shift
done
KEPT='[.artifacts[] | select((.expired | not) and (.workflow_run.head_repository_id == .workflow_run.repository_id))] | length'
note() { [ "$ONLY_SHA" = 1 ] || echo "$*"; }
kept() { # kept <artifact name>: how many unexpired ones this repo's runs hold
	gh api "repos/$REPO/actions/artifacts?name=$1&per_page=20" --jq "$KEPT" || { echo "full-pass: GitHub could not be read." >&2; exit 2; }
}

cd "$ROOT"
git fetch -q origin main || { echo "full-pass: main could not be fetched." >&2; exit 2; }
mapfile -t commits < <(git rev-list --first-parent -n "$MAX" FETCH_HEAD)
tip=${commits[0]}
tiphash=$(bash games/clean-a-cat/tools/check-inputs.sh "$tip") || exit 2

found="" behind=0 how="" lasthash="" lastanswer=0
for c in "${commits[@]}"; do
	h=$(bash games/clean-a-cat/tools/check-inputs.sh "$c") || exit 2
	if [ "$h" != "$lasthash" ]; then
		lasthash=$h
		lastanswer=$(kept "full-check-passed-inputs-$h")
	fi
	if [ "${lastanswer:-0}" -gt 0 ]; then
		found=$c how="its files (hash $h) passed the full check"
		break
	fi
	if [ "$(kept "full-check-passed-$c")" -gt 0 ]; then
		found=$c how="the full check passed on this commit"
		# every later commit with the same files is as good: take the newest of them
		for ((i = behind - 1; i >= 0; i--)); do
			[ "$(bash games/clean-a-cat/tools/check-inputs.sh "${commits[i]}")" = "$h" ] || break
			found=${commits[i]} behind=$i how="the full check passed on ${c:0:8}, and only documents changed up to here"
		done
		break
	fi
	behind=$((behind + 1))
done

if [ -z "$found" ]; then
	note "None of main's newest $MAX commits has a full check pass."
else
	if [ "$ONLY_SHA" = 1 ]; then
		echo "$found"
	else
		echo "Ready for live: $found"
		echo "  $how."
		if [ "$behind" = 0 ]; then
			echo "  This is main's tip: nothing is left out."
		else
			echo "  It is $behind commits behind main's tip. Not in it (a * marks a change to more than documents):"
			prev=$found
			for ((i = behind - 1; i >= 0; i--)); do
				mark=" "
				[ "$(bash games/clean-a-cat/tools/check-inputs.sh "${commits[i]}")" = "$(bash games/clean-a-cat/tools/check-inputs.sh "$prev")" ] || mark="*"
				# a merge commit's first body line is the pull request's title
				echo "   $mark $(git log -1 --format='%h %s: %b' "${commits[i]}" | head -1 | sed -E 's/Merge pull request (#[0-9]+) from [^:]*/\1/' | cut -c1-110)"
				prev=${commits[i]}
			done
		fi
	fi
fi

# What is on its way for the tip, so nobody starts a second full run beside it.
if [ "$ONLY_SHA" = 0 ] && { [ -z "$found" ] || [ "$behind" != 0 ]; }; then
	red=$(kept "full-check-failed-inputs-$tiphash")
	[ "${red:-0}" -gt 0 ] && echo "The full check went RED $red time(s) on the tip's files: fix main first (skill routine-upkeep, section 1)."
	going=$(gh api "repos/$REPO/actions/workflows/check.yml/runs?event=workflow_dispatch&per_page=30" \
		--jq '.workflow_runs[] | select(.status != "completed") | "\(.id) started \(.run_started_at)"') || going=""
	if [ -n "$going" ]; then
		echo "Check runs started by hand or by the watch that are still going (a full one takes about 90 minutes; the commit it checks is in its summary):"
		echo "$going" | sed 's/^/   run /'
	else
		echo "No full run is going. The watch starts one once main's newest commit has a green check; to start it now: gh workflow run full-watch.yml, or check.yml with commit <sha>."
	fi
fi
[ -n "$found" ]
