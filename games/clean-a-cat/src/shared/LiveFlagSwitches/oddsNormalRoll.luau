--!strict
-- oddsNormalRoll: (issue 2999) the snow globe odds page's top line says "Item chances on a normal roll" instead of
-- "Chance of each item on every roll": the sure Legendary every 20 rolls is a roll of its own, so the list is exact
-- for a normal roll only (GachaViewRules.oddsHead, UI/GachaWindow). Client only.
return { default = "off" }
