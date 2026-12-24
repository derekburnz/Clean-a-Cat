--!strict
-- marketKeep (issue 4288): the Market window keeps its cards between opens and redraws. An open with nothing new
-- builds nothing (it built about 550 pieces every time), and new coins, a first tap on a price, a buy or new stock
-- draws again only the cards it changed. No look change. Client only, read by UI/StallCard; needs stallStock on.
return { default = "off" }
