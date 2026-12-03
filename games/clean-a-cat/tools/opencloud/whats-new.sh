#!/usr/bin/env bash
# What is new in a dev publish (issue 1537; Derek chose it on 2026-12-03): the titles of the pull requests that
# landed between the last dev publish and this one, as Markdown for the publish run's summary, so the owner can read
# what to look for on dev without opening each pull request.
#
#   bash tools/opencloud/whats-new.sh <this commit>                 the last dev publish is looked up
#   bash tools/opencloud/whats-new.sh <this commit> <last commit>   both named (for a test by hand)
#
# The last dev publish is the newest run artifact named dev-publish-<full sha>; publish.yml keeps one after each dev
# publish. It only reads GitHub (gh api with GH_TOKEN; actions: read and contents: read) and always exits 0: it is a
# report, and a publish never waits on it.
set -uo pipefail

REPO=${GITHUB_REPOSITORY:-derekburnz/Clean-a-Cat}
this=${1:-}
last=${2:-}

echo "### New in this dev publish"
echo

if ! [[ $this =~ ^[0-9a-f]{40}$ ]]; then
	echo "The list could not be made: no commit was named."
	exit 0
fi

# newest "created_at name" among the kept dev-publish artifacts, read from the newest 500 artifacts
if [ -z "$last" ]; then
	found=""
	for page in 1 2 3 4 5; do
		lines=$(gh api "repos/$REPO/actions/artifacts?per_page=100&page=$page" --jq \
			'.artifacts[] | select(.expired | not) | select(.name | test("^dev-publish-[0-9a-f]{40}$")) | "\(.created_at) \(.name)"' 2>/dev/null) || break
		found+="$lines"$'\n'
		[ -n "$lines" ] && break
	done
	last=$(printf '%s' "$found" | grep -v '^$' | sort | tail -n 1 | sed -E 's/.* dev-publish-//')
fi

if ! [[ $last =~ ^[0-9a-f]{40}$ ]]; then
	echo "No record of the last dev publish yet. The list starts with the next publish."
	exit 0
fi
if [ "$last" = "$this" ]; then
	echo "Nothing new: this is the same commit as the last dev publish (\`${this:0:7}\`)."
	exit 0
fi

compare=$(gh api "repos/$REPO/compare/$last...$this?per_page=250" 2>/dev/null) || {
	echo "The list could not be made: GitHub did not answer for \`${last:0:7}\` to \`${this:0:7}\`."
	exit 0
}
status=$(jq -r '.status' <<<"$compare")
if [ "$status" = behind ] || [ "$status" = diverged ]; then
	echo "This publish is not ahead of the last dev publish (\`${last:0:7}\`): it is an older or a side commit, so there is no list."
	exit 0
fi

# A merged pull request is the merge commit GitHub writes: "Merge pull request #N from branch", a blank line, the title.
list=$(jq -r '.commits[]
	| .commit.message
	| select(test("^Merge pull request #[0-9]+ "))
	| capture("^Merge pull request #(?<n>[0-9]+) [^\n]*(\n+(?<t>[^\n]*))?")
	| "- \(if (.t // "") == "" then "Pull request" else .t end) (#\(.n))"' <<<"$compare" | tr -d '<>|`')
total=$(jq -r '.total_commits' <<<"$compare")
count=$(grep -c . <<<"$list" || true)

if [ "$count" -eq 0 ]; then
	echo "No pull request landed since the last dev publish (\`${last:0:7}\`)."
else
	if [ "$count" -eq 1 ]; then
		echo "1 pull request landed since the last dev publish (\`${last:0:7}\`):"
	else
		echo "$count pull requests landed since the last dev publish (\`${last:0:7}\`):"
	fi
	echo
	echo "$list"
fi
if [ "$total" -gt 250 ]; then
	echo
	echo "The list may be short: more than 250 commits came in since the last dev publish."
fi
exit 0
