--!strict
-- TownMapCard: the town map (switch townMap with townRing, issue 2047; Design-Agent's town-map spec). Opened from the
-- Map button in the side column's More tray, never by itself.
--
--   TownMapCard.build(root, playerGui)    makes the window once and returns its layer ("TownMap"), and the Home
--                                         button in its own layer
--   TownMapCard.setSpas(spas)             the six roofs: each slot's owner (a user id, nil when nobody has it) and
--                                         which is the player's own
--   TownMapCard.setCarrying(on)           while a cat is carried, Go and Home are dimmed with the carrier picture
--   TownMapCard.setNew(station, on)       a small red dot on that station's pin (only for something new)
--   TownMapCard.setTop(rows)              the washers board's top three (name, userId), for the Leaderboards pin's card
--   TownMapCard.setStall(tiles)           the stall's three items (picture, bought), for the Stall pin's card
--   TownMapCard.setHome(shown)            the Home button at the bottom middle, while the player is away
--   TownMapCard.onGo(fn)                  fn(spot) when Go or Home is pressed: a TownMapRules spot
--   TownMapCard.pick(spot)                opens that place's small card as a tap does (the UI gate)
--
-- Pictures only: a top down picture of the ring, the six spa roofs with their owners' faces (the player's own with a
-- gold ring and a house), and six station pins in the gaps. A tap on a pin or a roof opens a small card over the
-- fountain with that place's picture and a big Go button with a paw; a tap on the map closes it. UI never fires
-- remotes: TownMapController sends TownTravel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local TownMapCard = {}

TownMapCard.WINDOW = TownMapRules.WINDOW
TownMapCard.HOME_SAYS = "Go home to your spa"

export type Spa = { slot: number, userId: number?, own: boolean }
export type Top = { name: string, userId: number }
export type StallTile = { pet: string?, rarity: string?, icon: string?, done: boolean }

