--!strict
-- DecorCrateService: Decor Crates held and opened (DecorCrateRules, switch decorCrates, issue 3582).
--   OpenDecorCrate()   the player's own tap on the Crates window's Decor Crate card. The server checks: switch on, save
--                      loaded, one held. It picks one piece the player can still get (BuildService.canGiveBuilt), each
--                      the same chance, the list the card showed, and builds it at once; with none left it pays
--                      DecorCrateRules.REFUND coins. The crate leaves the save first; a build that fails puts it back.
-- The count shows as the Player attribute DecorCrateRules.ATTRIBUTE and the pieces still to get as POOL_ATTRIBUTE (ids
-- joined by commas), so the card's chances are this player's own. DecorCrateService.give adds crates (the stall).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Signal = require(Shared:WaitForChild("Signal"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local BuildService = require(script.Parent:WaitForChild("BuildService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local StationService = require(script.Parent:WaitForChild("StationService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local DecorCrateService = {}

-- (oneLookCrate, issue 5171) The pieces a player can still get have changed: the Cosmetic Crate holds them too.
DecorCrateService.poolChanged = Signal.new() :: Signal.Signal<Player>

local rng = Random.new()
local POOL_SECONDS = 10 -- how often a holder's pieces are looked at again (a build started or finished elsewhere)

function DecorCrateService.on(): boolean
	return LiveFlags.isOn(DecorCrateRules.FLAG)
end

-- The pieces this player can still get from a Decor Crate: with decorAny every piece not built, running or ready;
-- without it only those the Build window would let them build now.
function DecorCrateService.pool(player: Player): { string }
	local out: { string } = {}
	local anyOrder = LiveFlags.isOn(DecorCrateRules.ANY_FLAG)
	for _, id in TownStallRules.decorCrateShown(LiveFlags.isOn) do
		if BuildService.canGiveBuilt(player, id, anyOrder) then
			table.insert(out, id)
		end
	end
	return out
end

-- Builds `id`, one of the pool's pieces, at once. False when it can not be given any more.
function DecorCrateService.build(player: Player, id: string): boolean
	return BuildService.giveBuilt(player, id, LiveFlags.isOn(DecorCrateRules.ANY_FLAG))
end

local function show(player: Player)
	local save = DataService.get(player) :: any
	local value: number? = nil
	if save and DecorCrateService.on() then
		value = DecorCrateRules.clean(save.decorCrates)
	end
	if player:GetAttribute(DecorCrateRules.ATTRIBUTE) ~= value then
		player:SetAttribute(DecorCrateRules.ATTRIBUTE, value)
	end
	local pool: string? = if value ~= nil
		then table.concat(DecorCrateService.pool(player), ",")
		else nil
	if player:GetAttribute(DecorCrateRules.POOL_ATTRIBUTE) ~= pool then
		player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, pool)
		DecorCrateService.poolChanged:Fire(player)
	end
end

-- Adds `count` Decor Crates to the player's save, up to MAX. False with the switch off, no save or no room.
function DecorCrateService.give(player: Player, count: number): boolean
	local save = DataService.get(player) :: any
	if save == nil or not DecorCrateService.on() or count <= 0 then
		return false
	end
	local held = DecorCrateRules.clean(save.decorCrates)
	if held >= DecorCrateRules.MAX then
		return false
	end
	save.decorCrates = math.min(DecorCrateRules.MAX, held + math.floor(count))
	show(player)
	return true
end

-- Tells the player what the crate gave: (decorRoll, issue 4508) the roll plays and its pop up names the prize, so the
-- notice stays away; with that switch off, the notice.
local function tell(player: Player, prize: string, pool: { string }, text: string)
	if LiveFlags.isOn(DecorCrateRules.ROLL_FLAG) then
		NetService.fire(player, DecorCrateRules.OPENED, prize, table.concat(pool, ","))
	else
		NetService.done(player, text)
	end
end

-- Opens one held crate: the piece it built, or COINS with every piece built (the caller pays), and the pieces it could
-- give. Nil with none held or a build that failed, the crate back in the save.
local function openOne(player: Player, save: any): (string?, { string })
	local held = DecorCrateRules.clean(save.decorCrates)
	if held <= 0 then
		return nil, {}
	end
	save.decorCrates = held - 1 -- the crate leaves first
	local pool = DecorCrateService.pool(player)
	local piece = TownStallRules.decorPick(pool, rng:NextNumber())
	if piece == nil then
		return DecorCrateRules.COINS, pool
	end
	if not DecorCrateService.build(player, piece) then
		save.decorCrates = held
		return nil, pool
	end
	Telemetry.event(player, "decor_crate_open", 1, { piece })
	return piece, pool
end

local function payCoins(player: Player, save: any, coins: number)
	save.coins += coins
	WalletService.show(player)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", "decor_crate")
end

-- The Decor Crates `player` holds, 0 with the switch off.
function DecorCrateService.held(player: Player): number
	local save = DataService.get(player) :: any
	return if save and DecorCrateService.on() then DecorCrateRules.clean(save.decorCrates) else 0
end

-- (crateOpenAll, issue 4589) Opens up to `most` of the Decor Crates `player` holds. Returns the pieces built, the coins
-- paid and how many were opened. OpenAllService tells the player, in one summary.
function DecorCrateService.openAll(player: Player, most: number): ({ string }, number, number)
	local save = DataService.get(player) :: any
	local pieces: { string } = {}
	local coins, opened = 0, 0
	if save == nil or not DecorCrateService.on() then
		return pieces, coins, opened
	end
	while opened < most do
		local prize = openOne(player, save)
		if prize == nil then
			break
		end
		opened += 1
		if prize == DecorCrateRules.COINS then
			coins += DecorCrateRules.REFUND
		else
			table.insert(pieces, prize)
		end
	end
	if coins > 0 then
		payCoins(player, save, coins)
	end
	if opened > 0 then
		show(player)
	end
	return pieces, coins, opened
end

local function onOpen(player: Player)
	if not DecorCrateService.on() then
		return
	end
	local save = DataService.get(player) :: any
	if save == nil then
		return
	end
	local piece, pool = openOne(player, save)
	if piece == nil then
		show(player)
		return
	end
	if piece == DecorCrateRules.COINS then
		payCoins(player, save, DecorCrateRules.REFUND)
		tell(
			player,
			DecorCrateRules.COINS,
			pool,
			`You have every decor! +{DecorCrateRules.REFUND} coins`
		)
		show(player)
		return
	end
	local name =
		TownStallRules.nameOf({ slot = "s2", id = piece, price = 0, kind = TownStallRules.DECOR })
	tell(player, piece, pool, `{name} is in your spa!`)
	show(player)
end

function DecorCrateService.Init(_services: { [string]: any }) end

function DecorCrateService.Start()
	NetService.on(DecorCrateRules.REMOTE, { perSecond = 1, burst = 2 }, onOpen)
	DataService.onLoaded:Connect(show)
	StationService.onDrawn(function(player: Player)
		if DecorCrateService.on() then
			show(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(POOL_SECONDS)
			if DecorCrateService.on() then
				for _, player in Players:GetPlayers() do
					show(player)
				end
			end
		end
	end)
	for _, flag in { DecorCrateRules.FLAG, DecorCrateRules.ANY_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					show(player)
				end
			end)
	end
end

return DecorCrateService
