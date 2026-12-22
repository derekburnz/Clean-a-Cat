--!strict
-- giftTick: (issue 3896, Derek 2026-12-22; needs townGifts, best with giftReveal and giftLand) the green tick on the
-- town gift's roll pop-up comes in with the prize, under 3 s after the pickup instead of 5 to 6, and closes on its first
-- tap: a shorter roll at the same card speed, a shorter hold, and the stars, name and rarity pill play on beside the
-- tick (GiftRevealRules.TICK_*, UI/TownGiftRoll). Client only: no remote, no save field, odds unchanged. Off by default.
return { default = "off" }
