--!strict
-- slotTrue (issue 4429): the Pets window says what the pets really give. A row beside a helper shows the coins and the
-- one power that works there (faster wash, rare cats, bells), not the perks that count beside the player alone, and no
-- row shows more than the most that counts ("+90% wash" when a player gets at most 40%). Words only: no bonus
-- changes. Read by PerkRules (shown) and CrateViewRules (slotBits, totals).
return { default = "off" }
