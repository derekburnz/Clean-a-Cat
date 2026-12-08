--!strict
-- helperTabs: (issue 2218, Design-Agent's spec features/helper-tabs.md) the Helpers window gets two tabs, Helpers and
-- Your tub; Your tub shows the five tub looks (tin, Wood, Porcelain, Marble, Gold) as cards with their bonus and
-- state, the current look and what it pays, and one button for the next step that reads the Build window's Tub look
-- row (same prices, RequestBuild through BuildWindowController, same save; no Robux, no Finish now); opens on Helpers
-- every time, the tabs sit in the band on a short screen; shows only with the Tub look line in the game
-- (HelperTabRules, UI/HelpersWindow, UI/HelperTubTab); needs helpersWindow, workers, tubLook, buildCatalogue and
-- buildLines; client only; first session; off by default
return { default = "off" }
