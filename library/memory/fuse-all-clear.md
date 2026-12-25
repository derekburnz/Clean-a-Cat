---
name: fuse-all-clear
description: Clearer Fuse all confirm in the Pets window (issue 4196, switch fuseAllClear): design, picks, traps
---
- Derek 2026-12-23 9:22 PM ET, from his phone in a bug run, no picture: "make the fuse all menu better". No detail given; read as the Fuse all confirm (UI/FuseAllPanel), not the gold button in the heading.
- Built (switch fuseAllClear, off by default, needs petsWindow and fuseAll; client only): one card per pet instead of one per star step (nine at one star read x9 > x1 at three stars), the pet's name over a drawn green arrow, the pet that comes out on a gold round, cards one size and as big as shows them all with no scroll, title plus cards plus buttons as one group in the middle, small Back beside a big green "Fuse N pets", line "N pets become M stronger pets".
- All of these are the thread's picks, not Derek's words. He judges by eye on dev.
- Sizes and words are pure in shared/FuseAllViewRules.luau (spec of 16); only FuseAllPanel.luau changed in UI, PetsWindow.luau untouched.
- Traps: (1) the cloud gate picture draws no Rotation, so the arrow head looks wrong there; a picture for Derek needs the head bars turned by hand in the SVG. (2) A new switch is pinned on at every dev size, so an older scene that counts the old look (FuseAll.luau, 3 cards) fails there and the quick screen pick does not run it: run the feature's older scenes by name at a dev size before pushing.
- Not seen in Studio or on a device. Pictures: shared folder work/4196-fuse-all-clear/.
