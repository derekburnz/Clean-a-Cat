--!strict
-- TownMapCard: the town map (switch townMap with townRing, issue 2047; Design-Agent's town-map spec). Opened from the
-- Map button in the side column's More tray, never by itself.
--
--   TownMapCard.build(root, playerGui)    makes the window once and returns its layer ("TownMap"), and the Home
--                                         button in its own layer
--   TownMapCard.setSpas(spas)             the six roofs: each slot's owner (a user id, nil when nobody has it) and
--                                         which is the player's own
--   TownMapCard.setCarrying(on)           while a cat is carried, Go is dimmed and the Home button is hidden
--   TownMapCard.setNew(station, on)       a small red dot on that station's pin (only for something new)
--   TownMapCard.setHome(shown)            the Home button at the bottom middle, while the player is away (with
--                                         homeFar, issue 3767: a pill with the house and the word "Spa", and with
--                                         teleportSpa, issue 4005, "Teleport Spa"); never with homeGone (issue 4763)
--   TownMapCard.setCard(min, max)         where one of Suds's cards stands on screen, nil when gone: with spaClearCard
--                                         (issue 4110) the Home button steps away while the card is on its place
--   TownMapCard.setCovered(on)            a window or the big reward popup is up: with teleportSpa the Home button
--                                         steps away at once, not at the controller's next look
--   TownMapCard.onGo(fn)                  fn(spot) when Go or Home is pressed: a TownMapRules spot
--   TownMapCard.pick(spot)                opens that place's small card as a tap does (the UI gate)
--
-- Pictures only: a top down picture of the ring, the six spa roofs with their owners' faces (the player's own with a
-- gold ring and a house), and a pin for each station that stands (issue 2403) in the gaps. A tap on a pin or a roof opens a small card over the
-- fountain with that place's picture and a big Go button with a paw; a tap on the map closes it. UI never fires
-- remotes: TownMapController sends TownTravel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local PreloadRules = require(Shared:WaitForChild("PreloadRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Window = require(script.Parent:WaitForChild("Window"))

local TownMapCard = {}

TownMapCard.WINDOW = TownMapRules.WINDOW
TownMapCard.HOME_SAYS = "Go home to your spa"

export type Spa = { slot: number, userId: number?, own: boolean }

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
-- (issue 2557, Derek 2026-12-09: "The random crate that's half outlined that appears in the bottom middle of my screen
-- is still there ... Remove it. Should not be in the game.") No crate picture as a carry sign: while a cat is carried
-- the Home button is hidden (the Drop pill has the bottom middle) and Go keeps its own picture, dimmed.
local HOME_HEIGHT, HOME_MIN = 64, 48 -- design px, real px floor (DropButton's)
local HOME_BOTTOM = 18 -- design px above the bottom edge
-- (homeFar, issue 3767) the Spa pill in the round button's place: the house picture and the word, as the Drop pill
local SPA_HEIGHT = 52 -- design px
local SPA_TEXT = 24 -- design px

-- (phoneFill, issue 3239: the map alone was 32 to 43% of a phone's free width) on a phone the places stand beside
-- the map too, as big round buttons: home first, then each stand. A tap picks the place as its pin does.
local PLACE_COLUMNS = 3
local PLACE_GAP = 10 -- design px between two place buttons, and between the map and them
local PLACE_MAX = 104 -- design px: a place button's side at most
local PLACE_TOP = 18 -- design px kept clear above the places: the window's X, tucked into the card's corner

local SIZES = {
	full = { side = 520, band = 72, title = 34, badge = 96, pad = 14 },
	short = { side = 360, band = 56, title = 28, badge = 80, pad = 6 },
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: any,
	pad: UIPadding,
	map: Frame,
	stack: UIListLayout,
	places: Frame,
	placesGrid: UIGridLayout,
}

local parts: Parts? = nil
local spas: { Spa } = {}
local carrying = false
local news: { [string]: boolean } = {}
local picked: string? = nil -- the place whose small card is open: a station, "Home" or "SpaN"
local goListeners: { (spot: string) -> () } = {}
local homeButton: TextButton? = nil
local spaButton: TextButton? = nil -- (homeFar) the Spa pill
local spaLabel: TextLabel? = nil
local homeShown = false
local homeCovered = false -- (teleportSpa) a window or the big reward popup is up
local homeGui: ScreenGui? = nil
local cardMin: Vector2? = nil -- (spaClearCard, issue 4110) where one of Suds's cards stands on screen now
local cardMax: Vector2? = nil

local function screenDesign(scale: number): Vector2
	local camera = Workspace.CurrentCamera
	local real = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return real / scale
end

local function go(spot: string)
	if carrying then
		return -- a cat is never dropped in the square; the dimmed Go says so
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
	image.Image = PreloadRules.face(userId) -- the same address UI/Preload fetches ahead (windowPreload, issue 3649)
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

-- The small card over the fountain for `spot`: its picture and Go (dimmed while a cat is carried).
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

	local goButton = Window.button("Go", "", card, GO_TOP, GO_BOTTOM)
	goButton.LayoutOrder = 2
	goButton.Size = UDim2.fromOffset(width - 16, math.max(tap, 56))
	goButton.ZIndex = 8
	goButton:SetAttribute("Says", if spot == TownMapRules.HOME then "Go home" else "Go there")
	goButton.AutoButtonColor = not carrying
	-- a paw for go (the house for home); with a cat in arms the same picture, dimmed (issue 2557: no crate)
	local icon = if spot == TownMapRules.HOME then "Home" else PawLess.icon("go")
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

-- (phoneFill) The places beside the map: the player's own spa, then each stand that stands now, `tile` design px.
local function drawPlaces(panel: Frame, tile: number)
	local order = 0
	local function add(spot: string, says: string, draw: (button: TextButton) -> ())
		order += 1
		local button = place(`Place_{spot}`, panel, 0, 0, tile)
		button.AnchorPoint = Vector2.zero
		button.LayoutOrder = order
		button:SetAttribute("Says", says)
		draw(button)
		if picked == spot then
			local ring = button:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if ring then
				ring.Color = GOLD
				ring.Thickness = 5
			end
		end
		button.Activated:Connect(function()
			picked = if picked == spot then nil else spot
			redraw()
		end)
	end
	for _, spa in spas do
		if spa.own then
			add(TownMapRules.HOME, "Your spa", function(button)
				picture("Home", button, 0.7)
			end)
		end
	end
	for _, station in TownMapRules.STATIONS do
		if TownMapRules.shown(station, LiveFlags.isOn) then
			add(station, station, function(button)
				picture(`TownPin{station}`, button, 0.86)
				if news[station] then
					local dot = Instance.new("Frame")
					dot.Name = "New"
					dot.AnchorPoint = Vector2.new(0.5, 0.5)
					dot.Position = UDim2.new(1, -12, 0, 12) -- on the round button's rim
					dot.Size = UDim2.fromOffset(18, 18)
					dot.BackgroundColor3 = ALERT_RED
					dot.ZIndex = button.ZIndex + 3
					Kit.corner(dot, UDim.new(0.5, 0))
					Kit.stroke(dot, 3)
					dot.Parent = button
				end
			end)
		end
	end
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
	-- (phoneFill, issue 3239) on a phone the places stand beside the map as big buttons, three to a line
	local _, phone = Window.phoneWidth(p.window, side)
	local placeCount = 0
	for _, station in TownMapRules.STATIONS do
		if TownMapRules.shown(station, LiveFlags.isOn) then
			placeCount += 1
		end
	end
	for _, spa in spas do
		if spa.own then
			placeCount += 1
		end
	end
	local placeRows = math.max(1, math.ceil(placeCount / PLACE_COLUMNS))
	local tile = math.max(
		tap,
		math.min(
			PLACE_MAX,
			math.floor((side - (PLACE_COLUMNS - 1) * PLACE_GAP) / PLACE_COLUMNS),
			math.floor((side - PLACE_TOP - (placeRows - 1) * PLACE_GAP) / placeRows)
		)
	)
	local placesWide = PLACE_COLUMNS * tile + (PLACE_COLUMNS - 1) * PLACE_GAP
	Window.fit(
		p.window,
		side + 2 * s.pad + (if phone then PLACE_GAP + placesWide else 0),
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
	for _, child in p.places:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	p.places.Visible = phone
	p.stack.FillDirection = if phone
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	p.stack.Padding = UDim.new(0, if phone then PLACE_GAP else 0)
	if phone then
		p.places.Size = UDim2.fromOffset(placesWide, side)
		p.placesGrid.CellSize = UDim2.fromOffset(tile, tile)
		drawPlaces(p.places, tile)
	end
	-- the town picture, cropped to the ring
	local back = Instance.new("Frame")
	back.Name = "Picture"
	back.BackgroundTransparency = 1
	back.Size = UDim2.fromScale(1, 1)
	back.ZIndex = 1
	back.Parent = map
	-- (issue 2403) the snowy town's picture while the winter town stands, once it has one
	local winterName =
		TownMapRules.picture(Workspace:GetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE) == true)
	local winterImage = Icons.IMAGES[winterName]
	local pictureName = if winterImage ~= nil and winterImage ~= ""
		then winterName
		else TownMapRules.PICTURE
	local drawn = Icons.draw(pictureName, back)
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
		-- (issue 2403) only the stands that stand now get a pin
		if not TownMapRules.shown(station, LiveFlags.isOn) then
			continue
		end
		-- (stationLayout, issue 2567) a moved station's pin follows it; (standsAside, issue 3307) beside the
		-- Stall again the mailbox's pin is its own inner one
		local u, v = TownMapRules.mapPoint(TownMapRules.pinPoint(
			index,
			LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
				and not LiveFlags.isOn(TownPropRules.ASIDE_FLAG),
			-- (ringFront, issue 3527) the mailbox's pin goes with it to the Ideas Board
			LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
				and LiveFlags.isOn(TownPropRules.FRONT_FLAG)
		))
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

-- (spaClearCard, issue 4110) Whether one of Suds's cards stands where the Home button would be: the pill (`pill`) or
-- the round button, placed as redrawSpa and redrawHome place them.
local function underCard(pill: boolean): boolean
	local low, high, gui = cardMin, cardMax, homeGui
	if low == nil or high == nil or gui == nil or not LiveFlags.isOn(TownMapRules.CARD_FLAG) then
		return false
	end
	local scale = Kit.screenScale()
	local height =
		math.max(HOME_MIN, math.floor((if pill then SPA_HEIGHT else HOME_HEIGHT) * scale + 0.5))
	local width = height
	if pill then
		local b = spaButton
		width = math.max(height * TownMapRules.PILL_WIDE, if b then b.AbsoluteSize.X else 0)
	end
	local foot = gui.AbsolutePosition
		+ Vector2.new(
			gui.AbsoluteSize.X / 2,
			gui.AbsoluteSize.Y - math.floor(HOME_BOTTOM * scale + 0.5)
		)
	return TownMapRules.cardOver(
		foot - Vector2.new(width / 2, height),
		foot + Vector2.new(width / 2, 0),
		low,
		high
	)
end

-- (homeFar, issue 3767) The Spa pill: shown in the round button's place while the switch is on.
local function redrawSpa(shownNow: boolean)
	local b, l = spaButton, spaLabel
	if b == nil or l == nil then
		return
	end
	b.Visible = shownNow
	if not shownNow then
		return
	end
	local scale = Kit.screenScale()
	local height = math.max(HOME_MIN, math.floor(SPA_HEIGHT * scale + 0.5))
	b.Size = UDim2.fromOffset(0, height)
	b.Position = UDim2.new(0.5, 0, 1, -math.floor(HOME_BOTTOM * scale + 0.5))
	l.TextSize = math.floor(SPA_TEXT * scale + 0.5)
	l.Text = TownMapRules.homeWord(LiveFlags.isOn(TownMapRules.TELEPORT_FLAG))
end

local function redrawHome()
	local b = homeButton
	if b == nil then
		return
	end
	-- (issue 2557) hidden while a cat is carried, and (teleportSpa, issue 4005) while a menu is open
	local shownNow = TownMapRules.homeShows(
		homeShown,
		carrying,
		homeCovered,
		LiveFlags.isOn(TownMapRules.TELEPORT_FLAG),
		LiveFlags.isOn(TownMapRules.GONE_FLAG) -- (issue 4763) the button is taken away
	)
	local pill = LiveFlags.isOn(TownMapRules.FAR_FLAG)
	shownNow = shownNow and not underCard(pill) -- (spaClearCard, issue 4110) never on one of Suds's cards
	redrawSpa(shownNow and pill)
	b.Visible = shownNow and not pill
	if not b.Visible then
		return
	end
	local scale = Kit.screenScale()
	local height = math.max(HOME_MIN, math.floor(HOME_HEIGHT * scale + 0.5))
	b.Size = UDim2.fromOffset(height, height)
	b.Position = UDim2.new(0.5, 0, 1, -math.floor(HOME_BOTTOM * scale + 0.5))
	b.BackgroundTransparency = 0
	b.AutoButtonColor = true
	local mark = b:FindFirstChild("Mark")
	if mark and mark:IsA("Frame") then
		local drawn = Icons.draw("Home", mark :: Frame)
		drawn.ZIndex = 2
	end
	b:SetAttribute("Says", TownMapCard.HOME_SAYS)
end

function TownMapCard.setSpas(list: { Spa })
	spas = list
	local p = parts
	if p and p.window.layer.Visible then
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

-- Whether any pin has its red dot (the Map button's own "!"): only a pin that shows (issue 2403).
function TownMapCard.anyNew(): boolean
	for station in news do
		if TownMapRules.shown(station, LiveFlags.isOn) then
			return true
		end
	end
	return false
end

function TownMapCard.setHome(shown: boolean)
	if homeShown ~= shown then
		homeShown = shown
		redrawHome()
	end
end

function TownMapCard.setCovered(on: boolean)
	if homeCovered ~= on then
		homeCovered = on
		redrawHome()
	end
end

-- (spaClearCard, issue 4110) Where one of Suds's cards stands on screen (SudsBubble.onPlaced), nil once it is gone.
function TownMapCard.setCard(min: Vector2?, max: Vector2?)
	cardMin, cardMax = min, max
	if LiveFlags.isOn(TownMapRules.CARD_FLAG) then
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
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	stack.Parent = window.body
	local map = Instance.new("Frame")
	map.Name = "Map"
	map.LayoutOrder = 1
	map.BackgroundColor3 = Color3.fromHex("BFE6C8") -- the grass, under a picture still loading
	map.ClipsDescendants = true
	Kit.corner(map, UDim.new(0, 18))
	Kit.stroke(map, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	map.Parent = window.body
	-- (phoneFill) the places beside the map on a phone
	local places = Instance.new("Frame")
	places.Name = "Places"
	places.LayoutOrder = 2
	places.BackgroundTransparency = 1
	places.Visible = false
	places.Parent = window.body
	local placesGrid = Instance.new("UIGridLayout")
	placesGrid.CellPadding = UDim2.fromOffset(PLACE_GAP, PLACE_GAP)
	placesGrid.FillDirectionMaxCells = PLACE_COLUMNS
	placesGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	placesGrid.VerticalAlignment = Enum.VerticalAlignment.Bottom -- clear of the X at the top right
	placesGrid.SortOrder = Enum.SortOrder.LayoutOrder
	placesGrid.Parent = places
	parts = {
		window = window,
		pad = pad,
		map = map,
		stack = stack,
		places = places,
		placesGrid = placesGrid,
	}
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
	-- (homeFar, issue 3767) the Spa pill: house picture and the word, a tap goes home as the round button does
	local spa = Instance.new("TextButton")
	spa.Name = "HomeSpa"
	spa.Text = ""
	spa.AutoButtonColor = true
	spa.BackgroundColor3 = Kit.WHITE
	spa.AnchorPoint = Vector2.new(0.5, 1)
	spa.AutomaticSize = Enum.AutomaticSize.X
	spa.Selectable = true
	spa.Visible = false
	spa:SetAttribute("Says", TownMapCard.HOME_SAYS)
	local spaShade = Instance.new("UIGradient")
	spaShade.Rotation = 90
	spaShade.Color = ColorSequence.new(Kit.WHITE, Kit.CREAM)
	spaShade.Parent = spa
	Kit.corner(spa, UDim.new(1, 0))
	Kit.stroke(spa, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local spaPad = Instance.new("UIPadding")
	spaPad.PaddingLeft = UDim.new(0, 8)
	spaPad.PaddingRight = UDim.new(0, 18)
	spaPad.PaddingTop = UDim.new(0, 4)
	spaPad.PaddingBottom = UDim.new(0, 4)
	spaPad.Parent = spa
	local spaList = Instance.new("UIListLayout")
	spaList.FillDirection = Enum.FillDirection.Horizontal
	spaList.VerticalAlignment = Enum.VerticalAlignment.Center
	spaList.SortOrder = Enum.SortOrder.LayoutOrder
	spaList.Padding = UDim.new(0, 6)
	spaList.Parent = spa
	local spaPic = Instance.new("Frame")
	spaPic.Name = "Pic"
	spaPic.BackgroundTransparency = 1
	spaPic.Size = UDim2.fromScale(1, 1) -- square: both sides follow the pill's height
	spaPic.SizeConstraint = Enum.SizeConstraint.RelativeYY
	spaPic.LayoutOrder = 1
	spaPic.Parent = spa
	Icons.draw("Home", spaPic)
	local spaWord = Instance.new("TextLabel")
	spaWord.Name = "Label"
	spaWord.LayoutOrder = 2
	spaWord.BackgroundTransparency = 1
	spaWord.Font = Kit.FONT
	spaWord.Text = TownMapRules.SPA_WORD
	spaWord.TextColor3 = Kit.INK
	spaWord.AutomaticSize = Enum.AutomaticSize.X
	spaWord.Size = UDim2.fromScale(0, 1)
	spaWord.Parent = spa
	spa.Parent = gui
	Motion.press(spa)
	spa.Activated:Connect(function()
		if homeShown then
			go(TownMapRules.HOME)
		end
	end)
	spaButton, spaLabel = spa, spaWord
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownMapRules.FAR_FLAG)
		:Connect(redrawHome)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownMapRules.TELEPORT_FLAG)
		:Connect(redrawHome)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownMapRules.CARD_FLAG)
		:Connect(redrawHome)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TownMapRules.GONE_FLAG)
		:Connect(redrawHome)

	gui.Parent = playerGui
	homeButton = b
	homeGui = gui

	Window.onTextSize(window.layer, function()
		redraw()
	end)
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
