--!nocheck
-- HudPolish (issue 2310, switch hudPolish): the quick menu HUD from Derek's phone test. Quests, Daily and the gear as
-- bare pictures in the top bar row with their dots inside the box; the invite chip as the friends picture and "+10%"
-- left of the coin pill, so the Getting Started card under the coins never meets it; a "!" on Claim inside its
-- picture. Before the switch the invite chip sat under the coins, where the Getting Started card starts on a short
-- screen. HudPolishFriends: two friends here ("+20%") and a long coin number.
local h = ...

local function quick(friends)
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("hudPolish", true)
	h.flag("playGifts", true)
	h.flag("spaSupplies", true)
	h.flag("inviteChip", true)
	h.flag("questTracker", true)
	h.flag("guideQuest", true)
	h.flag("guideGo", true)
	h.flag("goalPics", true)
	h.flag("checkinCard", true)
	h.flag("gettingStarted", true)
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	side.setOffered("PlayGifts", true)
	side.setAlert("PlayGifts", true)
	side.setNote("Checkin", "Day 3")
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("CheckinReady", 3)
	me:SetAttribute("CheckinDays", 2)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.setFriends(friends)
	h.UI.setInvite(true)
end

return {
	scenes = {
		{
			"HudPolish",
			function()
				quick(0)
			end,
		},
		{
			"HudPolishFriends",
			function()
				quick(2)
				h.UI.setCoins(999999999)
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
		h.UI.setInvite(false)
		h.UI.setFriends(nil)
		local me = game:GetService("Players").LocalPlayer
		me:SetAttribute("CheckinReady", nil)
		me:SetAttribute("CheckinDays", nil)
	end,
}
