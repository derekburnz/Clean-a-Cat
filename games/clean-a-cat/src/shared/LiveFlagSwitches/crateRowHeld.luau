--!strict
-- crateRowHeld (issue 2712, Derek 2026-12-09: "no need to show no crates yet. It just adds bloat"): the Pets
-- window's crates row shows only while a crate is held; with none it is gone and the pets list takes its room, even
-- with crateBuyRow on. Read by UI/PetsWindow. Client only.
return { default = "off" }
