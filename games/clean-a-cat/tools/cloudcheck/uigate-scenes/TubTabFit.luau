--!nocheck
-- TubTabFit (issue 3149, switch tubTabFit): the TubInBuild scenes' Your tub tab with the tab fitted to a short screen.
-- Copied from TubInBuild (issue 2349, switches tubInBuild and catsBook): Your tub as a tab of the Build window, after Build, with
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
	"tierBar",
	"tubTabFit",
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
			"TubTabFit",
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
			"TubTabFitBuy",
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
	},
	close = function()
		h.UI.setHelperTub(nil)
	end,
}
