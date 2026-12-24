--!strict
-- barsFaster: (issue 4183; Derek 2026-12-23: "make the patient bars like 30% faster") every rarity's waiting heart bar
-- and the first 10 minutes bar drain 1.3 times as fast (Common 90 to 69 s, Uncommon 65, Rare 58, Epic 50, Legendary
-- 46, first minutes 240 to 185), special visitors' too (240 to 185, the first one's 600 to 462; Derek: "rush a special
-- its fine"). HeartRules.lasts, read by SpaService.lastsFor for customers who join after it turns on.
return { default = "off" }
