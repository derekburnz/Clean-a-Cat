--!strict
-- decorOwned (issue 3835; Derek 2026-12-21: "i think using a decor system closer to catchacatcafe is good don't show
-- locked decor items players dont have and only show ones you have"): the Spa decor window lists only the decor the
-- player has. A group tab with none owned is hidden, the All and Mine chips go, the coin wallpapers not bought yet sit
-- in a last Shop tab with their price, and with no decor at all the window shows the CatPass and Decor Crate pictures.
-- Client only, needs spaDecorTab: UI/CosmeticsWindow, CosmeticsViewRules (tilesOf, tabsIn, emptyPictures).
return { default = "off" }
