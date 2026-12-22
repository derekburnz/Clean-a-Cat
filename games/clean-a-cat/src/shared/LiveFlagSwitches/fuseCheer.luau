--!strict
-- fuseCheer (issue 3886, the bug run of 2026-12-22: "Three pets vanish and the new one lands at the bottom of the list,
-- off screen. Nothing was seen"): a fuse in the Pets window shows the new pet in the window itself. Its round picture
-- pops in over the lists with a gold burst, its new star lands on its row of stars and the star up sound plays once;
-- the moment goes by itself in about 1.4 s (a tap ends it at once), then the list stands at the new pet's tile, which
-- wears a gold ring for a while. Fuse all shows one moment with its best pets side by side (UI/FuseCheer,
-- Effects/FuseBurst, shared/FuseCheerRules; told by the server's PetFused through Controllers/PetsWindowController).
-- Off: the star up moment plays only on the pet's model out in the spa, behind the window, and not at all for a pet
-- that is with nobody.
return { default = "off" }
