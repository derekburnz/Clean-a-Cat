--!strict
-- claimCoins: (issue 3770; Derek 2026-12-21: "have a satisfying 'claim" click instead with sound/vfx of money going
-- into balance after claim is clciekd") the coin pill holds a wash's coins back while its recap card is open; Claim!
-- clicks with the reward chime, a gold flash at the card's total and gold coins arcing into the pill, which then bumps
-- and counts up with coinPop. First session change (the first recap). Client only: ClaimCoinsRules,
-- Effects/ClaimCoins, Effects/CoinBump (hold), UI/Recap (onClosing), HUD (coinSpot), RecapController. Needs
-- recapClaim and coinBump. Off: nothing changes.
return { default = "off" }
