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

local function open()
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Upgrades")
	h.UI.setBuildOld(nil)
	h.UI.setBuild(
		BuildViewRules.builds({}, {}, 1000, isOn),
		BuildViewRules.upgrades(isOn, function(id: string): boolean
			return OWNED[id] == true
		end, "Ribbon")
	)
	h.UI.open("Build")
end

return {
	scenes = {
		{
			"ToolRowsUpgrades",
			function()
				open()
			end,
		},
	},
	close = function()
		for _, name in FLAGS do
			h.flag(name, false)
		end
	end,
}
