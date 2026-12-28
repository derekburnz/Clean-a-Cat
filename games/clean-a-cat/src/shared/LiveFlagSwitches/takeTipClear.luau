--!strict
-- takeTipClear: the tip "Take him" is hidden while the big arrow with "Take" over Suds is on the screen, since it
-- covered part of that word once the player stood at the box (OpeningTipRules, OpeningController, UI/HUD/TipLine;
-- issue 4802). It does nothing with boxWalkOpen off.
return { default = "off" }
