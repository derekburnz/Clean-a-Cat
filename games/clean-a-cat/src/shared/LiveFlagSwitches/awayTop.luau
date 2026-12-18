--!strict
-- awayTop (issue 3490; Derek 2026-12-17: "the "helpers earned #$ when away" don't put it on top of the money just put
-- it top middle of screen when rejoining"): the join's "+N while away" line (switch awayCoins, with the helpers'
-- picture under helperAway) shows as its own small pill at the top middle of the screen, under the step line or
-- tutorial tip when one is up there, instead of taking over the chip by the coin pill; the chip and the goal card keep
-- their places. Read by UI/HUD (init redraw, HUD/AwayTop). Client only; off by default.
return { default = "off" }
