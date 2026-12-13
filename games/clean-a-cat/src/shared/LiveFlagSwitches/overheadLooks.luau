--!strict
-- overheadLooks (issue 3073; Derek 2026-12-13, page video notes: "make sure it's not just a wallpaper changing and
-- also has some sort of like overhead decoration changing with those shots. Make them if they're not in the game and
-- they need to be."): the eight spa looks that hung nothing from the ceiling (Wreath, Lit tree, Gingerbread counter,
-- Bubble wallpaper and the four pattern looks) each hang their own garlands and ornaments from the walk-in room's
-- ceiling beams over the wash floor (ThemeInsideRules.OVERHEADS, CleanACat_Theme_<Look>Overhead, server
-- Util/SpaInside via PassWearService), high over the tubs, the counter and the players. Needs insideLooks, passWear
-- and catPass; the walk-in spa only. Server, nothing saved.
return { default = "off" }
