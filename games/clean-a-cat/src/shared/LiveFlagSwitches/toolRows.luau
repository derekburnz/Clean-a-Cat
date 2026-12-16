--!strict
-- toolRows: Tool upgrades as fixed rows (issue 3362, Derek 2026-12-16). Each hand tool is one row in the Upgrades list
-- that keeps its place; buying a level swaps its picture and price to the next level, and the top level shows a grey
-- Maxed button. The levels cost more (ToolRules.ROW_PRICES, one table for the server and the screens). Needs
-- toolLevels and toolsBoard (BuildViewRules.upgrades, ToolRules, ToolService, UI/BuildWindow)
return { default = "off" }
