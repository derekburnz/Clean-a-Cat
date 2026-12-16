--!strict
-- giftNoWait: (issue 3304, Derek 2026-12-16: "certain gifts I find around the map don't open immediately"; needs
-- townGifts) a town gift reached soon after another opens at once: the wait between one player's pickups is
-- TownGiftRules.QUICK_COOLDOWN (1 s) in place of COOLDOWN (20 s), read by TownGiftService. The idle rule, the 6 a
-- server cap and the 12 a day cap are unchanged. On the device a pop-up that shows hurries when the next gift is
-- picked up (UI/TownGiftRoll). A player who found all 12 of the day sees no ! over the gifts until the next UTC day
-- (the Player attribute TownGiftsLeft, TownGiftRules.markerLeft) and is told "Come back tomorrow" each time they
-- reach one. No new remote, no save field. Off: the 20 s wait and the ! for everyone. Off by default.
return { default = "off" }
