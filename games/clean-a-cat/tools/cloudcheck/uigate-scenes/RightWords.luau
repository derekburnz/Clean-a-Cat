--!nocheck
-- RightWords (issue 3890, switch rightWords): the Build window's spa bar says "Spa Level 1 → 2" over rows locked until
-- Level 2. RightWordsCrates: the Royal Crate's check in days on its card, the longest words that slot holds.
local h = ...

local BUILD_FLAGS = {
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
	"tierClear",
	"levelEvery",
	"rightWords",
}

local function build()
	for _, name in BUILD_FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local function isOn(name)
		return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
	end
	local built = { SecondTub = true }
	local rows = BuildViewRules.builds({}, built, 1000, isOn)
	BuildViewRules.numberPieces(rows, built, 1)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow").choose("Build")
	h.UI.setBuildOld(nil)
	h.UI.setBuild(rows, {})
	h.UI.open("Build")
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item:IsA("TextLabel") and item.Text == "Spa Level 1 → 2" then
			return
		end
		-- (spaSide, issue 4205) the bar at the window's side says it on two lines: "Spa Level" over "1 → 2"
		if item:IsA("TextLabel") and item.Name == "Step" and item.Text == "1 → 2" then
			local over = item.Parent and item.Parent:FindFirstChild("Name")
			if over and over:IsA("TextLabel") and over.Text == "Spa Level" then
				return
			end
		end
	end
	error('no "Spa Level 1 → 2" on the spa bar')
end

return {
	scenes = {
		{ "RightWordsBuild", build },
		{
			"RightWordsCrates",
			function()
				for _, name in
					{
						"pets",
						"crateWindow",
						"crateMenu",
						"crateShelf",
						"crateTypes",
						"crateKinds",
						"cratePics",
					}
				do
					h.flag(name, true)
				end
				local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
				h.UI.setCrateShelf(
					CrateShelfRules.cards({
						counts = { normal = 1 },
						owned = {},
						types = true,
						kinds = true,
						isOn = function()
							return true
						end,
					}),
					true
				)
			end,
		},
	},
	close = function()
		h.UI.close("CrateShelf")
		h.UI.close("Build")
	end,
}
