--!strict
-- AdventService: the Christmas advent calendar (AdventRules, switch advent, issue 1394). It keeps the Player attribute
-- AdventDoors (one letter per door: opened, ready or later) up to date from the save and the server clock, and opens
-- a door on RequestAdventDoor (door: 1 to 24, 2 a second): the server checks the switch, the dates and that the door
-- is ready, marks it in the save and pays its prize through CheckinService.give. Nothing comes from the client but
-- the door's number, and the client's clock is never read.
--
-- A Lucky Hour door adds to the check in card's Lucky Hour, which runs while checkinPlus is on (CheckinService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 20 -- how often the doors are looked at again (a new door at 17:00 UTC, the close on Jan 3)

local AdventService = {}

local function show(player: Player)
	local save = DataService.get(player)
	local value: string? = nil
	if save ~= nil and LiveFlags.isOn(AdventRules.FLAG) then
		local now = os.time()
		local year = AdventRules.season(now)
		if year ~= nil then
			-- a copy of the record, so only opening a door ever writes the save
			local record = table.clone(save.advent) :: { [string]: any }
			AdventRules.fresh(record, year)
			value = AdventRules.encode(AdventRules.states(record, year, now))
		end
	end
	if player:GetAttribute(AdventRules.ATTRIBUTE) ~= value then
		player:SetAttribute(AdventRules.ATTRIBUTE, value)
	end
end

local function onDoor(player: Player, rawDoor: unknown)
	if not LiveFlags.isOn(AdventRules.FLAG) then
		return
	end
	local door = Guard.int(rawDoor, 1, AdventRules.DOORS)
	local save = DataService.get(player)
	if door == nil or save == nil then
		return
	end
	local prize = AdventRules.open(save.advent :: any, door, os.time())
	if prize == nil then
		show(player) -- not ready: the client's view was old
		return
	end
	CheckinService.give(player, save, prize, 1, "advent")
	show(player)
	NetService.notice(player, `Door {door}: {AdventRules.textFor(door)}!`)
	Telemetry.event(player, "advent_door", door)
end

function AdventService.Init(_services: { [string]: any }) end

function AdventService.Start()
	NetService.on(AdventRules.REMOTE, { perSecond = 2, burst = 3 }, onDoor)
	DataService.onLoaded:Connect(function(player: Player)
		show(player)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AdventRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				show(player)
			end
		end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				show(player)
			end
		end
	end)
end

return AdventService
