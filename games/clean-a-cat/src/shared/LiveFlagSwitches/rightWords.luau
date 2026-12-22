--!strict
-- rightWords: (issue 3890, Studio bug run 2026-12-22) the Build window's spa bar says "Spa Level 1 → 2", not the level
-- still locked below it (TierClearRules.step, UI/BuildWindow). Client only; off by default.
return { default = "off" }
