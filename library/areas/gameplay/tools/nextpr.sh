#!/bin/bash
# nextpr.sh WORKTREE : resets the branch to main, cherry-picks that worktree's own commits (keep-both on LiveFlags), runs prepush
set -e
wt=$1
cd /home/claude/Clean-a-Cat
git fetch -q origin main
git checkout -q -B ${THREAD_BRANCH:?set THREAD_BRANCH to your thread branch} origin/main
br=$(git -C $wt branch --show-current)
for c in $(git -C $wt rev-list --reverse --no-merges origin/main..$br); do
  if ! git cherry-pick $c >/dev/null 2>&1; then
    bad=$(git diff --name-only --diff-filter=U)
    for f in $bad; do case "$f" in *LiveFlags.luau|*dev-switch-hold.txt) python3 -c "
import re,sys
p=sys.argv[1]; s=open(p).read()
s=re.sub(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n', lambda m: m.group(1)+m.group(2), s, flags=re.S)
open(p,'w').write(s)" "$f"; git add "$f";; *) echo "conflict in $f"; exit 1;; esac; done
    GIT_EDITOR=true git cherry-pick --continue >/dev/null
  fi
done
git log --oneline origin/main..HEAD | cat
python3 - <<'PY'
import re,collections,sys
s=open('games/clean-a-cat/src/shared/LiveFlags.luau').read()
d=[k for k,c in collections.Counter(re.findall(r'^\t"([A-Za-z0-9]+)",', s, flags=re.M)).items() if c>1]
i=s.index('} :: { [string]: boolean }'); j=s.rfind('= {', 0, i)
d+=[k for k,c in collections.Counter(re.findall(r'^\t([A-Za-z0-9]+) = true,$', s[j:i], flags=re.M)).items() if c>1]
if d: print('DUPLICATE SWITCH LINES', d); sys.exit(1)
PY
bash games/clean-a-cat/tools/prepush.sh > ${S:-/tmp}/prepush.log 2>&1 || true
tail -1 ${S:-/tmp}/prepush.log
