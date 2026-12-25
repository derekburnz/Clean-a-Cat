--!strict
-- returnOwnDay (issue 4450): the come back tomorrow crate comes on the next day of the player's own calendar, as the
-- Tomorrow card says. Without it the days are UTC days, and a player who first joined on a US evening and came back
-- the next day got nothing until the day after. Read by ReturnGiftService (ReturnGiftRules.due).
return { default = "off" }
