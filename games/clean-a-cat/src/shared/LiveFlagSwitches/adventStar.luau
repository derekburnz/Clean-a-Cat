--!strict
-- adventStar: (issue 2225, with passWear and advent) the advent star door 24 gives is a spa look the player keeps
-- for good: Model-Agent's gold star (CleanACat_Theme_AdventStar) hangs over the room's middle in the theme slot,
-- worn like a CatPass theme and listed in the CatPass and Looks windows only once owned; it goes on by itself on
-- door 24 while no theme is on; stays owned after the event (PassWearRules.KEPT, withKept; PassWearService,
-- AdventService); no new remote or save field; off by default
return { default = "off" }
