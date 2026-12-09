--!strict
-- CosmeticsWindow: the Looks window (CosmeticsViewRules.WINDOW, switch cosmeticsMenu, issue 2195; reference ref-19).
-- Opened only by its small round HUD button (HUD/SideButtons); nothing opens it by itself. Pictures first:
--   the top line:  the luck picture and the collection bonus now ("+2.4%"), what each look adds, and the next
--                  milestone as "<bow> 7" then "+1%" (CosmeticsViewRules.top; the count owned with collectionBonus off)
--   the tabs:      Pet outfits (a pet) and Spa looks (a wall), the open one gold
--   the grid:      every outfit or look as a picture tile. The one on has a gold edge and a tick (a tap takes it
--                  off); an owned one is white (a tap puts it on); a locked one is dark under a lock, with where it
--                  comes from as a picture (the CatPass paw, or the bell and its bell price). An item that adds to the
--                  collection bonus has a small luck chip.
--
--   CosmeticsWindow.build(root)   makes the window once and returns its layer
--   CosmeticsWindow.set(state)    the State below
--   CosmeticsWindow.onWear(fn)    fn(kind, item) on a tap that asks to wear (item PassWearRules.NONE takes it off)
--   CosmeticsWindow.showTab(kind) opens a tab (the UI gate's scene)
-- UI never fires remotes: CosmeticsController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LockLook = require(script.Parent:WaitForChild("LockLook"))
local Window = require(script.Parent:WaitForChild("Window"))

local CosmeticsWindow = {}

CosmeticsWindow.WINDOW = CosmeticsViewRules.WINDOW

export type State = {
	top: CosmeticsViewRules.Top,
	tiles: { [string]: { CosmeticsViewRules.Tile } }, -- by kind
}

local SCREEN_MARGIN = 64
local MIN_TAP = 48 -- real px
local SHORT_COLUMNS = 4
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE38A"), Color3.fromHex("FFC94D")
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("E6E1EA"), Color3.fromHex("C9C2D0")
local LOCKED_FILL = Color3.fromHex("3E3550")
local OWNED_FILL = Color3.fromHex("FFFFFF")
local ON_FILL = Color3.fromHex("FFF1C2")

local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 34,
		badge = 96,
		pad = 16,
		top = 56,
		text = 26,
		small = 20,
		icon = 36,
		tile = Vector2.new(150, 176),
		pic = 96,
		tab = 56,
		grid = 380,
		gap = 12,
	},
	short = {
		width = 700,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		top = 44,
		text = 22,
		small = 17,
		icon = 26,
		tile = Vector2.new(116, 132),
		pic = 64,
		tab = 48,
		grid = 150,
		gap = 8,
	},
}
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local state: State = {
	top = CosmeticsViewRules.top(false, nil, nil),
	tiles = {},
}
local tab = CosmeticsViewRules.TABS[1].kind
local wearListeners: { (kind: string, item: string) -> () } = {}

