--!strict
-- petTrim: (issue 3873, Derek 2026-12-22: "tone down uncommon->epic pets to only be like 2-3 buffs max", all five
-- "mainly legendary") with rarityLadder on, a Common pet gives tips only, an Uncommon or Rare tips and one perk, an
-- Epic tips and two (PerkRules.TRIM_PERKS, TRIM_SHARE); a Legendary keeps all five. Read by PerkRules.petExtra, so
-- payments, Equip best and every window agree, and by EquipBestRules (a Snow pet's bells count in a winter event). No
-- save change: off brings the full set back. Off by default
return { default = "off" }
