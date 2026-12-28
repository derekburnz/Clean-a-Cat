#!/usr/bin/env bash
# Tests for .github/scripts/live-when-ready.sh, which finishes a live push once its full check passed (issue 4640).
# It runs against a pretend `gh` (no network, no token), one state of GitHub per case, and checks what it starts:
# the publish and then the switches, in that order, and nothing at all without a pass, off main or without the words.
# Run by the `quick` job.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
SCRIPT="$ROOT/.github/scripts/live-when-ready.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export MOCK="$WORK/m"
mkdir -p "$WORK/bin"
SHA=$(printf 'b%.0s' {1..40})
HASH=$(printf 'c%.0s' {1..40})

# The pretend gh: answers from the case's files and notes every start. After a rerun the check's second state counts.
cat >"$WORK/bin/gh" <<'GH'
#!/usr/bin/env bash
args="$*"
filter=.
for ((i = 1; i <= $#; i++)); do
	if [ "${!i}" = --jq ]; then
		next=$((i + 1))
		filter=${!next}
	fi
done
# a newer gh prints a log with colour codes in it only when told to; an older one does not know the word
case "$args" in
"api --allow-escape-sequences "*)
	[ ! -f "$MOCK/old-gh" ] || { echo "unknown flag: --allow-escape-sequences" >&2; exit 1; }
	args="api ${args#api --allow-escape-sequences }"
	;;
*"/logs") [ -f "$MOCK/old-gh" ] || { echo "the response contains terminal escape sequences" >&2; exit 1; } ;;
esac
case "$args" in
"api -X POST repos/o/r/actions/runs/7/rerun-failed-jobs"*) echo rerun >>"$MOCK/started.log"; mv "$MOCK/check2.json" "$MOCK/check.json" ;;
"api -X POST repos/o/r/actions/workflows/"*)
	echo "$args" | sed -E 's/.*workflows\/([a-z]+)\.yml.*/\1/' >>"$MOCK/started.log"
	echo "$args" >>"$MOCK/calls.log"
	case "$args" in *publish.yml*) id=8 ;; *) id=9 ;; esac
	echo '{"workflow_run_id":'$id'}' | jq -r "$filter"
	;;
"api repos/o/r/compare/main..."*) jq -r "$filter" "$MOCK/compare.json" ;;
"api repos/o/r/compare/aaaaaaa..."*) jq -r "$filter" "$MOCK/live.json" ;;
"api repos/o/r/actions/artifacts?name=full-check-passed-inputs-"*) jq -r "$filter" "$MOCK/same.json" ;;
"api repos/o/r/actions/artifacts?name="*) jq -r "$filter" "$MOCK/exact.json" ;;
"api repos/o/r/actions/runs/7 "*) jq -r "$filter" "$MOCK/check.json" ;;
"api repos/o/r/actions/runs/8 "*) echo '{"status":"completed","conclusion":"'$([ -f "$MOCK/pushed-out" ] && echo cancelled || echo success)'"}' | jq -r "$filter" ;;
"api repos/o/r/actions/runs/9 "*) echo '{"status":"completed","conclusion":"success"}' | jq -r "$filter" ;;
"api repos/o/r/actions/runs/8/jobs"*)
	# a run pushed out of its queue has no jobs; the next start gets its turn
	if [ -f "$MOCK/pushed-out" ]; then rm "$MOCK/pushed-out"; echo '{"jobs":[]}' | jq -r "$filter"; exit; fi
	echo '{"jobs":[{"id":80,"conclusion":"success"}]}' | jq -r "$filter" ;;
"api repos/o/r/actions/runs/9/jobs"*) echo '{"jobs":[{"id":90,"conclusion":"success"}]}' | jq -r "$filter" ;;
"api repos/o/r/actions/jobs/80/logs") cat "$MOCK/publish.log" ;;
"api repos/o/r/actions/jobs/90/logs") cat "$MOCK/flags.log" ;;
*) echo "live-when-ready-test: a gh call the test does not know: gh $args" >&2; exit 9 ;;
esac
GH
printf '#!/usr/bin/env bash\necho %s\n' "$HASH" >"$WORK/bin/hash-of"
printf '#!/usr/bin/env bash\ncat "$MOCK/live-commit"\n' >"$WORK/bin/live-is"
chmod +x "$WORK/bin/gh" "$WORK/bin/hash-of" "$WORK/bin/live-is"

