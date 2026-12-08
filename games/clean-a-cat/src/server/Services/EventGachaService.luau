--!strict
-- EventGachaService: the Winter Bells snow globe rolls on the server (EventGachaRules, issue 2194, spec
-- docs/design/clean-a-cat/features/event-gacha.md). Behind eventGacha, and only while the event runs (christmasEvent
-- and its dates). The client only asks; the server rolls, pays and keeps the pity count in the save (bellsGacha).
--   RollEventGacha(size)       1, 5 or 10 rolls for bells, at the Event Booth: bells taken first, given back if a give
--                              fails
--   BuyGachaShardItem(id)      a featured item for shards, not owned yet
--   RequestBuyGachaRoll(size)  (eventGachaRobux) Roblox's prompt for 1, 5 or 10 Robux rolls: a paid random item, so
--                              only for a player CrateShopService's PolicyService gate allows; checked again here
-- Bells and Robux rolls go through the same EventGachaRules.roll, so the odds are the same. A new item goes into the
-- owned list (save.bellsItems) through BellService.give; a duplicate gives shards. Sends EventGacha to the player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local EventGachaRules = require(Shared:WaitForChild("EventGachaRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local BellService = require(script.Parent:WaitForChild("BellService"))
local CrateShopService = require(script.Parent:WaitForChild("CrateShopService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local EventGachaService = {}

local random = Random.new()
local function draw(): number
	return random:NextNumber()
end

local function on(): boolean
	return LiveFlags.isOn(EventGachaRules.FLAG) and BellService.running()
end

-- Whether this player sees and may buy Robux rolls: both switches, the event running, and the PolicyService gate.
local function robuxFor(player: Player): boolean
	return on()
		and LiveFlags.isOn(EventGachaRules.ROBUX_FLAG)
		and CrateShopService.mayBuyRandom(player)
end

-- The player's gacha as the window shows it, with the last results when there are some; nil with the switch off.
local function send(player: Player, save: any, results: { EventGachaRules.Result }?)
	if not LiveFlags.isOn(EventGachaRules.FLAG) then
		NetService.fire(player, "EventGacha", nil)
		return
	end
	local state = EventGachaRules.clean(save.bellsGacha)
	NetService.fire(player, "EventGacha", {
		open = on(),
		rolls = state.rolls,
		sureIn = EventGachaRules.sureIn(state),
		shards = state.shards,
		robux = robuxFor(player),
		results = results,
	})
end

-- Gives the new items among `results` (the pet first, the only give that can fail). False when one fails: then
-- nothing at all was given.
local function giveAll(player: Player, save: any, results: { EventGachaRules.Result }): boolean
	local owned = ChristmasRules.cleanOwned(save.bellsItems)
	local news: { ChristmasRules.Item } = {}
	for _, result in results do
		local entry = ChristmasRules.itemOf(result.id)
		if result.new and entry then
			if entry.kind == "pet" then
				table.insert(news, 1, entry)
			else
				table.insert(news, entry)
			end
		end
	end
	for _, entry in news do
		if not BellService.give(player, save, owned, entry) then
			return false -- only the first (the pet) can fail, before anything else was given
		end
	end
	return true
end

-- Rolls `size` for the player and gives what came out. Changes the save only when every give went through.
local function rollFor(player: Player, save: any, size: number): { EventGachaRules.Result }?
	local state = EventGachaRules.clean(save.bellsGacha)
	local owned = table.clone(ChristmasRules.cleanOwned(save.bellsItems))
	local results = EventGachaRules.roll(state, owned, size, draw)
	if not giveAll(player, save, results) then
		return nil
	end
	save.bellsGacha = state
	for _, result in results do
		Telemetry.event(
			player,
			"gacha_roll",
			1,
			{ result.rarity, if result.new then "new" else "shards" }
		)
	end
	return results
end

local function onRoll(player: Player, rawSize: unknown)
	local size = EventGachaRules.size(rawSize)
	if size == nil or not on() or not BellService.atBooth(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local price = EventGachaRules.BELLS[size]
	local bells = BellService.bellsOf(save)
	if bells < price then
		return
	end
	-- bells leave the save first, so a failed give puts them back and nothing is paid twice
	local left = bells - price
	save.bells = left
	local results = rollFor(player, save, size)
	if results == nil then
		save.bells = bells
		return
	end
	Telemetry.economy(player, "bells", "sink", price, left, "Shop", `gacha_x{size}`)
	BellService.show(player)
	NetService.fire(player, "BellItems", ChristmasRules.cleanOwned(save.bellsItems))
	send(player, save, results)
end

local function onShardBuy(player: Player, rawId: unknown)
	if not on() or not BellService.atBooth(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local state = EventGachaRules.clean(save.bellsGacha)
	local owned = ChristmasRules.cleanOwned(save.bellsItems)
	if not EventGachaRules.canBuyWithShards(rawId, owned, state) then
		return
	end
	local entry = ChristmasRules.itemOf(rawId) :: ChristmasRules.Item
	local price = EventGachaRules.featuredPrice(entry.id) :: number
	if not BellService.give(player, save, owned, entry) then
		return
	end
	state.shards -= price
	save.bellsGacha = state :: any
	Telemetry.event(player, "gacha_shard_buy", price, { entry.id })
	NetService.fire(player, "BellItems", owned)
	send(player, save, nil)
end

local function onRobux(player: Player, rawSize: unknown)
	local size = EventGachaRules.size(rawSize)
	if size == nil or not robuxFor(player) or DataService.get(player) == nil then
		return
	end
	PurchaseService.prompt(player, EventGachaRules.PRODUCTS[size])
end

-- The grant for `size` Robux rolls: rolled and given inside ProcessReceipt. A receipt is honoured whatever the
-- switches or the policy say now: the player paid.
local function grant(size: number): PurchaseService.Grant
	return function(player: Player, save: SaveSchema.Save, _receipt: { [string]: any }): boolean
		local results = rollFor(player, save, size)
		if results == nil then
			return false
		end
		Telemetry.event(player, "purchase_step", 1, { EventGachaRules.PRODUCTS[size], "granted" })
		task.defer(function()
			BellService.show(player)
			NetService.fire(
				player,
				"BellItems",
				ChristmasRules.cleanOwned((save :: any).bellsItems)
			)
			send(player, save, results)
		end)
		return true
	end
end

local function sendAll()
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save ~= nil then
			send(player, save, nil)
		end
	end
end

function EventGachaService.Init(_services: { [string]: any })
	for size, key in EventGachaRules.PRODUCTS do
		PurchaseService.register(key, grant(size))
	end
end

function EventGachaService.Start()
	NetService.on("RollEventGacha", { perSecond = 1, burst = 2 }, onRoll)
	NetService.on("BuyGachaShardItem", { perSecond = 1, burst = 2 }, onShardBuy)
	NetService.on("RequestBuyGachaRoll", { perSecond = 1, burst = 2 }, onRobux)
	DataService.onLoaded:Connect(function(player: Player, save: any)
		send(player, save, nil)
	end)
	CrateShopService.onPolicy(function(player: Player)
		local save = DataService.get(player)
		if save ~= nil then
			send(player, save, nil)
		end
	end)
	for _, flag in { EventGachaRules.FLAG, EventGachaRules.ROBUX_FLAG, ChristmasRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sendAll)
	end
	-- the event opens and closes on the clock: BellService flips the Workspace attribute
	Workspace:GetAttributeChangedSignal(ChristmasRules.ON_ATTRIBUTE):Connect(sendAll)
end

return EventGachaService
