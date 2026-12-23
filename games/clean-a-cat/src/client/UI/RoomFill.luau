--!strict
-- RoomFill (issue 3646, switch roomFill): a window shows no big empty band under its rows. Derek 2026-12-19: "menus
-- like the daily reward menu show a bunch of empty space and it looks weird"; the UI gate's emptyspace check (issue
-- 3594) found the same in 15 windows. Two pieces, each used by the window that needs it:
--   RoomFill.spread(list)   a list of rows (a UIListLayout, top to bottom) in a box taller than the rows: the room
--                           left is shared evenly above, between and below the rows, and shared again whenever the
--                           box or the rows change (a tab grown to its group's frame, a list grown by windowBig to
--                           its tallest tab, a redraw). One row, an empty note, sits in the middle.
--   RoomFill.note(...)      an empty list's note: a big picture over its words, so it reads from the picture alone
--                           and fills the room it is given (RoomFillRules.notePicture).
-- With the switch off both leave the list as its window drew it. Rules in shared/RoomFillRules.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GamepadNav = require(script.Parent:WaitForChild("GamepadNav"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RoomFillRules = require(Shared:WaitForChild("RoomFillRules"))
local Window = require(script.Parent:WaitForChild("Window"))

local RoomFill = {}

RoomFill.FLAG = RoomFillRules.FLAG
local PAD_NAME = "RoomFillPad" -- the UIPadding added to a list that has none
RoomFill.STEP = 2 -- design px: a smaller change of the share is not drawn
local NOTE_LEAST = 48 -- design px: an empty note's picture, at least
local NOTE_MOST = 460 -- and at most: 380 stopped short in a tablet's tall room, a blank band over and under it (issue 3989)

-- what was added to a list last time: the layout and padding it went into, their own values, and the share added
type Spread = {
	layout: UIGridStyleLayout,
	gapBase: number,
	padBase: number,
	gap: number,
}
local spreads: { [GuiObject]: Spread } = setmetatable({}, { __mode = "k" }) :: any
local inners: { [GuiObject]: GuiObject } = setmetatable({}, { __mode = "k" }) :: any
local watched: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local waiting: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local tops: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- lists kept at the top

function RoomFill.on(): boolean
	return LiveFlags.isOn(RoomFill.FLAG)
end

-- screen px per design px at `gui`: every UIScale above it (the window's own, the open's pop)
-- (issue 3646) The spare design px `w`'s tab group frame leaves under its card (Window.fillSpare), steadied: it moves
-- only by GROW_STEP or more (or to 0), so a fill that moves the frame by a px or its rounding never rocks the window
-- (a Pets list 293 then 294 px tall while it popped in). 0 with the switch off.
local GROW_STEP = 4
local CUSHION = 2
local spareKept: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function RoomFill.spare(w: Window.Window): number
	if not RoomFill.on() then
		return 0
	end
	local now = math.floor(Window.fillSpare(w))
	-- under GROW_STEP is no fill at all: a 1 px spare that the pop's placement dropped to 0 for one frame left the Pets
	-- list a px shorter for good (Window keeps a spare of 0 until it grows by its own step), WindowSteadyPopPets a06dev
	if now < GROW_STEP then
		now = 0
	end
	-- and the fill stops CUSHION px short of the frame: a card filled flush to the room's bottom stood half a px past
	-- it while the pop moved it (at 4.5), and windowRoom trimmed the Pets list by a px for good
	now = math.max(0, now - CUSHION)
	local was = spareKept[w.card]
	-- a change of under GROW_STEP either way keeps the drawn fill: a fill one px off the frame (the card's rounding at
	-- a UIScale) read back as one px less room each frame and stepped the list down a px at a time
	if was ~= nil and now > 0 and math.abs(now - was) < GROW_STEP then
		return was
	end
	spareKept[w.card] = now
	return now
end

-- (issue 3646) Window.onFill(w, fn), keeping a controller's selection: a redraw for the frame's new room destroys the
-- selected button, and the window's first button takes the selection back (a refill as Pets opened left nothing
-- selected on a small phone)
local function keepPick(w: Window.Window)
	if not w.layer.Visible then
		return
	end
	local now = GuiService.SelectedObject
	if now ~= nil and now:IsDescendantOf(w.layer) then
		return
	end
	local first = GamepadNav.firstButton(w.card)
	if first then
		pcall(function()
			GuiService.SelectedObject = first
		end)
	end
end

function RoomFill.onFill(w: Window.Window, fn: () -> ()): RBXScriptConnection
	return Window.onFill(w, function()
		local selected = GuiService.SelectedObject
		local had: GuiObject? = if selected ~= nil and selected:IsDescendantOf(w.layer)
			then selected
			else nil
		fn()
		if had == nil then
			return
		end
		keepPick(w)
		task.defer(keepPick, w) -- a window that draws on the next frame (CatPass) is checked again then
	end)
end

local function screenPer(gui: Instance): number
	local per = 1
	local at: Instance? = gui
	while at do
		local s = at:FindFirstChildOfClass("UIScale")
		if s then
			per *= s.Scale
		end
		at = at.Parent
	end
	return if per > 0 then per else 1
end

local function itemsOf(rows: GuiObject): number
	local n = 0
	for _, child in rows:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			n += 1
		end
	end
	return n
end

local function paddingOf(rows: GuiObject): UIPadding
	local pad = rows:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad == nil then
		local made = Instance.new("UIPadding")
		made.Name = PAD_NAME
		made.Parent = rows
		return made
	end
	return pad
end

-- the layout's gap between rows, design px, and a way to set it
local function gapOf(layout: UIGridStyleLayout): number
	if layout:IsA("UIGridLayout") then
		return (layout :: UIGridLayout).CellPadding.Y.Offset
	end
	return (layout :: UIListLayout).Padding.Offset
end

local function setGap(layout: UIGridStyleLayout, gap: number)
	if layout:IsA("UIGridLayout") then
		local grid = layout :: UIGridLayout
		grid.CellPadding = UDim2.new(grid.CellPadding.X, UDim.new(0, gap))
	else
		(layout :: UIListLayout).Padding = UDim.new(0, gap)
	end
end

-- rows laid out top to bottom: a vertical list's items, or a grid's lines of cells
local function rowsOf(rows: GuiObject, layout: UIGridStyleLayout): number
	local n = itemsOf(rows)
	if layout:IsA("UIGridLayout") then
		local across = math.max(1, (layout :: UIGridLayout).AbsoluteCellCount.X)
		return math.ceil(n / across)
	end
	return n
end

-- (grids) a grid inside the list with few cells is drawn larger (a UIScale on it, its width cut to match, so it
-- takes no more room across), as far as its rows still fit the list's box: RoomFillRules.gridZoom
local ZOOM_NAME = "RoomFillZoom"
RoomFill.MOST_ATTR = "RoomFillMost" -- set on a grid that may grow past RoomFillRules.MOST_ZOOM: its own most
local SIZE_ATTR = "RoomFillSize" -- the grid's own Size, kept while it is drawn larger

local function zoomGrid(list: GuiObject, inner: GuiObject, layout: UIGridLayout, on: boolean)
	local zoom = inner:FindFirstChild(ZOOM_NAME) :: UIScale?
	local kept = inner:GetAttribute(SIZE_ATTR)
	local most: unknown = inner:GetAttribute(RoomFill.MOST_ATTR)
	local size = if zoom and typeof(kept) == "UDim2" then kept else inner.Size
	local k = 1
	if on and list.Visible and list.AbsoluteSize.Y > 0 then
		local per = screenPer(list)
		local boxW = list.AbsoluteSize.X / per
		local boxH = list.AbsoluteSize.Y / per
		local listPad = list:FindFirstChildOfClass("UIPadding")
		if listPad then
			boxW -= listPad.PaddingLeft.Offset + listPad.PaddingRight.Offset
			boxH -= listPad.PaddingTop.Offset + listPad.PaddingBottom.Offset
		end
		local width = boxW * size.X.Scale + size.X.Offset
		local pad = inner:FindFirstChildOfClass("UIPadding")
		local was = spreads[list]
		local padTop = if pad then pad.PaddingTop.Offset - (if was then was.gap else 0) else 0
		local pads = padTop + (if pad then pad.PaddingBottom.Offset else 0)
		local gapY = layout.CellPadding.Y.Offset - (if was then was.gap else 0)
		k = RoomFillRules.gridZoom(
			itemsOf(inner),
			width,
			boxH,
			layout.CellSize.X.Offset,
			layout.CellSize.Y.Offset,
			math.max(layout.CellPadding.X.Offset, gapY),
			pads,
			if type(most) == "number" then most else nil
		)
		local now = if zoom then zoom.Scale else 1
		if math.abs(k - now) < 0.01 then
			k = now
		end
	end
	if k > 1 then
		if zoom == nil then
			inner:SetAttribute(SIZE_ATTR, size)
			local made = Instance.new("UIScale")
			made.Name = ZOOM_NAME
			made.Parent = inner
			zoom = made
		end
		local z = zoom :: UIScale
		if z.Scale ~= k then
			z.Scale = k
		end
		local want = UDim2.new(size.X.Scale / k, size.X.Offset / k, size.Y.Scale, size.Y.Offset)
		if inner.Size ~= want then
			inner.Size = want
		end
	elseif zoom then
		zoom:Destroy()
		inner.Size = size
		inner:SetAttribute(SIZE_ATTR, nil)
	end
end

local function apply(list: GuiObject)
	local rowsFrame = inners[list] or list
	local grid: UIGridLayout? = if rowsFrame ~= list
		then rowsFrame:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout?
		else nil
	if grid then
		zoomGrid(list, rowsFrame, grid, RoomFill.on())
	end
	local layout = rowsFrame:FindFirstChildWhichIsA("UIGridStyleLayout") :: UIGridStyleLayout?
	if layout == nil then
		return
	end
	if
		layout:IsA("UIListLayout")
		and (layout :: UIListLayout).FillDirection ~= Enum.FillDirection.Vertical
	then
		return
	end
	if not (layout:IsA("UIListLayout") or layout:IsA("UIGridLayout")) then
		return
	end
	local pad = paddingOf(rowsFrame)
	local was = spreads[list]
	-- what the window drew: a redraw that set the padding again (or a new layout) takes back what was added
	local gapNow = 0
	local gapBase = gapOf(layout)
	local padBase = pad.PaddingTop.Offset
	if was and (was.layout :: Instance) == (layout :: Instance) then
		if math.abs(gapOf(layout) - (was.gapBase + was.gap)) < 0.01 then
			gapBase = was.gapBase
			gapNow = was.gap
		end
		if math.abs(pad.PaddingTop.Offset - (was.padBase + was.gap)) < 0.01 then
			padBase = was.padBase
		end
	end
	local gap = 0
	-- screen px per design px of the list's box, and of the rows (a grid drawn larger has its own UIScale)
	local per = screenPer(list)
	local perRows = screenPer(rowsFrame)
	local rows = rowsOf(rowsFrame, layout)
	if
		RoomFill.on()
		and not tops[list]
		and list.Visible
		and list.AbsoluteSize.Y > 0
		and rows > 0
	then
		local box = list.AbsoluteSize.Y / per
		local listPad = if rowsFrame ~= list then list:FindFirstChildOfClass("UIPadding") else nil
		if listPad then
			box -= listPad.PaddingTop.Offset + listPad.PaddingBottom.Offset
		end
		box = box * per / perRows -- in the rows' own design px
		local content = layout.AbsoluteContentSize.Y / perRows - gapNow * math.max(rows - 1, 0)
		local slack = box - content - padBase - pad.PaddingBottom.Offset
		local rowH = (content - gapBase * math.max(rows - 1, 0)) / rows
		gap = RoomFillRules.gap(slack, rows, rowH)
		if gapNow > 0 and gap > 0 and math.abs(gap - gapNow) < RoomFill.STEP then
			gap = gapNow -- a share within a px or two of the one drawn stays: rounding never rocks the rows
		end
	end
	if gap > 0 then
		setGap(layout, gapBase + gap)
		pad.PaddingTop = UDim.new(0, padBase + gap)
		spreads[list] = { layout = layout, gapBase = gapBase, padBase = padBase, gap = gap }
	elseif was then
		setGap(layout, gapBase)
		pad.PaddingTop = UDim.new(0, padBase)
		spreads[list] = nil
	end
end

local function soon(list: GuiObject)
	if waiting[list] then
		return
	end
	waiting[list] = true
	task.defer(function()
		waiting[list] = nil
		if list.Parent then
			apply(list)
		end
	end)
end

local function watchLayouts(list: GuiObject, frame: GuiObject, hooked: { [Instance]: boolean })
	local function hook(layout: Instance)
		if layout:IsA("UIGridStyleLayout") and not hooked[layout] then
			hooked[layout] = true
			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
				soon(list)
			end)
		end
	end
	for _, child in frame:GetChildren() do
		hook(child)
	end
	frame.ChildAdded:Connect(function(child: Instance)
		hook(child)
		soon(list)
	end)
	frame.ChildRemoved:Connect(function()
		soon(list)
	end)
