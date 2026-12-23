--!strict
-- photoOneArrow: (issue 4129; Derek, 2026-12-23: "no need 2 arrows for the camera tutorial step") on the wash's photo
-- step the show-how finger stays off the camera while the camera's own arrow is up, so one arrow points at it, not one
-- above and one below. Read by UI/HUD/ShowHow (rule in EveryTipRules.photoOne, the arrow's state from Spa/PhotoTap).
-- Client only, cosmetic.
return { default = "off" }
