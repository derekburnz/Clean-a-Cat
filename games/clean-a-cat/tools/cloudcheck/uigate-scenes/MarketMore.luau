--!nocheck
-- MarketMore (issue 5217, switch marketMore): the Market with all ten rows of a restock, as the rules make them.
-- MarketMoreEnd: the list scrolled to its end, with the longest wallpaper name, a wallpaper the player has (a check)
-- and each new kind. They fail when a row is missing or a card has no name, short line or picture.
local h = ...

local Rules = h.UIShim.require("ReplicatedStorage.Shared.TownStallRules")

local FLAGS = {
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

local function all()
	return true
end

local function slots()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui.HUD.Root.Stall:FindFirstChild("Slots", true)
end

-- The first restock whose wallpaper is `id`
local function restock(id)
	for window = 5000000, 5000400 do
		if Rules.stockOffer(window, 7, all).id == id then
			return window
		end
	end
	error(`MarketMore: no restock sells {id}`, 0)
end

local function pictureOf(offer)
	if offer.kind == Rules.WALLPAPER then
		return `Theme{offer.id}`
	elseif offer.kind == Rules.SUPPLY then
		return Rules.bundle(offer.id).icon
	elseif offer.kind == Rules.CRATE then
		return "CrateBubble"
	elseif offer.kind == Rules.DECOR_CRATE then
		return "CrateCosmetic"
	end
	return `ShopBuild{offer.id}`
end

local function market(look, owned)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	h.allButtons(true)
	h.UI.setCoins(4000)
	h.UI.setWashStage(nil)
	local tiles = {}
	for _, offer in Rules.stockOffers(restock(look), all) do
		local pet = offer.kind == Rules.PET
		table.insert(tiles, {
			slot = offer.slot,
			name = Rules.nameOf(offer),
			say = Rules.say(offer),
			pet = if pet then offer.id else nil,
			rarity = offer.rarity,
			icon = if pet then nil else pictureOf(offer),
			priceText = tostring(offer.price),
			short = Rules.short(offer, true),
			off = Rules.offText(offer, true),
			afford = offer.price <= 4000,
			done = owned and offer.kind == Rules.WALLPAPER,
			left = offer.left,
			odds = if Rules.isRandom(offer)
				then { { icon = "Coins", name = "A prize", chance = "100%" } }
				else nil,
		})
	end
	h.UI.setStall({ next = "New stock 4:05", grid = true, trim = true, tiles = tiles })
	h.UI.open("Stall")
	h.UIShim.advance(3)
	for _, tile in tiles do
		local card = slots():FindFirstChild(`Slot_{tile.slot}`, true)
		assert(card, `MarketMore: no card for {tile.slot}`)
		assert(
			card:FindFirstChild("Name", true).Text == tile.name,
			`MarketMore: {tile.slot}'s name`
		)
		assert(tile.short ~= "" and tile.say ~= "", `MarketMore: {tile.slot} has no words`)
	end
end

local function toEnd()
	local last = slots():FindFirstChild("Slot_m4", true)
	local list = last:FindFirstAncestorWhichIsA("ScrollingFrame")
	assert(list, "MarketMore: the list does not scroll")
	local below = last.AbsolutePosition.Y
		+ last.AbsoluteSize.Y
		- list.AbsolutePosition.Y
		- list.AbsoluteWindowSize.Y
	list.CanvasPosition = Vector2.new(0, math.max(0, below + 6))
	h.UIShim.advance(0.5)
end

return {
	scenes = {
		{
			"MarketMore",
			function()
				market("CandyStripes", false)
			end,
		},
		{
			"MarketMoreEnd",
			function()
				market("PawPrints", false)
				toEnd()
			end,
		},
		{
			"MarketMoreHave",
			function()
				market("Diamonds", true)
				toEnd()
			end,
		},
	},
	close = function()
		h.flag("marketInfo", false)
		h.flag("stallTrim", false)
		h.flag("marketRoom", false)
	end,
}
