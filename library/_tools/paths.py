"""List backticked repo paths in the guides that no longer exist. links.py checks markdown links; most of our
guides name files in backticks instead (`library/...`, `docs/...`, `games/...`), and those go stale silently when a
file is moved or deleted. From ICM's rule "find what points at each file before a move"
(github.com/RinDig/icm-architect, issue 4075).

Run from the repo root:  python3 -I library/_tools/paths.py [--strict]
Reads CLAUDE.md, AGENTS.md, every .md under library/ and every SKILL.md. Skips library/MOVED.md, the memory copy and
past-work folders (they name old paths on purpose), and any path with a placeholder (<name>, *, {a,b}).
Report only; --strict exits 1 when any is found. A hit can be right (a file kept on the media release, a path in
another repo): read it before changing it."""
import pathlib
import re
import sys

root = pathlib.Path(".")
PATH = re.compile(r"`((?:library|docs|games|assets|\.github|\.claude)/[A-Za-z0-9_./<>*{},-]+)`")
SKIP = ("library/MOVED.md", "library/memory/")

files = [root / "CLAUDE.md", root / "AGENTS.md"]
files += sorted(root.glob("library/**/*.md")) + sorted(root.glob(".claude/skills/*/SKILL.md"))
dead = []
for f in files:
    rel = f.as_posix()
    if not f.is_file() or rel.startswith(SKIP) or "/past-work/" in rel:
        continue
    for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        for m in PATH.finditer(line):
            p = m.group(1).rstrip(".,")
            if not re.search(r"[<>*{}]", p) and not (root / p).exists():
                dead.append(f"{rel}:{n}: {p}")
for d in dead:
    print(d)
print(f"{len(dead)} backticked path(s) not found in {len(files)} files")
sys.exit(1 if dead and "--strict" in sys.argv else 0)