NONE='{"artifacts":[]}'
ONE='{"artifacts":[{"expired":false,"workflow_run":{"repository_id":1,"head_repository_id":1}}]}'
FORK='{"artifacts":[{"expired":false,"workflow_run":{"repository_id":1,"head_repository_id":2}}]}'
RED='{"status":"completed","conclusion":"failure"}'
# The commit is on main, its own full check passed, the publish and both switches go through.
fresh() {
	rm -rf "$MOCK"
	mkdir "$MOCK"
	: >"$MOCK/started.log"
	: >"$MOCK/calls.log"
	echo "$ONE" >"$MOCK/exact.json"
	echo "$NONE" >"$MOCK/same.json"
	echo '{"status":"behind"}' >"$MOCK/compare.json"
	echo aaaaaaa >"$MOCK/live-commit"
	echo '{"status":"ahead"}' >"$MOCK/live.json"
	echo '{"status":"in_progress","conclusion":null}' >"$MOCK/check.json"
	echo "$RED" >"$MOCK/check2.json"
	echo "12:00 Published version 5 of place 1 (9M)" >"$MOCK/publish.log"
	printf '12:01 aFix = true (ON in every server)\n12:01 bFix = true (ON in every server)\n' >"$MOCK/flags.log"
}
wrong=0 tried=0
expect() { # expect <ends 0 or 1> <what it starts, in order> <name>
	local end=0 got out
	tried=$((tried + 1))
	out=$(PATH="$WORK/bin:$PATH" GH_TOKEN=x GITHUB_REPOSITORY=o/r GITHUB_STEP_SUMMARY='' STEP_SECONDS=0 WAIT_LOOKS=4 RUN_LOOKS=2 \
		INPUTS_HASH_CMD="$WORK/bin/hash-of" LIVE_COMMIT_CMD="$WORK/bin/live-is" COMMIT=${TRY_COMMIT-$SHA} CHECK_RUN=7 SWITCHES=${TRY_SWITCHES-aFix,bFix} \
		GO_AHEAD=${TRY_WORDS-push it} bash "$SCRIPT" 2>&1) || end=1
	got=$(paste -sd' ' "$MOCK/started.log")
	if [ "$end" != "$1" ] || [ "$got" != "$2" ]; then
		echo "live-when-ready-test: \"$3\" ended $end and started \"$got\", wanted $1 and \"$2\". Output: $out" >&2
		wrong=$((wrong + 1))
	fi
}

fresh; expect 0 "publish flags" "a pass on the commit: publish, then the switches"
if ! grep -q 'inputs\[restart_servers\]=false' "$MOCK/calls.log" || grep -q 'owner_skip_full_check' "$MOCK/calls.log" ||
	! grep -q "inputs\[commit\]=$SHA" "$MOCK/calls.log"; then
	echo "live-when-ready-test: the publish must name the commit, restart nothing and skip no check: $(cat "$MOCK/calls.log")" >&2
	wrong=$((wrong + 1))
fi
fresh; echo "$NONE" >"$MOCK/exact.json"; echo "$ONE" >"$MOCK/same.json"; expect 0 "publish flags" "a pass on the very same files counts"
fresh; TRY_SWITCHES='' expect 0 "publish" "no switches named: only the publish"
fresh; echo "$NONE" >"$MOCK/exact.json"; expect 1 "" "the check never ends: nothing is published"
fresh; echo "$FORK" >"$MOCK/exact.json"; expect 1 "" "a fork's pass does not count"
fresh; echo "$NONE" >"$MOCK/exact.json"; echo "$RED" >"$MOCK/check.json"; expect 1 "rerun" "red twice: one more try, nothing published"
fresh; echo '{"status":"diverged"}' >"$MOCK/compare.json"; expect 1 "" "a passed commit that is not on main waits and is never published"
fresh; echo '{"status":"behind"}' >"$MOCK/live.json"; expect 1 "" "live already holds a newer commit: never put back"
fresh; echo '{"status":"diverged"}' >"$MOCK/live.json"; expect 1 "" "live holds something this commit lacks: nothing is published"
fresh; : >"$MOCK/live-commit"; expect 1 "" "live's commit cannot be read: nothing is published"
fresh; echo "Publish held" >"$MOCK/publish.log"; expect 1 "publish" "a held publish turns no switch on"
fresh; touch "$MOCK/pushed-out"; expect 0 "publish publish flags" "a publish a newer run pushed out of the queue starts again"
fresh; echo "12:01 aFix = true (ON in every server)" >"$MOCK/flags.log"; expect 1 "publish flags" "a switch the log does not confirm ends red"
fresh; touch "$MOCK/old-gh"; expect 0 "publish flags" "an older gh, which does not know the word for colour codes, reads the logs too"
fresh; TRY_WORDS=' ' expect 1 "" "no words of the owner: nothing"
fresh; TRY_COMMIT=main expect 1 "" "a branch name is not a commit"

if [ "$wrong" != 0 ]; then
	echo "live-when-ready-test: $wrong of $tried cases came out wrong" >&2
	exit 1
fi
echo "live-when-ready-test: $tried cases, all as expected"
