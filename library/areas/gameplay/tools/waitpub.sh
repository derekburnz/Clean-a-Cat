#!/bin/bash
# waitpub.sh PR : waits for merge, then for a completed dev publish containing it
cd /home/claude/Clean-a-Cat
pr=$1
for i in $(seq 1 150); do m=$(gh api repos/derekburnz/Clean-a-Cat/pulls/$pr --jq '.merge_commit_sha + " " + (.merged|tostring) + " " + .state'); set -- $m; if [ "$2" = "true" ]; then echo "merged $1"; break; fi; if [ "$3" = closed ]; then echo closed; exit 1; fi; sleep 40; done
sha=$1
for i in $(seq 1 90); do git fetch -q origin main; r=$(gh api "repos/derekburnz/Clean-a-Cat/actions/workflows/publish.yml/runs?per_page=6" --jq '.workflow_runs[] | "\(.id) \(.head_sha) \(.status) \(.conclusion)"'); while read id hs st co; do if git merge-base --is-ancestor $sha $hs 2>/dev/null && [ "$st" = completed ]; then echo "publish $id $hs $co"; exit 0; fi; done <<< "$r"; sleep 40; done; echo timeout
