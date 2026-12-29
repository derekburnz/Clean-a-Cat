--!nocheck
-- toolRows (issue 3362): the Upgrades tab with fixed tool rows, one at a level step and one Maxed.
local h = ...

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"toolLevels",
	"toolRows",
	"washPace",
	"bowTiers",
	"menuIcons",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local OWNED = { BubbleSoap = true, ProBrush = true, BrushL3 = true, ShowerL2 = true }

local function open(owned: { [string]: boolean })
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Upgrades")
	h.UI.setBuildOld(nil)
	h.UI.setBuild(
		BuildViewRules.builds({}, {}, 1000, isOn),
		BuildViewRules.upgrades(isOn, function(id: string): boolean
			return owned[id] == true
		end, "Ribbon")
	)
	h.UI.open("Build")
end

return {
	scenes = {
		{
			"ToolRowsUpgrades",
			function()
				open(OWNED)
			end,
		},
		{
			-- (issue 5098) the longest "what it does" line, the Super Sponge's, beside a wide price, in view
			"ToolRowsSays",
			function()
				h.flag("toolSteep", true)
				h.flag("bigBuild", true)
				open({ BubbleSoap = true, ProBrush = true })
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local row = gui:FindFirstChild("tool_SpongeL3", true)
				local list = row and row:FindFirstAncestorWhichIsA("ScrollingFrame")
				if list == nil then
					error("ToolRows: no Super Sponge row in the Tools tab")
				end
				-- (issue 5104) from the top, not where an earlier scene left the list; then the row must be whole in it
				list.CanvasPosition = Vector2.zero
				h.UIShim.advance(1 / 20, 1 / 20)
				local above = row.AbsolutePosition.Y - list.AbsolutePosition.Y
				if above < 0 or above + row.AbsoluteSize.Y > list.AbsoluteSize.Y then
					error("ToolRows: the Super Sponge row is out of view")
				end
			end,
		},
	},
	close = function()
		for _, name in FLAGS do
			h.flag(name, false)
		end
		h.flag("toolSteep", false)
		h.flag("bigBuild", false)
	end,
}
