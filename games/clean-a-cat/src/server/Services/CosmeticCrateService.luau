--!strict
-- CosmeticCrateService: Cosmetic Crates held and opened (CosmeticCrateRules, switch cosmeticCrates, issue 4743).
--   OpenCosmeticCrate()   the player's own tap on the Crates window's card. The server checks: switch on, save loaded,
--                         one held. It rolls one prize from the very list the card shows (CosmeticCrateRules.roll), so
--                         a look never comes twice: the look goes into the save's bellsItems and can be worn at once,
--                         a finished rarity pays its coins. The answer is CosmeticCrateOpened(prize, owned before).
-- `give` adds crates from every source and is the only way in. Held, luck and looks show to the client as Player
-- attributes, so the card's chances are this player's own.
-- (oneLookCrate, issue 5171) The crate holds the decor pieces too: DecorCrateService says which this player can still get
-- and builds the one won. A build that fails puts the crate back. The Market sells the crate (TownStallService, `sells`).
-- (firstWalls, issue 5200) A player with no patterned wallpaper gets one from their next crate (FirstWallRules): it goes
-- into the save as a bought one does and waits to be put on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local FirstWallRules = require(Shared:WaitForChild("FirstWallRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local DecorCrateService = require(script.Parent:WaitForChild("DecorCrateService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local CosmeticCrateService = {}

local SKU = "cosmetic_crate"
local rng = Random.new()

function CosmeticCrateService.on(): boolean
	return CosmeticCrateRules.on()
end

local function ownedOf(player: Player, save: any): { string }
	local looks = CosmeticCrateRules.owned(save.bellsItems, save.adventOpened)
	return if CosmeticCrateRules.one()
		then CosmeticCrateRules.withBuilt(looks, DecorCrateService.pool(player))
		else looks
end

-- The looks owned as the chance list reads them: with the mark while the next crate is the wallpaper one.
local function listOf(player: Player, save: any): { string }
	local owned = ownedOf(player, save)
	if FirstWallRules.due(CatPassRules.clean(save.catPass).wear) then
		table.insert(owned, FirstWallRules.MARK)
	end
	return owned
end

local function put(player: Player, attribute: string, value: any)
	if player:GetAttribute(attribute) ~= value then
		player:SetAttribute(attribute, value)
	end
end

local function show(player: Player)
	local save = DataService.get(player) :: any
	if save == nil or not CosmeticCrateService.on() then
		put(player, CosmeticCrateRules.ATTRIBUTE, nil)
		put(player, CosmeticCrateRules.OWNED_ATTRIBUTE, nil)
		put(player, CosmeticCrateRules.LUCK_ATTRIBUTE, nil)
		return
	end
	local owned = listOf(player, save)
	local luck = CosmeticCrateRules.luck(save.cosmeticLuck, save.bellsGacha)
	-- the count last: a client that draws on it reads the other two as they are now
	put(player, CosmeticCrateRules.OWNED_ATTRIBUTE, table.concat(owned, ","))
	put(player, CosmeticCrateRules.LUCK_ATTRIBUTE, CosmeticCrateRules.luckLeft(luck, owned))
	put(player, CosmeticCrateRules.ATTRIBUTE, CosmeticCrateRules.clean(save.cosmeticCrates))
end

local function payCoins(player: Player, save: any, coins: number)
	save.coins += coins
	WalletService.show(player)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", SKU)
end

-- Adds `count` crates to the player's save. `source` is for analytics ("quest", "play_gift"). Crates past the most a
-- save holds pay their coins at once. False with the switch off or no save: the caller gives what it gave before.
function CosmeticCrateService.give(player: Player, count: number, source: string): boolean
	local save = DataService.get(player) :: any
	if save == nil or not CosmeticCrateService.on() or count < 1 then
		return false
	end
	local held, coins = CosmeticCrateRules.add(save.cosmeticCrates, count)
	save.cosmeticCrates = held
	if coins > 0 then
		payCoins(player, save, coins)
	end
	show(player)
	Telemetry.event(player, "crate_earned", count, { source, CosmeticCrateRules.KIND })
	return true
end

-- The Cosmetic Crates `player` holds, 0 with the switch off.
function CosmeticCrateService.held(player: Player): number
	local save = DataService.get(player) :: any
	return if save and CosmeticCrateService.on()
		then CosmeticCrateRules.clean(save.cosmeticCrates)
		else 0
end

-- (oneLookCrate) Whether the Market sells `player` a crate now.
function CosmeticCrateService.sells(player: Player): boolean
	local save = DataService.get(player) :: any
	return save ~= nil
		and CosmeticCrateRules.sells(
			CosmeticCrateRules.clean(save.cosmeticCrates),
			ownedOf(player, save)
		)
end

-- Puts look `id` in the save beside every entry already there: one a newer server wrote stays too.
local function addLook(save: any, id: string)
	local items: { unknown } = if type(save.bellsItems) == "table" then save.bellsItems else {}
	table.insert(items, id)
	save.bellsItems = items
	local sources: { [string]: unknown } = if type(save.bellsSource) == "table"
		then save.bellsSource
		else {}
	sources[id] = CosmeticCrateRules.SOURCE
	save.bellsSource = sources
end

-- Opens one held crate: the prize, now in the save (its coins are the caller's to pay), and the looks owned before it.
-- Nil with none held, or a decor piece that could not be built, the crate back in the save.
local function openOne(player: Player, save: any): (string?, { string })
	local held = CosmeticCrateRules.clean(save.cosmeticCrates)
	if held <= 0 then
		return nil, {}
	end
	save.cosmeticCrates = held - 1
	local owned = listOf(player, save)
	local luck = CosmeticCrateRules.luck(save.cosmeticLuck, save.bellsGacha)
	local prize, after = CosmeticCrateRules.roll(owned, luck, rng:NextNumber())
	if CosmeticCrateRules.decorOf(prize) and not DecorCrateService.build(player, prize) then
		save.cosmeticCrates = held
		return nil, owned
	end
	save.cosmeticLuck = after
	if CosmeticCrateRules.lookOf(prize) then
		addLook(save, prize)
	elseif FirstWallRules.isWall(prize) then
		local pass = CatPassRules.clean(save.catPass)
		PatternLookRules.give(pass.wear, prize)
		save.catPass = pass
	end
	Telemetry.event(
		player,
		"crate_opened",
		1,
		{ CosmeticCrateRules.KIND, CosmeticCrateRules.rarityOf(prize), prize }
	)
	return prize, owned
end

-- The looks won are in the save: they can be worn, and one goes on by itself while its slot is empty.
local function wear(player: Player, looks: { string })
	for _, id in looks do
		local look = CosmeticCrateRules.lookOf(id)
		if look then
			PassWearService.gotten(player, look.kind, id, CosmeticCrateRules.SOURCE)
		elseif FirstWallRules.isWall(id) then
			PassWearService.refresh(player) -- in the window's lists, not on: the player puts it on
		end
	end
	if #looks > 0 and ChristmasRules.on() then
		-- the Event Booth's tiles, while the event is still in the game
		local save = DataService.get(player) :: any
		if save then
			NetService.fire(player, "BellItems", ChristmasRules.cleanOwned(save.bellsItems))
		end
	end
end

-- (crateOpenAll) Opens up to `most` of the crates `player` holds. Returns the looks won, the coins paid, how many were
-- opened and the decor pieces built. OpenAllService tells the player, in one summary.
function CosmeticCrateService.openAll(
	player: Player,
	most: number
): ({ string }, number, number, { string })
	local save = DataService.get(player) :: any
	local looks: { string } = {}
	local decor: { string } = {}
	local coins, opened = 0, 0
	if save == nil or not CosmeticCrateService.on() then
		return looks, coins, opened, decor
	end
	while opened < most do
		local prize = openOne(player, save)
		if prize == nil then
			break
		end
		opened += 1
		local pays = CosmeticCrateRules.coinsOf(prize)
		if pays then
			coins += pays
		elseif CosmeticCrateRules.decorOf(prize) then
			table.insert(decor, prize)
		else
			table.insert(looks, prize)
		end
	end
	if coins > 0 then
		payCoins(player, save, coins)
	end
	if opened > 0 then
		wear(player, looks)
		show(player)
	end
	return looks, coins, opened, decor
end

local function onOpen(player: Player, ...: unknown)
	local save = DataService.get(player) :: any
	if select("#", ...) > 0 or save == nil or not CosmeticCrateService.on() then
		return
	end
	local prize, before = openOne(player, save)
	if prize then
		local coins = CosmeticCrateRules.coinsOf(prize)
		if coins then
			payCoins(player, save, coins)
		end
		NetService.fire(player, CosmeticCrateRules.OPENED, prize, table.concat(before, ","))
		wear(player, { prize })
	end
	show(player)
end

function CosmeticCrateService.Init(_services: { [string]: any }) end

function CosmeticCrateService.Start()
	NetService.on(CosmeticCrateRules.REMOTE, { perSecond = 1, burst = 2 }, onOpen)
	DataService.onLoaded:Connect(show)
	PassWearService.got:Connect(show) -- a look got elsewhere: its chance goes to the others at once
	DecorCrateService.poolChanged:Connect(show) -- (oneLookCrate) a piece built elsewhere: the same
	local flags = { CosmeticCrateRules.ONE_FLAG, FirstWallRules.FLAG }
	table.move(FirstWallRules.NEEDS, 1, #FirstWallRules.NEEDS, #flags + 1, flags) -- CosmeticCrateRules.FLAG too
	for _, flag in flags do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					show(player)
				end
			end)
	end
end

return CosmeticCrateService
