--!nocheck
-- menuIcons, lockDark and tierBar (issue 2601): the Build window renamed Upgrades with its arrow, the next spa tier in
-- its bar over the tabs (one piece built of three), locked rows dark with a big lock, the Upgrades tab's locked bows,
-- and the quick menu with the Upgrade button's picture.
local h = ...

local FLAGS = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"tierSlots",
	"bigSteps",
	"doorSign",
	"rinser",
	"waitSeats",
	"catHotel",
	"expansionDoor",
	"buildLines",
	"spaTiers",
	"buildPieces",
	"toolLocks",
	"menuIcons",
	"lockDark",
	"tierBar",
}

local function open(tab: string)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local function isOn(name: string): boolean
		return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
	end
	local built = { SecondTub = true }
	local builds = BuildViewRules.builds({}, built, 1000, isOn)
	BuildViewRules.numberPieces(builds, built, 1)
	for _, row in builds do
		if BuildTabRules.DECOR_IDS[row.id] then
			row.group = "decor"
		end
	end
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose(tab)
	h.UI.setBuildOld(nil)
	h.UI.setBuild(
		builds,
		BuildViewRules.upgrades(isOn, function(id: string): boolean
			return id == "BubbleSoap"
		end, "Ribbon")
	)
	h.UI.open("Build")
end

return {
	scenes = {
		{
			"MenuIconsTierBar",
			function()
				open("Build")
			end,
		},
		{
			"MenuIconsLockedTools",
			function()
				open("Upgrades")
			end,
		},
		{
			"MenuIconsQuick",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("menuIcons", true)
			end,
		},
	},
	close = function()
		for _, name in FLAGS do
			h.flag(name, false)
		end
		h.flag("hudQuick", false)
	end,
}
