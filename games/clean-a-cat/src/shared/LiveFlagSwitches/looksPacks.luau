--!strict
-- looksPacks: the looks packs (issue 2361, LooksPackRules): the Shop's Packs tab and the server's prompt for the
-- Stylish Pack and the Royal Pack (looks only, bought once with Robux). Read by LooksPackService, StoreTabRules and
-- ShopController. Off only closes the sale: a pack already bought stays wearable. Go-live line:
-- docs/growth/go-live/looksPacks.md.
return { default = "off" }
