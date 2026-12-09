--!strict
-- goArrow: (issue 2640, Derek 2026-12-09: "clicking things like go on the give jo a pet shows and arrow towards the
-- helper tub when it should do things like open the pet menu and highlight/point at where to equip pet for her") a
-- goal's Go opens its window even when the HUD button is in the tray, on the thing it is about (the Build row lit,
-- Jo's pet slot picked), and the yellow arrow points at the one button to tap; with the window closed it points at
-- the HUD button that opens it; it clears when the goal is done (GuideController, GuideViewRules.target,
-- UI/GuideArrow). Needs guideGo. Client only.
return { default = "off" }
