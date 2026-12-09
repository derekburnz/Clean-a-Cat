--!strict
-- payBalance: (issue 2620, Derek 2026-12-09) special visitors' cats pay about 5x a Common instead of about 10x
-- (CatRules.BALANCED_PAY: Special 55 coins and 11 tip, was 120 and 20; Rare 24, Epic 35, Legendary 50, were 25, 40,
-- 80) and customers come in a wider rarity mix (CatRules.MIX_TIERS: 36, 30, 20, 9, 5 at a new spa, was rareMore's
-- 48.5, 28, 15, 5.5, 3); the chance board, Cat Index and queue read the same tier number, so the shown odds are the
-- rolled ones. Read by CatRules (pay, tierFor), SpaService and BadgeService. Off by default
return { default = "off" }
