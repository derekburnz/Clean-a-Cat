--!strict
-- plainWalls (issue 2573; Derek 2026-12-09: "too much wallpaper missmatching make it clean and simple and make
-- cosmetics to change it if needed"): the spa's walls stay the plot's own plain cream with the mint wainscot. The
-- Bubble Wallpaper build keeps its tips perk and its place in the Decor line but draws no paper
-- (CatalogueRules.LOOK_ONLY, CatalogueService); a wall look players pick themselves comes with its own issue. Server.
return { default = "off" }
