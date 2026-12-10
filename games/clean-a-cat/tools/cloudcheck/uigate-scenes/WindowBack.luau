--!nocheck
-- WindowBack (issue 2733, switch windowBack): the CatPass window opened from its own top bar button (passButton) with
-- no one-way Quests tab in its band, as dev has it with hudQuick and windowTabRow on; then Send feedback opened from
-- Settings, the card that now goes back to Settings on its X.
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

return {
	scenes = {
		{
			"WindowBackCatPass",
			function()
				h.allButtons(true)
				h.flag("windowBack", true)
				h.flag("hudQuick", true)
				h.flag("windowTabRow", true)
				h.flag("catPass", true)
				h.flag("passButton", true)
				h.flag("questPassAwards", true)
				local me = game:GetService("Players").LocalPlayer
				me:SetAttribute("CatPassSeason", 1)
				me:SetAttribute("QuestsOpen", true)
				h.UI.setCatPass(pass(), 199, true)
				h.UI.open("CatPass")
			end,
		},
		{
			"WindowBackFeedback",
			function()
				h.hud(true)
				h.flag("windowBack", true)
				h.flag("settingsCard", true)
				h.flag("feedback", true)
				h.UI.open("Settings")
				h.UI.openFeedback()
			end,
		},
	},
	close = function()
		h.flag("windowBack", false)
		h.flag("passButton", false)
		local me = game:GetService("Players").LocalPlayer
		me:SetAttribute("CatPassSeason", nil)
		me:SetAttribute("QuestsOpen", nil)
		h.UI.setCatPass(nil, nil, false)
	end,
}
