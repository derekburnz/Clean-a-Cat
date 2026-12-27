--!strict
-- adventStar: (issue 2225, with passWear) the advent star door 24 of the calendar gave (ended 2026-12-24, taken out in
-- issue 4713) is a spa look the player keeps for good: Model-Agent's gold star (CleanACat_Theme_AdventStar) hangs over the room's middle in the theme slot,
-- worn like a CatPass theme and listed in the CatPass and Looks windows only once owned; owned while
-- door 24 is in the save's adventOpened (AdventRules, PassWearRules.KEPT, withKept; PassWearService); no new remote or save field; off by default
return { default = "off" }
