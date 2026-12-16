--!strict
-- tierClear (issue 3358, Derek 2026-12-16): the spa bar over the Build window says what is needed ("1/3 built", a
-- "Next: Second Tub" line) and spa tiers read "Level" everywhere, not "Tier". Read by UI/BuildWindow, TierClearRules
-- and PlainWordsRules.wordsNow. Off: the bar and words are as they were. Go-live line: docs/growth/go-live/tierClear.md.
return { default = "off" }
