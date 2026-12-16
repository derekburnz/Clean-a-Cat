--!strict
-- passInfo: (issue 3388, Derek 2026-12-16) every pass, pack and Every Pass card in the Shop gets an "i" that opens the
-- info card with plain lines and a row of pictures of what you get. Read by PassInfoRules, ShopViewRules.infoOf and
-- UI/ShopWindow (needs shopInfo for the "i"). Off keeps the cards and info cards as they are. Go-live line:
-- docs/growth/go-live/passInfo.md.
return { default = "off" }
