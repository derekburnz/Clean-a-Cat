--!strict
-- PadCursor: the wash hand a gamepad moves (switch padWash, issue 3262; rules in Shared.PadCursorRules). While a cat
-- is in the close-up wash view and the player's last input was a gamepad, a ring shows on the cat: the left stick
-- moves it (walking is paused in the close-up, so the stick is free) and ScrubController reads its point for a
-- press of the right trigger or A, where it read the middle of the screen before. Under it a small guide shows the
-- two buttons as the player's own controller draws them (UI/PadKey): the stick with "Move", the trigger with
-- "Hold"; it sits just over the HUD's tool row and goes once the player has used both for a few seconds, until the
-- next cat. Client only and a look plus a point: it sends nothing, and the server checks every wash step as before.
--
--   PadCursor.tick(dt, want, home, phase?, aim?, aimWorld?)
--                                   once a frame from ScrubController: `want` whether the hand shows now, `home`
--                                   where the cat is on the screen (GUI space, as InputObject.Position), for the
--                                   hand's first place; (padGaps) `phase` the part of the wash, `aim` and
--                                   `aimWorld` the next claw on the screen and in the world
--   PadCursor.point() -> Vector2?   where the hand is, in GUI space; nil while it does not show
--   PadCursor.active() -> boolean   the hand shows
--   PadCursor.key(input) -> boolean  `input` is the button that holds the tool down (PadCursorRules.presses)
--   PadCursor.pressed(down)         the ring squeezes while the button is held
--   PadCursor.wants(closeUp, steppedOut) -> boolean   PadCursorRules.wants for this player, now
--   PadCursor.phase(step, stage) -> string            (padGaps) PadCursorRules.phase
--
-- (switch padGaps, issue 3707, from the live bug hunt in Studio's Controller Emulator) the guide showed on the first
-- wash step only: once the scrub had taught it, it stayed away for the claws and the bow. With the switch it comes back
-- on each new part of the wash (`phase`, PadCursorRules.phase) with that part's button and word: A and "Press" for the
-- claws and the photo, the trigger and "Hold" for the rest (PadCursorRules.guide), until used (PadCursorRules.learned).
-- `aim` is where the hand should go by itself (the next claw to clip): it glides there each time the aim moves to a
-- new claw, until the stick moves it. And as the hand shows, or a new part starts, a stale selection ring on the HUD
-- (Give up) is let go, so A is the wash's press and never Give up's.
-- (switch padBow, issue 5113) the bow is such an aim too, with A and "Press": it is picked with one press, never dragged.
-- (switch padSticks, issue 5125) the right stick moves the hand too: the close-up holds the camera, so a player who aims
-- with it, as in most games, saw a hand that did not move. The stick pushed further counts (PadCursorRules.stick).
-- (switch padTidy, issue 5132) a stick still held from walking into the tub pushed the hand off the cat as it showed: the
-- hand waits SETTLE seconds, or until the stick rests.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PadCursorRules = require(Shared:WaitForChild("PadCursorRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local GamepadNav = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("GamepadNav"))
local Kit = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Kit"))
local PadKey = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("PadKey"))

local PadCursor = {}

PadCursor.FLAG = PadCursorRules.FLAG
PadCursor.RING = 46 -- design px across: the sponge's reach on the cat, about
PadCursor.SQUEEZE = 0.8 -- the ring's size while the button is held
PadCursor.KEY = 34 -- design px: a button picture in the guide
PadCursor.WORDS = 22 -- design px: the guide's words
PadCursor.GUIDE_UP = 0.2 -- of the screen's height: the guide's middle above the bottom when no tool row shows
PadCursor.GUIDE_GAP = 10 -- real px between the guide and the tool row under it
PadCursor.LEARNED = 3 -- seconds of moving the hand with the button held after which the guide goes, for this cat
PadCursor.TIDY_FLAG = "padTidy"
PadCursor.SETTLE = 0.5 -- (padTidy) seconds a held stick does not move a hand that just showed
PadCursor.MOVE = "Move"
PadCursor.HOLD = "Hold"
PadCursor.GAPS_FLAG = "padGaps"
PadCursor.GLIDE = 12 -- (padGaps) how fast the hand eases onto its aim: the share of the way left closed a second, about

type Parts = {
	layer: ScreenGui,
	ring: Frame,
	scale: UIScale,
	guide: Frame,
	guideScale: UIScale,
	keyHold: Frame,
	keyPress: Frame, -- (padGaps) A, for a part done with one press
	wordHold: TextLabel,
}

local parts: Parts? = nil
local at: Vector2? = nil
local stick = Vector2.zero
local rightStick = Vector2.zero -- (padSticks)
local settle = 0 -- (padTidy) seconds left in which the held stick is not the hand's
local listening = false
local down = false
local used = 0 -- seconds this cat's hand has moved with the button held
local presses = 0 -- (padGaps) presses since this part of the wash began
local phaseNow: string? = nil -- (padGaps) the part of the wash the guide is for
local aimAt: Vector3? = nil -- (padGaps) the last aim in the world, to tell a new claw from the same one
local gliding = false -- (padGaps) the hand eases onto the aim until the stick moves
-- the HUD's rows at the bottom of a wash (the tool tray, and UI/HUD/ToolRow), looked up when the hand shows
local ROWS = { "ToolTray", "ToolRow" }
local rows: { GuiObject } = {}

local function listen()
	if listening then
		return
	end
	listening = true
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = Vector2.new(input.Position.X, input.Position.Y)
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			rightStick = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = Vector2.zero
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			rightStick = Vector2.zero
		end
	end)
end

local function word(text: string, order: number, parent: Instance): TextLabel
	local label = Kit.outlined("Word" .. text, parent)
	label.Text = text
	label.TextSize = PadCursor.WORDS
	label.LayoutOrder = order
	return label
end

local function build(): Parts?
	local have = parts
	if have and have.layer.Parent then
		return have
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "CleanACat_PadCursor"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = false -- GUI space, as InputObject.Position and the press hint's layer
	layer.DisplayOrder = 20 -- with the show-how finger: over the HUD, under windows (it hides while one is open)
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.Enabled = false

	-- the hand: a white ring with an ink edge and a small dot at the point itself
	local ring = Instance.new("Frame")
	ring.Name = "Hand"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Size = UDim2.fromOffset(PadCursor.RING, PadCursor.RING)
	ring.BackgroundTransparency = 1
	ring.Active = false
	Kit.corner(ring, UDim.new(0.5, 0))
	local white = Kit.stroke(ring, 4)
	white.Color = Kit.WHITE
	local ink = Instance.new("Frame")
	ink.Name = "Edge"
	ink.AnchorPoint = Vector2.new(0.5, 0.5)
	ink.Position = UDim2.fromScale(0.5, 0.5)
	ink.Size = UDim2.new(1, 8, 1, 8)
	ink.BackgroundTransparency = 1
	ink.Active = false
	Kit.corner(ink, UDim.new(0.5, 0))
	Kit.stroke(ink, 2)
	ink.Parent = ring
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(8, 8)
	dot.BackgroundColor3 = Kit.WHITE
	dot.Active = false
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 2)
	dot.Parent = ring
	local scale = Instance.new("UIScale")
	scale.Parent = ring
	ring.Parent = layer

	-- the guide: the stick's picture and "Move", the trigger's picture and "Hold", outlined words with no box
	local guide = Instance.new("Frame")
	guide.Name = "Guide"
	guide.AnchorPoint = Vector2.new(0.5, 0.5)
	guide.AutomaticSize = Enum.AutomaticSize.XY
	guide.Size = UDim2.fromOffset(0, 0)
	guide.BackgroundTransparency = 1
	guide.Active = false
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 8)
	row.Parent = guide
	local move = PadKey.new(Enum.KeyCode.Thumbstick1, PadCursor.KEY, "KeyMove")
	move.LayoutOrder = 1
	move.Parent = guide
	word(PadCursor.MOVE, 2, guide)
	local gap = Instance.new("Frame")
	gap.Name = "Gap"
	gap.BackgroundTransparency = 1
	gap.Size = UDim2.fromOffset(10, 1)
	gap.LayoutOrder = 3
	gap.Parent = guide
	local hold = PadKey.new(Enum.KeyCode.ButtonR2, PadCursor.KEY, "KeyHold")
	hold.LayoutOrder = 4
	hold.Parent = guide
	-- (padGaps) A in the trigger's place for a part done with one press; the word follows the button
	local press = PadKey.new(Enum.KeyCode.ButtonA, PadCursor.KEY, "KeyPress")
	press.LayoutOrder = 4
	press.Visible = false
	press.Parent = guide
	local holdWord = word(PadCursor.HOLD, 5, guide)
	local guideScale = Instance.new("UIScale")
	guideScale.Parent = guide
	guide.Parent = layer

	layer.Parent = playerGui
	local made: Parts = {
		layer = layer,
		ring = ring,
		scale = scale,
		guide = guide,
		guideScale = guideScale,
		keyHold = hold,
		keyPress = press,
		wordHold = holdWord,
	}
	parts = made
	return made
