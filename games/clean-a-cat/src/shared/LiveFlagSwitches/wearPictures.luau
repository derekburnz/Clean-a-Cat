--!strict
-- wearPictures: the CatPass window's Outfits and themes page shows each item's own picture (issue 3778). Derek on
-- dev, 2026-12-21: "lots of decor images missing". While the Christmas Pass ran, the page's lookup missed the pass
-- outfits and walls and drew the row picture (cat head, hammer). Read in shared/CatPassViewRules.luau (iconOf),
-- which then uses CosmeticsViewRules.icon, the Looks window's rule. Client view only, no remote or save field.
return { default = "off" }
