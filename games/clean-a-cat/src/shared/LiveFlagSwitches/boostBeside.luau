--!strict
-- boostBeside (issue 4298, Derek 2026-12-24: "honestly move this pass on screen to be next to the money up here"): the
-- coin boost button (x2 coins and its Robux price; HUD/SideButtons "CoinBoost") stands just left of the coin pill at
-- the top right on every screen, out of the left quick menu and, on a phone, out of the offer tiles under the goal
-- card. Read by BoostBesideRules, HUD/SideButtons, HUD/BoostSpot and HUD/BellPill. Needs coinBoostButton and hudQuick.
-- Client only; no price, purchase or save change. Go-live line: docs/growth/go-live/boostBeside.md.
return { default = "off" }
