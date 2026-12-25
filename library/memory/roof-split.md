---
name: roof-split
description: Spa looks split into wallpaper and roof (issue 3924, roofSplit, PR 3960)
---
- Derek 2026-12-22: "some wallpaper adds roof decorations that conflict with the roof decorations spots so make it 2 seperate things like diamond roof and diamond wallpaper for example".
- Cause: with wearSlots several looks hung their own overhead set at the same three beams (z 8, 17, 25).
- Built (switch roofSplit, needs wearSlots): 13 roof looks `<Base>Roof` (RoofLookRules) in the themeRoof slot with SnowyRoof, free with the base look, not counted in the Index. Ceiling colours stay with the wallpaper.
- Saves: no schema change. No roof pick means the walls' set, else holiday's, else counter's; the next spa look pick writes it down (pinRoof). "none" in themeRoof is a roof taken off.
- Mint, Peach, Lilac, Disco, Royal have ceiling pieces inside their own model; PassWearService.keepHalf splits them at 22 studs from the middle. The advent star takes the place of the middle piece.
- The 13 tile pictures are uploaded (2026-12-22, once; ids in Icons.luau in PR 3960). Moderation said Reviewing at upload: check they load on dev.
- Not seen in Studio.
- Traps: a merge with conflicts can be committed with markers left in, grep for them. StyLua over tests/ reformats other people's specs.
