--!strict
-- levelEvery: (issue 3706, live bug hunt 2026-12-20) "Level" everywhere for a spa tier up: the running build's pill
-- on the HUD reads "Spa Level 2" (BuildTrackRules, UI/HUD/BuildTracker), and the Build window's spa bar counts the
-- tier up's own pieces ("3/3 built") once they stand, not "1/1" (TierBarRules.progress, UI/BuildWindow); client
-- only; off by default
return { default = "off" }
