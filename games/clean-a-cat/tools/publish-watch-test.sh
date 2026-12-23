#!/usr/bin/env bash
# Tests for .github/scripts/publish-watch.sh (issue 4085). It runs the watch against a pretend `gh` (no network, no
# token), one state of main per case, and checks what it starts: nothing while a check of the newest commit runs or
# waits in GitHub's queue, the quick set (never the full one) when no check run exists, a dev publish when the checks
# are green. Run by the `quick` job and by prepush.sh.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
SCRIPT="$ROOT/.github/scripts/publish-watch.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export MOCK="$WORK/m"
mkdir -p "$WORK/bin"
TIP=$(printf 'a%.0s' {1..40})

# The pretend gh: answers each read from the case's files, through jq when the call asks for it, and notes every start.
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
case "$args" in
"workflow run "*) echo "$args" >>"$MOCK/started.log" ;;
"api repos/o/r/commits/main"*) jq -r "$filter" "$MOCK/commit.json" ;;
"api repos/o/r/actions/artifacts"*) exit 1 ;; # no record of the last dev publish: never "documents only"
"api repos/o/r/actions/workflows/publish.yml/runs"*) jq -r "$filter" "$MOCK/publishes.json" ;;
"api repos/o/r/actions/workflows/check.yml/runs?head_sha="*)
	[ -f "$MOCK/checks.json" ] || exit 1
	jq -r "$filter" "$MOCK/checks.json"
	;;
"api repos/o/r/commits/"*"/check-runs"*) jq -r "$filter" "$MOCK/runs.json" ;;
*)
	echo "publish-watch-test: a gh call the test does not know: gh $args" >&2
	exit 9
	;;
esac
GH
chmod +x "$WORK/bin/gh"

# main's tip is an hour old, no publish since, and no check run or check workflow run exists.
fresh() {
	rm -rf "$MOCK"
	mkdir "$MOCK"
	: >"$MOCK/started.log"
	echo '{"sha":"'"$TIP"'","commit":{"committer":{"date":"2026-12-23T02:00:00Z"}}}' >"$MOCK/commit.json"
	echo '{"workflow_runs":[]}' >"$MOCK/publishes.json"
	echo '{"workflow_runs":[]}' >"$MOCK/checks.json"
	echo '{"check_runs":[]}' >"$MOCK/runs.json"
}
checks() { # checks <status> <conclusion>: both required checks in that state
	jq -n --arg s "$1" --arg c "$2" '{check_runs: ["Rojo sourcemap, luau-lsp, Selene, StyLua", "Unit tests, strict types, UI gate"]
		| map({name: ., status: $s, conclusion: (if $c == "" then null else $c end), started_at: "1"})}' >"$MOCK/runs.json"
}

wrong=0
tried=0
expect() { # expect <what it starts, "" for nothing> <name>
	local want=$1 name=$2 out got
	tried=$((tried + 1))
	out=$(PATH="$WORK/bin:$PATH" GH_TOKEN=x GITHUB_REPOSITORY=o/r AUTO_PUBLISH=${AUTO:-true} \
		NOW=$(date -u -d "${AT:-2026-12-23T03:00:00Z}" +%s) bash "$SCRIPT" 2>&1) || {
		echo "publish-watch-test: \"$name\" ended with an error: $out" >&2
		wrong=$((wrong + 1))
		return
	}
	got=$(cat "$MOCK/started.log")
	if [ "$got" != "$want" ]; then
		echo "publish-watch-test: \"$name\" started \"$got\", wanted \"$want\". Output: $out" >&2
		wrong=$((wrong + 1))
	fi
}
QUICK_CHECK="workflow run check.yml --repo o/r --ref main -f quick=true"
PUBLISH="workflow run publish.yml --repo o/r --ref main -f target=dev -f version_type=Published -f new_switches=true"

fresh
expect "$QUICK_CHECK" "no check ever started: the quick set, never a full one"
for state in queued pending waiting requested in_progress; do
	fresh
	echo '{"workflow_runs":[{"status":"'$state'"}]}' >"$MOCK/checks.json"
	expect "" "a $state check run with no check runs yet"
done
fresh
echo '{"workflow_runs":[{"status":"completed"}]}' >"$MOCK/checks.json"
expect "$QUICK_CHECK" "a run that ended without the required checks"
fresh
rm "$MOCK/checks.json"
expect "" "the queue cannot be read"
fresh
checks in_progress ""
expect "" "the checks are running"
fresh
checks completed failure
expect "" "the checks are red"
fresh
checks completed success
expect "$PUBLISH" "the checks are green and no publish started"
fresh
checks completed success
echo '{"workflow_runs":[{"status":"queued"}]}' >"$MOCK/publishes.json"
expect "" "a publish started already"
fresh
AT=2026-12-23T02:05:00Z expect "" "the newest commit is five minutes old"
fresh
AUTO=false expect "" "the automatic dev publish is off"

if [ "$wrong" -gt 0 ]; then
	echo "publish-watch-test: $wrong of $tried cases came out wrong" >&2
	exit 1
fi
echo "publish-watch-test: $tried cases, all as expected"
