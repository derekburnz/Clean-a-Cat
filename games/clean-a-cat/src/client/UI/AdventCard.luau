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
--                  (adventHidden, issue 3579) a door not opened yet shows a wrapped gift and "?" instead, and its
--                  prize is uncovered when it opens. (adventSnappy, issue 3578) a tapped door opens on the card at
--                  once (AdventController keeps it pending until the server lists it), and an unchanged state is not
--                  drawn again, so the 20 s tick never destroys a door under a finger.
--                  (adventCalm, issue 4008) only the door to tap now is gold, door 24 too; every door still to come
--                  is plain cream with its picture dimmed and a small clock.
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
local GOLD = Color3.fromHex("FFD666") -- door 24, the big star; with adventCalm the door to tap now
local LATER = TILE -- (adventCalm) a door whose day has not come: plain cream
local READY_RIM = Color3.fromHex("2FB344") -- today's door: Cat Cafe's green rim
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F") -- OPEN, as the Buy buttons
local POP_FROM = 1.25 -- an opened door's pop, from this scale back to 1
local POP_SECONDS = 0.35
-- (adventLook, issue 3506) what the room for the doors leaves for the screen's top bar, the window's edges and the
-- coin pill, in design px: the old 160 left a phone's window a third empty under the doors (less than 140 puts
-- the X over the coin pill on a phone without the dev switches)
local RESERVE, LOOK_RESERVE = 160, 140
local PIC, LOOK_PIC = 0.4, 0.6 -- the prize picture's side, as a share of the door's
-- (adventLook) on a short screen the top line is a column beside the doors: this share of the room across, inside
-- these design px (a small phone gives the doors the more)
local COLUMN_SHARE, COLUMN_MIN, COLUMN_MAX = 0.18, 150, 200
local COLUMN_GAP = 10 -- the holder's gap between its pieces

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
local stack: UIListLayout? = nil -- the holder's layout: down the card, or across it with the column (adventLook)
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

-- (adventLook) `count` (2 or 3) of picture `name` heaped in a `size` design px square, the back ones first: a pile of
-- coins that grows with the prize, drawn from the one coin picture.
local PILES: { [number]: { Vector2 } } = {
	[2] = { Vector2.new(0.36, 0.4), Vector2.new(0.64, 0.6) },
	[3] = { Vector2.new(0.5, 0.32), Vector2.new(0.3, 0.66), Vector2.new(0.7, 0.66) },
}
local function pile(
	name: string,
	count: number,
	size: number,
	parent: Instance,
	faded: boolean?
): Frame
	local f = box(`Pic_{name}`, parent)
	f.Size = UDim2.fromOffset(size, size)
	for i, at in PILES[count] or PILES[3] do
		local one = box(`Coin{i}`, f)
		one.AnchorPoint = Vector2.new(0.5, 0.5)
		one.Position = UDim2.fromScale(at.X, at.Y)
		one.Size = UDim2.fromScale(0.66, 0.66)
		one.ZIndex = i
		Icons.draw(name, one, faded)
	end
	return f
end

