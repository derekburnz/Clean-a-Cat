--!strict
-- featuredFull: (issue 2680) the Shop's Featured tab never goes empty. It starts with the same picks; a bought pass
-- leaves and the next pass not owned takes its place; once nothing is left to offer, owned passes fill the free
-- places with a tick and "Owned" on their button (never a buy). Read by StoreTabRules (featuredLook, featured) through
-- UI/ShopWindow. Client only; no remote, save field or price changes.
return { default = "off" }
