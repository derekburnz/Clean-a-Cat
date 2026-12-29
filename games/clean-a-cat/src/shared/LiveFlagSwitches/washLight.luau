--!strict
-- washLight: (issue 5253) the wash screen looks only at the figures it has not hidden yet, not at every hidden part of
-- the town on every frame (28 ms in 0.45 s on a fast PC, issue 5192). Read by Controllers/WashScreenController; needs
-- washStage and washSeal, whose guards and look every 0.1 s keep the hidden parts hidden. Client only, nothing looks
-- different. Gate scene WashLight (tools/cloudcheck/uigate-scenes/WashTubsHide.luau).
return { default = "off" }
