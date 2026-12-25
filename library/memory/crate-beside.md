---
name: crate-beside
description: Pets crates card beside Fuse all on a short phone so a whole tile and Fuse pill show (issue 4052, crateBeside)
---
- Left open by slotsFill (issue 3880) and seen again by the Pets bug run thread 2026-12-22: on a 705 x 338 phone with crates held and pets to fuse, the heading row (Fuse all) and the crates card each took a row, the pets list was 113 px tall and the first tile's Fuse pill sat 43 px under the fold. Not Derek's own words; filed from the thread's end report.
- Fix (switch crateBeside, off by default; needs petsWindow, fuseAll, crateMenu): on a short screen with both showing, the crates card moves into the heading row beside Fuse all: crate picture with its "!", count as "x9", the info button, the same Open button. The "Your pets" words give up their place. The list is then about 166 px, one whole tile. Sizes in shared/CrateBesideRules.luau (pure, 6 specs); PetsWindow `cratesBeside` reparents the card between the heading row and the column and puts every size back when the mode ends.
- Falls back by itself: nothing to fuse, no crates, a screen that is not short, or a count too wide for the card (`row` returns nil): the card takes its own row as before.
- Limit: a fusable pet with two or more buff lines still has its pill partly under the fold at 705 x 338 (needs about 157 px plus 19 px a line). Fuse all in the heading fuses without a scroll. A fuller fix would move controls into the window's band: judged too big for one evening.
- Proof: scene PetsCrateBeside at plain a06 with the switch left out fails ("the first tile's Fuse pill ends 43.5 px under the pets list's view"); with it, both scenes pass at all 18 gated sizes. Not checked in Studio.
- Gate traps: `--sizes` takes gated sizes only, the plain 705 x 338 is `--profile a06`. A dev-state size pins every dev switch on, so a scene step that turns a switch off must return early when `UIGatePin_<key>` is set. All 18 sizes at once ran out of memory on a 15 GB box: pass `--jobs 3`.
- PR 4063 (with petStacks, pet-stacks.md), merged 2026-12-22 8:16 PM ET; on in dev by itself. Go-live line: Derek opens Pets on a small phone on dev with a crate held and three of one pet.
- Pictures: shared folder work/4052-crate-beside/.
