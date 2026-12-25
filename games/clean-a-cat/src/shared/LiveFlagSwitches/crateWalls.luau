--!strict
-- crateWalls: (issue 4442) the Bubble Wallpaper from a Decor Crate goes on the walls by itself while no wallpaper is
-- on, as it does when it is built (wallpaperOn, which this needs, with wallLooks). Without it the crate said "Bubble
-- Wallpaper is in your spa!" and the walls stayed plain. A look the player picked stays on. Server only
-- (BuildService.giveBuilt).
return { default = "off" }
