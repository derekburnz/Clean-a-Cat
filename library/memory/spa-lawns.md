---
name: spa-lawns
description: All lawns paved, empty spa back wall with one door (issue 3727, emptyWalls, PR 3740); roof ask open
---
- Derek 2026-12-21 9:16 AM ET: "remove this side lawn area from both sides of spa". 9:51 AM: "just remove all lawns its not needed in this game" and "remove 2 door sections only 1 goes to hotel so fill that gap properly". Earlier: empty spas show "old pieces of roof that don't look right".
- Lawns (no switch): plot.py `_banks` and town.py `_bank` removed; town ground plate `town.GROUND` and LAWN_RINGS now paving (same radii and heights, lawn_z unchanged), promenade rim bank paved, island top paving_light, plot `_yard` paving_light on all three plots, near HILLS and `_hills` removed (and their snow in xmas.py). Kept: trees, hedges, beds, far backdrop (fur_fern far ground and hills past the map edge, still green).
- Rebuild: `.venv/bin/python assets/clean-a-cat/blender/build_all.py --only BackDoorShut,Area_SpaPlot,TownRing,TownWinter` (~3 min). TownRing/TownWinter FBX are never committed.
- Doors: free plots draw no stations, so both back doorways stood open. emptyWalls: StreetDressController puts VipDoorFill at SpotVipDoor and CleanACat_Area_BackDoorShut (frame + shut door, backdoor.build_shut) at SpotGardenDoor (StreetDressRules.WALL_FILLS). Owned plots already get the VIP fill. Walling the VIP door into the plot model itself would ripple into wallpapers, SpaInside skins, wallFill and hotel SpotHotelEnter2, so not done.
- Roof: Derek's "old pieces of roof" were the gable ends "off the lines" (10:15 AM picture): the gable wedges stood 0.02 in from the side walls and 0.03 into them, back one smaller, both past the ridge (ledge line plus ridge seam). plot._roof now: each wedge wall to ridge, on the side walls' top (top + 0.02), width w. Renders in shared folder work/3727-spa-lawns/.
- pr_qa.sh on a cloud thread: PATH="$PWD/.venv/bin:$PATH" GAME_REPO=$PWD; delete local pr<N> branch to see a new head.
