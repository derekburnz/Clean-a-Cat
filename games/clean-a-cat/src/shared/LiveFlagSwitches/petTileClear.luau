--!strict
-- petTileClear: (issue 3873, Derek 2026-12-22: "fuse showing overtop of buffs", "this pet said +0% money which looks
-- bugged") the Pets tile is tall enough for every buff line above the Fuse button, and a Snow pet in a winter event
-- says "+20% bells" where it said "+0% tip money" (tile, slot row, crate chance list). Read by UI/PetsWindow and
-- CrateViewRules. Client only. Off by default
return { default = "off" }
