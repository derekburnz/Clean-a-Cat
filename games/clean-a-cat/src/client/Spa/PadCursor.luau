--!strict
-- PadCursor: the wash hand a gamepad moves (switch padWash, issue 3262; rules in Shared.PadCursorRules). While a cat
-- is in the close-up wash view and the player's last input was a gamepad, a ring shows on the cat: the left stick
-- moves it (walking is paused in the close-up, so the stick is free) and ScrubController reads its point for a
-- press of the right trigger or A, where it read the middle of the screen before. Under it a small guide shows the
-- two buttons as the player's own controller draws them (UI/PadKey): the stick with "Move", the trigger with
-- "Hold"; it sits just over the HUD's tool row and goes once the player has used both for a few seconds, until the
-- next cat. Client only and a look plus a point: it sends nothing, and the server checks every wash step as before.
--
--   PadCursor.tick(dt, want, home)  once a frame from ScrubController: `want` whether the hand shows now, `home`
--                                   where the cat is on the screen (GUI space, as InputObject.Position), for the
--                                   hand's first place
--   PadCursor.point() -> Vector2?   where the hand is, in GUI space; nil while it does not show
--   PadCursor.active() -> boolean   the hand shows
--   PadCursor.key(input) -> boolean  `input` is the button that holds the tool down (PadCursorRules.presses)
--   PadCursor.pressed(down)         the ring squeezes while the button is held
--   PadCursor.wants(closeUp, steppedOut) -> boolean   PadCursorRules.wants for this player, now
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PadCursorRules = require(Shared:WaitForChild("PadCursorRules"))

local UIFolder = ((script.Parent :: Instance).Parent :: Instance):WaitForChild("UI")
local Comfort = require(UIFolder:WaitForChild("Comfort"))
local Kit = require(UIFolder:WaitForChild("Kit"))
local PadKey = require(UIFolder:WaitForChild("PadKey"))

local PadCursor = {}

PadCursor.FLAG = PadCursorRules.FLAG
PadCursor.RING = 46 -- design px across: the sponge's reach on the cat, about
PadCursor.SQUEEZE = 0.8 -- the ring's size while the button is held
PadCursor.KEY = 34 -- design px: a button picture in the guide
PadCursor.WORDS = 22 -- design px: the guide's words
PadCursor.GUIDE_UP = 0.2 -- of the screen's height: the guide's middle above the bottom when no tool row shows
PadCursor.GUIDE_GAP = 10 -- real px between the guide and the tool row under it
PadCursor.LEARNED = 3 -- seconds of moving the hand with the button held after which the guide goes, for this cat
PadCursor.MOVE = "Move"
PadCursor.HOLD = "Hold"

type Parts = {
	layer: ScreenGui,
	ring: Frame,
	scale: UIScale,
	guide: Frame,
	guideScale: UIScale,
}

local parts: Parts? = nil
local at: Vector2? = nil
local stick = Vector2.zero
local listening = false
local down = false
local used = 0 -- seconds this cat's hand has moved with the button held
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
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = Vector2.zero
		end
	end)
end

local function word(text: string, order: number, parent: Instance)
	local label = Kit.outlined("Word" .. text, parent)
	label.Text = text
	label.TextSize = PadCursor.WORDS
	label.LayoutOrder = order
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
	word(PadCursor.HOLD, 5, guide)
	local guideScale = Instance.new("UIScale")
	guideScale.Parent = guide
	guide.Parent = layer

	layer.Parent = playerGui
	local made: Parts =
		{ layer = layer, ring = ring, scale = scale, guide = guide, guideScale = guideScale }
	parts = made
	return made
end

local function windowOpen(): boolean
	local nav = UIFolder:FindFirstChild("GamepadNav")
	if nav == nil or not nav:IsA("ModuleScript") then
		return false
	end
	return (require(nav) :: any).openWindow() ~= nil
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
	down = isDown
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

function PadCursor.tick(dt: number, want: boolean, home: Vector2?)
	if not want then
		if at ~= nil then
			hide()
		end
		return
	end
	local p = build()
	if p == nil then
		return
	end
	listen()
	local size = p.layer.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local now = at
	if now == nil then
		local x, y = PadCursorRules.home(
			if home then home.X else nil,
			if home then home.Y else nil,
			size.X,
			size.Y
		)
		now = Vector2.new(x, y)
		p.layer.Enabled = true
		used = 0
		table.clear(rows)
		for _, name in ROWS do
			local found = p.layer.Parent and p.layer.Parent:FindFirstChild(name, true)
			if found and found:IsA("GuiObject") then
				table.insert(rows, found :: GuiObject)
			end
		end
	else
		local x, y = PadCursorRules.step(now.X, now.Y, stick.X, stick.Y, dt, size.X, size.Y)
		if down and (x ~= now.X or y ~= now.Y) then
			used += dt
		end
		now = Vector2.new(x, y)
	end
	at = now
	p.guide.Visible = used < PadCursor.LEARNED
	p.guide.Position = UDim2.fromOffset(size.X / 2, guideY(p, size.Y))
	local screen = Kit.screenScale()
	p.ring.Position = UDim2.fromOffset(now.X, now.Y)
	p.scale.Scale = screen * (if down then PadCursor.SQUEEZE else 1)
	p.guideScale.Scale = screen
end

return PadCursor
