--!strict
-- giftBright (issue 5166, Derek 2026-12-29: "daily rewards menu looks clean update how the timed gifts menu looks"):
-- the Gifts page in the look of the Daily page beside it. Each gift is a card in its own strong colour with light rays
-- behind a big prize, its words in white and a plate at the foot; the strip on top wears the next gift's colours. A
-- pressed Claim shows Claimed at once. Needs giftBoard and giftTop. Read by UI/PlayGiftBoard (drawn by
-- UI/PlayGiftBright and UI/BrightCard). Client only, no remote, save or reward change.
return { default = "off" }
