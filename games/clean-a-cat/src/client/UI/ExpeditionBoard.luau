--!strict
-- ExpeditionBoard: the reworked Expedition Desk window (issue 3571, switch expeditionBoard, needs hotelExpeditions;
-- rules ExpeditionBoardRules, spec docs/design/clean-a-cat/features/pet-expeditions.md "Board rework"). Derek
-- 2026-12-19: "expeditions menu system needs a rework ... some of the reward details are not described well".
-- ExpeditionWindow keeps the window (its band, X and the desk's prompt) and hands its body here while the switch is on.
--
-- Three pages in the one window, never a pop-up over it:
--   board   the two crews on top (picture, a time bar, Collect on a back crew's own card) and the four expeditions
--           as big cards: picture, name, difficulty paws, time, the coins and the bonus pictures; a locked one shows
--           what opens it with a bar (1/3)
--   crew    the chosen expedition: on the left every reward in full words with its picture and percent and what a
--           miss pays; on the right the chance bar, the spare pets (each with the "+%" it adds), the four crew
--           slots, Auto fill and Send
--   result  what a crew brought home, big pictures, then Send again or Done
-- UI never fires remotes: Start and Collect go to ExpeditionWindow's listeners, which the controller wires.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Board = require(Shared:WaitForChild("ExpeditionBoardRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

-- (expeditionPics, issue 4268, off by default) a picture on the Expedition Desk's word buttons: a gift on Collect,
-- a bolt on Auto fill, the pets' picture on Pick pets, a tick on Send and a lock while it cannot start. The words shrink a little where the
-- button is narrow (never under 14); with no room even then, the words stay alone.
local function buttonPic(button: TextButton, name: string, wide: number, high: number)
	if not LiveFlags.isOn("expeditionPics") then
		return
	end
	local size, side =
		ButtonPic.fitSmall(button.Text, button.TextSize, ButtonPic.side(high), wide, 14)
	if size then
		button.TextSize = size
		ButtonPic.set(button, name, side)
	end
end

local ExpeditionBoard = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local PINK_TOP, PINK_BOTTOM = Color3.fromHex("FFB3CC"), Color3.fromHex("FF86AE")
local BUTTER_TOP, BUTTER_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFC94D")
local CARD = Color3.fromHex("FFF6F0")
local PANEL = Color3.fromHex("FFFFFF")
local PICKED = Color3.fromHex("DFF7DA")
local OFF = Color3.fromHex("E8E0DC")
local READY = Color3.fromHex("FFE98F")
local NEED_NO = Color3.fromHex("FFE1EA")
local BAR = { full = "3DBF3F", good = "FFC94D", low = "FF86AE" }
local SCREEN_MARGIN = 64
-- design px of height the body leaves: Roblox's top bar, the card's outline and its room to the screen's edges
local TOP_ROOM = 128
local MIN_TAP = 44 -- real px
local SCROLL_BAR = 6
local FULL_SECONDS = 1.5 -- how long a tapped card says "Full" (tripFull)
-- (issue 5208; Derek 2026-12-29: "make most of the menus have the proper colring contrast") the cards in strong colours:
-- an expedition its own, a locked one grey; a crew on its way teal, a back one yellow, a free one grey; a pet its rarity
local BRIGHT_FLAG = "tripBright"
local TRIP_FACES: { [string]: BrightRow.Face } = {
	easy = BrightRow.TEAL,
	medium = BrightRow.BLUE,
	hard = BrightRow.ORANGE,
	extreme = BrightRow.YELLOW,
}
local EDGE = 5 -- room round scrolling tiles, or the list cuts their outline

local SIZES = {
	full = {
		width = 980,
		band = 72,
		title = 34,
		badge = 96,
		pad = 14,
		gap = 10,
		crew = 84,
		top = 62,
		text = 24,
		line = 20,
		small = 19,
		coins = 30,
		pet = 76,
		slot = 64,
		badgeH = 24,
		chance = 36,
		most = 470,
	},
	short = {
		width = 940,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		gap = 6,
		crew = 64,
		top = 50,
		text = 21,
		line = 19,
		small = 19,
		coins = 24,
		pet = 64,
		slot = 52,
		badgeH = 22,
		chance = 30,
		most = 420,
	},
}
type Sizes = typeof(SIZES.full)

type Bar = { fill: Frame, line: TextLabel, slot: string }

local window: Window.Window? = nil
local pad: UIPadding? = nil
local root: Frame? = nil
local view: ExpeditionViewRules.View = ExpeditionViewRules.EMPTY
local skew = 0
local pets: { CrateRules.Pet } = {}
local page = "board" -- "board" | "crew"
local selected = "easy"
local picked: { number } = {}
local results: { Board.Result } = {}
local bars: { Bar } = {}
local lastSig = ""
local startFn: ((key: string, ids: { number }) -> ())? = nil
local collectFn: ((slot: number) -> ())? = nil

local function now(): number
	return os.time() + skew
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function panel(name: string, parent: Instance, fill: Color3, stroke: number): Frame
	local f = frame(name, parent)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = fill
	Kit.corner(f, UDim.new(0, 12))
	local edge = Kit.stroke(f, stroke)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return f
end

local function words(name: string, parent: Instance, size: number, body: boolean?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	if body then
		label.FontFace = Kit.BODY_FACE
	end
	label.TextColor3 = Kit.INK
	label.TextSize = size
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function fit(label: TextLabel, text: string, size: number)
	label.Text = text
	Kit.shrinkToFit(label, size)
end

-- Width in design px of `text` at `size`, as large as the player's text size draws it.
local function wideOf(text: string, size: number): number
	return math.ceil(
		TextService:GetTextSize(text, Kit.drawnSize(size), Kit.FONT, Vector2.new(10000, 1000)).X
	)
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

local function bright(): boolean
	return LiveFlags.isOn(BRIGHT_FLAG)
end

-- (tripBright) A bar as the quest cards': a dark track, a bright fill and white words with a dark outline.
local function brightBar(track: Frame, fill: Frame)
	track.BackgroundColor3 = BrightRow.TRACK
	fill.BackgroundColor3 = BrightRow.FILL
	for _, child in track:GetChildren() do
		if child:IsA("TextLabel") then
			(child :: TextLabel).TextColor3 = Kit.WHITE
			Kit.stroke(child, 2)
		end
	end
end

local function hasImage(name: string): boolean
	return (Icons.IMAGES[name] or "") ~= ""
end

local function icon(name: string, parent: Instance, side: number, faded: boolean?): Frame
	local holder = frame("Pic", parent)
	holder.Size = UDim2.fromOffset(side, side)
	Icons.draw(Board.picture(name, hasImage), holder, faded) -- theme art once uploaded (issue 3622)
	return holder
end

local function face(kind: string, parent: Instance, side: number): Frame
	local holder = frame("Face", parent)
	holder.Size = UDim2.fromOffset(side, side)
	Portraits.draw(kind, CrateRules.rarityOf(kind) or "Common", holder)
	return holder
end

local function screen(scale: number): Vector2
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return size / scale
end

local function spareList(): { CrateRules.Pet }
	local away: { [number]: boolean } = {}
	for _, crew in view.crews do
		for _, id in crew.pets do
			away[id] = true
		end
	end
	return ExpeditionRules.spare(pets, { wins = view.wins, crews = view.crews }, away)
end

local function byId(): { [number]: CrateRules.Pet }
	local out: { [number]: CrateRules.Pet } = {}
	for _, pet in pets do
		out[pet.id] = pet
	end
	return out
end

local function current(): ExpeditionRules.Expedition
	return ExpeditionRules.get(selected) or ExpeditionRules.LIST[1]
end

-- (firstSure, issue 4234) Whether the crew being picked cannot miss, by the rule the server marks it with.
local function sure(): boolean
	return ExpeditionRules.sureNext(
		{ wins = view.wins, crews = view.crews },
		current(),
		LiveFlags.isOn(ExpeditionRules.SURE_FLAG)
	)
end

-- (crewBackWord, issue 4870) Whether the board says that a back crew's win counts at Collect.
local function sayCollect(): boolean
	return LiveFlags.isOn(Board.BACK_FLAG)
end

local redraw: () -> ()

local function go(newPage: string, key: string?)
	page = newPage
	if key then
		selected = key
	end
	picked = {}
	redraw()
end

local function send(key: string, ids: { number })
	local fn = startFn
	if fn then
		task.spawn(fn, key, table.clone(ids))
	end
end

-- The words of a crew card's time bar and its fill, set every second without a rebuild (a rebuild would drop a tap).
local function tick()
	local cards = Board.crewCards(view, now(), sayCollect())
	for _, bar in bars do
		for _, card in cards do
			if card.slot == bar.slot then
				bar.fill.Size = UDim2.fromScale(math.max(card.progress, 0.1), 1)
				bar.line.Text = card.line
			end
		end
	end
end

-- One crew card on the board: the expedition's picture, its name, a time bar; a back crew is gold with Collect.
local function crewCard(
	parent: Instance,
	card: Board.CrewCard,
	w: number,
	h: number,
	s: Sizes,
	tap: number
)
	local box = panel(`Crew{card.slot}`, parent, if card.ready then READY else CARD, 3)
	box.Size = UDim2.fromOffset(w, h)
	box.LayoutOrder = tonumber(card.slot) or 0
	local side = h - 12
	local pic = icon(card.icon, box, side, card.free)
	pic.Position = UDim2.fromOffset(8, 6)
	local buttonW = if card.ready then math.max(math.floor(w * 0.34), 110) else 0
	local textX = side + 16
	local textW = w - textX - buttonW - (if card.ready then 16 else 10)
	local name = words("Name", box, s.line)
	name.Position = UDim2.fromOffset(textX, 6)
	name.Size = UDim2.fromOffset(textW, math.floor(h / 2) - 6)
	name.TextXAlignment = Enum.TextXAlignment.Left
	fit(name, card.name, s.line)
	local barH = math.max(math.floor(h / 2) - 14, s.small + 2)
	local track = panel("Track", box, OFF, 2)
	track.Position = UDim2.fromOffset(textX, math.floor(h / 2) + 2)
	track.Size = UDim2.fromOffset(textW, barH)
	track.ClipsDescendants = true
	local fill = frame("Fill", track)
	fill.BackgroundTransparency = if card.free then 1 else 0
	fill.BackgroundColor3 = Color3.fromHex(if card.ready then BAR.full else BAR.good)
	fill.Size = UDim2.fromScale(math.max(card.progress, 0.1), 1)
	Kit.corner(fill, UDim.new(0, 12))
	local line = words("Line", track, s.small, true)
	line.Size = UDim2.fromScale(1, 1)
	line.ZIndex = 3
	fit(line, card.line, s.small)
	if not card.free then
		table.insert(bars, { fill = fill, line = line, slot = card.slot })
	end
	if bright() then
		BrightRow.paint(
			box,
			if card.ready
				then BrightRow.YELLOW
				elseif card.free then BrightRow.GREY
				else BrightRow.TEAL
		)
		BrightRow.words(box)
		brightBar(track, fill)
	end
	if card.ready then
		local collect = Window.button("Collect", "Collect", box, GREEN_TOP, GREEN_BOTTOM)
		collect.AnchorPoint = Vector2.new(1, 0.5)
		collect.Position = UDim2.new(1, -8, 0.5, 0)
		collect.Size = UDim2.fromOffset(buttonW, math.max(h - 14, tap))
		collect.TextSize = s.text
		buttonPic(collect, "Gift", buttonW, math.max(h - 14, tap))
		local slot = tonumber(card.slot) or 0
		collect.Activated:Connect(function()
			local fn = collectFn
			if fn then
				task.spawn(fn, slot)
			end
		end)
	end
end

-- Difficulty as paws and its word, centred in one row.
local function levelRow(parent: Instance, card: Board.Card, w: number, h: number, s: Sizes): Frame
	local row = frame("Level", parent)
	row.Size = UDim2.fromOffset(w, h)
	local layout = list(row, true, 2)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local pawSide = h - 8
	for index = 1, card.paws do
		local paw = icon("Paw", row, pawSide)
		paw.LayoutOrder = index
	end
	local level = words("Word", row, s.small)
	level.LayoutOrder = 10
	level.Size = UDim2.fromOffset(math.max(w - card.paws * (pawSide + 2) - 4, 40), h)
	level.TextXAlignment = Enum.TextXAlignment.Left
	level.TextColor3 = Color3.fromHex(card.ink)
	fit(level, card.level, s.small)
	return row
end

-- (tripFull, issue 5195) The tapped card says "Full" under the crew's picture for a moment, over all it shows. Solid, so
-- no word reads through it; a tap on it is still the card's.
local function sayFull(button: TextButton, w: number, h: number, s: Sizes)
	if button:FindFirstChild("Full") then
		return
	end
	local cover = frame("Full", button)
	cover.BackgroundTransparency = 0
	cover.BackgroundColor3 = NEED_NO
	Kit.corner(cover, UDim.new(0, 14)) -- the card's own, so no edge of it shows round the cover
	cover.Size = UDim2.fromScale(1, 1)
	cover.ZIndex = 5
	local wordH = s.coins + 12
	local side = math.min(w - 24, math.floor(h * 0.45))
	local pic = icon("OutfitExplorerPack", cover, side) -- the crew cards' picture
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.new(0.5, 0, 0.5, -math.floor((side + wordH) / 2))
	local word = words("Word", cover, s.coins + 4)
	word.Position = UDim2.new(0, 6, 0.5, math.floor((side - wordH) / 2))
	word.Size = UDim2.new(1, -12, 0, wordH)
	fit(word, Board.FULL_WORD, s.coins + 4)
	task.delay(FULL_SECONDS, function()
		cover:Destroy()
	end)
end

-- One expedition card on the board: a tap opens its crew page (a locked one stays shut and says why).
local function tripCard(parent: Instance, card: Board.Card, w: number, h: number, s: Sizes)
	local button = Instance.new("TextButton")
	button.Name = `Trip{card.key}`
	button.Text = ""
	button.AutoButtonColor = not card.locked
	button.BackgroundColor3 = if card.locked then OFF else Color3.fromHex(card.colour)
	Kit.corner(button, UDim.new(0, 14))
	local edge = Kit.stroke(button, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	button.Size = UDim2.fromOffset(w, h)
	button.Parent = parent
	local inner = w - 12
	local nameH = s.text + 6
	local rowH = s.small + 6
	local coinsH = s.coins + 8
	local fixed = 6 + nameH + 3 * rowH + coinsH + 6 + 5 * 2 + 6
	-- (menuTidy, issue 4372) a card too short for all six rows (the smallest phone) keeps the time beside the picture;
	-- its last row, the prize pictures or the wins still needed, hung over the card's foot
	local beside = h - fixed < 36 and LiveFlags.isOn("menuTidy")
	local side = math.clamp(
		h - fixed + (if beside then rowH + 2 else 0),
		36,
		math.min(inner, math.floor(h * 0.45))
	)
	local column = frame("Column", button)
	column.Position = UDim2.fromOffset(6, 6)
	column.Size = UDim2.fromOffset(inner, h - 10)
	local layout = list(column, false, 2)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	levelRow(column, card, inner, rowH, s).LayoutOrder = 0
	local top: Frame = column
	if beside then
		top = frame("PicTime", column)
		top.LayoutOrder = 1
		top.Size = UDim2.fromOffset(inner, side)
		local topList = list(top, true, 6)
		topList.HorizontalAlignment = Enum.HorizontalAlignment.Center
		topList.VerticalAlignment = Enum.VerticalAlignment.Center
	end
	local pic = icon(card.icon, top, side, card.locked)
	pic.LayoutOrder = 1
	local name = words("Name", column, s.text)
	name.LayoutOrder = 2
	name.Size = UDim2.fromOffset(inner, nameH)
	name.TextColor3 = if card.locked then Kit.INK_SOFT else Color3.fromHex(card.ink)
	fit(name, card.name, s.text)
	local time = words("Time", top, s.small, true)
	time.LayoutOrder = 3
	time.Size = UDim2.fromOffset(inner, rowH)
	if beside then
		time.Size =
			UDim2.fromOffset(math.min(inner - side - 6, wideOf(card.time, s.small) + 4), rowH)
	end
	fit(time, card.time, s.small)
	if card.locked then
		local lock = frame("Lock", column)
		lock.LayoutOrder = 4
		lock.Size = UDim2.fromOffset(inner, coinsH + rowH)
		local lockPic = icon("Lock", lock, s.coins)
		lockPic.Position = UDim2.fromOffset(0, 2)
		local why = words("Why", lock, s.small, true)
		why.Position = UDim2.fromOffset(s.coins + 4, 0)
		why.Size = UDim2.fromOffset(inner - s.coins - 4, coinsH)
		why.TextXAlignment = Enum.TextXAlignment.Left
		fit(why, card.lockText or "Locked", s.small)
		local track = panel("Track", lock, PANEL, 2)
		track.Position = UDim2.fromOffset(0, coinsH + 2)
		track.Size = UDim2.fromOffset(inner, rowH - 4)
		track.ClipsDescendants = true
		local fill = frame("Fill", track)
		fill.BackgroundTransparency = if card.have > 0 then 0 else 1
		fill.BackgroundColor3 = Color3.fromHex(BAR.good)
		fill.Size = UDim2.fromScale(math.max(card.have / card.needWins, 0.1), 1)
		Kit.corner(fill, UDim.new(0, 12))
		local count = words("Count", track, s.small, true)
		count.Size = UDim2.fromScale(1, 1)
		count.ZIndex = 3
		fit(count, `{card.have}/{card.needWins} wins`, s.small)
		if bright() then
			brightBar(track, fill)
		end
	else
		local coins = frame("Coins", column)
		coins.LayoutOrder = 4
		coins.Size = UDim2.fromOffset(inner, coinsH)
		local coinsList = list(coins, true, 4)
		coinsList.HorizontalAlignment = Enum.HorizontalAlignment.Center
		coinsList.VerticalAlignment = Enum.VerticalAlignment.Center
		icon("Coins", coins, s.coins).LayoutOrder = 1
		local amount = words("Amount", coins, s.coins)
		amount.LayoutOrder = 2
		amount.Size = UDim2.fromOffset(
			math.min(inner - s.coins - 8, #card.coins * s.coins * 0.62 + 8),
			coinsH
		)
		amount.TextColor3 = Kit.GOLD_INK
		fit(amount, card.coins, s.coins)
		local bonus = frame("Bonus", column)
		bonus.LayoutOrder = 5
		bonus.Size = UDim2.fromOffset(inner, rowH + 4)
		local bonusList = list(bonus, true, 4)
		bonusList.HorizontalAlignment = Enum.HorizontalAlignment.Center
		bonusList.VerticalAlignment = Enum.VerticalAlignment.Center
		local plus = words("Plus", bonus, s.small)
		plus.LayoutOrder = 0
		plus.Size = UDim2.fromOffset(s.small, rowH)
		plus.Text = "+"
		for order, picture in card.bonus do
			icon(picture, bonus, rowH + 2).LayoutOrder = order
		end
	end
	local key = card.key
	if bright() then
		BrightRow.paint(
			button,
			if card.locked then BrightRow.GREY else TRIP_FACES[key] or BrightRow.TEAL
		)
		BrightRow.words(button)
	end
	if not card.locked then
		button.Activated:Connect(function()
			if Board.full(view, LiveFlags.isOn) then
				sayFull(button, w, h, s)
			else
				go("crew", key)
			end
		end)
	end
end

local function drawBoard(parent: Frame, inner: number, height: number, s: Sizes, tap: number)
	local layout = list(parent, false, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local crewH = math.max(s.crew, tap + 12)
	local crews = frame("Crews", parent)
	crews.LayoutOrder = 1
	crews.Size = UDim2.fromOffset(inner, crewH)
	list(crews, true, s.gap)
	local crewW = math.floor((inner - s.gap) / 2)
	for _, card in Board.crewCards(view, now(), sayCollect()) do
		crewCard(crews, card, crewW, crewH, s, tap)
	end
	local trips = frame("Trips", parent)
	trips.LayoutOrder = 2
	local tripH = height - crewH - s.gap
	trips.Size = UDim2.fromOffset(inner, tripH)
	list(trips, true, s.gap)
	local tripW = math.floor((inner - 3 * s.gap) / 4)
	for order, card in Board.cards(view, if sayCollect() then now() else nil) do
		tripCard(trips, card, tripW, tripH, s)
		local made = trips:FindFirstChild(`Trip{card.key}`) :: GuiObject?
		if made then
			made.LayoutOrder = order
		end
	end
end

-- The crew page's left side: every reward in full words with its picture and chance, and what a miss pays.
local function drawRewards(
	parent: Instance,
	expedition: ExpeditionRules.Expedition,
	w: number,
	h: number,
	s: Sizes
)
	local box = panel("Rewards", parent, PANEL, 2)
	box.LayoutOrder = 1
	box.Size = UDim2.fromOffset(w, h)
	local inside = Instance.new("UIPadding")
	inside.PaddingLeft, inside.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	inside.PaddingTop, inside.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	inside.Parent = box
	list(box, false, 3)
	local inner = w - 16
	local labelH = s.small + 4
	local coinsH = s.coins + 8
	local missH = s.small + 6
	local rows = Board.rewardRows(expedition, view.nextBow)
	local least = s.small + 6
	local rowRoom = h - 12 - 2 * labelH - coinsH - missH - (4 + #rows) * 3
	-- a very short screen drops the two small headings so every reward row keeps its own line
	local compact = rowRoom < least * #rows
	if compact then
		rowRoom = h - 12 - coinsH - missH - (2 + #rows) * 3
	end
	local rowH = math.max(math.floor(rowRoom / math.max(#rows, 1)), least)
	local twoLines = rowH >= 2 * s.small + 8
	rowH = math.min(rowH, if twoLines then 2 * s.small + 16 else s.line + 10)
	if not compact then
		local win = words("Win", box, s.small, true)
		win.LayoutOrder = 1
		win.Size = UDim2.fromOffset(inner, labelH)
		win.TextXAlignment = Enum.TextXAlignment.Left
		win.TextColor3 = Kit.INK_SOFT
		fit(win, "If they win, you get", s.small)
	end
	local coins = frame("Coins", box)
	coins.LayoutOrder = 2
	coins.Size = UDim2.fromOffset(inner, coinsH)
	local coinsList = list(coins, true, 6)
	coinsList.VerticalAlignment = Enum.VerticalAlignment.Center
	icon("Coins", coins, s.coins + 4).LayoutOrder = 1
	local amount = words("Amount", coins, s.coins)
	amount.LayoutOrder = 2
	amount.Size = UDim2.fromOffset(inner - s.coins - 12, coinsH)
	amount.TextXAlignment = Enum.TextXAlignment.Left
	amount.TextColor3 = Kit.GOLD_INK
	fit(
		amount,
		if compact
			then `{Board.coinText(expedition.coins)} coins + 1 bonus:`
			else `{Board.coinText(expedition.coins)} coins`,
		s.coins
	)
	if not compact then
		local bonus = words("BonusLabel", box, s.small, true)
		bonus.LayoutOrder = 3
		bonus.Size = UDim2.fromOffset(inner, labelH)
		bonus.TextXAlignment = Enum.TextXAlignment.Left
		bonus.TextColor3 = Kit.INK_SOFT
		fit(bonus, "and one bonus roll:", s.small)
	end
	for order, row in rows do
		local line = frame(`Reward{order}`, box)
		line.LayoutOrder = 3 + order
		line.Size = UDim2.fromOffset(inner, rowH)
		local pic = icon(row.icon, line, rowH - 2)
		pic.Position = UDim2.fromOffset(0, 1)
		local percentW = s.line * 3
		local textX = rowH + 4
		local textW = inner - textX - percentW
		local title = words("Title", line, s.line)
		title.Position = UDim2.fromOffset(textX, 0)
		title.Size = UDim2.fromOffset(textW, if twoLines then s.line + 4 else rowH)
		title.TextXAlignment = Enum.TextXAlignment.Left
		fit(title, row.title, s.line)
		if twoLines then
			local detail = words("Detail", line, s.small, true)
			detail.Position = UDim2.fromOffset(textX, s.line + 4)
			-- (issue 4202) the whole row's width, under the percent: "A random supply, 3 uses" was cut short on a
			-- small phone's Garden Patrol page, the first one a new player opens
			detail.Size = UDim2.fromOffset(inner - textX, rowH - s.line - 4)
			detail.TextXAlignment = Enum.TextXAlignment.Left
			detail.TextColor3 = Kit.INK_SOFT
			fit(detail, row.detail, s.small)
		end
		local percent = words("Percent", line, s.line)
		percent.AnchorPoint = Vector2.new(1, 0)
		percent.Position = UDim2.fromScale(1, 0)
		percent.Size = UDim2.fromOffset(percentW, if twoLines then s.line + 4 else rowH)
		percent.TextXAlignment = Enum.TextXAlignment.Right
		fit(percent, `{row.percent}%`, s.line)
	end
	local miss = words("Miss", box, s.small, true)
	miss.LayoutOrder = 20
	miss.Size = UDim2.fromOffset(inner, missH)
	miss.TextXAlignment = Enum.TextXAlignment.Left
	miss.TextColor3 = Kit.INK_SOFT
	fit(miss, Board.missLine(expedition, LiveFlags.isOn("menuTidy")), s.small)
end

-- The chance bar: fills as pets join, green at 100.
local function drawChance(parent: Instance, chance: number, w: number, s: Sizes)
	local row = frame("Chance", parent)
	row.LayoutOrder = 1
	row.Size = UDim2.fromOffset(w, s.chance)
	local labelW = math.floor(s.line * 4)
	local label = words("Label", row, s.line)
	label.Size = UDim2.fromOffset(labelW, s.chance)
	label.TextXAlignment = Enum.TextXAlignment.Left
	fit(label, "Chance", s.line)
	local percentW = math.floor(s.text * 3)
	local track = panel("Track", row, OFF, 2)
	track.Position = UDim2.fromOffset(labelW + 4, 4)
	track.Size = UDim2.fromOffset(w - labelW - percentW - 10, s.chance - 8)
	track.ClipsDescendants = true
	local fill = frame("Fill", track)
	fill.BackgroundTransparency = if chance > 0 then 0 else 1
	fill.BackgroundColor3 = Color3.fromHex(BAR[Board.chanceLook(chance)] or BAR.low)
	fill.Size = UDim2.fromScale(math.clamp(chance / 100, 0.1, 1), 1)
	Kit.corner(fill, UDim.new(0, 12))
	local percent = words("Percent", row, s.text + 4)
	percent.AnchorPoint = Vector2.new(1, 0)
	percent.Position = UDim2.fromScale(1, 0)
	percent.Size = UDim2.fromOffset(percentW, s.chance)
	percent.TextColor3 = if chance >= 100 then Kit.TICK_STRONG else Kit.INK
	fit(percent, `{chance}%`, s.text + 4)
	if bright() then
		track.BackgroundColor3 = BrightRow.TRACK
	end
end

-- The spare pets: each with the share of the chance it adds; a tap puts it in the crew or takes it out.
local function drawPicker(
	parent: Instance,
	expedition: ExpeditionRules.Expedition,
	spare: { CrateRules.Pet },
	w: number,
	h: number,
	s: Sizes,
	tap: number
)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Picker"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarImageColor3 = Kit.LINE_STRONG
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	scroll.Size = UDim2.fromOffset(w, h)
	scroll.Parent = parent
	if #spare == 0 then
		local note = words("Note", scroll, s.line, true)
		note.Size = UDim2.new(1, 0, 0, h)
		note.TextWrapped = true
		note.TextColor3 = Kit.INK_SOFT
		note.Text = if #pets == 0
			then "No pets yet. Open crates to find some!"
			else "No spare pets. Pets beside you or a helper stay home."
		scroll.CanvasSize = UDim2.new()
		scroll.ScrollBarThickness = 0
		return
	end
	local holder = frame("Tiles", scroll)
	local tile = math.max(s.pet, tap)
	local cellH = tile + s.badgeH
	local side, shareY = tile - 10, tile - 2
	local short = h - 2 * EDGE - cellH
	if short < 0 and LiveFlags.isOn("menuTidy") then
		-- (menuTidy, issue 4372) the smallest phone's list is lower than one tile and cut every "+40%" in half: the
		-- tile is as tall as the list, and its picture gives way to the number
		cellH = math.max(cellH + short, tap)
		shareY = cellH - s.badgeH
		side = math.min(side, shareY - 3)
	end
	local perRow = math.max(1, math.floor((w - SCROLL_BAR - 2 * EDGE + s.gap) / (tile + s.gap)))
	local rows = math.ceil(#spare / perRow)
	local content = rows * (cellH + s.gap) - s.gap + 2 * EDGE
	holder.Size = UDim2.new(1, -SCROLL_BAR, 0, content)
	local edgePad = Instance.new("UIPadding")
	edgePad.PaddingTop, edgePad.PaddingBottom = UDim.new(0, EDGE), UDim.new(0, EDGE)
	edgePad.PaddingLeft, edgePad.PaddingRight = UDim.new(0, EDGE), UDim.new(0, EDGE)
	edgePad.Parent = holder
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.CellSize = UDim2.fromOffset(tile, cellH)
	grid.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	grid.Parent = holder
	for order, pet in spare do
		local chosen = table.find(picked, pet.id) ~= nil
		local rarity = CrateRules.rarityOf(pet.kind) or "Common"
		local button = Instance.new("TextButton")
		button.Name = `Pet{pet.id}`
		button.Text = ""
		button.LayoutOrder = order
		button.BackgroundColor3 = if chosen then PICKED else CARD
		Kit.corner(button, UDim.new(0, 12))
		local edge = Kit.stroke(button, if chosen then 5 else 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = Kit.RARITY[rarity] or Kit.INK
		button.Parent = holder
		local pic = face(pet.kind, button, side)
		pic.Position = UDim2.fromOffset((tile - side) / 2, math.min(5, (shareY - side) / 2 + 1))
		local share = words("Share", button, s.small)
		share.Position = UDim2.fromOffset(2, shareY)
		share.Size = UDim2.fromOffset(tile - 4, s.badgeH)
		share.TextColor3 = Kit.GAIN_STRONG
		fit(share, `+{Board.share(pet, expedition, sure())}%`, s.small)
		if bright() then
			local rim = edge.Color
			BrightRow.paint(
				button,
				if chosen then BrightRow.YELLOW else BrightRow.of(Kit.RARITY[rarity] or Kit.INK)
			)
			if chosen then
				edge.Color = rim -- a picked pet is yellow and keeps its rarity round it
			end
			BrightRow.words(button)
		end
		local id = pet.id
		button.Activated:Connect(function()
			picked = ExpeditionViewRules.toggle(picked, id)
			redraw()
		end)
	end
	scroll.CanvasSize = UDim2.fromOffset(0, content)
	scroll.ScrollBarThickness = if content > h then SCROLL_BAR else 0
end

-- The crew page's foot: the four crew slots (a tap takes a pet out), Auto fill and Send.
local function drawFoot(
	parent: Instance,
	expedition: ExpeditionRules.Expedition,
	summary: ExpeditionViewRules.Summary,
	w: number,
	s: Sizes,
	tap: number
)
	local foot = frame("Foot", parent)
	foot.LayoutOrder = 3
	local h = math.max(tap, s.slot)
	foot.Size = UDim2.fromOffset(w, h)
	list(foot, true, s.gap)
	local slots = ExpeditionViewRules.slots(picked, pets)
	for index, slot in slots do
		local button = Instance.new("TextButton")
		button.Name = `Slot{index}`
		button.Text = if slot.petId then "" else "+"
		button.Font = Kit.FONT
		button.TextSize = s.text + 4
		button.TextColor3 = Kit.INK_SOFT
		Kit.minText(button)
		button.LayoutOrder = index
		button.BackgroundColor3 = if slot.petId then PICKED else OFF
		Kit.corner(button, UDim.new(0, 12))
		local edge = Kit.stroke(button, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		if slot.rarity then
			edge.Color = Kit.RARITY[slot.rarity] or Kit.INK
			if bright() then
				BrightRow.paint(button, BrightRow.of(Kit.RARITY[slot.rarity] or Kit.INK))
			end
		end
		button.Size = UDim2.fromOffset(h, h)
		button.Parent = foot
		if slot.petId and slot.kind then
			local pic = face(slot.kind, button, h - 10)
			pic.Position = UDim2.fromOffset(5, 5)
			local id = slot.petId
			button.Activated:Connect(function()
				picked = ExpeditionViewRules.toggle(picked, id)
				redraw()
			end)
		end
	end
	local rest = w - 4 * h - 6 * s.gap
	local best = Window.button("Best", "Auto fill", foot, PINK_TOP, PINK_BOTTOM)
	best.LayoutOrder = 10
	best.Size = UDim2.fromOffset(math.floor(rest * 0.45), h)
	best.TextSize = s.line
	buttonPic(best, "Bolt", math.floor(rest * 0.45), h)
	best.Activated:Connect(function()
		picked = {}
		for _, pet in ExpeditionRules.autoFill(spareList(), expedition, sure()) do
			table.insert(picked, pet.id)
		end
		redraw()
	end)
	local startW = rest - math.floor(rest * 0.45)
	local startSays = summary.startText
	if
		startSays == ExpeditionViewRules.ALL_OUT
		and LiveFlags.isOn("menuTidy")
		and wideOf(startSays, s.text) + 24 > startW
	then
		-- (menuTidy, issue 4372) on a phone the long words ran over the button's edge and into Auto fill
		startSays = "Full"
	end
	local start = Window.button("Start", startSays, foot, GREEN_TOP, GREEN_BOTTOM)
	start.LayoutOrder = 11
	start.Size = UDim2.fromOffset(startW, h)
	start.TextSize = s.text
	start.AutoButtonColor = summary.canStart
	start.BackgroundTransparency = if summary.canStart then 0 else 0.45
	start:SetAttribute("CanStart", summary.canStart)
	if summary.canStart then
		start.Text = "Send"
	end
	buttonPic(
		start,
		if summary.canStart
			then "Check"
			elseif summary.startText == "Pick pets" then "Pets"
			else "Lock",
		startW,
		h
	)
	start.Activated:Connect(function()
		local check = ExpeditionViewRules.summary(view, current(), picked, pets, sure())
		if not check.canStart then
			return
		end
		local ids = table.clone(picked)
		go("board", nil)
		send(expedition.key, ids)
	end)
end

local function drawCrew(parent: Frame, inner: number, height: number, s: Sizes, tap: number)
	local expedition = current()
	local theme = Board.theme(expedition.key)
	local layout = list(parent, false, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local topH = math.max(s.top, tap)
	local top = frame("Top", parent)
	top.LayoutOrder = 1
	top.Size = UDim2.fromOffset(inner, topH)
	local back = Window.button("Back", "< Back", top, PINK_TOP, PINK_BOTTOM)
	back.Size = UDim2.fromOffset(math.floor(s.text * 5), topH)
	back.TextSize = s.line
	back.Activated:Connect(function()
		go("board", nil)
	end)
	local backW = math.floor(s.text * 5)
	local pic = icon(theme.icon, top, topH - 6)
	pic.Position = UDim2.fromOffset(backW + 10, 3)
	local spare = spareList()
	picked = ExpeditionViewRules.keepPicks(picked, spare)
	local crew: { CrateRules.Pet } = {}
	local found = byId()
	for _, id in picked do
		local pet = found[id]
		if pet then
			table.insert(crew, pet)
		end
	end
	local need = Board.need(expedition, crew)
	local needW = if need then math.floor(inner * 0.34) else 0
	local nameX = backW + topH + 14
	local name = words("Name", top, s.text)
	name.Position = UDim2.fromOffset(nameX, 0)
	name.Size = UDim2.fromOffset(inner - nameX - needW - 8, math.floor(topH * 0.56))
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextColor3 = Color3.fromHex(theme.ink)
	fit(name, expedition.name, s.text)
	local sub = words("Sub", top, s.small, true)
	sub.Position = UDim2.fromOffset(nameX, math.floor(topH * 0.56))
	sub.Size = UDim2.fromOffset(inner - nameX - needW - 8, topH - math.floor(topH * 0.56))
	sub.TextXAlignment = Enum.TextXAlignment.Left
	local timeText = ExpeditionViewRules.timeText(expedition.minutes * 60)
	local subW = inner - nameX - needW - 8
	local long = `{theme.level} · {timeText} · {expedition.theme}`
	-- the theme line only where it fits whole; the level and time always
	fit(sub, if #long * s.small * 0.5 <= subW then long else `{theme.level} · {timeText}`, s.small)
	if need then
		local chip = panel("Need", top, if need.met then PICKED else NEED_NO, 2)
		chip.AnchorPoint = Vector2.new(1, 0.5)
		chip.Position = UDim2.fromScale(1, 0.5)
		chip.Size = UDim2.fromOffset(needW, math.min(topH - 6, s.line * 2 + 8))
		local mark = icon(if need.met then "Check" else "Lock", chip, s.line + 4)
		mark.AnchorPoint = Vector2.new(0, 0.5)
		mark.Position = UDim2.new(0, 6, 0.5, 0)
		local needText = words("Text", chip, s.small)
		needText.Position = UDim2.fromOffset(s.line + 14, 0)
		needText.Size = UDim2.new(1, -(s.line + 18), 1, 0)
		needText.TextXAlignment = Enum.TextXAlignment.Left
		fit(needText, need.text, s.small)
	end
	local colH = height - topH - s.gap
	local columns = frame("Columns", parent)
	columns.LayoutOrder = 2
	columns.Size = UDim2.fromOffset(inner, colH)
	list(columns, true, s.gap)
	local leftW = math.floor(inner * 0.38)
	drawRewards(columns, expedition, leftW, colH, s)
	local rightW = inner - leftW - s.gap
	local right = frame("Crew", columns)
	right.LayoutOrder = 2
	right.Size = UDim2.fromOffset(rightW, colH)
	list(right, false, s.gap)
	local summary = ExpeditionViewRules.summary(view, expedition, picked, pets, sure())
	drawChance(right, summary.chance, rightW, s)
	local footH = math.max(tap, s.slot)
	drawPicker(right, expedition, spare, rightW, colH - s.chance - footH - 2 * s.gap, s, tap)
	drawFoot(right, expedition, summary, rightW, s, tap)
end

-- What a crew brought home, big; then Send again (the same crew, while every pet can go) or Done.
local function drawResult(
	parent: Frame,
	result: Board.Result,
	inner: number,
	height: number,
	s: Sizes,
	tap: number
)
	local box = panel("Result", parent, if result.success then PICKED else CARD, 3)
	box.Size = UDim2.fromOffset(inner, height)
	local layout = list(box, false, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local title = words("Title", box, s.text + 10)
	title.LayoutOrder = 1
	title.Size = UDim2.fromOffset(inner - 24, s.text + 16)
	title.TextColor3 = if result.success then Kit.TICK_STRONG else Kit.INK
	fit(title, `{result.name}: {result.title}`, s.text + 10)
	local prizeH = math.clamp(height - 3 * (s.text + 16) - tap - 5 * s.gap, 48, 120)
	local prizes = frame("Prizes", box)
	prizes.LayoutOrder = 2
	prizes.Size = UDim2.fromOffset(inner - 24, prizeH)
	local prizeList = list(prizes, true, s.gap * 2)
	prizeList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	prizeList.VerticalAlignment = Enum.VerticalAlignment.Center
	local coinChip = panel("CoinsChip", prizes, READY, 2)
	coinChip.LayoutOrder = 1
	local coinW = prizeH + math.floor(s.coins * 0.7 * (#result.coins + 2)) + 16
	coinChip.Size = UDim2.fromOffset(coinW, prizeH)
	icon("Coins", coinChip, prizeH - 12).Position = UDim2.fromOffset(6, 6)
	local amount = words("Amount", coinChip, s.coins + 4)
	amount.Position = UDim2.fromOffset(prizeH, 0)
	amount.Size = UDim2.fromOffset(coinW - prizeH - 8, prizeH)
	amount.TextColor3 = Kit.GOLD_INK
	fit(amount, `+{result.coins}`, s.coins + 4)
	if result.icon then
		local item = panel("ItemChip", prizes, PANEL, 2)
		item.LayoutOrder = 2
		item.Size = UDim2.fromOffset(prizeH, prizeH)
		icon(result.icon, item, prizeH - 12).Position = UDim2.fromOffset(6, 6)
	end
	local line = words("Line", box, s.text)
	line.LayoutOrder = 3
	line.Size = UDim2.fromOffset(inner - 24, s.text + 8)
	fit(line, result.line, s.text)
	local faces = frame("Pets", box)
	faces.LayoutOrder = 4
	local faceSide = math.max(s.pet - 10, 40)
	faces.Size = UDim2.fromOffset(inner - 24, faceSide)
	local facesList = list(faces, true, s.gap)
	facesList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local found = byId()
	for order, id in result.pets do
		local pet = found[id]
		if pet then
			face(pet.kind, faces, faceSide).LayoutOrder = order
		end
	end
	local buttons = frame("Buttons", box)
	buttons.LayoutOrder = 5
	buttons.Size = UDim2.fromOffset(inner - 24, tap)
	local buttonsList = list(buttons, true, s.gap * 2)
	buttonsList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local again = Board.sendAgain(view, result.key, result.pets, pets)
	local buttonW = math.floor(s.text * 7)
	if LiveFlags.isOn("menuTidy") then
		-- (issue 4372) with Roblox's largest text "Send again" ran over its button's edges
		buttonW = math.min(
			math.floor(buttonW * Comfort.textScale(s.text)),
			math.floor((inner - 24 - s.gap * 2) / 2)
		)
	end
	if again then
		local sendAgain = Window.button("SendAgain", "Send again", buttons, GREEN_TOP, GREEN_BOTTOM)
		sendAgain.LayoutOrder = 1
		sendAgain.Size = UDim2.fromOffset(buttonW, tap)
		sendAgain.TextSize = s.text
		local key, ids = result.key, again
		sendAgain.Activated:Connect(function()
			table.remove(results, 1)
			send(key, ids)
			redraw()
		end)
	end
	local done = Window.button("Done", "Done", buttons, BUTTER_TOP, BUTTER_BOTTOM)
	done.LayoutOrder = 2
	done.Size = UDim2.fromOffset(buttonW, tap)
	done.TextSize = s.text
	done.Activated:Connect(function()
		table.remove(results, 1)
		redraw()
	end)
	if bright() then
		BrightRow.paint(box, if result.success then BrightRow.TEAL else BrightRow.BLUE)
		BrightRow.words(box)
	end
end

-- Everything the drawing depends on, as one line: a redraw of the same thing is skipped, so a tap is never lost.
local function signature(scale: number, width: number, height: number): string
	local crews = {}
	for _, card in Board.crewCards(view, now()) do
		table.insert(crews, `{card.slot}{card.key or ""}{if card.ready then "R" else ""}`)
	end
	local spare = {}
	for _, pet in spareList() do
		table.insert(spare, pet.id)
	end
	local wins = {}
	for key, count in view.wins do
		table.insert(wins, `{key}{count}`)
	end
	table.sort(wins)
	local first = results[1]
	return table.concat({
		page,
		selected,
		table.concat(picked, ","),
		table.concat(spare, ","),
		table.concat(crews, ";"),
		table.concat(wins, ","),
		view.nextBow or "",
		if sure() then "sure" else "",
		if sayCollect() then "say" else "",
		tostring(bright()),
		tostring(LiveFlags.isOn("menuTidy")),
		tostring(scale),
		tostring(width),
		tostring(height),
		tostring(#pets),
		tostring(Comfort.textAdded()),
		tostring(#results),
		if first then `{first.key}{first.coins}` else "",
	}, "|")
end

redraw = function()
	local w, host = window, root
	if w == nil or host == nil then
		return
	end
	if page == "crew" and Board.full(view, LiveFlags.isOn) then
		page, picked = "board", {} -- (tripFull) the last free crew left while this page showed
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local room = screen(scale)
	local width = math.min(Window.wide(s.width, w), room.X - SCREEN_MARGIN)
	local band = s.band
	local height = math.clamp(math.floor(room.Y - TOP_ROOM - band - 2 * s.pad), 220, s.most)
	local sig = signature(scale, width, height)
	if sig == lastSig then
		tick()
		return
	end
	lastSig = sig
	Window.fit(w, width, band, s.title, s.badge, nil)
	local p = pad
	if p then
		local edge = UDim.new(0, s.pad)
		p.PaddingLeft, p.PaddingRight, p.PaddingTop, p.PaddingBottom =
			edge, edge, UDim.new(0, s.pad + 2), edge
	end
	local inner = width - 2 * s.pad
	local tap = math.ceil(MIN_TAP / scale)
	for _, child in host:GetChildren() do
		child:Destroy()
	end
	bars = {}
	host.Size = UDim2.fromOffset(inner, height)
	local first = results[1]
	if first then
		drawResult(host, first, inner, height, s, tap)
	elseif page == "crew" then
		drawCrew(host, inner, height, s, tap)
	else
		drawBoard(host, inner, height, s, tap)
	end
end

-- Takes over `w`'s body: `bodyPad` is its UIPadding, the old pieces are hidden by the caller.
function ExpeditionBoard.attach(w: Window.Window, bodyPad: UIPadding)
	window, pad = w, bodyPad
	if root == nil then
		local made = frame("Board", w.body)
		made.LayoutOrder = 20
		root = made
	end
end

function ExpeditionBoard.setShown(shown: boolean)
	local host = root
	if host then
		host.Visible = shown
	end
	if not shown and not bright() then -- (tripBright) else the drawing stays for the next open
		lastSig = ""
	end
end

function ExpeditionBoard.set(
	newView: ExpeditionViewRules.View,
	newSkew: number,
	newPets: { CrateRules.Pet }
)
	view, skew, pets = newView, newSkew, newPets
end

function ExpeditionBoard.onStart(fn: (key: string, ids: { number }) -> ())
	startFn = fn
end

function ExpeditionBoard.onCollect(fn: (slot: number) -> ())
	collectFn = fn
end

-- A fresh open starts on the board.
function ExpeditionBoard.opened()
	page = "board"
	picked = {}
	if not bright() then
		lastSig = "" -- (tripBright) else opening again draws only what changed
	end
end

-- A crew checked in: its result waits on top of the pages until Done or Send again.
function ExpeditionBoard.addResult(
	key: string,
	success: boolean,
	coins: number,
	reward: string,
	what: string,
	crewPets: { number }
)
	local result = Board.result(key, success, coins, reward, what, crewPets)
	if result then
		table.insert(results, result)
	end
end

ExpeditionBoard.redraw = function()
	redraw()
end

-- (tripTeach, issue 4202) What the first trip's pointer reads, and nothing more: the page that shows now ("board",
-- "crew" or "result"; nil while the board is not shown) and whether the crew page's picked crew can go.
function ExpeditionBoard.look(): (string?, boolean)
	local host = root
	if host == nil or not host.Visible then
		return nil, false
	end
	if results[1] then
		return "result", false
	end
	if page ~= "crew" then
		return "board", false
	end
	return "crew", ExpeditionViewRules.summary(view, current(), picked, pets, sure()).canStart
end

-- (tripTeach) The one button of a step as it is drawn now, or nil: "easy" the first expedition's card, "fill" Auto
-- fill, "send" Send, "collect" a back crew's Collect. A redraw makes new buttons, so the caller asks again.
local PIECES = table.freeze({
	easy = `Trip{ExpeditionRules.LIST[1].key}`,
	fill = "Best",
	send = "Start",
	collect = "Collect",
}) :: { [string]: string }

function ExpeditionBoard.piece(step: string): GuiObject?
	local host, name = root, PIECES[step]
	if host == nil or name == nil or not host.Visible then
		return nil
	end
	local found = host:FindFirstChild(name, true)
	return if found and found:IsA("GuiObject") then found :: GuiObject else nil
end

return ExpeditionBoard
