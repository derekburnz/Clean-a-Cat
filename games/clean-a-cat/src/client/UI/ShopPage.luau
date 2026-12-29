--!strict
-- ShopPage (switch shopPage, issue 4752; Derek 2026-12-27: "the one menu shop that you scroll through with sections is
-- much better (remove the tabs from left for more space and then just put codes area all the way at bottom"): the Shop
-- as one long page. Titled sections (shared/ShopPageRules says which and in what order), each card its own strong
-- colour with a big picture at the left, few words and a wide price button; a card grows a little under the mouse or a
-- controller's selection. Buying stays UI/ShopWindow's: `ctx.button` draws each button and its tap asks for Roblox's
-- prompt at once.
--
--   ShopPage.draw(grid, ctx)   draws the page, or only the sections whose cards changed: the player's place stays
--   ShopPage.go(id)            scrolls to a section
--   ShopPage.place()           how far down the page stands (design px); ShopPage.back(place) goes there again
--   ShopPage.closed()          the Shop closed: the page is kept for the next opening, which starts at its top
--   ShopPage.forget()          the next draw makes every section again (a switch changed)
--   ShopPage.sectionOf(key)    the section card `key` is in
--
-- Every size is in design px. The page's sections stand at places worked out here, not by a list, so a way in lands on
-- its section in the frame the Shop opens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PackPreviewRules = require(Shared:WaitForChild("PackPreviewRules"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopPageRules = require(Shared:WaitForChild("ShopPageRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PassSales = require(script.Parent:WaitForChild("PassSales"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local ShopLook = require(script.Parent:WaitForChild("ShopLook"))
local ShopMotion = require(script.Parent:WaitForChild("ShopMotion"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local ShopPage = {}

-- Design px: a full window, a phone held sideways, a very short phone. (shopCheapFirst) `pack`, `coins` and `apart` are
-- the Starter Pack's and the lone coin card's heights and the room between sections: both cards stand in the first view.
local SIZES = {
	full = {
		page = 440,
		head = 40,
		headText = 24,
		gap = 14,
		wide = 200,
		pack = 168,
		coins = 130,
		apart = 14,
		card = 146,
		wideName = 34,
		name = 26,
		line = 19,
		buy = 52,
		buyText = 24,
		wideBuyW = 300,
	},
	short = {
		page = 320,
		head = 34,
		headText = 20,
		gap = 12,
		wide = 168,
		pack = 132,
		coins = 104,
		apart = 10,
		card = 136,
		wideName = 28,
		name = 23,
		line = 19,
		buy = 48,
		buyText = 22,
		wideBuyW = 260,
	},
	tiny = {
		page = 280,
		head = 32,
		headText = 19,
		gap = 12,
		wide = 156,
		pack = 128,
		coins = 98,
		apart = 10,
		card = 130,
		wideName = 26,
		name = 22,
		line = 19,
		buy = 46,
		buyText = 21,
		wideBuyW = 240,
	},
}
type Sizes = typeof(SIZES.full)
local TINY_PAGE, TINY_SCREEN = 297, 450 -- a very short phone at least this tall has room for a taller page

local SIDE = 14 -- clear each side of the cards: a card that grows keeps inside the page
local BAR = 8 -- the scroll bar's own strip at the right
local TOP, FOOT = 8, 12
local PAD_FIRST = "GamepadFirst" -- UI/GamepadNav's mark for the button a controller starts on
-- a scroll to a section is held until the page's size has stood still (scrollTo): seconds, share of its size, frames
local STILL_FOR, STILL_WITHIN, AIM_FRAMES, AIM_MOST = 0.15, 0.0005, 3, 1.5
local GAP_EMPTY, EMPTY_LEAST = 12, 110 -- the empty page's note: clear of the codes under it, its least height
local ALWAYS_TALL = 2000 -- design px: more than any screen's window
local INSET = 10 -- inside a card
local RISE = 7 -- a card grows this many design px each side, at most
local RISE_MOST = 0.03
local POP, POP_MOST = 6, 0.05 -- its price button too
local LINE_LEAST = 11 -- screen px: a card's line beside a pet is never smaller
local TIME_GAP, TIME_WIDE = 6, 170 -- the Starter Pack's time left: clear of its price button, its widest
local SLACK = 1.15 -- a phone draws words a little wider than they are measured

local PILL = Color3.fromHex("662E37")
local LINE = Color3.fromHex("F2A9C4")
local GOLD = Color3.fromHex("FFC93C")
local OWNED_TOP, OWNED_BOTTOM = Color3.fromHex("FFFAF0"), Color3.fromHex("EFE6D6")
local LOCK_TOP, LOCK_BOTTOM = Color3.fromHex("F1F1F5"), Color3.fromHex("D9D9E1")
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("FF5A5A")),
	ColorSequenceKeypoint.new(0.2, Color3.fromHex("FFB52E")),
	ColorSequenceKeypoint.new(0.4, Color3.fromHex("FFE94D")),
	ColorSequenceKeypoint.new(0.6, Color3.fromHex("5FDC5A")),
	ColorSequenceKeypoint.new(0.8, Color3.fromHex("4DB8FF")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("FF7ED0")),
})

export type Ctx = {
	sections: { ShopPageRules.Section },
	short: boolean,
	tiny: boolean,
	inner: number, -- the window body's width
	tap: (size: number) -> number, -- a size grown to the 44 px tap
	button: (
		entry: StoreTabRules.Entry,
		parent: Instance,
		height: number,
		textSize: number,
		room: number
	) -> GuiObject,
	info: (entry: StoreTabRules.Entry, pic: GuiObject) -> (),
	-- draws the Codes section into a frame of its width; `mark` changes when what it shows does
	codes: (page: Frame, width: number) -> number,
	codesMark: string,
	starterMark: string, -- what the Starter Pack's card shows besides its own price
	isOn: (flag: string) -> boolean,
	seen: (id: string) -> (), -- half of section `id` stayed on screen for ShopPageRules.SEEN_AFTER
}

type Drawn = { id: string, mark: string, frame: Frame, height: number }
type Page = {
	scroll: ScrollingFrame,
	width: number, -- the scroll's own width, to know how large it is drawn
	size: string, -- what every section's layout hangs on
	drawn: { Drawn },
	tops: { number },
	heights: { number },
	since: { [string]: number }, -- when a section last came into view
}

local page: Page? = nil
local now: Ctx? = nil
local fresh = true -- the Shop closed since the page was last drawn
local goal: number? = nil -- where the page was sent before it was laid out

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function wideOf(text: string, size: number): number
	return TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X * SLACK
end

-- White words with a dark edge, as every word on a coloured card.
local function white(label: TextLabel)
	label.TextColor3 = Kit.WHITE
	local edge = Kit.stroke(label, if label.TextSize >= 24 then 3 else 2.5)
	edge.Color = PILL
end

-- One line of words in a box `room` wide: at `size` where it fits, smaller where it does not.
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
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Size = UDim2.fromOffset(room, math.ceil(size * 1.2))
	l.Text = text
	Kit.minText(l)
	l.Parent = parent
	local wide = wideOf(text, size)
	SmallFit.hold(l, math.floor(if wide > room then size * room / wide else size))
	return l
end

-- (section title) a dark pill with the words and a line on both sides
local function heading(parent: Instance, text: string, width: number, s: Sizes)
	local row = frame("Title", parent)
	row.Size = UDim2.fromOffset(width, s.head)
	local pillW = math.ceil(wideOf(text, s.headText)) + 44
	for index, at in { 0, 1 } do
		local line = frame(`Line{index}`, row)
		line.BackgroundTransparency = 0
		line.BackgroundColor3 = LINE
		line.AnchorPoint = Vector2.new(at, 0.5)
		line.Position = UDim2.fromScale(at, 0.5)
		line.Size = UDim2.fromOffset((width - pillW) // 2 - 12, 4)
		Kit.corner(line, UDim.new(1, 0))
	end
	local pill = frame("Pill", row)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = PILL
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromOffset(pillW, s.head - 2)
	Kit.corner(pill, UDim.new(1, 0))
	local label = words("Text", pill, text, s.headText, pillW - 20)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextColor3 = Kit.WHITE
end

-- A place of `width` by `height` in the page, with the coloured card in it: the card grows inside its place, so nothing
-- beside it moves.
local function cardAt(
	parent: Instance,
	entry: StoreTabRules.Entry,
	x: number,
	y: number,
	width: number,
	height: number
): (Frame, Frame)
	local spot = frame("Spot", parent)
	spot.Position = UDim2.fromOffset(x, y)
	spot.Size = UDim2.fromOffset(width, height)
	local card = frame(entry.key, spot)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 4).Color = PILL
	local look = ShopPageRules.lookOf(entry.key)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = if entry.owned
		then ColorSequence.new(OWNED_TOP, OWNED_BOTTOM)
		elseif entry.locked then ColorSequence.new(LOCK_TOP, LOCK_BOTTOM)
		else ColorSequence.new(Color3.fromHex(look.top), Color3.fromHex(look.bottom))
	shade.Parent = card
	if look.edge and not entry.owned then
		local rim = frame("Rim", card)
		rim.AnchorPoint = Vector2.new(0.5, 0.5)
		rim.Position = UDim2.fromScale(0.5, 0.5)
		rim.Size = UDim2.new(1, -8, 1, -8)
		Kit.corner(rim, UDim.new(0, 14))
		local edge = Kit.stroke(rim, 4)
		edge.Color = if look.edge == "rainbow" then Kit.WHITE else GOLD
		if look.edge == "rainbow" then
			local colours = Instance.new("UIGradient")
			colours.Color = RAINBOW
			colours.Parent = edge
		end
	end
	return spot, card
end

-- The card and its price button grow while picked: by px, not only by share, so a wide one keeps inside what holds it.
local function rise(card: Frame, holder: GuiObject?, width: number, buyW: number)
	ShopMotion.grow(
		card,
		holder,
		1 + math.min(RISE_MOST, 2 * RISE / width),
		1 + math.min(POP_MOST, 2 * POP / buyW)
	)
end

-- The big picture on a soft light, straight on the card's colour.
local function picture(entry: StoreTabRules.Entry, card: Frame, side: number): Frame
	local pic = frame("Pic", card)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, INSET, 0.5, 0)
	pic.Size = UDim2.fromOffset(side, side)
	if not entry.owned and not entry.locked then
		local glow = frame("Glow", pic)
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromScale(0.92, 0.92)
		glow.BackgroundColor3 = Kit.WHITE
		glow.BackgroundTransparency = 0.72
		Kit.corner(glow, UDim.new(1, 0))
	end
	local icon = frame("Icon", pic)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(1, 1)
	local name = ShopPageRules.lookOf(entry.key).icon
	-- the plain picture stands in where the big one is not there
	Icons.draw(if name and Icons.IMAGES[name] then name else entry.icon, icon, entry.locked)
	return pic
end

local function hasInfo(entry: StoreTabRules.Entry): boolean
	return entry.kind == "pass" or entry.kind == "pack" or entry.kind == "everypass"
end

local function onSale(entry: StoreTabRules.Entry): boolean
	return entry.was ~= nil and not entry.owned and not entry.locked
end

-- (shopCheapFirst, issue 5145) the Starter Pack, then 2x Coins and its price, in the first view
local function cheapFirst(ctx: Ctx): boolean
	return ctx.isOn(ShopPageRules.CHEAP_FLAG)
end

-- The height of a card alone in its row.
local function wideHigh(entry: StoreTabRules.Entry, ctx: Ctx, s: Sizes): number
	if not cheapFirst(ctx) then
		return s.wide
	elseif entry.kind == "starter" then
		return s.pack
	end
	return if StoreTabRules.BOOSTS[entry.key] then s.coins else s.wide
end

-- A card's column of words at `left`, `room` wide: the name, then the sale's tag or the one line of what it does.
-- The line under a card's name, "" for none.
local function lineFor(entry: StoreTabRules.Entry, ctx: Ctx): string
	local line = ShopLook.lineOf(entry, ctx.isOn)
	return if line ~= "" then line else StoreTabRules.tagOf(entry.key, ctx.isOn) or ""
end

-- Whether every pack on `each` wide cards has room for a pet in its looks at the right, with its line still
-- large enough to read: all of them show one, or none.
local function showsPets(packs: { StoreTabRules.Entry }, ctx: Ctx, s: Sizes, each: number): boolean
	if not ctx.isOn(PackPreviewRules.FLAG) then
		return false
	end
	local room = each - 4 * INSET - 4 - 2 * (s.card - 2 * INSET)
	local least = LINE_LEAST / Kit.screenScale()
	for _, entry in packs do
		local long = math.max(wideOf(lineFor(entry, ctx), s.line), 1)
		if entry.kind ~= "pack" or s.line * math.min(1, room / long) < least then
			return false
		end
	end
	return true
end

local function said(
	entry: StoreTabRules.Entry,
	card: Frame,
	ctx: Ctx,
	s: Sizes,
	left: number,
	room: number,
	size: number,
	wide: boolean
): (Frame, UIListLayout)
	local column = frame("Words", card)
	column.Position = UDim2.fromOffset(left, 0)
	column.Size = UDim2.new(0, room, 1, 0)
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	stack.Padding = UDim.new(0, 4)
	stack.Parent = column
	local pale = entry.owned or entry.locked == true
	local name = words("Name", column, entry.name, size, room)
	name.LayoutOrder = 1
	if not pale then
		white(name)
	end
	local sale = onSale(entry)
	local line = lineFor(entry, ctx)
	local says = cheapFirst(ctx)
	if line ~= "" and (wide or not sale or says) then
		local what = words("What", column, line, s.line, room)
		what.LayoutOrder = 2
		if not pale then
			white(what)
		end
	end
	if (sale and (wide or not says)) or (wide and entry.save ~= nil) then
		local tag = ShopLook.tag(entry, column, s.line - 2, ctx.isOn, true)
		if tag then
			tag.LayoutOrder = 3
		end
	end
	return column, stack
end

-- A card in a row: the picture at the left, the words and the price button under them at the right.
local function small(
	parent: Instance,
	entry: StoreTabRules.Entry,
	ctx: Ctx,
	s: Sizes,
	x: number,
	y: number,
	width: number,
	pets: boolean
)
	local _, card = cardAt(parent, entry, x, y, width, s.card)
	local side = s.card - 2 * INSET
	-- (looks packs) a pet in the pack's looks at the card's right, where the words keep their room
	local shows: string? = nil
	if pets then
		local pics = PackPreviewRules.picsOf(entry.key)
		if pics[1] then
			shows = pics[1].icon
		end
	end
	local least = 150
	side = math.min(side, width - 3 * INSET - least)
	local pic = picture(entry, card, side)
	if onSale(entry) and cheapFirst(ctx) then
		-- the saving stands at the picture's foot, so the line of what it does has its room beside it
		local tag = ShopLook.tag(entry, pic, s.line - 2, ctx.isOn, true)
		if tag then
			tag.AnchorPoint = Vector2.new(0.5, 1)
			tag.Position = UDim2.fromScale(0.5, 1)
			tag.ZIndex = 3
		end
	end
	local left = 2 * INSET + 4 + side
	local room = width - left - INSET - (if shows then side + INSET else 0)
	if shows then
		local box = frame("Preview", card)
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -INSET - 2, 0.5, 0)
		box.Size = UDim2.fromOffset(side, side - 8)
		box.BackgroundTransparency = 0
		box.BackgroundColor3 = Color3.fromHex("FFE9B0")
		Kit.corner(box, UDim.new(0, 12))
		Kit.stroke(box, 3).Color = PILL
		local drawn: Instance = Icons.draw(shows, box)
		if drawn:IsA("ImageLabel") then
			(drawn :: ImageLabel).ScaleType = Enum.ScaleType.Crop
			Kit.corner(drawn :: ImageLabel, UDim.new(0, 12))
		end
	end
	local column = said(entry, card, ctx, s, left, room, s.name, false)
	local buyH = ctx.tap(s.buy)
	local place = frame("Place", column)
	place.LayoutOrder = 4
	place.Size = UDim2.fromOffset(room, buyH)
	local holder = frame("Button", place)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	ctx.button(entry, holder, buyH, s.buyText, room)
	if hasInfo(entry) then
		ctx.info(entry, pic)
	end
	rise(card, if entry.owned then nil else holder, width, room)
end

-- (starterTwenty, issue 4746) When the Starter Pack's 20 minutes end, server time; nil while they do not run.
local function packEnds(isOn: (flag: string) -> boolean): number?
	local ends = Players.LocalPlayer:GetAttribute(StarterRules.ENDS_ATTRIBUTE)
	return if isOn(StarterViewRules.TWENTY_FLAG) and type(ends) == "number" then ends else nil
end

-- The time left under the pack's price button, the same words as the pack's window: the saving, the button and the time
-- stand in the middle of the card together.
local function timeLeft(card: Frame, holder: Frame, ends: number, s: Sizes)
	local high = s.line + 8
	local at, buyW, buyH = holder.Position, holder.Size.X.Offset, holder.Size.Y.Offset
	holder.Position = at - UDim2.fromOffset(0, (high + TIME_GAP) // 2)
	local pill = frame("TimeLeft", card)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = PILL
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = holder.Position + UDim2.fromOffset(-buyW // 2, buyH // 2 + TIME_GAP)
	pill.Size = UDim2.fromOffset(math.min(buyW, TIME_WIDE), high)
	Kit.corner(pill, UDim.new(1, 0))
	local function said(): string
		local left = math.max(0, math.ceil(ends - Workspace:GetServerTimeNow()))
		return StarterViewRules.windowNote(left, true, true)
	end
	local label = words("Text", pill, said(), s.line, pill.Size.X.Offset - 16)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextColor3 = Kit.WHITE
	task.spawn(function()
		while label.Parent and ends > Workspace:GetServerTimeNow() do
			task.wait(1)
			label.Text = said()
		end
	end)
end

-- A card that fills the page's width: the best offers.
local function wide(
	parent: Instance,
	entry: StoreTabRules.Entry,
	ctx: Ctx,
	s: Sizes,
	y: number,
	width: number
)
	local high = wideHigh(entry, ctx, s)
	if entry.kind == "starter" then
		-- the Starter Pack's own card (UI/ShopLook and UI/StarterHero), placed on the page as it is
		local spot = frame("Spot", parent)
		spot.Position = UDim2.fromOffset(0, y)
		spot.Size = UDim2.fromOffset(width, high)
		local sizes = table.clone(ShopLook.sizes(ctx.short, ctx.tiny))
		sizes.heroH = high
		sizes.heroName = s.wideName
		sizes.heroBuyW = s.wideBuyW
		sizes.buy = s.buy
		sizes.buyText = s.buyText
		ShopLook.hero(entry, spot, {
			tabs = {},
			current = StoreTabRules.FIRST,
			entries = { entry },
			short = ctx.short,
			tiny = ctx.tiny,
			inner = width,
			tap = ctx.tap,
			least = ctx.tap(0),
			pickTab = function() end,
			button = ctx.button,
			info = ctx.info,
			codes = function() end,
			isOn = ctx.isOn,
		}, sizes, width)
		local card = spot:FindFirstChild(entry.key) :: Frame?
		if card then
			card.AnchorPoint = Vector2.new(0.5, 0.5)
			card.Position = UDim2.fromScale(0.5, 0.5)
			local holder = card:FindFirstChild("Button") :: Frame?
			local ends = packEnds(ctx.isOn)
			if holder and ends then
				timeLeft(card, holder, ends, s)
			end
			rise(card, holder, width, s.wideBuyW)
		end
		return
	end
	local _, card = cardAt(parent, entry, 0, y, width, high)
	local buyW = math.min(s.wideBuyW, math.floor(width * 0.3))
	if entry.kind == "catpass" then
		local holder = PassSales.brief(card, width, high, buyW, ctx.tap(44), ctx.short, white)
		if holder then
			rise(card, holder:FindFirstChild("Grow") :: GuiObject?, width, buyW)
			return
		end
	end
	local side = high - 2 * INSET
	local pic = picture(entry, card, side)
	ShopMotion.sway(pic:FindFirstChild("Icon") :: GuiObject)
	local left = 3 * INSET + side
	local buyH = ctx.tap(s.buy + 10)
	said(entry, card, ctx, s, left, width - left - buyW - 3 * INSET, s.wideName, true)
	local holder = frame("Button", card)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(1, -2 * INSET - buyW // 2, 0.5, 0)
	holder.Size = UDim2.fromOffset(buyW, buyH)
	ctx.button(entry, holder, buyH, s.buyText + 4, buyW)
	if hasInfo(entry) then
		ctx.info(entry, pic)
	end
	rise(card, if entry.owned then nil else holder, width, buyW)
end

-- One section, drawn into a frame of its own. Returns its height.
local function section(
	parent: Frame,
	one: ShopPageRules.Section,
	ctx: Ctx,
	s: Sizes,
	width: number
): number
	local cheap = cheapFirst(ctx)
	local y = 0
	if not (cheap and ctx.short and one.id == StoreTabRules.FIRST) then -- a phone has no room to say "Special offer"
		heading(parent, one.title, width, s)
		y = s.head + (if cheap and ctx.short then 4 else 8)
	end
	if one.id == "Codes" then
		local body = frame("Body", parent)
		body.Position = UDim2.fromOffset(0, y)
		local high = ctx.codes(body, width)
		body.Size = UDim2.fromOffset(width, high)
		return y + high
	end
	local ends = SaleRules.endsWords(ctx.isOn)
	local under = cheap and one.id == "Boosts" -- the date stands under the coin cards, which keep to the first view
	local function dated()
		if ends == nil then
			return
		end
		for _, entry in one.entries do
			if onSale(entry) then
				-- (saleEnds, issue 3062) the plain date the struck prices end, once a section
				local line = words("SaleEnds", parent, ends, s.line, width)
				line.Position = UDim2.fromOffset(0, if under then y + 4 else y - 4)
				line.TextXAlignment = Enum.TextXAlignment.Center
				line.TextColor3 = Kit.INK_SOFT
				y += line.Size.Y.Offset + 4
				break
			end
		end
	end
	if not under then
		dated()
	end
	local across = ShopPageRules.across(one.id)
	local pets = showsPets(one.entries, ctx, s, (width - (across - 1) * s.gap) // across)
	for index, row in StoreTabRules.tidyRows(one.entries, across) do
		if index > 1 then
			y += s.gap
		end
		local only = row[1]
		-- a card alone in its row takes the big shape while it can be bought (Thank You stays small, a kind word)
		if #row == 1 and not (only.owned or only.locked) and only.kind ~= "thankyou" then
			wide(parent, only, ctx, s, y, width)
			y += wideHigh(only, ctx, s)
		else
			local each = (width - (#row - 1) * s.gap) // #row
			for at, entry in row do
				small(parent, entry, ctx, s, (at - 1) * (each + s.gap), y, each, pets)
			end
			y += s.card
		end
	end
	if under then
		dated()
	end
	return y
end

local function markOf(one: ShopPageRules.Section, ctx: Ctx): string
	if one.id == "Codes" then
		return ctx.codesMark
	end
	local out: { string } = { SaleRules.endsWords(ctx.isOn) or "" }
	for _, entry in one.entries do
		table.insert(
			out,
			`{entry.key} {entry.name} {entry.price or 0} {entry.was or 0} {entry.each or 0} {entry.save or ""} {entry.owned} {entry.locked == true} {entry.wide}`
		)
	end
	if one.id == "CatPass" then
		table.insert(out, PassSales.mark())
	elseif one.id == StoreTabRules.FIRST then
		table.insert(out, `{ctx.starterMark} {packEnds(ctx.isOn) or ""}`)
	end
	return table.concat(out, "|")
end

-- Screen px a design px of the page is drawn at.
local function per(p: Page): number
	local wideNow = p.scroll.AbsoluteSize.X
	return if wideNow > 0 then wideNow / p.width else (Kit.screenScale())
end

-- How far down the page stands, design px, by where its first section is drawn: CanvasPosition's own unit under a UIScale
-- is not one to build on (library/areas/ui/traps/layout-and-text.md and ScrollTrackRules name different ones).
local function placeOf(p: Page): number
	local top = p.drawn[1]
	if top == nil or p.scroll.AbsoluteSize.X <= 0 then
		return p.scroll.CanvasPosition.Y
	end
	return p.tops[1] - (top.frame.AbsolutePosition.Y - p.scroll.AbsolutePosition.Y) / per(p)
end

local function check(p: Page)
	local ctx = now
	if ctx == nil or page ~= p or p.scroll.Parent == nil then
		return
	end
	local k = per(p)
	local from = placeOf(p)
	local inView = ShopPageRules.inView(p.tops, p.heights, from, from + p.scroll.AbsoluteSize.Y / k)
	local clock = os.clock()
	for index, one in p.drawn do
		local id = one.id
		if not inView[index] then
			p.since[id] = nil
		elseif p.since[id] == nil then
			p.since[id] = clock
			task.delay(ShopPageRules.SEEN_AFTER, function()
				if page == p and p.since[id] == clock and p.scroll.Visible then
					ctx.seen(id)
				end
			end)
		end
	end
end

-- The furthest down the page can stand, design px, in the height its window has now.
local function furthest(p: Page): number
	local high = p.scroll.AbsoluteSize.Y
	return if high > 0 then math.max(0, p.scroll.CanvasSize.Y.Offset - high / per(p)) else math.huge
end

local function scrollTo(want: number)
	local p = page
	if p == nil then
		return
	end
	local y = math.clamp(want, 0, furthest(p))
	goal = y
	p.scroll.CanvasPosition = Vector2.new(0, y)
	check(p)
	-- The page's height is only known once it is laid out, and an opening window pops from 85% to full size: the engine
	-- keeps CanvasPosition as it is while the page grows under it, so the page ended short of its section (issue 4752,
	-- the codes stand on a phone). It is looked at as drawn until its size has stood still for STILL_FOR, and moved the
	-- rest of the way each time. A scroll by the player ends it.
	task.spawn(function()
		local began, size, frames = os.clock(), per(p), 0
		local changed, left = began, p.scroll.CanvasPosition.Y
		repeat
			RunService.Heartbeat:Wait()
			if page ~= p or goal ~= y or p.scroll.Parent == nil then
				return
			end
			frames += 1
			local clock, sizeNow, set = os.clock(), per(p), p.scroll.CanvasPosition.Y
			if math.abs(sizeNow - size) > size * STILL_WITHIN then
				size, changed = sizeNow, clock
			elseif frames > AIM_FRAMES and math.abs(set - left) > 1.5 then
				break
			end
			y = math.clamp(want, 0, furthest(p))
			goal = y
			local is = placeOf(p)
			if math.abs(is - y) > 1.5 then
				p.scroll.CanvasPosition =
					Vector2.new(0, if is > 1 and set > 1 then y * set / is else y)
			end
			left = p.scroll.CanvasPosition.Y
		until (frames >= AIM_FRAMES and clock - changed >= STILL_FOR) or clock - began >= AIM_MOST
		goal = nil
		check(p)
	end)
end

-- (issue 4752, the Studio look with a controller) The section a controller starts on: UI/GamepadNav picks a marked
-- button before the window's top left one, which stands off screen once the page is further down, and never a price.
-- At the page's top nothing is marked. `y` is where the page stands, or goes to, design px.
local function markForPad(p: Page, y: number, id: string?)
	local start = id
	if start == nil and y > 1 then
		local high = p.scroll.AbsoluteSize.Y / per(p)
		start = p.drawn[ShopPageRules.startAt(p.tops, p.heights, y, y + high)].id
	end
	for _, one in p.drawn do
		local first = if y > 1 and one.id == start then true else nil
		for _, item in one.frame:GetDescendants() do
			if item:IsA("GuiButton") then
				item:SetAttribute(PAD_FIRST, first)
			end
		end
	end
end

function ShopPage.go(id: string)
	local p = page
	if p == nil then
		return
	end
	for index, one in p.drawn do
		if one.id == id then
			markForPad(p, if index == 1 then 0 else p.tops[index], id)
			scrollTo(if index == 1 then 0 else p.tops[index] - TOP)
			return
		end
	end
	scrollTo(0)
end

function ShopPage.place(): number
	local p = page
	return goal or (if p then placeOf(p) else 0)
end

function ShopPage.back(place: number)
	local p = page
	if p and #p.drawn > 0 then
		markForPad(p, place)
	end
	scrollTo(place)
end

function ShopPage.closed()
	fresh, goal = true, nil
	local p = page
	if p then
		table.clear(p.since)
	end
end

function ShopPage.forget()
	page, goal = nil, nil
end

-- A kept page as a new one: at its top, no card left grown by a mouse that was on it as the Shop closed.
local function renew(p: Page)
	p.scroll.CanvasPosition = Vector2.zero
	for _, one in p.drawn do
		for _, spot in one.frame:GetChildren() do
			local card = if spot.Name == "Spot" then spot:FindFirstChildWhichIsA("Frame") else nil
			local held = if card then card:FindFirstChildWhichIsA("UIScale") :: UIScale? else nil
			if held then
				held.Scale = 1
			end
		end
	end
end

function ShopPage.sectionOf(key: string): string?
	local ctx = now
	return if ctx then ShopPageRules.sectionOf(key, ctx.sections) else nil
end

-- Before the prices have come there is nothing to sell: the note takes the height the codes leave, whatever UI/Window
-- grew the page to.
local function fillEmpty(p: Page)
	local empty = p.scroll:FindFirstChild("Empty") :: Frame?
	if empty == nil then
		return
	end
	local codes = p.drawn[1]
	local under = if codes then codes.height + GAP_EMPTY else 0
	local high = math.max(EMPTY_LEAST, p.scroll.Size.Y.Offset - TOP - FOOT - under)
	empty.Size = UDim2.fromOffset(empty.Size.X.Offset, high)
	if codes then
		p.tops[1] = TOP + high + GAP_EMPTY
		codes.frame.Position = UDim2.fromOffset(SIDE, p.tops[1])
	end
	p.scroll.CanvasSize = UDim2.fromOffset(0, TOP + high + under + FOOT)
end

local function newPage(grid: Frame, ctx: Ctx, high: number, size: string): Page
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Cards"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = BAR - 2
	scroll.ScrollBarImageColor3 = PILL
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.fromOffset(ctx.inner, high)
	scroll.Parent = grid
	local p: Page = {
		scroll = scroll,
		width = ctx.inner,
		size = size,
		drawn = {},
		tops = {},
		heights = {},
		since = {},
	}
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		ShopMotion.moved()
		check(p)
	end)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fillEmpty(p)
		check(p)
	end)
	return p
end

function ShopPage.draw(grid: Frame, ctx: Ctx)
	now = ctx
	local s: Sizes = if ctx.tiny then SIZES.tiny elseif ctx.short then SIZES.short else SIZES.full
	local high = s.page
	local camera = Workspace.CurrentCamera
	if ctx.tiny and camera and camera.ViewportSize.Y / Kit.screenScale() >= TINY_SCREEN then
		high = TINY_PAGE
	end
	local size = `{ctx.inner} {high} {ctx.short} {ctx.tap(0)} {Kit.drawnSize(20)} {ShopMotion.on()}`
	local p = page
	if p == nil or p.size ~= size or p.scroll.Parent ~= grid then
		p = newPage(grid, ctx, high, size)
		page = p
		grid.Size = UDim2.new(1, 0, 0, high)
	end
	local shown = p :: Page
	-- (windowBig) a kept page keeps the height UI/Window grew it to, and so does its holder: neither is set again
	local opened = fresh
	fresh = false
	if opened then
		renew(shown)
	end
	local width = ctx.inner - 2 * SIDE - BAR
	-- what stands at the view's top now, to stand there again if a section over it changes its height
	local from = if #shown.drawn > 0 and not opened then ShopPage.place() else 0
	local anchor, into = ShopPageRules.anchor(shown.tops, from)
	local anchorId = if shown.drawn[anchor] then shown.drawn[anchor].id else nil

	local old: { [string]: Drawn } = {}
	for _, one in shown.drawn do
		old[one.id] = one
	end
	table.clear(shown.drawn)
	table.clear(shown.tops)
	table.clear(shown.heights)
	local apart = if cheapFirst(ctx) then s.apart else s.gap + 6
	local y = TOP
	for _, one in ctx.sections do
		local mark = markOf(one, ctx)
		local was: Drawn? = old[one.id]
		old[one.id] = nil
		if was and was.mark ~= mark then
			was.frame:Destroy()
			was = nil
		end
		local drawn: Drawn
		if was then
			drawn = was
		else
			local holder = frame(one.id, shown.scroll)
			local tall = section(holder, one, ctx, s, width)
			holder.Size = UDim2.fromOffset(width, tall)
			drawn = { id = one.id, mark = mark, frame = holder, height = tall }
		end
		drawn.frame.Position = UDim2.fromOffset(SIDE, y)
		table.insert(shown.drawn, drawn)
		table.insert(shown.tops, y)
		table.insert(shown.heights, drawn.height)
		y += drawn.height + apart
	end
	for _, gone in old do
		gone.frame:Destroy()
	end
	shown.scroll.CanvasSize = UDim2.fromOffset(0, math.max(0, y - apart + FOOT))
	local note = shown.scroll:FindFirstChild("Empty")
	if note then
		note:Destroy()
	end
	local bare = true
	for _, one in ctx.sections do
		bare = bare and #one.entries == 0
	end
	-- UI/Window grows a list by its rows out of sight; the empty page has none, so it asks for the height the cards take
	-- (not on a phone: there the page is drawn at the height it keeps, and a list that asks for more is cut to the room
	-- again and again while its holder stays, so the window was never put in its place and its X stood on the coins)
	shown.scroll:SetAttribute(
		Window.TALLEST_ATTR,
		if bare and not ctx.short and not ctx.tiny then ALWAYS_TALL else nil
	)
	if bare then
		local empty = frame("Empty", shown.scroll)
		empty.Position = UDim2.fromOffset(SIDE, TOP)
		empty.Size = UDim2.fromOffset(width, EMPTY_LEAST)
		fillEmpty(shown)
		RoomFill.note(empty, "Shop", ShopViewRules.EMPTY, width, empty.Size.Y.Offset, s.name)
	end
	if anchorId and from > 1 then -- a page at its top stays there
		for index, one in shown.drawn do
			if one.id == anchorId and math.abs(shown.tops[index] + into - from) >= 1 then
				scrollTo(shown.tops[index] + into)
			end
		end
	end
	if #shown.drawn > 0 then
		markForPad(shown, if opened then 0 else ShopPage.place())
	end
	check(shown)
end

return ShopPage
