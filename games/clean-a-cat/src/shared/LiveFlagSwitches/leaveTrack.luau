--!strict
-- leaveTrack: where and when players leave (issue 2634, shared/LeaveRules.luau,
-- server/Services/LeaveTrackService.luau, client FunnelController). The funnel wash_v3 (every wash step, one run per
-- customer cat; wash_v2 stops while it is on) and the custom event session_end as each player leaves (what they were
-- doing, the wash step or window, the session's minutes). Analytics only: players see nothing.
return { default = "off" }
