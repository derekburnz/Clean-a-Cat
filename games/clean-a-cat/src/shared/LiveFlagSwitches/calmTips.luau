--!strict
-- calmTips: (issue 5341; Derek, 2026-12-30: "Stop showing these yellow highlights everywhere during all the
-- minigames" and "Only show the tips on how to play the minigame if they don't make progress after 5 seconds") no
-- yellow dot, glow, outline, ring or arrow in any wash step, and the show-how finger comes only after 5 seconds with
-- no progress (Shared.CalmTipsRules). Client only, nothing sent or saved
return { default = "off" }
