--!strict
-- quadCoins (needs passes; issue 2368, docs/design/clean-a-cat/features/coin-ladder.md): 4x Coins, the coin ladder's
-- third rung at 79 Robux (39 on the launch sale). Its card shows only once 3x Coins is owned, in 3x's place, and the
-- server prompts it only then (Passes.offered, PassService). It pays 4 times in place of 3x, never on top. Off: no
-- player is offered 4x; one who owns it is still paid. No card until the pass is made on that experience (its id in
-- Passes.IDS_BY_GAME) and its picture is uploaded (Icons ShopCoins4x).
return { default = "off" }
