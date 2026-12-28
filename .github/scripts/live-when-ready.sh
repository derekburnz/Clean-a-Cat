#!/usr/bin/env bash
# Finishes a live push that waits on its full check, with nobody watching (issue 4640; run by
# .github/workflows/live-when-ready.yml, always started by hand for one named commit).
#
# A live push is three steps with a 90 minute wait in front: the full check, the publish, the switches. A thread that
# runs out of usage in that wait left the push undone. This does the rest in order and stops red at the first step
# that is not as it should be:
#   1. waits until COMMIT is on main and has a full check pass (the commit itself, or one with the very same files).
#      CHECK_RUN names the full run it waits for: when that ends red its failed jobs run once more (a dropped runner
#      turns a run red too), and a second red stops here;
#   2. reads which commit live is on (tools/opencloud/versions.sh) and stops when COMMIT does not contain it, or when it
#      cannot be read: somebody may have pushed a newer one by hand in the meantime;
#   3. starts publish.yml for live with the same commit and words, never with a restart and never with
#      owner_skip_full_check, and goes on only once its log names the published version;
#   4. turns SWITCHES on in live with flags.yml, and reads in its log that each one is on.
# Every rule of publish.yml and flags.yml still holds: this only starts them. It never restarts a server.
# To call it off: cancel its run. Needs GH_TOKEN (actions: write, contents: read) and GITHUB_REPOSITORY.
set -uo pipefail
REPO=${GITHUB_REPOSITORY:?}
COMMIT=${COMMIT:-}
SWITCHES=$(printf '%s' "${SWITCHES:-}" | tr -d '[:space:]')
GO_AHEAD=${GO_AHEAD:-}
CHECK_RUN=${CHECK_RUN:-}
STEP=${STEP_SECONDS:-60} # between two looks
WAIT_LOOKS=${WAIT_LOOKS:-200} # looks at the check before it gives up
RUN_LOOKS=${RUN_LOOKS:-45} # looks at a publish or switch run before it gives up
STARTS=${STARTS:-8} # times a run that never got its turn is started
# only an artifact kept by a run of this repo counts, as in publish.yml
KEPT='[.artifacts[] | select((.expired | not) and (.workflow_run.head_repository_id == .workflow_run.repository_id))] | length'

