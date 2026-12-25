--!strict
-- boostPriceBelow (issue 4579, Derek 2026-12-25: "On mobile, the 2x Robux pack has the 5 Robux right over the 2x, so you
-- can't even see it. Make sure it's actually below."): beside the coin pill the coin boost button's price tag stands
-- fully under the coin and its "x2", the picture a little smaller so both end above the goal card, and the tag is part of
-- the button's tap. Read by HUD/SideButtons through CoinBoostViewRules. Needs boostBeside and boostPrice. Client only; no
-- price or purchase change. Go-live line: docs/growth/go-live/boostPriceBelow.md.
return { default = "off" }
