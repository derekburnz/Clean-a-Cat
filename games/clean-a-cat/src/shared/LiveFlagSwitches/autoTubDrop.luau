--!strict
-- autoTubDrop: (issue 2384, Derek 2026-12-08: "make things like dropping off cat in tub happen automatically when
-- nearby tub with cat in arms no need to click tub just adds friction") walking into CarryRules.AUTO_PLACE_REACH studs
-- of the player's own tub with a customer's cat in their arms puts it in, once per carry, through the same
-- RequestPlaceCat and its unchanged server checks (CarryController). The "Put in tub" pill stays as a fallback. It
-- changes the first session's carry step: the pointer still leads to the tub and the cat goes in on arrival.
return { default = "off" }
