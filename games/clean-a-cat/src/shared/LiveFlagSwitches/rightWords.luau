--!strict
-- rightWords: (issue 3890, Studio bug run 2026-12-22) the Build window's spa bar says "Spa Level 1 → 2", not the level
-- still locked below it (TierClearRules.step, UI/BuildWindow), and a free Snow Globe roll goes on its first tap; a
-- roll that costs bells still asks (UI/GachaWindow). Client only; off by default.
return { default = "off" }
