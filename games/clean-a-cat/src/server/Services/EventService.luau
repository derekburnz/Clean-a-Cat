--!strict
-- EventService: live events (EventRules, switch liveEvents, issue 1399). Once a minute it reads the events list the
-- events workflow writes (DataStore EventRules.STORE, entry EventRules.ENTRY); every few seconds it works out what
-- runs now on the server clock, so every server starts and ends an event together with no publish. What runs is
-- mirrored into ReplicatedStorage attributes for the banner: Event_<effect> (the value) and Event_<effect>Ends.
--
--   EventService.value(effect)   the running value of an effect (EventRules.EFFECTS), or nil when none runs or the
--                                switch is off. SpaService reads "coins" (EventRules.coinExtra)
--
-- A failed read keeps the last list, so a DataStore hiccup never ends an event early. Studio reads the list with
-- "_dev" after the store's name, as the switches do.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventRules = require(Shared:WaitForChild("EventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local READ_SECONDS = 60
local CHECK_SECONDS = 5

local EventService = {}

local events: { EventRules.Event } = {}
local running: EventRules.Running = {}

function EventService.value(effect: string): number?
	if not LiveFlags.isOn(EventRules.FLAG) or not EventRules.APPLIED[effect] then
		return nil
	end
	local now = running[effect]
	return if now ~= nil and os.time() < now.ends then now.value else nil
end

-- The event that starts next (its id and start), or nil with the switch off or none coming. NotifyService queues the
-- event message from it (switch eventNotify).
function EventService.nextStarting(): EventRules.Event?
	if not LiveFlags.isOn(EventRules.FLAG) then
		return nil
	end
	return EventRules.nextStarting(events, os.time())
end

-- The running event behind an effect (its id, for freeBow's count), or nil as value() would be.
function EventService.eventOf(effect: string): string?
	if EventService.value(effect) == nil then
		return nil
	end
	local now = running[effect]
	return if now then now.id else nil
end

local function setIf(name: string, value: any)
	if ReplicatedStorage:GetAttribute(name) ~= value then
		ReplicatedStorage:SetAttribute(name, value)
	end
end

local function update()
	running = if LiveFlags.isOn(EventRules.FLAG) then EventRules.running(events, os.time()) else {}
	for _, cap in EventRules.EFFECTS do
		local now = if EventRules.APPLIED[cap.name] then running[cap.name] else nil
		local name = EventRules.ATTRIBUTE_PREFIX .. cap.name
		setIf(name, if now then now.value else nil)
		setIf(name .. EventRules.ENDS_SUFFIX, if now then now.ends else nil)
	end
end

local function read(store: DataStore)
	local ok, value = pcall(function()
		return store:GetAsync(EventRules.ENTRY)
	end)
	if ok then
		events = EventRules.list(value)
	end
end

function EventService.Init(_services: { [string]: any }) end

function EventService.Start()
	local name = EventRules.STORE .. (if RunService:IsStudio() then "_dev" else "")
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	if not ok then
		warn(`EventService: no DataStore ({store}); no live events run`)
		return
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. EventRules.FLAG)
		:Connect(update)
	task.spawn(function()
		local lastRead = -math.huge
		while true do
			if LiveFlags.isOn(EventRules.FLAG) and os.clock() - lastRead >= READ_SECONDS then
				lastRead = os.clock()
				read(store :: DataStore)
			end
			update()
			task.wait(CHECK_SECONDS)
		end
	end)
end

return EventService
