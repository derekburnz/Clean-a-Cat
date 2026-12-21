--!strict
-- finishOneTap: (issue 3808, Derek 2026-12-21: "sometimes top finish button (not in line with upgrade) doesn't always
-- work right away") the Build window's top Finish now button spends a saved finish on the first press; before, the
-- first press only turned it into "Tap again" (UI/HUD/BuildTracker); client only; off by default
return { default = "off" }
