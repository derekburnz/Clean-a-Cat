--!strict
-- equipBestBatch: (issue 3384, Derek 2026-12-16: "the equip best button in pets menu is a little laggy and delayed if it
-- does multiple") Equip Best sends all its moves in one RequestEquipBest (PetService, PetsWindowController) and the
-- server answers with one pets list, in place of one RequestPlacePet per move spaced by the place limit. Needs equipBest.
return { default = "off" }
