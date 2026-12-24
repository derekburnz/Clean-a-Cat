--!strict
-- boostBack: (issue 4181, Derek 2026-12-23; needs coinBoostButton) the HUD quick menu's coin boost button (the x2
-- coins with the price under it, and its phone tile) shows right after joining for a player who comes back with the
-- tutorial already done, instead of 3 minutes into every session. A new player's tutorial and first 3 minutes are
-- unchanged. Read by CoinBoostController (CoinBoostViewRules.wait). Client only: no remote, save or price change.
-- Needs nothing else; may go live with its build.
return { default = "off" }
