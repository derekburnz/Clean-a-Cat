--!strict
-- oneLookCrate: the Cosmetic Crate and the Decor Crate are one (issue 5171): the Cosmetic Crate holds the five decor
-- pieces beside its looks, each in a rarity, with the same rarity chances; the Market sells it in the Decor Crate's
-- place for the same coins. No new Decor Crate comes; one already held keeps its card and its own chances until
-- opened. Needs cosmeticCrates, decorCrates, decorAny and stallTrim on. No new save field or remote. Read by
-- CosmeticCrateRules.one.
return { default = "off" }
