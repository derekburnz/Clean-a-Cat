--!strict
-- ShowHow: the show-how finger over a wash step a player has not started or has stopped (switch washShowHow, issue
-- 1232, ShowHowRules). A see-through tap dot (the like how-to's, issue 869: a dot, never a drawn hand) with the
-- step's tool beside it plays the motion over the cat: circles to scrub, strokes down the fur to brush, a tap on the
-- camera. It fades in after the wait, and goes the moment a finger touches the screen or the step moves on.
--
--   ShowHow.build(playerGui, windowOpen)  makes it once, hidden, in its own ScreenGui in GUI space; windowOpen()
--                                   says whether any window is open (switch showHowClear, issue 1375: it hides then)
--   ShowHow.setStage(stage, icon)   the wash step now (ScrubController.stage) and its tool's Icons name; nil ends it
--   ShowHow.progress()              the step's meter moved: the clock starts again
--   ShowHow.touch(at, centre)       a finger at `at` (nil once it lifts); `centre` is the cat's middle, kept as the
--                                   finger's target
--   ShowHow.claws(source)           (clawSnip) source() gives the next claw in the world and the seconds the claw step
--                                   has waited (ScrubController.nextClaw); while it gives a claw, the finger taps it
--   ShowHow.bows(source)            (stepHint) source() gives where the bow to drag is and where it goes, in the world
--                                   (ScrubController.nextBow); while it gives a bow, the finger drags it to the cat
--   ShowHow.meter(step, fraction)   (stepHint) the wash meter's step ("lather", "rinse", ...): the bath is two games
--   ShowHow.spots(source)           (hintOnCat, issue 2105) source() gives the point on the cat the step works on, in
--                                   the world (ScrubController.hintSpot); the rub and brush motions play there. (issue
--                                   2385) It also gives the cat's box (its CFrame and size), and for the photo the
--                                   camera's tap box, so the tap lands on the camera that is really there
--
-- (hintOnCat, issue 2385) With the switch on, every hint is fitted to the screen: points just off the screen still
-- count (moved in, not dropped), the motion on the fur shrinks and moves to stay inside the cat's box on the screen
-- (ShowHowRules.fit), and the whole finger keeps inside this layer, which is the screen's safe area (Roblox's top bar
-- and a phone's notch are outside it). Screen points are measured from the layer's own corner, so a notch that moves
-- the layer moves them with it.
--
-- (switch stepHint, issue 1521) With the switch on this is the one hint every wash minigame shares
-- (ShowHowRules.game): the lather, the rinse and the bow drag get the finger too, a few words sit by it
-- (ShowHowRules.SAY), and it shows 0.8 s into a minigame not played yet this session and after 3 idle seconds once it
-- has been.
--
-- (switch showHand, issue 1611, Derek 2026-12-03: "for minigame instructions use a hand to show the action not just a
-- circle") A hand does the motion instead of the dot: the Pointer hand turned to point up, its fingertip where the dot
-- was, so every path stays; on a press it dips in and shrinks a little, so a tap reads as a push, not a point.
--
-- (switch firstPointer, issue 1583, needs stepHint) "First" becomes the first time ever on this save: the steps a save
-- has started come from the player attribute MetSteps and a newly started one is sent with the remote RequestStepMet
-- (ShowHowRules.known, .tell). The same finger taps on a spa task that is not a minigame while no minigame runs:
--   ShowHow.task(id, at)            the task now waiting on the player (a ShowHowRules.TASK_SAY id) and at() its spot
--                                   in the world; nil ends it. The finger shows only for a task the save never started
--   ShowHow.taskDone(id)            the player started that task: remembered, and the finger goes
--
-- (switch everyTip, issue 3502, Derek 2026-12-17: tips "for first time and if players don't do it within 2 seconds")
-- Every step has its tip (EveryTipRules): 2 s idle wait, the hand dry and the perfume as a press and hold on the cat,
-- the photo's camera button while photoTap waits for the tap, and Take the cat and Put the cat in the tub again after
-- 2 s standing still.
--
-- (switch photoOneArrow, issue 4129) The photo's finger stays away while the camera's own arrow is up (Spa/PhotoTap).
--
-- (switch arrowClear, issue 3884) A spa task's finger waits while the guide's or the screen edge's yellow arrow shows
-- (UI/ArrowRoom). With the Take button up it points at that button from outside it, below where there is room, so the
-- word Take can be read, and its words stand clear of both.
--
-- (switch perfumeBeat, issue 4730) In the perfume's rhythm game the finger taps the next circle (Spa/PerfumeBeat.target)
-- on its moment, the first time and after 2 s with no hit, with "Tap when the ring closes".
--
-- It only shows; it is not pressable and never takes a touch.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowClearRules = require(Shared:WaitForChild("ArrowClearRules"))
local CalmTipsRules = require(Shared:WaitForChild("CalmTipsRules"))
local ClawSnipRules = require(Shared:WaitForChild("ClawSnipRules"))
local EveryTipRules = require(Shared:WaitForChild("EveryTipRules"))
local FirstEpicRules = require(Shared:WaitForChild("FirstEpicRules"))
local FirstTakeRules = require(Shared:WaitForChild("FirstTakeRules"))
local FirstTaskRules = require(Shared:WaitForChild("FirstTaskRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local KidWordsRules = require(Shared:WaitForChild("KidWordsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PerfumeBeatRules = require(Shared:WaitForChild("PerfumeBeatRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TakeQuietRules = require(Shared:WaitForChild("TakeQuietRules"))
local WashUiFixesRules = require(Shared:WaitForChild("WashUiFixesRules"))

local ArrowRoom = require(script.Parent.Parent:WaitForChild("ArrowRoom"))
local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local DeviceWords = require(script.Parent.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local PressHint = require(script.Parent:WaitForChild("PressHint"))
local TakeButton = require(script.Parent:WaitForChild("TakeButton"))
-- the UI folder's parent is the client folder, which holds Spa
local PadCursor = require(script.Parent.Parent.Parent:WaitForChild("Spa"):WaitForChild("PadCursor"))

local ShowHow = {}

ShowHow.FLAG = ShowHowRules.FLAG

local DOT = 56 -- design px: the tap dot
local HAND_FLAG = "showHand"
local HAND = 72 -- design px: the hand's box (showHand)
local HAND_DIP = 10 -- design px the hand pushes in on a press
local PICTURE_FLAG = "handPicture"
local PICTURE_HAND = 96 -- design px: the hand's box with handPicture, the biggest thing in the hint
local PICTURE_TOOL = 56 -- design px: the tool beside it with handPicture, smaller than the hand
-- (switch pawCarry, issue 1719, Derek 2026-12-04: "put the sponge with the hand not a image of the sponge and floating
-- seperately") the hand carries the tool: the tool sits on the spot and the hand's toes hold its lower part, so the
-- two move, press and fade as one thing. Only while a tool shows; a tap or a drag keeps the bare hand.
local CARRY_FLAG = "pawCarry"
local CARRY_GRIP = 0.3 -- of the tool's size: how far up the tool the toes reach
-- (switch pawSmall, issue 1878, Derek 2026-12-06: "the paws showing tutorials are not even doing it in the right areas
-- and are too big") the hand and its tool are drawn at two thirds of their size, and the rub and brush motion keeps
-- to the cat's body: its circles and strokes are SMALL_CAT wide in place of CAT_SIZE, which took the paw down onto
-- the tub wall on a phone. A tap and the bow drag use the same smaller hand.
local SMALL_FLAG = "pawSmall"
local SMALL = 2 / 3 -- of the hand's and the tool's usual size
local SMALL_CAT = 130 -- design px: the motion's scale with pawSmall
local SMALL_TAP = 80 -- design px: a tap's little wobble with pawSmall (120 without)
-- (switch fingerHint, issue 1925, Derek 2026-12-06: "can use a simple pointing finger instead ... show the finger
-- clicking down also if its something that needs to be clicked down / held") the paw and its tool give way to one
-- small pointing finger whose tip sits on the spot, and a ring opens under the tip while it presses: a blink of the
-- ring for a tap, a ring that stays for a hold, a ring that travels for a rub or a drag.
local FINGER_FLAG = "fingerHint"
-- (switch padGuides, issue 3295) while a gamepad's wash hand shows (padWash, Spa/PadCursor) the touch finger goes: the
-- hand and its stick and trigger guide show the step, and a finger that taps reads wrong on a controller
local PAD_FLAG = "padGuides"
local FINGER = 52 -- design px: the finger's box
local RING = 34 -- design px: the press ring at rest; it grows by half as the finger pushes in
local TOOL = 72 -- design px: the tool beside it
local CAT_SIZE = 220 -- design px: the cat's size on screen in the wash view, the motion's scale
local SEE_THROUGH = 0.25 -- the finger is drawn this see-through at its strongest
-- Where the cat's middle and the photo camera sit from the tub (ScrubController: SEAT_HEIGHT 1.5, PHOTO_SPOT)
local CAT_MIDDLE = Vector3.new(0, 2.4, 0)
local CAMERA_SPOT = CFrame.new(-4.5, 1.6, -1)

local WORDS = 20 -- design px: the words' text
local WORDS_DROP = 84 -- design px from a tapped spot to its words
local WORDS_MARGIN = 10 -- design px kept to the screen's edges
local CONTROLS_GAP = 8 -- (hintClearControls) design px the words keep from a touch control
local EDGE = 4 -- design px (hintOnCat, issue 2385) the whole finger keeps from the safe area's edges
-- (switch hintAim, issue 2597, Derek 2026-12-09: "the brush the fur tutorial is just at the very edge of the cats head
-- and looks not right") with hintOnCat, the steps that work his whole coat (ShowHowRules.CENTRED: the brush, the
-- lather) play their motion on the middle of his box on the screen, and their words sit centred just under him. The
-- photo's tap aims at the camera itself (ScrubController.hintSpot), not the middle of its tall tap box.
local AIM_FLAG = "hintAim"
local AIM_WORDS_GAP = 8 -- design px between the cat's box and the words under him

type Parts = {
	layer: ScreenGui,
	full: Frame, -- (hintOnCat, issue 2385) fills the layer: its corner and size are the safe area's
	holder: Frame,
	dot: Frame,
	hand: Frame,
	tool: Frame,
	words: Frame,
	wordsText: TextLabel,
}

local parts: Parts? = nil
local stage: string? = nil
local icon: string? = nil
local drawnIcon: string? = nil
local drawnHand = "Pointer" -- (handPicture) the Icons name the hand is drawn with now
local since = 0
local begun = false
local gainAt = 0 -- (calmTips) when the player last got further, or the step began
local lastFill = 0 -- (calmTips) the meter's fraction then
local touching = false
local catCentre: Vector2? = nil
local shownFor = 0 -- seconds the finger has been fading in (or out, going down)
local clawSource: (() -> (Vector3?, number))? = nil
local windowOpen: (() -> boolean)? = nil
local bowSource: (() -> (Vector3?, Vector3?))? = nil -- (stepHint) the bow to drag and where it goes
-- (hintOnCat) the point on the cat the step works on, and the cat's box (issue 2385)
local spotSource: (() -> (Vector3?, CFrame?, Vector3?))? = nil
local HINT_ON_CAT_FLAG = "hintOnCat"
local meterStep: string? = nil -- (stepHint) the wash meter's step
local met: { [string]: boolean } = {} -- (stepHint) the minigames played this session (ShowHowRules.game keys)

local told: { [string]: boolean } = {} -- (firstPointer) the step ids sent to the server this session
-- (kidWords, issue 3146) washes finished this visit, and whether the save had taken a photo when first read (nil
-- until then, or when the server does not keep its steps): a player's first washes hint sooner
local washed = 0
local photoAtJoin: boolean? = nil
local HOLD = KidWordsRules.HOLD
local taskId: string? = nil -- (firstPointer) the spa task waiting on the player
local taskAt: (() -> Vector3?)? = nil
local taskSince = 0
-- (everyTip, issue 3502) os.clock() the player's character last walked: a task's tip comes back after standing still
local movedAt = 0

-- (firstPointer) The steps this save has started; nil with the switch off or when the server does not keep them.
local function saved(): { [string]: boolean }?
	if not LiveFlags.isOn(ShowHowRules.FIRST_FLAG) then
		return nil
	end
	local player = Players.LocalPlayer
	return if player
		then ShowHowRules.metList(player:GetAttribute(ShowHowRules.MET_ATTRIBUTE))
		else nil
end

-- A spa task's words; a new player's Epic cat has its own (firstEpic). (takeNoWords, issue 5133) None at the counter
-- cat: the finger is on the Take button, which says it.
local function taskSay(id: string): string?
	if id == FirstTakeRules.TASK and LiveFlags.isOn(FirstTakeRules.NO_WORDS_FLAG) then
		return nil
	end
	local player = Players.LocalPlayer
	local epic = if player
		then FirstEpicRules.sayFor(id, function(name: string): unknown
			return player:GetAttribute(name)
		end, LiveFlags.isOn)
		else nil
	return epic or ShowHowRules.TASK_SAY[id]
end

-- (firstPointer) Tells the server once that the player started step `id`, so the save remembers it.
local function tell(id: string?)
	if id == nil or not ShowHowRules.tell(id, saved(), told[id] == true) then
		return
	end
	told[id] = true
	task.spawn(function()
		local ok, folder = pcall(Remotes.folder)
		local remote = if ok and typeof(folder) == "Instance"
			then (folder :: Instance):FindFirstChild(ShowHowRules.MET_REMOTE)
			else nil
		if remote and remote:IsA("RemoteEvent") then
			(remote :: RemoteEvent):FireServer(id)
		end
	end)
end

-- `world` on the screen, in this layer's pixels, or nil when it is off the screen. (hintOnCat, issue 2385) With `fit`
-- a point off the screen but in front of the camera still counts (the fit moves it in), and the point is measured
-- from the layer's own corner rather than the top bar's, which is the same on most screens and right on a notched one.
local function project(world: Vector3, fit: boolean?): Vector2?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local at, onScreen = camera:WorldToViewportPoint(world)
	if not onScreen and not (fit and at.Z > 0) then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	local p = parts
	local corner = if fit and p then p.full.AbsolutePosition else Vector2.zero
	return Vector2.new(at.X, at.Y) - inset - corner
end

-- (hintOnCat, issue 2385) The cat's box on the screen, its least and most corner in this layer's pixels, or nil when
-- any corner is behind the camera.
local function boxOnScreen(box: CFrame, size: Vector3): (Vector2?, Vector2?)
	local least: Vector2? = nil
	local most: Vector2? = nil
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local at = project(box:PointToWorldSpace(size * Vector3.new(x, y, z)), true)
				if at == nil then
					return nil, nil
				end
				local was, top = least, most
				least = if was
					then Vector2.new(math.min(was.X, at.X), math.min(was.Y, at.Y))
					else at
				most = if top then Vector2.new(math.max(top.X, at.X), math.max(top.Y, at.Y)) else at
			end
		end
	end
	return least, most
end

-- (hintOnCat) The point on the cat the step works on, on the screen this frame, or nil (switch off, no point, off
-- screen): read again every frame, so the finger stays on that part as the cat turns and the camera moves. (issue
-- 2385) With it, the cat's box on the screen when the source gives one.
local function onCat(): (Vector2?, Vector2?, Vector2?)
	local source = spotSource
	if source == nil or not LiveFlags.isOn(HINT_ON_CAT_FLAG) then
		return nil, nil, nil
	end
	local ok, at, box, size = pcall(source)
	if not ok or typeof(at) ~= "Vector3" then
		return nil, nil, nil
	end
	local spot = project(at, true)
	if spot and typeof(box) == "CFrame" and typeof(size) == "Vector3" then
		local least, most = boxOnScreen(box, size)
		return spot, least, most
	end
	return spot, nil, nil
end

-- The finger's target in GUI space: the camera for the photo, else the part of the cat the step works on
-- (hintOnCat), else the cat's middle. With hintOnCat the cat's box on the screen comes too, and the photo's tap goes
-- to the camera's own tap box when the source gives it (issue 2385).
local function target(motion: string): (Vector2?, Vector2?, Vector2?)
	local spot, least, most = onCat()
	if spot then
		return spot, least, most
	end
	local fit = LiveFlags.isOn(HINT_ON_CAT_FLAG)
	local ok, tub = pcall(function(): CFrame
		return SpaLayout.tubSpot(nil)
	end)
	if not ok or typeof(tub) ~= "CFrame" then
		return catCentre, nil, nil
	end
	if motion == "tap" then
		return project((tub * CAMERA_SPOT).Position, fit), nil, nil
	end
	return catCentre or project((tub :: CFrame).Position + CAT_MIDDLE, fit), nil, nil
end

-- (hintOnCat, issue 2385) How far the drawn finger reaches past its tip, in pixels, on each side: the hand hangs under
-- the tip, the tool sits up and to the right of it (or on it, carried), the press ring round it.
type Reach = { left: number, right: number, top: number, bottom: number }
local function fingerReach(scale: number, motion: string): Reach
	local handOn = LiveFlags.isOn(HAND_FLAG)
	local fingerOn = handOn and LiveFlags.isOn(FINGER_FLAG)
	local pictureOn = handOn and not fingerOn and LiveFlags.isOn(PICTURE_FLAG)
	local small = if LiveFlags.isOn(SMALL_FLAG) then SMALL else 1
	local side = if fingerOn
		then FINGER * scale
		elseif handOn then (if pictureOn then PICTURE_HAND else HAND) * scale * small
		else DOT * scale
	local ring = if fingerOn then RING * scale * 1.5 else side
	local tool = if icon == nil
			or (motion ~= HOLD and (motion == "tap" or motion == "drag" or fingerOn))
		then 0
		else (if pictureOn then PICTURE_TOOL else TOOL) * scale * small
	local carry = handOn and tool > 0 and motion ~= HOLD and LiveFlags.isOn(CARRY_FLAG)
	local out = if carry then tool / 2 else (if tool > 0 then side * 0.4 + tool else 0)
	local below = if handOn
		then side + HAND_DIP * scale + (if carry then tool * (0.5 - CARRY_GRIP) else 0)
		else side / 2
	local edge = EDGE * scale
	return {
		left = math.max(side, ring, if carry then tool else 0) / 2 + edge,
		right = math.max(side / 2, ring / 2, out) + edge,
		top = math.max(ring / 2, out, if handOn then 0 else side / 2) + edge,
		bottom = math.max(below, ring / 2) + edge,
	}
end

-- (arrowClear) The drawn hand's box, in pixels, at rest.
local function handSide(scale: number): number
	if LiveFlags.isOn(FINGER_FLAG) then
		return FINGER * scale
	end
	local small = if LiveFlags.isOn(SMALL_FLAG) then SMALL else 1
	return (if LiveFlags.isOn(PICTURE_FLAG) then PICTURE_HAND else HAND) * scale * small
end

-- (hintClearControls, issue 3005) the phone's thumbstick and jump button in the layer's own px: read from Roblox's
-- TouchGui where it shows, estimated (ShowHowRules.touchZones) on a touch screen where it cannot be read, none when the
-- controls are hidden or the screen has no touch
local function controlZones(p: Parts): { ShowHowRules.Zone }
	local origin = p.layer.AbsolutePosition
	local playerGui = p.layer.Parent
	local touch = if playerGui then playerGui:FindFirstChild("TouchGui") else nil
	if touch and touch:IsA("ScreenGui") then
		if not touch.Enabled then
			return {}
		end
		local zones: { ShowHowRules.Zone } = {}
		local frame = touch:FindFirstChild("TouchControlFrame")
		for _, name in { "JumpButton", "ThumbstickFrame", "DynamicThumbstickFrame" } do
			local piece = if frame then frame:FindFirstChild(name) else nil
			if piece and piece:IsA("GuiObject") and piece.Visible then
				local at = piece.AbsolutePosition - origin
				table.insert(zones, { min = at, max = at + piece.AbsoluteSize })
			end
		end
		return zones
	end
	local camera = Workspace.CurrentCamera
	if not UserInputService.TouchEnabled or camera == nil then
		return {}
	end
	-- TouchGui sits under Roblox's top bar (Studio's iPhone 14 at 749 x 388: the jump button's top at 240 px, 90 px up
	-- from the 330 px under the bar), so the estimate is made for that area, in the AbsolutePosition space
	local area = camera.ViewportSize - Vector2.new(0, GuiService:GetGuiInset().Y)
	local zones = ShowHowRules.touchZones(area)
	for _, zone in zones do
		zone.min -= origin
		zone.max -= origin
	end
	return zones
end

-- (hintClear, issue 3706) every HUD button shown now, as zones in the layer's space, read at most twice a second (the
-- buttons stand still while a hint shows). A piece as big as a good part of the screen (a tap-out sink) is no zone.
local HUD_ZONES_EVERY = 0.5
local hudZones: { ShowHowRules.Zone } = {}
local hudZonesAt = -math.huge
local function buttonZones(p: Parts): { ShowHowRules.Zone }
	local now = os.clock()
	if now - hudZonesAt < HUD_ZONES_EVERY then
		return hudZones
	end
	hudZonesAt = now
	local out: { ShowHowRules.Zone } = {}
	local playerGui = p.layer.Parent
	local hud = if playerGui then playerGui:FindFirstChild("HUD") else nil
	if hud and hud:IsA("ScreenGui") and hud.Enabled then
		local origin = p.layer.AbsolutePosition
		local screen = p.layer.AbsoluteSize
		for _, piece in hud:GetDescendants() do
			if not piece:IsA("GuiButton") then
				continue
			end
			local button = piece :: GuiButton
			local size = button.AbsoluteSize
			if
				size.X <= 0
				or size.Y <= 0
				or (size.X > screen.X * 0.4 and size.Y > screen.Y * 0.4)
			then
				continue
			end
			local seen = true
			local up: Instance? = button
			while up and up ~= hud do
				if up:IsA("GuiObject") and not (up :: GuiObject).Visible then
					seen = false
					break
				end
				up = up.Parent
			end
			if seen then
				local at = button.AbsolutePosition - origin
				table.insert(out, { min = at, max = at + size })
			end
		end
	end
	hudZones = out
	return out
end

-- (arrowClear) Where the finger stands from the Take button's pill, or nil with no pill up or no hand drawn.
type Beside = { side: string, away: Vector2, tip: Vector2, zones: { ArrowClearRules.Zone } }
local besideSide: ArrowClearRules.Side? = nil -- the side it last stood on, tried first so it does not hop
local TAKE_LIFT = 12 -- design px the fingertip lifts off the pill between taps
local function besideTake(p: Parts, scale: number): Beside?
	if taskId ~= FirstTaskRules.TAKE or not ArrowRoom.on() or not LiveFlags.isOn(HAND_FLAG) then
		return nil
	end
	local pill = TakeButton.pill()
	if pill == nil then
		besideSide = nil
		return nil
	end
	local zones: { ArrowClearRules.Zone } = {}
	for _, list in { controlZones(p), buttonZones(p) } do
		for _, zone in list do
			table.insert(zones, { min = zone.min, max = zone.max, paid = false })
		end
	end
	local min = pill.AbsolutePosition - p.layer.AbsolutePosition
	local max = min + pill.AbsoluteSize
	local gap = ArrowClearRules.GAP * scale
	local side, _, lean = ArrowClearRules.side(
		min,
		max,
		p.full.AbsoluteSize,
		handSide(scale),
		gap + TAKE_LIFT * scale,
		zones,
		besideSide or "below"
	)
	if side == nil or lean > 0 then
		return nil
	end
	besideSide = side
	local away = ArrowClearRules.AWAY[side]
	table.insert(zones, { min = min, max = max, paid = false })
	return {
		side = side,
		away = away,
		tip = (min + max) / 2 + away * ((max - min) / 2 + Vector2.new(gap, gap)),
		zones = zones,
	}
end

-- (arrowClear) Where the words' middle goes with the finger beside the Take button: under the finger (over it when it
-- stands above), off the pill, the finger, the HUD's buttons and the touch controls; nil with no such spot.
local function besideWords(p: Parts, beside: Beside, scale: number): Vector2?
	local half = handSide(scale) / 2
	local reach = half * 2 + TAKE_LIFT * scale
	local middle = beside.tip + beside.away * (reach / 2)
	local across = Vector2.new(math.abs(beside.away.Y), math.abs(beside.away.X)) * half
	local along = beside.away * (reach / 2)
	local a, b = middle - along, middle + along
	local zones = table.clone(beside.zones)
	table.insert(zones, {
		min = ArrowClearRules.low(a, b) - across,
		max = ArrowClearRules.high(a, b) + across,
		paid = false,
	})
	local size = p.words.AbsoluteSize
	local gap = ArrowClearRules.GAP * scale
	local least = size / 2 + Vector2.one * (WORDS_MARGIN * scale)
	local most = p.full.AbsoluteSize - least
	if most.X < least.X or most.Y < least.Y then
		return nil
	end
	local drop = if beside.side == "above" then -1 else 1
	local want = Vector2.new(beside.tip.X, middle.Y + drop * (reach / 2 + gap + size.Y / 2))
	local held =
		Vector2.new(math.clamp(want.X, least.X, most.X), math.clamp(want.Y, least.Y, most.Y))
	return ArrowClearRules.clearOf(held, size / 2, zones, least, most, gap)
end

local function hide(p: Parts)
	ArrowRoom.take("finger", false)
	p.holder.Visible = false
	p.words.Visible = false
	shownFor = 0
end

-- (switch perfumeBeat, issue 4730) Spa/PerfumeBeat while its circles are being played, else nil.
local function beatNow(): any
	if stage ~= PerfumeBeatRules.STAGE or not LiveFlags.isOn(PerfumeBeatRules.FLAG) then
		return nil
	end
	local spa = (script.Parent.Parent.Parent :: Instance):WaitForChild("Spa")
	local PerfumeBeat = require(spa:WaitForChild("PerfumeBeat")) :: any
	return if PerfumeBeat.running() then PerfumeBeat else nil
end

-- (stepHint) The minigame under way, and it marked as played.
local function gameNow(): string?
	if beatNow() ~= nil then
		return PerfumeBeatRules.STEP_ID -- a tap on the next circle, not the perfume's old hold
	end
	-- (everyTip, issue 3502) the hand dry and the perfume are minigames of their own, a press and hold on the cat
	if LiveFlags.isOn(EveryTipRules.FLAG) then
		return EveryTipRules.game(stage, meterStep, ShowHowRules.game(stage, meterStep))
	end
	-- (kidWords) the perfume is a minigame too: a press and hold on the cat
	if LiveFlags.isOn(KidWordsRules.FLAG) then
		local kid = KidWordsRules.game(stage, meterStep)
		if kid then
			return kid
		end
	end
	return ShowHowRules.game(stage, meterStep)
end

-- (firstPointer) The save's id of minigame `game`; (everyTip) the dry and the perfume have theirs too.
local function stepId(game: string?): string?
	if game == nil then
		return nil
	end
	if game == PerfumeBeatRules.STEP_ID then
		return game
	end
	local id = ShowHowRules.STEP_ID[game]
	if id == nil and LiveFlags.isOn(EveryTipRules.FLAG) then
		id = EveryTipRules.STEP_ID[game]
	end
	return id
end

-- (kidWords) Is the player in their first washes: the save's photo is read once, the first time the server gives it.
local function early(): boolean
	if photoAtJoin == nil then
		local list = saved()
		if list then
			photoAtJoin = list[ShowHowRules.STEP_ID.styled] == true
		end
	end
	-- (washUiFixes, issue 3166) the visit's first washes whatever the save holds: joinQuiet marks the photo met for
	-- every save past its first session, so the save's photo had turned the quick hint off for returning players
	return WashUiFixesRules.early(
		washed,
		KidWordsRules.EARLY_WASHES,
		KidWordsRules.early(washed, photoAtJoin),
		LiveFlags.isOn(WashUiFixesRules.FLAG)
	)
end

local function markMet()
	local game = gameNow()
	if game then
		met[game] = true
	end
end

-- A step's wait starts over.
local function restart(now: number)
	since = now
	gainAt = now
end

local function step(dt: number)
	local p = parts
	if p == nil then
		return
	end
	local now = os.clock()
	if not LiveFlags.isOn(ShowHow.FLAG) then
		hide(p)
		return
	end
	if taskId ~= nil and LiveFlags.isOn(EveryTipRules.FLAG) then
		-- (everyTip) walking counts as doing the task: its tip waits until the player has stood still a while
		local character = Players.LocalPlayer and Players.LocalPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid and humanoid.MoveDirection.Magnitude > 0.05 then
			movedAt = now
		end
	end
	-- (pressHand, issue 2597) the "hold to clean" hand is up: this finger waits, and its wait starts again after
	if PressHint.showing() then
		restart(now)
		hide(p)
		return
	end
	-- (padGuides) the gamepad's wash hand and its guide show the step instead; the wait starts again when it goes.
	-- (padGaps, issue 3707) not any more: on a controller the claws and the bow had no tip at all, and the bow no drag
	-- to the cat, so the tip comes back after its wait; its words say Press and Move there (deviceWords)
	if PadCursor.active() and LiveFlags.isOn(PAD_FLAG) and not LiveFlags.isOn("padGaps") then
		restart(now)
		hide(p)
		return
	end
	-- (showHowClear) under an open window the finger goes, and the step's wait starts again when the window closes
	local open = if windowOpen then windowOpen() else false
	if ShowHowRules.covered(open, LiveFlags.isOn(ShowHowRules.CLEAR_FLAG)) then
		restart(now)
		hide(p)
		return
	end
	-- (washNoWait, issue 3150) the camera snaps by itself 0.4 s after it comes up: no "Tap the camera" to flash
	local snapHides = if LiveFlags.isOn(EveryTipRules.FLAG)
		then EveryTipRules.photoHidden(
			stage,
			LiveFlags.isOn("washNoWait"),
			LiveFlags.isOn("photoTap")
		) -- (everyTip) not while photoTap waits for a tap
		else stage == "styled" and LiveFlags.isOn("washNoWait")
	if snapHides then
		restart(now)
		hide(p)
		return
	end
	-- (photoOneArrow, issue 4129) the camera's own arrow is up (Spa/PhotoTap): one arrow at the camera, not two
	if stage == "styled" and LiveFlags.isOn(EveryTipRules.ONE_FLAG) then
		local spa = (script.Parent.Parent.Parent :: Instance):WaitForChild("Spa")
		local PhotoTap = require(spa:WaitForChild("PhotoTap")) :: any
		if EveryTipRules.photoOne(stage, PhotoTap.showing(), true) then
			restart(now)
			hide(p)
			return
		end
	end
	-- (clawSnip) the claw step: a tap on the next claw once the step has waited ClawSnipRules.HINT_AFTER
	local claw, idle = nil, 0
	if clawSource then
		local ok, at, waited = pcall(clawSource :: () -> (Vector3?, number))
		if ok and typeof(at) == "Vector3" and type(waited) == "number" then
			claw, idle = at, waited
		end
	end
	local fit = LiveFlags.isOn(HINT_ON_CAT_FLAG) -- (issue 2385) fit the hint to the cat and the screen
	local motion: string
	local ofTask = false -- the finger is a spa task's, not a wash step's
	local spot: Vector2?
	local catMin: Vector2?, catMax: Vector2? = nil, nil -- (hintOnCat, issue 2385) the cat's box on the screen
	local goal: Vector2? = nil -- (stepHint) where a drag ends
	local say: string? = nil -- (stepHint) the words
	local aimWords: Vector2? = nil -- (hintAim) the bottom middle of the cat's box: the words go just under it
	local drop = 0 -- (stepHint) design px from the spot to the words
	local beatIn: number? = nil -- (perfumeBeat) seconds to the circle's moment, which the finger presses on
	if LiveFlags.isOn(ShowHowRules.HINT_FLAG) then
		local game = gameNow()
		local calm = LiveFlags.isOn(CalmTipsRules.FLAG) -- (calmTips, issue 5341)
		local waited = now - (if calm then gainAt else since)
		if game == "claws" then
			if not claw then
				hide(p)
				return
			end
			waited = math.min(waited, idle) -- a snip starts the wait again, as a touch does
		end
		local from: Vector3?, to: Vector3? = nil, nil
		if game == "fluffed" then
			local source = bowSource
			if source then
				local ok, a, b = pcall(source)
				if ok and typeof(a) == "Vector3" then
					from = a
					to = if typeof(b) == "Vector3" then b else nil
				end
			end
			if from == nil then
				restart(now) -- no bow waits (it is in the player's hand, or not out yet): the wait starts over
				hide(p)
				return
			end
		end
		local every = LiveFlags.isOn(EveryTipRules.FLAG) -- (everyTip, issue 3502)
		local known = game ~= nil and ShowHowRules.known(stepId(game), saved(), met[game] == true)
		-- (firstPointer) no minigame: a tap on the spa task the save has never started
		local taskSpot: Vector3? = nil
		if game == nil and taskId and taskAt then
			local first = ShowHowRules.taskDue(taskId, saved(), now - taskSince)
			if
				first
				or (
					every
					-- (takeQuiet, issue 3806) the idle repeat only on the guide's first goal
					and TakeQuietRules.repeats(
						Players.LocalPlayer:GetAttribute(GuideRules.AT_ATTRIBUTE),
						LiveFlags.isOn
					)
					and EveryTipRules.taskDue(taskId, first, now - taskSince, now - movedAt)
				)
			then
				local ok, at = pcall(taskAt)
				taskSpot = if ok and typeof(at) == "Vector3" then at else nil
			end
		end
		local kid = LiveFlags.isOn(KidWordsRules.FLAG)
		local due = game ~= nil and ShowHowRules.hintDue(game, known, waited, touching)
		if every and game ~= nil then
			-- (everyTip) every minigame, the dry and the perfume too, 2 s after it began or was last played
			due = EveryTipRules.due(
				EveryTipRules.motion(game, ShowHowRules.HINT_MOTION[game]),
				known,
				waited,
				touching,
				ShowHowRules.MEET_WAIT,
				kid and early(),
				KidWordsRules.EARLY_WAIT
			)
		elseif kid and game ~= nil and not due and not touching then
			-- (kidWords) the perfume's hold has a hint too, and a player's first washes wait EARLY_WAIT at most
			local hasMotion = game == KidWordsRules.PERFUME or ShowHowRules.HINT_MOTION[game] ~= nil
			local usual = if known then ShowHowRules.IDLE_WAIT else ShowHowRules.MEET_WAIT
			due = hasMotion and waited == waited and waited >= KidWordsRules.wait(usual, early())
		end
		-- (perfumeBeat) the tip taps the next circle, and pushes in as its ring closes; between circles it goes
		local beat = beatNow()
		local circle: Vector3? = nil
		if beat then
			circle, beatIn = beat.target()
			due = circle ~= nil
				and waited
					>= (if known then EveryTipRules.IDLE_WAIT else ShowHowRules.MEET_WAIT)
		end
		if calm then
			-- one wait for every minigame, first wash or not, and a finger rubbing in vain gets the tip too
			due = game ~= nil and CalmTipsRules.due(waited) and (beat == nil or circle ~= nil)
		end
		if taskSpot == nil and not due then
			hide(p)
			return
		end
		motion = if beat
			then "tap"
			elseif game == KidWordsRules.PERFUME then HOLD
			elseif every and game then EveryTipRules.motion(
				game,
				ShowHowRules.HINT_MOTION[game]
			) :: string
			elseif game then ShowHowRules.HINT_MOTION[game]
			else "tap"
		say = if game then ShowHowRules.SAY[game] else taskSay(taskId :: string)
		if every and game and say == nil then
			say = EveryTipRules.SAY[game] -- (everyTip) the dry's and the perfume's words
		end
		if kid and game ~= nil then
			say = nil -- (kidWords) the step line says it, beside its picture: the finger's words stopped repeating it
		end
		if beat then
			-- when to tap is said nowhere else; a player who knows it sees the finger alone: words could cover a circle
			say = if known then nil else PerfumeBeatRules.SAY
		end
		if taskSpot then
			if not ArrowRoom.free("finger") then
				hide(p) -- (arrowClear) another yellow arrow shows the way
				return
			end
			ofTask = true
			spot = project(taskSpot, fit)
			drop = WORDS_DROP
		elseif circle then
			spot = project(circle, fit)
			drop = WORDS_DROP
		elseif claw then
			spot = project(claw, fit)
			drop = WORDS_DROP
		elseif from then
			spot = project(from, fit)
			drop = WORDS_DROP
			-- (padBow, issue 5113) a gamepad picks the bow with one press, so its hint never drags
			if to and not (PadCursor.active() and LiveFlags.isOn("padBow")) then
				goal = project(to, fit)
			end
			if goal == nil then
				-- bows that are tapped, not dragged (bowDrag off), or a head off the screen: a tap on the bow
				motion = "tap"
				say = ShowHowRules.SAY_BOW_TAP
			end
		else
			spot, catMin, catMax = target(motion)
			drop = if motion == "tap" or motion == HOLD then WORDS_DROP else CAT_SIZE * 0.62 -- the words keep their place under the cat
			if
				LiveFlags.isOn(AIM_FLAG)
				and game ~= nil
				and ShowHowRules.CENTRED[game]
				and catMin ~= nil
				and catMax ~= nil
			then
				-- (hintAim) on the middle of his body, the words centred under him
				local middle = ((catMin :: Vector2) + (catMax :: Vector2)) / 2
				spot = middle
				aimWords = Vector2.new(middle.X, (catMax :: Vector2).Y)
			end
		end
	elseif claw then
		if touching or not ClawSnipRules.hintDue(idle) then
			hide(p)
			return
		end
		motion = "tap"
		spot = project(claw, fit)
	else
		local quick = LiveFlags.isOn(KidWordsRules.FLAG)
			and early()
			and stage ~= nil
			and ShowHowRules.MOTION[stage :: string] ~= nil
			and not touching
			and now - since >= KidWordsRules.EARLY_WAIT -- (kidWords) a player's first washes
		if not quick and not ShowHowRules.due(stage, since, begun, touching, now) then
			hide(p)
			return
		end
		motion = ShowHowRules.MOTION[stage :: string]
		spot, catMin, catMax = target(motion)
	end
	if spot == nil then
		hide(p)
		return
	end
	shownFor += dt
	-- (calmFinger, issue 5385) at a claw the finger leans in from the lower right: the clippers' white head is under it
	local leans = CalmTipsRules.leans(
		if claw then not ofTask else false,
		LiveFlags.isOn(CalmTipsRules.WHITE_FLAG),
		LiveFlags.isOn(HAND_FLAG)
			and (LiveFlags.isOn(FINGER_FLAG) or not LiveFlags.isOn(PICTURE_FLAG))
	)
	local scale = Kit.screenScale()
	local small = LiveFlags.isOn(SMALL_FLAG)
	local size = if motion == "tap" or motion == HOLD
		then (if small then SMALL_TAP else 120) * scale
		else (if small then SMALL_CAT else CAT_SIZE) * scale
	if fit then
		-- (hintOnCat, issue 2385) the whole motion on the cat's box and the whole finger inside the safe area
		local reach = fingerReach(scale, motion)
		if leans then
			reach.right += handSide(scale) + HAND_DIP * scale
		end
		local room = p.full.AbsoluteSize
		local safeMin = Vector2.new(reach.left, reach.top)
		local safeMax = Vector2.new(room.X - reach.right, room.Y - reach.bottom)
		if motion == "drag" or motion == "tap" then
			spot = ShowHowRules.keepIn(spot :: Vector2, safeMin, safeMax)
			if goal then
				goal = ShowHowRules.keepIn(goal, safeMin, safeMax)
			end
		end
		if motion ~= "drag" then
			local areaMin, areaMax = ShowHowRules.area(catMin, catMax, safeMin, safeMax)
			-- (kidWords) a hold reaches as far as a tap: it comes down from the same corner
			local shape = if motion == HOLD then "tap" else motion
			spot, size = ShowHowRules.fit(shape, spot :: Vector2, size, areaMin, areaMax)
		end
	end
	local anchor = spot :: Vector2
	local offset, pressed = ShowHowRules.at(motion, shownFor)
	if motion == HOLD then
		offset, pressed = KidWordsRules.hold(shownFor) -- (kidWords) down, held while it sprays, up
	end
	if beatIn ~= nil then
		pressed = if math.abs(beatIn) <= PerfumeBeatRules.PERFECT then 1 else 0
		offset = Vector2.new(0, 0.25 * (1 - pressed))
	end
	if motion == "tap" and LiveFlags.isOn(AIM_FLAG) then
		-- (hintAim) a tap lifts straight down from its spot, so the fingertip points at the camera or claw all along
		offset = Vector2.new(0, offset.Y)
	end
	if leans then
		offset = CalmTipsRules.LEAN * offset.Magnitude -- back and forth along its lean, the tip on the claw
	end
	local carried = Vector2.zero -- (stepHint) how far along a drag the finger is, in pixels
	if motion == "drag" and goal then
		local share, press = ShowHowRules.drag(shownFor)
		offset, pressed = Vector2.zero, press
		carried = (goal - anchor) * share
	end
	if Comfort.reducedMotion() then
		-- Reduced Motion: the finger rests on the spot and presses slowly, with no circles, strokes or drags
		offset = Vector2.zero
		carried = Vector2.zero
		pressed = 0.5 + 0.5 * math.sin(shownFor * math.pi)
	end
	local at = anchor + offset * size + carried
	local beside = if ofTask then besideTake(p, scale) else nil
	if beside then
		at = beside.tip
	end
	ArrowRoom.take("finger", ofTask)
	local fade = math.clamp(shownFor / ShowHowRules.FADE, 0, 1)
	local see = 1 - (1 - SEE_THROUGH) * fade
	p.holder.Position = UDim2.fromOffset(at.X, at.Y)
	p.holder.Visible = true
	-- (showHand) the hand in the dot's place: turned from pointing left to pointing up, so the left edge's middle (the
	-- fingertip) is the top middle and sits on the spot; a press pushes it in and shrinks it a touch
	local handOn = LiveFlags.isOn(HAND_FLAG)
	local fingerOn = handOn and LiveFlags.isOn(FINGER_FLAG)
	-- (arrowClear) no press ring beside the Take button: it would open over the word
	p.dot.Visible = (not handOn or fingerOn) and beside == nil
	p.hand.Visible = handOn
	local stroke = p.dot:FindFirstChildOfClass("UIStroke") :: UIStroke?
	local dot = DOT * scale * (1 - 0.25 * pressed)
	-- each written once a frame (issue 2385: the gate saw the ring's size flip between the dot's and its own each frame)
	if fingerOn then
		-- (fingerHint) the dot is the press ring under the fingertip: clear at rest, solid while pushed in
		local ring = RING * scale * (1 + 0.5 * pressed)
		p.dot.Size = UDim2.fromOffset(ring, ring)
		p.dot.BackgroundTransparency = 1 - 0.55 * pressed * fade
		if stroke then
			stroke.Transparency = 1 - pressed * fade
		end
	else
		p.dot.Size = UDim2.fromOffset(dot, dot)
		p.dot.BackgroundTransparency = see + (1 - see) * 0.2 * (1 - pressed)
		if stroke then
			stroke.Transparency = see
		end
	end
	local pictureOn = handOn and not fingerOn and LiveFlags.isOn(PICTURE_FLAG)
	local handName = CalmTipsRules.hand(pictureOn, LiveFlags.isOn(CalmTipsRules.WHITE_FLAG))
	if handName ~= drawnHand then
		drawnHand = handName
		Icons.draw(handName, p.hand)
		p.hand.ZIndex = if pictureOn then 2 else 1 -- in front of the tool
	end
	-- the tool's size: none for a tap or a drag, smaller than the hand with handPicture
	-- (kidWords) the perfume's hold keeps its bottle beside the finger
	local tool = if motion ~= HOLD and (motion == "tap" or motion == "drag" or fingerOn)
		then 0
		else (if pictureOn then PICTURE_TOOL else TOOL) * scale * (if small then SMALL else 1)
	-- (pawCarry) the hand holds the tool rather than the tool floating beside it
	local carry = handOn
		and tool > 0
		and icon ~= nil
		and motion ~= HOLD
		and LiveFlags.isOn(CARRY_FLAG)
	local dip = HAND_DIP * scale * pressed
	if handOn then
		local side = if fingerOn
			then FINGER * scale * (1 - 0.12 * pressed)
			else (if pictureOn then PICTURE_HAND else HAND)
				* scale
				* (1 - 0.12 * pressed)
				* (if small then SMALL else 1)
		p.hand.Size = UDim2.fromOffset(side, side)
		local grip = if carry then tool * (0.5 - CARRY_GRIP) else 0
		local back = (if leans then CalmTipsRules.LEAN else Vector2.new(0, 1))
			* (side / 2 + dip + grip)
		p.hand.Position = UDim2.fromOffset(back.X, back.Y)
		local turn = if beside
			then ArrowClearRules.TURN[beside.side]
			elseif leans then CalmTipsRules.LEAN_TURN
			else 90 -- 90: pointing up
		p.hand.Rotation = if pictureOn then turn - 90 else turn -- the Hand picture already points up
		if beside then
			-- it lifts off the pill and comes back to its edge, always outside it
			local off = beside.away * (side / 2 + TAKE_LIFT * scale * (1 - pressed))
			p.hand.Position = UDim2.fromOffset(off.X, off.Y)
		end
		for _, piece in p.hand:GetDescendants() do
			if piece:IsA("ImageLabel") then
				(piece :: ImageLabel).ImageTransparency = see * 0.6
			elseif piece:IsA("TextLabel") then -- the stand-in hand is a glyph, so it fades too
				(piece :: TextLabel).TextTransparency = see * 0.6
			end
		end
		dot = side -- the tool sits off the hand's size, clear of it
	end
	p.tool.Size = UDim2.fromOffset(tool, tool)
	if carry then
		-- (pawCarry) on the spot, pressed in with the hand, in front of its toes
		p.tool.AnchorPoint = Vector2.new(0.5, 0.5)
		p.tool.Position = UDim2.fromOffset(0, dip)
		p.tool.ZIndex = 3
	else
		-- the tool sits up and to the right of the dot, as HeldTool draws it under a real finger
		p.tool.AnchorPoint = Vector2.new(0, 1)
		p.tool.Position = UDim2.fromOffset(dot * 0.4, -dot * 0.4)
		p.tool.ZIndex = 1
	end
	-- (pawCarry) the tool fades with the hand, so the two read as one thing
	local toolSee = if carry then see * 0.6 else see
	p.tool.Visible = tool > 0 and icon ~= nil
	-- (calmFinger) the dry's stage is the perfume's already: the dryer by the finger, not the bottle
	local picture = CalmTipsRules.tool(
		icon,
		CalmTipsRules.DRYER,
		stage == "perfume" and meterStep == "dry",
		LiveFlags.isOn(CalmTipsRules.WHITE_FLAG)
	)
	if picture ~= drawnIcon and picture ~= nil then
		drawnIcon = picture
		for _, child in p.tool:GetChildren() do
			child:Destroy()
		end
		Icons.draw(picture, p.tool)
	end
	for _, piece in p.tool:GetDescendants() do
		if piece:IsA("ImageLabel") then
			(piece :: ImageLabel).ImageTransparency = toolSee
		elseif piece:IsA("TextLabel") then
			(piece :: TextLabel).TextTransparency = toolSee
		elseif pictureOn and piece:IsA("Frame") then -- (handPicture) a stand-in tile fades in too
			(piece :: Frame).BackgroundTransparency = toolSee
		elseif pictureOn and piece:IsA("UIStroke") then
			(piece :: UIStroke).Transparency = toolSee
		end
	end
	-- (stepHint) the words: by the spot, not riding the finger, so they can be read
	if say == nil then
		p.words.Visible = false
		return
	end
	p.wordsText.Text = DeviceWords.say(say :: string) -- (deviceWords) Tap reads Press or Click, Drag reads Move
	p.wordsText.TextSize = math.max(14, math.floor(WORDS * scale + 0.5))
	local where = if aimWords
		then ShowHowRules.wordsAt(
			aimWords,
			p.words.AbsoluteSize.Y / 2 + AIM_WORDS_GAP * scale,
			p.words.AbsoluteSize,
			p.layer.AbsoluteSize,
			WORDS_MARGIN * scale
		)
		else ShowHowRules.wordsAt(
			anchor,
			drop * scale,
			p.words.AbsoluteSize,
			p.layer.AbsoluteSize,
			WORDS_MARGIN * scale
		)
	if LiveFlags.isOn(ShowHowRules.HINT_CLEAR_FLAG) then
		local zones = controlZones(p)
		for _, zone in buttonZones(p) do
			table.insert(zones, zone)
		end
		where = ShowHowRules.clearAll(
			where,
			p.words.AbsoluteSize,
			zones,
			p.layer.AbsoluteSize,
			WORDS_MARGIN * scale,
			CONTROLS_GAP * scale
		)
	elseif LiveFlags.isOn(ShowHowRules.CLEAR_CONTROLS_FLAG) then
		where = ShowHowRules.clearOf(
			where,
			p.words.AbsoluteSize,
			controlZones(p),
			p.layer.AbsoluteSize,
			WORDS_MARGIN * scale,
			CONTROLS_GAP * scale
		)
	end
	if beside then
		local spotted = besideWords(p, beside, scale)
		if spotted == nil then
			p.words.Visible = false -- no clear spot: the button says Take
			return
		end
		where = spotted
	end
	p.words.Position = UDim2.fromOffset(where.X, where.Y)
	p.words.BackgroundTransparency = 1 - 0.92 * fade
	p.wordsText.TextTransparency = 1 - fade
	local line = p.words:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if line then
		line.Transparency = 1 - fade
	end
	p.words.Visible = true
end

function ShowHow.setStage(now: string?, tool: string?)
	if stage == "styled" and now ~= stage then
		washed += 1 -- (kidWords) the photo is the wash's last step
	end
	if now ~= stage then
		markMet() -- (stepHint) the minigame left has been met: next time it waits the idle wait
		stage = now
		restart(os.clock())
		begun = false
	end
	icon = tool
end

function ShowHow.claws(source: () -> (Vector3?, number))
	clawSource = source
end

function ShowHow.progress()
	since = os.clock()
	begun = true
	markMet() -- (stepHint) the player is playing this one
	local game = gameNow()
	tell(stepId(game)) -- (firstPointer) and the save remembers it
end

function ShowHow.bows(source: () -> (Vector3?, Vector3?))
	bowSource = source
end

function ShowHow.spots(source: () -> (Vector3?, CFrame?, Vector3?))
	spotSource = source
end

function ShowHow.meter(step: string?, fraction: number?)
	if step ~= meterStep then
		lastFill = 0
		local was = gameNow()
		meterStep = step
		if gameNow() ~= was then
			-- the bath went from the lather to the rinse: a new minigame, with its own first wait
			if was then
				met[was] = true
				if was ~= "bath" then
					tell(stepId(was)) -- (firstPointer) the lather was done
				end
			end
			restart(os.clock())
		end
	end
	local fill = fraction or 0
	gainAt = CalmTipsRules.gainAt(gainAt, lastFill, fill, os.clock())
	lastFill = fill
end

function ShowHow.task(id: string?, at: (() -> Vector3?)?)
	if id ~= taskId then
		taskId = id
		taskSince = os.clock()
	end
	taskAt = at
end

function ShowHow.taskDone(id: string)
	if ShowHowRules.TASK_SAY[id] == nil then
		return
	end
	tell(id)
	if taskId == id then
		taskId = nil
		taskAt = nil
	end
end

function ShowHow.touch(at: Vector2?, centre: Vector2?)
	if touching and at == nil then
		-- (popsWait, issue 3193) a finger lifts: the hint's wait starts again. A finger held still for the wait and
		-- then lifted showed the hint 0.12 s after the stroke.
		local PopsWaitRules = require(Shared:WaitForChild("PopsWaitRules"))
		since = PopsWaitRules.hintSince(
			since,
			true,
			false,
			os.clock(),
			LiveFlags.isOn(PopsWaitRules.FLAG)
		)
	end
	touching = at ~= nil
	if centre then
		catCentre = centre
	end
	if touching then
		since = os.clock()
	end
end

function ShowHow.build(playerGui: Instance, anyWindowOpen: (() -> boolean)?)
	if parts then
		return
	end
	windowOpen = anyWindowOpen
	local layer = Instance.new("ScreenGui")
	layer.Name = "ShowHow"
	require(script.Parent.Parent:WaitForChild("Hints")).mark(layer) -- (hintsToggle) off with Hints off
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = false
	layer.DisplayOrder = 20
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local holder = Instance.new("Frame")
	holder.Name = "Finger"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	holder.Active = false
	holder.Parent = layer
	-- (hintOnCat, issue 2385) fills the layer, so its corner and size give the safe area the finger keeps inside
	local full = Instance.new("Frame")
	full.Name = "Full"
	full.BackgroundTransparency = 1
	full.Size = UDim2.fromScale(1, 1)
	full.Active = false
	full.Parent = layer
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = Kit.WHITE
	dot.Active = false
	Kit.corner(dot, UDim.new(0.5, 0))
	local stroke = Instance.new("UIStroke")
	stroke.Color = Kit.INK
	stroke.Thickness = 3
	stroke.Parent = dot
	dot.Parent = holder
	local hand = Instance.new("Frame") -- (showHand)
	hand.Name = "Hand"
	hand.BackgroundTransparency = 1
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.Rotation = 90 -- the left-pointing hand turned to point up
	hand.Visible = false
	hand.Active = false
	hand.Parent = holder
	Icons.draw("Pointer", hand)
	local tool = Instance.new("Frame")
	tool.Name = "Tool"
	tool.BackgroundTransparency = 1
	tool.AnchorPoint = Vector2.new(0, 1)
	tool.Active = false
	tool.Parent = holder
	-- (stepHint) the words: a cream pill with ink text, the look of the HUD's cards
	local words = Instance.new("Frame")
	words.Name = "Words"
	words.AnchorPoint = Vector2.new(0.5, 0.5)
	words.AutomaticSize = Enum.AutomaticSize.XY
	words.Size = UDim2.fromOffset(0, 0)
	words.BackgroundColor3 = Kit.CREAM
	words.Visible = false
	words.Active = false
	Kit.corner(words, UDim.new(0, 14))
	Kit.stroke(words, 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 7)
	pad.PaddingBottom = UDim.new(0, 7)
	pad.Parent = words
	local wordsText = Instance.new("TextLabel")
	wordsText.Name = "Say"
	wordsText.BackgroundTransparency = 1
	wordsText.AutomaticSize = Enum.AutomaticSize.XY
	wordsText.Size = UDim2.fromOffset(0, 0)
	wordsText.Font = Kit.FONT
	wordsText.TextColor3 = Kit.INK
	wordsText.TextSize = WORDS
	wordsText.Text = ""
	wordsText.Active = false
	wordsText.Parent = words
	words.Parent = layer
	layer.Parent = playerGui
	parts = {
		layer = layer,
		full = full,
		holder = holder,
		dot = dot,
		hand = hand,
		tool = tool,
		words = words,
		wordsText = wordsText,
	}
	RunService.Heartbeat:Connect(step)
end

return ShowHow
