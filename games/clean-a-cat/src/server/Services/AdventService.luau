--!strict
-- AdventService: the advent calendar on the server (AdventRules, issue 2178), behind the switch advent with
-- christmasEvent and only inside the event's dates on the server's clock. One remote, checked and rate limited:
--   OpenAdventDoor(door)   door 1 to 24, only on its own UTC day (and the next with adventTwoDays; with adventToday
--                          only its own US Eastern day, so never yesterday's) and only once;
--                          it pays that door's reward
-- The save keeps the doors opened (save.adventOpened); a missed day is never given back. The rewards go through
-- CheckinService.give (coins, spa supplies, a Bubble Crate; with snowCrate doors 12 and 22 add a Snow Crate); door 24 also gives the big star, owned for good from the
-- opened list (AdventRules.ownsStar). The Player attribute AdventOpened shows the opened doors while the calendar runs.
-- The clock is the event's (ChristmasRules.now): its test shift EventClockShift works in Studio and on dev, never live.
-- Nothing here costs Robux, nothing is random and no bells are paid (the booth's gift is the daily bells).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local AdventService = {}

local TICK_SECONDS = 30

-- the event clock: os.time() plus the dev test shift (ChristmasRules.now, issue 2226; never on live)
local function now(): number
	return ChristmasRules.now()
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
	local span: AdventRules.Span = AdventRules.span(
		LiveFlags.isOn(AdventRules.LONG_FLAG),
		LiveFlags.isOn(AdventRules.TODAY_FLAG)
	)
	local door = AdventRules.canOpen(rawDoor, opened, at, on, span)
	if door == nil then
		return
	end
	-- the door is saved as opened before it pays, so nothing pays twice
	table.insert(opened, door)
	table.sort(opened)
	save.adventOpened = opened
	local reward = AdventRules.REWARDS[door]
	CheckinService.give(player, save, reward, 1, "advent")
	-- (snowCrate, issue 2673) doors 12 and 22 add a Snow Crate on top; with the switch off they are as before
	local snowOn = LiveFlags.isOn(CrateRules.SNOW_FLAG)
	local snow = AdventRules.snowCrates(door, snowOn)
	if snow > 0 then
		PetService.give(player, CrateRules.SNOW_KIND, snow)
	end
	if door == AdventRules.STAR_DOOR then
		-- (adventStar, issue 2225) the kept star: worn by itself while no theme is on, and listed in the windows
		PassWearService.gotten(player, PassWearRules.THEME, AdventRules.STAR)
	end
	show(player)
	NetService.notice(
		player,
		`Door {door}: {AdventRules.rewardText(door, snowOn)}!`,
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
