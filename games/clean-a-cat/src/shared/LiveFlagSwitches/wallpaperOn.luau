--!strict
-- wallpaperOn (issue 3994; the coordinator's call of 2026-12-22 after Derek's finish scene QA, issue 3944: "this is
-- supposed to be the satisfying payoff after a long wait"): when the Bubble Wallpaper build finishes, the wallpaper
-- goes on the walls by itself while no wallpaper is on (BuildService calls PassWearService.gotten, as a first
-- CatPass or Winter Bells look goes on). A look the player picked is never taken off. With sceneEach the finish
-- scene then plays on the wall (Effects/BuildScene). Needs wallLooks. It changes wallLooks' "plain walls by
-- default" (issue 2578) for a player who built the wallpaper. Off by default; never on live without the owner's
-- word.
return { default = "off" }
