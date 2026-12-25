---
name: bow-icon
description: Pink bow icon redrawn as a flat ribbon bow (issue 4187, PR 4199): cause, where it shows, upload step
---
- Derek 2026-12-23 9:12 PM ET, from his phone, no picture: "the pink bow icon looks a little funny".
- Which picture (thread's reading, not confirmed by him): `Icons.IMAGES.Bow`, CleanACat_Icon_Hud_Bow. One picture for the wash list's bow step, the Looks tab, CatPass outfit page, recap bow row, bow pop.
- Cause: hud_icons.py `bow` drew two round puffed balls, a small knot and two legs. Not a ribbon at phone size, and a black shape that could be misread (image gate risk).
- Fix: flat prisms only: two loops pinched at a square knot, a crease in each, two tails with a V cut. Render in the cloud: venv with bpy 5.2.4, `python hud_icons.py <out> --only Bow`, about 10 s.
- The 2026-12-21 picture (Dry row with a bow) was this same picture on the wrong row; washTidy fixed the row, not the picture.
- PR 4199 (merged) carries the generator and PNG. Gate PR 4209, group upload run 51494842164, new id 104454034210496 (old 134446077497785), wired in PR 4224 with no switch. Review-QA gates; the author thread runs upload-asset itself once the gate PR merges.
- Derek 2026-12-23 9:29 PM ET on the before and after: "much better". He also asked "change the looks icon also": Looks uses this same picture, so it is covered.
- Left alone: QuestBow still has the old round loops, small on a cat's head.
- Sheet: shared folder work/4187-bow-icon/bow-icon-before-after.png.
