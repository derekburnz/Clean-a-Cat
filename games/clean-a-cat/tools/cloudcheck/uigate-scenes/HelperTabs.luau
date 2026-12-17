--!nocheck
-- HelperTabs: the Helpers window's two tabs (switch helperTabs, issue 2218): the Helpers tab with the longest name,
-- then the Your tub tab building Marble, then Gold green at 40,000.
local h = ...

-- (helperTabs) The Your tub tab for a save: the Build window's rows drawn as its controller draws them.
local function tubView(built, coins, builds)
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
	local function isOn(name)
		return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
	end
	local running = builds or {}
	local rows =
		BuildViewRules.markShort(BuildViewRules.builds(running, built, 1000, isOn, 2, {}), coins)
	return HelperTabRules.view(rows, built, running, {}, 1000, isOn)
end

return {
	scenes = {
		-- (helperTabs, issue 2218) The Helpers window with its two tabs: the Helpers tab with the longest name (the strip
		-- in its own row, or in the band on a short screen, three rows still under the coin pill), then the Your tub tab
		-- with Wood and Porcelain built, Marble the look being built and Gold's 40,000 price.
		{
			"HelpersTabs",
			function()
				for _, name in
					{
						"helpersWindow",
						"workers",
						"helperTabs",
						"builds",
						"tubBuilds",
						"dirtLevels",
						"buildCatalogue",
						"buildLines",
						"tubLook",
						"buildWindow",
					}
				do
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
				h.UI.setHelperTub(
					tubView({ SecondTub = true, ThirdTub = true, TubLook1 = true }, 50000, nil)
				)
				h.UI.open("Helpers")
			end,
		},
		{
			"HelpersTabsTub",
			function()
				for _, name in
					{
						"helpersWindow",
						"workers",
						"helperTabs",
						"builds",
						"tubBuilds",
						"dirtLevels",
						"buildCatalogue",
						"buildLines",
						"tubLook",
						"buildWindow",
					}
				do
					h.flag(name, true)
				end
				h.UI.setHelpers({}, true, true)
				h.UI.setHelperTub(
					tubView(
						{ SecondTub = true, ThirdTub = true, TubLook1 = true, TubLook2 = true },
						50000,
						{ station = { item = "TubLook3", endsAt = 1000 + 1500 } }
					)
				)
				h.UI.open("Helpers")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.HelpersWindow")
					.choose("Your tub")
			end,
		},
		{
			"HelpersTabsTubBuy",
			function()
				for _, name in
					{
						"helpersWindow",
						"workers",
						"helperTabs",
						"builds",
						"tubBuilds",
						"dirtLevels",
						"buildCatalogue",
						"buildLines",
						"tubLook",
						"buildWindow",
					}
				do
					h.flag(name, true)
				end
				h.UI.setHelpers({}, true, true)
				h.UI.setHelperTub(
					tubView(
						{
							SecondTub = true,
							ThirdTub = true,
							TubLook1 = true,
							TubLook2 = true,
							TubLook3 = true,
						},
						50000,
						nil
					)
				)
				h.UI.open("Helpers")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.HelpersWindow")
					.choose("Your tub")
			end,
		},
	},
	close = function()
		h.UI.setHelperTub(nil)
	end,
}
