--!strict
-- gapTidy (issue 3895, Studio bug run 2026-12-22, findings 21 and 31): on tablet and PC the Supplies rows, the Profile
-- tiles and the Spa decor looks grow into their window's room and sit together at the top, with no wide blank bands; a
-- Spa decor look that can be bought shows its picture in full, with no padlock. Client only: UI/SupplyWindow,
-- UI/ProfileCard, UI/CosmeticsWindow, shared/GapTidyRules. Needs roomFill for the room.
return { default = "off" }
