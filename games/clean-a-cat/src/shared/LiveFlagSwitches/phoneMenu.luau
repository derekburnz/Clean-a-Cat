--!strict
-- phoneMenu (issue 3834, Derek 2026-12-21: "rework how menu appears on mobile and move 2x money (and change image) and
-- how starter pack shows"): on a phone the left quick menu's lines share one gap so its buttons stand in lined-up
-- columns, and the 2x money button and the Starter Pack leave it for two offer tiles on the right under the goal card
-- (HUD/OfferStack); the 2x money button draws the coin with a big "x2" (HUD/Icons Boost2x). Read by HUD/SideButtons,
-- HUD/OfferStack and HUD/CoinTile through shared/PhoneMenuRules. Client only. Never on live without Derek's word.
return { default = "off" }
