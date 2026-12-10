--!nocheck
-- TopIconRow (issue 2532, switch topIconRow; issue 2531, switch plusPerks): the top bar's small round icon row with
-- every button that can stand in it (the gear, Quests, Daily with a dot, Looks, Trophies with a "!", and the Plus "+"),
-- as dev has it with hudQuick and hudPolish on; then the Plus perks card for a player without Plus and for a member.
-- Before the switch the top bar held three bare pictures; six circles must still clear the coins and Roblox's buttons.
local h = ...

local function row()
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("hudPolish", true)
	h.flag("topIconRow", true)
	h.flag("plusPerks", true)
	h.flag("checkinCard", true)
	h.flag("cosmeticsMenu", true)
	h.flag("passWear", true)
	h.flag("achievements", true)
	h.flag("questPassAwards", false)
	h.flag("playGifts", true)
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("AchievementsOpen", true)
	me:SetAttribute("QuestsOpen", true)
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	side.setOffered("PlayGifts", true)
	side.setNote("Checkin", "Day 3")
	side.setAlert("Achievements", true)
end

return {
	scenes = {
		{
			"TopIconRow",
			function()
				row()
			end,
		},
		{
			"PlusCard",
			function()
				row()
				h.UI.open("Plus")
			end,
		},
		{
			"PlusCardMember",
			function()
				row()
				game:GetService("Players").LocalPlayer:SetAttribute("PlusMember", true)
				h.UI.open("Plus")
			end,
		},
	},
	close = function()
		h.flag("topIconRow", false)
		h.flag("plusPerks", false)
		local me = game:GetService("Players").LocalPlayer
		me:SetAttribute("PlusMember", nil)
		me:SetAttribute("AchievementsOpen", nil)
		me:SetAttribute("QuestsOpen", nil)
		local side =
			h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
		side.setAlert("Achievements", false)
		side.setNote("Checkin", nil)
	end,
}
