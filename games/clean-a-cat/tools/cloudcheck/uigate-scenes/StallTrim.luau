--!nocheck
-- StallTrim (issue 3757, switch stallTrim): the Travelling Stall's trimmed cards. Six cards: picture, name, one short
-- line and the price, no chance chips; the Bubble Crate and the Decor Crate carry an Odds button on the picture, the
-- Lucky and Spa Kits a "% off!" chip. StallTrimOdds: the Bubble Crate's odds list over the grid (a row per pet with its
-- picture, name and chance, and Back). StallTrimDecorAllBuilt: the Decor Crate's odds for a player with every piece
-- built, its one outcome the coins an open pays. Fails when a card has no name or short line, still shows a chance
-- strip, a random item has no Odds button, or the odds list has no rows with a percent.
-- MarketRoom, MarketRoomOdds, MarketRoomDecorAllBuilt (issue 3887, switch marketRoom): the same with room round the
-- price button. They fail when a price comes closer than 5 px to the words over it or its card's edge, when on a phone
-- an Odds button or "% off!" lies over a picture, and when fewer than three prizes (or all, if fewer) show whole with
-- every shown percent clear of the "more below" mark.
local h = ...

local PREFIX = require(game:GetService("ReplicatedStorage").Shared.LiveFlags).ATTRIBUTE_PREFIX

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
	-- the Odds button on the card is the look without marketInfo (its own scene file): set straight, as at the dev
	-- sizes h.flag keeps a pinned switch on
	game:GetService("ReplicatedStorage"):SetAttribute(PREFIX .. "marketInfo", false)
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
		local name = card:FindFirstChild("Name", true)
		local does = card:FindFirstChild("Does", true)
		assert(name and name.Text ~= "", `StallTrim: card s{i} has no name`)
		assert(does and does.Text ~= "", `StallTrim: card s{i} has no short line`)
		assert(
			card:FindFirstChild("Odds", true) == nil,
			`StallTrim: card s{i} still shows a chance strip`
		)
		assert(
			card:FindFirstChild("Extra", true) == nil,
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

local CLEAR = 5 -- real px round a price button's face, its 4 px outline left out

local function edges(piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return at.X, at.Y, at.X + size.X, at.Y + size.Y
end

local function overlap(a, b): boolean
	local l1, t1, r1, b1 = edges(a)
	local l2, t2, r2, b2 = edges(b)
	return l1 < r2 - 0.5 and l2 < r1 - 0.5 and t1 < b2 - 0.5 and t2 < b1 - 0.5
end

local function market(decorOdds)
	h.flag("marketRoom", true)
	h.flag("phoneFill", true)
	h.flag("windowFit", true)
	h.flag("edgeRoom", true)
	h.flag("textSizeFit", true) -- as on dev and live
	stall(decorOdds)
	h.UIShim.advance(1.5) -- past the pop-in
end

local function checkCards()
	local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
	local _, short = Kit.screenScale()
	for i = 1, 5 do
		local card = gui():FindFirstChild(`Slot_s{i}`, true)
		local price = card:FindFirstChild("Price", true)
		assert(price, `MarketRoom: card s{i} has no price`)
		local l, t, r, b = edges(price)
		local cl, ct, cr, cb = edges(card)
		local least = math.min(l - cl, t - ct, cr - r, cb - b)
		assert(least >= CLEAR, `MarketRoom: card s{i}'s price is {least} px from its card's edge`)
		local does = card:FindFirstChild("Does", true)
		local dl, dt, dr, db = edges(does)
		local beside = dr <= l or dl >= r
		assert(
			beside or t - db >= CLEAR or dt >= b,
			`MarketRoom: card s{i}'s price ({l}, {t} to {r}, {b}) is {t - db} px under its words ({dl}, {dt} to {dr}, {db})`
		)
		local pill = card:FindFirstChild("OddsButton", true) or card:FindFirstChild("Off", true)
		if short and pill then
			assert(
				not overlap(pill, card:FindFirstChild("Picture", true)),
				`MarketRoom: card s{i}'s odds or saving covers its picture`
			)
			assert(not overlap(pill, price), `MarketRoom: card s{i}'s odds touch its price`)
		end
	end
end

local function checkOdds(rows: number)
	h.UIShim.advance(0.5)
	local sheet = gui():FindFirstChild("OddsSheet", true)
	local list = sheet:FindFirstChild("Rows", true)
	local mark = sheet:FindFirstChild("MoreBelow", true)
	local _, top, _, bottom = edges(list)
	local whole = 0
	for i = 1, rows do
		local line = sheet:FindFirstChild(`Row{i}`, true)
		local _, t, _, b = edges(line)
		if t >= top - 0.5 and b <= bottom + 0.5 then
			whole += 1
		end
		if mark and mark.Visible then
			assert(
				not overlap(mark, line:FindFirstChild("Chance")),
				`MarketRoom: the more below mark covers row {i}'s percent`
			)
		end
	end
	assert(whole >= math.min(3, rows), `MarketRoom: only {whole} of {rows} odds rows show whole`)
end

return {
	scenes = {
		{
			"MarketRoom",
			function()
				market(PIECES)
				checkCards()
			end,
		},
		{
			"MarketRoomOdds",
			function()
				market(PIECES)
				showOdds("s1", #PETS)
				checkOdds(#PETS)
			end,
		},
		{
			"MarketRoomDecorAllBuilt",
			function()
				market(ALL_BUILT)
				showOdds("s2", 1)
				checkOdds(1)
			end,
		},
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
		h.flag("marketRoom", false)
	end,
}