local function box(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function row(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local function icon(name: string, size: number, parent: Instance, order: number): Frame
	local f = box(`Pic_{name}`, parent)
	f.LayoutOrder = order
	f.Size = UDim2.fromOffset(size, size)
	Icons.draw(name, f)
	return f
end

local function words(text: string, size: number, parent: Instance, order: number): TextLabel
	local label = Kit.outlined("Words", parent)
	label.LayoutOrder = order
	label.Text = text
	label.TextSize = size
	return label
end

local function strip(name: string, parent: Instance, height: number, order: number): Frame
	local f = box(name, parent)
	f.LayoutOrder = order
	f.AutomaticSize = Enum.AutomaticSize.X
	f.Size = UDim2.fromOffset(0, height)
	row(f, true, 6)
	return f
end

-- The top line: the bonus now, each look's share, the next milestone.
local function topLine(s: Sizes, parent: Instance)
	local top = state.top
	local line = box("Top", parent)
	line.LayoutOrder = 1
	line.Size = UDim2.new(1, 0, 0, s.top)
	row(line, true, s.gap * 2)
	line:SetAttribute("Says", top.say)
	local now = strip("Now", line, s.top, 1)
	icon(top.icon, s.icon + 8, now, 1)
	words(top.now, s.text + 4, now, 2).TextColor3 = Kit.GOLD_TEXT
	if top.each then
		local each = strip("Each", line, s.top, 2)
		icon(CosmeticsViewRules.ICON, s.icon, each, 1)
		words(`= {top.each}`, s.small, each, 2)
	end
	local nextCount, nextText = top.next, top.nextText
	if nextCount and nextText then
		local ahead = strip("Next", line, s.top, 3)
		icon(CosmeticsViewRules.ICON, s.icon, ahead, 1)
		words(`{nextCount}`, s.small, ahead, 2)
		icon(CosmeticsViewRules.LOCK_ICON, s.icon - 8, ahead, 3)
		words(nextText, s.small, ahead, 4).TextColor3 = Kit.GOLD_TEXT
	end
end

local function tabs(s: Sizes, parent: Instance)
	local line = box("Tabs", parent)
	line.LayoutOrder = 2
	line.Size = UDim2.new(1, 0, 0, s.tab)
	row(line, true, s.gap)
	for index, each in CosmeticsViewRules.TABS do
		local open = each.kind == tab
		local b = Window.button(
			`Tab_{each.kind}`,
			"",
			line,
			if open then GOLD_TOP else GREY_TOP,
			if open then GOLD_BOTTOM else GREY_BOTTOM
		)
		b.LayoutOrder = index
		b.Size = UDim2.fromOffset(s.tab * 2, s.tab)
		b:SetAttribute("Says", each.say)
		row(b, true, 4)
		icon(each.icon, s.tab - 12, b, 1)
		b.Activated:Connect(function()
			if tab ~= each.kind then
				tab = each.kind
				CosmeticsWindow.refresh()
			end
		end)
	end
end

local function tile(t: CosmeticsViewRules.Tile, s: Sizes, parent: Instance, order: number)
	local locked = t.state == "locked"
	local fill = if t.state == "on" then ON_FILL elseif locked then LOCKED_FILL else OWNED_FILL
	local b = Instance.new("TextButton")
	b.Name = `Item_{t.id}`
	b.Text = ""
	b.AutoButtonColor = not locked
	b.BackgroundColor3 = fill
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(s.tile.X, s.tile.Y)
	Kit.corner(b, UDim.new(0, 18))
	local edge = Kit.stroke(b, if t.state == "on" then 5 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if t.state == "on" then
		edge.Color = Kit.GOLD
	end
	b:SetAttribute("Says", CosmeticsViewRules.says(t))
	b.Parent = parent
	local list = row(b, false, 2)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = b
	local pic = icon(t.icon, s.pic, b, 1)
	if locked then
		-- a dark picture under a lock: what it is still shows, so a child knows what to aim for
		local shade = box("Shade", pic)
		shade.BackgroundTransparency = 0.45
		shade.BackgroundColor3 = LOCKED_FILL
		shade.Size = UDim2.fromScale(1, 1)
		shade.ZIndex = 5
		local lock = box("Lock", pic)
		lock.Size = UDim2.fromScale(0.55, 0.55)
		lock.AnchorPoint = Vector2.new(0.5, 0.5)
		lock.Position = UDim2.fromScale(0.5, 0.5)
		lock.ZIndex = 6
		Icons.draw(CosmeticsViewRules.LOCK_ICON, lock)
		if LockLook.on() then
			-- (lockDark, issue 2601) the same dark and the same lock on a white round as every locked row
			shade.BackgroundColor3 = LockLook.SHADE
			shade.BackgroundTransparency = LockLook.SHADE_SEE
			lock:Destroy()
			LockLook.bigLock(pic, math.floor(s.pic * 0.6), UDim2.fromScale(0.5, 0.5))
		end
	end
	local luck = t.luck
	-- (windowFit, issue 2317, Derek's phone test: "percentage labels cover the item pictures") the luck chip stands
	-- in the foot row under the picture instead of over its top right corner
	local luckBelow = LiveFlags.isOn("windowFit")
	local foot = strip("Foot", b, s.icon, 2)
	if luck then
		local chip =
			strip("Luck", if luckBelow then foot else pic, s.icon - 8, if luckBelow then 3 else 0)
		if not luckBelow then
			chip.AnchorPoint = Vector2.new(1, 0)
			chip.Position = UDim2.fromScale(1, 0)
		end
		chip.ZIndex = 7
		icon("Sparkle", s.icon - 10, chip, 1)
		local label = words(luck, s.small - 2, chip, 2)
		label.TextColor3 = Kit.GAIN_STRONG
		label.TextStrokeTransparency = 1
		local stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if stroke then
			stroke.Color = Kit.WHITE -- dark green words read on a white edge, as on the booth's chips
		end
	end
	if t.state == "on" then
		icon(CosmeticsViewRules.ON_ICON, s.icon, foot, 1)
	elseif locked then
		icon(t.from, s.icon, foot, 1)
		local price = t.fromText
		if price then
			words(price, s.small, foot, 2).TextColor3 = Kit.WHITE
		end
	end
	if not locked then
		b.Activated:Connect(function()
			local ask = CosmeticsViewRules.ask(t)
			if ask and BuyGuard.take(`wear:{t.kind}:{t.id}`) then
				for _, fn in wearListeners do
					task.spawn(fn, t.kind, ask)
				end
			end
		end)
	end
end

function CosmeticsWindow.refresh()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	s.tab = math.max(s.tab, math.ceil(MIN_TAP / scale))
	local camera = Workspace.CurrentCamera
	local screen = (if camera then camera.ViewportSize.X else 1280) / scale
	local width = math.min(s.width, screen - SCREEN_MARGIN)
	Window.fit(w, width, s.band, s.title, s.badge)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local pad = holder:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad then
		pad.PaddingTop = UDim.new(0, s.pad)
		pad.PaddingBottom = UDim.new(0, s.pad)
		pad.PaddingLeft = UDim.new(0, s.pad)
		pad.PaddingRight = UDim.new(0, s.pad)
	end
	topLine(s, holder)
	tabs(s, holder)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Grid"
	scroll.LayoutOrder = 3
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.new(1, 0, 0, s.grid)
	scroll.Parent = holder
	local grid = box("Inside", scroll)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	-- on a short screen at most SHORT_COLUMNS across, centred, so no tile reaches the thumbstick's corner
	grid.Size = if short
		then UDim2.fromOffset(SHORT_COLUMNS * s.tile.X + (SHORT_COLUMNS - 1) * s.gap, 0)
		else UDim2.new(1, -10, 0, 0)
	grid.AnchorPoint = Vector2.new(0.5, 0)
	grid.Position = UDim2.fromScale(0.5, 0)
	local room = Instance.new("UIPadding") -- the gold edge of a worn tile stays inside the scroll
	room.PaddingTop, room.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	room.Parent = grid
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(s.tile.X, s.tile.Y)
	layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local shown: { CosmeticsViewRules.Tile } = state.tiles[tab] or {}
	for index, t in shown do
		tile(t, s, grid, index)
	end
end

function CosmeticsWindow.set(new: State)
	state = new
	CosmeticsWindow.refresh()
end

function CosmeticsWindow.showTab(kind: string)
	tab = kind
	CosmeticsWindow.refresh()
end

function CosmeticsWindow.onWear(fn: (kind: string, item: string) -> ())
	table.insert(wearListeners, fn)
end

function CosmeticsWindow.build(root: Instance): Frame
	local w = Window.new(
		CosmeticsViewRules.WINDOW,
		CosmeticsViewRules.TITLE,
		CosmeticsViewRules.ICON,
		root
	)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(CosmeticsWindow.refresh)
	local holder = box("Looks", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	row(holder, false, 10)
	content = holder
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(CosmeticsWindow.refresh)
	end
	return w.layer
end

return CosmeticsWindow