local SCREEN_MARGIN = 64 -- design px kept clear at the sides
local MIN_TAP = 44 -- real px
local HEIGHT_SHARE = 0.8 -- of the screen's design height for the whole card
local SHORT_SHIFT = 12 -- design px below the middle on a short screen, so the card's foot stays on it
local TAP_SHARE = 0.215 -- the nearest two places on the map are this share of its side apart (TownMapRules.PIN_RADIUS)
local PIN_SHARE, ROOF_SHARE = 0.15, 0.17 -- a pin's and a roof's side as a share of the map's
local GOLD = Color3.fromHex("E8A21A") -- the gold ring of the player's own roof (the Check in card's "now")
local ALERT_RED = Color3.fromHex("E83A3A")
local GO_TOP, GO_BOTTOM = Color3.fromHex("8EE07A"), Color3.fromHex("4CB84A")
local DIM = 0.55
local MEDALS = { Color3.fromHex("E8B020"), Color3.fromHex("A9B4C2"), Color3.fromHex("C98A4B") } -- 1st, 2nd, 3rd
local TICK_ICON = "Check"
local INK = Color3.fromHex("4A3A5A")
local CARRY_ICON = "Crate" -- the pet carrier: a cat is in the player's arms (DropButton's picture)
local HOME_HEIGHT, HOME_MIN = 64, 48 -- design px, real px floor (DropButton's)
local HOME_BOTTOM = 18 -- design px above the bottom edge
local HOME_RAISE = 64 + 14 -- design px more while the Drop button stands at the bottom middle

local SIZES = {
	full = { side = 520, band = 72, title = 34, badge = 96, pad = 14 },
	short = { side = 360, band = 56, title = 28, badge = 80, pad = 6 },
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: any,
	pad: UIPadding,
	map: Frame,
}

local parts: Parts? = nil
local spas: { Spa } = {}
local carrying = false
local news: { [string]: boolean } = {}
local picked: string? = nil -- the place whose small card is open: a station, "Home" or "SpaN"
local goListeners: { (spot: string) -> () } = {}
local homeButton: TextButton? = nil
local homeShown = false
local tops: { Top } = {}
local stallTiles: { StallTile } = {}

local function screenDesign(scale: number): Vector2
	local camera = Workspace.CurrentCamera
	local real = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return real / scale
end

local function go(spot: string)
	if carrying then
		return -- a cat is never dropped in the square; the dimmed button says why with its picture
	end
	for _, listener in goListeners do
		task.spawn(listener, spot)
	end
end

-- A picture filling `parent`, `share` of its side, in the middle.
local function picture(name: string, parent: GuiObject, share: number, faded: boolean?): Frame
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(share, share)
	pic.ZIndex = parent.ZIndex + 1
	pic.Parent = parent
	local drawn = Icons.draw(name, pic, faded)
	drawn.ZIndex = pic.ZIndex
	return pic
end

-- An owner's face: Roblox's head shot of `userId`, drawn round.
local function face(userId: number, parent: GuiObject)
	local image = Instance.new("ImageLabel")
	image.Name = "Face"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(0.9, 0.9)
	image.Image = `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
	image.ZIndex = parent.ZIndex + 1
	Kit.corner(image, UDim.new(0.5, 0))
	image.Parent = parent
end

local function spotOf(spa: Spa): string
	return if spa.own then TownMapRules.HOME else `{TownMapRules.SPA_PREFIX}{spa.slot}`
end

local function spaFor(spot: string): Spa?
	for _, spa in spas do
		if spotOf(spa) == spot then
			return spa
		end
	end
	return nil
end

-- A round place on the map at (u, v), `size` design px across.
local function place(name: string, map: Frame, u: number, v: number, size: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = true
	button.BackgroundColor3 = Kit.WHITE
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(u, v)
	button.Size = UDim2.fromOffset(size, size)
	button.ZIndex = 3
	button.Selectable = true
	Kit.corner(button, UDim.new(0.5, 0))
	local edge = Kit.stroke(button, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	button.Parent = map
	Motion.press(button)
	return button
end

local redraw: () -> ()

-- A row of `count` equal cells under the place picture, each `cell` design px across; returns the row.
local function cellRow(card: Frame, width: number, count: number): (Frame, number)
	local gap = 6
	local cell = math.floor((width - 16 - gap * (count - 1)) / count)
	local row = Instance.new("Frame")
	row.Name = "Cells"
	row.LayoutOrder = 2
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromOffset(width - 16, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.ZIndex = 8
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = row
	row.Parent = card
	return row, cell
end

-- The Leaderboards card's top three: each face with its rank in a medal and the display name under it.
local function drawTops(card: Frame, width: number)
	if not LiveFlags.isOn(LeaderboardRules.FLAG) or #tops == 0 then
		return
	end
	local count = math.min(#tops, TownMapRules.TOP_FACES)
	local row, cell = cellRow(card, width, count)
	for rank = 1, count do
		local top = tops[rank]
		local one = Instance.new("Frame")
		one.Name = `Top{rank}`
		one.LayoutOrder = rank
		one.BackgroundTransparency = 1
		one.Size = UDim2.fromOffset(cell, cell + 18)
		one.ZIndex = 8
		one:SetAttribute("Says", `Number {rank}, {top.name}`)
		one.Parent = row
		local holder = Instance.new("Frame")
		holder.Name = "Face"
		holder.BackgroundColor3 = Kit.WHITE
		holder.Size = UDim2.fromOffset(cell, cell)
		holder.ZIndex = 8
		Kit.corner(holder, UDim.new(0.5, 0))
		local ring = Kit.stroke(holder, 3)
		ring.Color = MEDALS[rank]
		holder.Parent = one
		face(top.userId, holder)
		local medal = Instance.new("TextLabel")
		medal.Name = "Rank"
		medal.AnchorPoint = Vector2.new(0.5, 0.5)
		medal.Position = UDim2.fromScale(0.85, 0.15)
		medal.Size = UDim2.fromOffset(math.floor(cell * 0.4), math.floor(cell * 0.4))
		medal.BackgroundColor3 = MEDALS[rank]
		medal.Text = tostring(rank)
		medal.TextColor3 = Kit.WHITE
		medal.Font = Enum.Font.FredokaOne
		medal.TextScaled = true
		medal.ZIndex = 10
		Kit.corner(medal, UDim.new(0.5, 0))
		Kit.stroke(medal, 2)
		medal.Parent = holder
		local name = Instance.new("TextLabel")
		name.Name = "Name"
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(0, cell + 2)
		name.Size = UDim2.fromOffset(cell, 16)
		name.Text = top.name
		name.TextColor3 = INK
		name.Font = Enum.Font.FredokaOne
		name.TextSize = 13
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.ZIndex = 8
		name.Parent = one
	end
end

-- The Stall card's three items, each with a tick once bought this window. No clock: the card never counts down.
local function drawStall(card: Frame, width: number)
	if not LiveFlags.isOn(TownStallRules.FLAG) or #stallTiles == 0 then
		return
	end
	local row, cell = cellRow(card, width, #stallTiles)
	for index, tile in stallTiles do
		local one = Instance.new("Frame")
		one.Name = `Item{index}`
		one.LayoutOrder = index
		one.BackgroundColor3 = Kit.WHITE
		one.Size = UDim2.fromOffset(cell, cell)
		one.ZIndex = 8
		Kit.corner(one, UDim.new(0, 12))
		Kit.stroke(one, 2)
		one.Parent = row
		local pic = Instance.new("Frame")
		pic.Name = "Picture"
		pic.BackgroundTransparency = 1
		pic.AnchorPoint = Vector2.new(0.5, 0.5)
		pic.Position = UDim2.fromScale(0.5, 0.5)
		pic.Size = UDim2.fromScale(0.86, 0.86)
		pic.ZIndex = 9
		pic.Parent = one
		if tile.pet then
			Portraits.draw(tile.pet, tile.rarity or "Common", pic)
		elseif tile.icon then
			Icons.draw(tile.icon, pic)
		end
		if tile.done then
			local tick = Instance.new("Frame")
			tick.Name = "Bought"
			tick.AnchorPoint = Vector2.new(1, 1)
			tick.Position = UDim2.fromScale(1, 1)
			tick.Size = UDim2.fromScale(0.5, 0.5)
			tick.BackgroundColor3 = Kit.WHITE
			tick.ZIndex = 11
			Kit.corner(tick, UDim.new(0.5, 0))
			Kit.stroke(tick, 2)
			tick.Parent = one
			local mark = Icons.draw(TICK_ICON, tick)
			mark.ZIndex = 12
			one:SetAttribute("Says", "Bought")
		end
	end
end

-- The small card over the fountain for `spot`: its picture and Go (dimmed with the carrier while carrying).
local function drawPick(map: Frame, side: number, tap: number)
	local spot = picked
	if spot == nil then
		return
	end
	-- a tap anywhere on the map closes it
	local sink = Instance.new("TextButton")
	sink.Name = "Sink"
	sink.Text = ""
	sink.BackgroundTransparency = 1
	sink.Size = UDim2.fromScale(1, 1)
	sink.ZIndex = 6
	sink.Selectable = false
	sink.Parent = map
	sink.Activated:Connect(function()
		picked = nil
		redraw()
	end)
	local width = math.max(math.floor(side * 0.46), tap * 2 + 16)
	local card = Instance.new("Frame")
	card.Name = "Pick"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(width, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Kit.CREAM
	card.ZIndex = 7
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 4).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.Parent = card
	card.Parent = map

	local picSide = math.max(tap, math.floor(width * 0.5))
	local holder = Instance.new("Frame")
	holder.Name = "Place"
	holder.LayoutOrder = 1
	holder.BackgroundColor3 = Kit.WHITE
	holder.Size = UDim2.fromOffset(picSide, picSide)
	holder.ZIndex = 8
	Kit.corner(holder, UDim.new(0.5, 0))
	Kit.stroke(holder, 3)
	holder.ClipsDescendants = true
	holder.Parent = card
	local spa = spaFor(spot)
	local userId = if spa then spa.userId else nil
	if table.find(TownMapRules.STATIONS, spot) then
		picture(`TownPin{spot}`, holder, 0.86)
	elseif userId then
		face(userId, holder)
	else
		picture("Home", holder, 0.7)
	end

	if spot == "Leaderboards" then
		drawTops(card, width)
	elseif spot == "Stall" then
		drawStall(card, width)
	end

	local goButton = Window.button("Go", "", card, GO_TOP, GO_BOTTOM)
	goButton.LayoutOrder = 3
	goButton.Size = UDim2.fromOffset(width - 16, math.max(tap, 56))
	goButton.ZIndex = 8
	goButton:SetAttribute("Says", if spot == TownMapRules.HOME then "Go home" else "Go there")
	goButton.AutoButtonColor = not carrying
	-- a paw for go (the house for home); with a cat in arms the carrier, dimmed
	local icon = if carrying then CARRY_ICON elseif spot == TownMapRules.HOME then "Home" else "Paw"
	local mark = Instance.new("Frame")
	mark.Name = "Mark"
	mark.BackgroundTransparency = 1
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Size = UDim2.fromScale(0.8, 0.8)
	mark.SizeConstraint = Enum.SizeConstraint.RelativeYY
	mark.ZIndex = 9
	mark.Parent = goButton
	local drawn = Icons.draw(icon, mark, carrying)
	drawn.ZIndex = 9
	if carrying then
		goButton.BackgroundTransparency = DIM
		goButton:SetAttribute("Says", "Put the cat down first")
	end
	goButton.Activated:Connect(function()
		go(spot)
	end)
end

function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local screen = screenDesign(scale)
	local tap = math.ceil(MIN_TAP / scale)
	-- as big as the screen allows, but never so small the nearest two places stand closer than a tap
	local roomHigh = screen.Y * HEIGHT_SHARE - s.band - 2 * s.pad
	local roomWide = screen.X - SCREEN_MARGIN - 2 * s.pad
	local side = math.floor(math.max(math.min(s.side, roomHigh, roomWide), tap / TAP_SHARE))
	Window.fit(
		p.window,
		side + 2 * s.pad,
		s.band,
		s.title,
		s.badge,
		if short then SHORT_SHIFT else nil
	)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, pad, pad

	local map = p.map
	map.Size = UDim2.fromOffset(side, side)
	for _, child in map:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	-- the town picture, cropped to the ring
	local back = Instance.new("Frame")
	back.Name = "Picture"
	back.BackgroundTransparency = 1
	back.Size = UDim2.fromScale(1, 1)
	back.ZIndex = 1
	back.Parent = map
	local drawn = Icons.draw("TownMap", back)
	if drawn:IsA("ImageLabel") then
		local offset, size = TownMapRules.viewRect()
		local image = drawn :: ImageLabel
		image.ImageRectOffset = Vector2.new(offset, offset)
		image.ImageRectSize = Vector2.new(size, size)
		image.ScaleType = Enum.ScaleType.Stretch
	end

	local roof = math.max(tap, math.floor(side * ROOF_SHARE))
	for _, spa in spas do
		local u, v = TownMapRules.mapPoint(
			TownMapRules.ringPoint(TownMapRules.spaAngle(spa.slot), SpaLayout.RING_RADIUS)
		)
		local spot = spotOf(spa)
		local button = place(spot, map, u, v, roof)
		button.ClipsDescendants = false
		local userId = spa.userId
		if userId then
			face(userId, button)
		else
			picture("Home", button, 0.62, true) -- nobody's spa: a pale house
		end
		if spa.own then
			local ring = button:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if ring then
				ring.Color = GOLD
				ring.Thickness = 5
			end
			-- a small house at the corner: this one is home
			local badge = Instance.new("Frame")
			badge.Name = "HomeMark"
			badge.BackgroundColor3 = Kit.WHITE
			badge.AnchorPoint = Vector2.new(0.5, 0.5)
			badge.Position = UDim2.fromScale(0.85, 0.85)
			badge.Size = UDim2.fromScale(0.42, 0.42)
			badge.ZIndex = button.ZIndex + 2
			Kit.corner(badge, UDim.new(0.5, 0))
			Kit.stroke(badge, 2)
			badge.Parent = button
			picture("Home", badge, 0.78)
		end
		button:SetAttribute("Says", if spa.own then "Your spa" else `Spa {spa.slot}`)
		button.Activated:Connect(function()
			picked = if picked == spot then nil else spot
			redraw()
		end)
	end

	local pin = math.max(tap, math.floor(side * PIN_SHARE))
	for index, station in TownMapRules.STATIONS do
		local u, v = TownMapRules.mapPoint(
			TownMapRules.ringPoint(TownMapRules.stationAngle(index), TownMapRules.PIN_RADIUS)
		)
		local button = place(station, map, u, v, pin)
		picture(`TownPin{station}`, button, 0.86)
		button:SetAttribute("Says", station)
		if news[station] then
			local dot = Instance.new("Frame")
			dot.Name = "New"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.new(1, -4, 0, 4)
			dot.Size = UDim2.fromOffset(18, 18)
			dot.BackgroundColor3 = ALERT_RED
			dot.ZIndex = button.ZIndex + 3
			Kit.corner(dot, UDim.new(0.5, 0))
			Kit.stroke(dot, 3)
			dot.Parent = button
		end
		button.Activated:Connect(function()
			picked = if picked == station then nil else station
			redraw()
		end)
	end

	drawPick(map, side, tap)
end

local function redrawHome()
	local b = homeButton
	if b == nil then
		return
	end
	b.Visible = homeShown
	if not homeShown then
		return
	end
	local scale = Kit.screenScale()
	local height = math.max(HOME_MIN, math.floor(HOME_HEIGHT * scale + 0.5))
	b.Size = UDim2.fromOffset(height, height)
	local up = HOME_BOTTOM + (if carrying then HOME_RAISE else 0)
	b.Position = UDim2.new(0.5, 0, 1, -math.floor(up * scale + 0.5))
	b.BackgroundTransparency = if carrying then DIM else 0
	b.AutoButtonColor = not carrying
	local mark = b:FindFirstChild("Mark")
	if mark and mark:IsA("Frame") then
		local drawn = Icons.draw(if carrying then CARRY_ICON else "Home", mark :: Frame, carrying)
		drawn.ZIndex = 2
	end
	b:SetAttribute("Says", if carrying then "Put the cat down first" else TownMapCard.HOME_SAYS)
end

function TownMapCard.setSpas(list: { Spa })
	spas = list
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function TownMapCard.setTop(rows: { Top })
	tops = rows
	local p = parts
	if p and p.window.layer.Visible and picked == "Leaderboards" then
		redraw()
	end
end

function TownMapCard.setStall(tiles: { StallTile })
	stallTiles = tiles
	local p = parts
	if p and p.window.layer.Visible and picked == "Stall" then
		redraw()
	end
end

function TownMapCard.setCarrying(on: boolean)
	if carrying == on then
		return
	end
	carrying = on
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
	redrawHome()
end

function TownMapCard.setNew(station: string, on: boolean)
	if (news[station] == true) == on then
		return
	end
	if on then
		news[station] = true
	else
		news[station] = nil
	end
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- Whether any pin has its red dot (the Map button's own "!").
function TownMapCard.anyNew(): boolean
	return next(news) ~= nil
end

function TownMapCard.setHome(shown: boolean)
	if homeShown ~= shown then
		homeShown = shown
		redrawHome()
	end
end

function TownMapCard.onGo(fn: (spot: string) -> ())
	table.insert(goListeners, fn)
end

-- Opens the small card for `spot` (a station, "Home" or "SpaN") as a tap on it does, while the map shows (the UI
-- gate's scene); nil closes it.
function TownMapCard.pick(spot: string?)
	picked = spot
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- Closes the card (after a trip starts).
function TownMapCard.close()
	local p = parts
	if p then
		p.window.layer.Visible = false
	end
end

function TownMapCard.build(root: Instance, playerGui: Instance): Frame
	local window = Window.new(TownMapCard.WINDOW, "Town", "TownMap", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.Parent = window.body
	local map = Instance.new("Frame")
	map.Name = "Map"
	map.LayoutOrder = 1
	map.BackgroundColor3 = Color3.fromHex("BFE6C8") -- the grass, under a picture still loading
	map.ClipsDescendants = true
	Kit.corner(map, UDim.new(0, 18))
	Kit.stroke(map, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	map.Parent = window.body
	parts = { window = window, pad = pad, map = map }
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		picked = nil
		if window.layer.Visible then
			redraw()
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownMapRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(TownMapRules.FLAG) then
				window.layer.Visible = false
				TownMapCard.setHome(false)
			end
		end)

	-- the Home button: a round house at the bottom middle while the player is away from their spa
	local gui = Instance.new("ScreenGui")
	gui.Name = "HomeBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4 -- under the Drop button's bar (5)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local b = Instance.new("TextButton")
	b.Name = "Home"
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Selectable = true
	b.Visible = false
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Kit.WHITE, Kit.CREAM)
	g.Parent = b
	Kit.corner(b, UDim.new(0.5, 0))
	Kit.stroke(b, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local mark = Instance.new("Frame")
	mark.Name = "Mark"
	mark.BackgroundTransparency = 1
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Size = UDim2.fromScale(0.72, 0.72)
	mark.Parent = b
	b.Parent = gui
	Motion.press(b)
	b.Activated:Connect(function()
		if homeShown then
			go(TownMapRules.HOME)
		end
	end)
	gui.Parent = playerGui
	homeButton = b

	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			local p = parts
			if p and p.window.layer.Visible then
				redraw()
			end
			redrawHome()
		end)
	end
	redraw()
	redrawHome()
	return window.layer
end

return TownMapCard
