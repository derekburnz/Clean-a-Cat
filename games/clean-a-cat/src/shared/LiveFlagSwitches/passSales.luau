--!strict
-- passSales (issue 3377; Derek 2026-12-16: "since cat pass is its own tab can make the pass much better and show what
-- it gives with images etc here to sell it well"): the Shop's CatPass tab is a sales page with the pass ticket, the
-- price, and the free and paid rewards as pictures, in place of one small card. Read by UI/PassSales through
-- ShopWindow and ShopLook. Looks only; the buy is the existing CatPass buy.
return { default = "off" }
