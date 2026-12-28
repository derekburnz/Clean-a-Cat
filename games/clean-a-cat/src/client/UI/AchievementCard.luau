--!strict
-- AchievementCard: the Trophies card of tiered achievements (issue 2184, switch achievements, AchievementRules).
--
--   AchievementCard.build(root)     makes the card once, hidden; returns its layer (UI registers it as
--                                   "Achievements", so UI.open and UI.closeAll work)
--   AchievementCard.set(rows)       the tracks as the server sent them (AchievementController)
--   AchievementCard.onClaim(fn)     fn(key) when a track's Claim is pressed
--
-- Two columns of tiles, one per track. Each tile is a picture of what it counts (a sponge for washes, a star for
-- great washes, coins, a crate, mud, a bow) with its tier in a gold circle on the picture's corner, a bar that fills
-- toward the next tier with "count / target" digits on it, and on the right what the next tier gives: a coin with
-- its number (and a crate picture on every fifth tier). A reached tier turns that corner into a green Claim button;
-- a finished track shows a tick. Pictures carry the meaning, so it works without reading. Nothing here opens by
-- itself, and the UI never fires a remote: the controller does.
--
-- (achievementTitles) AchievementCard.setTitles(entries?) adds a strip above the tiles: one chip per title, its
-- perk's picture, its name in its colour and the "+N%" it gives when worn. An owned title is bright and a tap wears
-- it (a tap on the worn one, gold edged with a tick, takes it off); a locked one is faded with a lock over its
-- track's picture. AchievementCard.onWear(fn) gets fn(key), "" to wear none. nil hides the strip.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AchievementRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AchievementRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))
local TitleRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TitleRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local AchievementCard = {}

AchievementCard.WINDOW = AchievementRules.WINDOW

local MIN_TAP = 44 -- real px
local SCREEN_MARGIN = 64 -- design px kept clear beside the card

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BAR_FILL, BAR_TRACK = Color3.fromHex("4FCF93"), Color3.fromHex("E9E4DC")
local READY_EDGE, READY_FILL = Color3.fromHex("E8A21A"), Color3.fromHex("FFF4CC")
local TILE_FILL = Color3.fromHex("FFFFFF")

