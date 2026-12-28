--!strict
-- noSkipRewards: (issue 4736, Derek 2026-12-27: "Remove all build skip rewards and replace it with other stuff") no
-- reward gives a saved Finish now. The Cat Pass gives minutes of 2x wash coins and one more Royal Crate where the
-- skips were (CatPassRules.rewards), the 20 minute play gift is 2 Catnip Bubble Bombs (PlayGiftRules.steps), and the
-- checkinBest list is the one with no skip (CheckinRules.noSkip). The skips a save still holds are paid out in coins
-- once, at the join or when this goes on (BuildService, FinishRules.cashOut); off by default
return { default = "off" }
