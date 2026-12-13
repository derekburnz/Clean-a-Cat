--!strict
-- petAccessories (issue 2995, issue 2994's models): pets wear accessories that are not hats beside their outfit, in
-- two more slots, face (glasses, goggles) and back (a pack, wings, a cape), plus chest pieces in the outfit slot.
-- With it on the Winter Bells shop, presents and the snow globe's shard card offer Snow goggles and the Cozy cape,
-- the Looks window has an Accessories tab, the Index lists the accessories and pets show what is worn (PassWearRules,
-- ChristmasRules, EventGachaRules, PetController, Spa/PetOutfit, CosmeticsViewRules). Off: none of that shows. The
-- two accessory packs also need accessoryPacks.
return { default = "off" }
