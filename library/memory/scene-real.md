---
name: scene-real
description: Finish scenes at a real thing (issues 3979, 3980; sceneReal, sceneEach): design, picks, check traps
---
Follow-ups of the finish scene QA (issue 3944, scene-sure.md). The coordinator took both picks on 2026-12-22, no wait for Derek.

sceneReal (issue 3979, PR 3986): the tidy spa draws no Second, Third or Fourth Tub, yet the finish dropped a full size tub in and faded it, and a blue ghost of it waited. Now the scene plays at the player's own wash tub (BuildScene.subjectOf, subjectShot): builder, four dust puffs and thuds, sparkle, glow, and a pill with a coin and "+2 a cat" (Effects/GainPop, BowPop's timing). Picks made:
- No ready outline on the wash tub: construction in the wash view, which Derek removed (issue 3729).
- BuildScene.spotOf unchanged: while the build runs the builder keeps his old site, so he does not crowd the wash.

sceneEach (issue 3980): builds with no model got a scene at the thing they change (eachSubject): CatHotel the back door (stations folder "BackDoor"), HotelRoom3 and 4 the room spot or, in the playroom hotel (hotelPlay, no SpotHotelRoom spots), the check-in desk SpotHotelDesk as a 5x4x5 box, Rinser2 the own tub (no model since issue 2538). The pill reads BuildViewRules.bitsOf (last bit). The thing is looked up again at the glow: the server redraws a door or tub as a new model.
No scene on purpose: tub looks (tubNow builds them on purchase; Effects/LaunchFx is their reveal).

wallpaperOn (issue 3994): BubbleWallpaper is a wall look (wallLooks), so its finish changed nothing in the spa. The coordinator's call 2026-12-22, NOT yet Derek's: it goes on by itself when it finishes, while no wallpaper is on (BuildService.wearBuilt calls PassWearService.gotten; a picked look stays). Keep off on live until Derek has seen it on dev. Scene: the client waits up to 3 s for the server's PassTheme model (attribute PassThemeId), then frames one stretch of an inside wall (16 studs wide, full height; BuildScene.stretches, nearest four tried). A whole wall (48 studs) has no camera spot inside the room, and the look's biggest piece is an outside skin, so pick pieces under PassThemeInside. The check dresses the walls with the server's SpaInside and SpaOutside (wearLook).

Facts worth keeping:
- The player's own wash tub is built on the device (ScrubController.buildTub) in Workspace folder PH_SpaPrototype, named CleanACat_Station_Tub whatever its look; it is not in the plot. Anything that tests views by the plot alone misses it.
- With the tub in the check's world the check found two sceneSure misses: the first tub's mat (RugSet at SpotTub) had no scene at all, its middle being under the tub; the hand jug was framed from behind the tub's bubbles (CanQuery off, outside the plot). Fixes: SceneView.pick `carried` (looked past for sight only), BuildScene.standsOn and tubFor.
- Scene check: scenecheck.luau stands the tub (water and foam CanQuery off as the game does), judges subject shots, wants 25% of a build under a standing thing in plain sight, and fails an offered build with no scene unless noSceneWhy names why (only with sceneEach on).

Traps:
- CI's luau-lsp is stricter than analyze.mjs: `for _, x in t or {}` and table.move into an optional table failed only there. Type the table first.
- The unit test runtime has Vector3 but no CFrame: keep pure helpers on Vector3.
- analyze.mjs piped through grep hides its exit code: read the count line before committing.
