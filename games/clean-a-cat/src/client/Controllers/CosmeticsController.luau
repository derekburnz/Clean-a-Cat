--!strict
-- CosmeticsController: the Looks window on the client (switch cosmeticsMenu, issue 2195; CosmeticsViewRules). It
-- keeps what the server last said the player owns and has on (the PassWear remote, PassWearService) and the Player
-- attribute CollectionCount (switch collectionBonus, issue 2191), and sends a tap on a tile through the one wear path
-- there is (PassWearRules.REMOTE: a kind and an item, or "none"). The server puts on only what the save owns.
-- (signDecor, issue 2611) The spa name sign trims the player owns (the Player attributes SignDecorRules.OWNED_ATTRIBUTE
-- and ATTRIBUTE, SignDecorService) join the Spa looks tab after the looks that can be tapped, before the locked ones,
-- one tile each; a tap turns that trim on or off through SignDecorRules.REMOTE.
-- (patternLooks, issue 2997) With that switch on the pattern looks are listed too; a tap on a locked one sends its id
-- through PatternLookRules.REMOTE, and the server takes the coins and puts it on. (shortEvery, issue 4017) One the
-- wallet cannot buy yet is marked, so its price is red; it turns as the coins do.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CollectionRules = require(Shared:WaitForChild("CollectionRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShortLookRules = require(Shared:WaitForChild("ShortLookRules"))
local SignDecorRules = require(Shared:WaitForChild("SignDecorRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))
-- (equipNow, issue 4186) the Equip now button on a new look's pop up: it is told each wear state and sends its taps here
local EquipNow = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("EquipNow"))

local CosmeticsController = {}

local player = Players.LocalPlayer
local wear: PassWearRules.State? = nil -- as the server last sent it
local within = 0 -- (shortEvery) how many pattern looks the coins last drawn could buy

local function coinsNow(): number
	local raw = player:GetAttribute(Wallet.ATTRIBUTE)
	return if type(raw) == "number" then raw else 0
end

local function on(): boolean
	return LiveFlags.isOn(CosmeticsViewRules.FLAG) and LiveFlags.isOn(PassWearRules.FLAG)
end

-- (eventGacha, PR 2209) While the snow globe is on, a featured item's shard price (EventGachaRules.featuredPrice),
-- read where that module exists; nil with the switch off, so the bell prices show.
local function shardPrices(): ((id: string) -> number?)?
	if not LiveFlags.isOn(CosmeticsViewRules.GACHA_FLAG) then
		return nil
	end
	local module = Shared:FindFirstChild("EventGachaRules")
	local rules: { [string]: any } = if module and module:IsA("ModuleScript")
		then require(module) :: any
		else {}
	local featured: unknown = rules.featuredPrice
	return function(id: string): number?
		if type(featured) ~= "function" then
			return nil
		end
		local price: unknown = (featured :: (string) -> unknown)(id)
		return if type(price) == "number" then price else nil
	end
end

local function refresh()
	local collection = LiveFlags.isOn(CollectionRules.FLAG)
	local shards = shardPrices()
	local patterns = LiveFlags.isOn(PatternLookRules.FLAG)
	local crate = CosmeticCrateRules.on()
	local coins = coinsNow()
	within = PatternLookRules.within(coins)
	local tiles: { [string]: { CosmeticsViewRules.Tile } } = {}
	-- (petAccessories) the Accessories tab while that switch is on
	for _, tab in CosmeticsViewRules.tabsNow(LiveFlags.isOn(PassWearRules.ACCESSORY_FLAG)) do
		tiles[tab.kind] =
			CosmeticsViewRules.tabTiles(tab, wear, collection, shards, patterns, nil, crate)
		if LiveFlags.isOn(ShortLookRules.EVERY_FLAG) then
			CosmeticsViewRules.markShort(tiles[tab.kind], coins)
		end
	end
	if LiveFlags.isOn(SignDecorRules.FLAG) then
		local trims = SignDecorRules.tiles(
			SignDecorRules.parse(player:GetAttribute(SignDecorRules.OWNED_ATTRIBUTE)),
			SignDecorRules.parse(player:GetAttribute(SignDecorRules.ATTRIBUTE))
		)
		local looks: { CosmeticsViewRules.Tile } = tiles[PassWearRules.THEME] or {}
		local merged: { CosmeticsViewRules.Tile } = {}
		local placed = false
		for _, each in looks do
			if not placed and each.state == "locked" then
				placed = true
				table.move(trims, 1, #trims, #merged + 1, merged)
			end
			table.insert(merged, each)
		end
		if not placed then
			table.move(trims, 1, #trims, #merged + 1, merged)
		end
		tiles[PassWearRules.THEME] = merged
	end
	UI.setCosmetics({
		top = CosmeticsViewRules.top(
			collection,
			player:GetAttribute(CollectionRules.COUNT_ATTRIBUTE),
			wear
		),
		tiles = tiles,
	})
end

function CosmeticsController.Init(_controllers: { [string]: any }) end

function CosmeticsController.Start()
	Remotes.event(PassWearRules.STATE_REMOTE).OnClientEvent:Connect(function(raw: unknown)
		wear = if type(raw) == "table" then PassWearRules.cleanState(raw) else nil
		EquipNow.seen(wear) -- (equipNow) a look owned now and not before is new
		refresh()
	end)
	-- (equipNow) a tap on Equip now goes out through the one wear path, as a tap on the look's tile does
	EquipNow.onWear(function(kind: string, item: string)
		if on() and wear ~= nil and table.find(PassWearRules.KINDS, kind) then
			Remotes.event(PassWearRules.REMOTE):FireServer(kind, item)
		end
	end)
	UI.onCosmeticsWear(function(kind: string, item: string)
		if kind == PatternLookRules.BUY_KIND then
			if
				on()
				and LiveFlags.isOn(PatternLookRules.FLAG)
				and PatternLookRules.get(item) ~= nil
			then
				Remotes.event(PatternLookRules.REMOTE):FireServer(item)
			end
			return
		end
		local trim = SignDecorRules.trimOfKind(kind)
		if trim ~= nil then
			if on() and LiveFlags.isOn(SignDecorRules.FLAG) then
				Remotes.event(SignDecorRules.REMOTE):FireServer(trim, item ~= PassWearRules.NONE)
			end
			return
		end
		if on() and wear ~= nil and table.find(PassWearRules.KINDS, kind) then
			Remotes.event(PassWearRules.REMOTE):FireServer(kind, item)
		end
	end)
	player:GetAttributeChangedSignal(CollectionRules.COUNT_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(SignDecorRules.ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(SignDecorRules.OWNED_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(function()
		-- only when a price turns: every coin earned would draw an open window again
		if
			LiveFlags.isOn(ShortLookRules.EVERY_FLAG)
			and PatternLookRules.within(coinsNow()) ~= within
		then
			refresh()
		end
	end)
	for _, flag in
		{
			CosmeticsViewRules.FLAG,
			CollectionRules.FLAG,
			PassWearRules.FLAG,
			CosmeticsViewRules.GACHA_FLAG,
			SignDecorRules.FLAG,
			PatternLookRules.FLAG,
			PatternLookRules.MORE_FLAG,
			CosmeticCrateRules.FLAG,
			PassWearRules.ACCESSORY_FLAG, -- (petAccessories) the Accessories tab
			ShortLookRules.EVERY_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return CosmeticsController
