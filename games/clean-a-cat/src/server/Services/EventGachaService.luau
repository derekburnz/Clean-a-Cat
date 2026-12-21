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
-- (issue 2235) Each item given records its source in save.bellsSource: "bells" for a bells roll, "robux" for a Robux
-- roll, "shards" for a shards buy (or "robux" when it needed shards from Robux rolls). Robux items add no collection
-- luck. A bells roll that lands on an item first won with Robux makes it a bells item (it counts from then on); the
-- duplicate's shards are given as for any duplicate. The roll itself never sees the source.
-- (issue 2243) Free rolls from the Christmas Pass's free track (EventGachaService.fromPass) wait in bellsGacha.free; an
-- x1 roll at the booth spends one before any bells, through the same roll, with source "pass". Never sold: the paid
-- track has none. BellService turns those left at the event's end into coins.
-- (globeGift, issue 3752) One more free roll, once per player ever, the first time the globe is open
-- for them (marked in save.bellsGlobeGift); it is spent and cashed the same way.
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
		free = state.free,
		results = results,
	})
end

-- Gives the new items among `results` from `source`. A give that is refused (Jingle when PetService will not take
-- the pet) turns that result into its shards instead, so every paid roll gives something and nothing is retried
-- (Review-QA, PR 2209). A duplicate from a bells roll of an item owned from Robux gives it again from bells, which
-- only changes its source (BellService.give).
local function giveAll(
	player: Player,
	save: any,
	state: EventGachaRules.State,
	results: { EventGachaRules.Result },
	source: ChristmasRules.Source
)
	local owned = ChristmasRules.cleanOwned(save.bellsItems)
	for _, result in results do
		local entry = ChristmasRules.itemOf(result.id)
		if entry == nil then
			continue
		end
		if result.new then
			if not BellService.give(player, save, owned, entry, source) then
				EventGachaRules.asShards(state, result)
			end
		elseif
			source ~= ChristmasRules.PAID
			and table.find(owned, entry.id)
			and ChristmasRules.sourceOf(ChristmasRules.cleanSources(save.bellsSource), entry.id)
				== ChristmasRules.PAID
		then
			BellService.give(player, save, owned, entry, source)
		end
	end
end

-- Rolls `size` for the player, paid with `source` ("bells" or "robux"), and gives what came out.
local function rollFor(
	player: Player,
	save: any,
	size: number,
	source: ChristmasRules.Source
): { EventGachaRules.Result }?
	local state = EventGachaRules.clean(save.bellsGacha)
	local before = state.shards
	local owned = table.clone(ChristmasRules.cleanOwned(save.bellsItems))
	local results = EventGachaRules.roll(state, owned, size, draw)
	giveAll(player, save, state, results, source)
	if source == ChristmasRules.PAID then
		EventGachaRules.markPaid(state, before)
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

-- (switch gachaAllOwned, issue 2958) Whether the player already owns every item, so a roll would give only shards that
-- buy nothing; says so in a notice.
local function ownsAll(player: Player, save: any): boolean
	if not LiveFlags.isOn("gachaAllOwned") then
		return false
	end
	if not EventGachaRules.allOwned(ChristmasRules.cleanOwned(save.bellsItems)) then
		return false
	end
	NetService.notice(player, "You have every snow globe prize!", "info", "GachaGlobe")
	return true
end

