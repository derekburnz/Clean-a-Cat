--!strict
-- SupplyService: spa supplies, items that are used up (SupplyRules, switch spaSupplies, issues 1571 and 1615). A
-- player buys a pack with coins (RequestBuySupply) and readies one item (RequestReadySupply); SpaService asks here
-- which item is ready and spends a use when the item does its job. The server checks the switch, the item, the price
-- and the room under SupplyRules.MAX; the client only asks. What a save holds and the ready item are mirrored to the
-- Player attributes SupplyRules.ATTRIBUTE and READY_ATTRIBUTE, which the tray and the Shop read.
-- (switch shampooFirst, issue 4700) A save's first pack of Bubble Shampoo has a price of its own (ShampooFirstRules).
-- Coins only, fixed prices, nothing random: no Robux and no odds here (monetization-policy).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapHireRules = require(Shared:WaitForChild("RecapHireRules"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))
local ShampooFirstRules = require(Shared:WaitForChild("ShampooFirstRules"))
local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules"))
local ShampooOnRules = require(Shared:WaitForChild("ShampooOnRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local CHECK_SECONDS = 1

local SupplyService = {}

-- Fires each time a player buys a pack in the Supplies tab: (player, item). For the goal "Buy Bubble Shampoo".
SupplyService.bought = (require(Shared:WaitForChild("Signal")) :: any).new()

-- The save's part these rules use, cleaned once: a save from an older build's template has neither field yet, and a
-- stored count is never trusted past SupplyRules.MAX.
local cleaned: { [Player]: boolean } = {}
local function supplySave(player: Player): SupplyRules.Save?
	local save: any = DataService.get(player)
	if save == nil then
		return nil
	end
	if not cleaned[player] or type(save.supplies) ~= "table" then
		save.supplies = SupplyRules.clean(save.supplies, LiveFlags.isOn(SaveKeep.PAID_FLAG))
		cleaned[player] = true
	end
	if type(save.supplyReady) ~= "string" then
		save.supplyReady = ""
	end
	return save
end

-- (shampooFirst) Whether the player's next Bubble Shampoo is their first pack, at its own price.
local function firstDue(save: SupplyRules.Save): boolean
	return ShampooFirstRules.due(save :: any, LiveFlags.isOn)
end

-- (shampooFirst) until when another Bubble Shampoo buy is a leftover fast tap and is ignored (os.clock)
local quietUntil: { [Player]: number } = {}

-- (switch shampooOn, issue 5159) Bubble Shampoo that was just bought is ready with no press on Use.
local function turnOn(save: SupplyRules.Save)
	if not LiveFlags.isOn(ShampooOnRules.FLAG) then
		return
	elseif LiveFlags.isOn(SupplyRules.STACK_FLAG) then
		SupplyRules.readyOne(save, SupplyRules.SHAMPOO, true)
	else
		SupplyRules.ready(save, SupplyRules.SHAMPOO)
	end
end

-- (switch shampooGift, issue 5353) On the quest "Use Bubble Shampoo" uses that came as a gift turn on too. The 5 minute
-- play gift holds some, and a player who had them was asked for a press on Use in a tab they never opened.
local function giftOn(save: SupplyRules.Save)
	if
		LiveFlags.isOn(ShampooOnRules.GIFT_FLAG)
		and LiveFlags.read() -- before that every switch shows its default, and another list may be the guide's
		and SupplyRules.count(save.supplies, SupplyRules.SHAMPOO) > 0
	then
		local guide = (save :: any).guide
		local step = if guide
			then GuideRules.stepNow(GuideRules.clean(guide).at, LiveFlags.isOn)
			else nil
		if step and step.id == ShampooGoalRules.USE_STEP then
			turnOn(save)
		end
	end
end

-- The attributes follow the save and the switch: nothing with the switch off or no save loaded.
local function mirror(player: Player)
	local save = if LiveFlags.isOn(SupplyRules.FLAG) then supplySave(player) else nil
	if save then
		giftOn(save)
	end
	local text: string? = if save then SupplyRules.text(save.supplies) else nil
	local ready: string? = if save
		then SupplyRules.readyText(save, LiveFlags.isOn(SupplyRules.STACK_FLAG))
		else nil
	if player:GetAttribute(SupplyRules.ATTRIBUTE) ~= text then
		player:SetAttribute(SupplyRules.ATTRIBUTE, text)
	end
	if player:GetAttribute(SupplyRules.READY_ATTRIBUTE) ~= ready then
		player:SetAttribute(SupplyRules.READY_ATTRIBUTE, ready)
	end
	local first: boolean? = if save and firstDue(save) then true else nil
	if player:GetAttribute(SupplyRules.FIRST_ATTRIBUTE) ~= first then
		player:SetAttribute(SupplyRules.FIRST_ATTRIBUTE, first)
	end
end

local function onReady(player: Player, rawItem: unknown, rawOn: unknown)
	if not LiveFlags.isOn(SupplyRules.FLAG) or (rawOn ~= nil and type(rawOn) ~= "boolean") then
		return
	end
	local save = supplySave(player)
	if save == nil then
		return
	end
	local item: string? = nil
	if rawItem ~= nil then
		item = Guard.oneOf(rawItem, SupplyRules.ITEMS)
		if item == nil then
			return
		end
	end
	-- (switch supplyStack, issue 1884) one item's own tick goes on or off beside the others; an ask with no item
	-- still puts every one away
	local changed: boolean
	if item ~= nil and LiveFlags.isOn(SupplyRules.STACK_FLAG) then
		changed = SupplyRules.readyOne(save, item :: string, rawOn ~= false)
	else
		changed = SupplyRules.ready(save, item)
	end
	if changed then
		mirror(player)
	end
end

-- `rawPlace`: (recapShampoo, issue 5416) where it was asked for, only a word for the count.
local function onBuy(player: Player, rawItem: unknown, rawPlace: unknown)
	if not LiveFlags.isOn(SupplyRules.FLAG) then
		return
	end
	local item = Guard.oneOf(rawItem, SupplyRules.ITEMS)
	local save = supplySave(player)
	if item == nil or save == nil then
		return
	end
	local shampoo = item == SupplyRules.SHAMPOO
	if shampoo and os.clock() < (quietUntil[player] or 0) then
		return
	end
	local own: number? = if shampoo and firstDue(save)
		then SupplyRules.firstPrice(save.coins)
		else nil
	local ok, reason = SupplyRules.canBuy(save, item, LiveFlags.isOn(SupplyRules.SHOP_FLAG), own)
	if not ok then
		NetService.notice(player, reason or "Can't buy that yet", "warning")
		return
	end
	local spent = SupplyRules.buy(save, item, LiveFlags.isOn(SupplyRules.SHOP_FLAG), own)
	if spent <= 0 and own == nil then -- (a player with no coins at all gets the first pack for nothing)
		return
	end
	if shampoo then
		(save :: any).shampooFirst = true -- before anything else runs, so a second ask pays the full price
		turnOn(save)
		if own ~= nil then
			quietUntil[player] = os.clock() + ShampooFirstRules.QUIET
		end
	end
	WalletService.show(player)
	mirror(player)
	local info = SupplyRules.info(item, LiveFlags.isOn(SupplyRules.SHOP_FLAG)) :: SupplyRules.Info
	-- (fewToasts, issue 1882) the row's own count goes up in the window the player is looking at: no toast as well
	if not LiveFlags.isOn("fewToasts") then
		NetService.notice(player, `+{info.pack or 0} {info.name}`)
	end
	Telemetry.economy(player, "coins", "sink", spent, save.coins, "Shop", item)
	Telemetry.event(player, "supply_bought", 1, { item, RecapHireRules.place(rawPlace) })
	SupplyService.bought:Fire(player, item)
end

-- The item `player` has ready, or nil: with the switch off, no save, or nothing ready.
function SupplyService.readied(player: Player): string?
	if not LiveFlags.isOn(SupplyRules.FLAG) then
		return nil
	end
	local save = supplySave(player)
	return if save then SupplyRules.readied(save) else nil
end

-- Whether `item` is ready for its job: one of the ready mix with supplyStack on, else the one ready item.
function SupplyService.isReady(player: Player, item: string): boolean
	if not LiveFlags.isOn(SupplyRules.FLAG) then
		return false
	end
	local save = supplySave(player)
	return save ~= nil and SupplyRules.isReady(save, item, LiveFlags.isOn(SupplyRules.STACK_FLAG))
end

-- Spends one use of `item` because it did its job. False when the player had none (nothing is spent).
function SupplyService.use(player: Player, item: string): boolean
	if not LiveFlags.isOn(SupplyRules.FLAG) then
		return false
	end
	local save = supplySave(player)
	if save == nil or not SupplyRules.use(save, item) then
		return false
	end
	mirror(player)
	Telemetry.event(player, "supply_used", 1, { item })
	return true
end

-- A reward of `uses` of `item` (a quest, a check in day, an Index milestone). Returns the uses added and the coins
-- paid for what did not fit under SupplyRules.MAX; 0, 0 with the switch off or no save, so the caller pays its
-- usual reward.
function SupplyService.give(player: Player, item: string, uses: number): (number, number)
	if not LiveFlags.isOn(SupplyRules.FLAG) then
		return 0, 0
	end
	local save = supplySave(player)
	if save == nil then
		return 0, 0
	end
	local added, coins = SupplyRules.give(save, item, uses, LiveFlags.isOn(SupplyRules.SHOP_FLAG))
	if coins > 0 then
		WalletService.show(player)
	end
	if added > 0 or coins > 0 then
		mirror(player)
	end
	return added, coins
end

-- (issue 4357) Gives a kit the player just paid `price` coins for: what fits, and the price's share back for the rest
-- (SupplyRules.giveBought). False and nothing given with the switch off, no save, or no room for any of it.
function SupplyService.giveBought(
	player: Player,
	uses: { { item: string, uses: number } },
	price: number
): boolean
	if not LiveFlags.isOn(SupplyRules.FLAG) then
		return false
	end
	local save = supplySave(player)
	if save == nil or not SupplyRules.fits(save, uses) then
		return false
	end
	SupplyRules.giveBought(save, uses, price, LiveFlags.isOn(SupplyRules.SHOP_FLAG))
	for _, entry in uses do
		if entry.item == SupplyRules.SHAMPOO then
			turnOn(save)
		end
	end
	WalletService.show(player)
	mirror(player)
	return true
end

-- Pays the reward `key` (one of SupplyRules.REWARDS) and returns its words for the caller's notice, or nil with the
-- switch off, no save or a key that is not a reward: then nothing was given.
function SupplyService.reward(player: Player, key: string): string?
	local reward = SupplyRules.REWARDS[key]
	if reward == nil then
		return nil
	end
	local added, coins = SupplyService.give(player, reward.item, reward.uses)
	if added <= 0 and coins <= 0 then
		return nil
	end
	Telemetry.event(player, "supply_earned", added, { reward.item, key })
	if coins > 0 then
		local save = DataService.get(player)
		Telemetry.economy(
			player,
			"coins",
			"source",
			coins,
			if save then save.coins else coins,
			"Gameplay",
			"supply_over"
		)
	end
	return SupplyRules.rewardText(reward.item, added, coins)
end

function SupplyService.Init(_services: { [string]: any }) end

function SupplyService.Start()
	NetService.on("RequestReadySupply", { perSecond = 3, burst = 6 }, onReady)
	NetService.on("RequestBuySupply", { perSecond = 1, burst = 2 }, onBuy)
	Players.PlayerRemoving:Connect(function(player: Player)
		cleaned[player] = nil
		quietUntil[player] = nil
	end)
	task.spawn(function()
		while true do
			-- the save loads a moment after the player joins, and the switch can change: looked at each second
			for _, player in Players:GetPlayers() do
				mirror(player)
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return SupplyService
