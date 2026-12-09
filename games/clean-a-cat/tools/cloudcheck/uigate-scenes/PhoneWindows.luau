--!nocheck
-- PhoneWindows (issue 2483, switch windowRoom): the Studio look check on dev at 667 x 375 found Shop, Advent, Build,
-- Cats and Looks starting low and running off the bottom, Build's last tab sticking out and Check in cutting "Skips a
-- 1 h build". Build here has a running build pinned over its four tabs (the tallest it gets) with the windows' dev
-- switches on; the gate's cardfit check fails a card past the screen's bottom. With windowRoom on the list gives up the
-- rows that do not fit and scrolls, and the tabs not chosen show their picture alone when the words do not fit.
local h = ...

local FLAGS = {
	"hudQuick",
	"hudPolish",
	"windowFit",
	"coinBand",
	"windowClear",
	"windowRoom",
	"helpersWindow",
	"workers",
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
	"buildPin",
	"busyOffer",
	"toolsBoard",
	"bowTiers",
}

local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

return {
	scenes = {
		{
			"PhoneWindowsBuild",
			function()
				h.hud(true)
				for _, name in FLAGS do
					h.flag(name, true)
				end
				h.UI.setCoins(3641)
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
				local built = { SecondTub = true, TubLook1 = true }
				local running = { station = { item = "WaitingChairs", endsAt = 1000 + 45 } }
				local rows = BuildViewRules.markShort(
					BuildViewRules.builds(running, built, 1000, isOn, 1, {}),
					3641
				)
				h.UI.setHelperTub(HelperTabRules.view(rows, built, running, {}, 1000, isOn))
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
					.choose("Build")
				h.UI.setBuild(
					rows,
					BuildViewRules.markShort(
						BuildViewRules.upgrades(isOn, function(id)
							return id == "BubbleSoap"
						end, "Ribbon"),
						3641
					)
				)
				h.UI.open("Build")
			end,
		},
	},
	close = function()
		h.UI.setHelperTub(nil)
	end,
}
