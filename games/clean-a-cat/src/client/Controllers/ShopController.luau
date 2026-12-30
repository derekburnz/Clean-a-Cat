--!strict
-- ShopController: the shop (UI/ShopWindow, issues 518 and 526), behind the switch passes. It draws the pass cards from
-- the price attributes PassService keeps on ReplicatedStorage (Passes.PRICE_PREFIX .. key, the real Robux price) and
-- the player's own pass attributes (Passes.ATTRIBUTE_PREFIX .. key), and sends RequestPass(key) when a price button
-- is pressed. The server checks the pass and opens Roblox's purchase prompt, which is the player's real confirm;
-- nothing here opens a prompt by itself. 3x Coins shows once 2x is owned (coinLadder) and a card on the launch sale
-- carries its struck regular price (launchSale); both redraw when their switch changes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AllPassesRules = require(Shared:WaitForChild("AllPassesRules"))
local BuilderGoneRules = require(Shared:WaitForChild("BuilderGoneRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local OwnPriceRules = require(Shared:WaitForChild("OwnPriceRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))
local ThankYouRules = require(Shared:WaitForChild("ThankYouRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local ShopController = {}

local player = Players.LocalPlayer

local function price(key: string): unknown
	return ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. key)
end

local function attribute(name: string): unknown
	return ReplicatedStorage:GetAttribute(name)
end

-- (ownPrice) the store's price of a pass, where price() gives what this player pays
local function storePrice(key: string): unknown
	return OwnPriceRules.store(attribute, Passes.PRICE_PREFIX .. key)
end

local function owns(key: string): boolean
	return player:GetAttribute(Passes.ATTRIBUTE_PREFIX .. key) == true
end

local crateWindow: any = nil -- CrateWindowController, for the store's crate cards
local thankYou: any = nil -- (thankYouItem, issue 2426) ThankYouController: the Thank You card's price and buy

local function productPrice(key: string): unknown
	return ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key)
end

-- (storeTabs) the crate rows only while the crate shop would show them (PolicyService allows paid random items)
local function crateRows(): { CrateViewRules.ShopRow }
	local allowed = LiveFlags.isOn(CrateViewRules.FLAG)
		and LiveFlags.isOn(CrateRules.FLAG)
		and LiveFlags.isOn(CrateRules.SHOP_FLAG)
		and player:GetAttribute(CrateRules.SHOP_ATTRIBUTE) == true
	return CrateViewRules.shopRows(CrateRules.SHOP_KIND, allowed, productPrice)
end

-- (storeTabs) the Starter Pack while its clock runs
local function starter(): { price: number?, name: string }?
	local ends = player:GetAttribute(StarterRules.ENDS_ATTRIBUTE)
	if
		not LiveFlags.isOn(StarterRules.FLAG)
		or type(ends) ~= "number"
		or ends <= Workspace:GetServerTimeNow()
	then
		return nil
	end
	return {
		price = StarterViewRules.packPrice(productPrice(StarterRules.PRODUCT)),
		name = StarterViewRules.TITLE,
	}
end

-- (passTabRests, issue 4804) whether the Shop shows the CatPass now, by the server's clock: a device's own can be wrong
local function passShown(): boolean
	return StoreTabRules.passShown(LiveFlags.isOn, CatPassRules.now())
end

-- (shopLook) the season's paid track in Robux, when Roblox's price is known
local function catPassPrice(): number?
	local season = CatPassRules.seasonAt(CatPassRules.now())
	local raw = if season then productPrice(season.product) else nil
	return if type(raw) == "number" and raw > 0 then math.floor(raw) else nil
end

-- (thankYouItem) the Thank You item's price while its switch is on and Roblox's price is known, else nil (no card)
local function thankYouPrice(): number?
	local price: unknown = if thankYou then thankYou.price() else nil
	return if type(price) == "number" then price else nil
end

-- (allPasses, issue 2475) Every Pass's card from the same attributes the pass cards read; the server checks the
-- saving again before any prompt (PassService.allValue)
local function everyPass(): AllPassesRules.Card?
	return AllPassesRules.card(
		Passes.KEYS,
		function(key: string): boolean
			return Passes.id(key) ~= nil
		end,
		owns,
		LiveFlags.isOn,
		function(key: string): number?
			local robux = price(key)
			return if type(robux) == "number" and robux > 0 then robux else nil
		end,
		owns(AllPassesRules.KEY),
		function(key: string): number?
			local robux = storePrice(key)
			return if type(robux) == "number" and robux > 0 then robux else nil
		end
	)
