--!strict
-- HotelRooms: the Cat Hotel window as pictures (switch hotelRooms, issue 1860; Derek on dev, 2026-12-06: "the rooms in
-- the cat menu are shown pretty poorly make it way more obvious"; Design-Agent's window in
-- docs/design/clean-a-cat/features/cat-hotel-2.md). It draws inside UI/HotelWindow's body in place of the stay cards
-- and the small room tiles, where the bigger hotel is (HotelViewRules.roomsOn).
--
--   HotelRooms.build(body, hooks)   makes it once; hooks.book(minutes) and hooks.collect(room or nil)
--   HotelRooms.draw(view)           draws the state, or hides itself with view.on false
--   HotelRooms.showOdds(on)         every stay's list in the rooms' place, or the rooms again
--
-- Top to bottom:
--   * the desk: the waiting guest's face and the four stays as buttons, each a clock with the length, a coin with the
--     pay for this guest and the best reward's picture with its percent. With nobody to book, one line says why. The
--     round odds button at the end is always there;
--   * the rooms: one big card each. Asleep: the cat's face, the time left and a bar that fills. Ready: the face, the
--     coins and a green Claim (the whole card is the tap). Free: a "+". Not built: a lock and the build's price;
--   * the odds button swaps the rooms for every stay's full list with its percents, and back;
--   * Claim all, with two rooms ready, or one with claimAllOne on.
-- No Robux anywhere, nothing counts down in red, and nothing opens by itself. It only shows and tells HotelWindow
-- what was tapped.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelViewRules = require(Shared:WaitForChild("HotelViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local HotelPetSwap = require(script.Parent:WaitForChild("HotelPetSwap"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local HotelRooms = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local OFF = Color3.fromHex("E4DDEC") -- a room not built yet
local READY = Color3.fromHex("FFE98F")
local ASLEEP = Color3.fromHex("DDEBFF")
local NEXT = Color3.fromHex("E7F6EF") -- the free room the waiting guest goes to
local TRACK = Color3.fromHex("FFFFFF")
local PAY_INK = Color3.fromHex("2E7D32") -- coins on white: 5.1 to 1
local GAP = 8
local EDGE = 3 -- the cards' outline

-- Design px.
local SIZES = {
	full = {
		desk = 88,
		face = 80,
		stayText = 24,
		stayIcon = 28,
		best = 44,
		percent = 20,
		line = 26,
		room = 116,
		roomFace = 84,
		roomText = 26,
		bar = 16,
		claim = 22,
		plus = 64,
		odds = 20,
		button = 60,
		text = 24,
	},
	short = {
		desk = 72,
		face = 64,
		stayText = 20,
		stayIcon = 22,
		best = 34,
		percent = 19,
		line = 22,
		room = 100,
		roomFace = 64,
		roomText = 22,
		bar = 14,
		claim = 20,
		plus = 52,
		odds = 19,
		button = 50,
		text = 21,
	},
	-- a very short screen (Kit's TINY_BELOW, a small Android phone held sideways): the desk and the rooms give up a
	-- few px each so Claim all and the window's own edge stay on the screen
	tiny = {
		desk = 62,
		face = 56,
		stayText = 20,
		stayIcon = 22,
		best = 30,
		percent = 19,
		line = 22,
		room = 90,
		roomFace = 60,
		roomText = 22,
		bar = 14,
		claim = 19,
		plus = 48,
		odds = 19,
		button = 50,
		text = 21,
	},
}
type Sizes = typeof(SIZES.full)

export type Hooks = {
	book: (minutes: number) -> (),
	collect: (room: number?) -> (),
	nextPet: () -> (), -- (hotelPets) the desk's face was tapped: show the next spare pet
}
export type View = {
	on: boolean,
	state: HotelViewRules.State,
	now: number,
	inner: number, -- the body's width inside its padding, design px
	short: boolean,
	tiny: boolean,
	tap: number, -- a finger's size, design px
	gap: number,
}

type Stay = {
	button: TextButton,
	clockIcon: Frame,
	clock: TextLabel,
	coinIcon: Frame,
	pay: TextLabel,
	best: Frame,
	percent: TextLabel,
	drawn: string?,
}
type Room = {
	button: TextButton,
	face: Frame,
	top: TextLabel,
	track: Frame,
	fill: Frame,
	claim: Frame,
	claimWords: TextLabel,
	plus: TextLabel,
	lock: Frame,
	coin: Frame,
	price: TextLabel,
	drawn: string?,
}
type Column = { frame: Frame, head: TextLabel, lines: TextLabel }
type Parts = {
	root: Frame,
	stack: UIListLayout,
	desk: Frame,
	face: Frame,
	swap: HotelPetSwap.Swap,
	line: TextLabel,
	stays: { Stay },
	info: TextButton,
	rooms: Frame,
	roomCards: { Room },
	odds: Frame,
	columns: { Column },
	claimAll: TextButton,
}

local parts: Parts? = nil
local oddsOpen = false
local drawnGuest = ""
local last: View? = nil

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

local function row(parent: Instance, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, gap)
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
	local edge = Kit.stroke(b, EDGE)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	b.Parent = parent
	return b
end

-- A box at `x`, `y` of `size` design px, for a picture.
local function box(name: string, parent: Instance): Frame
	local f = frame(name, parent)
	f.Active = false
	return f
end

local function place(item: GuiObject, x: number, y: number, w: number, h: number)
	item.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
	item.Size = UDim2.fromOffset(math.floor(w), math.floor(h))
end

-- (hotelBright, issue 5205; Derek 2026-12-29: "make most of the menus have the proper colring contrast") the cards in
-- strong colours: a stay to book orange, a ready room yellow, a sleeping guest blue, an empty room teal, a room not
-- built yet grey. The cards are kept, so the pale look comes back when the switch goes off.
local BRIGHT_FLAG = "hotelBright"
local FACES: { [string]: BrightRow.Face } = {
	stay = BrightRow.ORANGE,
	ready = BrightRow.YELLOW,
	asleep = BrightRow.BLUE,
	free = BrightRow.TEAL,
	locked = BrightRow.GREY,
}
local function brighten(item: TextButton, look: string)
	BrightRow.paint(item, FACES[look] or BrightRow.TEAL)
	BrightRow.words(item)
end

local function drawStay(stay: Stay, option: HotelViewRules.StayCard, s: Sizes, w: number, h: number)
	local pad = 8
	if not LiveFlags.isOn(BRIGHT_FLAG) then
		BrightRow.plain(stay.button)
		stay.pay.TextColor3 = PAY_INK
	end
	local lineH = s.stayText + 4
	local top = math.floor((h - 2 * lineH - 4) / 2)
	place(stay.clockIcon, pad, top + (lineH - s.stayIcon) / 2, s.stayIcon, s.stayIcon)
	place(stay.coinIcon, pad, top + lineH + 4 + (lineH - s.stayIcon) / 2, s.stayIcon, s.stayIcon)
	local textX = pad + s.stayIcon + 4
	local textW = w - textX - s.best - 2 * pad
	stay.clock.TextSize, stay.pay.TextSize = s.stayText, s.stayText
	place(stay.clock, textX, top, textW, lineH)
	place(stay.pay, textX, top + lineH + 4, textW, lineH)
	stay.clock.Text = option.clock
	stay.pay.Text = option.payText
	local bestTop = math.floor((h - s.best - s.percent - 4) / 2)
	place(stay.best, w - pad - s.best, bestTop, s.best, s.best)
	stay.percent.TextSize = s.percent
	place(stay.percent, w - pad - s.best - 6, bestTop + s.best, s.best + 12, s.percent + 4)
	local icon = option.bestIcon
	stay.best.Visible = icon ~= nil
	stay.percent.Visible = icon ~= nil
	stay.percent.Text = if option.bestPercent then `{option.bestPercent}%` else ""
	if icon and stay.drawn ~= icon then
		stay.drawn = icon
		Icons.draw(icon, stay.best)
	end
	if LiveFlags.isOn(BRIGHT_FLAG) then
		brighten(stay.button, "stay")
	end
end

local function drawRoom(
	tile: Room,
	room: HotelViewRules.RoomCard,
	s: Sizes,
	w: number,
	h: number,
	isOn: (flag: string) -> boolean
)
	local pad = 8
	local asleep, ready = room.status == "asleep", room.status == "ready"
	local free, locked = room.status == "free", room.status == "locked"
	local bright = isOn(BRIGHT_FLAG)
	if not bright then
		BrightRow.plain(tile.button)
	end
	tile.button.BackgroundColor3 = if ready
		then READY
		elseif asleep then ASLEEP
		elseif locked then OFF
		elseif room.next then NEXT
		else Kit.WHITE
	tile.button.AutoButtonColor = ready
	tile.button.Active = ready

	-- the guest's face, at the left
	local face = math.min(s.roomFace, h - 2 * pad)
	place(tile.face, pad, (h - face) / 2, face, face)
	local guest = if room.kind then `{room.kind}/{room.rarity or "Common"}` else ""
	tile.face.Visible = guest ~= ""
	if guest ~= "" and tile.drawn ~= guest then
		tile.drawn = guest
		Portraits.draw(room.kind :: string, room.rarity or "Common", tile.face)
	end

	-- beside it: the time left over its bar, or the coins over Claim
	local x = pad + face + pad
	local colW = w - x - pad
	local lineH = s.roomText + 4
	local under = if ready then s.claim + 12 else s.bar
	local top = math.floor((h - lineH - 6 - under) / 2)
	tile.top.Visible = asleep or ready
	place(tile.top, x, top, colW, lineH)
	tile.top.Text = if ready then room.coinsText or "" else room.left or ""
	Kit.shrinkToFit(tile.top, s.roomText) -- "6h 59m" beside a big face on a narrow card
	tile.track.Visible = asleep
	place(tile.track, x, top + lineH + 6, colW, s.bar)
	-- never narrower than the bar is tall, so the fill's round end is the bar's own and a stay just begun shows a dot
	local filled = math.max(s.bar, math.floor(math.clamp(room.done or 0, 0, 1) * colW))
	tile.fill.Size = UDim2.new(0, filled, 1, 0)
	tile.claim.Visible = ready
	place(tile.claim, x, top + lineH + 6, colW, s.claim + 12)
	tile.claimWords.TextSize = s.claim

	-- an empty room
	tile.plus.Visible = free
	tile.plus.TextSize = s.plus
	tile.plus.TextColor3 = if room.next then Kit.TICK_STRONG else Kit.INK_SOFT

	-- a room not built yet: the lock, and what its build costs
	tile.lock.Visible = locked
	tile.coin.Visible = false
	tile.price.Visible = false
	if locked then
		local lock = math.min(s.roomFace - 16, h - 2 * pad - lineH)
		local id = HotelRules.ROOM_BUILDS[room.room]
		local item = if id then BuildRules.item(id, isOn) else nil
		local total = lock + (if item then lineH else 0)
		local lockTop = math.floor((h - total) / 2)
		place(tile.lock, (w - lock) / 2, lockTop, lock, lock)
		if item then
			local text = HotelViewRules.coinsShort(item.price)
			local textW = math.ceil(#text * s.roomText * 0.62)
			local left = math.floor((w - s.stayIcon - 4 - textW) / 2)
			tile.coin.Visible = true
			tile.price.Visible = true
			tile.price.TextSize = s.roomText
			tile.price.Text = text
			place(
				tile.coin,
				left,
				lockTop + lock + (lineH - s.stayIcon) / 2,
				s.stayIcon,
				s.stayIcon
			)
			place(tile.price, left + s.stayIcon + 4, lockTop + lock, textW, lineH)
		end
	end
	tile.track.BackgroundColor3 = if bright then BrightRow.TRACK else TRACK
	tile.fill.BackgroundColor3 = if bright then BrightRow.FILL else Kit.TICK
	if bright then
		brighten(tile.button, room.status)
	end
end

local function redraw()
	local p = parts
	local view = last
	if p == nil or view == nil then
		return
	end
	p.root.Visible = view.on
	if not view.on then
		return
	end
	local s: Sizes = if view.tiny then SIZES.tiny elseif view.short then SIZES.short else SIZES.full
	local isOn = LiveFlags.isOn
	local state = view.state
	local inner = view.inner
	p.stack.Padding = UDim.new(0, view.gap)

	-- the desk
	local guest = state.guest
	local canBook = HotelViewRules.bookRoom(state) ~= nil
	local deskH = math.max(s.desk, view.tap + 2 * EDGE) -- a stay button is the desk less its outline
	p.desk.Size = UDim2.new(1, 0, 0, deskH)
	local face = math.min(s.face, deskH)
	p.face.Size = UDim2.fromOffset(face, face)
	p.face.Visible = guest ~= nil and canBook
	local key = if guest then `{guest.kind}/{guest.rarity}` else ""
	if guest and key ~= drawnGuest then
		drawnGuest = key
		Portraits.draw(guest.kind, guest.rarity, p.face)
	end
	HotelPetSwap.set(p.swap, HotelViewRules.canStepPet(state), math.max(face, view.tap))
	local info = view.tap
	p.info.Size = UDim2.fromOffset(info, info)
	p.info.BackgroundColor3 = if oddsOpen then Kit.GOLD else Kit.WHITE
	local stays = HotelViewRules.stayCards(guest, HotelRules.typesHere(isOn))
	local stayW =
		math.floor((inner - face - GAP - info - GAP - (#stays - 1) * GAP - 2 * EDGE) / #stays)
	for index, stay in p.stays do
		local option = stays[index]
		stay.button.Visible = canBook and option ~= nil
		if option then
			stay.button.Size = UDim2.fromOffset(stayW, deskH - 2 * EDGE)
			drawStay(stay, option, s, stayW, deskH - 2 * EDGE)
		end
	end
	p.line.Visible = not canBook
	p.line.TextSize = s.line
	p.line.Size = UDim2.fromOffset(inner - info - GAP - 2 * EDGE, deskH)
	p.line.Text = HotelViewRules.guestLine(state)

	-- the rooms, or every stay's list
	local big = HotelRules.bigHere(isOn)
	local claimAll = HotelViewRules.claimAllText(state, view.now, big, isOn)
	local roomH = math.max(s.room, view.tap)
	local cards = HotelViewRules.roomCards(state, view.now, big)
	local roomW = math.floor((inner - (#cards - 1) * GAP - 2 * EDGE) / math.max(#cards, 1))
	p.rooms.Visible = not oddsOpen
	p.rooms.Size = UDim2.new(1, 0, 0, roomH)
	for index, tile in p.roomCards do
		local room = cards[index]
		tile.button.Visible = room ~= nil
		if room then
			tile.button.Size = UDim2.fromOffset(roomW, roomH - 2 * EDGE)
			drawRoom(tile, room, s, roomW, roomH - 2 * EDGE, isOn)
		end
	end

	-- the lists take the rooms' place and Claim all's, so the window does not grow past a small phone
	local button = math.max(s.button, view.tap)
	local most = 0
	for _, option in stays do
		most = math.max(most, #option.lines)
	end
	local lineH = s.odds + 2
	local headH = s.stayText + 4
	local oddsH = math.max(roomH, 4 + headH + 2 + most * lineH + 4 + 2 * EDGE)
	p.odds.Visible = oddsOpen
	p.odds.Size = UDim2.new(1, 0, 0, oddsH)
	local colW = math.floor((inner - (#stays - 1) * GAP - 2 * EDGE) / #stays)
	for index, column in p.columns do
		local option = stays[index]
		column.frame.Visible = option ~= nil
		if option then
			column.frame.Size = UDim2.fromOffset(colW, oddsH - 2 * EDGE)
			column.head.TextSize = s.stayText
			place(column.head, 0, 4, colW, headH)
			column.head.Text = option.clock
			column.lines.TextSize = s.odds
			place(column.lines, 4, 4 + headH + 2, colW - 8, most * lineH)
			column.lines.Text = table.concat(option.lines, "\n")
		end
	end

	p.claimAll.Visible = claimAll ~= nil and not oddsOpen
	p.claimAll.Text = claimAll or ""
	p.claimAll.TextSize = s.text
	p.claimAll.Size = UDim2.new(1, 0, 0, button)
end

function HotelRooms.draw(view: View)
	last = view
	if not view.on then
		oddsOpen = false -- the lists never stay open behind a closed or switched-off window
	end
	redraw()
end

-- Shows every stay's list in the rooms' place, or the rooms again: what the odds button does.
function HotelRooms.showOdds(on: boolean)
	oddsOpen = on
	redraw()
end

-- The window closed: the next time it opens it shows the rooms.
function HotelRooms.closed()
	oddsOpen = false
end

function HotelRooms.build(body: Instance, hooks: Hooks)
	local root = frame("RoomCards", body)
	root.LayoutOrder = 0
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.Size = UDim2.fromScale(1, 0)
	root.Visible = false
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.Padding = UDim.new(0, 12)
	stack.Parent = root

	-- the desk
	local desk = frame("Desk", root)
	desk.LayoutOrder = 1
	local deskRow = row(desk, GAP)
	deskRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local face = frame("Face", desk)
	face.LayoutOrder = 1
	local swap = HotelPetSwap.make(face, hooks.nextPet)
	local line = words("Line", desk, 26)
	line.LayoutOrder = 2
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextWrapped = true
	local stays: { Stay } = {}
	for index = 1, #HotelRules.MINUTES do
		local button = card(`Stay{index}`, desk)
		button.LayoutOrder = 2 + index
		local clockIcon = box("ClockIcon", button)
		Icons.draw("Clock", clockIcon)
		local clock = words("Clock", button, 22)
		clock.TextXAlignment = Enum.TextXAlignment.Left
		local coinIcon = box("CoinIcon", button)
		Icons.draw("Coins", coinIcon)
		local pay = words("Pay", button, 22)
		pay.TextXAlignment = Enum.TextXAlignment.Left
		pay.TextColor3 = PAY_INK
		local best = box("Best", button)
		local percent = words("Percent", button, 19)
		button.Activated:Connect(function()
			local view = last
			if view == nil or HotelViewRules.bookRoom(view.state) == nil then
				return
			end
			local option = HotelViewRules.stayCards(
				view.state.guest,
				HotelRules.typesHere(LiveFlags.isOn)
			)[index]
			if option then
				hooks.book(option.minutes)
			end
		end)
		table.insert(stays, {
			button = button,
			clockIcon = clockIcon,
			clock = clock,
			coinIcon = coinIcon,
			pay = pay,
			best = best,
			percent = percent,
		})
	end
	-- the odds button: every stay's full list, one tap away and never hidden
	local info = card("Odds", desk)
	info.LayoutOrder = 99
	Kit.corner(info, UDim.new(0.5, 0))
	local infoIcon = box("Picture", info)
	infoIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	infoIcon.Position = UDim2.fromScale(0.5, 0.5)
	infoIcon.Size = UDim2.fromScale(0.7, 0.7)
	Icons.draw(Icons.oddsIcon(), infoIcon)
	info.Activated:Connect(function()
		HotelRooms.showOdds(not oddsOpen)
	end)

	-- the rooms
	local rooms = frame("Rooms", root)
	rooms.LayoutOrder = 2
	local roomsRow = row(rooms, GAP)
	roomsRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local roomCards: { Room } = {}
	for room = 1, HotelRules.MAX_ROOMS do
		local button = card(`Room{room}`, rooms)
		button.LayoutOrder = room
		local tileFace = box("Face", button)
		local top = words("Top", button, 24)
		top.TextXAlignment = Enum.TextXAlignment.Left
		local track = box("Bar", button)
		track.BackgroundTransparency = 0
		track.BackgroundColor3 = TRACK
		track.ClipsDescendants = true
		Kit.corner(track, UDim.new(0.5, 0))
		local trackEdge = Kit.stroke(track, 2)
		trackEdge.Color = Kit.INK
		local fill = box("Fill", track)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = Kit.TICK
		Kit.corner(fill, UDim.new(0.5, 0))
		local claim = box("Claim", button)
		claim.BackgroundTransparency = 0
		claim.BackgroundColor3 = GREEN_BOTTOM
		Kit.corner(claim, UDim.new(0, 12))
		local claimEdge = Kit.stroke(claim, 3)
		claimEdge.Color = Kit.INK
		local shade = Instance.new("UIGradient")
		shade.Rotation = 90
		shade.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
		shade.Parent = claim
		local claimWords = Kit.outlined("Words", claim)
		claimWords.Size = UDim2.fromScale(1, 1)
		claimWords.Text = "Claim"
		local plus = words("Plus", button, 64)
		plus.Size = UDim2.fromScale(1, 1)
		plus.Text = "+"
		local lock = box("Lock", button)
		Icons.draw("Lock", lock)
		local coin = box("Coin", button)
		Icons.draw("Coins", coin)
		local price = words("Price", button, 24)
		price.TextXAlignment = Enum.TextXAlignment.Left
		button.Activated:Connect(function()
			local view = last
			if view == nil then
				return
			end
			local big = HotelRules.bigHere(LiveFlags.isOn)
			local rows = HotelViewRules.rooms(view.state, view.now, big)
			if rows[room] and rows[room].status == "ready" then
				hooks.collect(room)
			end
		end)
		table.insert(roomCards, {
			button = button,
			face = tileFace,
			top = top,
			track = track,
			fill = fill,
			claim = claim,
			claimWords = claimWords,
			plus = plus,
			lock = lock,
			coin = coin,
			price = price,
		})
	end

	-- every stay's list
	local odds = frame("OddsLists", root)
	odds.LayoutOrder = 3
	odds.Visible = false
	local oddsRow = row(odds, GAP)
	oddsRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local columns: { Column } = {}
	for index = 1, #HotelRules.MINUTES do
		local column = frame(`List{index}`, odds)
		column.LayoutOrder = index
		column.BackgroundTransparency = 0
		column.BackgroundColor3 = Kit.WHITE
		Kit.corner(column, UDim.new(0, 16))
		local edge = Kit.stroke(column, EDGE)
		edge.Color = Kit.INK
		local head = words("Length", column, 22)
		local lines = words("Chances", column, 19)
		lines.FontFace = Kit.BODY_FACE
		lines.TextYAlignment = Enum.TextYAlignment.Top
		lines.TextWrapped = true -- one chance a line, split at the line breaks
		table.insert(columns, { frame = column, head = head, lines = lines })
	end

	local claimAll = Window.button("ClaimAll", "", root, GREEN_TOP, GREEN_BOTTOM)
	claimAll.LayoutOrder = 4
	claimAll.Visible = false
	claimAll.Activated:Connect(function()
		hooks.collect(nil)
	end)

	parts = {
		root = root,
		stack = stack,
		desk = desk,
		face = face,
		swap = swap,
		line = line,
		stays = stays,
		info = info,
		rooms = rooms,
		roomCards = roomCards,
		odds = odds,
		columns = columns,
		claimAll = claimAll,
	}
end

return HotelRooms
