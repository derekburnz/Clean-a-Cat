--!nocheck
-- TripleWait (issue 4301, switches tripleWait and strikeClear): the Shop's Passes tab with no 3x Coins card and no gap
-- before 2x is owned, 3x beside the owned 2x after it is bought with the window open, and the crossed out prices.
local h = ...

local Passes = h.UIShim.require("ReplicatedStorage.Shared.Passes")
local ShopViewRules = h.UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
local PRICES = {
	DoubleCoins = 5,
	TripleCoins = 20,
	QuadCoins = 50,
	SecondBuilder = 149,
	GoldenSponge = 25,
	Lou = 149,
	SecondPetSlot = 99,
}
local USED = {
	"shopLook",
	"passGrid",
	"redStrike",
	"launchSale",
	"coinLadder",
	"coinSideBySide",
	"quadCoins",
	"tripleWait",
	"strikeClear",
}

local function cards(owned)
	local list = ShopViewRules.cards(function(key)
		return PRICES[key]
	end, function(key)
		return owned[key] == true
	end, function(flag)
		return flag == Passes.FLAG or table.find(USED, flag) ~= nil
	end)
	h.UI.setShop(list)
	return list
end

local function find(list, key)
	for _, card in list do
		if card.key == key then
			return card
		end
	end
	return nil
end

local function open()
	h.storeTabsState(false)
	for _, name in USED do
		h.flag(name, true)
	end
	h.UI.setStore({}, nil, true, 299, 25, nil)
	assert(find(cards({}), "TripleCoins") == nil, "3x Coins shows before 2x is owned")
	h.UI.open("Shop")
	h.UI.showShopTab("Passes")
end

return {
	scenes = {
		{ "TripleWait", open },
		{
			"TripleWaitBought",
			function()
				open()
				local triple = find(cards({ DoubleCoins = true }), "TripleCoins")
				assert(triple and not triple.locked, "3x Coins is not for sale after 2x is bought")
			end,
		},
	},
	close = function()
		for _, name in USED do
			h.flag(name, false)
		end
	end,
}
