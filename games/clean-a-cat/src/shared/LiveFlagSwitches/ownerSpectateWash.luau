--!strict
-- ownerSpectateWash: while the game's owner spectates a player who washes a cat, the owner's screen goes into that wash
-- too: the same close view, the step list, the bar, the tool and a hand where the player points and presses (issue
-- 4754, OwnerModeService, Spa/WashShare, Spa/WashWatch, WashWatchRules). The owner's account only; a device sends its
-- wash only while the owner watches that very player.
return { default = "off" }