local function onRoll(player: Player, rawSize: unknown)
	local size = EventGachaRules.size(rawSize)
	if size == nil or not on() or not BellService.buyReach(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil or ownsAll(player, save) then
		return
	end
	if size == 1 then
		-- (issue 2243) a free roll from the Christmas Pass goes first; taken before the roll, given back if it fails
		local state = EventGachaRules.clean(save.bellsGacha)
		if EventGachaRules.takeFree(state) then
			save.bellsGacha = state :: any
			local results = rollFor(player, save, size, "pass")
			if results == nil then
				local back = EventGachaRules.clean(save.bellsGacha)
				EventGachaRules.addFree(back, 1)
				save.bellsGacha = back :: any
				return
			end
			Telemetry.event(player, "gacha_free_roll", 1, { "pass" })
			NetService.fire(player, "BellItems", ChristmasRules.cleanOwned(save.bellsItems))
			send(player, save, results)
			return
		end
	end
	local price = EventGachaRules.BELLS[size]
	local bells = BellService.bellsOf(save)
	if bells < price then
		return
	end
	-- bells leave the save first; a roll that could not run puts them back, so nothing is paid twice
	local left = bells - price
	save.bells = left
	local results = rollFor(player, save, size, "bells")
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
	if not on() or not BellService.buyReach(player) then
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
	-- (issue 2235) shards from Robux rolls are spent last; an item that needs them is recorded as from Robux
	local source = if EventGachaRules.needsPaid(state, price) then ChristmasRules.PAID else "shards"
	if not BellService.give(player, save, owned, entry, source) then
		return
	end
	EventGachaRules.spend(state, price)
	save.bellsGacha = state :: any
	Telemetry.event(player, "gacha_shard_buy", price, { entry.id })
	NetService.fire(player, "BellItems", owned)
	send(player, save, nil)
end

local function onRobux(player: Player, rawSize: unknown)
	local size = EventGachaRules.size(rawSize)
	local save = DataService.get(player)
	if size == nil or not robuxFor(player) or save == nil or ownsAll(player, save) then
		return
	end
	PurchaseService.prompt(player, EventGachaRules.PRODUCTS[size])
end

-- The grant for `size` Robux rolls: rolled and given inside ProcessReceipt. A receipt is honoured whatever the
-- switches or the policy say now: the player paid.
-- PurchaseService logs the purchase step once the grant returns (issue 2876).
local function grant(size: number): PurchaseService.Grant
	return function(player: Player, save: SaveSchema.Save, _receipt: { [string]: any }): boolean
		local results = rollFor(player, save, size, ChristmasRules.PAID)
		if results == nil then
			return false
		end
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

-- (issue 2243) Whether the snow globe takes rolls now: its switch on and the event running.
function EventGachaService.open(): boolean
	return on()
end

-- (issue 2243) `count` free rolls from a Christmas Pass level into the save. False when the snow globe is closed or
-- the save holds its most already, so the pass gives the level's other reward.
function EventGachaService.fromPass(player: Player, save: any, count: number): boolean
	if not on() or count <= 0 then
		return false
	end
	local state = EventGachaRules.clean(save.bellsGacha)
	local added = EventGachaRules.addFree(state, count)
	if added <= 0 then
		return false
	end
	save.bellsGacha = state
	Telemetry.event(player, "gacha_free_earned", added, { "catpass" })
	send(player, save, nil)
	return true
end

-- (globeGift, issue 3752) The one welcome free roll, given the first time the snow globe is open for this player (on
-- join, or when the event or a switch opens it while they play). The save marks it, so it never comes twice.
local function welcome(player: Player, save: any)
	if not (on() and LiveFlags.isOn(EventGachaRules.GIFT_FLAG)) then
		return
	end
	local state = EventGachaRules.clean(save.bellsGacha)
	if EventGachaRules.giveWelcome(state, save.bellsGlobeGift) then
		-- the mark is a top-level field: an old server writes bellsGacha back without unknown keys, never this one
		save.bellsGlobeGift = true
		save.bellsGacha = state
		Telemetry.event(player, "gacha_free_earned", 1, { "welcome" })
	end
end

local function sendAll()
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save ~= nil then
			welcome(player, save)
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
		welcome(player, save)
		send(player, save, nil)
	end)
	CrateShopService.onPolicy(function(player: Player)
		local save = DataService.get(player)
		if save ~= nil then
			send(player, save, nil)
		end
	end)
	for _, flag in
		{
			EventGachaRules.FLAG,
			EventGachaRules.ROBUX_FLAG,
			ChristmasRules.FLAG,
			EventGachaRules.GIFT_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sendAll)
	end
	-- the event opens and closes on the clock: BellService flips the Workspace attribute
	Workspace:GetAttributeChangedSignal(ChristmasRules.ON_ATTRIBUTE):Connect(sendAll)
end

return EventGachaService