end

-- (looksPacks, issue 2361) each pack's price (when Roblox's is known) and whether this player owns it; none with the
-- switch off
local function packs(): { { key: string, price: number?, owned: boolean } }
	local out: { { key: string, price: number?, owned: boolean } } = {}
	if not LiveFlags.isOn(LooksPackRules.FLAG) then
		return out
	end
	for _, key in LooksPackRules.KEYS do
		if not LooksPackRules.selling(key, LiveFlags.isOn) then
			continue -- (accessoryPacks) a pack with its own switch shows only while that one is on
		end
		local raw = productPrice(key)
		table.insert(out, {
			key = key,
			price = if type(raw) == "number" and raw > 0 then math.floor(raw) else nil,
			owned = player:GetAttribute(LooksPackRules.ATTRIBUTE_PREFIX .. key) == true,
		})
	end
	return out
end

local function refreshStore()
	UI.setStore(
		crateRows(),
		starter(),
		passShown(),
		catPassPrice(),
		thankYouPrice(),
		everyPass(),
		packs()
	)
end

-- (passTabRests) the CatPass tab goes and comes in a game that is open when a season ends or starts
local function followSeason()
	local left = CatPassRules.untilChange(CatPassRules.now())
	if left then
		task.delay(left + 1, function()
			refreshStore()
			followSeason()
		end)
	end
end

local function refresh()
	UI.setShop(ShopViewRules.cards(price, owns, LiveFlags.isOn, storePrice))
	refreshStore()
end

function ShopController.Init(controllers: { [string]: any })
	crateWindow = controllers.CrateWindowController
	thankYou = controllers.ThankYouController
end

