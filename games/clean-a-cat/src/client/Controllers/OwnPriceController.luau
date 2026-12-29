--!strict
-- OwnPriceController (switch ownPrice, issue 5146; the rules are in shared/OwnPriceRules): asks Roblox, from this
-- client, what each pass and product costs this player, one at a time with a rest between, and puts the answer over the
-- server's price attribute here. A read that fails leaves the server's price and is tried again a minute later. A new
-- price from the server takes its place at once, until this player's own is read again. With the switch off nothing is
-- asked and the server's prices stand.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AllPassesRules = require(Shared:WaitForChild("AllPassesRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnPriceRules = require(Shared:WaitForChild("OwnPriceRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local PriceReadRules = require(Shared:WaitForChild("PriceReadRules"))
local Products = require(Shared:WaitForChild("Products"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local OwnPriceController = {}

type Item = { attribute: string, id: number, kind: Enum.InfoType }
local items: { Item } = {} -- the passes first: they are at the top of the Shop
local together: { [string]: boolean } = {}
local server: { [string]: number } = {}
local own: { [string]: number } = {}
local wrote: { [string]: number } = {} -- what this controller last put in each attribute
local dueAt: { [string]: number } = {}
local running = false

local function on(): boolean
	return LiveFlags.isOn(OwnPriceRules.FLAG)
end

local function apply()
	for attribute, price in OwnPriceRules.shown(server, own, together) do
		-- the server's price first: a screen draws again as the shown one changes, and reads both
		ReplicatedStorage:SetAttribute(
			OwnPriceRules.BASE .. attribute,
			if price ~= server[attribute] then server[attribute] else nil
		)
		wrote[attribute] = price
		if ReplicatedStorage:GetAttribute(attribute) ~= price then
			ReplicatedStorage:SetAttribute(attribute, price)
		end
	end
end

-- The attribute changed: by the server, unless it is what was written here.
local function hear(attribute: string)
	local price = ReplicatedStorage:GetAttribute(attribute)
	if type(price) ~= "number" or price == wrote[attribute] then
		return
	end
	server[attribute], own[attribute], dueAt[attribute] = price, nil, nil
	apply()
end

local function readAll()
	for _, item in items do
		local attribute = item.attribute
		local asked = server[attribute]
		if asked == nil or os.clock() < (dueAt[attribute] or 0) then
			continue
		end
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(item.id, item.kind)
		end)
		if not on() then
			return
		end
		if server[attribute] == asked then -- else the server's price changed meanwhile: it is asked again
			local price = if ok then OwnPriceRules.read(info) else nil
			own[attribute] = price or own[attribute]
			dueAt[attribute] = os.clock()
				+ (if price then PriceReadRules.AGAIN else PriceReadRules.RETRY)
			apply()
		end
		task.wait(OwnPriceRules.REST)
	end
end

local function follow()
	if not on() then
		table.clear(own)
		table.clear(dueAt)
		apply()
	elseif not running then
		running = true
		task.spawn(function()
			while on() do
				readAll()
				task.wait(OwnPriceRules.LOOK)
			end
			running = false
		end)
	end
end

-- Reads the own price of each of `grouped`, which change together, and of each of `alone` (the UI gate gives its own).
function OwnPriceController.watch(grouped: { Item }, alone: { Item })
	for _, item in grouped do
		together[item.attribute] = true
	end
	for _, list in { grouped, alone } do
		for _, item in list do
			local attribute = item.attribute
			table.insert(items, item)
			ReplicatedStorage:GetAttributeChangedSignal(attribute):Connect(function()
				hear(attribute)
			end)
			hear(attribute)
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. OwnPriceRules.FLAG)
		:Connect(follow)
	follow()
end

function OwnPriceController.Start()
	local passes: { Item }, products: { Item } = {}, {}
	local function add(list: { Item }, attribute: string, id: number?, kind: Enum.InfoType)
		if id then
			table.insert(list, { attribute = attribute, id = id, kind = kind })
		end
	end
	for _, key in Passes.KEYS do
		add(passes, Passes.PRICE_PREFIX .. key, Passes.priceId(key), Enum.InfoType.GamePass)
	end
	local every = Passes.PRICE_PREFIX .. AllPassesRules.KEY
	add(passes, every, AllPassesRules.priceId(), Enum.InfoType.GamePass)
	for key in Products.PRICE_IDS do
		-- the Starter Pack's saving adds up its passes' prices
		local list = if key == StarterRules.PRODUCT then passes else products
		add(list, Products.PRICE_PREFIX .. key, Products.priceId(key), Enum.InfoType.Product)
	end
	OwnPriceController.watch(passes, products)
end

return OwnPriceController
