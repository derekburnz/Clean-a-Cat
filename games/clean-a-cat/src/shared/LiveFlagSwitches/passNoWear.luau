--!strict
-- passNoWear: no On, Wear or Use button in the CatPass (issue 5342; Derek 2026-12-30: "Don't show the on and where
-- buttons in Battle Pass, it just adds bloat."). A claimed outfit or spa look is a plain claimed tile with its tick
-- and name, and the bow button with its outfits page is gone. Looks and Spa decor put everything on and off, so the
-- buttons stay while cosmeticsMenu is off (CatPassViewRules.wearsHere, read by UI/CatPassWindow). Client only.
return { default = "off" }
