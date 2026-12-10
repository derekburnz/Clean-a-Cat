--!strict
-- menuEdgeFit (issues 2765 and 2766, from QA issue 2714): windows fit the shortest phone (705 x 338) and the iPad mini.
-- A window's tabs, whose 44 px taps stand out above its card, stay clear of Roblox's menu buttons (UI/Window); the
-- Free Gifts board with every step ready fits above the bottom (UI/GiftCard); and the Shop's Passes page with the
-- Every Pass card keeps its list inside the window (UI/ShopWindow). Client only, layout only. Off by default.
return { default = "off" }
