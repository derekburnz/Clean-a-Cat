"""Check the skill lookup: every skill folder has a row in library/_shared/skills.md, every row names a real skill,
and every skill name an area CONTEXT.md or the issue template puts in backticks exists.
Run from the repo root: python3 -I library/_tools/skills.py"""
import pathlib
import re
import sys

root = pathlib.Path(".")
skills = {p.parent.name for p in (root / ".claude/skills").glob("*/SKILL.md")}
table = (root / "library/_shared/skills.md").read_text()
rows = set(re.findall(r"^\| `([a-z0-9-]+)` \|", table, re.M))
bad = [f"no row in skills.md: {s}" for s in sorted(skills - rows)]
bad += [f"row names a missing skill: {s}" for s in sorted(rows - skills)]
# Names that look like skills (roblox-*, blender-*, *-pipeline, *-checklist, *-review) must exist.
pattern = re.compile(r"`((?:roblox|blender)-[a-z0-9-]+|[a-z]+-(?:pipeline|checklist|review|conventions|policy|onepager))`")
docs = list((root / "library").glob("**/CONTEXT.md")) + [root / "AGENTS.md", root / "library/_templates/issue.md", root / "library/_shared/rules.md"]
for doc in docs:
    for name in set(pattern.findall(doc.read_text())):
        if name not in skills:
            bad.append(f"{doc}: names `{name}`, which is not a skill")
print("\n".join(bad) if bad else f"{len(skills)} skills, all routed, every named skill exists")
sys.exit(1 if bad else 0)
