--!strict
-- ProfileCard: the Profile card (issue 2192, switch profile, ProfileRules), opened only by the Profile button in the
-- HUD's More tray.
--
--   ProfileCard.build(root)     makes the card once, hidden; returns its layer (UI registers it as "Profile")
--   ProfileCard.set(view)       the numbers from the server (ProfileRules.View); nil shows dashes until they come
--   ProfileCard.showTab(tab)    "all" or "week" (the tabs call it; the UI gate too)
--   ProfileCard.isOpen()        true while the card shows
--
-- At the top: the player's own avatar face in a gold ring and their display name (nothing about anyone else), with
-- the All time and This week tabs at the right. Under it a grid of coloured tiles, each a round picture at the top, a big
-- outlined number and a small label under it. The pictures carry the meaning; the label is for those who read. Only the X closes it,
-- and it never opens by itself. The UI never fires a remote: ProfileController asks the server when the card opens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GapTidyRules = require(Shared:WaitForChild("GapTidyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ProfileRules = require(Shared:WaitForChild("ProfileRules"))

local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local Window = require(script.Parent:WaitForChild("Window"))

local ProfileCard = {}

local MIN_TAP = 44 -- real px
local SCREEN_MARGIN = 48 -- design px kept clear beside the card
local COLUMNS = 4

local HEAD_FILL = Color3.fromHex("EADDFB")
local TAB_ON_TOP, TAB_ON_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFC94D")
local TAB_OFF_TOP, TAB_OFF_BOTTOM = Color3.fromHex("D9C7F5"), Color3.fromHex("B49BE6")
local RING = Color3.fromHex("FFC94D")

local TABS_RIGHT = 10 -- design px between the tabs and the head's right edge
local X_GAP = 4 -- (issue 2861) design px the tabs keep clear of a tucked X

local SIZES = {
	full = {
		width = 860,
		band = 72,
		title = 38,
		badge = 96,
		pad = 18,
		gap = 12,
		head = 96,
		face = 76,
		name = 34,
		tabW = 168,
		tabH = 52,
		tabText = 24,
		tileH = 136, -- 6 + icon + 2 + number + 2, then the label's line and 2
		icon = 54,
		label = 18,
		number = 40,
	},
	short = {
		width = 720,
		band = 56,
		title = 32,
		badge = 80,
		pad = 8,
		gap = 8,
		head = 60,
		face = 54,
		name = 28,
		tabW = 140,
		tabH = 48,
		tabText = 20,
		tileH = 98,
		icon = 36,
		label = 16,
		number = 28,
	},
	-- a very short screen (Kit.screenScale's tiny, 705 x 338): smaller tiles, so the X stays clear of the coin pill
	tiny = {
		width = 720,
		band = 46,
		title = 28,
		badge = 68,
		pad = 6,
		gap = 6,
		head = 56,
		face = 44,
		name = 26,
		tabW = 136,
		tabH = 44,
		tabText = 20,
		tileH = 82,
		icon = 30,
		label = 15,
		number = 24,
	},
}
type Sizes = typeof(SIZES.full)

type Tab = { button: TextButton, key: string }
type Parts = {
	window: Window.Window,
	pad: UIPadding,
	head: Frame,
	ring: Frame,
	name: TextLabel,
	tabs: { Tab },
	tabRow: Frame,
	grid: Frame,
	layout: UIGridLayout,
}

local parts: Parts? = nil
local view: ProfileRules.View? = nil
local tab = "all"

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function gradient(parent: GuiObject, top: Color3, bottom: Color3): UIGradient
	local g = parent:FindFirstChildOfClass("UIGradient") :: UIGradient?
	local made: UIGradient = g or Instance.new("UIGradient")
	made.Color = ColorSequence.new(top, bottom)
	made.Rotation = 90
	made.Parent = parent
	return made
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	return (if camera then camera.ViewportSize.X else 1280) / scale
end

local function tapSize(size: number): number
	local scale = Kit.screenScale()
	return math.max(size, math.ceil(MIN_TAP / scale))
end

-- `drop`: (gapTidy) design px a tile taller than what it holds keeps over and under it
local function drawTile(
	t: ProfileRules.Tile,
	index: number,
	s: Sizes,
	parent: Instance,
	drop: number
)
	local tile = frame(`Tile_{t.key}`, parent)
	tile.LayoutOrder = index
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = Kit.WHITE
	gradient(tile, t.top, t.bottom)
	Kit.corner(tile, UDim.new(0, 18))
	Kit.stroke(tile, 3).Color = Kit.INK

	-- the round picture at the top middle, on a white disc with an ink rim
	local disc = frame("Disc", tile)
	disc.AnchorPoint = Vector2.new(0.5, 0)
	disc.Position = UDim2.new(0.5, 0, 0, 6 + drop)
	disc.Size = UDim2.fromOffset(s.icon, s.icon)
	disc.BackgroundTransparency = 0
	disc.BackgroundColor3 = Kit.WHITE
	Kit.corner(disc, UDim.new(0.5, 0))
	Kit.stroke(disc, 3).Color = Kit.INK
	local pic = frame("Pic", disc)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(0.78, 0.78)
	Icons.draw(t.icon, pic)

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.WHITE
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Text = t.label
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -2 - drop)
	label.Size = UDim2.new(1, -10, 0, s.label + 6)
	Kit.stroke(label, 2).Color = Kit.INK
	label.Parent = tile
	Kit.shrinkToFit(label, s.label)
	if LiveFlags.isOn("menuTidy") then
		-- (menuTidy, issue 4372) over the number's outline, whose commas cut the top of "Coins earned"
		label.ZIndex = tile.ZIndex + 2
	end

	local number = Instance.new("TextLabel")
	number.Name = "Number"
	number.BackgroundTransparency = 1
	number.Font = Kit.FONT
	number.TextColor3 = Kit.WHITE
	local shown = view
	number.Text = if shown then ProfileRules.text(t.key, (shown :: any)[tab][t.key] or 0) else "..."
	number.AnchorPoint = Vector2.new(0.5, 0)
	number.Position = UDim2.new(0.5, 0, 0, 6 + drop + s.icon + 2)
	number.Size = UDim2.new(1, if drop > 0 then -28 else -12, 0, s.number + 2) -- (gapTidy) clear of the rim
	Kit.stroke(number, 3).Color = Kit.INK
	number.Parent = tile
	Kit.shrinkToFit(number, s.number)
end

local function drawTabs(p: Parts, s: Sizes)
	local h = tapSize(s.tabH)
	p.tabRow.Size = UDim2.fromOffset(2 * s.tabW + s.gap, h)
	for _, t in p.tabs do
		local on = t.key == tab
		t.button.Size = UDim2.fromOffset(s.tabW, h)
		t.button.TextSize = s.tabText
		if LiveFlags.isOn("profileTabPics") then
			-- (profileTabPics, issue 4268, off by default) a crown on All time and a calendar on This week; the
			-- words shrink a little to make room (never under 14), or stay alone where even that does not fit
			local size, side =
				ButtonPic.fitSmall(t.button.Text, s.tabText, ButtonPic.side(h), s.tabW, 14)
			if size then
				t.button.TextSize = size
			end
			ButtonPic.set(
				t.button,
				if not size then nil elseif t.key == "all" then "Crown" else "Calendar",
				side
			)
		end
		if select(2, Kit.screenScale()) then
			Kit.keepSmall(t.button, t.button.TextSize) -- (bigTextTrue, issue 4512) a phone's tab has a set width
		end
		gradient(
			t.button,
			if on then TAB_ON_TOP else TAB_OFF_TOP,
			if on then TAB_ON_BOTTOM else TAB_OFF_BOTTOM
		)
		t.button.TextColor3 = if on then Kit.INK else Kit.WHITE
		t.button.TextStrokeTransparency = if on then 1 else 0
	end
end

local function draw(p: Parts)
	if not p.window.layer.Visible then
		return
	end
	local scale, short, tiny = Kit.screenScale()
	local s: Sizes = if tiny then SIZES.tiny elseif short then SIZES.short else SIZES.full
	local width = math.min(s.width, screenWidth(scale) - SCREEN_MARGIN)
	Window.fillPause(p.window) -- (roomFill) the tiles are drawn again: the room is not read until Window.filled
	Window.fit(p.window, width, s.band, s.title, s.badge)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, pad, pad

	-- the head: face, name, tabs
	local headH = math.max(s.head, tapSize(s.tabH) + 2 * s.pad)
	p.head.Size = UDim2.new(1, 0, 0, headH)
	p.ring.Size = UDim2.fromOffset(s.face, s.face)
	p.ring.Position = UDim2.new(0, 10, 0.5, 0)
	drawTabs(p, s)
	-- (issue 2861) an X tucked into the card's corner (a short phone: the Galaxy A06) reaches down past the band; the
	-- tabs step left of it when it would reach them (it covered "This week" by 4 px)
	local close = p.window.close
	local tucked = close.Position.X.Scale == 1 and close.Position.X.Offset < 0
	local tabsTop = s.band + s.pad + (headH - p.tabRow.Size.Y.Offset) / 2
	local clear = 0
	if tucked and close.Size.Y.Offset + X_GAP > tabsTop then
		clear =
			math.max(0, close.Size.X.Offset - close.Position.X.Offset + X_GAP - s.pad - TABS_RIGHT)
	end
	p.tabRow.Position = UDim2.new(1, -(TABS_RIGHT + clear), 0.5, 0)
	p.name.Position = UDim2.new(0, s.face + 24, 0.5, 0)
	p.name.Size = UDim2.new(1, -(s.face + 24 + 2 * s.tabW + s.gap + 20 + clear), 0, s.name + 8)
	local shown = view
	p.name.Text = if shown then shown.name else Players.LocalPlayer.DisplayName
	Kit.shrinkToFit(p.name, s.name)

	-- the tiles
	for _, child in p.grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	-- (gapTidy, issue 3895) on a tablet or a PC: four tiles across the card's real width (its tab group's, wider than
	-- this window asks for: five small ones fit and the last row stood three to the left), taller into the room left
	local tidy = LiveFlags.isOn(GapTidyRules.FLAG) and not short
	-- (menuTidy, issue 4372) a phone too: five tiles and three under them left a hole at the right
	local four = tidy or LiveFlags.isOn("menuTidy")
	if four then
		width = math.max(width, p.window.card.Size.X.Offset)
	end
	p.layout.FillDirectionMaxCells = if four then COLUMNS else 0
	local inner = width - 2 * s.pad
	local cellW = math.floor((inner - (COLUMNS - 1) * s.gap) / COLUMNS)
	p.layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	local rows = math.ceil(#ProfileRules.TILES / COLUMNS)
	-- (roomFill, issue 3646) the tiles' rows spread over the room the tab group's frame (Settings') leaves under them
	local fill = RoomFill.spare(p.window)
	local t: Sizes = s
	local tileH, drop = s.tileH, 0
	if tidy then
		local grow = GapTidyRules.grow(fill, rows * s.tileH, GapTidyRules.TILE_MOST)
		local inside = math.min(grow, GapTidyRules.INSIDE_MOST)
		tileH = math.floor(s.tileH * grow)
		t = table.clone(s)
		t.icon = math.floor(s.icon * inside)
		t.number = math.floor(s.number * math.min(inside, GapTidyRules.NUMBER_MOST))
		t.label = math.floor(s.label * inside)
		drop = math.max(0, math.floor((tileH - (t.icon + t.number + t.label + 18)) / 2))
		fill = rows * (tileH - s.tileH)
	end
	p.layout.CellSize = UDim2.fromOffset(cellW, tileH)
	p.grid.Size = UDim2.new(1, 0, 0, rows * s.tileH + (rows - 1) * s.gap + fill)
	for index, each in ProfileRules.TILES do
		drawTile(each, index, t, p.grid, drop)
	end
	Window.filled(p.window, fill)
	RoomFill.spread(p.grid, nil, tidy)
end

function ProfileCard.set(newView: ProfileRules.View?)
	view = newView
	local p = parts
	if p then
		draw(p)
	end
end

function ProfileCard.showTab(key: string)
	if key ~= "all" and key ~= "week" then
		return
	end
	tab = key
	local p = parts
	if p then
		draw(p)
	end
end

function ProfileCard.isOpen(): boolean
	local p = parts
	return p ~= nil and p.window.layer.Visible
end

function ProfileCard.build(root: GuiObject): Frame
	local built = parts
	if built ~= nil then
		return built.window.layer
	end
	local window = Window.new(ProfileRules.WINDOW, "Profile", "Profile", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	-- (issue 2861) the tabs follow the X as it tucks into the corner or stands out again
	window.close:GetPropertyChangedSignal("Position"):Connect(function()
		local p = parts
		if p then
			draw(p)
		end
	end)
	-- (roomFill) the room its tab group's frame leaves changed: the tiles spread over it
	RoomFill.onFill(window, function()
		local p = parts
		if p and RoomFill.on() then
			draw(p)
		end
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 12)
	stack.Parent = window.body

	local head = frame("Head", window.body)
	head.LayoutOrder = 1
	head.BackgroundTransparency = 0
	head.BackgroundColor3 = HEAD_FILL
	Kit.corner(head, UDim.new(0, 18))
	Kit.stroke(head, 3).Color = Kit.LINE_STRONG

	local ring = frame("Face", head)
	ring.AnchorPoint = Vector2.new(0, 0.5)
	ring.BackgroundTransparency = 0
	ring.BackgroundColor3 = Kit.WHITE
	Kit.corner(ring, UDim.new(0.5, 0))
	Kit.stroke(ring, 4).Color = RING
	local face = frame("Pic", ring)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromScale(0.92, 0.92)
	face.ClipsDescendants = true
	Kit.corner(face, UDim.new(0.5, 0))
	Icons.draw("Profile", face)

	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.BackgroundTransparency = 1
	name.Font = Kit.FONT
	name.TextColor3 = Kit.INK
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.AnchorPoint = Vector2.new(0, 0.5)
	name.Parent = head

	local tabRow = frame("Tabs", head)
	tabRow.AnchorPoint = Vector2.new(1, 0.5)
	tabRow.Position = UDim2.new(1, -TABS_RIGHT, 0.5, 0)
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 8)
	row.Parent = tabRow
	local tabs: { Tab } = {}
	for index, spec in { { key = "all", text = "All time" }, { key = "week", text = "This week" } } do
		local button =
			Window.button(`Tab_{spec.key}`, spec.text, tabRow, TAB_OFF_TOP, TAB_OFF_BOTTOM)
		button.LayoutOrder = index
		button.Activated:Connect(function()
			ProfileCard.showTab(spec.key)
		end)
		table.insert(tabs, { button = button, key = spec.key })
	end

	local grid = frame("Tiles", window.body)
	grid.LayoutOrder = 2
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = grid

	local p: Parts = {
		window = window,
		pad = pad,
		head = head,
		ring = ring,
		name = name,
		tabs = tabs,
		tabRow = tabRow,
		grid = grid,
		layout = layout,
	}
	parts = p
	-- the card draws itself whenever UI.open shows it
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			draw(p)
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			draw(p)
		end)
	end
	return window.layer
end

return ProfileCard
