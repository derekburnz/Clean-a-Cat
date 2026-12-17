---
name: pattern-looks
description: Patterned wallpapers and sign skins (issues 2997, 2998), roof colour switch
---
- Derek 2026-12-12: wants more non solid wallpapers and sign skins like Bubble. Built in PR 3020 (switches patternLooks, roofLooks, off by default).
- Four coin bought looks in the Looks window: Candy stripes 1000, Picnic plaid 1500, Diamond wallpaper 2500, Paw print wallpaper 4000 (paws pink after Review-QA: brown read as blobs at small sizes). My picks, not Derek's.
- The sign skin follows the worn wall look (one look dresses the spa); a separate sign slot is the alternative if Derek asks.
- roofLooks (issue 2998): roof recolours with the outside walls (front x 0.82). Page video reshoot scene 9 waits on it.
- Tiles uploaded 2026-12-13, ids in HUD/Icons.luau and dev hold removed (PR 3025, merged). Both switches on in dev; live needs Derek's OK.
- Full prepush UI gate takes over an hour in the cloud; the quick set is the push gate in practice.
- 2026-12-13 PR 3038 (issues 3032 to 3034): ceilingLooks (inside ceiling and beams follow the wall look), frontLooks (solid looks get a dotted sign skin; awning stripes and door pots take the look's stripe colour), rounder Snowy roof snow and String lights bulbs up the roof's gable edges. Theme slot holds one look, so roof lights and snow come from the String lights and Snowy roof looks, not alongside a wall colour; a separate roof decor slot is the alternative if Derek asks. Game uses the walk-in plot (SpaPlotInside) themes; the _Big models are unused at runtime.
- 2026-12-13 PR 3080 (issue 3073, page video note): switch overheadLooks. Wreath, LitTree, Gingerbread, Bubble and the 4 pattern looks each hang garlands and ornaments from the walk-in room's 3 wash floor beams (overheads.py, CleanACat_Theme_<Look>Overhead). Mint/Peach/Lilac/Disco/Royal already had bunting and lanterns. To check: those 5 theme models were built for the 36 wide room (banners at x 19.6), the walk-in room is 48 wide, so their side banners may hang off the walls (not looked at in Studio). Sheets: shared folder work/3073-overhead-looks/.
