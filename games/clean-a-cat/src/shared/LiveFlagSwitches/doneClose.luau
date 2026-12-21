--!strict
-- doneClose: a goal done by one tap in a window (Upgrade the Brush, a build, a hire) closes that window at once, so
-- the goal card shows it done and the next goal (issue 3807). DoneCloseRules.closes, read by client GuideController.
-- First session change: live on Derek's word.
return { default = "off" }
