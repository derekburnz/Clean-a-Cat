--!nocheck
-- OwnPrice (issue 5146, switch ownPrice): the real controllers with a stand-in for Roblox's answer. Fails when a Shop
-- card does not show this player's own price, when the sale's percent or struck price changes with it, when a failed
-- read loses the server's price, when prices are asked for all at once, or when the switch off does not put them back.
local h = ...

local storage = game:GetService("ReplicatedStorage")
local Passes = h.UIShim.require("ReplicatedStorage.Shared.Passes")
local OwnPriceRules = h.UIShim.require("ReplicatedStorage.Shared.OwnPriceRules")
local ShopViewRules = h.UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
local CONTROLLER = "StarterPlayer.StarterPlayerScripts.Client.Controllers.OwnPriceController"
local STORE = { DoubleCoins = 5, GoldenSponge = 25, Lou = 99, SecondPetSlot = 99 }

local before: { [string]: any }? = nil
local answer: any = nil -- what Roblox says to a read; nil outside this scene
local asked = 0

local function fail(why: string)
	error(`OwnPrice: {why}`, 0)
end

local function get(name: string): any
	return storage:GetAttribute(name)
end

local function cards(): any
	return ShopViewRules.cards(function(key)
		return get(Passes.PRICE_PREFIX .. key)
	end, function()
		return false
	end, function(name)
		return name == "passes" or name == "launchSale"
	end, function(key)
		return OwnPriceRules.store(get, Passes.PRICE_PREFIX .. key)
	end)
end

return {
	scenes = {
		{
			"OwnPriceShop",
			function()
				before = {}
				for _, key in Passes.KEYS do
					local name = Passes.PRICE_PREFIX .. key
					before[name] = get(name) or false
					storage:SetAttribute(name, STORE[key])
				end
				local own = { 3, 17, 70, 70 } -- what this player pays, by the ids below
				local items = {}
				for index, key in { "DoubleCoins", "GoldenSponge", "Lou", "SecondPetSlot" } do
					table.insert(items, {
						attribute = Passes.PRICE_PREFIX .. key,
						id = index,
						kind = Enum.InfoType.GamePass,
					})
				end
				h.UIShim.classMethods.GetProductInfoAsync = {
					owners = { "MarketplaceService" },
					fn = function(_, id)
						asked += 1
						return if answer then answer(id) else error("no answer")
					end,
				}
				local Controller = h.UIShim.require(CONTROLLER)
				h.flag("ownPrice", true)
				answer = function(id)
					if id == 3 then
						error("HTTP 429")
					end
					return { PriceInRobux = own[id] }
				end
				Controller.watch(items, {})
				h.UIShim.advance(0.1)
				if asked > 1 then
					fail(`{asked} prices asked for at once`)
				end
				h.UIShim.advance(4)
				if get("PassPrice_DoubleCoins") ~= 5 or get("PassPrice_Lou") ~= 99 then
					fail("a price changed while one of those it is added up with was not in")
				end
				answer = function(id)
					return { PriceInRobux = own[id] }
				end
				h.UIShim.advance(70) -- the failed one is asked again
				local card = cards()[1]
				if card.price ~= 3 or card.was ~= 25 or card.off ~= "80% off" then
					fail(`2x says {card.price}, was {card.was}, {card.off} after {asked} reads`)
				end
				-- the store's price changes in a running game: it stands until this player's own is read again
				storage:SetAttribute("PassPrice_DoubleCoins", 25)
				if get("PassPrice_DoubleCoins") ~= 25 or cards()[1].was then
					fail("a new store price does not show")
				end
				h.UIShim.advance(5)
				if get("PassPrice_DoubleCoins") ~= 3 or cards()[1].was then
					fail("the own price is not read again after the store's changed")
				end
				storage:SetAttribute("PassPrice_DoubleCoins", 5)
				h.UIShim.advance(5)
				h.storeTabsState(false)
				h.flag("shopPage", true)
				h.UI.setShop(cards())
				h.UI.open("Shop")
				h.UIShim.advance(0.5)
				h.UI.showShopTab("Boosts")
				h.UIShim.advance(0.5)
				local found = false
				for _, piece in h.UIShim.playerGui:GetDescendants() do
					found = found or (piece:IsA("TextLabel") and piece.Text == "3 Robux")
				end
				if not found then
					fail("the Shop does not show 3 Robux")
				end
				storage:SetAttribute("LiveFlag_ownPrice", false)
				h.UIShim.advance(0.1)
				for key, price in STORE do
					local name = Passes.PRICE_PREFIX .. key
					if get(name) ~= price or get(OwnPriceRules.BASE .. name) ~= nil then
						fail(`{key} is {get(name)} with the switch off`)
					end
				end
				local was = asked
				h.UIShim.advance(70)
				if asked ~= was then
					fail("prices are asked for with the switch off")
				end
			end,
		},
	},
	close = function()
		if before then
			for name, value in before do
				storage:SetAttribute(name, value or nil)
			end
			before, answer = nil, nil
			h.flag("ownPrice", false)
			h.flag("shopPage", false)
			h.storeTabsState(false)
		end
	end,
}
