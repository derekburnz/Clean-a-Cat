--!strict
-- fuseSlots: (issue 3919, Derek 2026-12-22: "sometimes when fusing it bugs out slots") Fuse on a pet tile uses spare
-- twins first and keeps the slotted pet, and a slot whose pet a Fuse or Fuse all used up gets the best pet left in the
-- pen (FuseSlotRules, read by PetService and UI/PetsWindow). Off: a used up pet leaves its slot empty.
return { default = "off" }
