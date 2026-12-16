--!strict
-- giftFirst: (issue 3312; needs townGifts and pets; TownGiftRules, TownGiftService.claim, TownGiftRoll's odds card) a
-- player's first ever town gift rolls only from the table's crates and pets (a crate or better), and the odds card
-- says so. The saved mark is the save's townGifts, nil until the first pickup. Free gifts only.
return { default = "off" }
