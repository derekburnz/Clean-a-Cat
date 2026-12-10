--!nocheck
-- PassButton (issue 2565, switch passButton): the CatPass's own top bar button with the ticket picture and its "!",
-- after Quests, as dev has it with hudQuick and hudPolish on; then the Quests window with no Pass tab, and the CatPass
-- window opened from the button, with no Quests picture tabs over it.
local h = ...

local function pass()
	return {
		season = 1,
		daysLeft = 20,
		points = 340,
		level = 3,
		inLevel = 40,
		free = { ["1"] = true },
		paid = {},
		owned = false,
		paidOn = true,
	}
end

local function row()
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("hudPolish", true)
	h.flag("catPass", true)
	h.flag("passButton", true)
	h.flag("questPassAwards", true)
	h.flag("checkinCard", true)
	h.flag("playGifts", true)
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("CatPassSeason", 1)
	me:SetAttribute("QuestsOpen", true)
	h.UI.setCatPass(pass(), 199, true)
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	side.setOffered("PlayGifts", true)
	side.setAlert("CatPass", true)
end

return {
	scenes = {
		{
			"PassButtonRow",
			function()
				row()
			end,
		},
		{
			-- (topIconRow, issue 2532) the round icon row as dev has it: the pass between Quests and Daily
			"PassButtonRound",
			function()
				row()
				h.flag("topIconRow", true)
				h.flag("plusPerks", true)
				h.flag("cosmeticsMenu", true)
				h.flag("passWear", true)
			end,
		},
		{
			"PassButtonQuests",
			function()
				row()
				h.UI.open("Quests")
			end,
		},
		{
			"PassButtonWindow",
			function()
				row()
				h.UI.open("CatPass")
			end,
		},
	},
	close = function()
		h.flag("passButton", false)
		h.flag("topIconRow", false)
		h.flag("plusPerks", false)
		local me = game:GetService("Players").LocalPlayer
		me:SetAttribute("CatPassSeason", nil)
		me:SetAttribute("QuestsOpen", nil)
		h.UI.setCatPass(nil, nil, false)
		local side =
			h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
		side.setAlert("CatPass", false)
	end,
}
