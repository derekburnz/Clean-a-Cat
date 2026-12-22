--!strict
-- joinFast (issue 3997; Derek 2026-12-22: "gotta make the loading screen faster somehow it takes forever", "ui menus
-- take like 20 seconds to start popping up on load"): a returning player's join is quick. hudStaged's one at a time
-- arrival of the HUD buttons runs only in the session where the first cat is washed, never for a save that loads
-- already washed (HUD/SideButtons, shared/HudStagedRules.byPlay). The loading screen leaves about a second after the
-- save and the game are in, once the HUD's own pictures are too, and no longer follows Roblox's whole download queue
-- for 6 s (UI/LoadingScreen, shared/LoadingScreenRules.fastPercent); its tip picture's stand-in goes when the picture
-- lands.
-- One output line gives the join's step times (UI/JoinTimes, shared/JoinTimeRules). Client only, nothing saved.
return { default = "off" }
