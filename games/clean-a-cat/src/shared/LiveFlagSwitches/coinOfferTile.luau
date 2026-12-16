--!strict
-- coinOfferTile (issue 3241, from the all menus pass, issue 3223): on a short screen (a phone held sideways) the
-- launch coin offer (coinOffer) no longer shows its card in the top row near the top middle. The quick menu's coin
-- boost button on the left (needs hudQuick and coinBoostButton) shows the offer instead: the pass's picture with its
-- price, and a tap opens the Shop on that pass, never a purchase prompt. Tablets, desktop and console keep the card
-- at the right edge. Read by HUD/StarterAd and HUD/CoinTile through CoinOfferRules.tiled. Client look only: no save,
-- no remote, no price change.
return { default = "off" }
