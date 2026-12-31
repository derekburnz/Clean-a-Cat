--!strict
-- EventTallyService (switch eventTally, issue 4826): counts a few custom events in our own DataStore as Telemetry sends
-- them (EventTallyRules has which and why). Every FLUSH_SECONDS, and as the server closes, this server's counts go into
-- the hour's entry with one UpdateAsync. No player's name or id is kept. With the switch off it counts nothing.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CountQueueRules = require(Shared:WaitForChild("CountQueueRules"))
local EventTallyRules = require(Shared:WaitForChild("EventTallyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local FunnelService = require(script.Parent:WaitForChild("FunnelService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local TRIES = 2
local CLOSE_WAIT = 2 -- seconds the last players' leaves get to arrive before the counts of a closing server go out
local CLOSE_MOST = 10

local EventTallyService = {}

local hours: { [string]: EventTallyRules.Counts } = {} -- not in the store yet, by UTC hour
local flushing = false

-- One more of event `name`. Also for what happens with no player here to send it for (NotifyService's come_back).
function EventTallyService.add(name: string, fields: { string }?, device: string)
	if not LiveFlags.isOn(EventTallyRules.FLAG) then
		return
	end
	local row = EventTallyRules.row(name, fields, device)
	if row == nil then
		return
	end
	local hour = EventTallyRules.hourKey(os.time())
	hours[hour] = EventTallyRules.merge({ counts = hours[hour] }, { [row] = 1 }).counts
end

local function count(player: Player, name: string, _value: number?, fields: { string }?)
	if EventTallyRules.EVENTS[name] ~= nil and LiveFlags.isOn(EventTallyRules.FLAG) then
		EventTallyService.add(name, fields, FunnelService.deviceOf(player))
	end
end

local function write(hour: string, counts: EventTallyRules.Counts): boolean
	for try = 1, TRIES do
		local ok, err = pcall(function()
			local store = DataStoreService:GetDataStore(
				if RunService:IsStudio()
					then EventTallyRules.STUDIO_STORE
					else EventTallyRules.STORE
			)
			store:UpdateAsync(hour, function(old: unknown)
				return EventTallyRules.merge(old, counts)
			end)
		end)
		if ok then
			return true
		end
		if try == TRIES then
			warn(`[EventTallyService] counts not written, kept for the next time: {err}`)
		else
			task.wait(3)
		end
	end
	return false
end

-- Moves this server's counts to the store. Yields. An hour that could not be written is kept.
local function flush()
	if flushing then
		return
	end
	flushing = true
	local sending = hours
	hours = {}
	for hour, counts in sending do
		if not write(hour, counts) then
			hours[hour] = EventTallyRules.merge({ counts = hours[hour] }, counts).counts
		end
	end
	flushing = false
end

function EventTallyService.Init(_services: { [string]: any }) end

function EventTallyService.Start()
	Telemetry.onEvent(count)
	Telemetry.onLost(function(name: string, why: string)
		EventTallyService.add(CountQueueRules.LOST, { name, why }, "")
	end)
	task.spawn(function()
		while true do
			task.wait(EventTallyRules.FLUSH_SECONDS)
			flush()
		end
	end)
	game:BindToClose(function()
		if next(hours) == nil and not LiveFlags.isOn(EventTallyRules.FLAG) then
			return
		end
		task.wait(CLOSE_WAIT)
		local deadline = os.clock() + CLOSE_MOST
		while flushing and os.clock() < deadline do
			task.wait(0.2)
		end
		flush()
	end)
end

return EventTallyService
