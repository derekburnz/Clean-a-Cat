--!strict
-- BellService: Winter Bells on the server (ChristmasRules, issue 2051), behind christmasEvent and only between its
-- dates on the server's clock. Bells are earned by playing: BellService.earn(player, source, count) is called by
-- SpaService (hand washes), QuestService (daily and weekly quests), GuideService (Next goals) and HotelService (stays
-- collected), each capped by today's DAILY_CAP. Three remotes, each checked, rate limited and, once the town ring is
-- placed, only at the Event Booth (Spot_EventBooth, BOOTH_REACH):
--   ClaimBellGift()        today's GIFT, once a UTC day
--   BuyBellItem(id)        one ChristmasRules item for its bells, once each; Jingle goes into the pen
--   ClaimBellPresent(id)   a waiting day 7, 14 or 21 present: one of the cheapest items not owned, free
--   BuySnowCrate()         (switch snowCrate, issue 2673) a Snow Crate for SNOW_PRICE bells, at most SNOW_MAX an
--                          event (save.bellsSnow); open whether or not eventGacha closes the item shop
-- (snowCrate) The Snow pets add their Bells bonus to every task's bells (PetService.bellsShare), inside the daily
-- cap; the part bell waits in bellsDay.part. The booth gift and the Christmas Pass bells get no bonus.
-- The Workspace attribute ON_ATTRIBUTE says the event runs; Player attributes show the bells, today's earnings and
-- what waits. After the event, the first load turns left over bells into coins once (bellsEnded).
-- (switch bellsGone, issue 4744) The event is taken out before that day: nothing here runs, and `swapOut` turns what a
-- save still holds into Cosmetic Crates and coins, once (BellSwapRules).
-- Nothing here costs Robux and nothing is random.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellSwapRules = require(Shared:WaitForChild("BellSwapRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local EventGachaRules = require(Shared:WaitForChild("EventGachaRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local CosmeticCrateService = require(script.Parent:WaitForChild("CosmeticCrateService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local BellService = {}

local TICK_SECONDS = 30
local BOOTH_SPOT = "Spot_EventBooth" -- the town's Attachment where a player stands at the Event Booth
local BOOTH_REACH = 16 -- studs

-- Whether the player stands at the Event Booth. While the town ring is not placed there is no booth, and the gift,
-- shop and presents open from the event chip instead (Design-Agent, 2026-12-08), so any place counts.
local function atBooth(player: Player): boolean
	if not SpaLayout.ring() then
		return true
	end
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	local spot = if town then town:FindFirstChild(BOOTH_SPOT, true) else nil
	if not (spot and spot:IsA("Attachment")) then
		return true
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not (root and root:IsA("BasePart")) then
		return false
	end
	return ((root :: BasePart).Position - (spot :: Attachment).WorldPosition).Magnitude
		<= BOOTH_REACH
end

local function running(): boolean
	return ChristmasRules.running(ChristmasRules.on(), ChristmasRules.now())
end

-- The save's bells day moved to today, kept in the save.
local function dayOf(save: any): ChristmasRules.Day
	local day = ChristmasRules.today(save.bellsDay, ChristmasRules.now())
	save.bellsDay = day
	return day
end

local function bellsOf(save: any): number
	return if type(save.bells) == "number" then math.max(0, math.floor(save.bells)) else 0
end

-- Puts the player's bells, today's earnings and what waits at the booth on their Player attributes.
local function show(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	if not running() then
		player:SetAttribute(ChristmasRules.BELLS_ATTRIBUTE, nil)
		player:SetAttribute(ChristmasRules.EARNED_ATTRIBUTE, nil)
		player:SetAttribute(ChristmasRules.GIFT_ATTRIBUTE, nil)
		player:SetAttribute(ChristmasRules.PRESENT_ATTRIBUTE, nil)
		player:SetAttribute(ChristmasRules.SNOW_ATTRIBUTE, nil)
		return
	end
	local day = dayOf(save)
	-- (snowCrate) Snow Crates bought this event, for the booth's "2 of 4"
	player:SetAttribute(
		ChristmasRules.SNOW_ATTRIBUTE,
		if LiveFlags.isOn(CrateRules.SNOW_FLAG)
			then ChristmasRules.snowBought(
				save.bellsSnow,
				LiveFlags.isOn(ChristmasRules.SNOW_NO_CAP_FLAG)
			)
			else nil
	)
	player:SetAttribute(ChristmasRules.BELLS_ATTRIBUTE, bellsOf(save))
	player:SetAttribute(ChristmasRules.EARNED_ATTRIBUTE, day.earned)
	player:SetAttribute(ChristmasRules.GIFT_ATTRIBUTE, not day.gift)
	player:SetAttribute(ChristmasRules.PRESENT_ATTRIBUTE, ChristmasRules.presentsWaiting(day) > 0)
end

local function add(player: Player, save: any, amount: number, sku: string)
	if amount <= 0 then
		return
	end
	save.bells = bellsOf(save) + amount
	Telemetry.economy(player, "bells", "source", amount, save.bells, "Gameplay", sku)
end

-- Adds the bells `count` tasks of `source` (a ChristmasRules.EARN key) pay, within today's cap. Does nothing while
-- the event is not running.
function BellService.earn(player: Player, source: string, count: number?)
	local each = ChristmasRules.EARN[source]
	if each == nil or not running() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local day = dayOf(save)
	local wanted = each * math.max(0, count or 1)
	local amount: number
	if LiveFlags.isOn(CrateRules.SNOW_FLAG) then
		-- (snowCrate) the Snow pets' bonus, the fraction kept as the part bell; the cap stays
		local part: number
		amount, part = ChristmasRules.withBells(day, wanted, PetService.bellsShare(player))
		day.part = part
	else
		amount = ChristmasRules.capped(day, wanted)
	end
	if amount <= 0 then
		return
	end
	day.earned += amount
	add(player, save, amount, `bells_{source}`)
	show(player)
end

local function onGift(player: Player, ...: unknown)
	if select("#", ...) > 0 or not running() or not atBooth(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local day = dayOf(save)
	if day.gift then
		return
	end
	day.gift = true
	add(player, save, ChristmasRules.GIFT, "bells_gift")
	show(player)
	Telemetry.event(player, "bell_gift", ChristmasRules.GIFT)
end

-- Gives item `entry` to the player from `source` (ChristmasRules.SOURCES): its id in the owned list `owned` (the
-- save's full clean list, changed here), and Jingle into the pen. False when it can't be given.
-- (issue 2149) An outfit or spa look goes to PassWearService, which puts it on while nothing of its kind is on.
-- (issue 2235) The source goes into save.bellsSource. An item already owned from a Robux roll is not given twice:
-- only its source changes to `source` (ChristmasRules.upgraded), so it starts to count for the collection. The shop,
-- presents and shards buys offer only items not owned (as the client shows them), so in play that happens when a
-- bells roll lands on an item first won with Robux (EventGachaService).
local function give(
	player: Player,
	save: any,
	owned: { string },
	entry: ChristmasRules.Item,
	source: ChristmasRules.Source
): boolean
	local had = table.find(owned, entry.id) ~= nil
	if not had and entry.kind == "pet" and not PetService.givePet(player, entry.id, 1) then
		return false
	end
	-- (keepPaidItems, issue 2963) items and sources a newer publish wrote stay in the save, so an older server's
	-- grant never erases them
	local keep = LiveFlags.isOn(SaveKeep.PAID_FLAG)
	local sources = ChristmasRules.cleanSources(save.bellsSource)
	sources[entry.id] = ChristmasRules.upgraded(sources, entry.id, had, source)
	save.bellsSource = if keep
		then ChristmasRules.keepSources(sources, save.bellsSource)
		else sources
	if not had then
		table.insert(owned, entry.id)
		save.bellsItems = if keep then ChristmasRules.keepOwned(owned, save.bellsItems) else owned
		PassWearService.gotten(player, entry.kind, entry.id)
	end
	return true
end

local function onBuy(player: Player, rawId: unknown)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	-- (eventGacha, issue 2194) while the snow globe rolls run, the fixed price shop is closed: the items come from
	-- rolls, presents and shards (EventGachaService), so no item is both rolled and bought outright
	if LiveFlags.isOn(EventGachaRules.FLAG) then
		return
	end
	local owned = ChristmasRules.cleanOwned(save.bellsItems)
	local bells = bellsOf(save)
	if
		not ChristmasRules.canBuy(running(), rawId, owned, bells, LiveFlags.isOn)
		or not atBooth(player)
	then
		return
	end
	local entry = ChristmasRules.itemOf(rawId) :: ChristmasRules.Item
	-- bells leave the save first, so a failed give puts them back and nothing is paid twice
	local left = bells - entry.price
	save.bells = left
	if not give(player, save, owned, entry, "bells") then
		save.bells = bells
		return
	end
	Telemetry.economy(player, "bells", "sink", entry.price, left, "Shop", entry.id)
	show(player)
	NetService.fire(player, "BellItems", owned)
end

local function onPresent(player: Player, rawId: unknown)
	if not running() or not atBooth(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local day = dayOf(save)
	if ChristmasRules.presentsWaiting(day) <= 0 then
		return
	end
	local owned = ChristmasRules.cleanOwned(save.bellsItems)
	local choice: ChristmasRules.Item? = nil
	for _, entry in ChristmasRules.presentChoices(owned, LiveFlags.isOn) do
		if entry.id == rawId then
			choice = entry
		end
	end
	if choice == nil or not give(player, save, owned, choice, "present") then
		return
	end
	day.presents += 1
	Telemetry.event(player, "bell_present", 1, { choice.id })
	show(player)
	NetService.fire(player, "BellItems", owned)
end

-- (switch snowCrate, issue 2673) One Snow Crate for SNOW_PRICE bells: no arguments, the event running, at the booth,
-- fewer than SNOW_MAX bought this event and bells enough. The bells and the count are taken before the crate is
-- given, and put back if it can't be.
local function onBuySnow(player: Player, ...: unknown)
	if select("#", ...) > 0 or not LiveFlags.isOn(CrateRules.SNOW_FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil or not running() or not BellService.buyReach(player) then
		return
	end
	local bells = bellsOf(save)
	-- (snowNoCap, issue 3751) no count limit with the switch on; bells, the event and the booth still checked
	local noCap = LiveFlags.isOn(ChristmasRules.SNOW_NO_CAP_FLAG)
	local bought = ChristmasRules.snowBought(save.bellsSnow, noCap)
	if not ChristmasRules.canBuySnow(true, bells, bought, noCap) then
		return
	end
	local left = bells - ChristmasRules.SNOW_PRICE
	save.bells = left
	save.bellsSnow = bought + 1
	if not PetService.give(player, CrateRules.SNOW_KIND, 1) then
		save.bells = bells
		save.bellsSnow = bought
		return
	end
	Telemetry.economy(player, "bells", "sink", ChristmasRules.SNOW_PRICE, left, "Shop", "SnowCrate")
	show(player)
	NetService.done(player, "Snow Crate!", "info", CrateRules.icon(CrateRules.SNOW_KIND))
end

-- After the event: left over bells become coins, once. (issue 2243) Free snow globe rolls left from the Christmas Pass
-- count as a roll's bells each (EventGachaRules.cashFree). (switch presentsAtEnd, issue 2966) Presents still waiting
-- count as the bells of the item each would have been (ChristmasRules.presentsBells), so none is lost.
local function settleEnd(player: Player, save: any)
	if not ChristmasRules.ended(ChristmasRules.now()) or save.bellsEnded == true then
		return
	end
	local gacha = EventGachaRules.clean(save.bellsGacha)
	local fromRolls = EventGachaRules.cashFree(gacha)
	if fromRolls > 0 then
		save.bellsGacha = gacha
	end
	local fromPresents, presents = 0, 0
	if LiveFlags.isOn("presentsAtEnd") then
		fromPresents, presents = ChristmasRules.presentsBells(
			save.bellsDay,
			ChristmasRules.cleanOwned(save.bellsItems),
			LiveFlags.isOn
		)
		if presents > 0 and type(save.bellsDay) == "table" then
			-- counted as given, so the booth never shows them again
			local given = if type(save.bellsDay.presents) == "number"
				then save.bellsDay.presents
				else 0
			save.bellsDay.presents = math.max(0, math.floor(given)) + presents
		end
	end
	local bells = bellsOf(save) + fromRolls + fromPresents
	save.bellsEnded = true
	if bells <= 0 then
		return
	end
	local coins = bells * ChristmasRules.COINS_PER_BELL
	save.bells = 0
	save.coins += coins
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", "bells_to_coins")
	WalletService.show(player)
	local what = if presents > 0
		then "bells and presents"
		elseif fromRolls > 0 then "bells and free rolls"
		else "bells"
	NetService.notice(player, `Your {what} turned into {coins} coins!`, "info", "Coins")
end

-- (bellsGone, issue 4744) The event is taken out: what the save still holds of it becomes Cosmetic Crates and coins, with
-- one pop up. Any date, so the dev clock does not matter; a save already swapped gives only what an older server added.
local function swapOut(player: Player, save: any)
	local first = save.bellsSwapped ~= true
	local swap = BellSwapRules.take(save, LiveFlags.isOn)
	local coins = swap.coins
	if swap.crates > 0 and not CosmeticCrateService.give(player, swap.crates, "bells_swap") then
		coins += swap.crates * BellSwapRules.CRATE_COINS
		swap = { crates = 0, coins = coins }
	end
	if coins > 0 then
		save.coins += coins
		Telemetry.economy(
			player,
			"coins",
			"source",
			coins,
			save.coins,
			"Gameplay",
			"bells_to_coins"
		)
		WalletService.show(player)
	end
	local text = BellSwapRules.text(swap)
	if text then
		if first then
			Telemetry.event(player, "bells_swapped", swap.crates)
		end
		NetService.notice(
			player,
			text,
			"info",
			if swap.crates > 0 then CosmeticCrateRules.ICON else "Coins"
		)
	end
end

local function onLoaded(player: Player, save: any)
	-- (issue 2967) never while the dev EventClockShift is set: bellsEnded is for good, so a tester's save would stay
	-- settled after the shift is taken off
	if ChristmasRules.gone() then
		swapOut(player, save)
	elseif not ChristmasRules.clockShifted() then
		settleEnd(player, save)
	end
	show(player)
	if save.bellsItems ~= nil then
		NetService.fire(player, "BellItems", ChristmasRules.cleanOwned(save.bellsItems))
	end
end

-- (switch passChristmas, issue 2207) Bells from a Christmas Pass level: outside the daily cap (the pass has its own
-- limits), only while the event runs. False when it is not running, so the pass gives the level's other reward.
function BellService.fromPass(player: Player, save: any, amount: number): boolean
	if not running() or amount <= 0 then
		return false
	end
	add(player, save, math.floor(amount), "bells_catpass")
	show(player)
	return true
end

-- For EventGachaService (issue 2194): the same booth, clock, bells, give and attributes as the shop.
BellService.atBooth = atBooth

-- (rollAnywhere, issue 3774) Whether a bells buy from an open window may go ahead where the player stands: the Snow
-- Globe rolls, its shard shop and the Snow Crate. With the switch on anywhere (a window opened at the booth stays
-- usable after walking away: "make it always work", Derek 2026-12-21); the bells, the event, the arguments and the
-- rate limits are still checked by each handler. Off: at the booth only.
function BellService.buyReach(player: Player): boolean
	return LiveFlags.isOn("rollAnywhere") or atBooth(player)
end
BellService.running = running
BellService.bellsOf = bellsOf
BellService.give = give
BellService.show = show

function BellService.Init(_services: { [string]: any }) end

function BellService.Start()
	NetService.on("ClaimBellGift", { perSecond = 1, burst = 2 }, onGift)
	NetService.on("BuyBellItem", { perSecond = 1, burst = 3 }, onBuy)
	NetService.on("ClaimBellPresent", { perSecond = 1, burst = 2 }, onPresent)
	NetService.on(ChristmasRules.SNOW_REMOTE, { perSecond = 1, burst = 2 }, onBuySnow)
	DataService.onLoaded:Connect(onLoaded)
	-- SpaService.washed fires only for a cat washed by hand, so helpers' washes pay no bells
	SpaService.washed:Connect(function(player: Player)
		BellService.earn(player, "wash", 1)
	end)
	local was: boolean? = nil
	local wasDay: number? = nil
	local function look()
		local now = running()
		-- (switch bellsNewDay, issue 2959) a new UTC day also redraws everyone's gift mark and day bar, so a
		-- player online across midnight UTC (7 PM ET) sees today's gift ready without waiting for an earn
		local today = if LiveFlags.isOn("bellsNewDay")
			then ChristmasRules.dayOf(ChristmasRules.now())
			else nil
		if now ~= was or (today ~= nil and wasDay ~= nil and today ~= wasDay) then
			was = now
			Workspace:SetAttribute(ChristmasRules.ON_ATTRIBUTE, now)
			for _, player in Players:GetPlayers() do
				show(player)
			end
		end
		wasDay = today
	end
	-- (bellsGone, issue 4744) turned on while players are in: the event goes at once, and each gets their swap
	for _, flag in { ChristmasRules.GONE_FLAG, ChristmasRules.CRATE_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				look()
				if not ChristmasRules.gone() then
					return
				end
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save then
						swapOut(player, save)
					end
				end
			end)
	end
	-- the event opens and closes on the clock, so the attribute and the players' counts follow it
	task.spawn(function()
		while true do
			look()
			task.wait(TICK_SECONDS)
		end
	end)
end

return BellService