local SIZES = {
	full = {
		width = 800,
		band = 72,
		title = 38,
		badge = 96,
		pad = 18,
		gap = 12,
		tileH = 108,
		icon = 72,
		n = 20,
	},
	short = {
		width = 700,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		gap = 8,
		tileH = 92,
		icon = 60,
		n = 19,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	titles: ScrollingFrame,
	titleRow: UIListLayout,
	window: Window.Window,
	pad: UIPadding,
	grid: Frame,
	layout: UIGridLayout,
}

local parts: Parts? = nil
local rows: { AchievementRules.Row } = {}
local claimListeners: { (key: string) -> () } = {}
local titleEntries: { TitleRules.Entry }? = nil
local wearListeners: { (key: string) -> () } = {}
local CHIP_W, CHIP_H = 190, 84 -- design px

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
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	return (if camera then camera.ViewportSize.X else 1280) / scale
end

local function tapSize(size: number): number
	local scale = Kit.screenScale()
	return math.max(size, math.ceil(MIN_TAP / scale))
end

local function picture(name: string, icon: string, parent: Instance, side: number): Frame
	local box = frame(name, parent)
	box.Size = UDim2.fromOffset(side, side)
	Icons.draw(icon, box)
	return box
end

-- (goldCrates, issue 2628) the crate the tier gives, by its own picture: a gold crate at tiers 10, 15 and 20
local function crateIcon(row: AchievementRules.Row): string
	if row.crateKind == nil then
		return "Crate"
	end
	local CrateRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CrateRules"))
	local CosmeticCrateRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticCrateRules"))
	return if row.crateKind == CosmeticCrateRules.KIND
		then CosmeticCrateRules.ICON
		else CrateRules.icon(row.crateKind)
end

local function drawTile(row: AchievementRules.Row, order: number, s: Sizes, parent: Instance)
	local tile = frame(`Tile_{row.key}`, parent)
	tile.LayoutOrder = order
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = if row.ready then READY_FILL else TILE_FILL
	Kit.corner(tile, UDim.new(0, 14))
	local edge = Kit.stroke(tile, if row.ready then 4 else 3)
	edge.Color = if row.ready then READY_EDGE else Kit.line()
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	-- the picture of what it counts, with the tier claimed in a gold circle on its corner
	local icon = picture("Picture", row.icon, tile, s.icon)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 10, 0.5, 0)
	if row.tier > 0 then
		local chip = words("Tier", icon, s.n)
		chip.AnchorPoint = Vector2.new(0.5, 0.5)
		chip.Position = UDim2.new(1, -4, 1, -4)
		chip.Size = UDim2.fromOffset(s.n + 14, s.n + 14)
		chip.BackgroundTransparency = 0
		chip.BackgroundColor3 = Kit.GOLD
		chip.TextColor3 = Kit.GOLD_INK
		chip.Text = tostring(row.tier)
		chip.ZIndex = 3
		Kit.corner(chip, UDim.new(0.5, 0))
		Kit.stroke(chip, 2).Color = Kit.WHITE
	end

	-- the right corner: Claim when a tier waits, a tick when every tier is done, else what the next tier gives
	local side = tapSize(s.tileH - 28)
	local right = frame("Reward", tile)
	right.AnchorPoint = Vector2.new(1, 0.5)
	right.Position = UDim2.new(1, -10, 0.5, 0)
	right.Size = UDim2.fromOffset(math.floor(side * 1.6), side)
	if row.done then
		local tick = picture("Done", "Check", right, side)
		tick.AnchorPoint = Vector2.new(0.5, 0)
		tick.Position = UDim2.fromScale(0.5, 0)
	elseif row.ready then
		local claim = Window.button("Claim", "", right, GREEN_TOP, GREEN_BOTTOM)
		claim.Size = UDim2.fromScale(1, 1)
		local coin = picture("Coin", "Coins", claim, math.floor(side * 0.7))
		coin.AnchorPoint = Vector2.new(0.5, 0.5)
		coin.Position = UDim2.fromScale(if row.crate then 0.3 else 0.5, 0.5)
		if row.crate then
			local crate = picture("Crate", crateIcon(row), claim, math.floor(side * 0.7))
			crate.AnchorPoint = Vector2.new(0.5, 0.5)
			crate.Position = UDim2.fromScale(0.72, 0.5)
		end
		local key = row.key
		claim.Activated:Connect(function()
			for _, listener in claimListeners do
				task.spawn(listener, key)
			end
		end)
	else
		local coin = picture("Coin", "Coins", right, math.floor(side * 0.55))
		coin.AnchorPoint = Vector2.new(0.5, 0)
		coin.Position = UDim2.fromScale(if row.crate then 0.28 else 0.5, 0)
		if row.crate then
			local crate = picture("Crate", crateIcon(row), right, math.floor(side * 0.55))
			crate.AnchorPoint = Vector2.new(0.5, 0)
			crate.Position = UDim2.fromScale(0.74, 0)
		end
		local amount = words("Coins", right, s.n)
		amount.AnchorPoint = Vector2.new(0.5, 1)
		amount.Position = UDim2.fromScale(0.5, 1)
		amount.Size = UDim2.fromScale(1, 0.42)
		amount.Text = `+{row.coins}`
	end

	-- the bar from the tier passed to the next, with the digits on it
	local left = 10 + s.icon + 12
	local bar = frame("Bar", tile)
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.new(0, left, 0.5, 0)
	bar.Size = UDim2.new(1, -(left + right.Size.X.Offset + 22), 0, math.floor(s.tileH * 0.36))
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = BAR_TRACK
	bar.ClipsDescendants = true
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2).Color = Kit.line()
	local fill = frame("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = BAR_FILL
	RoundFill.set(fill, AchievementRules.fill(row)) -- (barRound) inside the round ends
	Kit.corner(fill, UDim.new(0.5, 0))
	local digits = words("Digits", bar, s.n)
	digits.Size = UDim2.fromScale(1, 1)
	digits.ZIndex = 2
	digits.Text =
		`{AchievementRules.short(math.min(row.count, row.target))} / {AchievementRules.short(
			row.target
		)}`
end

local function drawChip(entry: TitleRules.Entry, order: number, parent: Instance)
	local chip = Instance.new("TextButton")
	chip.Name = `Title_{entry.key}`
	chip.LayoutOrder = order
	chip.Text = ""
	chip.AutoButtonColor = entry.owned
	chip.Size = UDim2.fromOffset(CHIP_W, CHIP_H)
	chip.BackgroundColor3 = if entry.worn then READY_FILL else TILE_FILL
	chip.BackgroundTransparency = if entry.owned then 0 else 0.35
	Kit.corner(chip, UDim.new(0, 12))
	local edge = Kit.stroke(chip, if entry.worn then 4 else 2)
	edge.Color = if entry.worn then READY_EDGE else Kit.line()
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	chip.Parent = parent
	-- owned: the perk's picture; locked: the track's picture, faded, under a lock
	local icon = picture("Perk", if entry.owned then entry.icon else entry.trackIcon, chip, 44)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 8, 0.5, 0)
	if not entry.owned then
		Icons.draw(entry.trackIcon, icon, true)
		local lock = picture("Lock", "Lock", icon, 26)
		lock.AnchorPoint = Vector2.new(0.5, 0.5)
		lock.Position = UDim2.fromScale(0.75, 0.75)
	end
	local name = words("Name", chip, 18)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(58, 8)
	name.Size = UDim2.new(1, -64, 0, 34)
	name.TextScaled = true
	name.Text = entry.name
	name.TextColor3 = if entry.owned then Color3.fromHex(entry.color) else Kit.INK_SOFT
	local plus = words("Bonus", chip, 20)
	plus.TextXAlignment = Enum.TextXAlignment.Left
	plus.Position = UDim2.fromOffset(58, 44)
	plus.Size = UDim2.new(1, -64, 0, 30)
	plus.TextColor3 = Kit.gain()
	plus.Text = `+{entry.wears}%`
	if entry.worn then
		local tick = picture("Worn", "Check", chip, 28)
		tick.AnchorPoint = Vector2.new(1, 0)
		tick.Position = UDim2.new(1, -6, 0, 6)
	end
	if entry.owned then
		local key = if entry.worn then "" else entry.key
		chip.Activated:Connect(function()
			for _, listener in wearListeners do
				task.spawn(listener, key)
			end
		end)
	end
