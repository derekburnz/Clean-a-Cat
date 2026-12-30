--!nocheck
-- ShelfWhole (issue 3874, switch shelfWhole): the Crates window opens with every picture already in. With the Pets
-- window open its cards are drawn before the tap; every picture in the window is in the kept-ready layer; a tap while
-- one is not ready keeps the Pets window up and opens once it is; a second open with the same crates shows the very
-- same cards at the same size; a new count draws them again.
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
	"shelfReady",
	"shelfShow",
	"shelfWhole",
}

local function cards(held)
	local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
	local DecorCrateRules = h.UIShim.require("ReplicatedStorage.Shared.DecorCrateRules")
	local out = CrateShelfRules.cards({
		counts = { normal = held, goldBubble = 1 },
		owned = { Clover = true },
		luck = { normal = 4 },
		canBuy = false,
		types = true,
		kinds = true,
		isOn = function()
			return true
		end,
	})
	table.insert(out, {
		kind = "decor",
		name = "Decor Crate",
		icon = "Crate",
		count = 1,
		top = DecorCrateRules.COLOURS.top,
		bottom = DecorCrateRules.COLOURS.bottom,
		does = "decor",
		doesIcon = "ShopBuildPottedPlants",
		doesText = "New decor",
		fromIcon = "TownPinStall",
		fromText = "Travelling Stall",
		pets = {},
		rare = "25%",
		rareLine = "Each 25%",
		canOpen = true,
		canBuy = false,
		gold = false,
		decor = DecorCrateRules.pieces({ "PottedPlants", "RugSet", "FishTank" }, function(id)
			return id ~= "RugSet"
		end),
	})
	return out
end

local function scene()
	for _, name in FLAGS do
		h.flag(name, true)
	end
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	h.UI.setCrateShelf(cards(3))
	h.UI.open("Pets")
	h.UIShim.advance(0.6)
	local window = gui:FindFirstChild("CrateShelf", true)
	local shelf = window:FindFirstChild("Shelf", true)
	assert(shelf, "ShelfWhole: the cards are not drawn while the Pets window is open")
	local warm = gui:FindFirstChild("CrateShelfWarm")
	assert(warm, "ShelfWhole: no pictures are kept ready while the Pets window is open")
	local ready = {}
	for _, label in warm:GetChildren() do
		ready[label.Image] = label
	end
	for _, piece in window:GetDescendants() do
		if piece:IsA("ImageLabel") and piece.Image ~= "" and shelf:IsAncestorOf(piece) then
			assert(ready[piece.Image], `ShelfWhole: {piece:GetFullName()} is not kept ready`)
		end
	end
	-- a picture still coming down holds the tap
	local late = warm:GetChildren()[1]
	late.IsLoaded = false
	h.UI.setCrateShelf(cards(3), true)
	h.UIShim.advance(0.1)
	assert(not h.UI.isOpen("CrateShelf"), "ShelfWhole: opened before its pictures were ready")
	assert(h.UI.isOpen("Pets"), "ShelfWhole: the Pets window went away while the tap waited")
	late.IsLoaded = true
	h.UIShim.advance(0.1)
	assert(h.UI.isOpen("CrateShelf"), "ShelfWhole: did not open once its pictures were ready")
	assert(
		window:FindFirstChild("Shelf", true) == shelf,
		"ShelfWhole: the open drew the cards again"
	)
	h.UIShim.advance(0.5)
	local size = shelf.AbsoluteSize
	-- shut and open again, the same crates
	h.UI.close("CrateShelf")
	h.UIShim.advance(0.3)
	assert(
		gui:FindFirstChild("CrateShelfWarm") == warm,
		"ShelfWhole: the pictures were dropped on close"
	)
	h.UI.setCrateShelf(cards(3), true)
	h.UIShim.advance(0.5)
	assert(
		window:FindFirstChild("Shelf", true) == shelf,
		"ShelfWhole: a reopen drew the cards again"
	)
	local now = shelf.AbsoluteSize
	assert(
		math.abs(now.X - size.X) < 1.5 and math.abs(now.Y - size.Y) < 1.5,
		`ShelfWhole: a reopen changed the shelf from {size} to {now}`
	)
	-- a crate opened: the count changes, so the cards are drawn again
	h.UI.setCrateShelf(cards(2))
	h.UIShim.advance(0.1)
	assert(window:FindFirstChild("Shelf", true) ~= shelf, "ShelfWhole: a new count was not drawn")
end

return {
	scenes = { { "ShelfWhole", scene } },
	close = function()
		h.UI.close("CrateShelf")
	end,
}
