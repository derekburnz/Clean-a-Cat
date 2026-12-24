#!/usr/bin/env bash
# Tests for .github/scripts/full-watch.sh, the watch that keeps a full check pass ready for a live push (issue 4248).
# It runs the watch against a pretend `gh` (no network, no token), one state of GitHub per case, and checks what it
# starts: one full run on the newest green commit of main, and nothing when a full run is going, when machines are
# short, when those files already passed or went red twice, when it is turned off or when GitHub cannot be read.
# Then the rule the reuse stands on, in a throwaway repo: tools/check-inputs.sh gives two commits the same hash when
# only documents differ and another hash when anything the checks or the build read differs.
# Last, the queues of check.yml: which runs wait for each other (issue 4329).
# Run by the `quick` job and by prepush.sh.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
SCRIPT="$ROOT/.github/scripts/full-watch.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export MOCK="$WORK/m"
mkdir -p "$WORK/bin"
SHA=$(printf 'b%.0s' {1..40})
HASH=$(printf 'c%.0s' {1..40})

# The pretend gh: answers each read from the case's files, through jq when the call asks for it, and notes every start.
# A read whose file is missing fails, as GitHub not answering does.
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
answer() { [ -f "$MOCK/$1" ] || exit 1; jq -r "$filter" "$MOCK/$1"; }
case "$args" in
"workflow run "*) echo "$args" >>"$MOCK/started.log" ;;
"api repos/o/r/actions/workflows/check.yml/runs?status=queued"*) answer queue.json ;;
"api repos/o/r/actions/workflows/check.yml/runs?event=workflow_dispatch"*) answer dispatch.json ;;
"api repos/o/r/actions/workflows/check.yml/runs?event=schedule"*) answer schedule.json ;;
"api repos/o/r/actions/workflows/check.yml/runs?branch=main&event=push&status=success"*) answer green.json ;;
"api repos/o/r/actions/runs/"*"/jobs"*)
	id=${args#api repos/o/r/actions/runs/}
	answer "jobs-${id%%/*}.json"
	;;
"api repos/o/r/actions/artifacts?name="*)
	name=${args#api repos/o/r/actions/artifacts?name=}
	name=${name%%&*}
	[ -f "$MOCK/no-artifacts" ] && exit 1
	if [ -f "$MOCK/art-$name.json" ]; then jq -r "$filter" "$MOCK/art-$name.json"; else echo '{"artifacts":[]}' | jq -r "$filter"; fi
	;;
*)
	echo "full-watch-test: a gh call the test does not know: gh $args" >&2
	exit 9
	;;
esac
GH
chmod +x "$WORK/bin/gh"
printf '#!/usr/bin/env bash\n[ -f "$MOCK/no-hash" ] && exit 1\necho %s\n' "$HASH" >"$WORK/bin/hash-of"
chmod +x "$WORK/bin/hash-of"

# main's newest green commit is SHA, nothing waits, no run is going and nothing is kept for its files.
fresh() {
	rm -rf "$MOCK"
	mkdir "$MOCK"
	: >"$MOCK/started.log"
	echo '{"total_count":0,"workflow_runs":[]}' >"$MOCK/queue.json"
	echo '{"workflow_runs":[]}' >"$MOCK/dispatch.json"
	echo '{"workflow_runs":[]}' >"$MOCK/schedule.json"
	echo '{"workflow_runs":[{"head_sha":"'"$SHA"'"}]}' >"$MOCK/green.json"
}
kept() { # kept <artifact name> <how many> [expired] [fork]: that many artifacts of that name
	jq -n --argjson n "$2" --argjson expired "${3:-false}" --argjson from "${4:-1}" \
		'{artifacts: [range($n)] | map({expired: $expired, workflow_run: {repository_id: 1, head_repository_id: $from}})}' >"$MOCK/art-$1.json"
}
going() { # going <event file> <run id> <status> <the motion job's conclusion, "" while it has none, - for no jobs yet>
	echo '{"workflow_runs":[{"id":'"$2"',"status":"'"$3"'"}]}' >"$MOCK/$1.json"
	if [ "$4" = - ]; then
		echo '{"jobs":[]}' >"$MOCK/jobs-$2.json"
	else
		jq -n --arg c "$4" '{jobs: [{name: "Line check, flat customers, every effect running", conclusion: (if $c == "" then null else $c end)}]}' >"$MOCK/jobs-$2.json"
	fi
}

