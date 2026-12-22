--!nocheck
-- RightWords (issue 3890, switch rightWords): the Build window's spa bar says "Spa Level 1 → 2" over rows locked until
-- Level 2; a free Snow Globe roll goes on its first tap, while one that costs bells asks first, also right after the
-- last free one. RightWordsCrates: the Royal Crate's check in days on its card, the longest words that slot holds.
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

local rolled = 0
local listening = false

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
	end
	error('no "Spa Level 1 → 2" on the spa bar')
end

local function globe(free)
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	h.UI.setGacha(true, {
		bells = "1,240",
		sure = GachaViewRules.sureText(7),
		shards = "45",
		rolls = GachaViewRules.rolls(1240, nil, free),
		featured = GachaViewRules.featured({}, 45),
		results = {},
	})
end

-- The x1 card's one roll button: "Free", "Bells" or, once asked, "Sure".
local function button(name)
	for _, item in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if item:IsA("TextButton") and item.Name == name then
			return item
		end
	end
	error(`no {name} button on the Snow Globe`)
end

local function tap(name)
	h.UIShim.fire(h.UIShim.eventOf(button(name), "Activated"))
end

local function want(count, why)
	if rolled ~= count then
		error(`{why}: {rolled} rolls sent, not {count}`)
	end
end

local function openGlobe()
	for _, name in { "christmasEvent", "eventGacha", "eventClear", "rightWords" } do
		h.flag(name, true)
	end
	h.allButtons(true)
	h.UI.setWashStage(nil)
	if not listening then
		listening = true
		h.UI.onGachaRoll(function()
			rolled += 1
		end)
	end
	globe(1)
	h.UI.open("SnowGlobe")
	rolled = 0
	tap("Free")
	want(1, "a free roll goes on the first tap")
	tap("Free")
	want(1, "a second tap before the answer only asks")
	globe(0)
	tap("Bells")
	want(1, "a roll for bells asks first")
	globe(2) -- more free rolls: one tap again, with nothing left over from the ask, and this is the picture
	button("Free")
end

return {
	scenes = {
		{ "RightWordsBuild", build },
		{ "RightWordsGlobe", openGlobe },
		{
			"RightWordsCrates",
			function()
				for _, name in
					{ "pets", "crateWindow", "crateMenu", "crateShelf", "crateTypes", "crateKinds", "cratePics" }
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
		h.UI.close("SnowGlobe")
		h.UI.close("Build")
	end,
}
