--!nocheck
-- StallStock (issue 3576, switch stallStock): the Travelling Stall as a shop stock. Six cards in a grid of three: a
-- Bubble Crate with its chances strip and an "x2" count, the Decor Crate with its pieces' chances, a pet bought up (a
-- tick), two supply kits and a decor piece the coins do not cover (grey price), under the "New stock 4:05" line. Fails
-- when a card has no name or "what it does" line, or the crate cards have no chances. StallDecorAllBuilt (issue 3708):
-- the same stall for a player with every decor piece built, whose held Decor Crate pays coins: its card still shows
-- that outcome's chance.
local h = ...

local function odd(id: string, text: string)
	return { icon = `ShopBuild{id}`, text = text, say = `{id} {text}` }
end

local PIECES = {
	odd("PottedPlants", "25%"),
	odd("RugSet", "25%"),
	odd("BubbleWallpaper", "25%"),
	odd("FishTank", "25%"),
}
local ALL_BUILT = { { icon = "Coins", text = "100%", say = "1250 coins 100%" } }

local function stall(pool)
	h.flag("townStall", true)
	h.flag("stallStock", true)
	-- the coin pill steps aside for a tall window on a short phone, as it does on dev and live (the dev sizes run with
	-- it on already); without it the X of any window this tall stood on the pill at 667 x 375
	h.flag("coinBand", true)
	h.allButtons(true)
	h.UI.setCoins(4000)
	h.UI.setWashStage(nil)
	h.UI.setStall({
		next = "New stock 4:05",
		grid = true,
		tiles = {
			{
				slot = "s1",
				icon = "CrateBubble",
				priceText = "3,000",
				say = "Bubble Crate",
				done = false,
				afford = true,
				name = "Bubble Crate",
				does = "Open it for a pet helper",
				left = 2,
				crate = "normal",
			},
			{
				slot = "s2",
				icon = "Crate",
				priceText = "2,500",
				say = "Decor Crate",
				done = false,
				afford = true,
				name = "Decor Crate",
				does = "A surprise decor, built at once",
				left = 1,
				pool = pool,
				corner = "ShopBuildFishTank",
			},
			{
				slot = "s3",
				pet = "Clover",
				rarity = "Common",
				priceText = "2,000",
				say = "Clover, a Common pet",
				done = true,
				afford = true,
				name = "Clover",
				does = "Pet helper: +10% tips",
				left = 0,
			},
			{
				slot = "s4",
				icon = "SupplyShampoo",
				priceText = "1,500",
				say = "Wash Kit",
				done = false,
				afford = true,
				name = "Wash Kit",
				does = "More coins, quicker washes",
				extra = "20 Shampoo, 20 Soap",
				left = 3,
			},
			{
				slot = "s5",
				icon = "SupplyRibbon",
				priceText = "1,500",
				say = "Spa Kit",
				done = false,
				afford = true,
				name = "Spa Kit",
				does = "A bit of every supply",
				extra = "10 Shampoo, 10 Soap, 10 Ribbon, 1 Bomb",
				left = 1,
			},
			{
				slot = "s6",
				icon = "ShopBuildChandelier",
				priceText = "8,000",
				say = "Chandelier, built at once",
				done = false,
				afford = false,
				name = "Chandelier",
				does = "Built at once: Looks nice, +3% tips",
				left = 1,
			},
		},
	})
	h.UI.open("Stall")
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for i = 1, 6 do
		local card = gui and gui:FindFirstChild(`Slot_s{i}`, true)
		assert(card, `StallStock: card s{i} is missing`)
		local name = card:FindFirstChild("Name")
		local does = card:FindFirstChild("Does")
		assert(name and name.Text ~= "", `StallStock: card s{i} has no name`)
		assert(does and does.Text ~= "", `StallStock: card s{i} does not say what it is for`)
	end
	for _, i in { 1, 2 } do
		local card = gui:FindFirstChild(`Slot_s{i}`, true)
		local odds = card:FindFirstChild("Odds")
		assert(odds, `StallStock: crate card s{i} shows no chances`)
		local said = odds:GetAttribute("Says")
		assert(
			type(said) == "string" and string.find(said, "%", 1, true),
			`StallStock: crate card s{i} chances say no percent`
		)
	end
end

return {
	scenes = {
		{
			"StallStock",
			function()
				stall(PIECES)
			end,
		},
		{
			"StallDecorAllBuilt",
			function()
				stall(ALL_BUILT)
			end,
		},
	},
}
