--!strict
-- AdventCard: the advent calendar's window (AdventRules.WINDOW, switch advent with christmasEvent, issue 2178). It
-- opens only from the calendar button in the Event Booth window; nothing opens it by itself. Pictures first:
--   the top line:  a calendar and the clock time the next door opens, in the player's own clock (never a countdown)
--   the doors:     24 doors in a grid of six (eight where four rows do not fit). A door still to come is red or green with its number; today's door is
--                  gold with a thick glowing rim and is the only one that taps; an opened door shows its reward's
--                  picture, the amount and a tick; a missed door is grey with its number faded. Door 24 shows the big star.
--
--   AdventCard.build(root)      makes the window once and returns its layer
--   AdventCard.set(state)       the State below
--   AdventCard.onOpen(fn)       fn(door) on a tap on today's door
-- UI never fires remotes: AdventController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local AdventCard = {}

AdventCard.WINDOW = AdventRules.WINDOW
AdventCard.TITLE = "Advent Calendar"

export type State = {
	doors: { AdventRules.Door },
	nextText: string?, -- "7:00 PM": when the next door opens, in the player's clock; nil when none is left or one waits
}

local SCREEN_MARGIN = 64
local MIN_TAP = 48 -- real px
local COLUMNS, SHORT_COLUMNS = 6, 8 -- eight across, three rows deep, where four rows do not fit
local RED, GREEN = Color3.fromHex("E8463A"), Color3.fromHex("2FA65A")
local GOLD = Color3.fromHex("FFC94D")
local GLOW = Color3.fromHex("FFF27A")
local CREAM = Color3.fromHex("FFF6E0")
local GREY = Color3.fromHex("9C98A3")
local BOARD = Color3.fromHex("B3262E") -- the calendar's red board behind the doors

local SIZES = {
	full = {
		width = 720,
		band = 72,
		title = 34,
		badge = 96,
		pad = 14,
		gap = 10,
		top = 44,
		number = 34,
		small = 22,
	},
	short = {
		width = 640,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		gap = 6,
		top = 36,
		number = 28,
		small = 19,
	},
}
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local state: State = { doors = {}, nextText = nil }
local openListeners: { (door: number) -> () } = {}

local function box(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function icon(name: string, size: number, parent: Instance): Frame
	local f = box(`Pic_{name}`, parent)
	f.Size = UDim2.fromOffset(size, size)
	Icons.draw(name, f)
	return f
end

local function words(text: string, size: number, parent: Instance): TextLabel
	local label = Kit.outlined("Words", parent)
	label.Text = text
	label.TextSize = size
	return label
end

-- One door, `side` design px square.
local function door(d: AdventRules.Door, s: Sizes, side: number, parent: Instance)
	local fill = if d.state == "open"
		then CREAM
		elseif d.state == "missed" then GREY
		elseif d.state == "today" or d.big then GOLD
		elseif d.door % 2 == 0 then GREEN
		else RED
	local tile: GuiObject
	if d.state == "today" then
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = true
		b.Activated:Connect(function()
			if BuyGuard.take(`advent:{d.door}`) then
				for _, fn in openListeners do
					task.spawn(fn, d.door)
				end
			end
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
	Kit.corner(tile, UDim.new(0, 14))
	local rim = Kit.stroke(tile, if d.state == "today" then 6 else 3)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if d.state == "today" then
		rim.Color = GLOW -- today's door: a thick steady glow, no motion
	end
	local pic = math.floor(side * 0.62)
	if d.state == "open" then
		local p = icon(d.icon, pic, tile)
		p.AnchorPoint = Vector2.new(0.5, 0)
		p.Position = UDim2.new(0.5, 0, 0, 4)
		if d.amount ~= "" then
			local amount = words(d.amount, s.small, tile)
			amount.AnchorPoint = Vector2.new(1, 1)
			amount.Position = UDim2.new(1, -4, 1, -2)
		end
		local tick = icon("Check", math.floor(side * 0.3), tile)
		tick.AnchorPoint = Vector2.new(1, 0)
		tick.Position = UDim2.new(1, 4, 0, -4)
		return
	end
	if d.big and d.state ~= "missed" then
		local star = icon("Star", pic, tile)
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(0.5, 0.42)
	end
	local number = words(tostring(d.door), s.number, tile)
	number.AnchorPoint = if d.big then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5)
	number.Position = if d.big then UDim2.new(0.5, 0, 1, -2) else UDim2.fromScale(0.5, 0.5)
	if d.state == "missed" then
		number.TextTransparency = 0.45 -- grey and faded: gone for good (no lock, which could read as "pay to open")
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
	local width = math.min(s.width, screenX - SCREEN_MARGIN)
	Window.fit(w, width, s.band, s.title, s.badge)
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
	-- the top line: the calendar and the next door's clock time
	local top = box("Top", holder)
	top.LayoutOrder = 1
	top.AutomaticSize = Enum.AutomaticSize.X
	top.Size = UDim2.fromOffset(0, s.top)
	local topList = Instance.new("UIListLayout")
	topList.FillDirection = Enum.FillDirection.Horizontal
	topList.VerticalAlignment = Enum.VerticalAlignment.Center
	topList.Padding = UDim.new(0, 8)
	topList.Parent = top
	icon("Calendar", s.top, top)
	local nextText = state.nextText
	if nextText then
		icon("Gift", s.top - 6, top)
		local at = words(nextText, s.small, top)
		at.Name = "NextAt"
		top:SetAttribute("Says", `The next door opens at {nextText}`)
	end
	-- the doors: six across, each at least a full tap; a short screen scrolls the last rows
	local inner = width - s.pad * 2
	-- the title band, the top line, the window's edges and the coin pill above the window's X
	local room = screenY - s.band - s.top - s.pad * 4 - 160
	-- six across when four rows fit, else eight across in three rows (a phone held sideways)
	local function fit(columns: number): (number, number)
		local side = math.max(
			math.floor((inner - 12 - s.gap * (columns - 1)) / columns),
			math.ceil(MIN_TAP / scale)
		)
		local rows = math.ceil(AdventRules.DOORS / columns)
		return side, rows * side + (rows - 1) * s.gap + 12
	end
	local side, gridHeight = fit(COLUMNS)
	if short or gridHeight > room then
		side, gridHeight = fit(SHORT_COLUMNS)
	end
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
	scroll.Size = UDim2.new(1, 0, 0, math.min(gridHeight, math.max(room, side + 12)))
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
		door(d, s, side, grid)
	end
end

function AdventCard.set(new: State)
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
