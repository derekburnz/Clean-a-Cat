--!strict
-- boostBuyNow: (issue 4135, Derek 2026-12-23; needs coinBoostButton) a tap on the HUD quick menu's coin boost button
-- (the x2 coins with the price under it, and its phone tile) asks the server for Roblox's own purchase prompt for
-- that pass at once (RequestPass, as the Shop's Buy sends) instead of opening the Shop with the pass's info card.
-- Roblox's prompt shows the price and asks to confirm. Read by CoinBoostController (shared/CoinBoostViewRules).
-- Client only: no new remote, save field or price changes. Needs nothing else; may go live with its build.
return { default = "off" }
