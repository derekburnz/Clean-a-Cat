--!strict
-- AdventController: the advent calendar on the client (switch advent with christmasEvent, issue 2178; AdventRules).
-- It reads the Player attribute AdventOpened that AdventService keeps (nil while the calendar is not running), works
-- out each door's state from the server's clock, and feeds the Event Booth window's calendar button and the card
-- (UI/AdventCard). A tap on today's door sends OpenAdventDoor(door); the server checks the day and pays, and the card
-- changes only when its answer comes back. The next door's time shows as a clock time in the player's own clock.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local AdventController = {}

local TICK_SECONDS = 20 -- a new UTC day turns the next door gold without a rejoin

local player = Players.LocalPlayer

local function now(): number
	local shift = if RunService:IsStudio()
		then Workspace:GetAttribute(AdventRules.SHIFT_ATTRIBUTE)
		else nil
	return math.floor(Workspace:GetServerTimeNow())
		+ (if type(shift) == "number" then math.floor(shift) else 0)
end

local function running(at: number): boolean
	return player:GetAttribute(AdventRules.OPENED_ATTRIBUTE) ~= nil
		and AdventRules.running(
			LiveFlags.isOn(AdventRules.FLAG),
			LiveFlags.isOn(AdventRules.EVENT_FLAG),
			at
		)
end

-- "7:00 PM" in the player's own clock and language.
local function clock(at: number): string
	local ok, text = pcall(function()
		return DateTime.fromUnixTimestamp(at):FormatLocalTime("LT", "en-us")
	end)
	return if ok then text else os.date("%H:%M", at)
end

local function refresh()
	local at = now()
	local on = running(at)
	local opened = AdventRules.decode(player:GetAttribute(AdventRules.OPENED_ATTRIBUTE))
	local today = if on then AdventRules.today(opened, at, on) else nil
	local nextAt = if on and today == nil then AdventRules.nextAt(at) else nil
	UI.setAdvent(on, today ~= nil, {
		doors = if on then AdventRules.doors(opened, at, on) else {},
		nextText = if nextAt then clock(nextAt) else nil,
	})
end

function AdventController.Init(_controllers: { [string]: any }) end

function AdventController.Start()
	UI.onAdventOpen(function(door: number)
		local at = now()
		local on = running(at)
		local opened = AdventRules.decode(player:GetAttribute(AdventRules.OPENED_ATTRIBUTE))
		if AdventRules.canOpen(door, opened, at, on) ~= nil then
			Remotes.event(AdventRules.REMOTE):FireServer(door)
		end
	end)
	player:GetAttributeChangedSignal(AdventRules.OPENED_ATTRIBUTE):Connect(refresh)
	Workspace:GetAttributeChangedSignal(AdventRules.SHIFT_ATTRIBUTE):Connect(refresh)
	for _, flag in { AdventRules.FLAG, AdventRules.EVENT_FLAG } do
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
