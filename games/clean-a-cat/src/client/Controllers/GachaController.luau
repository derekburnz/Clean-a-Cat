--!strict
-- GachaController: the snow globe rolls on the client (switch eventGacha, issue 2194; GachaViewRules). It feeds the
-- Snow Globe window from the EventGacha remote (rolls, sure in N, shards, whether Robux rolls show, the last results),
-- the BellItems remote (the items owned), the Player attribute Bells and the Robux prices PurchaseService reads into
-- ReplicatedStorage. It sends RollEventGacha(size), BuyGachaShardItem(id) and RequestBuyGachaRoll(size); the server
-- checks each, and the window changes only when its answer comes back. (globeOpen, issue 3588) A roll's results also
-- play the opening pop-up (UI/GlobeOpen).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellViewRules = require(Shared:WaitForChild("BellViewRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local EventGachaRules = require(Shared:WaitForChild("EventGachaRules"))
local GachaViewRules = require(Shared:WaitForChild("GachaViewRules"))
local GlobeOpenRules = require(Shared:WaitForChild("GlobeOpenRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local GlobeOpen = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("GlobeOpen"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local GachaController = {}

local player = Players.LocalPlayer
local owned: { string } = {}
local gacha: { [string]: any }? = nil
local results: { GachaViewRules.Shown } = {}

-- The Robux price by roll size, or nil while Robux rolls are not shown or any price is missing.
local function prices(): { [number]: number }?
	if gacha == nil or gacha.robux ~= true then
		return nil
	end
	local out: { [number]: number } = {}
	for size, key in EventGachaRules.PRODUCTS do
		local price = ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key)
		if type(price) ~= "number" or price <= 0 then
			return nil
		end
		out[size] = price
	end
	return out
end

local function open(): boolean
	return LiveFlags.isOn(GachaViewRules.FLAG) and gacha ~= nil and gacha.open == true
end

local function refresh()
	local now: { [string]: any } = gacha or {}
	local bells = player:GetAttribute(ChristmasRules.BELLS_ATTRIBUTE)
	UI.setGacha(open(), {
		bells = BellViewRules.format(bells),
		sure = GachaViewRules.sureText(now.sureIn),
		shards = BellViewRules.format(now.shards),
		rolls = GachaViewRules.rolls(bells, prices(), now.free),
		freeWaiting = if type(now.free) == "number" then now.free else 0, -- (globeGift) the booth's red "!"
		featured = GachaViewRules.featured(owned, now.shards),
		results = results,
	})
end

function GachaController.Init(_controllers: { [string]: any }) end

function GachaController.Start()
	UI.onGachaRoll(function(size: number)
		if open() and EventGachaRules.size(size) then
			Remotes.event("RollEventGacha"):FireServer(size)
		end
	end)
	UI.onGachaRobux(function(size: number)
		if open() and gacha and gacha.robux == true and EventGachaRules.size(size) then
			Remotes.event("RequestBuyGachaRoll"):FireServer(size)
		end
	end)
	UI.onGachaShardBuy(function(id: string)
		if open() and EventGachaRules.featuredPrice(id) then
			Remotes.event("BuyGachaShardItem"):FireServer(id)
		end
	end)
	Remotes.event("EventGacha").OnClientEvent:Connect(function(raw: unknown)
		gacha = if type(raw) == "table" then raw :: any else nil
		if gacha and gacha.results ~= nil then
			results = GachaViewRules.results(gacha.results)
			-- (globeOpen, issue 3588) a roll just came back: the opening shows what it gave, item by item
			if #results > 0 and LiveFlags.isOn(GlobeOpenRules.FLAG) then
				GlobeOpen.play(results)
			end
		end
		refresh()
	end)
	Remotes.event("BellItems").OnClientEvent:Connect(function(raw: unknown)
		owned = BellViewRules.cleanOwned(raw)
		refresh()
	end)
	player:GetAttributeChangedSignal(ChristmasRules.BELLS_ATTRIBUTE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GachaViewRules.FLAG)
		:Connect(refresh)
	for _, key in EventGachaRules.PRODUCTS do
		ReplicatedStorage:GetAttributeChangedSignal(Products.PRICE_PREFIX .. key):Connect(refresh)
	end
	refresh()
end

return GachaController
