---
name: world-and-town
description: Derek's calls on the spa, the town, props, signs, marks and gifts in the world. Read before placing or marking anything in the world.
tags: [vault, preferences, world, gameplay, model]
areas: [model]
match: ["town", "prop", "signage", "walkway", "street", "plot", "ceiling", "wall", "wallpaper", "station", "leaderboard", "builder", "cat hotel", "town present", "town gift", "teleport", "day and night", "floats", "clips through", "spa building"]
---
# World and town

One call per line, with its date. His exact words: [history](../history/world-and-town.md). Open that only to settle what a line means.

## Placement
- **Props never stand in a walkway.** A board, stand or decoration goes beside the path. (2026-12-16: the advent board and the feedback stand both had to move; 2026-12-22, issue 3900, switch `treeAside`)
- **Nothing clips through a wall** or sticks into the next room. (2026-12-11)
- **Walls read as one smooth surface:** no patch of another room's colours or trim left where a doorway was walled in. (2026-12-20, issue 3665, switch `wallFill`)
- **The spa ceiling sits high enough** that roof decorations never flash into the camera; a height change must not break any decoration or build. (2026-12-19, issue 3607)
- **The player's tub has room around it:** the three helper tubs and everything that goes with them stand along the back wall, not in a row beside the player's tub. (2026-12-21, issue 3730, `helperRow` off; replaces the 2026-12-10 call to put them in line with the tubs)
- **Helpers take the same waiting cats the player sees,** one cat per counter spot, never stacked or hidden, and a customer stays at the counter until the helper has their cat in hand. (2026-12-23, issues 4194, 4195, switch `helperReach`)
- **No pointless parts:** a roof starts at the rim; trim that reads as a pointless extension goes. (2026-12-10)
- **No lawns anywhere.** (2026-12-21, issue 3727); the town ground and spa yards are paved.
- **One back door per spa,** the hotel's; the old second doorway is walled in, also on an empty spa (2026-12-21, issue 3727, switch `emptyWalls`). Asked again 2026-12-22 (issue 3962): the wall is in the plot models themselves now (`plot.BACK_DOORS`), so every picture, video and sheet drawn from the build scripts shows one door. Never draw, render or film a spa with a second back opening, and build videos from the newest models.
- **Nothing floats,** effects included (no Z's hanging in the air). Check: [floating-model-parts](../recurring/floating-model-parts.md)
- **Cat hotel:** a roomy play space, never rows of stalls. (2026-12-09) Its back windows are real see-through windows (2026-12-19, issue 3575); no old door leaf left on a wall (2026-12-19, issue 3574). Its guests walk on their legs between spots (never slide, pop or bounce in place) and do different things at once, such as one in the tunnel, one on a cat tree and one at a food bowl (2026-12-20, issue 3688). Pets out on an expedition play in there too, until their run is done (2026-12-22, issue 3907, switch `crewPlay`), and never stand in a line at the wall after it (2026-12-29, issue 5190, switch `crewNoLine`).
- **The spa's beige paving runs straight to the brown circle path,** with no brown strip between them (2026-12-24, issue 4279)

## Signs and marks
- **No repeated signage on every plot.** An empty spa has shut doors and one small Empty sign. (2026-12-16)
- **No pop-up for an arrival.** A special cat or visitor gets a gentle star over it; a red "!" only for a player's first one. (2026-12-16)
- **No big or aggressive "!" marks.** Gifts around the map are a nice bonus, not something the player must go to: small marks, shown only outside the spa, hidden once the day's gifts are used up. (2026-12-16)
- **Marks tell the truth:** no sleep Z's on a carried or crated cat, no mark for something the player cannot do now. (2026-12-16)
- **The builder works at the thing he builds** and never swings at nothing; his toolbox goes with him. A finished build drops into place in a short builder scene, never cones. (2026-12-16, issues 3349, 3329) He walks to it and never teleports, his site is no bigger than the build, and he always stands on the ground: what he cannot reach, he works at from below. (2026-12-21, issue 3725, switches `sceneWalk`, `siteFit`, `builderGround`) One builder is seen per build, never a second one standing by (2026-12-22, issue 4016, switch `builderOne`)
- **Nobody builds and nothing waits:** a build stands the moment it is bought, its finish scene plays right away, and no builder, toolbox, cones or building area stands in the spa, the town or a wash. It replaces the line above while its switch is on. (2026-12-27, issue 4733, switch `buildInstant`)
- **The finish scene camera is never in or against a wall,** on any build or Spa Level: it is the payoff after a long wait. Check it on every build and level. (2026-12-22, issue 3944, switch `sceneSure`; said 2026-12-21 too, issue 3725). Check: [camera-in-walls](../recurring/camera-in-walls.md)
- **Cat face bubbles** always show over the cats in the spa (2026-12-16), at one steady size near or far (2026-12-25, issue 4586, switch `tagOneSize`; replaces smaller the further away). Never from outside it (2026-12-22, issue 3875, switch `tagInside`). All in one row at one height, still when a cat lies down (2026-12-22, issue 3911, switch `tagLevel`)
- **A stand's name never vanishes because a HUD piece is in front of it.** (2026-12-23, issue 4171, switch `titleStay`)
- **The camera zooms out less far.** (2026-12-23, issue 4164, switch `zoomNear`; 32 studs is the thread's pick)
- Station name signs: short text with a picture. (2026-12-09)
- **Counter mats always show,** one for every place the counter has, with a cat on it or not (2026-12-23, issue 4192, switch `matStay`; replaces hiding empty mats, issue 3131)
- **A stand's words match what is left there:** no "FREE PET!" once the pet is taken; a calm wait while the 30 minute crate counts down, and a red "!" outside when it is ready and unclaimed. (2026-12-23, issue 4180, switch `freePetWait`)
- **Every station works the same way:** a sign, a semicircle ring in front, its window opens on walk-up and closes on walk-off, and a small red "!" when something is ready or a slot is free. (2026-12-19, hotel Expedition Desk, issue 3573; free pet stand, issue 3592). The hotel's Expedition Desk too (2026-12-21, issue 3720, switch `expeditionRing`). Rings stay off the tan road round the fountain (2026-12-19, issue 3598, switch `ringBack`). Check: [station-ring-broken](../recurring/station-ring-broken.md)

## Town
- The player lives at the spa; the town holds stations to visit (leaderboards, limited stock, event booth, free cat stand). (2026-12-08)
- **Leaderboards:** a playtime board, in place of Top Washers. (2026-12-16)
- **The free pet for joining the group is the one loud stand:** a child sees from across the square that a pet is free there, which pet and how rare, and that it is for joining the group. (2026-12-22, issue 4054, switch `freePetSign`; his picture was a guide to how clear, not a look to copy). The thread's picks, not his words: loud by size and colour only (no flash or bounce), and the big words go once the gifts are taken.
- **First town gift** is scripted to be a crate or better. Reveal endings feel good. (2026-12-16)
- **Town presents clear fast:** the checkmark comes in with the prize, and a tap skips the animation (2026-12-22, issue 3896, switch `giftTick`)
- Snowy town look is for the event only. (2026-12-08)
- **Day and night change slowly,** over several seconds, never a quick flash between spa and town. (2026-12-19, issue 3605, switch `skySlow`)
- **Stars never race over the sky:** hidden while the sky changes, then out and still. (2026-12-25, issue 4581, switch `starsStill`)
- More patterned wallpapers and sign skins, not only solid colours. (2026-12-12)
- **Wallpaper and ceiling decorations are two picks:** a wallpaper never hangs its own set over the one in the roof spot. (2026-12-22, issue 3924, switch `roofSplit`)
- **No teleport button in town:** nothing pops up to take the player home when they are far from their spa; they walk back. The map's own trip home stays in the code, but the round menu (`hudQuick`) has no Map button. How many players leave while away from their spa is counted. (2026-12-27, issue 4763, switches `homeGone`, `leaveWhere`; replaces the Spa button of 2026-12-21 and 2026-12-22, issues 3767, 3885, 4005)
- **Players walk into each other's spas and look around,** by default and with no invisible barrier. (2026-12-25, issue 4692, switch `visitSpas`). The thread's pick, not his words: a spa nobody has stays shut at its doors.
- **No like posts at the spas:** no heart sign at a spa's gate and no mention of liking a spa. The ask to like the game itself stays. (2026-12-27, issue 4738)
- **The names over the town stands step away while a menu is open.** (2026-12-22, issue 4005, switch `teleportSpa`)
