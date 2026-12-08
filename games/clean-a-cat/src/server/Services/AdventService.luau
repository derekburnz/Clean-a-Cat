--!strict
-- AdventService: the advent calendar on the server (AdventRules, issue 2178), behind the switch advent with
-- christmasEvent and only inside the event's dates on the server's clock. One remote, checked and rate limited:
--   OpenAdventDoor(door)   door 1 to 24, only on its own UTC day and only once; it pays that door's reward
-- The save keeps the doors opened (save.adventOpened); a missed day is never given back. The rewards go through
-- CheckinService.give (coins, spa supplies, a Bubble Crate); door 24 also gives the big star, owned for good from the
-- opened list (AdventRules.ownsStar). The Player attribute AdventOpened shows the opened doors while the calendar runs.
-- In Studio only, the Workspace attribute AdventTestShift moves the clock by that many seconds for a test.
-- Nothing here costs Robux, nothing is random and no bells are paid (the booth's gift is the daily bells).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local AdventService = {}

local TICK_SECONDS = 30

local function now(): number
	local shift = if RunService:IsStudio()
		then Workspace:GetAttribute(AdventRules.SHIFT_ATTRIBUTE)
		else nil
	return os.time() + (if type(shift) == "number" then math.floor(shift) else 0)
end

local function running(): boolean
	return AdventRules.running(
		LiveFlags.isOn(AdventRules.FLAG),
		LiveFlags.isOn(AdventRules.EVENT_FLAG),
		now()
	)
end

local function show(player: Player)
	local save = DataService.get(player)
	local text: string? = nil
	if save ~= nil and running() then
		text = AdventRules.encode(AdventRules.clean(save.adventOpened))
	end
	if player:GetAttribute(AdventRules.OPENED_ATTRIBUTE) ~= text then
		player:SetAttribute(AdventRules.OPENED_ATTRIBUTE, text)
	end
end

local function onOpen(player: Player, rawDoor: unknown, ...: unknown)
	if select("#", ...) > 0 then
		return
	end
	local at = now()
	local on = running()
	local save = DataService.get(player)
	if save == nil or not on then
		return
	end
	local opened = AdventRules.clean(save.adventOpened)
	local door = AdventRules.canOpen(rawDoor, opened, at, on)
	if door == nil then
		return
	end
	-- the door is saved as opened before it pays, so nothing pays twice
	table.insert(opened, door)
	table.sort(opened)
	save.adventOpened = opened
	local reward = AdventRules.REWARDS[door]
	CheckinService.give(player, save, reward, 1, "advent")
	show(player)
	NetService.notice(
		player,
		`Door {door}: {reward.text}!`,
		"info",
		AdventRules.iconOf(reward, door)
	)
	Telemetry.event(player, "advent_door", door)
end

function AdventService.Init(_services: { [string]: any }) end

function AdventService.Start()
	NetService.on(AdventRules.REMOTE, { perSecond = 1, burst = 2 }, onOpen)
	DataService.onLoaded:Connect(function(player: Player)
		show(player)
	end)
	-- the calendar opens and closes on the clock and the switches, so the attribute follows them
	task.spawn(function()
		local was: boolean? = nil
		while true do
			local on = running()
			if on ~= was then
				was = on
				for _, player in Players:GetPlayers() do
					show(player)
				end
			end
			task.wait(TICK_SECONDS)
		end
	end)
end

return AdventService
