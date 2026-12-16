--!nocheck
-- StarterTile (issue 3207, switch starterTile): on a phone the Starter Pack offer is the last button of the quick
-- menu on the left, and no floating ad stands near the top middle beside the coins and the goal card. On a tablet,
-- desktop and console the same scenes show the ad at the right edge under the goal card, as before. Look at the
-- pictures: nothing of the offer in the middle third of a phone; StarterTileSeven has both claim buttons too, four
-- across in two lines above the thumbstick.
local h = ...

local function offer()
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterFloat",
			"starterStay",
			"starterSolid",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"starterTile",
		}
	do
		h.flag(name, true)
	end
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
end

local function side()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
end

return {
	scenes = {
		{
			"StarterTile",
			function()
				offer()
			end,
		},
		{
			"StarterTileSeven",
			function()
				offer()
				side().setOffered("PlayGifts", true)
				side().setOffered("CoinBoost", true)
			end,
		},
	},
	close = function()
		side().setOffered("PlayGifts", false)
		side().setOffered("CoinBoost", false)
	end,
}
