--!strict
-- fuseAll (issue 3519, Derek 2026-12-17: "make the fusing in the pet menu better", "maybe add a fuse all"): the Pets
-- window's pets that can fuse sit first with a gold rim and a gold Fuse pill, and a Fuse all button at the top of
-- "Your pets" opens a confirm in the window that shows every fuse in pictures (UI/PetsWindow, UI/FuseAllPanel). The
-- server works the plan out again and makes the fuses (PetService RequestFuseAll, FuseAllRules).
return { default = "off" }
