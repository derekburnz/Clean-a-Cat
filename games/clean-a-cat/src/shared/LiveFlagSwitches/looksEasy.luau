--!strict
-- looksEasy (issue 3602): the Looks window is easier to read and get around, after Catch a Cat Cafe's decor menu. Every
-- tile has a pill that says what a tap does ("Wear", "Use", "Take off", "Remove") or where a locked look comes from
-- (the CatPass paw, a price); a line under the tabs shows the look in use and how many of the tab are owned; All and
-- Mine chips narrow the grid to the looks the player has. Needs looksClear. Read by UI/CosmeticsWindow (rules in
-- shared/CosmeticsViewRules). Client only; off by default.
return { default = "off" }
