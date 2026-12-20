--!strict
-- takeClose: (issue 3568; Derek 2026-12-19, the second time after takeNear: "take button sticks on to screen too far
-- away") the screen's Take button shows only a few steps from the counter cat (TakeButtonRules.CLOSE, kept until
-- CLOSE_LEAVE), measured along the floor, in place of takeNear's 12 and 15 studs, which were most of the spa.
-- Read by Controllers/CarryController (syncTakeButton). Needs takeNear. Client only, first session. Off: takeNear as
-- before.
return { default = "off" }
