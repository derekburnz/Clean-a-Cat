---
name: zfight-whole
description: rbx_zfight checks the whole overlap (issue 3766, PR 3833): rule, minimum, how models were settled
---
- Issue 3766, PR 3833 (2026-12-21). rbx_zfight.find: when a third part covers an overlap's middle, a 12x12 grid over the overlap is tested; pair kept when COVER_MIN 0.05 studs² or more is uncovered. Catches the 3760 crate (1.23 per side).
- At 0.05 it flagged 183 models on main; settled without Blender by running rbx_zfight.unfight on each .model.json (json.load, unfight, json.dump indent=1 plus newline round-trips byte for byte), which is what a rebuild's export does. Max size change 0.138 (wreath), typical 0.03.
- zfstrict.py (library/areas/model/tools) is the no-minimum report, routed in library/_shared/tools.md.
- Trap: pr_qa.sh defaults to /home/claude/Clean-a-Cat; in a cloud thread run it with GAME_REPO=/home/user/Clean-a-Cat.
