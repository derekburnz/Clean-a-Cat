--!strict
-- CodeService: codes typed in the store's Codes tab (CodeRules, switch codes, issue 1769). The code list is read from
-- the DataStore entry CodeRules.STORE / KEY (written by tools/opencloud/codes.sh, never in the repo) when the first
-- code comes in and each READ_SECONDS after. RedeemCode(text): the text is normalized and compared here only, never
-- kept or shown to anyone. A known code that has not ended and that this save has not used pays its reward once
-- (coins, crates or spa supplies, all free things) and goes in the save's codesUsed; every other answer, too fast
-- included, is the same CodeResult(false); with the switch codeWhy on the answer also names why (CodeRules.why). The player's own used codes go with each answer, and once when the save
-- loads, to that player only, for the tab's list.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CodeRules = require(Shared:WaitForChild("CodeRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local CodeService = {}

local list: { [string]: CodeRules.Code } = {}
local readAt = -math.huge
local reading = false
-- guess times by UserId, kept past a leave so a rejoin to this server does not reset the limit (issue 2946)
local tries: { [number]: { number } } = {}
local TRIES_KEPT = 60 -- seconds after a leave before a player's guesses are forgotten (CodeRules.canTry's minute)

local function on(): boolean
	return LiveFlags.isOn(CodeRules.FLAG)
end

-- Reads the list again when it is older than READ_SECONDS; a failed read keeps the last good list. Yields.
local function freshList(): { [string]: CodeRules.Code }
	if reading or os.clock() - readAt < CodeRules.READ_SECONDS then
		return list
	end
	reading = true
	local ok, raw = pcall(function()
		return DataStoreService:GetDataStore(CodeRules.STORE):GetAsync(CodeRules.KEY)
	end)
	reading = false
	if ok then
		list = CodeRules.cleanList(raw)
		readAt = os.clock()
	end
	return list
end

local function usedList(used: { string }): { CodeRules.Used }
	local pictures: { CodeRules.Used } = {}
	local told = LiveFlags.isOn(CodeRules.REWARDS_FLAG)
	for _, code in used do
		local known = list[code]
		if told and known then
			-- (codeRewards) what the code gave: its own picture, how many and its name
			local shown = CodeRules.shown(known.reward)
			table.insert(
				pictures,
				{ code = code, icon = shown.icon, amount = shown.amount, name = shown.name }
			)
			continue
		end
		table.insert(
			pictures,
			{ code = code, icon = if known then CodeRules.picture(known.reward) else "Gift" }
		)
	end
	return pictures
end

-- The answer to one player: ok (nil for the list alone), the reward's picture, their used codes and (switch codeWhy,
-- a false answer only) why it paid nothing, or (codeRewards, a true answer only) what it paid, in words.
local function answer(
	player: Player,
	ok: boolean?,
	icon: string?,
	save: any?,
	why: string?,
	got: string?
)
	local used = if save then CodeRules.cleanUsed(save.codesUsed) else {}
	local reason = if ok == false and LiveFlags.isOn(CodeRules.WHY_FLAG) then why or "bad" else nil
	NetService.fire(player, CodeRules.RESULT, ok, icon, usedList(used), reason, got)
end

-- Pays `reward` into `save` and returns what was paid, in words. Nil when nothing could be paid (a crate kind or supply
-- this server does not know).
local function pay(player: Player, save: any, reward: CodeRules.Reward): string?
	local coins = reward.coins
	if coins then
		save.coins += coins
		WalletService.show(player)
		Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", "code")
		return CodeRules.gotWords(reward)
	end
	local crate = reward.crate
	if crate then
		local ok = PetService.give(player, crate, reward.count)
		if ok then
			Telemetry.event(player, "crate_earned", reward.count, { "code" })
		end
		return if ok then CodeRules.gotWords(reward) else nil
	end
	local supply = reward.supply
	if supply then
		local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
		local added, paid = SupplyService.give(player, supply, reward.count)
		return if added > 0 or paid > 0 then CodeRules.gotWords(reward, added, paid) else nil
	end
	return nil
end

local function onRedeem(player: Player, rawText: unknown)
	if not on() then
		return
	end
	local allowed, kept = CodeRules.canTry(tries[player.UserId] or {}, os.clock())
	tries[player.UserId] = kept
	local save = DataService.get(player)
	if not allowed or save == nil then
		answer(player, false, nil, save, "wait")
		return
	end
	local code = CodeRules.normalize(rawText)
	local codes = if code then freshList() else list
	local used = CodeRules.cleanUsed((save :: any).codesUsed)
	local reward = CodeRules.check(codes, used, code, os.time())
	if player.Parent ~= Players or reward == nil or code == nil then
		answer(player, false, nil, save, CodeRules.why(codes, used, code, os.time()))
		return
	end
	-- kept as used before paying, so a second try in the same moment can never pay twice
	local now = CodeRules.remember(CodeRules.prune(used, codes, os.time()), code);
	(save :: any).codesUsed = now
	local got = pay(player, save, reward)
	if got == nil then
		-- nothing was paid (a crate kind or supply this server does not know), so the code stays usable
		(save :: any).codesUsed = used
		answer(player, false, nil, save, "wait")
		return
	end
	Telemetry.event(player, "code_redeemed", 1, { CodeRules.picture(reward) })
	if LiveFlags.isOn(CodeRules.REWARDS_FLAG) then
		answer(player, true, CodeRules.shown(reward).icon, save, nil, got)
	else
		answer(player, true, CodeRules.picture(reward), save)
	end
end

function CodeService.Init(_services: { [string]: any }) end

function CodeService.Start()
	-- the exact limits (one each 2 seconds, 10 a minute) are CodeRules.canTry's, which answers "no"; this only stops
	-- a flood before it reaches the handler
	NetService.on(CodeRules.REMOTE, { perSecond = 1, burst = 3 }, onRedeem)
	DataService.onLoaded:Connect(function(player: Player, save: any)
		if not on() then
			return
		end
		if LiveFlags.isOn(CodeRules.REWARDS_FLAG) and #CodeRules.cleanUsed(save.codesUsed) > 0 then
			-- (codeRewards) the list first, so a code used on an earlier visit still says what it gave. Players who
			-- join together wait for the one read.
			freshList()
			while reading do
				task.wait(0.2)
			end
			if player.Parent ~= Players then
				return
			end
		end
		answer(player, nil, nil, save)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		local id = player.UserId
		task.delay(TRIES_KEPT, function()
			if Players:GetPlayerByUserId(id) == nil then
				tries[id] = nil
			end
		end)
	end)
end

return CodeService