end

local function windowOpen(): boolean
	return GamepadNav.openWindow() ~= nil
end

function PadCursor.wants(closeUp: boolean, steppedOut: boolean): boolean
	if not closeUp then
		return false -- the usual frame: nothing more is read
	end
	return PadCursorRules.wants(
		LiveFlags.isOn(PadCursor.FLAG),
		Comfort.input().Name,
		closeUp,
		steppedOut,
		windowOpen()
	)
end

-- (padGaps) the part of the wash under way, for the guide (PadCursorRules.phase)
function PadCursor.phase(step: string?, stage: string?): string
	return PadCursorRules.phase(step, stage)
end

function PadCursor.point(): Vector2?
	return at
end

function PadCursor.active(): boolean
	return at ~= nil
end

-- Whether `input` is the gamepad button that holds the wash tool down: the right trigger always, A while the hand
-- shows (walking and jumping are paused in the close-up).
function PadCursor.key(input: InputObject): boolean
	return PadCursorRules.presses(input.KeyCode.Name, at ~= nil)
end

function PadCursor.pressed(isDown: boolean)
	if isDown and not down then
		presses += 1
	end
	down = isDown
end

local function gapsOn(): boolean
	return LiveFlags.isOn(PadCursor.GAPS_FLAG)
end

-- (padGaps) lets go of a selection left on the HUD behind the wash (Give up), never one inside an open window
local function dropStaleSelection()
	if windowOpen() then
		return
	end
	if GuiService.SelectedObject ~= nil then
		pcall(function()
			GuiService.SelectedObject = nil
		end)
	end