say() { echo "$*"; [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "- $*" >>"$GITHUB_STEP_SUMMARY"; return 0; }
stop() { say "Stopped: $*"; echo "::error::$*"; exit 1; }

[[ $COMMIT =~ ^[0-9a-f]{40}$ ]] || stop "commit must be the full sha of the commit to push."
[ -n "$(printf '%s' "$GO_AHEAD" | tr -d '[:space:]')" ] || stop "owner_go_ahead is empty: a live push carries Derek's own words."
[[ $SWITCHES =~ ^[A-Za-z0-9,]*$ ]] || stop "switches must be names split by commas."
[[ $CHECK_RUN =~ ^[0-9]*$ ]] || stop "check_run must be the number of a run."

# The hash of the files the checks read at COMMIT (tools/check-inputs.sh). The test gives its own.
inputs_hash() {
	if [ -n "${INPUTS_HASH_CMD:-}" ]; then
		$INPUTS_HASH_CMD "$COMMIT"
	else
		git fetch -q --depth=1 --filter=blob:none origin "$COMMIT" && bash games/clean-a-cat/tools/check-inputs.sh FETCH_HEAD
	fi
}
hash=$(inputs_hash) && [ -n "$hash" ] || stop "The files of $COMMIT could not be read."

on_main() { # main holds the commit: comparing main with it finds nothing the commit has and main lacks
	local how
	how=$(gh api "repos/$REPO/compare/main...$COMMIT" --jq '.status') || return 1
	[ "$how" = behind ] || [ "$how" = identical ]
}
passed() {
	local name n
	for name in "full-check-passed-$COMMIT" "full-check-passed-inputs-$hash"; do
		n=$(gh api "repos/$REPO/actions/artifacts?name=$name&per_page=20" --jq "$KEPT") || return 1
		[ "${n:-0}" -gt 0 ] && return 0
	done
	return 1
}

say "Waiting for the full check of ${COMMIT:0:9}${CHECK_RUN:+ (run $CHECK_RUN)}."
again=0 ready=0
for ((look = 1; look <= WAIT_LOOKS; look++)); do
	if passed; then
		if on_main; then
			ready=1
			break
		fi
	elif [ -n "$CHECK_RUN" ]; then
		# a read that fails is only a look lost
		ended=$(gh api "repos/$REPO/actions/runs/$CHECK_RUN" --jq 'select(.status == "completed") | .conclusion') || ended=""
		if [ -n "$ended" ] && [ "$ended" != success ]; then
			[ "$again" = 0 ] || stop "The full check of ${COMMIT:0:9} went red twice (run $CHECK_RUN). Nothing was published."
			gh api -X POST "repos/$REPO/actions/runs/$CHECK_RUN/rerun-failed-jobs" >/dev/null ||
				stop "The full check went red (run $CHECK_RUN) and its failed jobs could not be started again. Nothing was published."
			again=1
			say "The full check went red; its failed jobs run once more."
		fi
	fi
	sleep "$STEP"
done
[ "$ready" = 1 ] || stop "No full check pass on main for ${COMMIT:0:9} in the time this waits. Nothing was published."
say "The full check passed."

# A job's log. A newer gh (on GitHub's machines since Dec 2026) refuses one with colour codes in it unless it is told to
# print them; an older one does not know that word.
job_log() {
	gh api --allow-escape-sequences "repos/$REPO/actions/jobs/$1/logs" 2>/dev/null || gh api "repos/$REPO/actions/jobs/$1/logs"
}

# The commit live is on now, short. The test gives its own. What was read goes to the log, so a stop here says why.
live_commit() {
	if [ -n "${LIVE_COMMIT_CMD:-}" ]; then
		$LIVE_COMMIT_CMD
	else
		bash games/clean-a-cat/tools/opencloud/versions.sh --line --no-switches | tee /dev/stderr | grep -oE ', live [0-9a-f]{7,40} \(' | grep -oE '[0-9a-f]{7,40}'
	fi
}
live=$(live_commit) && [ -n "$live" ] || stop "Live's own commit could not be read. Nothing was published."
newer=$(gh api "repos/$REPO/compare/$live...$COMMIT" --jq '.status') || newer=""
[ "$newer" = ahead ] || stop "Live is on $live, and ${COMMIT:0:9} is not newer than that (${newer:-not read}). Nothing was published."
say "Live is on $live, which ${COMMIT:0:9} contains."

# start <workflow file> <field=value>...: starts it on main and leaves its log in $log once it ended. GitHub keeps one
# waiting run per queue and cancels it for a newer one, so a run that was cancelled before any job began is started again.
log=""
start() {
	local file=$1 id ended jobs fields=() field job try
	shift
	for field in "$@"; do fields+=(-f "inputs[${field%%=*}]=${field#*=}"); done
	for ((try = 1; try <= STARTS; try++)); do
		id=$(gh api -X POST "repos/$REPO/actions/workflows/$file/dispatches" -f ref=main -F return_run_details=true "${fields[@]}" --jq '.workflow_run_id') &&
			[ -n "$id" ] || stop "$file could not be started."
		ended=""
		for ((look = 1; look <= RUN_LOOKS; look++)); do
			sleep "$STEP"
			ended=$(gh api "repos/$REPO/actions/runs/$id" --jq 'select(.status == "completed") | .conclusion') || ended=""
			[ -n "$ended" ] && break
		done
		run="run $id ended ${ended:-too late to wait for}"
		jobs=$(gh api "repos/$REPO/actions/runs/$id/jobs?per_page=100" --jq '.jobs[] | select(.conclusion != "skipped") | .id') ||
			stop "The jobs of $file ($run) could not be read."
		[ "$ended" = cancelled ] && [ -z "$jobs" ] || break
		say "$file was pushed out of its queue by a newer run ($run); starting it again."
	done
	log=""
	for job in $jobs; do
		log+=$(job_log "$job")$'\n'
	done
}

start publish.yml target=live commit="$COMMIT" version_type=Published restart_servers=false owner_go_ahead="$GO_AHEAD"
# the version line, not the run's colour, says that players get it: a later job can still go red, a held run ends green
version=$(grep -oE 'Published version [0-9]+ of place' <<<"$log" | head -1)
[ -n "$version" ] || stop "The publish is not confirmed: its log names no published version (publish.yml, $run). Look at that run. No switch was changed."
say "$version, new servers only ($run)."

if [ -n "$SWITCHES" ]; then
	start flags.yml target=live action=set value=true key="$SWITCHES" owner_go_ahead="$GO_AHEAD"
	missing=""
	for key in ${SWITCHES//,/ }; do
		grep -qE "(^|[^A-Za-z0-9])$key = true \(ON" <<<"$log" || missing+=" $key"
	done
	[ -z "$missing" ] || stop "Published, but these switches are not confirmed on in live:$missing (flags.yml, $run)."
	say "On in live: ${SWITCHES//,/, }."
fi
say "Done. No server was restarted."
