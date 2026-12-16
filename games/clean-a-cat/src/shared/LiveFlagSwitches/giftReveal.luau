--!strict
-- giftReveal: (issue 3303, Derek 2026-12-16; needs townGifts) the end of the town gift's roll pop-up. Once the strip
-- stops, the prize lifts out of it, pops and settles on a soft glow with one ring in its rarity's colour, five stars
-- show the rarity without words, then the name, the rarity pill and the green tick pop in one after another; a tap
-- cannot close it before the tick is in (GiftRevealRules, UI/TownGiftRoll). Client only: no remote, no save field,
-- the odds button and list unchanged. Off: the old reveal. Off by default.
return { default = "off" }
