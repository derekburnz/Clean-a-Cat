--!strict
-- readyArrow: while a build is ready to finish, the yellow arrow points at the Build button on the HUD, and with the
-- Build window open at that row's Finish button (issue 3356, Derek 2026-12-16). Needs rowFinish. Never takes the
-- tutorial's or a goal's arrow; opens and presses nothing. Read by Controllers/GuideController (BuildArrowRules).
return { default = "off" }