end

-- Spreads the rows of `list` (a Frame or ScrollingFrame with a set height) over the room its box leaves under them,
-- now and whenever the box, its rows or its layout change. The rows are laid out top to bottom by a UIListLayout or
-- a UIGridLayout in `list` itself, or in `inner` (a frame at the list's top that grows with its rows: a grid inside
-- a scrolling list). Call it after each redraw: a list already watched is spread again.
-- With `top` (buildTop, issue 3764) the rows keep the window's own gaps from the top and the room left stays under
-- them; a share added before is taken back.
function RoomFill.spread(list: GuiObject, inner: GuiObject?, top: boolean?)
	if top == true then
		tops[list] = true
	else
		tops[list] = nil
	end
	if not watched[list] then
		watched[list] = true
		list:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			soon(list)
		end)
		watchLayouts(list, list, {})
	end
	if inner and inners[list] ~= inner then
		inners[list] = inner
		watchLayouts(list, inner, {})
	elseif inner == nil then
		inners[list] = nil
	end
	apply(list)
end

export type Note = {
	frame: Frame,
	picture: Frame,
	words: TextLabel,
}

-- An empty list's note in `parent`: picture `icon` (an Icons name) over `text`, in the middle of the box it sits in
-- (it takes its parent's whole box; `width` by `height` design px is the room it expects, for its first frame), the
-- picture as large as RoomFillRules.notePicture allows and sized again whenever the box changes. With the switch off:
-- the words alone, one line high, as before.
function RoomFill.note(
	parent: Instance,
	icon: string,
	text: string,
	width: number,
	height: number,
	textSize: number
): Note
	local box = Instance.new("Frame")
	box.Name = "EmptyNote"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	local lineH = textSize + 10
	local on = RoomFill.on()
	box.Size = if on then UDim2.fromScale(1, 1) else UDim2.new(1, 0, 0, lineH)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.Parent = box
	local picture = Instance.new("Frame")
	picture.Name = "Pic"
	picture.BackgroundTransparency = 1
	picture.BorderSizePixel = 0
	picture.LayoutOrder = 1
	picture.Visible = on
	picture.Parent = box
	local function size(w: number, h: number)
		local side = RoomFillRules.notePicture(w, h - lineH - 8, NOTE_LEAST, NOTE_MOST)
		local want = UDim2.fromOffset(side, side)
		if picture.Size ~= want then
			picture.Size = want
		end
	end
	if on then
		size(width, height)
		Icons.draw(icon, picture)
		box:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local per = screenPer(box)
			if box.AbsoluteSize.Y > 0 then
				size(box.AbsoluteSize.X / per, box.AbsoluteSize.Y / per)
			end
		end)
	end
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.LayoutOrder = 2
	words.Size = UDim2.new(1, -16, 0, lineH)
	words.Font = Kit.FONT
	words.TextSize = textSize
	words.TextColor3 = Kit.INK
	words.TextWrapped = true
	words.Text = text
	words.Parent = box
	box.Parent = parent
	return { frame = box, picture = picture, words = words }
end

return RoomFill
