--!strict
-- GiftOnceRules: one pop-up when a gift lands on a crate (switch giftOnce, issue 4145; Derek 2026-12-23: "gift pop up
-- when landing on crate shows twice its repitive"). The gift roll pop-up (UI/TownGiftRoll) already shows the crate
-- the gift gave. CrateController then saw the crate count rise for a player with no pet yet and showed its first
-- crate line as a second big pop-up ("You got a crate! Open it in Pets"); with giftFirst a new player's first gift
-- is always a crate or better, so new players saw both. Now the first crate line waits WAIT seconds for the gift's
-- own message and stays away when the crate came from a gift. The "!" on the Pets button still says where it is.
-- Pure, so tests/specs/GiftOnceRules.spec.luau covers it; CrateController reads it.
local GiftOnceRules = {}

GiftOnceRules.FLAG = "giftOnce"
-- The server pays the crate and sends the gift's message in the same step, but the crate count (a Player attribute)
-- and the message (a remote) may reach the client a frame apart: the line waits this long before it decides.
GiftOnceRules.WAIT = 0.5
GiftOnceRules.NEAR = 3 -- seconds: a gift's crate message this close to the count rising is that crate

-- Whether the first crate line stays away. `sinceGift`: seconds since a gift last gave this player a crate, nil
-- when none did this visit.
function GiftOnceRules.holds(on: boolean, sinceGift: number?): boolean
	return on and sinceGift ~= nil and sinceGift >= 0 and sinceGift <= GiftOnceRules.NEAR
end

return table.freeze(GiftOnceRules)
