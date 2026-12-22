#!/usr/bin/env bash
# Tests that the machines of .github/workflows/check.yml's `ui` job build every scene of every gated UI size exactly
# once.
#
# The UI gate's sizes are spread over machines by name and part (uigate.mjs --sizes, --parts). A size or part on no
# machine would never be checked, and nothing else would notice. This script reads the machines between "sizes-begin"
# and "sizes-end" in check.yml and adds up what each builds from the gate's own plan
# (`node uigate.mjs --names --plan`: size, part, scene) against its whole scene list (`--names`) at every gated size
# (`--gated --list`). It then runs the same rule on broken copies, which must fail. Run by the `quick` job and by
# prepush.sh.
set -euo pipefail
ROOT=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
YML="$ROOT/.github/workflows/check.yml"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$ROOT/games/clean-a-cat/tools/cloudcheck"
node uigate.mjs --names --plan >"$TMP/plan" &
plan=$!
node uigate.mjs --names >"$TMP/names" &
names=$!
node uigate.mjs --gated --list >"$TMP/sizes"
wait "$plan"
wait "$names"
python3 -I - "$YML" "$TMP" <<'PY'
import collections
import pathlib
import re
import sys

yml = pathlib.Path(sys.argv[1]).read_text()
tmp = pathlib.Path(sys.argv[2])
block = yml.split("# sizes-begin", 1)[1].split("# sizes-end", 1)[0]
rows = [line for line in block.splitlines() if line.strip().startswith("- {")]
sizes = (tmp / "sizes").read_text().split()
# a scene can be on the gate's list more than once ("Toast" is on it twice): it must be built as often as it is listed
names = collections.Counter(line.split("\t")[0] for line in (tmp / "names").read_text().splitlines())
plan = collections.defaultdict(list)
for line in (tmp / "plan").read_text().splitlines():
    size, part, scene = line.split("\t")
    plan[size, int(part)].append(scene)


def problems(rows):
    found = []
    built = collections.Counter()
    ids = collections.Counter()
    for row in rows:
        m = re.search(r"\bid: ([\w-]+),.* sizes: '([\w,]+)', parts: '(\d+)(?:-(\d+))?' }", row)
        if not m:
            found.append("a machine this test cannot read: " + row.strip())
            continue
        ids[m[1]] += 1
        for size in m[2].split(","):
            for part in range(int(m[3]), int(m[4] or m[3]) + 1):
                if (size, part) not in plan:
                    found.append(f"{m[1]}: {size} has no part {part}")
                for scene in plan.get((size, part), []):
                    built[size, scene] += 1
    found += [f"two machines are called {i}" for i, n in ids.items() if n > 1]
    for size in sizes:
        missing = [n for n, times in names.items() if built[size, n] < times]
        twice = [n for n, times in names.items() if built[size, n] > times]
        if missing:
            found.append(f"{size}: {len(missing)} scenes missing, first {missing[0]}")
        if twice:
            found.append(f"{size}: {len(twice)} scenes built more than once, first {twice[0]}")
    if sum(built.values()) != len(sizes) * names.total():
        found.append(f"{sum(built.values())} scenes built, not {len(sizes)} sizes x {names.total()} scenes")
    return found


if not rows or not sizes or not names or not plan:
    sys.exit("check-sizes-test: nothing read (check.yml between sizes-begin and sizes-end, or uigate.mjs)")
found = problems(rows)
if found:
    sys.exit("check-sizes-test: check.yml's machines and the UI gate differ.\n  " + "\n  ".join(found))
# the rule itself: a lost machine, a doubled one and a lost part must each be reported
half = next(r for r in rows if "parts: '1-4'" in r)
broken = {
    "a machine taken out": rows[1:],
    "a machine twice": rows + rows[-1:],
    "a part taken out": [r.replace("'1-4'", "'1-3'") if r is half else r for r in rows],
    "a part twice": [r.replace("'1-4'", "'1-5'") if r is half else r for r in rows],
}
for what, copy in broken.items():
    if not problems(copy):
        sys.exit(f"check-sizes-test: {what} was not reported")
print(f"Every UI gate scene runs once at every size: {len(sizes)} sizes x {names.total()} scenes on {len(rows)} machines.")
PY
