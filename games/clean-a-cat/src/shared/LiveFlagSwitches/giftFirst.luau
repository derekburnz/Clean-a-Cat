--!strict
-- giftFirst: (issue 3312; needs townGifts and pets; TownGiftRules, TownGiftService.claim, TownGiftRoll's odds card) a
-- player's first ever town gift rolls only from the table's crates and pets (a crate or better), and that pop-up's odds
-- card says so with its own chances. The saved mark is the save's townGifts, nil until the first pickup. Free gifts only.
return { default = "off" }