function ShopController.Start()
	UI.onShopBuy(function(key: string)
		local sold = Passes.INFO[key] ~= nil
			or (key == AllPassesRules.KEY and LiveFlags.isOn(AllPassesRules.FLAG)) -- (allPasses)
		if LiveFlags.isOn(Passes.FLAG) and sold and not owns(key) then
			Remotes.event("RequestPass"):FireServer(key)
		end
	end)
	-- (storeTabs) a crate card opens the crate window (its chances, then its buy row); the pack and the CatPass open
	-- their own windows
	UI.onStoreOther(function(kind: string, key: string)
		if not LiveFlags.isOn(StoreTabRules.FLAG) then
			return
		end
		local show: ((kind: string, shop: boolean?) -> boolean)? = if crateWindow
			then crateWindow.show
			else nil
		if kind == "crate" and show then
			show(CrateRules.SHOP_KIND, true)
		elseif kind == "starter" and starter() ~= nil then
			UI.open(StarterViewRules.WINDOW)
		elseif
			kind == StarterViewRules.BUY_KIND
			and LiveFlags.isOn(StarterViewRules.BUY_NOW_FLAG)
			and starter() ~= nil
		then
			-- (starterBuyNow, issue 4139) the card's price: the request Get pack sends. The server checks the offer
			-- and what is owned again and opens Roblox's prompt, the player's real confirm
			Remotes.event("RequestStarter"):FireServer()
		elseif kind == "catpass" and passShown() then
			UI.open("CatPass")
		elseif kind == "thankyou" and thankYou and thankYouPrice() ~= nil then
			thankYou.buy() -- the server opens Roblox's prompt, which is the player's real confirm
		elseif
			kind == "pack"
			and LiveFlags.isOn(LooksPackRules.FLAG)
			and LooksPackRules.packOf(key) ~= nil
			and player:GetAttribute(LooksPackRules.ATTRIBUTE_PREFIX .. key) ~= true
		then
			-- (looksPacks) the server checks again and opens Roblox's prompt, the player's real confirm
			Remotes.event(LooksPackRules.REMOTE):FireServer(key)
		end
	end)
	-- (codes) Redeem sends the typed text; the server alone checks it and answers with CodeResult
	UI.onRedeemCode(function(text: string)
		if LiveFlags.isOn(StoreTabRules.CODES_FLAG) and #text > 0 and #text <= 80 then
			Remotes.event("RedeemCode"):FireServer(text)
		end
	end)
	task.spawn(function()
		Remotes.event("CodeResult").OnClientEvent
			:Connect(function(ok: unknown, icon: unknown, raw: unknown, why: unknown, got: unknown)
				-- (codeRewards) short words only, as the server said; nil for anything else
				local function said(text: unknown): string?
					return if type(text) == "string"
							and #text > 0
							and #text <= 80
						then text
						else nil
				end
				local used: { { code: string, icon: string, amount: string?, name: string? } } = {}
				if type(raw) == "table" then
					for _, entry in raw :: { any } do
						if
							type(entry) == "table"
							and type(entry.code) == "string"
							and type(entry.icon) == "string"
						then
							table.insert(used, {
								code = entry.code,
								icon = entry.icon,
								amount = said(entry.amount),
								name = said(entry.name),
							})
						end
					end
				end
				UI.setCodes(
					if type(ok) == "boolean" then ok else nil,
					if type(icon) == "string" then icon else nil,
					used,
					-- (codeWhy) why a code paid nothing, as the server said; the page shows only the known ones
					if type(why) == "string" and #why <= 8 then why else nil,
					said(got)
				)
			end)
	end)
	for _, attribute in { StarterRules.ENDS_ATTRIBUTE, CrateRules.SHOP_ATTRIBUTE } do
		player:GetAttributeChangedSignal(attribute):Connect(refreshStore)
	end
	local priceKeys: { string } =
		{ StarterRules.PRODUCT, "CrateOne", "CrateFive", ThankYouRules.PRODUCT }
	for _, key in LooksPackRules.KEYS do -- (looksPacks) each pack's price and whether it is owned
		table.insert(priceKeys, key)
		player
			:GetAttributeChangedSignal(LooksPackRules.ATTRIBUTE_PREFIX .. key)
			:Connect(refreshStore)
	end
	for _, season in CatPassRules.SEASONS do
		table.insert(priceKeys, season.product)
	end
	for _, key in priceKeys do
		ReplicatedStorage:GetAttributeChangedSignal(Products.PRICE_PREFIX .. key)
			:Connect(refreshStore)
	end
	for _, flag in
		{
			StoreTabRules.FLAG,
			StoreTabRules.CATPASS_FLAG,
			StoreTabRules.REST_FLAG,
			StoreTabRules.LOOK_FLAG,
			StarterRules.FLAG,
			CrateRules.SHOP_FLAG,
			ThankYouRules.FLAG, -- the Thank You card shows only with it on
			LooksPackRules.FLAG, -- (looksPacks) the Packs tab
			LooksPackRules.ACCESSORY_FLAG, -- (accessoryPacks) the two accessory packs
			LooksPackRules.ACCESSORY_SHOWN_FLAG, -- (issue 3045) which also wait for petAccessories
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshStore)
	end
	for _, key in Passes.KEYS do
		ReplicatedStorage:GetAttributeChangedSignal(Passes.PRICE_PREFIX .. key):Connect(refresh)
		player:GetAttributeChangedSignal(Passes.ATTRIBUTE_PREFIX .. key):Connect(refresh)
	end
	-- (allPasses) Every Pass's price, the player's own Every Pass and the switches its saving reads
	ReplicatedStorage:GetAttributeChangedSignal(Passes.PRICE_PREFIX .. AllPassesRules.KEY)
		:Connect(refreshStore)
	player
		:GetAttributeChangedSignal(Passes.ATTRIBUTE_PREFIX .. AllPassesRules.KEY)
		:Connect(refreshStore)
	for _, flag in { AllPassesRules.FLAG, Passes.QUAD_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshStore)
	end
	for _, flag in
		{
			Passes.LADDER_FLAG,
			Passes.WAIT_FLAG,
			SaleRules.FLAG,
			BuilderGoneRules.FLAG, -- (builderGone, issue 4735) the Second Builder's card and its part of Every Pass go
			BuilderGoneRules.NEEDS,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	local saleLeft = SaleRules.untilEnd()
	if saleLeft then
		task.delay(saleLeft + 1, refresh) -- the sale tags go in a game that is open when it ends (issue 4389)
	end
	followSeason()
	refresh()
end

return ShopController
