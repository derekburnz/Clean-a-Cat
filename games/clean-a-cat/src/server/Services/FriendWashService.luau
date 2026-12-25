--!strict
-- FriendWashService: helping at a Roblox friend's tub (FriendWashRules, switch friendWash, issue 2059).
--   RequestFriendWash()  no arguments: the server finds the tub the player stands at. It checks the switch, both
--   saves, that the tub is another player's, that Roblox says they are friends (VisitService), that the spa is open to
--   visitors, that nobody helps there already, today's cap and the distance. Then the first customer the owner's
--   helpers may take is the friend wash's cat. Every TICK_SECONDS the helper must still be by the tub; the owner's
--   Player attribute PROGRESS_ATTRIBUTE fills for the paw over the tub. Full: the customer leaves the owner's line
--   (SpaService.takeForWorker) and both are paid. Anything else (the helper walks off, either leaves, the line is
--   empty, the switch goes off) stops it, and nothing is paid. The cap is counted in the helper's save
--   (save.friendWash), so a rejoin does not reset it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local FriendWashRules = require(Shared:WaitForChild("FriendWashRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local BellService = require(script.Parent:WaitForChild("BellService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local IndexService = require(script.Parent:WaitForChild("IndexService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local VisitService = require(script.Parent:WaitForChild("VisitService"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local TICK_SECONDS = 0.25

local FriendWashService = {}

type Job = {
	owner: Player,
	kind: string,
	started: number,
	seconds: number,
}

local jobs: { [Player]: Job } = {} -- by helper
local helping: { [Player]: Player } = {} -- owner -> their helper

local REFUSALS: { [string]: string } = {
	stranger = "Only friends can help at this tub",
	closed = "This spa is closed to visitors right now",
	busy = "Someone is already helping here",
	cap = "You helped 20 friends today. Come back tomorrow!",
}

local function isOn(): boolean
	return LiveFlags.isOn(FriendWashRules.FLAG)
end

-- The helper's counter for today, made safe and kept in the save.
local function dayOf(save: SaveSchema.Save): FriendWashRules.Day
	local day = FriendWashRules.clean(save.friendWash, SaveSchema.day(save, os.time()))
	save.friendWash = day
	return day
end

local function showLeft(player: Player)
	local save = DataService.get(player)
	local value = if isOn() and save then FriendWashRules.left(dayOf(save)) else nil
	if player:GetAttribute(FriendWashRules.LEFT_ATTRIBUTE) ~= value then
		player:SetAttribute(FriendWashRules.LEFT_ATTRIBUTE, value)
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root :: BasePart else nil
end

-- How far `player` stands from `owner`'s tub; huge when either is not placed.
local function distanceTo(player: Player, owner: Player): number
	local slot = SpaLayout.slotOf(owner)
	local root = rootOf(player)
	if slot == nil or root == nil then
		return math.huge
	end
	return (root.Position - SpaLayout.slotTubSpot(slot).Position).Magnitude
end

-- The other player whose tub `player` stands nearest to, within reach.
local function tubOwnerNear(player: Player): Player?
	local best, bestDistance = nil, FriendWashRules.REACH
	for _, other in Players:GetPlayers() do
		if other == player then
			continue
		end
		local distance = distanceTo(player, other)
		if distance <= bestDistance then
			best, bestDistance = other, distance
		end
	end
	return best
end

local function stop(helper: Player, why: string?)
	local job = jobs[helper]
	if job == nil then
		return
	end
	jobs[helper] = nil
	if helping[job.owner] == helper then
		helping[job.owner] = nil
	end
	if job.owner.Parent == Players then
		job.owner:SetAttribute(FriendWashRules.PROGRESS_ATTRIBUTE, nil)
		job.owner:SetAttribute(FriendWashRules.CAT_ATTRIBUTE, nil)
		job.owner:SetAttribute(FriendWashRules.DIRT_ATTRIBUTE, nil)
	end
	if why and helper.Parent == Players then
		NetService.notice(helper, why, "warning")
	end
end

local function onRequest(helper: Player, ...: unknown)
	if select("#", ...) > 0 or not isOn() or jobs[helper] ~= nil then
		return
	end
	local save = DataService.get(helper)
	local owner = tubOwnerNear(helper)
	if save == nil or owner == nil or DataService.get(owner) == nil then
		return
	end
	local already: Player? = helping[owner]
	local ok, why = FriendWashRules.check(
		owner == helper,
		VisitService.areFriends(helper, owner),
		VisitService.open(owner),
		already ~= nil,
		FriendWashRules.left(dayOf(save)),
		distanceTo(helper, owner)
	)
	if not ok then
		local text = if why then REFUSALS[why] else nil
		if text then
			NetService.notice(helper, text, "warning")
		end
		return
	end
	local line = SpaService.lineForWorkers(owner)
	local place = FriendWashRules.pick(line)
	local entry = if place then line[place] else nil
	if entry == nil then
		NetService.notice(helper, "No cat is waiting here right now", "warning")
		return
	end
	jobs[helper] = {
		owner = owner,
		kind = entry.kind,
		started = os.clock(),
		seconds = FriendWashRules.seconds(entry.dirt),
	}
	helping[owner] = helper
	owner:SetAttribute(FriendWashRules.CAT_ATTRIBUTE, entry.kind)
	owner:SetAttribute(FriendWashRules.DIRT_ATTRIBUTE, DirtRules.clean(entry.dirt) or 1)
	owner:SetAttribute(FriendWashRules.PROGRESS_ATTRIBUTE, 0)
	NetService.notice(owner, `{helper.DisplayName} is helping at your tub!`, "info", entry.kind)
	Telemetry.event(helper, "friend_wash_started", 1)
end

local function pay(player: Player, coins: number, sku: string): boolean
	local save = DataService.get(player)
	if save == nil or player.Parent ~= Players then
		return false
	end
	save.coins += coins
	WalletService.show(player)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", sku)
	return true
end

local function finish(helper: Player, job: Job)
	local owner = job.owner
	local helperSave = DataService.get(helper)
	if helperSave == nil then
		stop(helper, nil)
		return
	end
	local day = dayOf(helperSave)
	if FriendWashRules.left(day) <= 0 then
		stop(helper, REFUSALS.cap)
		return
	end
	-- the cat it started with, or else the first one free now (a helper may have taken it meanwhile)
	local line = SpaService.lineForWorkers(owner)
	local place: number? = nil
	for at, entry in line do
		if entry.kind == job.kind and not entry.reserved then
			place = at
			break
		end
	end
	place = place or FriendWashRules.pick(line)
	local entry = if place then line[place] else nil
	local took: string?, tookDirt: number? = nil, nil
	if place and entry then
		took, tookDirt = SpaService.takeForWorker(owner, place, entry.kind, false)
	end
	if took == nil or tookDirt == nil then
		stop(helper, "The cat went home before the wash was done")
		return
	end
	local kind: string, dirt: number = took :: string, tookDirt :: number
	stop(helper, nil)
	day.count += 1
	local coins = FriendWashRules.coins(kind, dirt)
	if pay(owner, coins, "FriendWashOwner") then
		IndexService.stamp(owner, kind, "washed")
		NetService.notice(owner, `+{coins} coins: {helper.DisplayName} washed {kind}`, "info", kind)
	end
	if pay(helper, coins, "FriendWashHelper") then
		BellService.earn(helper, FriendWashRules.BELL_SOURCE)
		local left = FriendWashRules.left(day)
		NetService.notice(
			helper,
			`+{coins} coins for helping {owner.DisplayName}! {left} friend washes left today`,
			"info",
			kind
		)
		Telemetry.event(helper, "friend_wash_done", 1)
	end
	showLeft(helper)
end

local function tick()
	local now = os.clock()
	for helper, job in jobs do
		local owner = job.owner
		if not isOn() or helper.Parent ~= Players or owner.Parent ~= Players then
			stop(helper, nil)
		elseif distanceTo(helper, owner) > FriendWashRules.REACH then
			stop(helper, "You walked away, so the wash stopped")
		elseif not VisitService.open(owner) then
			stop(helper, REFUSALS.closed)
		else
			local progress = FriendWashRules.progress(job.started, job.seconds, now)
			if progress >= 1 then
				finish(helper, job)
			elseif owner:GetAttribute(FriendWashRules.PROGRESS_ATTRIBUTE) ~= progress then
				owner:SetAttribute(FriendWashRules.PROGRESS_ATTRIBUTE, progress)
			end
		end
	end
end

function FriendWashService.Init(services: { [string]: any })
	services.AssetStashService.inPlay(function(): unknown
		return jobs
	end)
end

function FriendWashService.Start()
	NetService.on(FriendWashRules.REMOTE, { perSecond = 1, burst = 2 }, onRequest)
	DataService.onLoaded:Connect(function(player: Player, _save: SaveSchema.Save)
		showLeft(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		stop(player, nil)
		local helper = helping[player]
		if helper then
			stop(helper, "Your friend left, so the wash stopped")
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FriendWashRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				showLeft(player)
			end
		end)
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			tick()
		end
	end)
end

return FriendWashService
