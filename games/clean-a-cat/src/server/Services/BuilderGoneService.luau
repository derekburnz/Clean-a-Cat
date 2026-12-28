--!strict
-- BuilderGoneService: what players paid for when the Second Builder pass and Finish now left the game (issue 4735,
-- BuilderGoneRules, switch builderGone with buildInstant).
--
--   - A save that holds the pass gets its swap once: at the join (after Roblox has said which passes the player owns,
--     so it is never one they already paid for), when the pass is bought later (Roblox's own page can still sell it), or
--     when the switches go on while the player is here. One line says what it became.
--   - A Finish now receipt Roblox still sends is paid in coins; none can be bought (PurchaseService.retire).
--
-- The gift and its mark go into the save together with no yield between them, so a crash can't give it twice. With the
-- switch off it does nothing; what was given stays.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local AllPassesRules = require(Shared:WaitForChild("AllPassesRules"))
local BuilderGoneRules = require(Shared:WaitForChild("BuilderGoneRules"))
local FinishRules = require(Shared:WaitForChild("FinishRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local LooksPackService = require(script.Parent:WaitForChild("LooksPackService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassService = require(script.Parent:WaitForChild("PassService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))
local WorkerService = require(script.Parent:WaitForChild("WorkerService"))

local BuilderGoneService = {}

-- Seconds after a join's passes are known: the loading screen is gone by then, so the one line is seen. A player who
-- leaves sooner has had nothing yet and gets both at the next join.
BuilderGoneService.SAY_AFTER = 8

local ready: { [Player]: boolean } = {} -- this player's passes are known and they are in the game

local function on(): boolean
	return BuilderGoneRules.on(LiveFlags.isOn)
end

local function pay(player: Player, save: SaveSchema.Save, coins: number, from: string)
	save.coins += coins
	WalletService.show(player)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", from)
end

-- The looks packs this player could buy now.
local function packsLeft(save: SaveSchema.Save): { string }
	local out: { string } = {}
	for _, key in LooksPackRules.KEYS do
		if
			LooksPackRules.selling(key, LiveFlags.isOn)
			and not LooksPackRules.owns((save :: any).packs, key)
		then
			table.insert(out, key)
		end
	end
	return out
end

local function swap(player: Player)
	local save = DataService.get(player)
	if
		save == nil
		or not ready[player]
		or not LiveFlags.isOn(Passes.FLAG)
		or not BuilderGoneRules.due(save.passes, LiveFlags.isOn)
	then
		return
	end
	-- from the save, never from a session's test grants
	local every = save.passes[AllPassesRules.KEY] == true
	local given = BuilderGoneRules.pick(function(key: string): boolean
		return save.passes[key] == true or (every and Passes.id(key) ~= nil)
	end, packsLeft(save))
	save.passes[BuilderGoneRules.MARK] = true
	local name = `{BuilderGoneRules.COINS} coins`
	if given.kind == "pass" and given.key then
		local key: string = given.key
		save.passes[key] = true
		name = StarterRules.NAMES[key] or Passes.INFO[key].name
		WorkerService.quietly(function() -- the line below says it once
			PassService.grant(player, key, true)
		end)
	elseif given.kind == "pack" and given.key then
		local pack = LooksPackRules.packOf(given.key)
		name = `the {if pack then pack.name else given.key}`
		LooksPackService.give(player, save, given.key)
	else
		pay(player, save, BuilderGoneRules.COINS, "builder_swap")
	end
	NetService.notice(player, BuilderGoneRules.swapText(name))
end

-- The grant of a Finish now that Roblox still sends: its worth in coins.
local function lateFinish(tier: number): PurchaseService.Grant
	return function(player: Player, save: SaveSchema.Save, _receipt): boolean
		local coins = BuilderGoneRules.FINISH_COINS[tier]
		pay(player, save, coins, "finish_late")
		NetService.notice(player, BuilderGoneRules.finishText(coins))
		return true
	end
end

function BuilderGoneService.Init(_services: { [string]: any })
	for index, tier in FinishRules.TIERS do
		PurchaseService.retire(tier.key, on, lateFinish(index))
	end
end

function BuilderGoneService.Start()
	PassService.checked:Connect(function(player: Player)
		-- (adHold) not behind Roblox's pre-roll ad, where nobody would see the line
		AdHold.onConnected(player, function()
			task.wait(BuilderGoneService.SAY_AFTER)
			if player.Parent == Players then
				ready[player] = true
				swap(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		ready[player] = nil
	end)
	PassService.changed:Connect(function(player: Player, key: string)
		if key == BuilderGoneRules.PASS or key == BuilderGoneRules.EVERY then
			task.defer(swap, player) -- after every feature has heard of the pass
		end
	end)
	for _, flag in { BuilderGoneRules.FLAG, BuilderGoneRules.NEEDS, Passes.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					swap(player)
				end
			end)
	end
end

return BuilderGoneService
