--!strict
-- AdventController: the advent calendar on the client (switch advent with christmasEvent, issue 2178; AdventRules).
-- It reads the Player attribute AdventOpened that AdventService keeps (nil while the calendar is not running), works
-- out each door's state from the server's clock, and feeds the Event Booth window's calendar button and the card
-- (UI/AdventCard). A tap on today's door sends OpenAdventDoor(door); the server checks the day and pays, and the card
-- changes only when its answer comes back. The next door's time shows as a clock time in the player's own clock.
-- (issue 2337) The calendar is offered (its ways in show) whenever both switches are on and the event has not ended,
-- also before the start, when every door is closed and the card says when it opens (AdventViewRules.offered).
-- AdventController.view() gives the board on the square (AdventBoardController) the same state.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local AdventViewRules = require(Shared:WaitForChild("AdventViewRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local AdventController = {}

local TICK_SECONDS = 20 -- a new UTC day turns the next door gold without a rejoin

local player = Players.LocalPlayer

-- (adventSnappy, issue 3578) doors tapped and sent, not yet in the server's list: door -> os.clock time it gives up
local pending: { [number]: number } = {}

-- the server's clock with the event's test shift (ChristmasRules.now, issue 2226; never on live)
local function now(): number
	return math.floor(Workspace:GetServerTimeNow()) + (ChristmasRules.now() - os.time())
end

local function running(at: number): boolean
	return player:GetAttribute(AdventRules.OPENED_ATTRIBUTE) ~= nil
		and AdventRules.running(
			LiveFlags.isOn(AdventRules.FLAG),
			LiveFlags.isOn(AdventRules.EVENT_FLAG),
			at
		)
end

-- how long each door stays open: adventToday (one US Eastern day, issue 3802) wins over adventTwoDays
local function span(): AdventRules.Span
	return AdventRules.span(
		LiveFlags.isOn(AdventRules.LONG_FLAG),
		LiveFlags.isOn(AdventRules.TODAY_FLAG)
	)
end

-- "7:00 PM" in the player's own clock and language; with `day`, "Dec 12, 10:00 AM" (the date, not only the weekday,
-- so "Sat" is never read as a day that already passed; issue 2484).
local function clock(at: number, day: boolean?): string
	local ok, text = pcall(function()
		local time = DateTime.fromUnixTimestamp(at)
		local hours = time:FormatLocalTime("LT", "en-us")
		return if day then `{time:FormatLocalTime("MMM D", "en-us")}, {hours}` else hours
	end)
	if ok then
		return text
	elseif day then
		return os.date("%b %d, %H:%M", at)
	end
	return os.date("%H:%M", at)
end

export type View = {
	offered: boolean, -- a way in shows: both switches on and the event not over
	running: boolean, -- doors can open: the event runs and the server has sent the opened list
	opened: { number },
	today: number?, -- the door to tap now
}

-- The calendar's state now, for the card and the board on the square.
function AdventController.view(): View
	local at = now()
	local on = running(at)
	local opened = if on
		then AdventRules.decode(player:GetAttribute(AdventRules.OPENED_ATTRIBUTE))
		else {}
	if on and next(pending) ~= nil then
		-- (adventSnappy) a tapped door shows opened at once; the server's list takes over when it comes
		for door in pending do
			if table.find(opened, door) then
				pending[door] = nil
			end
		end
		opened = AdventViewRules.merge(opened, pending, os.clock())
	end
	return {
		offered = AdventViewRules.offered(
			LiveFlags.isOn(AdventRules.FLAG),
			LiveFlags.isOn(AdventRules.EVENT_FLAG),
			at
		),
		running = on,
		opened = opened,
		today = if on
			then AdventRules.today(opened, at, on, span())
			else nil,
	}
end

local changedListeners: { () -> () } = {}

-- fn() each time the calendar's state may have changed (a door opened, a switch, a new day).
function AdventController.onChanged(fn: () -> ())
	table.insert(changedListeners, fn)
end

local function refresh()
	local at = now()
	local view = AdventController.view()
	local nextAt = if view.running and view.today == nil then AdventRules.nextAt(at, span()) else nil
	UI.setAdvent(view.offered, view.today ~= nil, {
		doors = if view.offered
			then AdventRules.doors(
				view.opened,
				at,
				view.running,
				span()
			)
			else {},
		nextText = if nextAt then clock(nextAt) else nil,
		startText = if view.offered and AdventViewRules.early(at)
			then clock(ChristmasRules.START, true)
			else nil,
	})
	for _, fn in changedListeners do
		task.spawn(fn)
	end
end

function AdventController.Init(_controllers: { [string]: any }) end

function AdventController.Start()
	UI.onAdventOpen(function(door: number)
		local at = now()
		local on = running(at)
		local opened = AdventRules.decode(player:GetAttribute(AdventRules.OPENED_ATTRIBUTE))
		if
			AdventRules.canOpen(door, opened, at, on, span()) ~= nil
		then
			Remotes.event(AdventRules.REMOTE):FireServer(door)
			if LiveFlags.isOn(AdventViewRules.SNAPPY_FLAG) and pending[door] == nil then
				-- (adventSnappy) open it on the card now; if the server never lists it, it waits again
				pending[door] = os.clock() + AdventViewRules.PENDING_SECONDS
				refresh()
				task.delay(AdventViewRules.PENDING_SECONDS + 0.1, function()
					local ends = pending[door]
					if ends ~= nil and os.clock() >= ends then
						pending[door] = nil
						refresh()
					end
				end)
			end
		end
	end)
	player:GetAttributeChangedSignal(AdventRules.OPENED_ATTRIBUTE):Connect(refresh)
	Workspace:GetAttributeChangedSignal(ChristmasRules.SHIFT_ATTRIBUTE):Connect(refresh)
	for _, flag in { AdventRules.FLAG, AdventRules.EVENT_FLAG, AdventRules.LONG_FLAG, AdventRules.TODAY_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	task.spawn(function()
		while true do
			refresh()
			task.wait(TICK_SECONDS)
		end
	end)
end

return AdventController
