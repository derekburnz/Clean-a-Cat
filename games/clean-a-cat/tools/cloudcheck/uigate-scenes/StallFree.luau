--!nocheck
-- StallFree (issue 4172, switch marketFree): the Market with a player's free first item ahead of the stock. Seven
-- cards: the free Wash Kit first (a gift and FREE on a green button, no coin price, no "% off!"), then the six stock
-- cards as on dev (stallTrim and marketRoom on). Fails when the free card is missing or not first, when it has no
-- name or short line, when it shows a coin price or a sure button, when its FREE button is under 44 px, pokes out of
-- its card or says nothing about being free, or when a stock card went missing behind it.
local h = ...

local PETS = {
	{ pet = "Clover", rarity = "Common", name = "Clover", chance = "42%" },
	{ pet = "Ooze", rarity = "Uncommon", name = "Ooze", chance = "28%" },
	{ pet = "Angler", rarity = "Rare", name = "Angler", chance = "18%" },
	{ pet = "Dragon", rarity = "Epic", name = "Dragon", chance = "9%" },
	{ pet = "Blaze", rarity = "Legendary", name = "Blaze", chance = "3%" },
}
local PIECES = {
	{ icon = "ShopBuildPottedPlants", name = "Potted Plants", chance = "50%" },
	{ icon = "ShopBuildRugSet", name = "Rug Set", chance = "50%" },
}

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function edges(piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return at.X, at.Y, at.X + size.X, at.Y + size.Y
end

local function free()
	h.flag("townStall", true)
	h.flag("stallStock", true)
	h.flag("stallTrim", true)
	h.flag("marketRoom", true)
	h.flag("marketFree", true)
	h.flag("phoneFill", true)
	h.flag("windowFit", true)
	h.flag("edgeRoom", true)
	h.flag("textSizeFit", true) -- as on dev and live
	h.flag("coinBand", true) -- the coin pill steps aside on a short phone, as on dev and live
	h.allButtons(true)
	h.UI.setCoins(0) -- a new player with no coins: the free card must still be takeable
	h.UI.setWashStage(nil)
	h.UI.setStall({
		next = "New stock 4:05",
		grid = true,
		trim = true,
		tiles = {
			{
				slot = "free",
				icon = "SupplyShampoo",
				priceText = "FREE",
				say = "Wash Kit: 25 Bubble Shampoo, 25 Speedy Soap",
				done = false,
				afford = true,
				name = "Wash Kit",
				short = "Coins and speed",
				left = 1,
				free = true,
			},
			{
				slot = "s1",
				icon = "CrateBubble",
				priceText = "3,000",
				say = "Bubble Crate",
				done = false,
				afford = false,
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
				afford = false,
				name = "Decor Crate",
				short = "Random decor",
				left = 1,
				odds = PIECES,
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
				afford = false,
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
				afford = false,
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
				done = false,
				afford = false,
				name = "Fish Tank",
				short = "+10% patience",
				left = 1,
			},
		},
	})
	h.UI.open("Stall")
	h.UIShim.advance(1.5) -- past the pop-in
	local g = gui()
	local card = g and g:FindFirstChild("Slot_free", true)
	assert(card, "StallFree: the free card is missing")
	assert(card.LayoutOrder == 1, "StallFree: the free card is not the first card")
	local name = card:FindFirstChild("Name", true)
	local does = card:FindFirstChild("Does", true)
	assert(name and name.Text ~= "", "StallFree: the free card has no name")
	assert(does and does.Text ~= "", "StallFree: the free card has no short line")
	assert(card:FindFirstChild("Price", true) == nil, "StallFree: the free card shows a coin price")
	assert(card:FindFirstChild("Sure", true) == nil, "StallFree: the free card asks twice")
	assert(card:FindFirstChild("Off", true) == nil, 'StallFree: the free card shows a "% off!"')
	local button = card:FindFirstChild("Free", true)
	assert(button, "StallFree: the free card has no FREE button")
	local said = button:GetAttribute("Says")
	assert(
		type(said) == "string" and string.find(string.lower(said), "free", 1, true),
		"StallFree: the FREE button does not say it is free"
	)
	local l, t, r, b = edges(button)
	local cl, ct, cr, cb = edges(card)
	assert(b - t >= 43.5, `StallFree: the FREE button is {b - t} px tall, under 44`)
	assert(r - l >= 43.5, `StallFree: the FREE button is {r - l} px wide, under 44`)
	assert(
		l >= cl - 0.5 and t >= ct - 0.5 and r <= cr + 0.5 and b <= cb + 0.5,
		"StallFree: the FREE button pokes out of its card"
	)
	for i = 1, 6 do
		assert(g:FindFirstChild(`Slot_s{i}`, true), `StallFree: stock card s{i} is missing`)
	end
end

return {
	scenes = {
		{
			"StallFree",
			free,
		},
	},
}
