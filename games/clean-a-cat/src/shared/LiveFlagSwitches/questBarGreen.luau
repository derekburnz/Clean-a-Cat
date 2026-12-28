--!strict
-- questBarGreen: on the Main Quest card's bar a finished quest's part is green and the part of the quest being done now
-- is yellow (issue 5044; Derek 2026-12-28: "on main quest bar use green to show finished and yellow for in progress").
-- Off: finished is yellow and the one being done is white. Drawn by UI/HUD/GoalCard. Only looks: no remote, no save.
-- Does nothing without questBar. First session change.
return { default = "off" }
