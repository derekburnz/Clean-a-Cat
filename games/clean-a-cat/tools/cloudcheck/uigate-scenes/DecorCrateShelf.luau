--!nocheck
-- DecorCrateShelf (issue 3582, switch decorCrates): the Crates window with the Decor Crate's card last, two held, its
-- five pieces (one already built, faded with a tick) and "Each 25%" for the four still to get, an Open button and no
-- odds button. Fails when the card, its pieces or its Open button are missing.
local h = ...

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"decorCrates",
}

local function shelf()
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
	local DecorCrateRules = h.UIShim.require("ReplicatedStorage.Shared.DecorCrateRules")
	local cards = CrateShelfRules.cards({
		counts = { normal = 1 },
		owned = { Clover = true },
		luck = { normal = 4 },
		canBuy = false,
		types = true,
		kinds = true,
		isOn = function()
			return true
		end,
	})
	local pieces = DecorCrateRules.pieces(
		{ "PottedPlants", "RugSet", "BubbleWallpaper", "FishTank", "Chandelier" },
		function(id)
			return id ~= "RugSet"
		end
	)
	table.insert(cards, {
		kind = "decor",
		name = "Decor Crate",
		icon = "Crate",
		count = 2,
		top = DecorCrateRules.COLOURS.top,
		bottom = DecorCrateRules.COLOURS.bottom,
		does = "decor",
		doesIcon = "ShopBuildPottedPlants",
		doesText = "Builds a decor",
		fromIcon = "TownPinStall",
		fromText = "Travelling Stall",
		pets = {},
		rare = "25%",
		rareLine = "Each 25%",
		canOpen = true,
		canBuy = false,
		gold = false,
		decor = pieces,
	})
	h.UI.setCrateShelf(cards, true)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local card = gui and gui:FindFirstChild("Card_decor", true)
	assert(card, "DecorCrateShelf: the Decor Crate card is missing")
	assert(card:FindFirstChild("Decor_FishTank", true), "DecorCrateShelf: the pieces are missing")
	assert(card:FindFirstChild("Open", true), "DecorCrateShelf: no Open button")
	assert(
		card:FindFirstChild("Odds", true) == nil,
		"DecorCrateShelf: an odds button on the Decor Crate"
	)
end

return {
	scenes = {
		{ "DecorCrateShelf", shelf },
	},
	close = function()
		h.UI.close("CrateShelf")
	end,
}
