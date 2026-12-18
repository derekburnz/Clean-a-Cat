--!strict
-- takeNear: (issue 3491; Derek 2026-12-17: "The take button is randomly floating in middle of screen just make it
-- slightly below the cat on conuter the smooth moving between is clean but it then sticks on screen from far away even
-- if you walk away which it shouldnt should only show when close enough") the screen's Take button (takeButton) shows
-- only close to the counter cat it takes (TakeButtonRules.NEAR, kept until LEAVE), only while that cat is seen well
-- inside the screen, and stands just under it; it never waits at the fixed middle spot. The glide between cats stays.
-- Read by Controllers/CarryController (syncTakeButton) and UI/HUD/TakeButton. Needs takeButton. Client only, first
-- session. Off: takeButton as before.
return { default = "off" }
