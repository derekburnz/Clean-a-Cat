---
name: pack-preview
description: Shop Packs tab preview pictures (issue 3899, packPreview, PR 3935): design, script, traps
---
- Derek 2026-12-22 (screenshot, Shop Packs tab): "2 much blank space in packs maybe show a preview of some images below of what it looks like since we only have 2 packs for now".
- Built behind packPreview (off, client only): UI/PackPreview draws two pictures per pack under each row; rules in shared/PackPreviewRules. Theme packs (Stylish, Royal) = pet + spa room; Adventure and Dreamy = pet front + from behind. Two packs fill the page; four packs (dev) let row 2 peek.
- Live has only 2 packs; dev shows 4, so keep both layouts working.
- Pictures: assets/clean-a-cat/blender/pack_previews.py (bpy, Cycles CPU) draws the exported models, 768x512, into assets/clean-a-cat/ui/icons/packs/. A new pack needs its two pictures, Preview keys in Icons IMAGES and STAND_INS (Icons.spec fails without a stand-in).
- Traps: pip install of bpy stalled on the big wheel; download the wheel by itself, unzip into the venv, then add numpy, pillow, requests, cython, cattrs. Leave off the pet's own hat, back piece and fusion stars or they cover the outfit. Icons.draw returns GuiObject: cast to ImageLabel before ScaleType (strict types).
- PR 3935 merged 2026-12-22 11:55 AM ET. Trap: with two conflicted files, `git commit -a` after fixing one commits the other with its markers, and prepush does not catch markers in documents (PR 3966 cleaned menu-screens.md). After a merge run `git diff --name-only --diff-filter=U` and stop unless it is empty. New docs/decisions.md lines conflict at the file's end: put yours higher among the same day's lines.
