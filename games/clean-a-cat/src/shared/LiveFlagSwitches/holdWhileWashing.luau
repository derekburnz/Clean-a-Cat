--!strict
-- holdWhileWashing: a slow player who keeps touching the wash keeps their waiting cats (issue 3144, Sync's timing run
-- 2026-12-15: a child-speed scrub let all 3 waiting cats leave). The washPause hold's cap per cat goes from
-- HeartRules.HOLD_MAX (120 s) to HOLD_MAX_LONG (240 s) while wash input keeps coming; an idle tub still lets the line
-- move after HOLD_IDLE (20 s). Read by server/Services/SpaService (tickHearts) through HeartRules.holds. Needs washPause.
-- Server only, no save change.
return { default = "off" }
