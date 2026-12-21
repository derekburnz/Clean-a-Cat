--!strict
-- saveCreep (issue 3718; Derek, 2026-12-21: "loading screen stuck on 90%"): while the loading screen holds for the save
-- (switch saveWait), its percent keeps creeping from 90 toward 98 instead of standing still, and a save slower than
-- LoadingScreenRules.SLOW_SAVE_SECONDS prints one line in the output. The server sets the Visits attribute first thing
-- when the save loads (StarterService). Read by UI/LoadingScreen and Services/StarterService
-- (shared/LoadingScreenRules.CREEP_FLAG). Needs loadingScreen and saveWait on to be seen.
return { default = "off" }
