--!strict
-- dryerLevels: (issue 4729, Derek 2026-12-27: "add upgrades to make blow dryer faster") the Tools tab sells the Blow
-- Dryer at level 2 (Pro Dryer) and level 3 (Super Dryer) for coins. A held press dries the cat in 2.5 s, then 1.6 s,
-- in place of 3.5 s, and the dryer in the wash is that level's model. Rules in Shared/ToolRules (kind Dryer,
-- dryTimes), read by ToolService, BuildWindowController, ScrubController and Spa/HandDryer. Needs toolLevels,
-- toolsBoard and dryHold. Bought levels are in save.tools; off hides the row and puts the plain dryer back, and the
-- levels owned are kept
return { default = "off" }
