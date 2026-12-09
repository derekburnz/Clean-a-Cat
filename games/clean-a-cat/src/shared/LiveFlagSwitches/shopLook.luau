--!strict
-- shopLook: (with storeTabs; issue 2335, Derek 2026-12-08: "make our store closer to the Catch a Cat Cafe design")
-- the Shop drawn the Cat Cafe way: every tab down the left with no scrolling (picture and word on a wide screen, two
-- columns of pictures on a phone), Featured as one big card across the top and three under it in the deep dive's
-- order (Starter Pack, next coin step, CatPass, best passes), gold cards and gold price buttons with a gold tag of
-- real numbers, and gentle motion (pictures sway, one shine across the big card, its price button breathes, sale
-- tags pulse), all still with Reduce Motion or low graphics (StoreTabRules.featuredLook and rail, UI/ShopLook,
-- UI/ShopMotion, UI/ShopWindow); client only; off by default
return { default = "off" }
