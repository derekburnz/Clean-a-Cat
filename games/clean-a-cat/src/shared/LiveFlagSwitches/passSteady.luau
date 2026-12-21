--!strict
-- passSteady (issue 3762; Derek 2026-12-21: the CatPass "shakes a little and stuff loading in" opened from the Shop):
-- the CatPass window is drawn once on open, not again on every frame of its pop-in, and its how-it-works row, winter
-- scene pictures and page button are built again only when what they show changes; every picture it draws is
-- fetched before the first open. Read by UI/CatPassWindow, UI/CatPassInfo and UI/CatPassXmas (CatPassKeepRules.STEADY_FLAG).
return { default = "off" }
