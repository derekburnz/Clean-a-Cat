--!strict
-- PurchaseService: the one owner of MarketplaceService.ProcessReceipt, Roblox's callback for developer products
-- (Robux buys a player can make again). Setting ProcessReceipt anywhere else would silently replace this one, so
-- every product goes through here. Products and their ids are in shared/Products.
--
--   PurchaseService.register(key, grant)   grant(player, save, receipt) changes the save and returns true once the
--                                          product is given; false (or an error) means "not yet", and Roblox asks
--                                          again later. It must check before it changes anything, and not yield
--   PurchaseService.prompt(player, key)    opens Roblox's purchase prompt; false when the product is not created or
--                                          its price is not known yet (the button should not have shown)
--   PurchaseService.priced(key)            true when the product is created and its price is known
--   PurchaseService.retire(key, gone, grant)   while gone() is true the product is not sold (no prompt, no price), and a
--                                          receipt that Roblox still sends goes to this grant instead (issue 4735)
--   PurchaseService.closed:Connect(fn)     fn(player, key, bought) when the player closes that prompt
--
-- (topSupporters, issue 2351) A granted receipt's Robux (CurrencySpent) go to SupporterService in the same write.
-- A receipt is granted once: its PurchaseId goes into save.receipts with the grant, and Roblox hears PurchaseGranted
-- only after a write that holds it has landed (DataService.saveAndConfirm). When anything is unsure the answer is
-- NotProcessedYet: the purchase stays open and Roblox sends it again when the player next joins; it is never lost
-- that way. A repeat of a receipt already in the save is answered from the save without granting again.
--
-- Owner test mode (switch ownerTest, issue 1397; OwnerTestRules): for a tester, prompt() runs the product's grant
-- at once with a TEST receipt, without Roblox's prompt or Robux. The TEST receipt is never stored in save.receipts,
-- nothing goes to purchase analytics, and `closed` fires as for a real buy.
--
-- Each product's price, set by the owner on Roblox, is read with GetProductInfo into the ReplicatedStorage attribute
-- Products.PRICE_PREFIX .. key, for the buttons. Not behind a switch itself: each product's own feature is, and a
-- product with id 0 (not created) can never be prompted.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OwnerTestRules = require(Shared:WaitForChild("OwnerTestRules"))
local PriceReadRules = require(Shared:WaitForChild("PriceReadRules"))
local Products = require(Shared:WaitForChild("Products"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local Signal = require(Shared:WaitForChild("Signal"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local LikeAskService = require(script.Parent:WaitForChild("LikeAskService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local OwnerTestService = require(script.Parent:WaitForChild("OwnerTestService"))
local ShopTrackService = require(script.Parent:WaitForChild("ShopTrackService"))
local SupporterService = require(script.Parent:WaitForChild("SupporterService"))

export type Grant = (player: Player, save: SaveSchema.Save, receipt: { [string]: any }) -> boolean

local SAVE_WAIT = 15 -- seconds a receipt waits for the player's save to load
local CONFIRM_WAIT = 20 -- seconds it waits for the write that holds the grant

local PurchaseService = {}

PurchaseService.closed = Signal.new() :: Signal.Signal<Player, string, boolean>

local grants: { [string]: Grant } = {}

function PurchaseService.register(key: string, grant: Grant)
	assert(Products.IDS[key] ~= nil, `PurchaseService: {key} is not in shared/Products`)
	assert(grants[key] == nil, `PurchaseService: {key} is registered twice`)
	grants[key] = grant
end

local retired: { [string]: { gone: () -> boolean, grant: Grant } } = {}

function PurchaseService.retire(key: string, gone: () -> boolean, grant: Grant)
	assert(Products.IDS[key] ~= nil, `PurchaseService: {key} is not in shared/Products`)
	retired[key] = { gone = gone, grant = grant }
end

local function isRetired(key: string): boolean
	local entry = retired[key]
	return entry ~= nil and entry.gone()
end

local function priceOf(key: string): number?
	local price = ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key)
	return if type(price) == "number" and price > 0 then price else nil
end

function PurchaseService.priced(key: string): boolean
	return Products.id(key) ~= nil and priceOf(key) ~= nil and not isRetired(key)
end

local testCount = 0

-- (ownerTest) Runs `key`'s grant for a tester at once. Its receipt is a TEST one and is never stored.
local function testGrant(player: Player, key: string, grant: Grant)
	local save = DataService.get(player)
	if save == nil then
		PurchaseService.closed:Fire(player, key, false)
		return
	end
	testCount += 1
	local receipt = OwnerTestRules.receipt(player.UserId, Products.id(key) or 0, testCount)
	local ok, granted = pcall(grant, player, save, receipt)
	if not ok then
		warn(`PurchaseService: test grant for {key} failed: {granted}`)
	end
	local done = ok and granted == true
	PurchaseService.closed:Fire(player, key, done)
	NetService.notice(
		player,
		if done then OwnerTestRules.notice(key) else `TEST: {key} could not be given now.`,
		if done then "info" else "warning"
	)
end

function PurchaseService.prompt(player: Player, key: string): boolean
	if isRetired(key) then
		return false
	end
	local grant = grants[key]
	if grant ~= nil and priceOf(key) ~= nil and OwnerTestService.isTester(player) then
		-- after this call returns, as Roblox's prompt would, so the caller has set what it waits on
		task.defer(testGrant, player, key, grant)
		return true
	end
	local id = Products.id(key)
	if id == nil or priceOf(key) == nil or grant == nil then
		return false
	end
	local ok, err = pcall(function()
		MarketplaceService:PromptProductPurchase(player, id)
	end)
	if not ok then
		warn(`PurchaseService: prompt for {key} failed: {err}`)
		return false
	end
	ShopTrackService.purchase(player, key, "prompt")
	return true
end

local function waitForSave(player: Player): SaveSchema.Save?
	local deadline = os.clock() + SAVE_WAIT
	local save = DataService.get(player)
	while save == nil and player.Parent == Players and os.clock() < deadline do
		task.wait(0.5)
		save = DataService.get(player)
	end
	return save
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local productId = receipt.ProductId
	local key = if type(productId) == "number" then Products.keyOf(productId) else nil
	local grant = if key then grants[key] else nil
	if key == nil or grant == nil then
		warn(`PurchaseService: no grant for product {productId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- sent again when they next join
	end
	local save = waitForSave(player)
	if save == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receipt.PurchaseId)
	if OwnerTestRules.isTest(purchaseId) then
		-- only testGrant makes these; one from Roblox would be wrong, so it is never granted (ownerTest)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(save.receipts, purchaseId) == nil then
		if isRetired(key) then
			grant = retired[key].grant
		end
		local ok, granted = pcall(grant, player, save, receipt)
		if not ok or granted ~= true then
			if not ok then
				warn(`PurchaseService: grant for {key} failed: {granted}`)
			end
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(save.receipts, purchaseId)
		while #save.receipts > SaveSchema.RECEIPTS_KEPT do
			table.remove(save.receipts, 1)
		end
		if receipt.CurrencyType == Enum.CurrencyType.Robux then
			-- (topSupporters) Roblox's own number, in the same write as the receipt, so it is counted once
			SupporterService.count(player, save, receipt.CurrencySpent)
		end
		ShopTrackService.purchase(player, key, "granted")
		LikeAskService.moment(player, "purchase") -- (likeAsk) two minutes later, off the purchase screen
	end
	local stored = DataService.saveAndConfirm(player, function(saved)
		local receipts = saved.receipts
		return type(receipts) == "table" and table.find(receipts, purchaseId) ~= nil
	end, CONFIRM_WAIT)
	return if stored
		then Enum.ProductPurchaseDecision.PurchaseGranted
		else Enum.ProductPurchaseDecision.NotProcessedYet
end

local priceWarned: { [string]: boolean } = {}
local priceReadAt: { [string]: number } = {} -- os.clock() of each price's last good read

-- Reads every created product's price into its attribute, then again every ten minutes, so a price changed on
-- Roblox shows in a server that is already running (issue 4396). One Roblox does not give is asked for again each
-- minute, and the last known price stays meanwhile.
local function readPrices()
	while true do
		for key in Products.IDS do
			local id = Products.priceId(key) -- the dev ids in a local Studio copy, so prices show (issue 1147)
			if id == nil or not PriceReadRules.due(priceReadAt[key], os.clock()) then
				continue
			end
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Product)
			end)
			local price = if ok and type(info) == "table" then (info :: any).PriceInRobux else nil
			if type(price) == "number" and price > 0 then
				priceReadAt[key] = os.clock()
				ReplicatedStorage:SetAttribute(Products.PRICE_PREFIX .. key, price)
			elseif priceOf(key) == nil then
				if not priceWarned[key] then
					-- once per key, so a dev server's console (F9, Server) names why a price is missing (issue 1080)
					priceWarned[key] = true
					warn(
						`[PurchaseService] no price yet for {key} ({id}): {if ok
							then "no PriceInRobux"
							else tostring(info)}`
					)
				end
			end
		end
		task.wait(PriceReadRules.RETRY)
	end
end

function PurchaseService.Init(_services: { [string]: any }) end

function PurchaseService.Start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptProductPurchaseFinished:Connect(
		function(userId: number, productId: number, bought: boolean)
			local player = Players:GetPlayerByUserId(userId)
			local key = Products.keyOf(productId)
			if player == nil or key == nil then
				return
			end
			if not bought then
				ShopTrackService.purchase(player, key, "cancelled")
				LikeAskService.bad(player)
			end
			PurchaseService.closed:Fire(player, key, bought)
		end
	)
	task.spawn(readPrices)
end

return PurchaseService
