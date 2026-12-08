--!strict
-- TownStallService: the Travelling Stall's stock and buys (TownStallRules, issue 2050), behind townStall and only
-- while the town ring is placed (the stall's model stands on Bubble Square then; TownMapService places it).
--   BuyStallItem(slot, window)  one of TownStallRules.SLOTS, in the window the player's card shows. The server checks:
--                               switch and ring on, save loaded, the character within REACH of the stall, the window
--                               is the one running now (a card left open over a restock buys nothing), the slot sells
--                               something, not bought by this player this window, a decor piece not already theirs,
--                               and coins enough. Coins leave the save first; a give that fails puts them back.
--   StallStock(stock)           the stall for this player (TownStallRules.Stock), on join, after a buy, at each
--                               restock and when the switch or the ring changes.
-- Coins only, never Robux, nothing random: what each slot sells comes from the window's number on every server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local BuildService = require(script.Parent:WaitForChild("BuildService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local TownStallService = {}

local TICK_SECONDS = 20 -- how often the clock is looked at for a restock
local MAX_WINDOW = 2 ^ 31 -- a window number past any real clock

local function on(): boolean
	return LiveFlags.isOn(TownStallRules.FLAG) and SpaLayout.ring()
end

local function atStall(player: Player): boolean
	local spot = SpaLayout.townAttachment(TownStallRules.SPOT)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if spot == nil or not (root and root:IsA("BasePart")) then
		return false
	end
	return ((root :: BasePart).Position - spot.WorldPosition).Magnitude <= TownStallRules.REACH
end

-- Whether the offer is this player's to buy, coins aside: a decor piece must be one the stall may build for them.
local function isOpen(player: Player, offer: TownStallRules.Offer): boolean
	if offer.slot == TownStallRules.DECOR then
		return BuildService.canGiveBuilt(player, offer.id)
	end
	return true
end

local function send(player: Player)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local window = TownStallRules.window(os.time())
	local record = TownStallRules.clean(save.stall, window)
	local items: { TownStallRules.Item } = {}
	for _, offer in TownStallRules.offers(window, LiveFlags.isOn) do
		table.insert(items, {
			slot = offer.slot,
			id = offer.id,
			price = offer.price,
			rarity = offer.rarity,
			bought = table.find(record.bought, offer.slot) ~= nil,
			open = isOpen(player, offer),
		})
	end
	local stock: TownStallRules.Stock =
		{ window = window, nextAt = TownStallRules.nextAt(window), items = items }
	NetService.fire(player, TownStallRules.STOCK, stock)
end

local function sendAll()
	for _, player in Players:GetPlayers() do
		send(player)
	end
end

local function give(player: Player, offer: TownStallRules.Offer): boolean
	if offer.slot == TownStallRules.PET then
		return PetService.givePet(player, offer.id, 1)
	elseif offer.slot == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(offer.id)
		if bundle == nil then
			return false
		end
		local any = false
		for _, entry in bundle.uses do
			local added, coins = SupplyService.give(player, entry.item, entry.uses)
			any = any or added > 0 or coins > 0
		end
		return any
	elseif offer.slot == TownStallRules.DECOR then
		return BuildService.giveBuilt(player, offer.id)
	end
	return false
end

local function onBuy(player: Player, rawSlot: unknown, rawWindow: unknown)
	local slot = Guard.oneOf(rawSlot, TownStallRules.SLOTS)
	local asked = Guard.int(rawWindow, 0, MAX_WINDOW)
	if slot == nil or asked == nil or not on() then
		return
	end
	local window = TownStallRules.window(os.time())
	if asked ~= window then
		send(player) -- a restock came while the card was open: show the new stock instead
		return
	end
	local save = DataService.get(player)
	if save == nil or not atStall(player) then
		return
	end
	local offer = TownStallRules.offer(window, slot, LiveFlags.isOn)
	local record = TownStallRules.clean(save.stall, window)
	if offer == nil then
		return
	end
	if not TownStallRules.canBuy(true, offer, record, save.coins, isOpen(player, offer)) then
		send(player)
		return
	end
	-- coins leave the save first, so a failed give puts them back and nothing is paid twice
	local coins = save.coins
	save.coins = coins - offer.price
	if not give(player, offer) then
		save.coins = coins
		WalletService.show(player)
		send(player)
		return
	end
	table.insert(record.bought, slot)
	save.stall = record
	WalletService.show(player)
	Telemetry.economy(player, "coins", "sink", offer.price, save.coins, "Shop", `stall_{offer.id}`)
	Telemetry.event(player, "stall_bought", 1, { slot, offer.id })
	NetService.done(player, `{TownStallRules.say(offer)} is yours!`)
	send(player)
end

function TownStallService.Init(_services: { [string]: any }) end

function TownStallService.Start()
	NetService.on(TownStallRules.REMOTE, { perSecond = 1, burst = 2 }, onBuy)
	DataService.onLoaded:Connect(function(player: Player)
		send(player)
	end)
	local function later()
		task.defer(sendAll)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownStallRules.FLAG)
		:Connect(later)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.RING_ATTRIBUTE):Connect(later)
	task.spawn(function()
		local was = TownStallRules.window(os.time())
		while true do
			task.wait(TICK_SECONDS)
			local now = TownStallRules.window(os.time())
			if now ~= was then
				was = now
				sendAll() -- the restock: every player's card and slot pictures show the new stock
			end
		end
	end)
end

return TownStallService
