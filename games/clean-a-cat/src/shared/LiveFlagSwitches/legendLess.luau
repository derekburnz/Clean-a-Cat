--!strict
-- legendLess: (issue 3400, Derek 2026-12-16) a Legendary visitor comes about 30 percent less often: 3.5, 4 and 5 in 100
-- at the three star tiers (CatRules.LESS_TIERS), was 5, 6 and 7 with payBalance; the share goes to Rare. Works only with
-- payBalance on. The chance board, Cat Index, queue and Catnip Bubble Bomb read the same tier number, so the shown odds
-- are the rolled ones. Read by CatRules (tierFor), SpaService and BadgeService. Off by default
return { default = "off" }
