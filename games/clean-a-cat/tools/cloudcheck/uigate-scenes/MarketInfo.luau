--!nocheck
-- MarketInfo (issue 5216, switch marketInfo): the Market with no Odds button on a card. Fails when a card has one, or
-- when the one "Crate info" button in the top line is missing, under 44 px, off the window, or over the countdown.
-- MarketInfoOpen, MarketInfoSecond: the odds list it opens, with a tab for each crate in stock; they fail when a tab
-- is missing or cut, or a prize has no percent. MarketInfoOne: one crate in stock, so its name stands as the title.
-- MarketInfoNone: a player who may not buy random items has no crate in stock, and no button.
local h = ...

local PETS = {
	{ pet = "Clover", rarity = "Common", name = "Clover", chance = "42%" },
	{ pet = "Ooze", rarity = "Uncommon", name = "Ooze", chance = "28%" },
	{ pet = "Angler", rarity = "Rare", name = "Angler", chance = "18%" },
	{ pet = "Dragon", rarity = "Epic", name = "Dragon", chance = "9%" },
	{ pet = "Blaze", rarity = "Legendary", name = "Blaze", chance = "3%" },
}
local LOOKS = {
	{ icon = "BellsSantaHat", rarity = "Rare", name = "Santa hat", chance = "35%" },
	{ icon = "BellsWreath", rarity = "Rare", name = "Wreath", chance = "35%" },
	{ icon = "BellsElfHat", rarity = "Epic", name = "Elf hat", chance = "24%" },
	{ icon = "Star", rarity = "Legendary", name = "Big star", chance = "6%" },
}

local function sold(slot, name, icon, price, short, more)
	local t = {
		slot = slot,
		name = name,
		say = name,
		icon = icon,
		priceText = price,
		short = short,
		afford = true,
		done = false,
		left = 2,
	}
	for key, value in more or {} do
		t[key] = value
	end
	return t
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui.HUD.Root.Stall:FindFirstChild(name, true)
end

local function edges(piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return at.X, at.Y, at.X + size.X, at.Y + size.Y
end

local function market(crates)
	for _, flag in
		{
			"townStall",
			"stallStock",
			"stallTrim",
			"marketRoom",
			"marketInfo",
			"phoneFill",
			"windowFit",
			"edgeRoom",
			"textSizeFit",
			"coinBand",
		}
	do
		h.flag(flag, true)
	end
	h.allButtons(true)
	h.UI.setCoins(4000)
	h.UI.setWashStage(nil)
	local tiles = {}
	if crates >= 1 then
		table.insert(
			tiles,
			sold("s1", "Bubble Crate", "CrateBubble", "3,000", "Random pet", { odds = PETS })
		)
	end
	if crates >= 2 then
		table.insert(
			tiles,
			sold("s2", "Cosmetic Crate", "CrateCosmetic", "2,500", "Random look", { odds = LOOKS })
		)
	end
	table.insert(
		tiles,
		sold("s3", "Angler", nil, "12,000", "+20% tips", { pet = "Angler", rarity = "Rare" })
	)
	table.insert(
		tiles,
		sold("s4", "Spa Kit", "SupplyRibbon", "1,500", "Every supply", { off = "19% off!" })
	)
	table.insert(
		tiles,
		sold("s5", "Lucky Kit", "SupplyBomb", "1,500", "Rare cats and bows", { off = "28% off!" })
	)
	table.insert(tiles, sold("s6", "Fish Tank", "ShopBuildFishTank", "3,000", "+10% patience"))
	h.UI.setStall({ next = "New stock 4:05", grid = true, trim = true, tiles = tiles })
	h.UI.open("Stall")
	h.UIShim.advance(3)
	assert(find("OddsButton") == nil, "MarketInfo: a card still has an Odds button")
end

local function button()
	local info = find("InfoButton")
	assert(info, "MarketInfo: no Crate info button")
	local l, t, r, b = edges(info)
	assert(r - l >= 43.5 and b - t >= 43.5, `MarketInfo: the button is {r - l} x {b - t} px`)
	local _, _, wordsRight = edges(find("Next"):FindFirstChild("Words"))
	assert(l >= wordsRight + 4, `MarketInfo: the button is {l - wordsRight} px from the countdown`)
	local _, _, right = edges(find("Slots"))
	assert(r <= right + 0.5, "MarketInfo: the button passes the list's edge")
	local cl, _, _, cb = edges(find("Close"))
	assert(r <= cl or t >= cb, "MarketInfo: the button's tap area lies under the window's X")
end

local function open(slot, rows, tabs)
	local StallCard = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.StallCard")
	StallCard.showOdds(slot)
	h.UIShim.advance(0.5)
	local sheet = find("OddsSheet")
	assert(sheet, "MarketInfo: the button opens no odds list")
	for i, row in rows do
		local chance = sheet:FindFirstChild(`Row{i}`, true):FindFirstChild("Chance")
		assert(chance.Text == row.chance, `MarketInfo: prize {i} shows {chance.Text}`)
	end
	local _, _, right = edges(sheet)
	for _, name in tabs do
		local tab = sheet:FindFirstChild(`Tab_{name}`, true)
		assert(tab, `MarketInfo: no tab for {name}`)
		local _, _, r = edges(tab)
		assert(r <= right + 0.5, `MarketInfo: the tab for {name} passes the list's edge`)
	end
	assert((sheet:FindFirstChild("Title", true) == nil) == (#tabs > 0), "MarketInfo: wrong title")
end

return {
	scenes = {
		{
			"MarketInfo",
			function()
				market(2)
				button()
			end,
		},
		{
			"MarketInfoOpen",
			function()
				market(2)
				open("s1", PETS, { "s1", "s2" })
			end,
		},
		{
			"MarketInfoSecond",
			function()
				market(2)
				open("s2", LOOKS, { "s1", "s2" })
			end,
		},
		{
			"MarketInfoOne",
			function()
				market(1)
				button()
				open("s1", PETS, {})
			end,
		},
		{
			"MarketInfoNone",
			function()
				market(0)
				assert(find("InfoButton") == nil, "MarketInfo: a button with no crate in stock")
			end,
		},
	},
	close = function()
		h.flag("marketInfo", false)
		h.flag("stallTrim", false)
		h.flag("marketRoom", false)
	end,
}
