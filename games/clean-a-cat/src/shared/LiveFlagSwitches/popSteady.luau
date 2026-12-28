--!strict
-- popSteady (issue 4757): every reward pop-up comes in with one smooth move and one look: its rows keep their room, its
-- words are final from the first frame, the picture is bigger. Rules shared/PopSteadyRules; read by UI/RewardPop,
-- Effects/RewardBurst (through it), Effects/CrateReveal (through it) and UI/ToastCard.
return { default = "off" }
