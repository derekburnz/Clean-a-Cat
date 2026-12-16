"""Check the tool lookup: every tool script and workflow has a row in library/_shared/tools.md, and every script or
workflow a row names exists. The same idea as skills.py, for tools: a tool nobody is sent to is never used.
Run from the repo root: python3 -I library/_tools/tools.py"""
import pathlib
import re
import sys

root = pathlib.Path(".")
table = (root / "library/_shared/tools.md").read_text()
ticks = set(re.findall(r"`([^`\s]+)`", table))
named = {t.rsplit("/", 1)[-1] for t in ticks}

# Files that must have a row, by file name. One-off sheets in an area's tools/ folder need none: the folder has a row.
must = []
for pattern in (
    "games/clean-a-cat/tools/*.sh",
    "games/clean-a-cat/tools/opencloud/*.sh",
    "games/clean-a-cat/tools/opencloud/*.py",
    "games/clean-a-cat/tools/cloudcheck/*.mjs",
    ".github/workflows/*.yml",
    "library/_tools/*.py",
    "library/_tools/*.sh",
    ".claude/hooks/*.sh",
):
    must += sorted(root.glob(pattern))
bad = [f"no row in tools.md: {p}" for p in must if p.name not in named]

# Area tool folders must be named whole.
for folder in sorted(list(root.glob("library/areas/*/tools")) + list(root.glob("library/areas/*/*-tools"))):
    if f"{folder.as_posix()}/" not in ticks:
        bad.append(f"no row in tools.md: {folder}/")

# A row that names a script, workflow or folder that is gone.
known = {p.name for p in root.glob(".github/workflows/*.yml")}
for ext in ("sh", "py", "mjs", "js", "ps1"):
    for base in ("games/clean-a-cat", "library", "assets/clean-a-cat/blender", ".claude/hooks"):
        known |= {p.name for p in (root / base).glob(f"**/*.{ext}") if "node_modules" not in p.parts}
for tick in sorted(ticks):
    name = tick.rsplit("/", 1)[-1]
    if re.fullmatch(r"[\w.-]+\.(sh|py|mjs|js|ps1|yml)", name) and name not in known:
        bad.append(f"tools.md names `{tick}`, which does not exist")
    if tick.endswith("/") and "<" not in tick:
        short = tick.replace("tools/", "games/clean-a-cat/tools/", 1) if tick.startswith("tools/") else tick
        if not (root / short).is_dir():
            bad.append(f"tools.md names the folder `{tick}`, which does not exist")

print("\n".join(bad) if bad else f"{len(must)} tools and workflows, all routed, every named tool exists")
sys.exit(1 if bad else 0)
