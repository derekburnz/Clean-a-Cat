--!strict
-- giftOnce: (issue 4145, Derek 2026-12-23: "gift pop up when landing on crate shows twice its repitive") a gift that
-- gives a crate shows one pop-up, the gift roll: the first crate line "You got a crate! Open it in Pets" stays away
-- for a crate that came from a gift. CrateController, GiftOnceRules. Needs townGifts and crateMenu. Client only.
return { default = "off" }
