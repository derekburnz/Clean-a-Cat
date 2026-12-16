--!strict
-- starterTile (issue 3207, Derek's phone test of 2026-12-15: "can already tell in phone test the starter pack is too
-- in the middle of screen"): on a short screen (a phone held sideways) with the quick menu (hudQuick), the Starter
-- Pack offer is a small picture button at the end of the quick menu on the left, and the floating ad that hudCompact
-- put in the top row, left of the coins, hides. A tap opens the Starter Pack window, never a purchase prompt. Taller
-- screens keep the ad at the right edge. Read by HUD/StarterAd and HUD/SideButtons through StarterViewRules.tiled.
-- Needs nothing: no save, no remote, no price change.
return { default = "off" }
