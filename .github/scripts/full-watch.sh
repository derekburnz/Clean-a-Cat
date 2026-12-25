#!/usr/bin/env bash
# One look at main, to keep a full check pass ready for a live push (issue 4248; called by
# .github/workflows/full-watch.yml after every check run on main and every hour).
#
# A live publish needs a full pass of its commit's files (publish.yml), and a full run takes about 90 minutes. Until
# 2026-12-24 a person started that run when Derek said "send it to live", so every live push began with the wait.
# This starts the run ahead of time, with nobody asking, and never more than one at a time:
#   - the repo variable ROLLING_FULL_CHECK is "false": off, nothing to do;
#   - three or more check runs wait for a machine: wait (pull requests and publishes come first, issue 4085);
#   - a full run is already going, whoever started it: wait (it ends within two hours; its end starts this again). A nightly
#     run GitHub starts while this one goes waits for it in check.yml's queue `check-full` (issue 4329);
#   - the newest commit of main whose own check (the quick set every merge gets) is green is the one to check. One
#     that is red or still running is never given 26 machines;
#   - its files already have a full pass (the same commit, or one that differs only in documents): nothing to do;
#   - its files went red in two full runs: nothing more until main changes (a person or the nightly issue has it;
#     skill routine-upkeep section 1). One red gets a second run, because a dropped runner turns a run red too;
#   - else start check.yml on main with `commit` set to that commit: the full set.
# So on a busy night a full run follows the last one, each on the newest green commit, and the newest pass is at most
# about two runs old; on a quiet day one run follows the merge and nothing runs after it. It files no issue and
# changes nothing in Roblox. It only reads GitHub and starts check.yml.
# Needs GH_TOKEN (actions: write, contents: read) and GITHUB_REPOSITORY.
set -uo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
REPO=${GITHUB_REPOSITORY:?}
QUEUE_LIMIT=${QUEUE_LIMIT:-3}
MOTION_JOB="Line check, flat customers, every effect running" # skipped in a quick run, so it tells the two apart
# only an artifact kept by a run of this repo counts, as in publish.yml
KEPT='[.artifacts[] | select((.expired | not) and (.workflow_run.head_repository_id == .workflow_run.repository_id))] | length'

say() { echo "$*"; [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "$*" >>"$GITHUB_STEP_SUMMARY"; return 0; }
unread() { echo "::warning::$1 could not be read; nothing started."; exit 0; }

# The hash of the files the checks read at a commit (tools/check-inputs.sh). The test gives its own.
inputs_hash() {
	if [ -n "${FULL_WATCH_HASH_CMD:-}" ]; then
		$FULL_WATCH_HASH_CMD "$1"
	else
		git -C "$ROOT" fetch -q --depth=1 --filter=blob:none origin "$1" &&
			bash "$ROOT/games/clean-a-cat/tools/check-inputs.sh" FETCH_HEAD
	fi
}

if [ "${ROLLING_FULL_CHECK:-}" = false ]; then
	say "ROLLING_FULL_CHECK is false: no full check is started ahead of a live push."
	exit 0
fi

queued=$(gh api "repos/$REPO/actions/workflows/check.yml/runs?status=queued&per_page=1" --jq '.total_count') || unread "The check queue"
if [ "${queued:-0}" -ge "$QUEUE_LIMIT" ]; then
	say "$queued check runs wait for a machine; no full run is started on top of them."
	exit 0
fi

# Full runs come from a hand start or the nightly schedule. A hand start can also be a quick one (the dev watch).
for event in workflow_dispatch schedule; do
	going=$(gh api "repos/$REPO/actions/workflows/check.yml/runs?event=$event&per_page=30" --jq '.workflow_runs[] | select(.status != "completed") | .id') ||
		unread "The check runs in progress"
	for id in $going; do
		motion=$(gh api "repos/$REPO/actions/runs/$id/jobs?per_page=100" --jq "[.jobs[] | select(.name == \"$MOTION_JOB\")][0].conclusion // \"\"") ||
			unread "The jobs of run $id"
		if [ "$motion" != skipped ]; then
			say "A full check run is going (run $id); one at a time."
			exit 0
		fi
	done
done

sha=$(gh api "repos/$REPO/actions/workflows/check.yml/runs?branch=main&event=push&status=success&per_page=1" --jq '.workflow_runs[0].head_sha // ""') ||
	unread "main's check runs"
if [ -z "$sha" ]; then
	say "No commit of main has a green check yet."
	exit 0
fi
hash=$(inputs_hash "$sha") && [ -n "$hash" ] || unread "The files of $sha"

for name in "full-check-passed-inputs-$hash" "full-check-passed-$sha"; do
	n=$(gh api "repos/$REPO/actions/artifacts?name=$name&per_page=20" --jq "$KEPT") || unread "The kept full passes"
	if [ "${n:-0}" -gt 0 ]; then
		say "A full pass is ready for ${sha:0:8}, the newest green commit of main (files $hash). A live push can take it now."
		exit 0
	fi
done

red=$(gh api "repos/$REPO/actions/artifacts?name=full-check-failed-inputs-$hash&per_page=20" --jq "$KEPT") || unread "The red full runs"
if [ "${red:-0}" -ge 2 ]; then
	echo "::warning::The full check went red $red times on the files of ${sha:0:8} (hash $hash). No more runs until main changes: fix main (skill routine-upkeep, section 1)."
	exit 0
fi

say "Starting the full check on ${sha:0:8} (files $hash), so a live push finds a pass ready."
gh workflow run check.yml --repo "$REPO" --ref main -f commit="$sha" || { echo "::warning::check.yml could not be started."; exit 0; }
# the new run takes a few seconds to show in the list the next look reads
sleep "${SETTLE_SECONDS:-20}"
