---
name: pet-rows
description: Blank area under pets with few buffs in the Pets window (issue 3895 last part, petRows, PR 4047); scene leftovers
---
- Bug run 2026-12-22, finding 31, tablet and PC: "Big empty gaps on large screens: Pets cards". Not a call from Derek himself. The rest of 3895 is gap-tidy.md (PR 3983).
- Cause: the pets list was a UIGridLayout, which makes every tile as tall as the tallest one. One Legendary with five buff lines made a one line Common that tall; petTrim made it worse.
- Fix (switch petRows, off by default, needs petsWindow): on a tablet or PC each row of tiles is as tall as its own tallest pet (shared/PetRowsRules.luau, pure, 8 specs). The grid leaves the list (Parent = nil), PetsWindow places each tile, canvas set by hand. Phones (short screens) keep the grid.
- Empty slots: whole rows stretched to the list's foot; one shorter row from three tenths of a row's room (PetRowsRules.LEAST; half left a 130 px band at laptop 1366 x 768). The thread's pick.
- The empty rows follow the list's Size signal (rowsFollow): Window's placement trims or grows the list after the redraw; without it the last empty row ran 7 px under the list. Seen only in the 85 Pets scene order at ipadminidev and fire7dev, never in the scenes' own runs.
- Limits: a one buff pet in a row with a Legendary still has blank under it (a row keeps one height). Not checked in Studio.
- Scene leftovers (every gate scene shares one client):
  1. A scene file that opens a window under windowFit + tabFrame leaves the card's frame height (Window.fit keeps card.Size.Y.Offset when the switches go back off) and the list's scroll. My FuseCheer scene file (PR 3993) made the older PetTileClear fail `tap` at ipadmini (buttons 42.7 px). Window.forget() alone does not cure it: each of my Pets scene files' close now zeroes the card's Y offset, resets list scroll and calls forget (tidy()).
  2. A scene that changes a list's height by hand sets the tabFill loop off; the card keeps the room it measured (FillSpare) and the next file's Pets scene changes height as it pops in (PetsSlotsFillPop at desktop, shown as the screen check's order note). PetsRowsFollow leaves tabFill and roomFill off and does nothing in dev's switch state.
  Both are trap lines in library/areas/ui/CONTEXT.md. Find such a leak by halving the scene's switch list, or by dropping one scene from the failing order at a plain size (a minute a run).
- Method: for a Pets window change run all Pets scenes (about 85, names with Pet in `uigate.mjs --names`) in order at the tablet dev sizes as well as the change's own scenes at 18 sizes; `uigate.mjs` without --sizes runs only 4 sizes. `--sizes ipadmini --parts 2` runs the nightly's own second part at one size (568 scenes, 70 min) as a real order check.
- Pictures: shared folder work/3895-pet-rows/.
