--!strict
-- PassPitch (switch passPitch, issue 4616): the Shop's CatPass tab, drawn to sell the pass at a glance. From the top:
-- one card with a big price button in its middle and a picture of what you get on each side, then every paid reward as
-- a picture card (a cat wearing it, or the spa with it) with its name and level, then the coins and Finish nows added
-- up, one plain line on how levels fill, and the way into the CatPass window. Paid rewards only: the free track is in
-- the CatPass window. What is shown: shared/PassPitchRules. No timer, no pulse, no pressure words, and a crossed out
-- price only while the sale is real (SaleRules).
--
--   PassPitch.on()                   the switch
--   PassPitch.preload()              fetches the pictures once, as the Shop opens, so the tab is drawn whole
--   PassPitch.draw(page, pitch)      draws into the tab's scroll page; false when the season has nothing to show
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassInfoViewRules = require(Shared:WaitForChild("CatPassInfoViewRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CatPassViewRules = require(Shared:WaitForChild("CatPassViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnPriceRules = require(Shared:WaitForChild("OwnPriceRules"))
local PassPitchRules = require(Shared:WaitForChild("PassPitchRules"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local Products = require(Shared:WaitForChild("Products"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local PassPitch = {}

-- Design px: a full window, a phone held sideways, a very short phone.
local SIZES = {
	full = {
		hero = 236,
		title = 32,
		line = 20,
		buyW = 330,
		buyH = 92,
		price = 42,
		was = 30,
		card = 190,
		shape = 1.5, -- a card's picture: its width over its height (they are drawn at 1.5 and cropped)
		beside = false, -- the level stands beside the name, not under it, where every name has the room
		name = 20,
		level = 17,
		note = 18,
		open = 50,
		gap = 12,
	},
	short = {
		hero = 136,
		title = 24,
		line = 16,
		buyW = 250,
		buyH = 64,
		price = 32,
		was = 23,
		card = 150,
		shape = 1.9,
		beside = true,
		name = 17,
		level = 15,
		note = 16,
		open = 46,
		gap = 8,
	},
	tiny = {
		hero = 130,
		title = 22,
		line = 15,
		buyW = 230,
		buyH = 60,
		price = 29,
		was = 21,
		card = 150,
		shape = 1.9,
		beside = false,
		name = 17,
		level = 15,
		note = 16,
		open = 46,
		gap = 8,
	},
}
type Sizes = typeof(SIZES.full)

local RIM = 4 -- each side of the page: the cards' outlines stand inside the list's edge
local HERO_FILL, HERO_LIGHT = Color3.fromHex("FFE7A0"), Color3.fromHex("FFFBEA")
local CARD_FILL, CARD_EDGE = Color3.fromHex("FFFBEA"), Color3.fromHex("F2B630")
local BACK = Color3.fromHex("FFE9B0") -- behind a picture while it loads
local BUY_TOP, BUY_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local OPEN_TOP, OPEN_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("FFE7EF")
local SALE_RED = Color3.fromHex("E83A3A")
local LEVEL_SHARE = 0.36 -- of a card's words, the level's part where it stands beside the name
local SLACK = 1.15 -- a phone draws words a little wider than they are measured

export type Pitch = {
	state: CatPassRules.State,
	price: number?, -- the pass's price as Roblox holds it, nil while it does not sell
	width: number,
	short: boolean,
	buy: () -> (),
	open: () -> (),
}

function PassPitch.on(): boolean
	return LiveFlags.isOn(PassPitchRules.FLAG)
end

local fetched = 0 -- the season whose pictures were asked for: a game may be open as a season changes
function PassPitch.preload()
	if not PassPitch.on() then
		return
	end
	local season = CatPassRules.seasonAt(CatPassRules.now())
	if season == nil or season.number == fetched then
		return
	end
	fetched = season.number
	local labels: { Instance } = {}
	for _, card in PassPitchRules.cards(CatPassRules.rewards(season, CatPassRules.PAID)) do
		if card.picture ~= "" then
			local label = Instance.new("ImageLabel")
			label.Image = card.picture
			table.insert(labels, label)
		end
	end
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, labels)
		for _, label in labels do
			label:Destroy()
		end
	end)
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- One line of ink words in a box `room` wide: drawn at `size` when it fits, smaller when it does not.
local function words(
	name: string,
	parent: Instance,
	text: string,
	size: number,
	room: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.TextColor3 = Kit.INK
	l.Size = UDim2.fromOffset(room, math.ceil(size * 1.3))
	l.Text = text
	Kit.minText(l)
	l.Parent = parent
	local wide = TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X * SLACK
	local fit = if wide > room then size * room / wide else size
	SmallFit.keep(l, math.floor(fit) / SmallFit.grow())
	return l
end

local function list(parent: Instance, across: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if across
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

-- The reward's picture filling `box`, or its icon in the middle while it has none.
local function picture(card: PassPitchRules.Card, box: Frame)
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = BACK
	Kit.corner(box, UDim.new(0, 12))
	if card.picture ~= "" and not Icons.hasFailed(card.picture) then
		local image = Instance.new("ImageLabel")
		image.Name = "Picture"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.ScaleType = Enum.ScaleType.Crop
		image.Image = card.picture
		Kit.corner(image, UDim.new(0, 12))
		image.Parent = box
		return
	end
	local holder = frame("Holder", box)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(0.84, 0.84)
	local fit = Instance.new("UIAspectRatioConstraint")
	fit.Parent = holder
	Icons.draw(card.icon, holder)
end

-- (ownPrice) the sale is about the store's price; `price` is what this player pays
local function saleOf(product: string, price: number): PassPitchRules.Sale?
	local store = OwnPriceRules.store(function(attribute: string): unknown
		return ReplicatedStorage:GetAttribute(attribute)
	end, Products.PRICE_PREFIX .. product)
	return PassPitchRules.sale(
		product,
		price,
		LiveFlags.isOn,
		nil,
		if type(store) == "number" then store else nil
	)
end

local function buyButton(
	parent: Instance,
	pitch: Pitch,
	price: number,
	s: Sizes,
	width: number
): TextButton
	local season = CatPassRules.season(pitch.state.season)
	local sale = if season then saleOf(season.product, price) else nil
	local button = Window.button("Buy", "", parent, BUY_TOP, BUY_BOTTOM)
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	button:SetAttribute(
		"Says",
		if sale
			then `Buy the CatPass for {price} Robux, was {sale.was}`
			else `Buy the CatPass for {price} Robux`
	)
	button.Size = UDim2.fromOffset(width, s.buyH)
	local row = frame("Price", button)
	row.Size = UDim2.fromScale(1, 1)
	list(row, true, 12)
	-- the row's words are measured as drawn, so a larger text size never pushes them out of the button
	local text = ShopViewRules.priceText(price)
	local function wide(what: string, size: number): number
		return TextService:GetTextSize(what, size, Kit.FONT, Vector2.new(10000, 1000)).X * SLACK
	end
	local need = wide(text, s.price)
		+ (if sale then wide(tostring(sale.was), s.was) + 12 else 0)
		+ 36
	local k = math.min(1, width / need) / SmallFit.grow()
	if sale then
		local was = Instance.new("TextLabel")
		was.Name = "Was"
		was.LayoutOrder = 1
		was.BackgroundTransparency = 1
		-- its own size: the red bar on it is wider, and an automatic size would grow round the bar
		was.Size = UDim2.fromOffset(
			math.ceil(wide(tostring(sale.was), s.was * k * SmallFit.grow())),
			math.ceil(s.was * k * SmallFit.grow() * 1.2)
		)
		was.Font = Kit.FONT
		was.TextColor3 = Kit.INK
		was.Text = tostring(sale.was)
		Kit.minText(was)
		SmallFit.keep(was, math.floor(s.was * k))
		was.Parent = row
		local bar = frame("Strike", was)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = SALE_RED
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.52)
		bar.Size = UDim2.new(1, 8, 0, 4)
		bar.Rotation = -10
		bar.ZIndex = was.ZIndex + 1
		Kit.corner(bar, UDim.new(1, 0))
	end
	local label = Kit.outlined("Robux", row)
	label.LayoutOrder = 2
	label.Text = text
	SmallFit.keep(label, math.floor(s.price * k))
	button.Activated:Connect(function()
		pitch.buy()
	end)
	return button
end

local function hero(
	page: Instance,
	pitch: Pitch,
	cards: { PassPitchRules.Card },
	s: Sizes,
	order: number
)
	local card = frame("Hero", page)
	card.LayoutOrder = order
	card.Size = UDim2.fromOffset(pitch.width, s.hero)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(HERO_LIGHT, HERO_FILL)
	shade.Parent = card
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 4).Color = CARD_EDGE

	local middle = math.min(s.buyW, pitch.width - 24)
	-- a picture each side of the price where there is room for one worth looking at
	local side = math.floor((pitch.width - middle) / 2) - 24
	local high = math.min(s.hero - 24, math.floor(side * 1.1))
	local wide = math.min(side, math.floor(high * 1.8)) -- wider than this crops a cat's head and feet
	local inset = 12 + (side - wide) // 2
	if side >= 90 and #cards >= 2 then
		for index, pick in
			{ PassPitchRules.star(cards, "pet"), PassPitchRules.star(cards, "theme") }
		do
			local box = frame(if index == 1 then "Left" else "Right", card)
			box.AnchorPoint = Vector2.new(if index == 1 then 0 else 1, 0.5)
			box.Position =
				UDim2.new(if index == 1 then 0 else 1, if index == 1 then inset else -inset, 0.5, 0)
			box.Size = UDim2.fromOffset(wide, high)
			picture(pick, box)
		end
	end

	local column = frame("Middle", card)
	column.AnchorPoint = Vector2.new(0.5, 0.5)
	column.Position = UDim2.fromScale(0.5, 0.5)
	column.Size = UDim2.new(0, middle, 1, -12)
	list(column, false, if pitch.short then 3 else 8)
	local price = pitch.price
	local sells = price ~= nil and CatPassViewRules.canBuy(pitch.state)
	local title = words(
		"Title",
		column,
		if pitch.state.owned
			then "You have the CatPass"
			elseif sells then "Get the CatPass"
			else "The CatPass", -- (issue 4769) a season whose paid track is not on sale yet asks for nothing
		s.title,
		middle
	)
	title.LayoutOrder = 1
	if sells and price then
		local season = CatPassRules.season(pitch.state.season)
		local sale = if season then saleOf(season.product, price) else nil
		local button = buyButton(column, pitch, price, s, middle)
		button.LayoutOrder = 2
		if sale then
			local says = sale.off or "On sale"
			if sale.ends then
				says ..= `, {string.lower(string.sub(sale.ends, 1, 1))}{string.sub(sale.ends, 2)}`
			end
			local tag = words("Sale", column, says, s.line, middle)
			tag.LayoutOrder = 3
			tag.TextColor3 = SALE_RED
			if pitch.short then
				return -- the sale's line takes the one place under the button
			end
		end
	end
	if not sells and not pitch.state.owned then
		return
	end
	local line = words(
		"Promise",
		column,
		if pitch.state.owned
			then "All yours as you level up"
			else PassPitchRules.promise(pitch.state),
		s.line,
		middle
	)
	line.LayoutOrder = 4
end

local function rewardCard(
	parent: Instance,
	card: PassPitchRules.Card,
	order: number,
	width: number,
	height: number,
	s: Sizes
)
	local tile = frame(card.item, parent)
	tile.LayoutOrder = order
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = CARD_FILL
	Kit.corner(tile, UDim.new(0, 14))
	Kit.stroke(tile, 3).Color = CARD_EDGE
	local box = frame("Pic", tile)
	box.Position = UDim2.fromOffset(5, 5)
	box.Size = UDim2.fromOffset(width - 10, math.floor((width - 10) / s.shape))
	picture(card, box)
	if card.by then
		-- an event prize is given only until the event ends: its picture says the last day
		local tag = frame("By", box)
		tag.BackgroundTransparency = 0
		tag.BackgroundColor3 = CARD_FILL
		tag.Position = UDim2.fromOffset(4, 4)
		tag.ZIndex = 3
		Kit.corner(tag, UDim.new(0, 8))
		local day = words("Day", tag, `By {card.by}`, s.level, width - 34)
		day.ZIndex = 4
		tag.Size = UDim2.fromOffset(
			math.ceil(
				TextService:GetTextSize(day.Text, s.level, Kit.FONT, Vector2.new(10000, 1000)).X
					* SLACK
			) + 12,
			day.Size.Y.Offset + 2
		)
		day.Size = UDim2.fromScale(1, 1)
	end
	local under = 5 + box.Size.Y.Offset + 2
	local room = width - 16
	local levelW = if s.beside then math.floor(room * LEVEL_SHARE) else room
	local name =
		words("Name", tile, card.words, s.name, if s.beside then room - levelW - 4 else room)
	name.Position = UDim2.fromOffset(8, under)
	local level = words("Level", tile, `Level {card.level}`, s.level, levelW)
	level.FontFace = Kit.BODY_FACE
	level.TextColor3 = Kit.INK_SOFT
	if s.beside then
		name.TextXAlignment = Enum.TextXAlignment.Left
		level.TextXAlignment = Enum.TextXAlignment.Right
		level.Position = UDim2.fromOffset(
			8 + room - levelW,
			under + (name.Size.Y.Offset - level.Size.Y.Offset) // 2
		)
	else
		level.Position = UDim2.fromOffset(8, under + name.Size.Y.Offset - 2)
	end
	tile.Size = UDim2.fromOffset(width, height)
end

-- Every card's name can stand beside its level in a card `width` wide without shrinking by more than a tenth.
local function besideFits(cards: { PassPitchRules.Card }, width: number, s: Sizes): boolean
	local room = (width - 16) * (1 - LEVEL_SHARE) - 4
	for _, card in cards do
		local wide =
			TextService:GetTextSize(card.words, s.name, Kit.FONT, Vector2.new(10000, 1000)).X
		if wide * SLACK * 0.9 > room then
			return false
		end
	end
	return true
end

local function cardHeight(width: number, s: Sizes): number
	return 5
		+ math.floor((width - 10) / s.shape)
		+ 2
		+ math.ceil(s.name * 1.3)
		+ (if s.beside then 0 else math.ceil(s.level * 1.3) - 2)
		+ 5
end

local function note(
	page: Instance,
	name: string,
	text: string,
	order: number,
	width: number,
	s: Sizes
)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.LayoutOrder = order
	label.BackgroundTransparency = 1
	label.FontFace = Kit.BODY_FACE
	label.TextColor3 = Kit.INK_SOFT
	label.TextWrapped = true
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.fromOffset(width, 0)
	label.Text = text
	Kit.minText(label)
	SmallFit.keep(label, s.note)
	label.Parent = page
end

-- The coins and the 2x coins time (the Finish nows with noSkipRewards off) of the whole paid track, a picture and a
-- number each.
local function extras(
	page: Instance,
	more: PassPitchRules.Extras,
	order: number,
	width: number,
	s: Sizes
)
	local row = frame("Extras", page)
	row.LayoutOrder = order
	local high = math.ceil(s.name * 1.3) + 18
	row.Size = UDim2.fromOffset(width, high)
	list(row, true, PassPitchRules.GAP)
	local half = math.floor((width - PassPitchRules.GAP) / 2)
	for index, one in
		{
			{ icon = "Coins", text = `+{PassPitchRules.grouped(more.coins)} coins` },
			if more.boost > 0
				then {
					icon = "ShopCoins2x",
					text = `+{PassPitchRules.boostText(more.boost)} of 2x coins`,
				}
				else { icon = "Finish", text = `+{more.finishes} Finish now` },
		}
	do
		local chip = frame(one.icon, row)
		chip.LayoutOrder = index
		chip.Size = UDim2.fromOffset(half, high)
		chip.BackgroundTransparency = 0
		chip.BackgroundColor3 = CARD_FILL
		Kit.corner(chip, UDim.new(0, 14))
		Kit.stroke(chip, 3).Color = CARD_EDGE
		local pic = frame("Pic", chip)
		pic.AnchorPoint = Vector2.new(0, 0.5)
		pic.Position = UDim2.new(0, 10, 0.5, 0)
		pic.Size = UDim2.fromOffset(high - 10, high - 10)
		Icons.draw(one.icon, pic)
		local label = words("Words", chip, one.text, s.name, half - high - 18)
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.new(0, high + 8, 0.5, 0)
		label.TextXAlignment = Enum.TextXAlignment.Left
	end
end

-- (shopPage, issue 4752) The CatPass on one wide card of the Shop's page: the season's best reward as the big picture at
-- the left, the name and the promise over a row of more rewards, the price at the right with the way into the CatPass
-- under it. `card` is the coloured card (`high` tall), `ink` how its words are written on it. Returns the price button's
-- holder; nil when the season has nothing to show.
local BRIEF_INSET, BRIEF_GAP = 14, 12
local BRIEF_LEAST = 64 -- design px: a reward narrower than this is not drawn
function PassPitch.brief(
	card: Frame,
	pitch: Pitch,
	high: number,
	buyW: number,
	tap: number,
	ink: (label: TextLabel) -> ()
): Frame?
	local season = CatPassRules.season(pitch.state.season)
	local cards: { PassPitchRules.Card } = {}
	if season then
		cards = PassPitchRules.cards(CatPassRules.rewards(season, CatPassRules.PAID))
	end
	if #cards == 0 then
		return nil
	end
	local _, _, tiny = Kit.screenScale()
	local s: Sizes = if tiny then SIZES.tiny elseif pitch.short then SIZES.short else SIZES.full
	local bigH = high - 2 * BRIEF_INSET
	local bigW = math.floor(math.min(bigH * 1.4, pitch.width * 0.28))
	local star = PassPitchRules.star(cards, "pet")
	local big = frame("Big", card)
	big.Position = UDim2.fromOffset(BRIEF_INSET, BRIEF_INSET)
	big.Size = UDim2.fromOffset(bigW, bigH)
	picture(star, big)
	Kit.stroke(big, 3).Color = CARD_EDGE

	local left = BRIEF_INSET + bigW + BRIEF_GAP
	local room = pitch.width - left - BRIEF_GAP - buyW - BRIEF_INSET
	local column = frame("Words", card)
	column.Position = UDim2.fromOffset(left, 0)
	column.Size = UDim2.new(0, room, 1, 0)
	local stack = list(column, false, 4)
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Left
	local price = pitch.price
	local sells = price ~= nil and CatPassViewRules.canBuy(pitch.state)
	local title = words(
		"Name",
		column,
		if pitch.state.owned then "You have the CatPass" else "CatPass",
		s.title,
		room
	)
	title.LayoutOrder = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	ink(title)
	local says = words(
		"What",
		column,
		if pitch.state.owned
			then "All yours as you level up"
			else PassPitchRules.promise(pitch.state),
		s.line,
		room
	)
	says.LayoutOrder = 2
	says.TextXAlignment = Enum.TextXAlignment.Left
	ink(says)
	-- more of its rewards, as many as stand beside each other at a size worth looking at
	local rowH = high - 2 * BRIEF_INSET - title.Size.Y.Offset - says.Size.Y.Offset - 8
	local each = math.max(math.floor(rowH * 1.4), BRIEF_LEAST)
	local others: { PassPitchRules.Card } = {}
	local best = PassPitchRules.star(cards, "theme")
	for _, one in cards do
		if one ~= star and one ~= best and one.picture ~= "" and one.by == nil then
			table.insert(others, one)
		end
	end
	table.insert(others, 1, best)
	local most = math.min(#others, (room + BRIEF_GAP) // (each + BRIEF_GAP), PassPitchRules.MOST)
	if rowH >= BRIEF_LEAST / 2 and most > 0 then
		local row = frame("Rewards", column)
		row.LayoutOrder = 3
		row.Size = UDim2.fromOffset(room, rowH)
		list(row, true, BRIEF_GAP).HorizontalAlignment = Enum.HorizontalAlignment.Left
		for index = 1, most do
			local box = frame(`Reward{index}`, row)
			box.LayoutOrder = index
			box.Size = UDim2.fromOffset(each, rowH)
			picture(others[index], box)
			Kit.stroke(box, 3).Color = CARD_EDGE
		end
	end

	local side = frame("Side", card)
	side.AnchorPoint = Vector2.new(1, 0.5)
	side.Position = UDim2.new(1, -BRIEF_INSET, 0.5, 0)
	side.Size = UDim2.fromOffset(buyW, high - 2 * BRIEF_INSET)
	list(side, false, if pitch.short then 6 else 10)
	local holder = frame("Button", side)
	holder.LayoutOrder = 1
	local wide = table.clone(s :: any) :: Sizes
	wide.buyH = math.max(tap, math.min(s.buyH, high - 2 * BRIEF_INSET - tap - 10))
	if sells and price then
		-- a place of its own size round the button, so the button can grow in it
		holder.Size = UDim2.fromOffset(buyW, wide.buyH)
		local grows = frame("Grow", holder)
		grows.AnchorPoint = Vector2.new(0.5, 0.5)
		grows.Position = UDim2.fromScale(0.5, 0.5)
		grows.Size = UDim2.fromScale(1, 1)
		buyButton(grows, pitch, price, wide, buyW)
	else
		holder.Visible = false
	end
	local open = Window.button("Open", "See every level", side, OPEN_TOP, OPEN_BOTTOM)
	open.LayoutOrder = 2
	open.Size = UDim2.fromOffset(buyW, tap)
	open.TextColor3 = Kit.INK
	open.TextStrokeTransparency = 1
	open.TextSize = s.name
	open:SetAttribute("Says", "Open the CatPass")
	open.Activated:Connect(function()
		pitch.open()
	end)
	return holder
end

function PassPitch.draw(page: ScrollingFrame, given: Pitch): boolean
	local pitch = table.clone(given)
	pitch.width -= 2 * RIM
	local season = CatPassRules.season(pitch.state.season)
	if season == nil then
		return false
	end
	local rewards = CatPassRules.rewards(season, CatPassRules.PAID)
	local cards = PassPitchRules.cards(rewards)
	if #cards == 0 then
		return false
	end
	local scale, _, tiny = Kit.screenScale()
	local s: Sizes = if tiny then SIZES.tiny elseif pitch.short then SIZES.short else SIZES.full
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, s.gap)
	layout.Parent = page

	hero(page, pitch, cards, s, 1)

	local gap = PassPitchRules.GAP
	local across = PassPitchRules.columns(pitch.width, s.card)
	local cardW = math.floor((pitch.width - (across - 1) * gap) / across)
	if s.beside and not besideFits(cards, cardW, s) then
		s = table.clone(s :: any) :: Sizes
		s.beside = false
	end
	local cardH = cardHeight(cardW, s)
	local rows = math.ceil(#cards / across)
	for row = 1, rows do
		local line = frame(`Cards{row}`, page)
		line.LayoutOrder = 1 + row
		line.Size = UDim2.fromOffset(pitch.width, cardH)
		list(line, true, gap)
		for index = (row - 1) * across + 1, math.min(#cards, row * across) do
			rewardCard(line, cards[index], index, cardW, cardH, s)
		end
	end

	local claimBy = PassPitchRules.eventNote(cards)
	if claimBy then
		note(page, "EventNote", claimBy, rows + 2, pitch.width, s)
	end
	extras(page, PassPitchRules.extras(rewards), rows + 3, pitch.width, s)
	note(
		page,
		"Note",
		`Each prize unlocks at its level. Quests and washed cats give {PawLess.words()}, and {CatPassRules.LEVEL_POINTS} fill a level. {CatPassInfoViewRules.endsText(
			pitch.state.daysLeft
		)}.`,
		rows + 4,
		pitch.width,
		s
	)
	local open = Window.button("Open", "See every level", page, OPEN_TOP, OPEN_BOTTOM)
	open.LayoutOrder = rows + 5
	open.Size = UDim2.fromOffset(
		math.min(pitch.width, 320),
		math.max(s.open, math.ceil(44 / scale) + 1) -- a 44 px tap at the window's scale
	)
	open.TextColor3 = Kit.INK
	open.TextStrokeTransparency = 1
	open.TextSize = s.name
	open:SetAttribute("Says", "Open the CatPass")
	open.Activated:Connect(function()
		pitch.open()
	end)
	return true
end

return table.freeze(PassPitch)
