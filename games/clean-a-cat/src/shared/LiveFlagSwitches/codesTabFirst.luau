--!strict
-- codesTabFirst (issue 3061): walking onto the Codes stand's ring opens the Shop on its Codes tab instead of Featured
-- with a nudge. Read by client/Controllers/WalkUpController.luau (Codes station `open`). Needs `codes` for the tab.
-- Reverses Derek's 2026-12-08 call (issue 2335), so live only on his word.
return { default = "off" }
