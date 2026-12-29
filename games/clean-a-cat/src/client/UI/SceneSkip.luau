--!strict
-- SceneSkip: the Skip button of a build's finish scene (switch sceneSkipButton, issue 4737). Derek, 2026-12-27: "make
-- the build animation a skip button in bottom right not tap to skip because people will accidentally tap and ksip it".
-- A white pill with the word Skip and a fast forward picture, in the bottom right corner from the scene's first frame
-- to its last. Only a press on it skips: a tap, click or jump press anywhere else does nothing, and nor does one on it
-- in the first READY_AFTER seconds (the second tap of a double tap on Build). On a gamepad it starts
-- with B's picture (UI/PadKey) and B presses it, never A, which is jump.
--
--   SceneSkip.show(onSkip, readyAfter?) -> remove    draws it; onSkip() on a press, at most once. remove() takes it away;
--                                       one shown before is taken away first. With readyAfter (the final scene, issue
--                                       5136) it is grey and fills up from the left for that many seconds, and only a
--                                       full one can be pressed
--   SceneSkip.isShown() -> boolean      while it shows the phone's thumbstick and jump button hide (UI.syncControls):
--                                       the jump button's place is this corner
--   SceneSkip.onShownChanged(fn)        fn() when that changes
--   SceneSkip.setCovered(on)            a window or pop-up is up over the scene (UI.syncControls): Skip steps aside, and
--                                       B is the window's again
--
-- It decides nothing: BuildMoment.skipOn (both finish scenes) says what a skip ends.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))

local SceneSkip = {}

SceneSkip.NAME = "SceneSkip"
SceneSkip.LABEL = "Skip"
SceneSkip.KEY = Enum.KeyCode.ButtonB
SceneSkip.ACTION = "CleanACat_SceneSkip"
-- Seconds from the scene's start in which a press does nothing. A buy closes the Build window and starts the scene, and
-- on every screen the Build buttons' column runs into this corner, so a quick second tap on Build lands on Skip (seen
-- in Studio, issue 4733); a B meant for that window comes in the same moment.
SceneSkip.READY_AFTER = 0.6

local FILLED = Color3.fromHex("F9AECA") -- the full part of a filling button
local WAITING = Color3.fromHex("C9BEC2") -- the part of a filling button that is not full yet
local DIM = 0.45 -- how see-through its word is until then
local INK = Color3.fromHex("662E37")
local PINK = Color3.fromHex("EC5F8D")
local PINK_SOFT = Color3.fromHex("FFE3EC")
local ORDER = 30 -- over the HUD and Suds's bubble, under the reward pop-ups
local PRIORITY = Enum.ContextActionPriority.High.Value + 15 -- over Suds's bubble (5), under a reward pop-up (20)
local EDGE = 16 -- design px from the safe area's right and bottom edges
local HEIGHT = 52 -- design px
local MIN_HEIGHT = 46 -- real px: a thumb's tap is 44
local WORD = 24
local DISC = 28
local LEFT, GAP, RIGHT = 14, 6, 8
local WIDER = 1.2 -- a device draws words a little wider than they measure

local remove: (() -> ())? = nil
local shownButton: TextButton? = nil
local covered = false
local listeners: { () -> () } = {}

local function tell()
	for _, fn in listeners do
		fn()
	end
end

function SceneSkip.isShown(): boolean
	return remove ~= nil
end

function SceneSkip.onShownChanged(fn: () -> ())
	table.insert(listeners, fn)
end

function SceneSkip.setCovered(on: boolean)
	covered = on
	local button = shownButton
	if button then
		button.Visible = not on
	end
end

-- The fast forward picture: two white arrows on a pink disc, as the loading screen's Skip.
local function arrows(parent: Instance): Frame
	local disc = Instance.new("Frame")
	disc.Name = "Arrows"
	disc.AnchorPoint = Vector2.new(1, 0.5)
	disc.Position = UDim2.new(1, -RIGHT, 0.5, 0)
	disc.Size = UDim2.fromOffset(DISC, DISC)
	disc.BackgroundColor3 = PINK
	disc.BorderSizePixel = 0
	disc.Active = false
	Kit.corner(disc, UDim.new(0.5, 0))
	for _, x in { -4, 4 } do
		for i, angle in { 45, -45 } do
			local bar = Instance.new("Frame")
			bar.Name = "Bar"
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.new(0.5, x, 0.5, if i == 1 then -2.5 else 2.5)
			bar.Size = UDim2.fromOffset(9, 4)
			bar.Rotation = angle
			bar.BackgroundColor3 = Kit.WHITE
			bar.BorderSizePixel = 0
			bar.Active = false
			Kit.corner(bar, UDim.new(0.5, 0))
			bar.Parent = disc
		end
	end
	disc.Parent = parent
	return disc
end

