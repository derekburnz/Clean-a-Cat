--!nocheck
-- SureClean (switch sureClean, issue 3283; Derek 2026-12-16: "the green on green buttons for confirming things looks
-- bad"): every price tapped once, with its clean confirm button (a white tick badge and "Buy?" or "Roll?" on green).
-- The Town Stall's wash kit, the Event Booth's Knit Scarf, the booth's Snow Crate, and the Snow Globe's x1 roll and a
-- featured item's shard price. Each scene fails when its confirm button is missing or has no badge, and when its
-- word is neither there as asked nor dropped for room (a tile too narrow at the largest text size). The shard tile
-- (switch shardFit, issue 3852) may drop its word only at a larger text size; at the normal size it must stay.
local h = ...

local function path(name)
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI." .. name)
end

-- The armed button under the open window `layer`, checked: one "Sure" button with the badge and the word. `snug`: a
-- tile that holds the word at the normal text size, so only a larger one may drop it.
local function check(scene, word, tiled, snug)
	local Players = game:GetService("Players")
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local found = 0
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Sure" and piece:IsA("TextButton") and piece:IsDescendantOf(gui) then
			local shown = true
			local at = piece
			while at and at ~= gui do
				if at:IsA("GuiObject") and not at.Visible then
					shown = false
				end
				if at:IsA("ScreenGui") and not at.Enabled then
					shown = false
				end
				at = at.Parent
			end
			if shown then
				found += 1
				if not piece:FindFirstChild("SureBadge", true) then
					error(scene .. ": the confirm button has no tick badge")
				end
				if piece:FindFirstChild("Icon", true) then
					error(scene .. ": the confirm button still holds the green tick picture")
				end
				local words = piece:FindFirstChild("Words")
				if words and words.Text ~= word then
					error(scene .. ": the confirm button does not say " .. word)
				end
				if not words and not tiled then
					error(scene .. ": the confirm button lost its word in a row with room")
				end
				if not words and snug and path("Comfort").textScale() <= 1 then
					error(scene .. ": the confirm button lost its word at the normal text size")
				end
				local tile = piece.Parent
				if tile.AbsoluteSize.X > 0 and piece.AbsoluteSize.X > tile.AbsoluteSize.X then
					error(scene .. ": the confirm button is wider than its tile")
				end
			end
		end
	end
	if found ~= 1 then
		error(scene .. ": " .. found .. " confirm buttons shown, wanted 1")
	end
end

local function stall()
	h.flag("sureClean", true)
	h.flag("townStall", true)
	h.allButtons(true)
	h.UI.setCoins(4000)
	h.UI.setWashStage(nil)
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
				done = true,
				afford = true,
			},
			{
				slot = "supply",
				icon = TownStallRules.BUNDLES[1].icon,
				priceText = "1,500",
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
	path("StallCard").arm("supply")
	check("SureCleanStall", "Buy?", true)
end

local function booth(snow)
	h.flag("sureClean", true)
	h.flag("christmasEvent", true)
	h.flag("snowCrate", snow)
	h.allButtons(true)
	h.UI.setCoins(1234567)
	h.UI.setWashStage(nil)
	local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")
	local pill = BellViewRules.pill(true, true, 1240, 120, false, false)
	h.UI.setBells(pill, {
		bells = pill.text,
		gift = false,
		rows = BellViewRules.rows({ "SantaHat" }, 1240),
		presents = {},
		snow = if snow then BellViewRules.snow(true, true, 2, 1240, "Crate", "12%") else nil,
	})
	-- the shop, not the globe's button: a scene before this one may have left the snow globe open
	path("EventBoothWindow").setGacha(false)
	h.UI.open("EventBooth")
	path("EventBoothWindow").arm(if snow then "SnowCrate" else "KnitScarf")
	check(if snow then "SureCleanSnowCrate" else "SureCleanBooth", "Buy?", not snow)
end

local function globe(key, word, tiled)
	h.flag("sureClean", true)
	h.flag("shardFit", tiled == true)
	h.flag("christmasEvent", true)
	h.flag("eventGacha", true)
	h.allButtons(true)
	h.UI.setWashStage(nil)
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	h.UI.setGacha(true, {
		bells = "1,240",
		sure = GachaViewRules.sureText(7),
		shards = "145",
		rolls = GachaViewRules.rolls(5000, { [1] = 49, [5] = 229, [10] = 449 }),
		featured = GachaViewRules.featured({}, 145),
		results = GachaViewRules.results({
			{ id = "SantaHat", new = true, shards = 0 },
			{ id = "Wreath", new = false, shards = 10 },
		}),
	})
	h.UI.open("SnowGlobe")
	path("GachaWindow").arm(key)
	check("SureCleanGlobe " .. key, word, tiled, tiled)
end

return {
	scenes = {
		{ "SureCleanStall", stall },
		{
			"SureCleanBooth",
			function()
				booth(false)
			end,
		},
		{
			"SureCleanSnowCrate",
			function()
				booth(true)
			end,
		},
		{
			"SureCleanGlobeRoll",
			function()
				globe("roll10", "Roll?")
			end,
		},
		{
			"SureCleanGlobeShard",
			function()
				local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
				local featured = GachaViewRules.featured({}, 145)
				local pick
				for _, f in featured do
					if not f.owned and f.afford then
						pick = f.id
						break
					end
				end
				if not pick then
					error("SureCleanGlobeShard: no featured item the shards cover")
				end
				globe("shard" .. pick, "Buy?", true)
			end,
		},
	},
}
