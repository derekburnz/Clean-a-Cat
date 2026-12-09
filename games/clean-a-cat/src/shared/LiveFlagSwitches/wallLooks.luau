--!strict
-- wallLooks (issue 2578; Derek 2026-12-09: "too much wallpaper missmatching make it clean and simple and make
-- cosmetics to change it if needed"): the spa's wall look is the player's pick. Plain cream walls by default; the
-- Bubble Wallpaper, once built, shows in the Looks window's Spa looks tab and goes up only when picked (the theme
-- slot, PassWearRules.BUILT, PassWearService). The build itself draws no paper (CatalogueRules.LOOKS_FLAG,
-- CatalogueService) and keeps its +tips perk. Needs passWear and catPass. Server.
return { default = "off" }
