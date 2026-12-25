---
name: fuse-cheer
description: Fuse shows nothing in the Pets window (issue 3886, fuseCheer, PR 3993): cause, design, gate traps
---
- Bug run 2026-12-22, finding 9: "Three pets vanish and the new one lands at the bottom of the list, off screen. Nothing was seen". Not a call from Derek himself.
- Cause: the server's PetFused plays the star up moment only on the pet's model in the spa, behind the open window; a pet with nobody has no model, so nothing plays.
- Design (switch fuseCheer, off by default): a moment INSIDE the Pets window body, not a pop-up over it (window-parts call: pop-ups over a full-screen menu only for warnings and purchase confirms; so not UI/RewardPop, which the issue named). Round picture pops in, round gold burst (Effects/FuseBurst on RollBurst's timing functions), new star lands, name, starUp sound once; about 1.4 s, a tap ends it. Fuse all: ONE moment, best four side by side ("The prize shows once", pets-and-crates). Then the list glides to the new tile, which wears a gold ring 2.6 s.
- Timings are pure in shared/FuseCheerRules.luau (25 specs). Thread's picks, not Derek's: 1.4 s length, four pets most, ring 2.6 s.
- Look rule met late: roblox-ui-genre-studs says never tween a stroke's Thickness, so the ring beats by colour (gold toward Kit.GOLD_INK) with one line width.
- Gate traps: (1) the gate looks 2.5 s after a scene's code ends, so a short moment is triggered with task.delay to be mid-way then. (2) coverpic lets a word lie on a picture only when an OPAQUE PARENT of the word covers it: a whole sheet beside the cards passed at 16 sizes and failed at ipad43 and ipadpro; the cards now stand inside the sheet. Both are in library/areas/ui/CONTEXT.md.
- Not seen or heard in Studio or on a device (as of the PR): the feel needs Derek's eye on dev.
- Pictures: shared folder work/3886-fuse-cheer/.