wrong=0
tried=0
expect() { # expect <what it starts, "" for nothing> <name>
	local want=$1 name=$2 out got
	tried=$((tried + 1))
	out=$(PATH="$WORK/bin:$PATH" GH_TOKEN=x GITHUB_REPOSITORY=o/r GITHUB_STEP_SUMMARY='' SETTLE_SECONDS=0 \
		FULL_WATCH_HASH_CMD="$WORK/bin/hash-of" ROLLING_FULL_CHECK=${ROLLING:-} bash "$SCRIPT" 2>&1) || {
		echo "full-watch-test: \"$name\" ended with an error: $out" >&2
		wrong=$((wrong + 1))
		return
	}
	got=$(cat "$MOCK/started.log")
	if [ "$got" != "$want" ]; then
		echo "full-watch-test: \"$name\" started \"$got\", wanted \"$want\". Output: $out" >&2
		wrong=$((wrong + 1))
	fi
}
FULL="workflow run check.yml --repo o/r --ref main -f commit=$SHA"

fresh
expect "$FULL" "no pass for the newest green commit: one full run on it, never the quick set"
fresh
ROLLING=false expect "" "turned off with ROLLING_FULL_CHECK"
fresh
ROLLING=true expect "$FULL" "any other value of ROLLING_FULL_CHECK leaves it on"
fresh
echo '{"total_count":3,"workflow_runs":[]}' >"$MOCK/queue.json"
expect "" "three check runs wait for a machine"
fresh
echo '{"total_count":2,"workflow_runs":[]}' >"$MOCK/queue.json"
expect "$FULL" "two check runs wait for a machine"
for state in queued pending waiting requested in_progress; do
	fresh
	going dispatch 7 "$state" ""
	expect "" "a full run started by hand is $state"
done
fresh
going dispatch 7 queued -
expect "" "a run started by hand that has no jobs yet may be a full one"
fresh
going dispatch 7 in_progress success
expect "" "a full run whose line check is done but whose UI gate still runs"
fresh
going dispatch 7 in_progress skipped
expect "$FULL" "only a quick run started by hand is going (the dev watch's)"
fresh
going dispatch 7 completed ""
expect "$FULL" "the last full run is over"
fresh
going schedule 8 in_progress ""
expect "" "the nightly full run is going"
fresh
going dispatch 7 in_progress ""
rm "$MOCK/jobs-7.json"
expect "" "a run's jobs cannot be read"
fresh
kept "full-check-passed-inputs-$HASH" 1
expect "" "these files already passed (this commit or one that differs only in documents)"
fresh
kept "full-check-passed-$SHA" 1
expect "" "this commit already passed (a pass kept before issue 4248)"
fresh
kept "full-check-passed-inputs-$HASH" 1 true
expect "$FULL" "the only pass of these files has expired"
fresh
kept "full-check-passed-inputs-$HASH" 1 false 2
expect "$FULL" "a pass kept by a fork's run does not count"
fresh
kept "full-check-failed-inputs-$HASH" 1
expect "$FULL" "one red run of these files: a second try (a dropped runner is red too)"
fresh
kept "full-check-failed-inputs-$HASH" 2
expect "" "two red runs of these files: no third until main changes"
fresh
echo '{"workflow_runs":[]}' >"$MOCK/green.json"
expect "" "no commit of main has a green check"
for gone in queue.json dispatch.json schedule.json green.json; do
	fresh
	rm "$MOCK/$gone"
	expect "" "GitHub does not answer ($gone)"
done
fresh
touch "$MOCK/no-artifacts"
expect "" "the kept passes cannot be read"
fresh
touch "$MOCK/no-hash"
expect "" "the commit's files cannot be read"

