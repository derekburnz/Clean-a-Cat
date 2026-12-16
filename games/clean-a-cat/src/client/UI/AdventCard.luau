--!strict
-- AdventCard: the advent calendar's window (AdventRules.WINDOW, switch advent with christmasEvent, issue 2178; the
-- look after Catch a Cat Cafe's advent card, issue 2337). It opens only from a way in the player taps or walks into
-- (the Daily window's tab, the Event Booth's button, the ring in front of the board on the square); nothing else
-- opens it. Pictures first:
--   the top line:  a cream strip with one picture and a few words (AdventViewRules.headline): when the calendar opens
--                  (before the start), "Door 15 is ready!" with a green OPEN button, or the next door's clock time
--                  in the player's own clock (never a countdown)
--   the doors:     24 cream tiles on the calendar's red board, six to a line (eight where four lines do not fit).
--                  Each shows its number and its prize's picture and amount before it opens, so nothing is a surprise
--                  box. Today's door has a thick green rim and taps; an opened door is tinted green with a tick (it
--                  pops once when the server's answer comes back, still with Reduced Motion); a missed door is grey
--                  and faded; door 24, the big star, is gold.
--
--   AdventCard.build(root)      makes the window once and returns its layer
--   AdventCard.set(state)       the State below
--   AdventCard.onOpen(fn)       fn(door) on a tap on today's door or OPEN
-- UI never fires remotes: AdventController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local AdventViewRules = require(Shared:WaitForChild("AdventViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local AdventCard = {}

AdventCard.WINDOW = AdventRules.WINDOW
AdventCard.TITLE = "Advent Calendar"

export type State = {
	doors: { AdventRules.Door },
	nextText: string?, -- "7:00 PM": when the next door opens, in the player's clock; nil when none is left or one waits
	startText: string?, -- "Dec 12, 10:00 AM": when the calendar opens, while the event has not started (issue 2337)
}

local SCREEN_MARGIN = 64
local MIN_TAP = 48 -- real px
local FLOOR_TAP = 44 -- real px: the smallest door, only where 48 px doors would not all fit (issue 2484)
local MIN_TEXT = 19 -- design px: 14 real px at the smallest screen scale
local BOARD = Color3.fromHex("B3262E") -- the calendar's red board behind the doors
local TILE = Color3.fromHex("FFF6E0") -- a door still shut: cream
local OPENED = TILE:Lerp(Color3.fromHex("3DBF3F"), 0.22) -- an opened door: cream tinted green (Cat Cafe's)
local MISSED = Color3.fromHex("CFCBD6") -- a missed door: grey
local GOLD = Color3.fromHex("FFD666") -- door 24, the big star
local READY_RIM = Color3.fromHex("2FB344") -- today's door: Cat Cafe's green rim
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F") -- OPEN, as the Buy buttons
local POP_FROM = 1.25 -- an opened door's pop, from this scale back to 1
local POP_SECONDS = 0.35

local SIZES = {
	full = {
		width = 720,
		wide = 720, -- the widest the card grows to fit twelve doors across (issue 2484)
		band = 72,
		title = 34,
		badge = 96,
		pad = 14,
		gap = 10,
		top = 52,
		words = 26,
		open = 150,
	},
	short = {
		width = 640,
		wide = 840,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		gap = 6,
		top = 44,
		words = 22,
		open = 120,
	},
}
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local state: State = { doors = {}, nextText = nil, startText = nil }
local popping: { number } = {} -- doors whose tick pops on the next draw
local openListeners: { (door: number) -> () } = {}

local function box(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function icon(name: string, size: number, parent: Instance, faded: boolean?): Frame
	local f = box(`Pic_{name}`, parent)
	f.Size = UDim2.fromOffset(size, size)
	Icons.draw(name, f, faded)
	return f
end

-- Ink words on the cream (Cat Cafe's dark text on its cards).
local function words(name: string, text: string, size: number, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.Text = text
	label.TextSize = size
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.Parent = parent
	return label
end

local function fire(door: number)
	if BuyGuard.take(`advent:{door}`) then
		for _, fn in openListeners do
			task.spawn(fn, door)
		end
	end
end

-- An opened door's pop: its tick grows and settles once. Still with Reduced Motion.
local function pop(tile: GuiObject)
	if Comfort.reducedMotion() then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Scale = POP_FROM
	scale.Parent = tile
	local tween = TweenService:Create(
		scale,
		TweenInfo.new(POP_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Scale = 1 }
	)
	tween.Completed:Connect(function()
		scale:Destroy()
	end)
	tween:Play()
end

-- One door, `side` design px square: its number top left, its prize's picture in the middle and the amount under it.
local function door(d: AdventRules.Door, side: number, parent: Instance)
	local fill = if d.state == "open"
		then OPENED
		elseif d.state == "missed" then MISSED
		elseif d.big then GOLD
		else TILE
	local tile: GuiObject
	if d.state == "today" then
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = true
		b.Activated:Connect(function()
			fire(d.door)
		end)
		tile = b
	else
		tile = Instance.new("Frame")
	end
	tile.Name = `Door_{d.door}`
	tile.LayoutOrder = d.door
	tile.BorderSizePixel = 0
	tile.BackgroundColor3 = fill
	tile.Size = UDim2.fromOffset(side, side)
	tile:SetAttribute("Says", d.say)
	tile:SetAttribute("State", d.state)
	tile.Parent = parent
	Kit.corner(tile, UDim.new(0, 12))
	local rim = Kit.stroke(tile, if d.state == "today" then 6 elseif d.big then 4 else 3)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = if d.state == "today"
		then READY_RIM -- today's door: a thick steady green rim, no motion
		elseif d.big then Kit.GOLD_INK
		else Kit.line()
	local faded = d.state == "missed" -- grey and faded: gone for good (no lock, which could read as "pay to open")
	local number =
		words("Number", tostring(d.door), math.max(math.floor(side * 0.26), MIN_TEXT), tile)
	number.Position = UDim2.fromOffset(6, 1)
	number.TextTransparency = if faded then 0.45 else 0
	local pic = icon(d.icon, math.floor(side * 0.4), tile, faded)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	if d.amount ~= "" then
		local amount = words("Amount", d.amount, math.max(math.floor(side * 0.2), MIN_TEXT), tile)
		amount.AnchorPoint = Vector2.new(0.5, 1)
		amount.Position = UDim2.new(0.5, 0, 1, -2)
		amount.TextTransparency = if faded then 0.45 else 0
	end
	if d.state == "open" then
		local tick = icon("Check", math.floor(side * 0.3), tile)
		tick.AnchorPoint = Vector2.new(1, 0)
		tick.Position = UDim2.new(1, 3, 0, -3)
		if table.find(popping, d.door) then
			pop(tick)
		end
	end
end

-- The top line: a cream strip with the line's picture and words, and OPEN while today's door waits. `tall` is its
-- height: taller while OPEN shows, so OPEN is a full tap on a phone.
local function strip(s: Sizes, today: number?, tall: number, parent: Instance)
	local line = AdventViewRules.headline(state.startText, today, state.nextText)
	local bar = Instance.new("Frame")
	bar.Name = "Top"
	bar.LayoutOrder = 1
	bar.BackgroundColor3 = TILE
	bar.BorderSizePixel = 0
	bar.Size = UDim2.new(1, 0, 0, tall)
	bar:SetAttribute("Says", line.text)
	bar:SetAttribute("Kind", line.kind)
	bar.Parent = parent
	Kit.corner(bar, UDim.new(0, 14))
	local edge = Kit.stroke(bar, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.line()
	local left = box("Line", bar)
	left.Position = UDim2.fromOffset(10, 0)
	left.Size = UDim2.new(1, -(s.open + 24), 1, 0)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = left
	icon(line.icon, s.top - 12, left).LayoutOrder = 1
	local text = words("Words", line.text, s.words, left)
	text.LayoutOrder = 2
	text.TextColor3 = if line.kind == "ready" then READY_RIM:Lerp(Kit.INK, 0.35) else Kit.INK
	if today then
		local open = Window.button("Open", "OPEN", bar, GREEN_TOP, GREEN_BOTTOM)
		open.AnchorPoint = Vector2.new(1, 0.5)
		open.Position = UDim2.new(1, -4, 0.5, 0)
		open.Size = UDim2.fromOffset(s.open, tall - 8)
		open.TextSize = s.words
		open:SetAttribute("Says", `Open door {today}`)
		local waiting: number = today
		open.Activated:Connect(function()
			fire(waiting)
		end)
	end
end

function AdventCard.refresh()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local camera = Workspace.CurrentCamera
	local screenX = (if camera then camera.ViewportSize.X else 1280) / scale
	local screenY = (if camera then camera.ViewportSize.Y else 720) / scale
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local pad = holder:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad then
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, s.pad), UDim.new(0, s.pad)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	end
	-- (adventOldest, issue 3289) with two doors waiting, the older one first
	local today: number? =
		AdventViewRules.ready(state.doors, LiveFlags.isOn(AdventViewRules.OLDEST_FLAG))
	local tall = if today then math.max(s.top, math.ceil(MIN_TAP / scale) + 8) else s.top
	-- the title band, the top line, the window's edges and the coin pill above the window's X
	local room = screenY - s.band - tall - s.pad * 4 - 160
	-- six across in four lines, eight in three or twelve in two: the first where every door shows whole (issue 2484)
	local lay = AdventViewRules.layout(
		AdventRules.DOORS,
		math.min(s.wide, screenX - SCREEN_MARGIN) - s.pad * 2,
		room,
		s.gap,
		math.ceil(MIN_TAP / scale),
		math.ceil(FLOOR_TAP / scale),
		short
	)
	local side = lay.side
	-- the card is its usual width, wider only when twelve doors across need it (a phone held sideways)
	local width = math.min(math.max(s.width, lay.width + s.pad * 2), screenX - SCREEN_MARGIN)
	Window.fit(w, width, s.band, s.title, s.badge)
	strip(s, today, tall, holder)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Doors"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 0
	scroll.BackgroundColor3 = BOARD
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.new(1, 0, 0, math.min(lay.height, math.max(room, side + 12)))
	scroll:SetAttribute("Columns", lay.columns)
	scroll.Parent = holder
	Kit.corner(scroll, UDim.new(0, 16))
	local grid = box("Grid", scroll)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.Size = UDim2.fromScale(1, 0)
	local gridPad = Instance.new("UIPadding")
	gridPad.PaddingTop, gridPad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	gridPad.Parent = grid
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(side, side)
	layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for _, d in state.doors do
		door(d, side, grid)
	end
	table.clear(popping)
end

function AdventCard.set(new: State)
	local w = window
	if w and w.layer.Visible then
		for _, n in AdventViewRules.newlyOpened(state.doors, new.doors) do
			table.insert(popping, n)
		end
	end
	state = new
	AdventCard.refresh()
end

function AdventCard.onOpen(fn: (door: number) -> ())
	table.insert(openListeners, fn)
end

function AdventCard.build(root: Instance): Frame
	local w = Window.new(AdventRules.WINDOW, AdventCard.TITLE, "Calendar", root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(AdventCard.refresh)
	local holder = box("Advent", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = holder
	content = holder
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(AdventCard.refresh)
	end
	return w.layer
end

return AdventCard
