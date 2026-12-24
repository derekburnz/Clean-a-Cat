--!strict
-- marketFree: issue 4172: a player's first Market item is free and always the same (the Wash Kit), given once per
-- player by the server, and the goal Visit the Market reads Get a free Market item and is done by taking it. Needs
-- townStall, stallStock and spaSupplies (TownStallRules.freeOn); the goal part needs goalVariety.
return { default = "off" }
