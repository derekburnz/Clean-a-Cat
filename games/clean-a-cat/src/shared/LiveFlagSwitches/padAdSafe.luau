--!strict
-- padAdSafe: (issue 3293, from the controller run through 3259) on a gamepad A on the HUD's side ad (the Starter Pack
-- or the coin offer) opens the window that explains it (the Shop on the coin pass, the Starter Pack window) instead of
-- sending Roblox's purchase request at once, and the ad is marked as a Robux buy so no window picks it first. Mouse
-- and touch keep the one tap buy. Read by UI/HUD/StarterAd. Client only. Its go-live line is
-- docs/growth/go-live/padAdSafe.md.
return { default = "off" }
