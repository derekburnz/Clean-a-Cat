--!strict
-- AdventWindow: the Christmas advent calendar (issue 1394, switch advent; Design's tuning section 16) and its gift
-- button left of the coin pill.
--
--   AdventWindow.build(root)          makes the window once and returns its layer (UI registers "Advent")
--   AdventWindow.buildButton(root, pill, hidden, open)
--                                     makes the gift button: it stands left of pill() (the coin pill, or nil), and
--                                     shows only while the switch is on, a door is ready and hidden() is false;
--                                     open() runs when it is pressed
--   AdventWindow.set(value)           draws from the AdventDoors attribute (AdventRules.decode; nil hides it all)
--   AdventWindow.onDoor(fn)           fn(door) when a ready door is pressed
--
-- 24 doors in a 6 by 4 grid. Every door shows its prize before it opens. A ready door glows green and opens with one
-- tap; an opened door is ticked and faded; a later door waits with its prize showing. Doors 6, 12, 18 and 24 are
-- gold. A missed door reads "Ready", never "Missed". The window opens only from the button, never by itself. UI never
-- fires remotes: AdventController sends the door and the server decides.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local AdventWindow = {}

local COLUMNS = 6
local READY_FILL, READY_EDGE = Color3.fromHex("F1FFF0"), Color3.fromHex("3DBF3F")
local GOT_FILL, GOT_EDGE = Color3.fromHex("F1FBF4"), Color3.fromHex("9ED9B2")
local GOLD_TOP = Color3.fromHex("FFF6D6")
local DOT = Color3.fromHex("E83A3A")
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8
local BUTTON_GAP = 10 -- real px between the gift button and the coin pill
local MIN_TAP = 44 -- real px

local SIZES = {
	full = {
		width = 1040,
		band = 72,
		title = 38,
		badge = 96,
		pad = 20,
		gap = 10,
		tileH = 118,
		n = 26,
		what = 21,
		note = 19,
		tilePad = 6,
		line = 4,
	},
	short = {
		width = 900,
		band = 56,
		title = 32,
		badge = 80,
		pad = 10,
		gap = 6,
		tileH = 78,
		n = 19,
		what = 19,
		note = 19,
		tilePad = 4,
		line = 2,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	grid: Frame,
	note: TextLabel,
}

local parts: Parts? = nil
local states: { string }? = nil
local doorListeners: { (door: number) -> () } = {}
local buttonRefresh: (() -> ())? = nil

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.Parent = parent
	return label
end

local function on(): boolean
	return LiveFlags.isOn(AdventRules.FLAG)
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	return width / scale
end

local function drawDoor(door: number, state: string, parent: Frame, s: Sizes, width: number)
	local ready = state == AdventRules.READY
	local got = state == AdventRules.OPENED
	local gold = AdventRules.GOLD[door] == true
	local tile: GuiObject
	if ready then
		local button = Instance.new("TextButton")
		button.Text = ""
		button.AutoButtonColor = true
		button:SetAttribute("Says", `Open door {door}`)
		button.Activated:Connect(function()
			for _, listener in doorListeners do
				task.spawn(listener, door)
			end
		end)
		tile = button
	else
		tile = Instance.new("Frame")
	end
	tile.Name = `Door{door}`
	tile.LayoutOrder = door
	tile.Size = UDim2.fromOffset(width, s.tileH)
	tile.BackgroundColor3 = if got then GOT_FILL elseif ready then READY_FILL else Kit.WHITE
	tile.BorderSizePixel = 0
	tile.Parent = parent
	Kit.corner(tile, UDim.new(0, 14))
	local edge = Kit.stroke(tile, if ready then 5 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if ready
		then READY_EDGE
		elseif got then GOT_EDGE
		elseif gold then Kit.GOLD
		else Kit.line()
	if gold and not got then
		local tint = Instance.new("UIGradient")
		tint.Rotation = 90
		tint.Color = ColorSequence.new(GOLD_TOP, Kit.WHITE)
		tint.Parent = tile
	end

	local column = frame("Stack", tile)
	column.Size = UDim2.fromScale(1, 1)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, s.tilePad), UDim.new(0, s.tilePad)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = column
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 1)
	layout.Parent = column

	local n = words("Number", column, s.n)
	n.LayoutOrder = 1
	n.Size = UDim2.new(1, 0, 0, s.n + s.line)
	n.Text = if ready then `{door}  Ready` else tostring(door)
	n.TextColor3 = if ready then READY_EDGE elseif gold then Kit.GOLD_INK else Kit.INK_SOFT
	Kit.shrinkToFit(n, s.n)
	for index, line in AdventRules.lines(door) do
		local what = words(`What{index}`, column, s.what)
		what.LayoutOrder = 1 + index
		what.Size = UDim2.new(1, 0, 0, s.what + s.line)
		what.Text = line
		what.TextTransparency = if got then 0.45 else 0
		Kit.shrinkToFit(what, s.what)
	end

	if got then
		local tick = frame("Tick", tile)
		tick.AnchorPoint = Vector2.new(1, 0)
		tick.Position = UDim2.new(1, -4, 0, 4)
		tick.Size = UDim2.fromOffset(s.n + 6, s.n + 6)
		tick.ZIndex = 3
		Icons.draw("Check", tick)
	end
end

local function clear(holder: Frame)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(s.width, screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad

	local inner = width - 2 * s.pad
	local tileW = math.floor((inner - (COLUMNS - 1) * s.gap) / COLUMNS)
	local grid = p.grid
	clear(grid)
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellSize = UDim2.fromOffset(tileW, s.tileH)
	layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.FillDirectionMaxCells = COLUMNS
	layout.Parent = grid
	local rows = math.ceil(AdventRules.DOORS / COLUMNS)
	grid.Size = UDim2.new(1, 0, 0, rows * s.tileH + (rows - 1) * s.gap + 6)
	local now = states
	if now then
		for door, state in now do
			drawDoor(door, state, grid, s, tileW)
		end
	end

	local ready = if now then AdventRules.readyCount(now) else 0
	p.note.Visible = not short -- a phone held sideways keeps every door on screen instead
	p.note.TextSize = s.note
	p.note.Size = UDim2.new(1, 0, 0, s.note * 2 + 8)
	p.note.Text = if ready > 0
		then "Tap a green door to open it. Today's door always opens, and up to 2 doors you missed open each day too."
		else "All caught up! A new door opens every day until Christmas Eve."
end

function AdventWindow.set(value: unknown)
	states = AdventRules.decode(value)
	local p = parts
	if p then
		if states == nil then
			p.window.layer.Visible = false
		elseif p.window.layer.Visible then
			redraw()
		end
	end
	local refresh = buttonRefresh
	if refresh then
		refresh()
	end
end

function AdventWindow.onDoor(fn: (door: number) -> ())
	table.insert(doorListeners, fn)
end

function AdventWindow.build(root: Instance): Frame
	local window = Window.new("Advent", "Advent calendar", "Gift", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		end
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 10)
	stack.Parent = window.body

	local grid = frame("Doors", window.body)
	grid.LayoutOrder = 1
	local note = words("Note", window.body, 19)
	note.LayoutOrder = 2
	note.FontFace = Kit.BODY_FACE
	note.TextColor3 = Kit.INK_SOFT
	note.TextWrapped = true
	Kit.minText(note)

	parts = { window = window, pad = pad, grid = grid, note = note }
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AdventRules.FLAG)
		:Connect(function()
			if not on() then
				window.layer.Visible = false
			end
		end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

function AdventWindow.buildButton(
	root: Frame,
	pill: () -> GuiObject?,
	hidden: () -> boolean,
	open: () -> ()
)
	local button = Instance.new("TextButton")
	button.Name = "AdventButton"
	button.Text = ""
	button.AnchorPoint = Vector2.new(1, 0)
	button.BackgroundColor3 = Kit.CREAM
	button.AutoButtonColor = true
	button.Visible = false
	button.ZIndex = 5
	button:SetAttribute("Says", "Advent calendar")
	Kit.corner(button, UDim.new(0.5, 0))
	local ring = Kit.stroke(button, 3)
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Color = Kit.INK
	local icon = frame("Pic", button)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.72, 0.72)
	Icons.draw("Gift", icon)
	local dot = frame("Dot", button)
	dot.BackgroundTransparency = 0
	dot.BackgroundColor3 = DOT
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.76, 0.24)
	dot.Size = UDim2.fromScale(0.24, 0.24)
	dot.ZIndex = 6
	Kit.corner(dot, UDim.new(0.5, 0))
	button.Parent = root
	button.Activated:Connect(function()
		open()
	end)

	local function place()
		local now = states
		local target = pill()
		local show = on()
			and now ~= nil
			and AdventRules.readyCount(now) > 0
			and target ~= nil
			and not hidden()
		if not show or target == nil then
			if button.Visible then
				button.Visible = false
			end
			return
		end
		local side = math.max(MIN_TAP, math.floor(target.AbsoluteSize.Y + 0.5))
		local x = target.AbsolutePosition.X - root.AbsolutePosition.X - BUTTON_GAP
		local y = target.AbsolutePosition.Y
			- root.AbsolutePosition.Y
			+ (target.AbsoluteSize.Y - side) / 2
		local size = UDim2.fromOffset(side, side)
		local at = UDim2.fromOffset(math.floor(x + 0.5), math.max(0, math.floor(y + 0.5)))
		if button.Size ~= size then
			button.Size = size
		end
		if button.Position ~= at then
			button.Position = at
		end
		if not button.Visible then
			button.Visible = true
		end
	end
	buttonRefresh = place
	-- the coin pill moves with the screen, the wash and its bump, so the button follows it each frame (cheap: it only
	-- writes when something changed)
	RunService.RenderStepped:Connect(place)
	Players.LocalPlayer:GetAttributeChangedSignal(AdventRules.ATTRIBUTE):Connect(place)
	place()
end

return AdventWindow
