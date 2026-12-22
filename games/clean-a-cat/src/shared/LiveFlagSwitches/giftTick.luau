--!strict
-- giftTick: (issue 3896, Derek 2026-12-22; needs townGifts, best with giftReveal and giftLand) the green tick on the
-- town gift's roll pop-up comes in with the prize, under 3 s after the pickup instead of 5 to 6, and closes on its first
-- tap: a shorter roll at the same card speed, a shorter hold, and the stars, name and rarity pill play on beside the
-- tick. A tap or click anywhere on the pop-up skips the animation straight to the prize with everything in, and the
-- next one closes it. Also the goal gift's pop-up, the same one (GiftRevealRules.TICK_*, UI/TownGiftRoll). Client only: no remote, no save field, odds unchanged. Off by default.
return { default = "off" }
