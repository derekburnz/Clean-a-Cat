--!nocheck
-- WindowBack (issue 2733, switch windowBack): the CatPass window opened from its own top bar button (passButton) with
-- no one-way Quests tab in its band, as dev has it with hudQuick and windowTabRow on; then Send feedback opened from
-- Settings, the card that now goes back to Settings on its X; then (issue 2771) the Shop on its Crates tab after a
-- crate's odds opened from it closed by their X, which fails the scene if the Shop did not come back.
local h = ...

-- what the Crate window's X does: marks the press (Window.CLOSED_BY_X) on the open layer, then closes it
local function xClose(name: string)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, layer in gui:GetDescendants() do
		if
			layer.Name == name
			and layer:IsA("GuiObject")
			and layer.Visible
			and layer:FindFirstChild("Close", true)
		then
			layer:SetAttribute("ClosedByX", os.clock())
		end
	end
	h.UI.close(name)
	h.UIShim.advance(0.1)
end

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
		{
			"WindowBackShopCrate",
			function()
				h.storeTabsState(false)
				h.flag("windowBack", true)
				h.flag("crateWindow", true)
				h.UI.open("Shop")
				h.UI.showShopTab("Crates")
				local CrateViewRules = h.UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
				h.UI.showCrate("normal", 0, CrateViewRules.rows("normal", { Clover = true }))
				xClose("Crate")
				if not h.UI.isOpen("Shop") then
					error(
						"WindowBack: the Shop did not come back after a crate's odds closed by its X"
					)
				end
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
