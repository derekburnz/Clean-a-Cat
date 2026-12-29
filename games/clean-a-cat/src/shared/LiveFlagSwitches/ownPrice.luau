--!strict
-- ownPrice: (issue 5146) every Robux price on screen is the one this player will really pay (their country's price,
-- Roblox Plus money off), read by their own client. The server still decides every purchase. Read by
-- Controllers/OwnPriceController.
return { default = "off" }
