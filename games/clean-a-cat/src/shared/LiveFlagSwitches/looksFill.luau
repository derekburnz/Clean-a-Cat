--!strict
-- looksFill (issue 3516): the Looks window's grid of looks grows down to the window's bottom on every tab (Pet
-- outfits, Accessories, Spa decor), so more whole rows show before scrolling and no blank room sits under a cut row.
-- Read by UI/CosmeticsWindow and UI/MoreBelow. Client only; off by default.
return { default = "off" }
