--!strict
-- goalGiftOpen: the "Find your gift" goal's gift really opens (issue 3810). When the player reaches it, the server
-- rolls a town gift reward, pays it and the client plays the town gift roll pop-up, in place of only the "You found
-- your gift!" line; not counted toward the daily town gift limit. Needs townGifts. Read by
-- server/Services/GoalVarietyService (TownGiftService.openFor). Never on live without Derek's word.
return { default = "off" }
