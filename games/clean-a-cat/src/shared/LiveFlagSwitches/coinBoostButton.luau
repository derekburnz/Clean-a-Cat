--!strict
-- coinBoostButton: (issue 2358; monetization-deep-dive.md section 4, pick 2) a button in the HUD's quick menu (needs
-- hudQuick) with the next coin pass not owned, its picture and price: 2x Coins, then 3x, then 4x, then gone. Shows
-- once the tutorial is done (TutorialDone) and 3 minutes of the session have passed, and not while the coinOffer side
-- card shows the same pass. A tap opens the Shop on that pass's card; never a prompt, never opens by itself. Read by
-- CoinBoostController (shared/CoinBoostViewRules) and HUD/SideButtons. No remote, save field or price changes.
return { default = "off" }
