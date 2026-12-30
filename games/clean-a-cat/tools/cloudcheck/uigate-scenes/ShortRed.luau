--!nocheck
-- ShortRed (switch shortRed, issue 3372; Derek 2026-12-16: "the red when not being able to afford something looks
-- more like a pink then red its not obvious"): every buy button the player cannot afford yet, with the warm theme
-- on as dev has it. The Build window with no coins, the Helpers window with no coins, the Your tub tab short of
-- Gold's price, the Town Stall, the Event Booth and the Snow Globe with no bells. Each scene fails when none of its
-- named buttons wears the clear red, or when one of them still wears a grey the warm theme turns pink.
local h = ...

local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function near(a, b)
	return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
end

-- The shown buttons named in `names`: at least `least` wear the red, and none wears a pink.
local function check(scene, names, least)
	local ShortLookRules = h.UIShim.require("ReplicatedStorage.Shared.ShortLookRules")
	local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local red = 0
	for _, piece in gui:GetDescendants() do
		if piece:IsA("TextButton") and table.find(names, piece.Name) then
			local shown = true
			local at = piece
			while at and at ~= gui do
				if
					(at:IsA("GuiObject") and not at.Visible)
					or (at:IsA("ScreenGui") and not at.Enabled)
				then
					shown = false
				end
				at = at.Parent
			end
			local face = piece:FindFirstChildOfClass("UIGradient")
			if shown and face then
				local top = face.Color.Keypoints[1].Value
				if near(top, ShortLookRules.TOP) then
					red += 1
				else
					-- a pink: red well ahead, and blue ahead of green
					if top.R > 0.7 and top.R - top.G > 0.2 and top.B - top.G > 0.08 then
						error(scene .. ": " .. piece:GetFullName() .. " is pink")
					end
				end
			end
		end
	end
	if red < least then
		error(scene .. ": " .. red .. " red can't afford buttons shown, wanted at least " .. least)
	end
end

-- `bare`: no HUD buttons behind the window, as the Build scenes draw it (at the shipped switches the old Build
-- window's X sits over the coin pill on the smallest phone, which is not this scene's subject)
local function start(flags, bare)
	h.flag("shortRed", true)
	h.flag("warmTheme", true)
	for _, name in flags do
		h.flag(name, true)
	end
	if not bare then
		h.allButtons(true)
	end
	h.UI.setWashStage(nil)
end

local function path(name)
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI." .. name)
end

return {
	scenes = {
		{
			"ShortRedBuild",
			function()
				start(
					{ "buildWindow", "builds", "toolsBoard", "bowTiers", "tubBuilds", "dirtLevels" },
					true
				)
				h.UI.setCoins(0)
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				h.UI.setBuild(
					BuildViewRules.markShort(
						BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
						0
					),
					BuildViewRules.markShort(
						BuildViewRules.upgrades(isOn, function(id)
							return id == "BubbleSoap"
						end, "Ribbon"),
						0
					)
				)
				path("BuildWindow").choose("Upgrades")
				h.UI.open("Build")
				check("ShortRedBuild", { "Action" }, 1)
			end,
		},
		{
			"ShortRedHelpers",
			function()
				start({ "helpersWindow", "workers", "menuOnly", "helperShort" })
				h.UI.setCoins(0)
				local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
				local values = { WorkerLevel_Jo = 2, WorkerMode_Jo = "wash" }
				local rows = HelperViewRules.rows(function(name)
					return values[name]
				end, {}, isOn)
				h.UI.setHelpers(HelperViewRules.markShort(rows, 0), false, false)
				h.UI.open("Helpers")
				check("ShortRedHelpers", { "Hire", "Level" }, 2)
			end,
		},
		{
			"ShortRedTub",
			function()
				start({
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
				})
				h.UI.setCoins(120)
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local HelperTabRules = h.UIShim.require("ReplicatedStorage.Shared.HelperTabRules")
				-- every spa tier built, so no tier lock stands before the price (a locked step stays grey)
				local SpaTierRules = h.UIShim.require("ReplicatedStorage.Shared.SpaTierRules")
				local built = {
					SecondTub = true,
					ThirdTub = true,
					TubLook1 = true,
					TubLook2 = true,
					TubLook3 = true,
				}
				for _, up in SpaTierRules.TIERS do
					built[up.id] = true
				end
				local rows = BuildViewRules.markShort(
					BuildViewRules.builds({}, built, 1000, isOn, 2, {}),
					120
				)
				local view = HelperTabRules.view(rows, built, {}, {}, 1000, isOn)
				if view.button.state ~= "short" then
					error(
						"ShortRedTub: the next tub look is "
							.. tostring(view.button.state)
							.. ", wanted short"
					)
				end
				h.UI.setHelpers({}, true, true)
				h.UI.setHelperTub(view)
				if isOn("tubInBuild") then
					-- (issue 2349) dev draws Your tub as a tab of the Build window
					path("BuildWindow").choose("Tub")
					h.UI.setBuild(rows, {})
					h.UI.open("Build")
				else
					h.UI.open("Helpers")
					path("HelpersWindow").choose("Your tub")
				end
				check("ShortRedTub", { "Next" }, 1)
			end,
		},
		{
			"ShortRedStall",
			function()
				start({ "townStall" })
				h.UI.setCoins(900)
				local TownStallRules = h.UIShim.require("ReplicatedStorage.Shared.TownStallRules")
				h.UI.setStall({
					next = "Next 15:00",
					tiles = {
						{
							slot = "pet",
							pet = "Clover",
							rarity = "Common",
							priceText = "2,000",
							say = "Clover, a Common pet",
							done = false,
							afford = false,
						},
						{
							slot = "supply",
							icon = TownStallRules.BUNDLES[1].icon,
							priceText = "800",
							say = "Wash Kit: 20 Bubble Shampoo, 20 Speedy Soap",
							done = false,
							afford = true,
						},
						{
							slot = "decor",
							icon = "ShopBuildChandelier",
							priceText = "8,000",
							say = "Chandelier, built at once",
							done = false,
							afford = false,
						},
					},
				})
				h.UI.open("Stall")
				check("ShortRedStall", { "Price" }, 2)
			end,
		},
		{
			"ShortRedBooth",
			function()
				start({ "christmasEvent", "snowCrate" })
				h.UI.setCoins(1234567)
				local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
				local pill = BellViewRules.pill(true, true, 40, 120, false, false)
				h.UI.setBells(pill, {
					bells = pill.text,
					gift = false,
					rows = BellViewRules.rows({ "SantaHat" }, 40),
					presents = {},
					snow = BellViewRules.snow(true, true, 2, 40, "Crate", "12%"),
				})
				-- the shop, not the globe's button: a scene before this one may have left the snow globe open
				path("EventBoothWindow").setGacha(false)
				h.UI.open("EventBooth")
				check("ShortRedBooth", { "Price" }, 2)
			end,
		},
		{
			"ShortRedGlobe",
			function()
				start({ "christmasEvent", "eventGacha" })
				local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
				h.UI.setGacha(true, {
					bells = "40",
					sure = GachaViewRules.sureText(7),
					shards = "5",
					rolls = GachaViewRules.rolls(40, { [1] = 49, [5] = 229, [10] = 449 }),
					featured = GachaViewRules.featured({}, 5),
					results = GachaViewRules.results({
						{ id = "SantaHat", new = true, shards = 0 },
						{ id = "Wreath", new = false, shards = 10 },
					}),
				})
				h.UI.open("SnowGlobe")
				check("ShortRedGlobe", { "Bells", "Price" }, 4)
			end,
		},
	},
	close = function()
		path("EventBoothWindow").setGacha(false)
		path("BuildWindow").choose("Build")
		h.UI.setHelperTub(nil)
	end,
}