end

local function drawTitles(p: Parts)
	for _, child in p.titles:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local entries = titleEntries
	p.titles.Visible = entries ~= nil and #entries > 0
	if entries == nil then
		return
	end
	-- owned first, worn first of all, then the locked ones in table order
	local sorted = table.clone(entries)
	local function rank(e: TitleRules.Entry): number
		return if e.worn then 0 elseif e.owned then 1 else 2
	end
	local place: { [string]: number } = {}
	for index, e in entries do
		place[e.key] = index
	end
	table.sort(sorted, function(a: TitleRules.Entry, b: TitleRules.Entry): boolean
		if rank(a) ~= rank(b) then
			return rank(a) < rank(b)
		end
		return place[a.key] < place[b.key]
	end)
	for index, e in sorted do
		drawChip(e, index, p.titles)
	end
	p.titles.CanvasSize = UDim2.fromOffset(#sorted * (CHIP_W + p.titleRow.Padding.Offset), 0)
end

local function draw(p: Parts)
	if not p.window.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, pad, pad
	for _, child in p.grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local inner = width - 2 * s.pad
	local tileW = math.floor((inner - s.gap) / 2)
	p.layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	p.layout.CellSize = UDim2.fromOffset(tileW, s.tileH)
	for index, row in rows do
		drawTile(row, index, s, p.grid)
	end
	local lines = math.max(1, math.ceil(#rows / 2))
	p.grid.Size = UDim2.new(1, 0, 0, lines * s.tileH + (lines - 1) * s.gap)
	drawTitles(p)
end

function AchievementCard.setTitles(entries: { TitleRules.Entry }?)
	titleEntries = entries
	local p = parts
	if p then
		draw(p)
	end
end

function AchievementCard.onWear(fn: (key: string) -> ())
	table.insert(wearListeners, fn)
end

function AchievementCard.set(newRows: { AchievementRules.Row })
	rows = newRows
	local p = parts
	if p then
		draw(p)
	end
end

function AchievementCard.onClaim(fn: (key: string) -> ())
	table.insert(claimListeners, fn)
end

function AchievementCard.build(root: GuiObject): Frame
	local built = parts
	if built ~= nil then
		return built.window.layer
	end
	local window = Window.new(AchievementCard.WINDOW, "Trophies", "Crown", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 12)
	stack.Parent = window.body
	local titles = Instance.new("ScrollingFrame")
	titles.Name = "Titles"
	titles.LayoutOrder = 1
	titles.BackgroundTransparency = 1
	titles.BorderSizePixel = 0
	titles.ScrollingDirection = Enum.ScrollingDirection.X
	titles.ScrollBarThickness = 6
	titles.Size = UDim2.new(1, 0, 0, CHIP_H + 12)
	titles.Visible = false
	titles.Parent = window.body
	local titleRow = Instance.new("UIListLayout")
	titleRow.FillDirection = Enum.FillDirection.Horizontal
	titleRow.SortOrder = Enum.SortOrder.LayoutOrder
	titleRow.Padding = UDim.new(0, 10)
	titleRow.Parent = titles
	local grid = frame("Tiles", window.body)
	grid.LayoutOrder = 2
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = grid
	local p: Parts = {
		window = window,
		pad = pad,
		grid = grid,
		layout = layout,
		titles = titles,
		titleRow = titleRow,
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

return AchievementCard
