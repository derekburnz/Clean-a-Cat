--!strict
-- passBanner (issue 3376; Derek 2026-12-16: "make the paid cat pass unlock a little better of a button and cool ui not
-- just a plain yellow button on its own row below" and "use this image for the cat pass not this old paw"): the
-- CatPass window's paid unlock is a banner (ticket picture, "Unlock the Paid track", the price plain) in place of the
-- plain gold button, and the CatPass ticket picture (ShopCatPass) replaces the old pink paw in the window's badge and
-- the top bar button. Read by UI/PassBanner, UI/CatPassWindow and HUD/Icons. Looks only.
return { default = "off" }
