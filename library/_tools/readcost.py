"""Print what a fresh thread reads before it starts, per area: the studio rules, the entry guide, the shared rules,
the area's CONTEXT.md, the vault check lines of that area (`vault.py checks <area>`, issue 4546) and the preference pages that area always reads (the ones an issue adds
by its subject come on top, issue 4078). Sizes in KB and rough tokens
(bytes / 4). The idea is ICM's "load only what the step needs" (github.com/RinDig/icm-architect, issue 4075):
a guide that keeps growing shows up here before it costs every thread.

Run from the repo root:  python3 -I library/_tools/readcost.py [--max KB]
Without --max it only reports. With --max it exits 1 when an area's total is over that many KB."""
import pathlib
import re
import subprocess
import sys

root = pathlib.Path(".")
EVERY = ["CLAUDE.md", "AGENTS.md", "library/_shared/rules.md"]
# Area folder -> the labels its always-read preference pages are tagged with (frontmatter `areas:`).
LABELS = {
    "design": {"design"},
    "gameplay": {"gameplay"},
    "growth": {"growth"},
    "model": {"model", "store-art"},
    "motion-fx": {"vfx", "animation", "sound"},
    "review-qa": {"qa"},
    "sync": {"sync"},
    "tools": {"tools"},
    "ui": {"ui"},
}


def size(path):
    p = root / path
    return p.stat().st_size if p.is_file() else 0


def checks_size(area):
    """What `vault.py checks <area>` prints: the check lines a thread of that area reads."""
    out = subprocess.run([sys.executable, "-I", "library/_tools/vault.py", "checks", area], check=True, capture_output=True)
    return len(out.stdout)


def page_areas(page):
    m = re.search(r"^areas:\s*\[([^\]]*)\]", page.read_text(encoding="utf-8"), re.M)
    return {a.strip() for a in m.group(1).split(",")} if m else set()


limit = None
if "--max" in sys.argv:
    limit = float(sys.argv[sys.argv.index("--max") + 1])

pages = sorted((root / "library/vault/preferences").glob("*.md"))
base = sum(size(p) for p in EVERY)
print(f"Every thread: {base / 1024:.0f} KB ({', '.join(f'{p} {size(p) / 1024:.0f}' for p in EVERY)})")
print(f"{'area':<11}{'CONTEXT':>8}{'checks':>8}{'prefs':>7}{'total KB':>10}{'~tokens':>9}")
over = []
for area, labels in LABELS.items():
    context = size(f"library/areas/{area}/CONTEXT.md")
    prefs = sum(p.stat().st_size for p in pages if page_areas(p) & (labels | {"all"}))
    checks = checks_size(area)
    total = base + context + checks + prefs
    print(f"{area:<11}{context / 1024:>8.0f}{checks / 1024:>8.0f}{prefs / 1024:>7.0f}{total / 1024:>10.0f}{total // 4:>9}")
    if limit is not None and total / 1024 > limit:
        over.append(area)
print("Skills, the issue and the files it names (preference pages by subject among them) come on top.")
if over:
    print(f"Over {limit:.0f} KB: {', '.join(over)}")
    sys.exit(1)
