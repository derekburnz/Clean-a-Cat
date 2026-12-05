#!/bin/bash
# chain.sh : opens queued pull requests one after another, each when no pull request of this thread is open.
# Each line of the queue file: worktree|commit keyword|title|body file
S=/tmp/claude-0/-home-claude/f899c496-bb3a-5b59-ac0f-7302b6b11b08/scratchpad
R=repos/derekburnz/Clean-a-Cat
B=claude/project-thread-y8n81i
cd /home/claude/Clean-a-Cat
while IFS="|" read -r -u 3 WT KEY TITLE BODY; do
  [ -z "$WT" ] && continue
  while :; do
    open=$(gh api "$R/pulls?state=open&head=derekburnz:$B" --jq 'length' 2>/dev/null)
    [ "$open" = "0" ] && break
    sleep 30
  done
  echo "$(date -u +%H:%M:%S) starting $WT"
  bash $S/bin/nextpr.sh $WT < /dev/null > $S/nextpr-$(basename $WT).log 2>&1
  if ! tail -1 $S/prepush.log | grep -q "Pre-push check passed"; then echo "STOP $WT: prepush did not pass"; tail -5 $S/prepush.log; exit 1; fi
  if ! git log -4 --format=%s | grep -qF "$KEY"; then echo "STOP $WT: commit not on the branch"; exit 1; fi
  n=$(bash $S/bin/openpr.sh "$TITLE" "$BODY" < /dev/null)
  echo "$(date -u +%H:%M:%S) opened $n from $WT"
  case "$n" in ''|*[!0-9]*) echo "STOP $WT: no pull request number"; exit 1;; esac
done 3< "$1"
echo "chain done"
