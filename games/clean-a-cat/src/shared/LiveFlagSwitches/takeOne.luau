--!strict
-- takeOne: (issue 3629, Sync-Agent's Studio check 2026-12-20: with three cats on the counter the "Take the cat"
-- finger pointed at the front cat while the Take button sat under the middle one) the take guide aims at the cat
-- the Take button and its key take (takeSteady's pick), not always the front place. Read by Controllers/
-- CarryController (takeSpot, so ShowHow's first-time finger and the pickup pointer). Rules: Shared/TakeOneRules.
-- Needs takeSteady. Client only, first session. Off: the guide aims at the front cat as before.
return { default = "off" }
