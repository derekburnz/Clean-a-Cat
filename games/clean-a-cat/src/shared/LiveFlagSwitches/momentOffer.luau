--!strict
-- momentOffer: the next coin pass (2x Coins, then 3x, then 4x) offered where a player sees what it pays (issue 5142,
-- shared/MomentOfferRules.luau, client/UI/MomentOffer.luau, client/Controllers/MomentOfferController.luau): one small
-- row on a wash recap with the coins the pass would have added to that wash, and in Build and Supplies in the card of
-- an item the player is short of coins for. A tap opens Roblox's own prompt; nothing opens by itself. Needs passes,
-- and shopFunnelV2 for the place in purchase_step.
return { default = "off" }
