--!strict
-- loadWhole (issue 4555; Derek 2026-12-25: "sometimes loading screen finishes without skipping before everything (mostly
-- ui is needed) is actually loaded fix asap"): the loading screen leaves by itself only when the save, everything the
-- server sends at join, the game, every HUD picture and the menu buttons are in (shared/LoadWholeRules), at most
-- LoadWholeRules.MOST_SECONDS after the save. Skip works at once as before. Read by UI/LoadingScreen. Needs
-- loadingScreen; client only, nothing saved.
return { default = "off" }
