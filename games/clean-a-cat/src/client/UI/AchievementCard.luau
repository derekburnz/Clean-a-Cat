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
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AchievementRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AchievementRules"))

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
	window: Window.Window,
	pad: UIPadding,
	grid: Frame,
	layout: UIGridLayout,
}

local parts: Parts? = nil
local rows: { AchievementRules.Row } = {}
local claimListeners: { (key: string) -> () } = {}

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
			local crate = picture("Crate", "Crate", claim, math.floor(side * 0.7))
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
			local crate = picture("Crate", "Crate", right, math.floor(side * 0.55))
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
	fill.Size = UDim2.fromScale(AchievementRules.fill(row), 1)
	Kit.corner(fill, UDim.new(0.5, 0))
	local digits = words("Digits", bar, s.n)
	digits.Size = UDim2.fromScale(1, 1)
	digits.ZIndex = 2
	digits.Text =
		`{AchievementRules.short(math.min(row.count, row.target))} / {AchievementRules.short(
			row.target
		)}`
end

local function draw(p: Parts)
	if not p.window.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(s.width, screenWidth(scale) - SCREEN_MARGIN)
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
	local grid = frame("Tiles", window.body)
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = grid
	local p: Parts = { window = window, pad = pad, grid = grid, layout = layout }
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
