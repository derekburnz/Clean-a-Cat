--!strict
-- HotelWindow: the Cat Hotel's front desk card (issue 1051, switch catHotel; Design-Agent's spec for issue 1042, Derek's
-- pick of 2026-11-27: "go with cat Hotel and draft it"). It opens from the desk's prompt, never by itself.
--
--   HotelWindow.build(root)        makes the window once and returns its layer ("Hotel")
--   HotelWindow.set(state, skew)   the server's hotel state (HotelViewRules.clean) and server time minus os.time()
--   HotelWindow.onBook(fn)         fn(room, hours) when a stay is picked
--   HotelWindow.onCollect(fn)      fn(room) for one ready room, fn(nil) for Collect all
--
-- Top: the guest waiting at the desk, its portrait framed in its rarity and "Misty Blue would like a room". Then the
-- three stays as big buttons, each with its true pay for this guest and its gift chances (always shown, since the gift
-- is random). Then the four rooms: free, asleep with the time left (never seconds), ready with its coins (tap to
-- collect) or not built yet (the Build board builds rooms 3 and 4). Then Collect all when any room is ready. No Robux
-- anywhere in the hotel, and nothing counts down in red. UI never fires remotes: HotelController asks the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelViewRules = require(Shared:WaitForChild("HotelViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local HotelPetSwap = require(script.Parent:WaitForChild("HotelPetSwap"))
local HotelRooms = require(script.Parent:WaitForChild("HotelRooms"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local HotelWindow = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local STAY_TOP, STAY_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("F1E6FF")
local OFF = Color3.fromHex("E4DDEC") -- a stay that cannot be booked now, and a room not built yet
local READY = Color3.fromHex("FFE98F") -- a room whose guest is ready to check out
local ASLEEP = Color3.fromHex("DDEBFF")
local PAY_INK = Color3.fromHex("2E7D32") -- coins on white: 5.1 to 1
local SCREEN_MARGIN = 64
local SCROLL_BAR = 6
-- (hotelBig) On a short screen the stay cards show one row and the top of the next, so a child can see there is
-- more to swipe to, and the rooms and Collect all still fit under them.
local STAY_PEEK = 34 -- enough of the next card for its name to show
local STAY_CHROME = 60
local STAY_EDGE = 4 -- room inside the holder for the cards' outline, which its edge would cut off
local LINE_GAP = 3 -- a wrapped line sits this much below the one above it, on top of the text size
local MIN_TAP = 44 -- real px
local TICK_SECONDS = 1 -- the rooms' times change once a minute at most; read each second while open

local SIZES = {
	full = {
		width = 820,
		band = 72,
		title = 34,
		badge = 96,
		pad = 18,
		gap = 12,
		face = 64,
		guest = 26,
		stayH = 112,
		stayLabel = 26,
		stayPay = 22,
		stayBest = 17,
		stayOdds = 15,
		roomH = 78,
		roomName = 20,
		roomLine = 16,
		button = 60,
		text = 24,
		fine = 16,
	},
	short = {
		width = 760,
		band = 56,
		title = 28,
		badge = 80,
		pad = 10,
		gap = 8,
		face = 44,
		guest = 22,
		stayH = 92,
		stayLabel = 22,
		stayPay = 19,
		stayBest = 15,
		stayOdds = 14,
		roomH = 60,
		roomName = 18,
		roomLine = 14,
		button = 50,
		text = 21,
		fine = 0, -- no small print on a short screen
	},
}
type Sizes = typeof(SIZES.full)

type Stay = {
	button: TextButton,
	label: TextLabel,
	pay: TextLabel,
	best: TextLabel, -- (hotelBig) the best reward this length can roll
	odds: TextLabel,
}
type RoomTile = { button: TextButton, name: TextLabel, line: TextLabel }
type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: UIListLayout,
	guestRow: Frame,
	face: Frame,
	swap: HotelPetSwap.Swap,
	guest: TextLabel,
	stayPlain: Frame, -- the three hour stays' row, as it always was
	stayRow: ScrollingFrame, -- (hotelBig) the four cards' holder, which scrolls
	stayPad: UIPadding,
	stayGrid: UIGridLayout,
	stays: { Stay },
	roomRow: Frame,
	rooms: { RoomTile },
	collect: TextButton,
	fine: TextLabel,
}

local parts: Parts? = nil
local state: HotelViewRules.State = HotelViewRules.EMPTY
local skew = 0 -- server time minus os.time()
local drawnGuest = "" -- the guest whose portrait shows
-- the second number is hours with the switch off and minutes with hotelBig on, the same way the server reads it
local bookListeners: { (room: number, length: number) -> () } = {}
local nextPetListeners: { () -> () } = {} -- (hotelPets) the desk's face was tapped
local collectListeners: { (room: number?) -> () } = {}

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

local function list(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

-- (hotelBig) The stay row lays its cards out in a grid, so four cards wrap onto two rows where one row of four
-- would leave each card too narrow to read a chance on one line.
local function grid(parent: Instance, gap: number): UIGridLayout
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellPadding = UDim2.fromOffset(gap, gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = parent
	return layout
end

local function card(name: string, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	Kit.corner(b, UDim.new(0, 16))
	local edge = Kit.stroke(b, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	b.Parent = parent
	return b
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	return width / scale
end

local function screenHeight(scale: number): number
	local camera = Workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else 720
	return height / scale
end

local function now(): number
	return os.time() + skew
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short, tiny = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge, nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad + 4), pad
	p.stack.Padding = UDim.new(0, s.gap)
	local inner = width - 2 * s.pad
	local tap = math.ceil(MIN_TAP / scale)

	-- (switch hotelRooms, issue 1860) the window as pictures: UI/HotelRooms draws the desk and one big card a room in
	-- place of everything below
	local cards = HotelViewRules.roomsOn(LiveFlags.isOn)
	HotelRooms.draw({
		on = cards,
		state = state,
		now = now(),
		inner = inner,
		short = short,
		tiny = tiny,
		tap = tap,
		gap = s.gap,
	})
	p.guestRow.Visible = not cards
	p.roomRow.Visible = not cards
	if cards then
		p.stayPlain.Visible = false
		p.stayRow.Visible = false
		p.collect.Visible = false
		p.fine.Visible = false
		return
	end

	-- the guest at the desk
	local guest = state.guest
	local bookRoom = HotelViewRules.bookRoom(state)
	p.guestRow.Size = UDim2.new(1, 0, 0, s.face)
	p.face.Size = UDim2.fromOffset(s.face, s.face)
	p.face.Visible = guest ~= nil and bookRoom ~= nil
	local key = if guest then `{guest.kind}/{guest.rarity}` else ""
	if guest and key ~= drawnGuest then
		drawnGuest = key
		Portraits.draw(guest.kind, guest.rarity, p.face)
	end
	HotelPetSwap.set(p.swap, HotelViewRules.canStepPet(state), math.max(s.face, tap))
	p.guest.TextSize = s.guest
	p.guest.Size = UDim2.new(1, -(s.face + 12), 1, 0)
	p.guest.Text = HotelViewRules.guestLine(state)

	-- the three stays
	-- (hotelBig) four lengths in minutes, each with its own reward list, instead of the three hour stays
	local big = HotelRules.bigHere(LiveFlags.isOn)
	-- the best line repeats the list's first entry, so a short screen keeps the list and drops the line
	local showBest = big and s.fine > 0
	local options = HotelViewRules.options(guest, big, HotelRules.typesHere(LiveFlags.isOn))
	-- a big card is as tall as its longest list needs, so no chance is cut off and no card is taller than it has to
	-- be: the length, the coins, the best line, then one line a chance, plus the card's own padding and gaps
	local stayH = math.max(s.stayH, tap)
	if big then
		local lines = 0
		for _, option in options do
			local rolls = option.rolls
			lines = math.max(lines, if rolls then #rolls else 0)
		end
		stayH = math.max(
			s.stayLabel
				+ 4
				+ s.stayPay
				+ 4
				+ (if showBest then s.stayBest + 4 else 0)
				+ (s.stayOdds + LINE_GAP) * lines
				+ 4
				+ 12
				+ 6,
			tap
		)
	end
	-- two cards a row with the four lengths, on every screen: four across leaves no card wide enough to read
	-- "3 spa supplies 10%" on one line, even on a desktop, and a wrapped chance runs over the one under it
	local across = if big then 2 else math.max(#options, 1)
	across = math.min(across, math.max(#options, 1))
	local down = math.ceil(math.max(#options, 1) / across)
	-- the holder's own edge is only there for cards that can scroll under it; the three hour stays never do, and
	-- 8 px of it pushed Collect all off a phone
	-- the holder keeps this much room around its cards, or its edge cuts their outline
	local edge = STAY_EDGE
	p.stayPlain.Visible = not big
	p.stayRow.Visible = big
	local holder: Instance = if big then p.stayRow else p.stayPlain
	p.stayPlain.Size = UDim2.new(1, 0, 0, stayH)
	local plainW = math.floor((inner - (#options - 1) * 10) / math.max(#options, 1))
	local pad = UDim.new(0, edge)
	p.stayPad.PaddingLeft, p.stayPad.PaddingRight = pad, pad
	p.stayPad.PaddingTop, p.stayPad.PaddingBottom = pad, pad
	local tall = down * stayH + (down - 1) * 10 + 2 * edge
	-- the cards scroll only when they do not fit: on a short screen the rooms and Collect all stay on the screen
	-- what the window needs under the stays: the band, the padding, the guest, the rooms, Collect all and the gaps
	local others = s.band
		+ 2 * s.pad
		+ 4
		+ math.max(s.face, s.guest)
		+ math.max(s.roomH, tap)
		+ math.max(s.button, tap)
		+ (if s.fine > 0 then s.fine + 6 else 0)
		+ 4 * s.gap
	-- STAY_CHROME: what the sum above does not see, the card's own outline, the badge over the band and the shift
	-- under the top bar. Found by the gate, not worked out: Collect all stood 13.4 px past a small phone's edge with
	-- none of it and 5 px past the smallest phone's with 28.
	local spare = screenHeight(scale) - SCREEN_MARGIN - STAY_CHROME - others
	-- when the cards do not all fit, the cut is always the same: one row and the next card's name under it, so it
	-- reads as "there is more here" and not as a card that lost its bottom half. A screen too short even for that
	-- cuts where it must, and the cards still scroll.
	local cut = stayH + 10 + STAY_PEEK + 2 * edge
	-- never less than a finger needs, and never asked to be more than the three hour row was, which fits everywhere
	-- (a strip a few px under a finger's height is still easy to swipe, and it keeps Collect all on a small phone)
	local least = math.min(tall, tap, s.stayH + 2 * edge)
	least = math.min(least, math.max(spare, least * 0.8))
	local room = if down > 1 and tall > spare
		then math.clamp(math.min(cut, tall), least, math.max(spare, least))
		else tall
	local bar = if room < tall then SCROLL_BAR else 0
	local stayW = math.floor((inner - bar - 2 * edge - (across - 1) * 10) / across)
	p.stayGrid.CellSize = UDim2.fromOffset(stayW, stayH)
	p.stayRow.CanvasSize = UDim2.fromOffset(0, tall)
	p.stayRow.ScrollingEnabled = room < tall
	p.stayRow.Size = UDim2.new(1, 0, 0, room)
	for index, stay in p.stays do
		local option = options[index]
		stay.button.Visible = option ~= nil
		if stay.button.Parent ~= holder then
			stay.button.Parent = holder
		end
		if option then
			local can = bookRoom ~= nil
			-- the grid sizes the big cards; the plain row's cards size themselves, as they always did
			stay.button.Size = UDim2.fromOffset(plainW, stayH)
			stay.button.BackgroundColor3 = if can then Kit.WHITE else OFF
			stay.button.AutoButtonColor = can
			stay.button.Active = can
			local fill = stay.button:FindFirstChildOfClass("UIGradient") :: UIGradient?
			if fill then
				fill.Enabled = can
			end
			stay.label.TextSize = s.stayLabel
			stay.label.Size = UDim2.new(1, 0, 0, s.stayLabel + 4)
			stay.label.Text = option.label
			stay.pay.TextSize = s.stayPay
			stay.pay.Size = UDim2.new(1, 0, 0, s.stayPay + 4)
			stay.pay.Text = `{option.pay} coins`
			-- the best thing this length can bring, then every chance it has: the odds always show, because the
			-- reward is random (rule 9's spirit, and the hotel never costs Robux)
			local best = if showBest then option.best else nil
			stay.best.Visible = best ~= nil
			stay.best.TextSize = s.stayBest
			stay.best.Size = UDim2.new(1, 0, 0, if best then s.stayBest + 4 else 0)
			stay.best.Text = if best then `Best: {best}` else ""
			local rolls = option.rolls
			stay.odds.TextSize = s.stayOdds
			local lines = if rolls then #rolls else 2
			local step = s.stayOdds + (if rolls then LINE_GAP else 0)
			stay.odds.Size = UDim2.new(1, 0, 0, step * lines + 4)
			stay.odds.Text = if rolls then HotelViewRules.rollLines(rolls) else option.chances
		end
	end

	-- the four rooms
	local rooms = HotelViewRules.rooms(state, now(), big)
	local roomW = math.floor((inner - 3 * 10) / 4)
	p.roomRow.Size = UDim2.new(1, 0, 0, math.max(s.roomH, tap))
	for index, tile in p.rooms do
		local room = rooms[index]
		tile.button.Size = UDim2.fromOffset(roomW, math.max(s.roomH, tap))
		tile.button.BackgroundColor3 = if room.status == "ready"
			then READY
			elseif room.status == "asleep" then ASLEEP
			elseif room.status == "locked" then OFF
			else Kit.WHITE
		local ready = room.status == "ready"
		tile.button.AutoButtonColor = ready
		tile.button.Active = ready
		tile.name.TextSize = s.roomName
		tile.name.Size = UDim2.new(1, 0, 0, s.roomName + 4)
		tile.name.Text = if room.kind then CatRules.displayName(room.kind) else `Room {room.room}`
		tile.line.TextSize = s.roomLine
		tile.line.Size = UDim2.new(1, 0, 0, s.roomLine * 2 + 4)
		tile.line.Text = room.line
	end

	-- Collect all
	local collect = HotelViewRules.collectText(state, now(), big)
	p.collect.Visible = collect ~= nil
	p.collect.Text = collect or ""
	p.collect.TextSize = s.text
	p.collect.Size = UDim2.new(1, 0, 0, math.max(s.button, tap))

	p.fine.Visible = s.fine > 0
	p.fine.Text = if big then HotelViewRules.FINE_BIG else HotelViewRules.FINE
	p.fine.TextSize = math.max(s.fine, 14)
	p.fine.Size = UDim2.new(1, 0, 0, s.fine + 6)
end

function HotelWindow.set(newState: HotelViewRules.State, newSkew: number)
	state, skew = newState, newSkew
	local p = parts
	if p and p.window.layer.Visible then
		if not state.open then
			p.window.layer.Visible = false
			return
		end
		redraw()
	end
end

function HotelWindow.onBook(fn: (room: number, length: number) -> ())
	table.insert(bookListeners, fn)
end

function HotelWindow.onCollect(fn: (room: number?) -> ())
	table.insert(collectListeners, fn)
end

-- (hotelPets) fn() when the desk's face is tapped to see the next spare pet.
function HotelWindow.onNextPet(fn: () -> ())
	table.insert(nextPetListeners, fn)
end

local function nextPet()
	for _, listener in nextPetListeners do
		task.spawn(listener)
	end
end

local function collect(room: number?)
	for _, listener in collectListeners do
		task.spawn(listener, room)
	end
end

function HotelWindow.build(root: Instance): Frame
	local window = Window.new(HotelViewRules.WINDOW, HotelViewRules.TITLE, "Hotel", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = list(window.body, false, 12)
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- the guest at the desk
	local guestRow = frame("Guest", window.body)
	guestRow.LayoutOrder = 1
	local guestList = list(guestRow, true, 12)
	guestList.VerticalAlignment = Enum.VerticalAlignment.Center
	local face = frame("Face", guestRow)
	face.LayoutOrder = 1
	local swap = HotelPetSwap.make(face, nextPet)
	local guest = words("Line", guestRow, 26)
	guest.LayoutOrder = 2
	guest.TextXAlignment = Enum.TextXAlignment.Left
	guest.TextWrapped = true

	-- the three stays
	-- the three hour stays keep the plain row they always had: with the switch off nothing about it changes
	local stayPlain = frame("StaysPlain", window.body)
	stayPlain.LayoutOrder = 2
	list(stayPlain, true, 10)
	-- (hotelBig) the stays scroll when four cards with their chance lists are taller than the screen leaves room
	-- for. On a tall screen the holder is as tall as its cards, so no bar shows and nothing moves.
	local stayRow = Instance.new("ScrollingFrame")
	stayRow.Name = "Stays"
	stayRow.LayoutOrder = 2
	stayRow.BackgroundTransparency = 1
	stayRow.BorderSizePixel = 0
	stayRow.ScrollingDirection = Enum.ScrollingDirection.Y
	stayRow.ScrollBarThickness = SCROLL_BAR
	stayRow.ScrollBarImageColor3 = Kit.LINE_STRONG
	stayRow.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	stayRow.Parent = window.body
	-- the cards' own outline would be cut by the holder's edge without this room around them
	local stayPad = Instance.new("UIPadding")
	stayPad.PaddingLeft, stayPad.PaddingRight = UDim.new(0, STAY_EDGE), UDim.new(0, STAY_EDGE)
	stayPad.PaddingTop, stayPad.PaddingBottom = UDim.new(0, STAY_EDGE), UDim.new(0, STAY_EDGE)
	stayPad.Parent = stayRow
	local stayGrid = grid(stayRow, 10)
	local stays: { Stay } = {}
	-- (hotelBig) four cards are made, and the three hour stays hide the fourth with the switch off
	for index = 1, math.max(#HotelRules.HOURS, #HotelRules.MINUTES) do
		local button = card(`Stay{index}`, stayRow)
		button.LayoutOrder = index
		local fill = Instance.new("UIGradient")
		fill.Rotation = 90
		fill.Color = ColorSequence.new(STAY_TOP, STAY_BOTTOM)
		fill.Parent = button
		local inside = Instance.new("UIPadding")
		inside.PaddingLeft, inside.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
		inside.PaddingTop, inside.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
		inside.Parent = button
		local column = list(button, false, 2)
		column.HorizontalAlignment = Enum.HorizontalAlignment.Center
		local label = words("Hours", button, 26)
		label.LayoutOrder = 1
		local pay = words("Pay", button, 22)
		pay.LayoutOrder = 2
		pay.TextColor3 = PAY_INK
		local best = words("Best", button, 17)
		best.LayoutOrder = 3
		best.TextWrapped = true
		local odds = words("Odds", button, 15)
		odds.LayoutOrder = 4
		odds.FontFace = Kit.BODY_FACE
		odds.TextWrapped = true
		button.Activated:Connect(function()
			local room = HotelViewRules.bookRoom(state)
			local option = HotelViewRules.options(
				state.guest,
				HotelRules.bigHere(LiveFlags.isOn),
				HotelRules.typesHere(LiveFlags.isOn)
			)[index]
			if room == nil or option == nil then
				return
			end
			window.layer.Visible = false
			for _, listener in bookListeners do
				task.spawn(listener, room, option.minutes or option.hours)
			end
		end)
		table.insert(stays, { button = button, label = label, pay = pay, best = best, odds = odds })
	end

	-- the four rooms
	local roomRow = frame("Rooms", window.body)
	roomRow.LayoutOrder = 3
	list(roomRow, true, 10)
	local rooms: { RoomTile } = {}
	for room = 1, HotelRules.MAX_ROOMS do
		local button = card(`Room{room}`, roomRow)
		button.LayoutOrder = room
		local inside = Instance.new("UIPadding")
		inside.PaddingLeft, inside.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
		inside.PaddingTop = UDim.new(0, 4)
		inside.Parent = button
		local column = list(button, false, 0)
		column.HorizontalAlignment = Enum.HorizontalAlignment.Center
		local name = words("Name", button, 20)
		name.LayoutOrder = 1
		Kit.shrinkToFit(name, 20)
		local line = words("Line", button, 16)
		line.LayoutOrder = 2
		line.FontFace = Kit.BODY_FACE
		line.TextWrapped = true
		button.Activated:Connect(function()
			local rows = HotelViewRules.rooms(state, now(), HotelRules.bigHere(LiveFlags.isOn))
			if rows[room] and rows[room].status == "ready" then
				collect(room)
			end
		end)
		table.insert(rooms, { button = button, name = name, line = line })
	end

	-- (hotelRooms) the picture cards, hidden until the switch is on
	HotelRooms.build(window.body, {
		book = function(minutes: number)
			local room = HotelViewRules.bookRoom(state)
			if room == nil then
				return
			end
			window.layer.Visible = false
			for _, listener in bookListeners do
				task.spawn(listener, room, minutes)
			end
		end,
		collect = collect,
		nextPet = nextPet,
	})

	local collectAll = Window.button("Collect", "", window.body, GREEN_TOP, GREEN_BOTTOM)
	collectAll.LayoutOrder = 4
	collectAll.Visible = false
	collectAll.Activated:Connect(function()
		collect(nil)
	end)

	local fine = words("Fine", window.body, 16)
	fine.LayoutOrder = 5
	fine.FontFace = Kit.BODY_FACE
	fine.TextColor3 = Kit.INK_SOFT
	fine.Text = HotelViewRules.FINE

	parts = {
		window = window,
		pad = pad,
		stack = stack,
		guestRow = guestRow,
		face = face,
		swap = swap,
		guest = guest,
		stayPlain = stayPlain,
		stayRow = stayRow,
		stayPad = stayPad,
		stayGrid = stayGrid,
		stays = stays,
		roomRow = roomRow,
		rooms = rooms,
		collect = collectAll,
		fine = fine,
	}
	local opens = 0
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.layer.Visible then
			HotelRooms.closed() -- the chance lists never stay open for the next visit
		end
		if window.layer.Visible then
			redraw()
			-- (issue 4031) one loop per open: a window shut and opened again inside a tick (a tab tap away and back)
			-- found the old loop still going and started another, and each of them drew the window again every second
			opens += 1
			local own = opens
			task.spawn(function()
				while window.layer.Visible and own == opens do
					task.wait(TICK_SECONDS)
					if window.layer.Visible and own == opens then
						redraw()
					end
				end
			end)
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return HotelWindow
