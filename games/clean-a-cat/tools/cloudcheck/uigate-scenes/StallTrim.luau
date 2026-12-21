--!nocheck
-- StallTrim (issue 3757, switch stallTrim): the Travelling Stall's trimmed cards. Six cards: picture, name, one short
-- line and the price, no chance chips; the Bubble Crate and the Decor Crate carry an Odds button on the picture, the
-- Lucky and Spa Kits a "% off!" chip. StallTrimOdds: the Bubble Crate's odds list over the grid (a row per pet with its
-- picture, name and chance, and Back). StallTrimDecorAllBuilt: the Decor Crate's odds for a player with every piece
-- built, its one outcome the coins an open pays. Fails when a card has no name or short line, still shows a chance
-- strip, a random item has no Odds button, or the odds list has no rows with a percent.
local h = ...

local PETS = {
	{ pet = "Clover", rarity = "Common", name = "Clover", chance = "42%" },
	{ pet = "Ooze", rarity = "Uncommon", name = "Ooze", chance = "28%" },
	{ pet = "Angler", rarity = "Rare", name = "Angler", chance = "18%" },
	{ pet = "Dragon", rarity = "Epic", name = "Dragon", chance = "9%" },
	{ pet = "Blaze", rarity = "Legendary", name = "Blaze", chance = "3%" },
}
local PIECES = {
	{ icon = "ShopBuildPottedPlants", name = "Potted Plants", chance = "25%" },
	{ icon = "ShopBuildRugSet", name = "Rug Set", chance = "25%" },
	{ icon = "ShopBuildBubbleWallpaper", name = "Bubble Wallpaper", chance = "25%" },
	{ icon = "ShopBuildFishTank", name = "Fish Tank", chance = "25%" },
}
local ALL_BUILT = { { icon = "Coins", name = "1,250 coins", chance = "100%" } }

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function stall(decorOdds)
	h.flag("townStall", true)
	h.flag("stallStock", true)
	h.flag("stallTrim", true)
	h.flag("coinBand", true) -- as StallStock: the coin pill steps aside on a short phone, as on dev and live
	h.allButtons(true)
	h.UI.setCoins(4000)
	h.UI.setWashStage(nil)
	h.UI.setStall({
		next = "New stock 4:05",
		grid = true,
		trim = true,
		tiles = {
			{
				slot = "s1",
				icon = "CrateBubble",
				priceText = "3,000",
				say = "Bubble Crate",
				done = false,
				afford = true,
				name = "Bubble Crate",
				short = "Random pet",
				left = 2,
				crate = "normal",
				odds = PETS,
			},
			{
				slot = "s2",
				icon = "Crate",
				priceText = "2,500",
				say = "Decor Crate",
				done = false,
				afford = true,
				name = "Decor Crate",
				short = "Random decor",
				left = 1,
				odds = decorOdds,
			},
			{
				slot = "s3",
				pet = "Angler",
				rarity = "Rare",
				priceText = "12,000",
				say = "Angler, a Rare pet",
				done = false,
				afford = false,
				name = "Angler",
				short = "+20% tips",
				left = 1,
			},
			{
				slot = "s4",
				icon = "SupplyRibbon",
				priceText = "1,500",
				say = "Spa Kit",
				done = false,
				afford = true,
				name = "Spa Kit",
				short = "Every supply",
				off = "19% off!",
				left = 3,
			},
			{
				slot = "s5",
				icon = "SupplyBomb",
				priceText = "1,500",
				say = "Lucky Kit",
				done = false,
				afford = true,
				name = "Lucky Kit",
				short = "Rare cats and bows",
				off = "28% off!",
				left = 2,
			},
			{
				slot = "s6",
				icon = "ShopBuildFishTank",
				priceText = "3,000",
				say = "Fish Tank, built at once",
				done = true,
				afford = true,
				name = "Fish Tank",
				short = "+10% patience",
				left = 0,
			},
		},
	})
	h.UI.open("Stall")
	local g = gui()
	for i = 1, 6 do
		local card = g and g:FindFirstChild(`Slot_s{i}`, true)
		assert(card, `StallTrim: card s{i} is missing`)
		local name = card:FindFirstChild("Name")
		local does = card:FindFirstChild("Does")
		assert(name and name.Text ~= "", `StallTrim: card s{i} has no name`)
		assert(does and does.Text ~= "", `StallTrim: card s{i} has no short line`)
		assert(
			card:FindFirstChild("Odds") == nil,
			`StallTrim: card s{i} still shows a chance strip`
		)
		assert(
			card:FindFirstChild("Extra") == nil,
			`StallTrim: card s{i} still shows a contents line`
		)
	end
	for _, i in { 1, 2 } do
		local card = g:FindFirstChild(`Slot_s{i}`, true)
		assert(
			card:FindFirstChild("OddsButton", true),
			`StallTrim: random card s{i} has no Odds button`
		)
	end
	for _, i in { 4, 5 } do
		local card = g:FindFirstChild(`Slot_s{i}`, true)
		assert(card:FindFirstChild("Off", true), `StallTrim: kit card s{i} has no "% off!"`)
	end
end

local function showOdds(slot: string, rows: number)
	local StallCard = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.StallCard")
	StallCard.showOdds(slot)
	local sheet = gui():FindFirstChild("OddsSheet", true)
	assert(sheet, "StallTrim: the Odds button shows no odds list")
	local said = sheet:GetAttribute("Says")
	assert(
		type(said) == "string" and string.find(said, "%", 1, true),
		"StallTrim: the odds list says no percent"
	)
	assert(
		sheet:FindFirstChild(`Row{rows}`, true),
		`StallTrim: the odds list has fewer than {rows} rows`
	)
	assert(sheet:FindFirstChild("Back", true), "StallTrim: the odds list has no Back")
end

return {
	scenes = {
		{
			"StallTrim",
			function()
				stall(PIECES)
			end,
		},
		{
			"StallTrimOdds",
			function()
				stall(PIECES)
				showOdds("s1", #PETS)
			end,
		},
		{
			"StallTrimDecorAllBuilt",
			function()
				stall(ALL_BUILT)
				showOdds("s2", 1)
			end,
		},
	},
	close = function()
		-- Scenes.close runs this after every scene in the gate: put the switch these scenes turn on back off
		h.flag("stallTrim", false)
	end,
}
