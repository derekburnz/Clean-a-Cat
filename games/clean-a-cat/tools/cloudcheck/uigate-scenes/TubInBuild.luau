--!nocheck
-- TubInBuild (issue 2349, switches tubInBuild and catsBook): Your tub as a tab of the Build window, after Build, with
-- Marble being built and then Gold green at 40,000, and the Build tab with four tabs; the Helpers window with no tabs; the quick menu with the Cats
-- button's index book. Before the switches Your tub was the Helpers window's second tab (HelpersTabs).
local h = ...

local FLAGS = {
	"helpersWindow",
	"workers",
	"helperTabs",
	"tubInBuild",
	"builds",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"buildLines",
	"tubLook",
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"toolsBoard",
	"bowTiers",
}

local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- the Build window's rows and the Your tub view for a save, as BuildWindowController draws them
local function build(built, coins, running, tab)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local rows =
		BuildViewRules.markShort(BuildViewRules.builds(running, built, 1000, isOn, 2, {}), coins)
	h.UI.setHelperTub(HelperTabRules.view(rows, built, running, {}, 1000, isOn))
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose(tab)
	h.UI.setBuild(
		rows,
		BuildViewRules.markShort(
			BuildViewRules.upgrades(isOn, function(id)
				return id == "BubbleSoap"
			end, "Ribbon"),
			coins
		)
	)
	h.UI.open("Build")
end

return {
	scenes = {
		{
			"TubInBuild",
			function()
				build(
					{ SecondTub = true, ThirdTub = true, TubLook1 = true, TubLook2 = true },
					50000,
					{ station = { item = "TubLook3", endsAt = 1000 + 1500 } },
					"Tub"
				)
			end,
		},
		{
			"TubInBuildBuy",
			function()
				build({
					SecondTub = true,
					ThirdTub = true,
					TubLook1 = true,
					TubLook2 = true,
					TubLook3 = true,
				}, 50000, {}, "Tub")
			end,
		},
		{
			"TubInBuildTabs",
			function()
				build({ SecondTub = true, TubLook1 = true }, 50000, {}, "Build")
			end,
		},
		{
			"TubInBuildHelpers",
			function()
				for _, name in FLAGS do
					h.flag(name, true)
				end
				local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
				local values =
					{ WorkerLevel_Jo = 4, WorkerMode_Jo = "leaving", WorkerLevel_Sam = 2 }
				h.UI.setHelpers(
					HelperViewRules.rows(function(name)
						return values[name]
					end, { Jo = "Captain Bubbles" }),
					true,
					true
				)
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
				local built = { SecondTub = true, ThirdTub = true, TubLook1 = true }
				local rows = BuildViewRules.markShort(
					BuildViewRules.builds({}, built, 1000, isOn, 2, {}),
					50000
				)
				h.UI.setHelperTub(HelperTabRules.view(rows, built, {}, {}, 1000, isOn))
				h.UI.open("Helpers")
			end,
		},
		{
			"CatsBook",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("hudPolish", true)
				h.flag("catsBook", true)
				h.hud(true)
			end,
		},
	},
	close = function()
		h.UI.setHelperTub(nil)
	end,
}
