--!strict
-- rewardBurst: every reward claim (check-in, Play gifts, achievements, Cat Index, CatPass, Free Rewards, Claim all)
-- shows the shared lively reward pop-up: a white card rimmed in pink bounces in, pink and white rays and a glow grow
-- behind the item, the item pops and settles, sparkles and confetti burst, the numbers count up, a soft sound plays and
-- any tap closes it; every motion settles in 1.1 s (issue 2568). Read by UI/RewardPop, UI/ClaimTap, UI/init and
-- Effects/RewardBurst through RewardBurstRules.FLAG. Client only; off by default. Go-live line:
-- docs/growth/go-live/rewardBurst.md.
return { default = "off" }
