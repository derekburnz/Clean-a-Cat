--!strict
-- CoinOfferController: the launch coin offer in the side ad spot (switch coinOffer, issue 1807; CoinOfferRules).
-- It reads what the Shop reads (the pass prices on ReplicatedStorage, the player's own pass attributes) and the
-- server's mark that the first session has settled, and gives the HUD's side card the offer to show: 2x Coins, then
-- 3x Coins once 2x is owned, then nothing. A tap on the card sends RequestPass(key), the same remote the Shop's
-- button sends: the server checks the switch, the pass and the ladder again and opens Roblox's own purchase prompt.
-- The "i" opens the Shop on that pass. Nothing opens by itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoinOfferRules = require(Shared:WaitForChild("CoinOfferRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnPriceRules = require(Shared:WaitForChild("OwnPriceRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local CoinOfferController = {}

local player = Players.LocalPlayer

local function price(key: string): unknown
	return ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. key)
end

-- (ownPrice) the store's price, where price() gives what this player pays
local function storePrice(key: string): unknown
	return OwnPriceRules.store(function(attribute: string): unknown
		return ReplicatedStorage:GetAttribute(attribute)
	end, Passes.PRICE_PREFIX .. key)
end

local function owns(key: string): boolean
	return player:GetAttribute(Passes.ATTRIBUTE_PREFIX .. key) == true
end

local function refresh()
	local on = CoinOfferRules.active(LiveFlags.isOn)
	local ready = player:GetAttribute(CoinOfferRules.READY_ATTRIBUTE) == true
	UI.setCoinOffer(on, CoinOfferRules.offer(price, owns, LiveFlags.isOn, ready, storePrice))
end

function CoinOfferController.Init(_controllers: { [string]: any }) end

function CoinOfferController.Start()
	UI.onCoinOffer(function(key: string)
		if CoinOfferRules.active(LiveFlags.isOn) and table.find(CoinOfferRules.RUNGS, key) then
			Remotes.event("RequestPass"):FireServer(key)
		end
	end, function(key: string)
		UI.open(ShopViewRules.WINDOW)
		UI.showShopTab("Boosts") -- issue 2738: on the coin passes' tab, not Featured
		UI.showShopInfo(key)
	end)
	for _, flag in
		{ CoinOfferRules.FLAG, Passes.FLAG, Passes.LADDER_FLAG, Passes.QUAD_FLAG, SaleRules.FLAG }
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	for _, key in CoinOfferRules.RUNGS do
		ReplicatedStorage:GetAttributeChangedSignal(Passes.PRICE_PREFIX .. key):Connect(refresh)
		player:GetAttributeChangedSignal(Passes.ATTRIBUTE_PREFIX .. key):Connect(refresh)
	end
	player:GetAttributeChangedSignal(CoinOfferRules.READY_ATTRIBUTE):Connect(refresh)
	local saleLeft = SaleRules.untilEnd()
	if saleLeft then
		task.delay(saleLeft + 1, refresh) -- the sale tags go in a game that is open when it ends (issue 4389)
	end
	refresh()
end

return CoinOfferController
