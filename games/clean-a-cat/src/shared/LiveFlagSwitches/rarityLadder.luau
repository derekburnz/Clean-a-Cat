--!strict
-- rarityLadder: (issue 3761, Derek 2026-12-21) each pet rarity beats the one below and Legendaries are by far the best.
-- Every pet, Garden and Royal too, gives the tips of its rarity (CrateRules.LADDER_BOOST: 10, 15, 20, 30 and 60%) and
-- all four extra perks at least its rarity's floor (PerkRules.LADDER_FLOOR: 10, 12, 20, 30% from Uncommon up); a
-- Legendary's own perk doubles, at least 45%. Caps make room (PerkRules.LADDER_CAPS, CrateRules.LADDER_PET_CAP).
-- Read by CrateRules (boostFor, boost, petCap), PerkRules (petExtra, cap) and CrateViewRules (powerLines, alsoShort),
-- so payments, Equip best and every window agree. No save change: off brings the old numbers back. Off by default
return { default = "off" }
