--!strict
-- adHold: waits out Roblox's pre-roll video ad (issue 3470): the opening, the join stamp, the playtime gift and board
-- clocks, play time and the session and funnel timers start only once Player.Presence is Connected (shared/AdHold).
-- Off: everything starts at join or save load as before.
return { default = "off" }
