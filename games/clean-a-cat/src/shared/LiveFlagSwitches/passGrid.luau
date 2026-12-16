--!strict
-- passGrid (issue 3387): the Shop's Passes tab splits its cards into even full rows (no lone card, a short row's cards
-- widen to fill it) and an owned Every Pass joins the owned cards at the end. Read by StoreTabRules.tidyRows and
-- UI/ShopWindow.drawStore. Go-live line: docs/growth/go-live/passGrid.md.
return { default = "off" }
