--!strict
-- bombQuiet: (issue 4691; Derek 2026-12-25, asked twice: "create an issue to remove this pop up") using up a Catnip
-- Bubble Bomb shows no "A rare cat is on the way" pop-up, in the spa or in town. The bomb, its count and the Rare or
-- better cat it brings stay. Server only: SupplyRules.bombWords, read by SpaService (rollCustomer).
return { default = "off" }