# The reuse rule itself, on real commits: the same hash when only documents differ, another for anything else.
REPO="$WORK/repo"
mkdir -p "$REPO/games/clean-a-cat/tools" "$REPO/.github/scripts" "$REPO/games/clean-a-cat/src" "$REPO/docs" "$REPO/library"
cp "$ROOT/games/clean-a-cat/tools/check-inputs.sh" "$REPO/games/clean-a-cat/tools/"
cp "$ROOT/.github/scripts/docs-paths.sh" "$REPO/.github/scripts/"
git -C "$REPO" init -q
commit() { git -C "$REPO" add -A && git -C "$REPO" -c user.name=t -c user.email=t@t commit -q -m "$1" && git -C "$REPO" rev-parse HEAD; }
hash_of() { (cd "$REPO" && bash games/clean-a-cat/tools/check-inputs.sh "$@") || echo ""; } # it reads the repo it is run in
same() { # same <yes|no> <hash> <hash> <name>
	tried=$((tried + 1))
	if { [ "$2" = "$3" ] && [ "$1" = no ]; } || { [ "$2" != "$3" ] && [ "$1" = yes ]; } || [ -z "$2" ] || [ -z "$3" ]; then
		echo "full-watch-test: \"$4\": hashes $2 and $3, wanted the same: $1" >&2
		wrong=$((wrong + 1))
	fi
}
echo 'return 1' >"$REPO/games/clean-a-cat/src/A.luau"
echo first >"$REPO/docs/a.md"
base=$(commit base)
echo second >"$REPO/docs/a.md"
echo note >"$REPO/library/b.md"
echo readme >"$REPO/README.md"
mkdir -p "$REPO/.claude/skills/x" && echo skill >"$REPO/.claude/skills/x/SKILL.md"
docs=$(commit "documents only")
echo 'return 2' >"$REPO/games/clean-a-cat/src/A.luau"
game=$(commit "a game file")
echo 'on: push' >"$REPO/.github/check.yml"
flow=$(commit "a workflow file")
echo '{}' >"$REPO/new-root-file.json"
root=$(commit "a root file that is not a document")
chmod +x "$REPO/games/clean-a-cat/src/A.luau"
mode=$(commit "a file's mode")
same yes "$(hash_of "$base")" "$(hash_of "$docs")" "documents only (docs/, library/, .claude/, a root .md)"
same no "$(hash_of "$docs")" "$(hash_of "$game")" "a game file changed"
same no "$(hash_of "$game")" "$(hash_of "$flow")" "a workflow file changed"
same no "$(hash_of "$flow")" "$(hash_of "$root")" "a new root file that is not a document"
same no "$(hash_of "$root")" "$(hash_of "$mode")" "a file's mode changed"
same yes "$(hash_of "$mode")" "$(hash_of)" "the commit as an argument and the commit checked out"
tried=$((tried + 1))
if (cd "$REPO" && bash games/clean-a-cat/tools/check-inputs.sh 0000000000000000000000000000000000000000 >/dev/null 2>&1); then
	echo "full-watch-test: check-inputs.sh did not fail on a commit that does not exist (its output would pass for a hash)" >&2
	wrong=$((wrong + 1))
fi

# publish.yml and check.yml must agree on the artifact names this watch reads.
for name in 'full-check-passed-inputs-' 'full-check-failed-inputs-'; do
	tried=$((tried + 1))
	if ! grep -q "name: $name" "$ROOT/.github/workflows/check.yml"; then
		echo "full-watch-test: check.yml keeps no artifact named $name<hash>" >&2
		wrong=$((wrong + 1))
	fi
done
tried=$((tried + 1))
if ! grep -q 'artifacts?name=full-check-passed-inputs-\$inputs' "$ROOT/.github/workflows/publish.yml"; then
	echo "full-watch-test: publish.yml does not look for full-check-passed-inputs-<hash>" >&2
	wrong=$((wrong + 1))
fi

# check.yml's queues (issue 4329): the full runs that start by themselves share one, so two never fill GitHub's machines
# side by side; a run a person starts, the bot's quick runs and pull requests never wait behind them. The expression is
# read from check.yml and worked out here: &&, ||, ! and == mean the same in JavaScript for the values used.
queue_is() { # <wanted group> <event> <actor> <quick: true, false or empty> <pull request number or empty>
	tried=$((tried + 1))
	local got
	got=$(node -e '
const [file, event, actor, quick, pr] = process.argv.slice(1);
const block = require("fs").readFileSync(file, "utf8").match(/^  group: [^$]*(\$\{\{[\s\S]*?\}\})/m)[1];
const github = { event_name: event, actor, run_id: 77, event: { pull_request: { number: pr ? Number(pr) : undefined } } };
const inputs = { quick: quick === "true" };
const format = (text, value) => text.replace("{0}", value);
console.log(new Function("github", "inputs", "format", "return (" + block.slice(3, -2) + ")")(github, inputs, format));
' "$ROOT/.github/workflows/check.yml" "$2" "$3" "$4" "$5") || got="an error"
	if [ "$got" != "$1" ]; then
		echo "full-watch-test: a $2 run by $3 (quick: ${4:-no}) is in the queue $got, not $1" >&2
		wrong=$((wrong + 1))
	fi
}
queue_is check-full schedule derekburnz "" ""
queue_is check-full workflow_dispatch 'github-actions[bot]' false ""
queue_is check-77 workflow_dispatch 'github-actions[bot]' true ""
queue_is check-77 workflow_dispatch derekburnz false ""
queue_is check-main push derekburnz "" ""
queue_is check-12 pull_request derekburnz "" 12

if [ "$wrong" -gt 0 ]; then
	echo "full-watch-test: $wrong of $tried cases came out wrong" >&2
	exit 1
fi
echo "full-watch-test: $tried cases, all as expected"
