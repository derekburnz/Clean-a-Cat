--!nocheck
-- HomeFar (issue 3767, switch homeFar; Derek 2026-12-21: "add a spa teleport back button on bottom of screen if player
-- is too far from spa"): the Home button as the Spa pill, the house picture and the word, at the bottom middle over
-- the full HUD, as it shows once the player is far out in the town. The far and near check itself is TownMapRules'
-- (spec TownMapRules.spec).
local h = ...

return {
	scenes = {
		{
			"HomeFar",
			function()
				h.flag("townRing", true)
				h.flag("townMap", true)
				h.flag("homeFar", true)
				-- (homeGone, issue 4763) gone in dev's switch state; this scene is the button as it was
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_homeGone", false)
				h.allButtons(true)
				game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
				h.UI.setTownHome(true)
			end,
		},
	},
	close = function()
		h.UI.setTownHome(false)
		h.flag("homeFar", false)
	end,
}