end

-- The guide's middle, real px from the layer's top: just over the HUD's tool row while it shows, so the two never
-- share a line on a phone; else a fixed share above the bottom.
local function guideY(p: Parts, height: number): number
	local top = height * (1 - PadCursor.GUIDE_UP)
	for _, row in rows do
		if row.Parent and row.Visible and row.AbsoluteSize.Y > 0 then
			local over = row.AbsolutePosition.Y - PadCursor.GUIDE_GAP - p.guide.AbsoluteSize.Y / 2
			if over > height * 0.4 then
				top = math.min(top, over)
			end
		end
	end
	return top
end

local function hide()
	at = nil
	down = false
	local p = parts
	if p then
		p.layer.Enabled = false
	end
end

function PadCursor.tick(
	dt: number,
	want: boolean,
	home: Vector2?,
	phase: string?,
	aim: Vector2?,
	aimWorld: Vector3?
)
	if not want then
		if at ~= nil then
			hide()
		end
		phaseNow, aimAt, gliding = nil, nil, false
		return
	end
	local gaps = gapsOn()
	local p = build()
	if p == nil then
		return
	end
	listen()
	local size = p.layer.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local was = at
	local now: Vector2
	local aimX, aimY = stick.X, stick.Y
	if LiveFlags.isOn(PadCursorRules.STICKS_FLAG) then
		aimX, aimY = PadCursorRules.stick(aimX, aimY, rightStick.X, rightStick.Y)
	end
	if was == nil and LiveFlags.isOn(PadCursor.TIDY_FLAG) then
		settle = PadCursor.SETTLE
	end
	if settle > 0 then
		local pushX, pushY = PadCursorRules.push(aimX, aimY)
		settle = if pushX == 0 and pushY == 0 then 0 else settle - dt
		aimX, aimY = 0, 0
	end
	if was == nil then
		local x, y = PadCursorRules.home(
			if home then home.X else nil,
			if home then home.Y else nil,
			size.X,
			size.Y
		)
		now = Vector2.new(x, y)
		p.layer.Enabled = true
		used = 0
		presses = 0
		if gaps then
			dropStaleSelection()
		end
		table.clear(rows)
		for _, name in ROWS do
			local found = p.layer.Parent and p.layer.Parent:FindFirstChild(name, true)
			if found and found:IsA("GuiObject") then
				table.insert(rows, found :: GuiObject)
			end
		end
	else
		local x, y = PadCursorRules.step(was.X, was.Y, aimX, aimY, dt, size.X, size.Y)
		if down and (x ~= was.X or y ~= was.Y) then
			used += dt
		end
		now = Vector2.new(x, y)
	end
	local part = phase or ""
	if gaps then
		if part ~= phaseNow then
			-- a new part of the wash: its guide shows again, and no stale ring is left on the HUD
			if phaseNow ~= nil then
				used = 0
				presses = 0
				dropStaleSelection()
			end
			phaseNow = part
		end
		-- the hand eases onto a new aim (the next claw) until the stick moves it
		local moved = if part == PadCursorRules.BOW then PadCursorRules.BOW_MOVED else 0.01
		if aimWorld == nil then
			aimAt, gliding = nil, false
		elseif aimAt == nil or (aimWorld - aimAt).Magnitude > moved then
			aimAt, gliding = aimWorld, true
		end
		local pushX, pushY = PadCursorRules.push(aimX, aimY)
		if pushX ~= 0 or pushY ~= 0 then
			gliding = false
		end
		if gliding and aim then
			local x, y = PadCursorRules.step(aim.X, aim.Y, 0, 0, 0, size.X, size.Y) -- kept inside the edge
			now = now:Lerp(Vector2.new(x, y), math.clamp(dt * PadCursor.GLIDE, 0, 1))
		end
		local key, says = PadCursorRules.guide(part)
		p.keyPress.Visible = key == PadCursorRules.PRESS
		p.keyHold.Visible = not p.keyPress.Visible
		p.wordHold.Text = says
		p.guide.Visible = not PadCursorRules.learned(part, used, presses)
	else
		p.keyPress.Visible = false
		p.keyHold.Visible = true
		p.wordHold.Text = PadCursor.HOLD
		p.guide.Visible = used < PadCursor.LEARNED
	end
	at = now
	p.layer.Enabled = part ~= PadCursorRules.BEAT -- (perfumeBeat) no aiming: the circles show the button themselves
	p.guide.Position = UDim2.fromOffset(size.X / 2, guideY(p, size.Y))
	local screen = Kit.screenScale()
	p.ring.Position = UDim2.fromOffset(now.X, now.Y)
	p.scale.Scale = screen * (if down then PadCursor.SQUEEZE else 1)
	p.guideScale.Scale = screen
end

return PadCursor
