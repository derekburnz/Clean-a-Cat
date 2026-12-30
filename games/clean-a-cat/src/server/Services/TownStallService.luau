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
-- (switch stallStock, issue 3576) The stock stall: a restock every 5 minutes, six rows with a count each (a slot
-- bought up to its count), pet crates and the Decor Crate. The Decor Crate's piece is rolled here from the pieces the
-- player can still get, each the same chance, the list the card showed. The random rows are left out for a player
-- whose PolicyService info restricts paid random items, or until that info is read.
-- (switch oneLookCrate, issue 5171) The Decor Crate's row sells the Cosmetic Crate, at the same price and count, to hold
-- and open in Crates; the row is left out while CosmeticCrateService.sells says no, and without stallTrim, whose Odds
-- button is where its chances show.
-- (switch marketMore, issue 5217) Four more rows. A wallpaper is bought as Looks > Spa decor sells it (one the save has
-- is never sold twice) and goes on at once; the rest are kits, decor and pets as above.
-- (issue 5216) A decor row's `open` is false only for a piece the player has (its card shows the tick). One that waits
-- for another build is sold in any order when a Decor Crate would give it so (decorAny), else its row is left out.
-- (switch marketFree, issue 4172) A player's first Market item is free: until the save has taken it
-- (save.marketFree, top level) the stock starts with the free Wash Kit in slot TownStallRules.FREE_SLOT, and
-- BuyStallItem(FREE_SLOT, window) gives it once for good. The same checks as a buy (switches, save, at the stall, the
-- running window); the save is marked before the give, so two fast taps give one kit. No coins, nothing random.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local BuildService = require(script.Parent:WaitForChild("BuildService"))
local CosmeticCrateService = require(script.Parent:WaitForChild("CosmeticCrateService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local DecorCrateService = require(script.Parent:WaitForChild("DecorCrateService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local TownStallService = {}

local TICK_SECONDS = 20 -- how often the clock is looked at for a restock
local STOCK_TICK_SECONDS = 1 -- (stallStock) the same, for the 5 minute restock
local MAX_WINDOW = 2 ^ 31 -- a window number past any real clock
local POLICY_TRIES = 3
local POLICY_WAIT = 5

local randomOk: { [Player]: boolean } = {} -- (stallStock) the player's policy allows random items; nil not read yet
local reading: { [Player]: boolean } = {}
local rng = Random.new()

local function on(): boolean
	return LiveFlags.isOn(TownStallRules.FLAG) and SpaLayout.ring()
end

local function stockOn(): boolean
	return TownStallRules.stockOn(LiveFlags.isOn)
end

-- (stallStock) Reads the player's policy once, a few tries; anything but a clear "not restricted" keeps the random
-- rows away. Sends the stall again when read. Yields.
local function readPolicy(player: Player)
	if reading[player] or randomOk[player] ~= nil then
		return
	end
	reading[player] = true
	local allowed = false
	for _ = 1, POLICY_TRIES do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if player.Parent ~= Players then
			reading[player] = nil
			return
		end
		if ok and type(info) == "table" then
			allowed = (info :: any).ArePaidRandomItemsRestricted == false
			break
		end
		task.wait(POLICY_WAIT)
	end
	reading[player] = nil
	randomOk[player] = allowed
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

-- (marketFree) Whether this save may still take the Market's free first item.
local function freeOpen(save: any): boolean
	return TownStallRules.freeOn(LiveFlags.isOn) and save.marketFree ~= true
end

-- Whether decor piece `id` may be built before the builds that come before it: the Decor Crate's pieces, with decorAny.
local function anyOrder(id: string): boolean
	return LiveFlags.isOn(DecorCrateRules.ANY_FLAG)
		and table.find(TownStallRules.DECOR_CRATE_POOL, id) ~= nil
end

-- Whether decor piece `id` is not the player's yet and only waits for another build: not for sale, and not theirs.
local function waits(player: Player, id: string): boolean
	return not BuildService.canGiveBuilt(player, id, anyOrder(id))
		and BuildService.canGiveBuilt(player, id, true)
end

-- Whether the offer is this player's to buy, coins aside: a decor piece must be one the stall may build for them.
local function isOpen(player: Player, offer: TownStallRules.Offer): boolean
	local kind = TownStallRules.kindOf(offer)
	if TownStallRules.isRandom(offer) and randomOk[player] ~= true then
		return false
	end
	if kind == TownStallRules.WALLPAPER then
		local save = DataService.get(player) :: any
		return save ~= nil
			and not PatternLookRules.owns(CatPassRules.clean(save.catPass).wear, offer.id)
	elseif kind == TownStallRules.DECOR then
		return BuildService.canGiveBuilt(player, offer.id, anyOrder(offer.id))
	elseif kind == TownStallRules.DECOR_CRATE then
		if CosmeticCrateRules.one() then
			return LiveFlags.isOn(TownStallRules.TRIM_FLAG) and CosmeticCrateService.sells(player)
		end
		-- (decorCrates) a held crate opens later, and pays coins when every piece is built
		return DecorCrateService.on() or #DecorCrateService.pool(player) > 0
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
	local stocked = stockOn()
	if stocked and randomOk[player] == nil then
		task.spawn(function()
			readPolicy(player)
			if randomOk[player] ~= nil then
				send(player)
			end
		end)
	end
	local window = TownStallRules.windowFor(os.time(), stocked)
	local record = if stocked
		then TownStallRules.cleanBuys(save.stall, window)
		else TownStallRules.clean(save.stall, window)
	local items: { TownStallRules.Item } = {}
	if stocked and freeOpen(save) then
		-- (marketFree) the free first item, ahead of the stock
		local free = TownStallRules.freeOffer()
		table.insert(items, {
			slot = free.slot,
			id = free.id,
			price = 0,
			bought = false,
			open = true,
			kind = free.kind,
			left = 1,
			free = true,
		})
	end
	for _, offer in TownStallRules.offersFor(window, LiveFlags.isOn, stocked) do
		if stocked and TownStallRules.isRandom(offer) and randomOk[player] ~= true then
			continue -- (stallStock) no random rows for a player whose policy restricts them, or not read yet
		end
		if
			TownStallRules.kindOf(offer) == TownStallRules.DECOR_CRATE
			and CosmeticCrateRules.one()
			and not isOpen(player, offer)
		then
			continue
		end
		if TownStallRules.kindOf(offer) == TownStallRules.DECOR and waits(player, offer.id) then
			continue
		end
		local left = if stocked then TownStallRules.leftFor(offer, record) else nil
		table.insert(items, {
			slot = offer.slot,
			id = offer.id,
			price = offer.price,
			rarity = offer.rarity,
			bought = if left ~= nil
				then left <= 0
				else table.find(record.bought, offer.slot) ~= nil,
			open = isOpen(player, offer),
			kind = offer.kind,
			left = left,
			pool = if TownStallRules.kindOf(offer) == TownStallRules.DECOR_CRATE
				then DecorCrateService.pool(player)
				else nil,
		})
	end
	local stock: TownStallRules.Stock = {
		window = window,
		nextAt = TownStallRules.nextAtFor(window, stocked),
		items = items,
		stock = stocked,
	}
	NetService.fire(player, TownStallRules.STOCK, stock)
end

local function sendAll()
	for _, player in Players:GetPlayers() do
		send(player)
	end
end

-- Gives `offer`; true and, for a crate, the whole line to show ("Fish Tank from the Decor Crate is yours!").
local function give(player: Player, offer: TownStallRules.Offer): (boolean, string?)
	local kind = TownStallRules.kindOf(offer)
	if kind == TownStallRules.CRATE then
		return PetService.give(player, offer.id, 1), nil
	elseif kind == TownStallRules.DECOR_CRATE and CosmeticCrateRules.one() then
		return CosmeticCrateService.give(player, 1, "market"),
			`{CosmeticCrateRules.NAME} is yours! Open it in Crates`
	elseif kind == TownStallRules.DECOR_CRATE and DecorCrateService.on() then
		-- (decorCrates, issue 3582) a crate to hold and open from the Crates window
		return DecorCrateService.give(player, 1),
			`{TownStallRules.DECOR_CRATE_NAME} is yours! Open it in Crates`
	elseif kind == TownStallRules.DECOR_CRATE then
		local piece = TownStallRules.decorPick(DecorCrateService.pool(player), rng:NextNumber())
		if piece == nil or not DecorCrateService.build(player, piece) then
			return false, nil
		end
		Telemetry.event(player, "stall_decor_crate", 1, { piece })
		local name = TownStallRules.nameOf({
			slot = offer.slot,
			id = piece,
			price = 0,
			kind = TownStallRules.DECOR,
		})
		return true, `{name} from the {TownStallRules.DECOR_CRATE_NAME} is yours!`
	end
	if kind == TownStallRules.PET then
		return PetService.givePet(player, offer.id, 1), nil
	elseif kind == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(offer.id)
		if bundle == nil then
			return false, nil
		end
		if SupplyService.giveBought(player, bundle.uses, offer.price) then
			return true, nil
		end
		return false, "You have plenty of supplies"
	elseif kind == TownStallRules.DECOR then
		return BuildService.giveBuilt(player, offer.id, anyOrder(offer.id)), nil
	elseif kind == TownStallRules.WALLPAPER then
		local save = DataService.get(player) :: any
		local pass = CatPassRules.clean(save.catPass)
		if not PatternLookRules.give(pass.wear, offer.id) then
			return false, nil
		end
		save.catPass = pass
		PassWearService.bought(player, offer.id)
		return true, `{TownStallRules.nameOf(offer)} is on your walls!`
	end
	return false, nil
end

-- (marketFree) The free first item's take: BuyStallItem(FREE_SLOT, window). Once per player for good.
local function onFree(player: Player, rawWindow: unknown)
	local asked = Guard.int(rawWindow, 0, MAX_WINDOW)
	if asked == nil or not on() or not stockOn() then
		return
	end
	if asked ~= TownStallRules.windowFor(os.time(), true) then
		send(player) -- a restock came while the card was open: show the new stock instead
		return
	end
	local save = DataService.get(player)
	if save == nil or not atStall(player) then
		return
	end
	if not freeOpen(save) then
		send(player)
		return
	end
	local offer = TownStallRules.freeOffer()
	local bundle = TownStallRules.bundle(offer.id)
	if bundle == nil then
		return
	end
	-- taken first, so a second tap in the same moment finds it gone
	save.marketFree = true
	local any = false
	for _, entry in bundle.uses do
		local added, coins = SupplyService.give(player, entry.item, entry.uses)
		any = any or added > 0 or coins > 0
	end
	if not any then
		save.marketFree = nil -- nothing could be given: it stays theirs to take
		send(player)
		return
	end
	WalletService.show(player)
	Telemetry.event(player, "stall_bought", 1, { offer.slot, offer.id }) -- slot "free": no new event name
	NetService.done(player, `{TownStallRules.say(offer)} is yours, free!`)
	send(player)
end

local function onBuy(player: Player, rawSlot: unknown, rawWindow: unknown)
	if rawSlot == TownStallRules.FREE_SLOT then
		onFree(player, rawWindow)
		return
	end
	local stocked = stockOn()
	local slot = Guard.oneOf(
		rawSlot,
		if stocked then TownStallRules.stockSlots(LiveFlags.isOn) else TownStallRules.SLOTS
	)
	local asked = Guard.int(rawWindow, 0, MAX_WINDOW)
	if slot == nil or asked == nil or not on() then
		return
	end
	local window = TownStallRules.windowFor(os.time(), stocked)
	if asked ~= window then
		send(player) -- a restock came while the card was open: show the new stock instead
		return
	end
	local save = DataService.get(player)
	if save == nil or not atStall(player) then
		return
	end
	local offer = TownStallRules.offerFor(window, slot, LiveFlags.isOn, stocked)
	local record = if stocked
		then TownStallRules.cleanBuys(save.stall, window)
		else TownStallRules.clean(save.stall, window)
	if offer == nil then
		return
	end
	local open = isOpen(player, offer)
	local may = if stocked
		then TownStallRules.canBuyStock(true, offer, record, save.coins, open)
		else TownStallRules.canBuy(true, offer, record, save.coins, open)
	if not may then
		send(player)
		return
	end
	-- coins leave the save first, so a failed give puts them back and nothing is paid twice
	local coins = save.coins
	save.coins = coins - offer.price
	local given, words = give(player, offer)
	if not given then
		save.coins = coins
		WalletService.show(player)
		if words then
			NetService.notice(player, words, "warning")
		end
		send(player)
		return
	end
	table.insert(record.bought, slot)
	save.stall = record
	WalletService.show(player)
	Telemetry.economy(player, "coins", "sink", offer.price, save.coins, "Shop", `stall_{offer.id}`)
	Telemetry.event(player, "stall_bought", 1, { slot, offer.id })
	NetService.done(player, words or `{TownStallRules.say(offer)} is yours!`)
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
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownStallRules.STOCK_FLAG)
		:Connect(later)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownStallRules.FREE_FLAG)
		:Connect(later)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CosmeticCrateRules.ONE_FLAG)
		:Connect(later)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownStallRules.MORE_FLAG)
		:Connect(later)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DecorCrateRules.ANY_FLAG)
		:Connect(later)
	Players.PlayerRemoving:Connect(function(player: Player)
		randomOk[player] = nil
		reading[player] = nil
	end)
	task.spawn(function()
		local was = TownStallRules.windowFor(os.time(), stockOn())
		while true do
			task.wait(if stockOn() then STOCK_TICK_SECONDS else TICK_SECONDS)
			local now = TownStallRules.windowFor(os.time(), stockOn())
			if now ~= was then
				was = now
				sendAll() -- the restock: every player's card and slot pictures show the new stock
			end
		end
	end)
end

return TownStallService
