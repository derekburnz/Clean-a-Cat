#!/bin/bash
# openpr.sh TITLE BODYFILE : pushes the branch, opens a draft PR, marks it ready, prints its number
cd /home/claude/Clean-a-Cat
for i in 1 2 3 4; do git push -q -u origin ${THREAD_BRANCH:?set THREAD_BRANCH to your thread branch} && break; sleep $((i*3)); done
n=$(gh api repos/derekburnz/Clean-a-Cat/pulls -f title="$1" -f head=${THREAD_BRANCH:?set THREAD_BRANCH to your thread branch} -f base=main -F draft=true -F body=@"$2" --jq .number)
gh api -X POST repos/derekburnz/Clean-a-Cat/pulls/$n/ccr/ready_for_review --jq .draft >/dev/null
echo $n
