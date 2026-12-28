--!strict
-- crateHeldFirst (issue 4698): in the Crates window the crates the player holds stand in the first slots, and every open
-- starts at the first slot. While it is open each card keeps its slot, also one that runs out. Client only: read by
-- CrateShelfController (the order, CrateShelfRules.slots) and UI/CrateShelf (where the row starts). Needs crateShelf;
-- the side arrows are shelfPages.
return { default = "off" }
