--!strict
-- noOldCrateArrow: (issue 2492) no floor arrow leads to the held crate's old spot in the spa: with crateMenu on the
-- crate guide card, the Next goal's Go and the stuck pointer open the Pets window; with crateCorner the arrow leads to
-- the side wall (JoinQuiet.crateSpot, goWindow; BubbleController, GuideController, StuckPointerController); client
-- only; first session, so off by default
return { default = "off" }
