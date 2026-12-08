--!strict
-- ProfileService: the Profile card's numbers (ProfileRules, switch profile, issue 2192). Off by default.
--
-- While the switch is on it counts, into the save's optional `profile` record, what the save did not hold: hand
-- washes, coins earned, the best star score, Legendary cats washed, friend washes, crates opened, and this week's
-- time played and builds finished. It hears the events the game already logs (Telemetry.onEvent, onEconomy, onHook),
-- so nothing in the wash, build or pet code calls it. A new UTC week (LeaderboardRules.week) starts the week's
-- counters at 0.
--
-- RequestProfile() takes no arguments and is rate limited (1 a second, burst 2); the answer, Profile(view), goes to
-- that player only and holds their own display name and numbers, never another player's.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ProfileRules = require(Shared:WaitForChild("ProfileRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local TICK_SECONDS = 5

local ProfileService = {}

local lastTick: { [Player]: number } = {} -- os.clock() of each player's last counted tick
local lastBuilds: { [Player]: number } = {} -- builds finished at the last tick

local function on(): boolean
	return LiveFlags.isOn(ProfileRules.FLAG)
end

local function countTrue(map: unknown): number
	local n = 0
	if type(map) == "table" then
		for _, value in map :: { [any]: any } do
			if value ~= nil and value ~= false then
				n += 1
			end
		end
	end
	return n
end

-- The save's record for this week, written back into the save's own table (a newer server's keys in it are kept).
local function recordOf(save: any): ProfileRules.Record
	local record = ProfileRules.clean(save.profile, LeaderboardRules.week(os.time()))
	local raw = save.profile
	if type(raw) ~= "table" then
		raw = {}
		save.profile = raw
	end
	raw.week, raw.all, raw.wk = record.week, record.all, record.wk
	return record
end

local function add(player: Player, key: string, n: number)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	ProfileRules.add(recordOf(save), key, n)
end

local function onEvent(player: Player, name: string, value: number?)
	if name == "wash_done" then
		add(player, "washes", 1)
	elseif name == "wash_stars" then
		add(player, "bestStars", value or 0)
	elseif name == "friend_wash_done" then
		add(player, "friendWashes", 1)
	elseif name == "crate_opened" then
		add(player, "pets", 1)
	end
end

local function onEconomy(
	player: Player,
	currency: string,
	flow: string,
	transactionType: string,
	sku: string,
	amount: number
)
	-- coins from a Robux purchase are not "earned" (issue 2257)
	if
		currency == "coins"
		and flow == "source"
		and not ProfileRules.fromRobux(transactionType, sku)
	then
		add(player, "coins", amount)
	end
end

local function onHook(player: Player, name: string)
	if name == ProfileRules.HOOK_LEGENDARY then
		add(player, "legendary", 1)
	end
end

local function tick(player: Player, now: number)
	local save = DataService.get(player)
	local last = lastTick[player]
	lastTick[player] = now
	local builds = if save then countTrue(save.stations) else 0
	local before = lastBuilds[player]
	lastBuilds[player] = builds
	if save == nil or not on() or last == nil then
		return
	end
	local record = recordOf(save)
	ProfileRules.add(record, "seconds", now - last)
	if before ~= nil and builds > before then
		ProfileRules.add(record, "builds", builds - before)
	end
end

local function onRequest(player: Player)
	if not on() then
		return
	end
	local save = DataService.get(player) :: any
	if save == nil then
		return
	end
	local badges = save.badges
	local facts: ProfileRules.Facts = {
		playSeconds = Telemetry.played(player) or save.playSeconds or 0,
		badgeWashes = if type(badges) == "table" and type(badges.washes) == "number"
			then badges.washes
			else 0,
		pets = if type(save.pets) == "table" then #save.pets else 0,
		builds = countTrue(save.stations),
	}
	NetService.fire(
		player,
		ProfileRules.REMOTE,
		ProfileRules.view(player.DisplayName, recordOf(save), facts)
	)
end

function ProfileService.Init(_services: { [string]: any }) end

function ProfileService.Start()
	NetService.on(ProfileRules.REQUEST, { perSecond = 1, burst = 2 }, onRequest)
	Telemetry.onEvent(onEvent)
	Telemetry.onEconomy(onEconomy)
	Telemetry.onHook(onHook)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastTick[player] = nil
		lastBuilds[player] = nil
	end)
	task.spawn(function()
		while true do
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				tick(player, now)
			end
			task.wait(TICK_SECONDS)
		end
	end)
end

return ProfileService
