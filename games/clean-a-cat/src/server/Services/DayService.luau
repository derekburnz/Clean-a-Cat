--!strict
-- DayService: day events (DayRules, switch dayEvents, issue 1576). Nothing is read or saved: the event comes from
-- the clock alone (Workspace:GetServerTimeNow(), the same on every server and device), so every server runs the
-- same event at the same moment with no publish.
--
--   DayService.current()   the event applied now (a DayRules.EVENTS id), or nil in a gap or with the switch off.
--                          SpaService reads it for the roll (Lucky Day), a hand wash's tip (Big Tips Day) and
--                          bow coins (Bow Day). A helper's wash never reads it.
--
-- What runs is mirrored into ReplicatedStorage attributes (DayRules.ATTRIBUTE and the three beside it) for the
-- screen's line and its drop down, for the shown chances (ChanceBoardController, QueueWindowController) and for
-- the hand's speed on Quick Wash Day (ScrubController).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local DayRules = require(Shared:WaitForChild("DayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CHECK_SECONDS = 1

local DayService = {}

-- True while the short cycle runs (switch dayCycle, issue 1736): a 15 minute event, then 5 minutes with none.
local function short(): boolean
	return LiveFlags.isOn(DayRules.CYCLE_FLAG)
end

-- True while Speedy Build Day is in the set (switch buildDay, issue 1994). (buildInstant, issue 4733) Never while builds
-- take no time: a day of faster builds would give nothing.
local function withBuild(): boolean
	return LiveFlags.isOn(DayRules.BUILD_FLAG) and not BuildRules.allNow(LiveFlags.isOn)
end

function DayService.current(): string?
	return DayRules.current(
		Workspace:GetServerTimeNow(),
		LiveFlags.isOn(DayRules.FLAG),
		short(),
		withBuild()
	)
end

-- (eventDing, issue 4028) The first day event to start after `after` (Unix seconds), or nil with the switch off.
-- NotifyService queues the event message from it.
function DayService.nextStart(after: number): DayRules.Start?
	if not LiveFlags.isOn(DayRules.FLAG) then
		return nil
	end
	return DayRules.nextStart(after, short(), withBuild())
end

-- (buildDay) When a build of `seconds` started at `now` (os.time()) ends: quicker inside Speedy Build Day windows
-- ahead, a whole second. Plain `now + seconds` with dayEvents or buildDay off.
function DayService.buildEnds(now: number, seconds: number): number
	return math.ceil(
		DayRules.finishAt(now, seconds, LiveFlags.isOn(DayRules.FLAG), short(), withBuild())
	)
end

local function setIf(name: string, value: any)
	if ReplicatedStorage:GetAttribute(name) ~= value then
		ReplicatedStorage:SetAttribute(name, value)
	end
end

local function update()
	local state: DayRules.State? = if LiveFlags.isOn(DayRules.FLAG)
		then DayRules.at(Workspace:GetServerTimeNow(), short(), withBuild())
		else nil
	setIf(DayRules.ATTRIBUTE, if state then state.event else nil)
	setIf(DayRules.ENDS_ATTRIBUTE, if state then state.ends else nil)
	setIf(DayRules.NEXT_ATTRIBUTE, if state then state.next else nil)
	setIf(DayRules.NEXT_AT_ATTRIBUTE, if state then state.nextAt else nil)
end

function DayService.Init(_services: { [string]: any }) end

function DayService.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DayRules.FLAG)
		:Connect(update)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DayRules.CYCLE_FLAG)
		:Connect(update)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DayRules.BUILD_FLAG)
		:Connect(update)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BuildRules.ALL_NOW_FLAG)
		:Connect(update)
	task.spawn(function()
		while true do
			update()
			task.wait(CHECK_SECONDS)
		end
	end)
end

return DayService
