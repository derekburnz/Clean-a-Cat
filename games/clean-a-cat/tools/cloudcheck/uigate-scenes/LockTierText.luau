--!nocheck
-- lockTierText (issue 2786): locked Build rows and locked tub cards darker, with "Locked until Tier N" (or the row's own
-- reason) in white over them. The same save as MenuIconsLockTier (issue 2601), which shows the lockDark look alone.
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
	"tubInBuild",
	"tubLook",
	"helperTabs",
	"lockTierText",
}

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function open(tab: string)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local BuildTabRules = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local built = { SecondTub = true }
	local builds = BuildViewRules.builds({}, built, 1000, isOn)
	BuildViewRules.numberPieces(builds, built, 1)
	for _, row in builds do
		if BuildTabRules.DECOR_IDS[row.id] then
			row.group = "decor"
		end
	end
	h.UI.setHelperTub(HelperTabRules.view(builds, built, {}, {}, 1000, isOn))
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
			"LockTierTextBuild",
			function()
				open("Build")
			end,
		},
		{
			"LockTierTextTub",
			function()
				open("Tub")
			end,
		},
		{
			"LockTierTextUpgrades",
			function()
				open("Upgrades")
			end,
		},
	},
	close = function()
		for _, name in FLAGS do
			h.flag(name, false)
		end
	end,
}
