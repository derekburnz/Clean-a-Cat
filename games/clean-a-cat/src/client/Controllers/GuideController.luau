--!strict
-- Switch guideQuest (issue 1581, Design-Agent's half): feeds the side panel the guide quest's current step. The server
-- (GuideService) counts, pays and moves on; it sets the Player attributes GuideRules.AT_ATTRIBUTE and COUNT_ATTRIBUTE,
-- and this turns them into the panel's line (GuideViewRules.line).
--
-- Switch guideClaim (issue 1895): the panel's Claim asks the server for the done step's coins (GuideRules.CLAIM_REMOTE,
-- no arguments; the server checks everything). Switch guideGo (issue 1894): the panel's Go opens the window where the
-- step is done when its HUD button is on screen, else the floor arrow points at the place for GO_SECONDS. Go only
-- shows the way: it buys nothing and moves nobody.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local FloorTrail = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local JoinQuiet = require(Shared:WaitForChild("JoinQuiet"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local GuideController = {}

local player = Players.LocalPlayer

local function refresh()
	UI.setGuide(GuideViewRules.line(
		player:GetAttribute(GuideRules.AT_ATTRIBUTE),
		player:GetAttribute(GuideRules.COUNT_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.SMALL_FLAG), -- guideSmall: the step's smaller goal and pay (issue 1746)
		player:GetAttribute(GuideRules.READY_ATTRIBUTE)
	))
end

local BUILDER_SPOT = SpaLayout.BUILDER_SPOT
local trailToken = 0

-- (guideGo) the world place a Go points at, or nil when the spa has no such place yet
local function place(spot: string): Vector3?
	-- (noOldCrateArrow, issue 2492) where the held crate is now; no arrow while it is in the Pets window
	local crateAt = JoinQuiet.crateSpot(LiveFlags.isOn)
	if spot == "crate" and crateAt == nil then
		return nil
	end
	local ok, where = pcall(function(): Vector3
		if spot == "jo" then
			return SpaLayout.spot(WorkerRules.WORKERS.Jo.spot).Position
		elseif spot == "sam" then
			return SpaLayout.spot(WorkerRules.WORKERS.Sam.spot).Position
		elseif spot == "tools" then
			return SpaLayout.spot("Tools").Position
		elseif spot == "builder" then
			return SpaLayout.spot(BUILDER_SPOT).Position
		elseif spot == "crate" then
			return SpaLayout.spot(crateAt :: string).Position
		end
		-- the next cat: the counter window's first place (counterLine), else the head of the line
		-- (goalSlim, issue 2623) with the counter line, the first cat itself on the counter
		if LiveFlags.isOn(CounterRules.FLAG) and LiveFlags.isOn(FloorTrail.SLIM_FLAG) then
			return SpaLayout.spot(CounterRules.CAT_SPOT_PREFIX .. "1").Position
		end
		return SpaLayout.spot(
			if LiveFlags.isOn(CounterRules.FLAG)
				then CounterRules.SPOT_PREFIX .. "1"
				else "SpotQueue1"
		).Position
	end)
	return if ok then where else nil
end

local function go(id: string?)
	local where = GuideViewRules.go(id)
	local window = JoinQuiet.goWindow(where.window, where.spot, LiveFlags.isOn)
	if window and UI.openIfShown(window) then
		return
	end
	local spot = place(where.spot)
	if spot == nil then
		return
	end
	trailToken += 1
	local mine = trailToken
	-- (switch goalSlim, issue 2623) a slight line, and the small arrow over the first cat on the counter rather than
	-- the customer's feet
	FloorTrail.show(spot, nil, true)
	task.delay(GuideViewRules.GO_SECONDS, function()
		-- only our own arrow: a tutorial step that pointed somewhere else since keeps its own
		if mine == trailToken and FloorTrail.target() == spot then
			FloorTrail.hide()
		end
	end)
end

local function pressed(kind: string, id: string?)
	if kind == "claim" then
		if LiveFlags.isOn(GuideRules.CLAIM_FLAG) then
			Remotes.event(GuideRules.CLAIM_REMOTE):FireServer()
		end
	elseif kind == "go" and LiveFlags.isOn(GuideViewRules.GO_FLAG) then
		go(id)
	end
end

-- (stuckPointer, issue 2211) the stuck pointer's Go does what the goal card's Go does (StuckPointerController)
GuideController.go = go

function GuideController.Init(_controllers: { [string]: any }) end

function GuideController.Start()
	player:GetAttributeChangedSignal(GuideRules.AT_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(GuideRules.COUNT_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(GuideRules.READY_ATTRIBUTE):Connect(refresh)
	UI.onGuidePress(pressed)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GuideRules.SMALL_FLAG)
		:Connect(refresh)
	refresh()
end

return GuideController