-- (adventHidden, issue 3579) The cover over a door just opened: the shut door's fill and its wrapped gift, which
-- grows a little and fades to show the prize under it. Nothing with Reduced Motion: the prize just shows.
local UNCOVER_SECONDS = 0.45
local function uncover(tile: GuiObject, side: number, fill: Color3)
	if Comfort.reducedMotion() then
		return
	end
	local cover = Instance.new("CanvasGroup")
	cover.Name = "Cover"
	cover.AnchorPoint = Vector2.new(0.5, 0.5)
	cover.Position = UDim2.fromScale(0.5, 0.5)
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = fill
	cover.BorderSizePixel = 0
	cover.ZIndex = 5
	cover.Parent = tile
	Kit.corner(cover, UDim.new(0, 12))
	local gift = icon(AdventViewRules.HIDDEN_ICON, math.floor(side * PIC), cover)
	gift.AnchorPoint = Vector2.new(0.5, 0.5)
	gift.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Parent = cover
	local info = TweenInfo.new(UNCOVER_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local fade = TweenService:Create(cover, info, { GroupTransparency = 1 })
	TweenService:Create(scale, info, { Scale = 1.3 }):Play()
	fade.Completed:Connect(function()
		cover:Destroy()
	end)
	fade:Play()
end

-- One door, `side` design px square: its number top left, its prize's picture in the middle and the amount under it.
local function door(d: AdventRules.Door, side: number, parent: Instance)
	local look = if LiveFlags.isOn(AdventViewRules.LOOK_FLAG)
		then AdventViewRules.look(d.door, LiveFlags.isOn("snowCrate"))
		else nil
	local calm = LiveFlags.isOn(AdventViewRules.CALM_FLAG)
	local paint = AdventViewRules.paint(d, calm)
	local later = paint == "later" -- (adventCalm, issue 4008) its day has not come: plain, dimmed, with a clock
	local fill = if paint == "open"
		then OPENED
		elseif paint == "missed" then MISSED
		elseif paint == "star" or paint == "ready" then GOLD
		elseif later then LATER
		elseif look then Color3.fromHex(look.colour)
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
	local goldRim = d.big and not calm
	local rim = Kit.stroke(tile, if d.state == "today" then 6 elseif goldRim then 4 else 3)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = if d.state == "today"
		then READY_RIM -- today's door: a thick steady green rim, no motion
		elseif goldRim then Kit.GOLD_INK
		else Kit.line()
	local faded = d.state == "missed" -- grey and faded: gone for good (no lock, which could read as "pay to open")
	-- (adventHidden, issue 3579) a door not opened yet keeps its prize a surprise: a wrapped gift and "?"
	local hidden = AdventViewRules.hides(d, LiveFlags.isOn(AdventViewRules.HIDDEN_FLAG))
	if hidden then
		look = if look
			then {
				icon = AdventViewRules.HIDDEN_ICON,
				count = 1,
				extra = nil,
				colour = look.colour,
			}
			else nil
	end
	local number =
		words("Number", tostring(d.door), math.max(math.floor(side * 0.26), MIN_TEXT), tile)
	number.Position = UDim2.fromOffset(6, 1)
	number.TextTransparency = if faded then 0.45 else 0
	local picSide = math.floor(side * (if look then LOOK_PIC else PIC))
	local pic = if look and look.count > 1
		then pile(look.icon, look.count, picSide, tile, faded or later)
		else icon(
			if look then look.icon elseif hidden then AdventViewRules.HIDDEN_ICON else d.icon,
			picSide,
			tile,
			faded or later
		)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	-- (adventLook) the picture a little above the middle, clear of the amount under it
	pic.Position = if look
		then UDim2.new(0.5, 0, 0.5, -math.floor(side * 0.06))
		else UDim2.fromScale(0.5, 0.5)
	if look and look.extra then
		-- the door's second prize: a smaller picture over the first one's lower right
		local extra = icon(look.extra, math.floor(picSide * 0.55), pic, faded or later)
		extra.AnchorPoint = Vector2.new(0.5, 0.5)
		extra.Position = UDim2.fromScale(0.95, 0.85)
	end
	local amountText = if hidden then AdventViewRules.HIDDEN_AMOUNT else d.amount
	if amountText ~= "" then
		-- (issue 3623) the amount keeps its size at a larger Roblox text size, so the prize picture stays whole
		local amount = words(
			"Amount",
			amountText,
			Kit.keepText(math.max(math.floor(side * 0.2), MIN_TEXT)),
			tile
		)
		amount.AnchorPoint = Vector2.new(0.5, 1)
		amount.Position = UDim2.new(0.5, 0, 1, -2)
		amount.TextTransparency = if faded then 0.45 else 0
	end
	if later then
		-- (adventCalm) "not yet": a small clock where an opened door has its tick
		local clock = icon(AdventViewRules.LATER_ICON, math.floor(side * 0.3), tile)
		clock.AnchorPoint = Vector2.new(1, 0)
		clock.Position = UDim2.new(1, -4, 0, 4)
	end
	if d.state == "open" then
		local tick = icon("Check", math.floor(side * 0.3), tile)
		tick.AnchorPoint = Vector2.new(1, 0)
		tick.Position = UDim2.new(1, 3, 0, -3)
		if table.find(popping, d.door) then
			pop(tick)
			if LiveFlags.isOn(AdventViewRules.HIDDEN_FLAG) then
				uncover(
					tile,
					side,
					if d.big or calm then GOLD elseif look then Color3.fromHex(look.colour) else TILE
				)
			end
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

-- (adventLook) The top line as a column beside the doors on a short screen, `height` design px tall: its picture large,
-- its words wrapped under it and OPEN at the foot, so the doors get the card's whole height.
local function column(
	s: Sizes,
	today: number?,
	tall: number,
	wide: number,
	height: number,
	parent: Instance
)
	local line = AdventViewRules.headline(state.startText, today, state.nextText)
	local bar = Instance.new("Frame")
	bar.Name = "Top"
	bar.LayoutOrder = 1
	bar.BackgroundColor3 = TILE
	bar.BorderSizePixel = 0
	bar.Size = UDim2.fromOffset(wide, height)
	bar:SetAttribute("Says", line.text)
	bar:SetAttribute("Kind", line.kind)
	bar.Parent = parent
	Kit.corner(bar, UDim.new(0, 14))
	local edge = Kit.stroke(bar, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.line()
	local inner = box("Line", bar)
	inner.Position = UDim2.fromOffset(8, 8)
	inner.Size = UDim2.new(1, -16, 1, -(16 + if today then tall else 0))
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = inner
	local picSide = math.clamp(height - (if today then tall else 0) - 110, s.top, 96)
	icon(line.icon, picSide, inner).LayoutOrder = 1
	local text = words("Words", line.text, s.words, inner)
	text.LayoutOrder = 2
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.Size = UDim2.fromScale(1, 0)
	text.TextWrapped = true
	text.TextColor3 = if line.kind == "ready" then READY_RIM:Lerp(Kit.INK, 0.35) else Kit.INK
	if today then
		local open = Window.button("Open", "OPEN", bar, GREEN_TOP, GREEN_BOTTOM)
		open.AnchorPoint = Vector2.new(0.5, 1)
		open.Position = UDim2.new(0.5, 0, 1, -6)
		open.Size = UDim2.new(1, -12, 0, tall - 8)
		open.TextSize = s.words
		open:SetAttribute("Says", `Open door {today}`)
		local waiting: number = today
		open.Activated:Connect(function()
			fire(waiting)
		end)
	end
end

local function clearHolder(holder: Frame)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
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
	-- (tabFill) Window reads no room to fill while the doors are gone: an empty card read as holding nothing took
	-- the whole frame as its room, and grew again on each redraw (Window.filled below ends the pause)
	Window.fillPause(w)
	clearHolder(holder)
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
	local lookOn = LiveFlags.isOn(AdventViewRules.LOOK_FLAG)
	local layerX = w.layer.AbsoluteSize.X
	if lookOn and layerX > 0 then
		-- (adventLook) the room across is the window's layer, which leaves out a notch phone's notch strips
		screenX = math.min(screenX, layerX / scale)
	end
	local beside = lookOn and short -- (adventLook) the top line as a column beside the doors
	local room = screenY - s.band - tall - s.pad * 4 - (if lookOn then LOOK_RESERVE else RESERVE)
	local across = math.min(s.wide, screenX - SCREEN_MARGIN) - s.pad * 2
	local columnWide =
		math.clamp(math.floor((screenX - SCREEN_MARGIN) * COLUMN_SHARE), COLUMN_MIN, COLUMN_MAX)
	if beside then
		room += tall + COLUMN_GAP
		across = screenX - SCREEN_MARGIN - s.pad * 2 - columnWide - COLUMN_GAP
	end
	-- six across in four lines, eight in three or twelve in two: the first where every door shows whole (issue 2484)
	local lay = AdventViewRules.layout(
		AdventRules.DOORS,
		across,
		room,
		s.gap,
		math.ceil(MIN_TAP / scale),
		math.ceil(FLOOR_TAP / scale),
		short
	)
	-- (tabFill, issue 3595) the room the Rewards window's frame leaves under the board: the board grows by all of
	-- it, with the doors in its middle, so no blank band shows under it
	-- (a board that scrolls is grown by windowBig instead); the doors are laid out again for the taller board and the
	-- card's whole width (its tab group's: wider than this window asks for on a PC), bigger where that lets them be
	local fill = if lay.scrolls then 0 else Window.fillSpare(w)
	local natural = math.min(lay.height, math.max(room, lay.side + 12))
	if fill > 0 and not beside then
		local again = AdventViewRules.biggest(
			AdventRules.DOORS,
			math.max(across, w.card.Size.X.Offset - s.pad * 2),
			natural + fill,
			s.gap,
			math.ceil(MIN_TAP / scale),
			short
		)
		if again and again.side > lay.side then
			lay = again
		end
	end
	local side = lay.side
	-- the card is its usual width, wider only when twelve doors across need it (a phone held sideways)
	local width = math.min(
		math.max(s.width, lay.width + s.pad * 2 + if beside then columnWide + COLUMN_GAP else 0),
		screenX - SCREEN_MARGIN
	)
	Window.fit(w, width, s.band, s.title, s.badge)
	local boardHeight = if fill > 0 then natural + fill else natural
	Window.filled(w, fill)
	local flow = stack
	if flow then
		flow.FillDirection = if beside
			then Enum.FillDirection.Horizontal
			else Enum.FillDirection.Vertical
	end
	if beside then
		column(s, today, tall, columnWide, boardHeight, holder)
	else
		strip(s, today, tall, holder)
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
	scroll.Size = if beside
		then UDim2.fromOffset(lay.width, boardHeight)
		else UDim2.new(1, 0, 0, boardHeight)
	scroll:SetAttribute("Columns", lay.columns)
	scroll.Parent = holder
	Kit.corner(scroll, UDim.new(0, 16))
	local grid = box("Grid", scroll)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.Size = UDim2.fromScale(1, 0)
	if fill > 0 and lay.height < boardHeight then
		-- (tabFill) the doors in the middle of the grown board
		grid.Position = UDim2.fromOffset(0, math.floor((boardHeight - lay.height) / 2))
	end
	local gridPad = Instance.new("UIPadding")
	gridPad.PaddingTop, gridPad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	gridPad.Parent = grid
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(side, side)
	layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	if lookOn then
		layout.FillDirectionMaxCells = lay.columns -- (adventLook) the lines the layout chose, never more across
	end
	layout.Parent = grid
	for _, d in state.doors do
		door(d, side, grid)
	end
	table.clear(popping)
end

function AdventCard.set(new: State)
	local w = window
	if
		LiveFlags.isOn(AdventViewRules.SNAPPY_FLAG)
		and AdventViewRules.same(
			state.doors,
			new.doors,
			{ state.nextText, state.startText },
			{ new.nextText, new.startText }
		)
	then
		-- (adventSnappy, issue 3578) nothing to draw: a redraw would destroy the door under a finger mid tap
		state = new
		return
	end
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
	-- (issue 3647) drawn before UI/Window places it on open; a close needs no redraw
	Window.beforeOpen(w, AdventCard.refresh)
	Window.onFill(w, AdventCard.refresh)
	local holder = box("Advent", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, COLUMN_GAP)
	list.Parent = holder
	stack = list
	content = holder
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(AdventCard.refresh)
	end
	return w.layer
end

return AdventCard
