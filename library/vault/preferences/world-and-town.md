---
name: world-and-town
description: Derek's calls on the spa, the town, props, signs, marks and gifts in the world. Read before placing or marking anything in the world.
tags: [vault, preferences, world, gameplay, model]
areas: [gameplay, model, design, vfx]
---
# World and town

## Placement
- **Props never stand in a walkway.** A board, stand or decoration goes beside the path. (2026-12-16: the advent board and the feedback stand both had to move; 2026-12-22, issue 3900: "christmas tree feels a little too in the middle of spa", switch `treeAside`)
- **Nothing clips through a wall** or sticks into the next room. (2026-12-11)
- **Walls read as one smooth surface:** no patch of another room's colours or trim left where a doorway was walled in. "back of store still shows a little bit of the wall miss designed and not smooth all across like cat hotel colors sneaking in" (2026-12-20, issue 3665, switch `wallFill`)
- **The spa ceiling sits high enough** that roof decorations never flash into the camera; a height change must not break any decoration or build. (2026-12-19, issue 3607)
- **The player's tub has room around it:** the three helper tubs and everything that goes with them stand along the back wall, not in a row beside the player's tub. "move the 3 helper tubs and everything associated with them to the back along the wall, it makes players tub feel too crowded now" (2026-12-21, issue 3730, `helperRow` off; replaces the 2026-12-10 call to put them in line with the tubs)
- **No pointless parts:** a roof starts at the rim; trim that reads as a pointless extension goes. (2026-12-10) **No lawns anywhere:** "just remove all lawns its not needed in this game" (2026-12-21, issue 3727); the town ground and spa yards are paved. **One back door per spa,** the hotel's; the old second doorway is walled in, also on an empty spa: "remove 2 door sections only 1 goes to hotel so fill that gap properly" (2026-12-21, issue 3727, switch `emptyWalls`). Asked again 2026-12-22: "I see the 2 open door spots in the back of the spa this should only be one now since the cat hotel only has one entrance ... find all instances of that and update it" (issue 3962): the wall is in the plot models themselves now (`plot.BACK_DOORS`), so every picture, video and sheet drawn from the build scripts shows one door. Never draw, render or film a spa with a second back opening, and build videos from the newest models.
- **Nothing floats,** effects included (no Z's hanging in the air). Check: [floating-model-parts](../recurring/floating-model-parts.md)
- **Cat hotel:** a roomy play space, never rows of stalls. (2026-12-09) Its back windows are real see-through windows (2026-12-19, issue 3575); no old door leaf left on a wall (2026-12-19, issue 3574). Its guests walk on their legs between spots (never slide, pop or bounce in place) and do different things at once, such as one in the tunnel, one on a cat tree and one at a food bowl: "not exactly like that but that sort of vibe" (2026-12-20, issue 3688). Pets out on an expedition play in there too "until their run is done" (2026-12-22, issue 3907, switch `crewPlay`).

## Signs and marks
- **No repeated signage on every plot.** An empty spa has shut doors and one small Empty sign. (2026-12-16)
- **No pop-up for an arrival.** A special cat or visitor gets a gentle star over it; a red "!" only for a player's first one. "A pop up adds too much bloat." (2026-12-16)
- **No big or aggressive "!" marks.** Gifts around the map are "a nice bonus not something needed to go to": small marks, shown only outside the spa, hidden once the day's gifts are used up. (2026-12-16)
- **Marks tell the truth:** no sleep Z's on a carried or crated cat, no mark for something the player cannot do now. (2026-12-16)
- **The builder works at the thing he builds** and never swings at nothing; his toolbox goes with him. A finished build drops into place in a short builder scene, never cones. (2026-12-16, issues 3349, 3329) He walks to it and never teleports, his site is no bigger than the build, and he always stands on the ground: "if he can't reach he can just hit the air" (2026-12-21, issue 3725, switches `sceneWalk`, `siteFit`, `builderGround`)
- **The finish scene camera is never in or against a wall,** on any build or Spa Level: it is "the satisfying payoff after a long wait". "finishing builds still puts your camera in walls do a qa check for every build and level and make sure this is perfect" (2026-12-22, issue 3944, switch `sceneSure`; said 2026-12-21 too, issue 3725). Check: [camera-in-walls](../recurring/camera-in-walls.md)
- **Cat face bubbles** always show over the cats in the spa, smaller the further away, and not too big up close. (2026-12-16) Never from outside it: "cat bubbles show too far away outside spa" (2026-12-22, issue 3875, switch `tagInside`). All in one row at one height, still when a cat lies down: "cat bubbles are still not all at the same height" (2026-12-22, issue 3911, switch `tagLevel`)
- Station name signs: short text with a picture. (2026-12-09)
- **Every station works the same way:** a sign, a semicircle ring in front, its window opens on walk-up and closes on walk-off, and a small red "!" when something is ready or a slot is free. "make a clear check in area with sign and maybe a semi circle outline like the other stations ... and red exclamation mark if they are ready to be claimed or slots open to be used" (2026-12-19, hotel Expedition Desk, issue 3573). "free pet circle doesn't work and the station/pet for it kind of sucks" (2026-12-19, issue 3592). The hotel's Expedition Desk too: "expeditions menu should auto open when on the stand area" (2026-12-21, issue 3720, switch `expeditionRing`). Rings stay off the tan road round the fountain: "station circles are just creeping onto the middle road" (2026-12-19, issue 3598, switch `ringBack`). Check: [station-ring-broken](../recurring/station-ring-broken.md)

## Town
- The player lives at the spa; the town holds stations to visit (leaderboards, limited stock, event booth, free cat stand). (2026-12-08)
- **Leaderboards:** a playtime board, in place of Top Washers. (2026-12-16)
- **The free pet for joining the group is the one loud stand:** a child sees from across the square that a pet is free there, which pet and how rare, and that it is for joining the group. "make the free pet for joining group obvious like this as it pulls lots of group joins" (2026-12-22, issue 4054, switch `freePetSign`; his picture was a guide to how clear, not a look to copy). The thread's picks, not his words: loud by size and colour only (no flash or bounce), and the big words go once the gifts are taken.
- **First town gift** is scripted to be a crate or better. Reveal endings feel good. (2026-12-16)
- **Town presents clear fast:** the checkmark comes in with the prize. "presents around map should pop up the checkmark to clear it faster"; a tap skips the animation: "making tapping/clicking in gift menu skip animation" (2026-12-22, issue 3896, switch `giftTick`)
- Snowy town look is for the event only. (2026-12-08)
- **Day and night change slowly,** over several seconds, never a quick flash between spa and town. "the night to day switch too fast" (2026-12-19, issue 3605, switch `skySlow`)
- More patterned wallpapers and sign skins, not only solid colours. (2026-12-12)
- **Wallpaper and ceiling decorations are two picks:** a wallpaper never hangs its own set over the one in the roof spot. "some wallpaper adds roof decorations that conflict with the roof decorations spots so make it 2 seperate things like diamond roof and diamond wallpaper" (2026-12-22, issue 3924, switch `roofSplit`)
- **A Spa button at the bottom middle takes the player home** whenever they are far from their spa, also while a customer waits; gone near the spa. "teleport back to spa button missing from bottom middle when far away from spa" (2026-12-21, issue 3767; again 2026-12-22, issue 3885)
