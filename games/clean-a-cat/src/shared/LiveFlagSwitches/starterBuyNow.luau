--!strict
-- starterBuyNow (issue 4139, Derek 2026-12-23: "no need for a 2nd popup after clicking the 99 robux that should prompt
-- to buy instead of showing the 2nd screen, the 2nd screen should only be if they click info"): the price button on
-- the Shop's Starter Pack card asks for Roblox's buy prompt at once (the request the window's Get pack sends; the
-- server checks as before), and an "i" on the card opens the Spa Starter Pack window. Read by UI/ShopWindow,
-- UI/ShopLook and ShopController. Needs nothing: no save, no new remote, no price.
return { default = "off" }
