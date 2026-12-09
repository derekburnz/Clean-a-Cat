--!strict
-- tubInBuild (issue 2349; Derek 2026-12-08, from the phone HUD notes: the Tub goes into the Build menu): with
-- helperTabs and buildTabs, Your tub is a tab of the Build window after Build (BuildTabRules.TUB) holding the Tub look
-- line's rows as the tub cards, the look line and the one button (UI/HelperTubTab, the same HelperTabRules view and
-- the same RequestBuild path through BuildWindowController), and the Helpers window loses its two tabs. No new
-- remote, no save change. Read by HelperTabRules.inHelpers and inBuild, BuildTabRules, UI/BuildWindow and
-- UI/HelpersWindow. Client only. Its go-live line is docs/growth/go-live/tubInBuild.md.
return { default = "off" }
