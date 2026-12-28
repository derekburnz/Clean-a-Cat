--!strict
-- moreSpecials: (issue 4703; Derek 2026-12-25: "the special cats rarely come and to make it more common") a special
-- visitor comes 2 to 4 minutes of play after a join (the wait of 8 to 15 minutes started over at every join, so a
-- short visit met none), then 5 to 8 minutes after the last one (was 8 to 15). A save's scripted first visitor at
-- 4:00, the crate chance, the pay and every rarity chance stay. Server only: SpecialRules.waits, read by SpaService
-- (tickVisitors). Needs specialVisitors (on).
return { default = "off" }
