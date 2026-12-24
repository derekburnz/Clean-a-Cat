---
name: shared-folder-top-level
description: Loose files and area folders keep landing at the top of the shared project folder. Read before saving any file there.
tags: [vault, recurring, shared-folder]
areas: [gameplay, ui, animation, vfx, sound, tools, design, growth, model, store-art, qa]
match: ["shared folder", "project-files", "top level", "loose file"]
---
# Loose files at the top of the shared folder

## What keeps happening
Threads save straight into `/mnt/project-files/` instead of `work/<issue>-<name>/`: loose drafts (title-drop preview videos, 2026-12-11), or a new area folder such as `review-qa/` or `ui/` (Studio QA pictures, 2026-12-10). Derek sees them at the top of his project files and has asked five times to stop it (issues 2102, 2835, 2908; again 2026-12-22, issue 4073: "nothing other then claude md at top of hierarchy", then "i still see random misc files on library").

## Why it matters
The top level is what Derek sees first. Only `CLAUDE.md` and the purpose folders belong there: `work`, `decisions`, `references`, `inbox`, `tools`, `notes`, `archive`, `uploads`. The layout and its rules are in [shared-folder-CLAUDE.md](../../coordinator/shared-folder-CLAUDE.md).

## The fix
- Every file made for an issue goes in `work/<issue>-<name>/` (make it if missing), also previews, drafts and pictures for another thread. A path someone else gives you that is not under one of the allowed folders: put it under `work/<issue>-<name>/` instead and say where.
- Before ending a turn that wrote to the shared folder, run `ls /mnt/project-files/`. Anything else at the top: move it into the right `work/` folder.
- Drafts superseded by a newer round are deleted, not left beside it.
