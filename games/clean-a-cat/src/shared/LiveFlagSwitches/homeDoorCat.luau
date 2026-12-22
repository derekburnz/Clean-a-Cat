--!strict
-- homeDoorCat: (issue 3885; Derek 2026-12-22: "teleport back to spa button missing from bottom middle when far away from
-- spa") the Spa button in town and the map's trips (TownMapRules.carried, TownMapController, TownMapService) work while
-- the next customer's cat waits at the counter; only a cat in the player's arms holds them back. Needs townMap. Off,
-- any carry state did, and a cat waits at the counter in nearly every running spa.
return { default = "off" }
