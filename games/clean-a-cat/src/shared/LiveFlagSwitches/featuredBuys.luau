--!strict
-- featuredBuys: (issue 2473) the Shop's Featured tab holds only the passes players buy: the Starter Pack while its
-- clock runs, the next coin step (2x, 3x, 4x Coins), then Second Builder, Extra Worker, 2nd pet slot and Golden
-- Sponge. The CatPass card leaves Featured (it keeps its own tab) and the Thank You card moves to the end of the
-- Passes tab. Read by StoreTabRules (featuredLook, entries) through UI/ShopWindow. Client only; no remote, save
-- field or price changes.
return { default = "off" }