function SceneSkip.show(onSkip: () -> (), readyAfter: number?): () -> ()
	local before = remove
	if before then
		before()
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return function() end
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = SceneSkip.NAME
	gui.ResetOnSpawn = false
	gui.DisplayOrder = ORDER
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- clear of a notch
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local button = Instance.new("TextButton")
	button.Name = "Skip"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Kit.WHITE
	button.BorderSizePixel = 0
	button.AnchorPoint = Vector2.new(1, 1)
	button.Selectable = false -- a gamepad presses it with B, so a jump press (A) never can
	button.Visible = not covered
	button.Modal = true -- frees a mouse held at the middle of the screen (first person, shift lock)
	button:SetAttribute("Says", "Skip to the end")
	Kit.corner(button, UDim.new(0.5, 0))
	local rim = Kit.stroke(button, 3)
	rim.Color = INK
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local scale = Instance.new("UIScale")
	scale.Parent = button

	local word = Instance.new("TextLabel")
	word.Name = "Word"
	word.BackgroundTransparency = 1
	word.Font = Kit.FONT
	word.Text = SceneSkip.LABEL
	word.TextColor3 = INK
	word.Active = false
	word.Parent = button
	local disc = arrows(button)
	local key = PadKey.new(SceneSkip.KEY, DISC + 4, "PadKey")
	key.AnchorPoint = Vector2.new(0, 0.5)
	key.Position = UDim2.new(0, RIGHT, 0.5, 0)
	key.Parent = button

	-- every size is set from the word's width, so nothing grows to fit a child
	local function place()
		local s = Kit.screenScale()
		scale.Scale = s
		local high = math.max(HEIGHT, math.ceil(MIN_HEIGHT / s))
		local pad = Comfort.input() == Enum.PreferredInput.Gamepad
		key.Visible = pad
		local left = if pad then RIGHT + key.Size.X.Offset + GAP else LEFT
		word.TextSize = Kit.pillText(WORD, high, 0)
		local drawn = Kit.drawnSize(word.TextSize)
		local wide = TextService:GetTextSize(word.Text, WORD, Kit.FONT, Vector2.new(10000, 1000)).X
		local room = math.ceil(wide * math.max(drawn / WORD, 1) * WIDER)
		word.Position = UDim2.fromOffset(left, 0)
		word.Size = UDim2.new(0, room, 1, 0)
		button.Size = UDim2.fromOffset(left + room + GAP + DISC + RIGHT, high)
		local tv = if Comfort.tenFoot() then Comfort.TV_INSET else 0
		button.Position = UDim2.new(1 - tv, -EDGE * s, 1 - tv, -EDGE * s)
	end
	place()
	button.Parent = gui
	shownButton = button
	gui.Parent = playerGui

	local began = os.clock()
	local pressed = false
	local wait = readyAfter or SceneSkip.READY_AFTER
	local function press()
		if not pressed and os.clock() - began >= wait then
			pressed = true
			onSkip()
		end
	end
	local hooks: { RBXScriptConnection } = {
		button.Activated:Connect(press),
		button.MouseEnter:Connect(function()
			button.BackgroundColor3 = PINK_SOFT
		end),
		button.MouseLeave:Connect(function()
			button.BackgroundColor3 = Kit.WHITE
		end),
		Comfort.onInputChanged(place),
	}
	if readyAfter then
		-- a hard edge between pink and grey, moved from its left end to its right one
		local fill = Instance.new("UIGradient")
		fill.Name = "Fill"
		fill.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, FILLED),
			ColorSequenceKeypoint.new(0.499, FILLED),
			ColorSequenceKeypoint.new(0.501, WAITING),
			ColorSequenceKeypoint.new(1, WAITING),
		})
		local function draw(share: number)
			fill.Offset = Vector2.new(share - 0.5, 0)
		end
		draw(0)
		fill.Parent = button
		word.TextTransparency = DIM
		disc.BackgroundColor3 = WAITING
		local filling: RBXScriptConnection
		filling = RunService.PreRender:Connect(function()
			local share = math.min((os.clock() - began) / readyAfter, 1)
			draw(share)
			if share >= 1 then
				filling:Disconnect()
				fill:Destroy()
				word.TextTransparency = 0
				disc.BackgroundColor3 = PINK
			end
		end)
		table.insert(hooks, filling)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		table.insert(hooks, camera:GetPropertyChangedSignal("ViewportSize"):Connect(place))
	end
	ContextActionService:BindActionAtPriority(
		SceneSkip.ACTION,
		function(_name: string, state: Enum.UserInputState): Enum.ContextActionResult
			if covered then
				return Enum.ContextActionResult.Pass
			end
			if state == Enum.UserInputState.Begin then
				press()
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		PRIORITY,
		SceneSkip.KEY
	)

	local function away()
		if remove == nil or gui.Parent == nil then
			return
		end
		remove = nil
		shownButton = nil
		ContextActionService:UnbindAction(SceneSkip.ACTION)
		for _, hook in hooks do
			hook:Disconnect()
		end
		gui:Destroy()
		tell()
	end
	remove = away
	tell()
	return away
end

return SceneSkip
