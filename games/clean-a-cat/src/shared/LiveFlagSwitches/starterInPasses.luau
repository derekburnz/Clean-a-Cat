--!strict
-- starterInPasses (issue 4138, Derek 2026-12-23: "add starter pack into passes top row until its no longer available",
-- and "aswell as featured (how it is now)"): the Shop's Passes tab starts with the Spa Starter Pack's card for as long
-- as the pack is offered to this player, beside the Every Pass card in one row; bought or ended, it is gone. Featured
-- keeps its own card. Read by UI/ShopWindow into StoreTabRules.entries. Needs nothing: no save, no remote, no price.
return { default = "off" }
