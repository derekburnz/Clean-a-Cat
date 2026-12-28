--!strict
-- washTubsHide: helper tubs, and the cats and helpers at them, never show in the wash minigame, on any plot (issue
-- 4687). The wash room is cleared in its own axes, so its corners are clear on the turned plots of the town ring too,
-- and helper stands are hidden by what they are. Read by WashScreenController and WashScreenRules (turned). Needs
-- washScreen and washStage on. Off: the wash screen as before.
return { default = "off" }
