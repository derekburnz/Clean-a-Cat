--!strict
-- freePetStand: (issue 3600, Derek 2026-12-19: "the station/pet for it kind of sucks ... re-work that area/menu")
-- the town's free pet stand (Spot_Gift) stands as Model-Agent's CleanACat_Prop_FreePetStand (TownPropRules swap): a
-- big open gift crate on a mint dais under a candy canopy with a turning star, in place of the group stand with its
-- fixed cat. The gift crate's pets take turns popping out of the crate, the lid bumping as each pops (FreePetShowRules,
-- FreePetShowController): only on this device and only within 160 studs; Reduced Motion: one pet stands still. Needs
-- groupStand and giftStand (the stand) and giftCrate (the gift is a crate); client only besides the server placing
-- the stand's model; off by default
return { default = "off" }
