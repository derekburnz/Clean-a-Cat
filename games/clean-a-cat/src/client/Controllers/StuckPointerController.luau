--!strict
-- StuckPointerController: feeds the stuck pointer (switch stuckPointer, issue 2211, StuckRules, UI/StuckPointer). It
-- keeps the clock of the last useful thing the player did, and when StuckRules.due says so, shows the hand over the HUD
-- button of the Next goal's window (GuideViewRules.go) with the goal card beside it. Go does what the Next goal's own
-- Go does (GuideController.go): open that window when its button is on screen, else the floor arrow to the place.
-- Nothing opens by itself; the only thing that acts is the player's own press.
--
-- Useful: coins changed, the Next goal moved, counted or became ready, a wash step began or ended, a cat was picked up
-- or put down, a window opened or closed.
--
-- (switch stuckAfterWash, issue 4821) The hand waits only while a wash is under way (HireSpotRules.washing). Without it
-- the empty tub counts as a wash too, from the join on, so the hand never comes in a spa. The time also starts over
-- after a wash or anything else the hand waits for, so it comes a full wait later and not on top of it.
--
-- (switch stuckGo, issue 4968) A press on the goal card's Go is useful too, and the hint waits while Go's floor arrow
-- leads the player: it stood in the middle of the screen, in front of the arrow they followed. The time starts when
-- that arrow goes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CrateGoalRules = require(Shared:WaitForChild("CrateGoalRules"))
local GoAffordRules = require(Shared:WaitForChild("GoAffordRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local HireSpotRules = require(Shared:WaitForChild("HireSpotRules"))
local JoinQuiet = require(Shared:WaitForChild("JoinQuiet"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StuckRules = require(Shared:WaitForChild("StuckRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local BuildWindow = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("BuildWindow"))
local GoalDo = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("GoalDo"))
local GuideArrow = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("GuideArrow"))
local HireSpot = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HireSpot"))
local LoadingScreen = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("LoadingScreen"))
local SideButtons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("SideButtons"))
local StuckPointer = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("StuckPointer"))
local TipLine =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("TipLine"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local StuckPointerController = {}

local EVERY = 0.5 -- seconds between checks
local AFFORD_FLAG = "stuckAfford" -- (issue 4365) no hand at something the player cannot pay for yet
local AFTER_FLAG = "stuckAfterWash" -- (issue 4821) the hand comes after a wash, not only with no tub at all

local GO_FLAG = "stuckGo" -- (issue 4968) the hand waits for Go

local player = Players.LocalPlayer
local scrub: any = nil
local guideGo: ((id: string?) -> ())? = nil -- GuideController.go: what the goal card's Go does
local waitingCat: (() -> Model?)? = nil -- CarryController.takeCat: the counter cat Take takes (stuckOffCat)
local goLeads: (() -> boolean)? = nil -- GuideController.leading: Go's floor arrow is up
local lastUseful = os.clock()
local usefulSinceShown = false
local lastGoal: string? = nil
local lastShownAt = -math.huge
local shownAt: number? = nil

local function useful()
	lastUseful = os.clock()
	usefulSinceShown = true
end

local function currentLine(): GuideViewRules.Line?
	return GuideViewRules.line(
		player:GetAttribute(GuideRules.AT_ATTRIBUTE),
		player:GetAttribute(GuideRules.COUNT_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.SMALL_FLAG),
		player:GetAttribute(GuideRules.READY_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.LEVELS_FLAG), -- toolLevels: "Upgrade the Brush" (issue 2915)
		LiveFlags.isOn(GuideRules.PACE_FLAG), -- goalPace (issue 3368)
		LiveFlags.isOn(GuideRules.WORD_FLAG), -- goalLevelWord (issue 3370)
		LiveFlags.isOn(GuideRules.LOUD_FLAG), -- firstLoud: "Wash 4 cats" first (issue 3684)
		LiveFlags.isOn(GuideRules.END_FLAG), -- goalEnd: nothing to point at past the fixed goals (issue 3734)
		LiveFlags.isOn(GuideRules.CRATE_FLAG) -- crateGoal: "Open 1 crate"
	)
end

-- A GUI object the player can see now: it and every frame it sits in are visible, in an enabled ScreenGui.
local function onScreen(g: GuiObject): boolean
	local at: Instance? = g
	while at do
		if at:IsA("GuiObject") then
			if not (at :: GuiObject).Visible then
				return false
			end
		elseif at:IsA("ScreenGui") then
			return (at :: ScreenGui).Enabled
		end
		at = at.Parent
	end
	return false
end

local function attribute(name: string): unknown
	return player:GetAttribute(name)
end

-- The HUD button for the goal's window, while the player can see it; nil when the goal has none (a wash goal) or it
-- is tucked away (the More tray, a window's aside).
function StuckPointerController.buttonFor(id: string?): GuiObject?
	-- (crateGoal) no crate held: nothing to open in the Pets window, so no hand on its button
	if CrateGoalRules.stands(id, attribute, LiveFlags.isOn) then
		return nil
	end
	-- (stuckAfford) the same wait as the goal's yellow arrow (goAfford): the card alone, no hand, until the coins are there
	if
		LiveFlags.isOn(AFFORD_FLAG)
		and GoAffordRules.waits(id, attribute, BuildWindow.rowShort, LiveFlags.isOn)
	then
		return nil
	end
	-- (arrowGate) nothing to do in the goal's window now (a locked row, no gift ready): no hand on its button either
	if GoalDo.waits(id) then
		return nil
	end
	local where = GuideViewRules.go(id)
	local window = JoinQuiet.goWindow(where.window, where.spot, LiveFlags.isOn) -- (noOldCrateArrow) Pets for a crate
	if window == nil or SideButtons.isAside() then
		return nil
	end
	local button = SideButtons.find(window)
	if button == nil or not onScreen(button) or button.AbsoluteSize.X <= 0 then
		return nil
	end
	-- (stuckAfterWash) one arrow a step: no hand on a button the yellow arrow is on already, the card alone
	if LiveFlags.isOn(AFTER_FLAG) and GuideArrow.pointed() == button then
		return nil
	end
	return button
end

local function washing(): boolean
	if not LiveFlags.isOn(AFTER_FLAG) then
		return scrub ~= nil and scrub.stage() ~= nil
	end
	return UI.washing() or (scrub ~= nil and HireSpotRules.washing(scrub.stage(), scrub.leaving()))
end

-- (stuckAfterWash) What the tub's stage kept the hand away from by accident: the loading screen, a scene that has the
-- camera, Suds's box, a cat in the arms (its own arrow leads to the tub) and Suds's help bubble.
local function held(): boolean
	if not LiveFlags.isOn(AFTER_FLAG) then
		return false
	end
	local camera = Workspace.CurrentCamera
	return LoadingScreen.up()
		or UI.bubbleShown()
		or player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS
		or player:GetAttribute(SudsRules.BOX_ATTRIBUTE) ~= nil
		or (camera ~= nil and camera.CameraType == Enum.CameraType.Scriptable)
end

-- (stuckGo) The player follows Go's floor arrow.
local function led(): boolean
	return LiveFlags.isOn(GO_FLAG) and goLeads ~= nil and goLeads()
end

local function moment(line: GuideViewRules.Line?, now: number): StuckRules.Moment
	return {
		on = LiveFlags.isOn(StuckRules.FLAG),
		idle = now - lastUseful,
		washing = washing(),
		busy = UI.busy() or TipLine.isShown() or HireSpot.isShown() or held() or led(), -- (hireSpot) Helpers is lit already
		goal = if line then line.id else nil,
		ready = line ~= nil and line.ready == true,
		lastGoal = lastGoal,
		sinceLast = now - lastShownAt,
	}
end

-- One look; Start runs it twice a second, the UI gate's scene by hand.
function StuckPointerController.check()
	local now = os.clock()
	local line = currentLine()
	local m = moment(line, now)
	if ((m.washing or m.busy) and LiveFlags.isOn(AFTER_FLAG)) or led() then
		lastUseful = now
	end
	local since = shownAt
	if since ~= nil then
		if StuckRules.gone(m, now - since, usefulSinceShown) then
			shownAt = nil
			StuckPointer.hide()
		end
		return
	end
	if line == nil or not StuckRules.due(m) then
		return
	end
	lastGoal, lastShownAt, shownAt = line.id, now, now
	usefulSinceShown = false
	local id = line.id
	StuckPointer.show(
		StuckPointerController.buttonFor(id),
		{
			text = line.text,
			picture = GuideViewRules.pictureOf(line, LiveFlags.isOn),
		},
		ArrowGateRules.during(function(): boolean
			return StuckPointerController.buttonFor(id) ~= nil
		end),
		waitingCat
	)
end

local function pressGo()
	shownAt = nil
	useful()
	local line = currentLine()
	local go = guideGo
	if go then
		go(if line then line.id else nil)
	end
end

-- (stuckGo) A press on the goal card's button.
function StuckPointerController.guidePressed(kind: string)
	if kind == "go" and LiveFlags.isOn(GO_FLAG) then
		useful()
	end
end

function StuckPointerController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	local guide = controllers.GuideController
	guideGo = if guide then guide.go else nil
	goLeads = if guide then guide.leading else nil
	local carry = controllers.CarryController
	waitingCat = if carry then carry.takeCat else nil
end

function StuckPointerController.Start()
	StuckPointer.build(player:WaitForChild("PlayerGui"), pressGo)
	for _, name in
		{
			Wallet.ATTRIBUTE,
			GuideRules.AT_ATTRIBUTE,
			GuideRules.COUNT_ATTRIBUTE,
			GuideRules.READY_ATTRIBUTE,
			CarryRules.ATTRIBUTE,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(useful)
	end
	if scrub then
		scrub.stageChanged:Connect(useful)
	end
	UI.onWindowsChanged(useful)
	UI.onGuidePress(StuckPointerController.guidePressed)
	while true do
		task.wait(EVERY)
		StuckPointerController.check()
	end
end

return StuckPointerController
