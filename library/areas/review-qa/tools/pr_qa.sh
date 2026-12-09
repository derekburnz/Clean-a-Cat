#!/bin/bash
# usage: pr_qa.sh <pr number>  — Review-QA's model check, run on every PR that adds or changes a model:
#   1. independent Blender QA (roblox profile, UVs off) on every FBX the PR adds or changes (needs `pip install bpy`)
#   2. grounded.py (the fifth model check, issue 2462) on every assets/clean-a-cat/rbx/*.model.json it adds or
#      changes (needs numpy). A model with loose parts FAILs unless main already had as many or more loose parts
#      (KNOWN: an old model the PR did not make worse). A layer that stands on another model (winter dress, snow)
#      is checked on it: QA_WITH="Layer=Base Layer2=Base2" (names without .model.json; the PR body names the base).
# Ends "pr_qa: PASS" and exits 0, or "pr_qa: FAIL" and exits 1.
HERE="$(cd "$(dirname "$0")" && pwd)"
GROUNDED="$HERE/../../model/tools/grounded.py"
cd "${GAME_REPO:-/home/claude/Clean-a-Cat}" || exit 1
git fetch -q origin main "pull/$1/head:pr$1" || exit 1
echo "head $(git rev-parse pr$1)"
base=${QA_BASE:-$(git merge-base origin/main "pr$1")}   # QA_BASE=<sha>: compare against another base (re-checking a merged PR)
fail=0

fbx=$(git diff --name-only --diff-filter=AM "$base" "pr$1" -- 'assets/clean-a-cat/exports/*.fbx')
if [ -n "$fbx" ] && ! python3 -c "import bpy" 2>/dev/null; then
  echo "FBX check needs bpy: pip install bpy, then run again"
  fbx=""
  fail=1
fi
for f in $fbx; do
  git show "pr$1:$f" > /tmp/qa_cur.fbx
  r=$(python3 "$HERE/run_qa.py" /tmp/qa_cur.fbx --profile roblox --no-uv 2>&1 | grep '@@JSON' | sed 's/@@JSON@@//')
  echo "$r" | python3 -c "
import json,sys
d=json.load(sys.stdin); o=d['objects']
print('$(basename "$f" .fbx)', 'PASS' if d['pass'] else 'FAIL', 'tris', sum(v['tris'] for v in o.values()), 'objs', len(o))
for e in d['errors']: print('  ERR', e)
for w in d['warnings']: print('  warn', w)
sys.exit(0 if d['pass'] else 1)" || fail=1
done

models=$(git diff --name-only --diff-filter=AM "$base" "pr$1" -- 'assets/clean-a-cat/rbx/*.model.json')
if [ -n "$models" ]; then
  tmp=$(mktemp -d)
  mkdir -p "$tmp/pr" "$tmp/main"
  for f in $models; do
    name=$(basename "$f" .model.json)
    git show "pr$1:$f" > "$tmp/pr/$name.model.json"
    git show "$base:$f" > "$tmp/main/$name.model.json" 2>/dev/null || rm -f "$tmp/main/$name.model.json"
    with=()
    for pair in $QA_WITH; do
      if [ "${pair%%=*}" = "$name" ]; then
        b="${pair#*=}"
        git show "pr$1:assets/clean-a-cat/rbx/$b.model.json" > "$tmp/pr/$b.model.json" || { fail=1; continue; }
        git show "$base:assets/clean-a-cat/rbx/$b.model.json" > "$tmp/main/$b.model.json" 2>/dev/null
        with=(--with "$b")
      fi
    done
    out=$(python3 -I "$GROUNDED" --rbx "$tmp/pr" --with-rbx "$tmp/pr" "${with[@]}" "$name" 2>&1)
    if echo "$out" | grep -q "every part is held"; then
      echo "grounded $name PASS${with[1]:+ (on ${with[1]})}"
      continue
    fi
    now=$(echo "$out" | sed -n 's/.*: \([0-9]*\) of [0-9]* parts are held by nothing.*/\1/p')
    was=""
    if [ -f "$tmp/main/$name.model.json" ]; then
      was=$(python3 -I "$GROUNDED" --rbx "$tmp/main" --with-rbx "$tmp/main" "${with[@]}" "$name" 2>&1 | sed -n 's/.*: \([0-9]*\) of [0-9]* parts are held by nothing.*/\1/p')
      [ -z "$was" ] && was=0
    fi
    if [ -n "$now" ] && [ -n "$was" ] && [ "$now" -le "$was" ]; then
      echo "grounded $name KNOWN ($now loose, main had $was)"
    else
      echo "grounded $name FAIL (${now:-?} loose${was:+, main had $was})"
      echo "$out" | sed 's/^/  /'
      fail=1
    fi
  done
  rm -rf "$tmp"
fi

[ -z "$fbx$models" ] && echo "no model files changed"
if [ "$fail" = 0 ]; then echo "pr_qa: PASS"; else echo "pr_qa: FAIL"; exit 1; fi
