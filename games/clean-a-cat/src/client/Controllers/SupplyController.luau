--!strict
-- Switch spaSupplies (issue 1616, the UI half of spa supplies): feeds the Supplies window and asks the server.
--   * the uses held and the ready item come from Gameplay's Player attributes (SupplyRules.ATTRIBUTE and
--     READY_ATTRIBUTE), the coins from the wallet
--   * the Catnip Bubble Bomb's chances are the customer roll's own (CatRules.chancesAt at the spa's tier, the Spa
--     Sign's share and any rush), split among Rare and rarer as the server rolls a bomb (SpaService)
--   * Use and Buy fire RequestReadySupply and RequestBuySupply; the server checks every ask
-- Nothing opens by itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local DayRules = require(Shared:WaitForChild("DayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local SupplyViewRules = require(Shared:WaitForChild("SupplyViewRules"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local SupplyController = {}

local player = Players.LocalPlayer

local function on(): boolean
	return LiveFlags.isOn(SupplyRules.FLAG)
end

local function refresh()
	local held = SupplyRules.held(player:GetAttribute(SupplyRules.ATTRIBUTE))
	-- one name, or with supplyStack the ready mix joined by commas; the window takes the list either way
	local ready: { string } = if on()
		then SupplyRules.readyList(player:GetAttribute(SupplyRules.READY_ATTRIBUTE))
		else {}
	local tier = CatRules.cleanTier(player:GetAttribute(CatRules.TIER_ATTRIBUTE))
	local rarer = CatRules.cleanRarer(player:GetAttribute(CatRules.RARER_ATTRIBUTE))
	local rush = DayRules.rush(
		ReplicatedStorage:GetAttribute(DayRules.ATTRIBUTE),
		ReplicatedStorage:GetAttribute(CatRules.RUSH_ATTRIBUTE)
	)
	local odds = SupplyViewRules.bombOdds(CatRules.chancesAt(tier, rarer, rush))
	local rawCoins = player:GetAttribute(Wallet.ATTRIBUTE)
	local coins = if type(rawCoins) == "number" then rawCoins else 0
	-- (shampooFirst, issue 4700) the first pack's own price, as the server will take it
	local first: number? = if player:GetAttribute(SupplyRules.FIRST_ATTRIBUTE) == true
		then SupplyRules.firstPrice(coins)
		else nil
	UI.setSupplies(held, ready, odds, coins, first)
end

-- (recapShampoo, issue 5416) "Shampoo!" on the result card: the window's own Buy, with `place` for the count.
function SupplyController.buy(item: string, place: string)
	if on() then
		Remotes.event("RequestBuySupply"):FireServer(item, place)
	end
end

function SupplyController.Init(_controllers: { [string]: any }) end

function SupplyController.Start()
	UI.onSupplyReady(function(item: string?, isOn: boolean?)
		if on() then
			-- (supplyStack) `isOn` is that item's own tick; nil with the switch off
			Remotes.event("RequestReadySupply"):FireServer(item, isOn)
		end
	end)
	UI.onSupplyBuy(function(item: string)
		if on() then
			Remotes.event("RequestBuySupply"):FireServer(item)
		end
	end)
	for _, name in
		{
			SupplyRules.ATTRIBUTE,
			SupplyRules.READY_ATTRIBUTE,
			SupplyRules.FIRST_ATTRIBUTE,
			CatRules.TIER_ATTRIBUTE,
			CatRules.RARER_ATTRIBUTE,
			Wallet.ATTRIBUTE,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	for _, name in
		{
			DayRules.ATTRIBUTE,
			CatRules.RUSH_ATTRIBUTE,
			LiveFlags.ATTRIBUTE_PREFIX .. SupplyRules.FLAG,
			LiveFlags.ATTRIBUTE_PREFIX .. SupplyRules.STACK_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return SupplyController
