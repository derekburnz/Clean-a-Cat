--!strict
-- goTub: (issue 3318, Derek 2026-12-16: "if you click go on wash a cat but pick up a different one it doesn't stop
-- showing the arrow for a bit make it instantly disapear and after picking up any cat it just points at tub until game
-- started") after Go on a wash goal, the moment any cat is in the player's arms the arrow leaves the counter and
-- points at the player's tub; it goes when the cat is in the tub (the wash starts) or back on the counter. Go pressed
-- with a cat in the arms points at the tub. GuideController, GoTubRules. Needs guideGo and customerCarry. Client only.
return { default = "off" }
