--!strict
-- ShopLook: the Shop drawn the Catch a Cat Cafe way (switch shopLook with storeTabs, issue 2335; Derek 2026-12-08:
-- "honestly make our store closer to the Catch a Cat Cafe design", "right now, the shop, you have to scroll to see all
-- the tabs", and Cat Cafe's UI "is a little bigger than I wished"). Cat Cafe's Store (games/cat-cafe/src/client/UI/
-- Screens/Store.luau) is the model, a size smaller:
--   * every tab down the left with no scrolling: gold pills with a picture and a word on a wide screen, one
--     column of round pictures on a phone (switch shopOneBar, StoreTabRules.oneBar; two columns with it off), each one
--     a 44 px tap
--   * Featured: one big card across the top (picture, name, gold tag, one line, the price button at the right) and the
--     next three under it (StoreTabRules.featuredLook), no scrolling on any screen
--   * every other tab: gold cards three across (two on a phone), picture and name at the top, the button at the foot
--   * gentle motion from UI/ShopMotion: pictures sway, one shine crosses the big card, its price button breathes and
--     sale tags pulse; nothing with Reduce Motion or low graphics
-- Buying stays ShopWindow's: `ctx.button` draws each card's button (Roblox's prompt for a pass, the crate window with
-- its chances first for a crate, the Starter Pack and CatPass windows for theirs). The UI never fires a remote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local PackPreviewRules = require(Shared:WaitForChild("PackPreviewRules"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopPageRules = require(Shared:WaitForChild("ShopPageRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StarterStackRules = require(Shared:WaitForChild("StarterStackRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))

local CrateOddsStrip = require(script.Parent:WaitForChild("CrateOddsStrip"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MoreBelow = require(script.Parent:WaitForChild("MoreBelow"))
local PackPreview = require(script.Parent:WaitForChild("PackPreview"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local ScrollPlace = require(script.Parent:WaitForChild("ScrollPlace"))
local ShopMotion = require(script.Parent:WaitForChild("ShopMotion"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local StarterHero = require(script.Parent:WaitForChild("StarterHero"))
local StarterTitle = require(script.Parent:WaitForChild("StarterTitle"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local Window = require(script.Parent:WaitForChild("Window"))

local ShopLook = {}

-- (smallFit) design px, a phone's small card: how far its "i" hangs out of the row, the room the "i" takes from the
-- name, and the least picture
local INFO_OUT = 10
local HERO_INFO_ROOM = 44 -- (starterBuyNow) what the big card's name leaves for the "i" after it when there is no picture
local INFO_ROOM = 20
local PIC_LEAST = 32

-- Switch shopCards (issue 3557, Derek 2026-12-18: menus laid out like his reference pictures, layout not theme): a
-- phone's small card keeps its one line of what the pass does beside the picture, under a bigger name, and the Crates
-- tab is one wide crate row (picture with its chances "i" on the left, the crate's name, its chances, then every
-- pack's buy button side by side with its count over it) in place of a card per pack.
ShopLook.CARDS_FLAG = "shopCards"

-- Switch shopRoomy (issue 4615, Derek 2026-12-25: "a lot of the buttons feel a little too squished together, like the
-- sections are too squished together", on a phone): a clear gap between cards, one line under a card's name in place of
-- two that say the same, and every tab but Featured as rows with the picture on the left, the words in the middle and
-- the buy button on the right, so no button is cut by the window's foot.
ShopLook.ROOMY_FLAG = "shopRoomy"
local TEXT_FLOOR = 19 -- design px: Kit's MIN_TEXT, 14 real px on a phone

-- Cat Cafe's gold, a touch calmer on our cream windows
ShopLook.BUY_TOP, ShopLook.BUY_BOTTOM = Color3.fromHex("FFD84D"), Color3.fromHex("FFA51F")
local CARD_FILL = Color3.fromHex("FFF1C4")
local HERO_FILL = Color3.fromHex("FFE7A0")
local HERO_LIGHT = Color3.fromHex("FFFBEA")
local CARD_EDGE = Color3.fromHex("F2B630")
local OWNED_FILL = Color3.fromHex("F4EEE2")
local OWNED_EDGE = Color3.fromHex("D9CBB0")
local LOCK_FILL = Color3.fromHex("ECECF0")
local TILE_TOP, TILE_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("FFE9B0")
local TAG_FILL = Color3.fromHex("FFD34D")
local TAG_EDGE = Color3.fromHex("E8A21A")
local TAG_INK = Color3.fromHex("4A2E12")
local SALE_RED = Color3.fromHex("E83A3A")
local TAB_ON_TOP, TAB_ON_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFB52E")
local TAB_OFF = Color3.fromHex("FFFFFF")

-- Design px, full then short (a phone held sideways). Smaller than Cat Cafe's (Derek: its UI is a bit big).
local SIZES = {
	full = {
		height = 440,
		railW = 150, -- one column of pills
		tab = 50,
		tabWord = 20,
		gap = 10,
		heroH = 190,
		heroName = 30,
		name = 21,
		line = 17,
		tag = 16,
		buy = 50,
		buyText = 22,
		heroBuyW = 210,
		cardH = 200,
	},
	short = {
		height = 320,
		railW = 0, -- from StoreTabRules.rail
		tab = 56,
		tabWord = 0,
		gap = 6,
		heroH = 138,
		heroName = 24,
		name = 19,
		line = 0, -- no line under a pick on a phone; the big card keeps one
		tag = 15,
		buy = 46,
		buyText = 20,
		heroBuyW = 170,
		cardH = 160,
	},
	-- a very short phone (a Galaxy A06 held sideways, 338 px under the top bar): the window's slim band and these
	-- keep the Shop's foot on screen
	tiny = {
		height = 280,
		railW = 0,
		tab = 56,
		tabWord = 0,
		gap = 6,
		heroH = 118,
		heroName = 22,
		name = 19,
		line = 0,
		tag = 15,
		buy = 44,
		buyText = 19,
		heroBuyW = 160,
		cardH = 150,
	},
}
export type Sizes = typeof(SIZES.full)
-- (shopRoomy) design px: the gap between cards, the big card's height that makes up for it, and a phone's row
local ROOMY_GAP = 14
local ROOMY_HERO = { short = 128, tiny = 104 }
local ROOMY_ROWS = 3 -- whole rows a phone's page shows
local ROOMY_PIC_LEAST = 52 -- a row's picture gives way to this before its button goes under ROOMY_BUY_FAIR
local ROOMY_PEEK = 2 -- of the next row at the page's foot, so a longer tab reads as one that scrolls
local ROOMY_ROW_MOST = 90
local ROOMY_BUY, ROOMY_BUY_FAIR, ROOMY_BUY_LEAST = 150, 120, 100 -- a row's buy button; the least holds two prices, one over the other
local ROOMY_INSET, ROOMY_BESIDE = 8, 9 -- clear inside a row's card, and on both sides of its words
local ROOMY_BUY_WIDE = 210 -- on a card that has the whole row
-- (shopOneBar) design px: the clear strip over and under the phone's bar of tabs, how much smaller than its tap each
-- circle is drawn (its outline fits in that), and the height the Shop takes on a very short phone so all five tabs
-- show with no scrolling, where the screen is at least that tall (a Galaxy A06 is 450)
local BAR_EDGE = 6
local BAR_FACE_IN = 8
local BAR_TINY_HEIGHT, BAR_TINY_SCREEN = 297, 450
local PAGE_TOP, PAGE_FOOT = 8, 4 -- a tab's page keeps this clear over and under its cards

-- What ShopWindow gives the look to draw with.
export type Ctx = {
	tabs: { StoreTabRules.Tab },
	current: string,
	entries: { StoreTabRules.Entry }, -- the current tab's cards (StoreTabRules.featuredLook on Featured)
	short: boolean,
	tiny: boolean, -- a very short screen (Kit.screenScale's third answer)
	inner: number, -- the body's width, design px
	tap: (size: number) -> number, -- a size grown to the 44 px tap
	least: number, -- the 44 px tap in design px at the smallest window scale
	pickTab: (id: string) -> (),
	button: (
		entry: StoreTabRules.Entry,
		parent: Instance,
		height: number,
		textSize: number,
		room: number
	) -> GuiObject,
	info: (entry: StoreTabRules.Entry, pic: GuiObject) -> (),
	codes: (page: ScrollingFrame, width: number) -> (),
	-- (passSales, issue 3377) draws the CatPass tab as a sales page into the page; false keeps the plain card
	sales: ((page: ScrollingFrame, width: number, short: boolean) -> boolean)?,
	isOn: (flag: string) -> boolean,
	nudge: string?, -- a tab to nudge once (Codes after the stand opened the Shop)
}

function ShopLook.sizes(short: boolean, tiny: boolean?): Sizes
	local s = if tiny then SIZES.tiny elseif short then SIZES.short else SIZES.full
	if not (short or tiny) or not LiveFlags.isOn(ShopLook.ROOMY_FLAG) then
		return s
	end
	local roomy = table.clone(s)
	roomy.gap = ROOMY_GAP
	roomy.heroH = if tiny then ROOMY_HERO.tiny else ROOMY_HERO.short
	return roomy
end

-- (shopRoomy) Whether words are held at the size their box was measured for: on a phone Roblox draws Kit.minText's
-- floor in screen px, a third larger than the design px here, and the gold tags ran past their cards.
local function held(): boolean
	local _, short = Kit.screenScale()
	return short and LiveFlags.isOn(ShopLook.ROOMY_FLAG)
end

-- (shopRoomy) A tag's words, on every screen: a small tablet draws its window smaller too. A player's larger text size
-- does not grow them, a tag has no room beside its card's edge.
local function keepTag(label: TextLabel, size: number)
	if LiveFlags.isOn(ShopLook.ROOMY_FLAG) then
		SmallFit.hold(label, math.max(size, TEXT_FLOOR))
	end
end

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
	label.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(label)
	if held() then
		SmallFit.keep(label, math.max(size, TEXT_FLOOR))
	end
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

-- A word's drawn width in design px (TextService), so a card's picture gives way before its name is cut (issue 1598).
local function measure(text: string, size: number): number
	return math.ceil(TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X)
end

local function pad(parent: Instance, side: number, top: number?)
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, side), UDim.new(0, side)
	p.PaddingTop, p.PaddingBottom = UDim.new(0, top or side), UDim.new(0, top or side)
	p.Parent = parent
end

-- A card's one short line: the pass's own line, else a few words for the pack, the CatPass and a crate.
local OTHER_LINES: { [string]: string } = {
	starter = "Once per player",
	catpass = "Free and paid rewards",
	crate = "See the chances first",
	thankyou = "A gold heart by your name",
	everypass = "Every pass, now and later", -- (allPasses)
}
local function lineOf(entry: StoreTabRules.Entry, isOn: (flag: string) -> boolean): string
	if entry.kind == "pass" then
		local line = ShopViewRules.lineOf({
			key = entry.key,
			name = entry.name,
			text = "",
			icon = entry.icon,
			badge = nil,
			price = entry.price or 0,
			owned = entry.owned,
		}, isOn)
		-- "2x coins" under "2x Coins" says nothing new; the gold tag says the number
		return if string.lower(line) == string.lower(entry.name) then "" else line
	end
	if entry.kind == "pack" then
		local pack = LooksPackRules.packOf(entry.key) -- (looksPacks) what is in it
		return if pack then pack.line else ""
	end
	return OTHER_LINES[entry.kind] or ""
end

-- The launch sale's tag (issue 1032): the real saving of this card, from its struck price and Roblox's price
-- ("80% off", issue 2689), never a fixed number.
local function saleWords(entry: StoreTabRules.Entry): string
	return entry.off or SaleRules.LABEL
end

-- (saleEnds, issue 3062) the sale's end as a plain date on a calm cream chip at the picture's foot: no countdown, no
-- red, no pulse, so it informs and never hurries.
local function endsChip(pic: Instance, says: string, size: number)
	local chip = frame("Ends", pic)
	chip.AnchorPoint = Vector2.new(0, 1)
	chip.Position = UDim2.new(0, -8, 1, 8)
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.Size = UDim2.fromOffset(0, size + 8)
	chip.BackgroundTransparency = 0
	chip.BackgroundColor3 = CARD_FILL
	chip.ZIndex = 3
	Kit.corner(chip, UDim.new(0, 8))
	local edge = Kit.stroke(chip, 2)
	edge.Color = CARD_EDGE
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pad(chip, 6, 0)
	local label = words("Text", chip, size)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromScale(0, 1)
	label.TextColor3 = TAG_INK
	label.ZIndex = 3
	label.Text = says
end

-- The gold tag's words. (shopTrue, issue 4366) The Golden Sponge's tag asks spongeBig, so it says the same number as
-- the line under it: it read "+20% coins" over "+200% wash coins".
local function tagWordsOf(entry: StoreTabRules.Entry, isOn: (flag: string) -> boolean): string?
	return entry.save
		or StoreTabRules.tagOf(entry.key, if isOn(StoreTabRules.TRUE_FLAG) then isOn else nil)
end

-- The tag under a card's name: on the launch sale a red "80% off" that pulses (a small card's picture is too small to
-- carry it), else the gold tag with a real number ("+100% coins"), or nil.
local function tag(
	entry: StoreTabRules.Entry,
	parent: Instance,
	size: number,
	isOn: (flag: string) -> boolean,
	sale: boolean?
): Frame?
	local onSale = sale == true and entry.was ~= nil and not entry.owned and not entry.locked
	local found: string? = if onSale then saleWords(entry) else tagWordsOf(entry, isOn)
	if found == nil or entry.owned then
		return nil
	end
	local says: string = found
	local chip = frame(if onSale then "Sale" else "Tag", parent)
	TextRoom.hold(chip) -- (bigTextTrue) grown words ran under the card's "i" and pushed its name up over the edge
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.Size = UDim2.fromOffset(0, size + 8)
	chip.BackgroundTransparency = 0
	chip.BackgroundColor3 = if onSale then SALE_RED else TAG_FILL
	Kit.corner(chip, UDim.new(0, 8))
	local edge = Kit.stroke(chip, 2)
	edge.Color = if onSale then Kit.INK else TAG_EDGE
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pad(chip, 8, 0)
	local label = if onSale then Kit.outlined("Text", chip) else words("Text", chip, size)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromScale(0, 1)
	label.TextSize = size
	keepTag(label, size)
	label.TextColor3 = if onSale then Kit.WHITE else TAG_INK
	label.Text = says
	if onSale then
		ShopMotion.pulse(chip)
	end
	return chip
end

-- The picture on its bright tile, swaying; a red sale tag (pulsing) or a lock in its corners.
local function tile(
	entry: StoreTabRules.Entry,
	parent: Instance,
	side: number,
	tagSize: number,
	sale: boolean -- the big card carries its sale tag on the picture; a small card under its name (tag)
): Frame
	local pic = frame("Pic", parent)
	pic.Size = UDim2.fromOffset(side, side)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = Kit.WHITE
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(TILE_TOP, TILE_BOTTOM)
	tint.Parent = pic
	Kit.corner(pic, UDim.new(0.22, 0))
	local edge = Kit.stroke(pic, 3)
	edge.Color = CARD_EDGE
	local icon = frame("Icon", pic)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.9, 0.9)
	Icons.draw(entry.icon, icon, entry.locked)
	if not entry.owned and not entry.locked then
		ShopMotion.sway(icon)
	end
	if entry.locked then
		local lock = frame("LockMark", pic)
		lock.AnchorPoint = Vector2.new(1, 1)
		lock.Position = UDim2.new(1, 6, 1, 6)
		lock.Size = UDim2.fromOffset(math.max(24, side // 3), math.max(24, side // 3))
		lock.ZIndex = 3
		Icons.draw("Lock", lock)
	elseif sale and entry.was and not entry.owned then
		local sale = frame("Sale", pic)
		sale.Position = UDim2.fromOffset(-8, -8)
		sale.AutomaticSize = Enum.AutomaticSize.X
		sale.Size = UDim2.fromOffset(0, tagSize + 8)
		sale.BackgroundTransparency = 0
		sale.BackgroundColor3 = SALE_RED
		sale.ZIndex = 3
		Kit.corner(sale, UDim.new(0, 8))
		Kit.stroke(sale, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		pad(sale, 6, 0)
		local saleText = Kit.outlined("Text", sale)
		saleText.AnchorPoint = Vector2.new(0, 0.5)
		saleText.Position = UDim2.fromScale(0, 0.5)
		saleText.TextSize = tagSize
		Kit.keepSmall(saleText, math.max(tagSize, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) it stands on the picture
		keepTag(saleText, tagSize)
		saleText.ZIndex = 3
		saleText.Text = saleWords(entry)
		ShopMotion.pulse(sale)
	end
	return pic
end

local function card(name: string, parent: Instance, size: UDim2, entry: StoreTabRules.Entry?): Frame
	local c = frame(name, parent)
	c.Size = size
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = if entry and entry.owned
		then OWNED_FILL
		elseif entry and entry.locked then LOCK_FILL
		else CARD_FILL
	Kit.corner(c, UDim.new(0, 16))
	local edge = Kit.stroke(c, 3)
	edge.Color = if entry and entry.owned then OWNED_EDGE else CARD_EDGE
	return c
end

-- (rail) one tab: a gold pill with picture and word, or (phone) a round picture
local function tabButton(
	tab: StoreTabRules.Tab,
	ctx: Ctx,
	s: Sizes,
	parent: Instance,
	order: number,
	size: number,
	wide: number?,
	faceIn: number? -- (shopOneBar) the circle is drawn this much smaller than its tap
)
	local picked = tab.id == ctx.current
	local button = Instance.new("TextButton")
	button.Name = tab.id
	button.Text = ""
	button.AutoButtonColor = false
	button.LayoutOrder = order
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromOffset(wide or size, size)
	button:SetAttribute("Says", tab.word)
	button:SetAttribute("Picked", picked)
	button.Parent = parent
	local face = frame("Face", button)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	local drawn = size - (faceIn or 0)
	face.Size = if faceIn then UDim2.fromOffset(drawn, drawn) else UDim2.fromScale(1, 1)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = if picked then Kit.WHITE else TAB_OFF
	if picked then
		local gold = Instance.new("UIGradient")
		gold.Rotation = 90
		gold.Color = ColorSequence.new(TAB_ON_TOP, TAB_ON_BOTTOM)
		gold.Parent = face
	end
	Kit.corner(face, if wide then UDim.new(0, 14) else UDim.new(0.5, 0))
	local edge = Kit.stroke(face, if picked then 4 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local icon = frame("Icon", face)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	local iconSide = math.floor(drawn * (if wide then 0.66 else 0.7))
	icon.Size = UDim2.fromOffset(iconSide, iconSide)
	icon.Position = if wide
		then UDim2.new(0, 10, 0.5, 0)
		else UDim2.new(0.5, -iconSide // 2, 0.5, 0)
	Icons.draw(tab.icon, icon)
	if wide then
		local word = words("Word", face, s.tabWord)
		word.Position = UDim2.fromOffset(iconSide + 18, 0)
		word.Size = UDim2.new(1, -(iconSide + 24), 1, 0)
		word.Text = tab.word
		Kit.shrinkToFit(word, s.tabWord)
	end
	if ctx.nudge == tab.id and not picked then
		face.BackgroundColor3 = TAB_ON_TOP -- the Codes tab glows after the stand opened the Shop
		edge.Color = TAG_EDGE
		ShopMotion.nudge(face)
	end
	button.Activated:Connect(function()
		if not picked then
			ctx.pickTab(tab.id)
		end
	end)
end

-- (shopOneBar) The bar: one column of tabs, round pictures on a phone and pills on a wide screen. Returns its width.
local function oneBar(grid: Frame, ctx: Ctx, s: Sizes): number
	local tabGap = (if ctx.tiny then SIZES.tiny elseif ctx.short then SIZES.short else SIZES.full).gap
	local want = math.max(ctx.tap(s.tab), ctx.least)
	local least = if ctx.short then ctx.least else ctx.tap(44)
	local pill = if ctx.short then nil else s.railW
	local count = #ctx.tabs
	local edge = math.clamp((s.height - count * least) // 2, 0, BAR_EDGE)
	local room = s.height - 2 * edge
	local size, gap, scrolls = StoreTabRules.oneBar(count, room, want, least, tabGap)
	local width = pill or size
	local column = frame("Tabs", grid)
	column.LayoutOrder = 1
	column.Size = UDim2.fromOffset(width, s.height)
	local holder: GuiObject
	if scrolls then
		local scroll = Instance.new("ScrollingFrame")
		scroll.Name = "Rail"
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 0 -- the half tab and the arrow at the foot say there is more
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.CanvasSize = UDim2.fromOffset(0, count * size + (count - 1) * gap)
		local box = MoreBelow.wrap(scroll, "RailBox", column, 0)
		box.Position = UDim2.fromOffset(0, edge)
		box.Size = UDim2.new(1, 0, 1, -2 * edge)
		local at = 1
		for index, tab in ctx.tabs do
			if tab.id == (ctx.nudge or ctx.current) then
				at = index
			end
		end
		local down = StoreTabRules.oneBarScroll(at, count, room, size, gap)
		ScrollPlace.hold(scroll, function(): number?
			return down * ScrollPlace.scaleOf(scroll)
		end)
		holder = scroll
	else
		holder = frame("Rail", column)
		holder.Position = UDim2.fromOffset(0, edge)
		holder.Size = UDim2.new(1, 0, 1, -2 * edge)
	end
	list(holder, false, gap)
	for index, tab in ctx.tabs do
		tabButton(tab, ctx, s, holder, index, size, pill, if pill then nil else BAR_FACE_IN)
	end
	return width
end

-- The rail: every tab, no scrolling. Returns its width.
local function rail(grid: Frame, ctx: Ctx, s: Sizes): number
	if ctx.isOn(StoreTabRules.ONE_BAR_FLAG) then
		return oneBar(grid, ctx, s)
	end
	local room = s.height - 12
	local want = math.max(ctx.tap(s.tab), ctx.least)
	local least = if ctx.short then ctx.least else ctx.tap(44)
	local columns, size = StoreTabRules.rail(#ctx.tabs, room, want, least, s.gap)
	local wide = not ctx.short and columns == 1
	local width = if wide then s.railW else columns * size + (columns - 1) * s.gap
	local column = frame("Tabs", grid)
	column.LayoutOrder = 1
	column.Size = UDim2.fromOffset(width, s.height)
	local holder = frame("Rail", column)
	holder.Position = UDim2.fromOffset(0, 6)
	holder.Size = UDim2.new(1, 0, 1, -12)
	if columns == 1 then
		local layout = list(holder, false, s.gap)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	else
		local layout = Instance.new("UIGridLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.CellSize = UDim2.fromOffset(size, size)
		layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
		layout.Parent = holder
	end
	for index, tab in ctx.tabs do
		tabButton(tab, ctx, s, holder, index, size, if wide then s.railW else nil)
	end
	return width
end

-- The big card across the top of Featured: picture, name, tag and line, the price button at the right.
local function hero(entry: StoreTabRules.Entry, page: Instance, ctx: Ctx, s: Sizes, width: number)
	local c = card(entry.key, page, UDim2.fromOffset(width, s.heroH), entry)
	c.LayoutOrder = 1
	c.BackgroundColor3 = HERO_FILL
	local edge = c:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if edge then
		edge.Thickness = 4
	end
	-- (starterPlain, issue 4190) no light sweeps across the Starter Pack's card
	if not (entry.kind == "starter" and ctx.isOn(StarterViewRules.PLAIN_FLAG)) then
		ShopMotion.shine(c, HERO_FILL, HERO_LIGHT)
	end
	local inset = 10
	local picSide = s.heroH - 2 * inset
	local buyW = math.min(s.heroBuyW, math.floor(width * 0.3))
	local buyH = ctx.tap(s.buy)
	-- (starterHero, issue 3803) the Starter Pack's card shows what is inside and the saving under its name; where the
	-- tiles would be too small beside the big picture (a phone), the big picture gives way (Midas is a tile too)
	local starter: StarterHero.Plan? = if entry.kind == "starter"
			and not entry.owned
			and ctx.isOn(StarterViewRules.HERO_FLAG)
		then StarterHero.plan(entry.price, ctx.isOn)
		else nil
	local showPic, tileW, tileH, midRoom, withLine = true, 0, 0, 0, false
	-- (issue 5145) each part says what it does; on the one page only, a tab has no room for it
	local says = ctx.isOn(ShopViewRules.CHEAP_FLAG) and ShopPageRules.on(ctx.isOn)
	if starter then
		local function room(pic: boolean): number
			-- 14 px clear of the price button, for the last tile's sticker
			return width - (if pic then inset + picSide + 14 else 2 * inset) - buyW - 2 * inset - 14
		end
		-- the column's name and tile row (half a sticker over it) with their gap, and the worth line where the card
		-- has a line (a wide screen), 4 px clear at the top and foot; the saving stands on the price button
		withLine = s.line > 0
		local high = s.heroH
			- 8
			- (s.heroName + 6)
			- 6
			- (if says then StarterHero.DOES else (s.tag + 8) // 2)
			- (if withLine then StarterHero.LINE else 0)
		tileW, tileH = StarterHero.size(#starter.items, room(true), high)
		if tileW < tileH or (says and ctx.short) then
			-- squeezed beside the big picture (a phone): the picture gives way, Midas is a tile too
			showPic = false
			tileW, tileH = StarterHero.size(#starter.items, room(false), high)
		end
		midRoom = room(showPic)
	end
	local left = if showPic then inset + picSide + 14 else 2 * inset
	local starterInfo = entry.kind == "starter" and ctx.isOn(StarterViewRules.BUY_NOW_FLAG)
	if showPic then
		local pic = tile(entry, c, picSide, s.tag, true)
		pic.Position = UDim2.fromOffset(inset, inset)
		if entry.was and not entry.owned and not entry.locked and SaleRules.endsWords(ctx.isOn) then
			endsChip(pic, SaleRules.ENDS_SHORT, s.tag - 2)
		end
		-- (passInfo) the dot draws only while that switch has info for the card; (starterBuyNow) the Starter Pack's
		-- "i" on the picture's corner opens the pack's window
		if
			entry.kind == "pass"
			or entry.kind == "pack"
			or entry.kind == "everypass"
			or starterInfo
		then
			ctx.info(entry, pic)
		end
	end
	local middle = frame("Words", c)
	middle.Position = UDim2.fromOffset(left, 0)
	middle.Size = UDim2.new(1, -(left + buyW + 2 * inset), 1, 0)
	local stack = list(middle, false, 6)
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	local name = words("Name", middle, s.heroName)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.heroName + 6)
	-- (starterTitle, issue 5364) the pack's name in big outlined words
	local titled = entry.kind == "starter" and ctx.isOn(StarterStackRules.TITLE_FLAG)
	local called = if titled then StarterTitle.TEXT else entry.name
	name.Text = if titled then "" else called
	if titled then
		StarterTitle.new(name, s.heroName, false)
	end
	if starterInfo and not showPic then
		-- (starterBuyNow, issue 4139) with no big picture (a narrow phone) the "i" stands right after the name
		local nameRoom = width - left - buyW - 2 * inset - HERO_INFO_ROOM
		name.Size = UDim2.fromOffset(nameRoom, s.heroName + 6)
		ctx.info(entry, name)
		local info = name:FindFirstChild("Info") :: GuiObject?
		if info then
			info.AnchorPoint = Vector2.new(0, 0.5)
			info.Position = UDim2.new(
				0,
				math.min(measure(called, s.heroName), nameRoom) + (if titled then 14 else 6),
				0.5,
				0
			)
			local dot = info:FindFirstChild("Dot") :: GuiObject?
			if dot then
				dot.AnchorPoint = Vector2.new(0, 0.5)
				dot.Position = UDim2.fromScale(0, 0.5)
			end
		end
	end
	Kit.shrinkToFit(name, s.heroName)
	if starter and tileH > 0 then
		StarterHero.draw(middle, starter, tileW, tileH, midRoom, s.tag, withLine, says)
	else
		starter = nil
	end
	local chip = if starter then nil else tag(entry, middle, s.tag, ctx.isOn)
	if chip then
		chip.LayoutOrder = 2
	end
	local say = if starter then "" else lineOf(entry, ctx.isOn)
	if say ~= "" then
		local line = words("What", middle, math.max(s.line, 17))
		line.LayoutOrder = 3
		line.FontFace = Kit.BODY_FACE
		line.TextColor3 = Kit.INK_SOFT
		line.Size = UDim2.new(1, 0, 0, math.max(s.line, 17) + 6)
		line.Text = say
		Kit.shrinkToFit(line, math.max(s.line, 17))
	end
	local holder = frame("Button", c)
	holder.AnchorPoint = Vector2.new(1, 0.5)
	holder.Position = UDim2.new(1, -inset - 4, 0.5, 0)
	holder.Size = UDim2.fromOffset(buyW, buyH)
	ctx.button(entry, holder, buyH, s.buyText + 2, buyW)
	if starter then
		local clear = SmallFit.short()
		if clear and starter.saved ~= nil then
			-- (smallFit) the chip and the button are centred in the card together
			holder.Position = UDim2.new(1, -inset - 4, 0.5, (s.tag + 8 + StarterHero.SAVE_GAP) / 2)
		end
		StarterHero.saveChip(holder, starter, s.tag, clear)
	end
	if not entry.owned and not entry.locked then
		ShopMotion.breathe(holder)
	end
end

-- A card in a row: picture and name (with its tag) at the top, the line (wide screens), the button at the foot.
local function small(
	entry: StoreTabRules.Entry,
	parent: Instance,
	ctx: Ctx,
	s: Sizes,
	width: number,
	height: number,
	order: number
)
	local c = card(entry.key, parent, UDim2.fromOffset(width, height), entry)
	c.LayoutOrder = order
	pad(c, 8)
	local buyH = ctx.tap(s.buy)
	local inner = width - 16
	local lineH = if s.line > 0 then s.line + 6 else 0
	-- (issue 2486, rule 9) a crate shows its chances on the card: under the picture where a card has a line (a wide
	-- screen), else beside the picture under the name (a phone)
	local crate = entry.kind == "crate"
	local oddsH = s.tag + 12
	local oddsBelow = crate and lineH > 0
	if oddsBelow then
		lineH = oddsH + 4
	end
	local tagWords = if entry.owned
		then nil
		elseif entry.was and not entry.locked then saleWords(entry)
		else tagWordsOf(entry, ctx.isOn)
	local textNeed = math.max(
		measure(entry.name, s.name),
		if tagWords then measure(tagWords, s.tag) + 16 else 0,
		if crate and not oddsBelow then CrateOddsStrip.need() else 0
	) + 10
	local picSide = math.max(
		40,
		math.min(math.floor(inner * 0.4), height - 16 - buyH - 8 - lineH - 4, inner - 8 - textNeed)
	)
	local top = frame("Top", c)
	-- (shopRoomy) on a phone the picture and the words stand in the middle of the room over the button, so the cards of
	-- a row line up whatever their pictures' sizes
	local topH = if held() and lineH == 0 then height - 16 - buyH - 8 else picSide
	top.Size = UDim2.new(1, 0, 0, topH)
	local hasInfo = entry.kind == "pass"
		or entry.kind == "pack"
		or entry.kind == "everypass"
		or crate
		or (entry.kind == "starter" and ctx.isOn(StarterViewRules.BUY_NOW_FLAG)) -- (starterBuyNow) opens its window
	-- (smallFit, issue 3888) on a phone the picture gives a few px so the name ends before the "i" on the corner:
	-- "Second Builder" ran into it
	local dotRoom = 0
	local picWide = picSide
	if SmallFit.short() and hasInfo and not crate then
		dotRoom = INFO_ROOM
		picWide = math.max(PIC_LEAST, picSide - INFO_ROOM)
	end
	local picture = tile(entry, top, picWide, s.tag - 2, false)
	picture.Position = UDim2.fromOffset(0, (topH - picWide) / 2)
	if hasInfo then
		-- (issue 2398) the "i" hangs on the row's top right corner: on a phone the picture is small and the dot on its
		-- corner hid a fifth of it. (issue 2486) a crate's "i" opens its chance list.
		ctx.info(entry, top)
		local info = top:FindFirstChild("Info") :: GuiObject?
		if info and dotRoom > 0 then
			info.Position = UDim2.new(1, INFO_OUT, 0, -12)
		end
	end
	local right = frame("Right", top)
	right.Position = UDim2.fromOffset(picWide + 8, 0)
	right.Size = UDim2.new(1, -(picWide + 8), 1, 0)
	local stack = list(right, false, 4)
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	local cardsOn = ctx.isOn(ShopLook.CARDS_FLAG)
	local nameSize = if cardsOn then s.name + 2 else s.name
	local name = words("Name", right, nameSize)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, -dotRoom, 0, nameSize + 6)
	name.Text = entry.name
	Kit.shrinkToFit(name, nameSize)
	local chip = tag(entry, right, s.tag, ctx.isOn, true)
	if chip then
		chip.LayoutOrder = 2
	end
	if cardsOn and lineH == 0 and not crate then
		-- (shopCards) a phone has no line under the picture: what it does goes beside it, under the name
		-- Only when it fits on one line at the text floor (19 design px): beside a small picture on a narrow phone a
		-- longer line ("You and helpers", "Every pass, now and later") ended in "..." (nightly UI gate 2026-12-19).
		-- The "i" and the picture still say what the card is. Measured in the title font, a touch wider than the body's.
		local say = lineOf(entry, ctx.isOn)
		if ctx.isOn(ShopLook.ROOMY_FLAG) and chip and chip.Name == "Tag" then
			say = "" -- (shopRoomy) "2 builds" over "2 builds at once": the tag says it, the "i" says the rest
		end
		if say ~= "" and measure(say, 19) <= inner - picWide - 8 then
			local what = words("What", right, s.tag)
			what.LayoutOrder = 4
			what.FontFace = Kit.BODY_FACE
			what.TextColor3 = Kit.INK_SOFT
			what.Size = UDim2.new(1, 0, 0, s.tag + 4)
			what.Text = say
			Kit.shrinkToFit(what, s.tag)
		end
	end
	if crate and not oddsBelow then
		CrateOddsStrip.draw(right, inner - picSide - 8, oddsH, s.tag + 2).LayoutOrder = 3
	elseif oddsBelow then
		CrateOddsStrip.draw(c, inner, oddsH, s.tag + 2).Position = UDim2.fromOffset(0, picSide + 4)
	end
	local say = if lineH > 0 and not crate then lineOf(entry, ctx.isOn) else ""
	if say ~= "" then
		local line = words("What", c, s.line)
		line.FontFace = Kit.BODY_FACE
		line.TextColor3 = Kit.INK_SOFT
		line.Position = UDim2.fromOffset(0, picSide + 4)
		line.Size = UDim2.new(1, 0, 0, lineH)
		line.Text = say
		Kit.shrinkToFit(line, s.line)
	end
	local holder = frame("Button", c)
	holder.AnchorPoint = Vector2.new(0, 1)
	holder.Position = UDim2.fromScale(0, 1)
	holder.Size = UDim2.new(1, 0, 0, buyH)
	ctx.button(entry, holder, buyH, s.buyText, inner)
end

-- (shopRoomy) The picture's side and the buy button's width in a row of cards `width` wide: what the longest name and
-- tag of the tab leave them, so every card of the tab is alike.
local function rowParts(ctx: Ctx, s: Sizes, width: number, height: number): (number, number)
	local need = 0
	for _, entry in ctx.entries do
		if not entry.wide or entry.top then
			local says = if entry.was
					and not entry.owned
					and not entry.locked
				then saleWords(entry)
				else tagWordsOf(entry, ctx.isOn)
			need = math.max(
				need,
				measure(entry.name, s.name) + 4,
				if says and not entry.owned then measure(says, TEXT_FLOOR) + 20 else 0
			)
		end
	end
	local pic = height - 2 * ROOMY_INSET
	local left = math.floor(width - 2 * ROOMY_INSET - pic - 2 * ROOMY_BESIDE - need)
	local give = math.clamp(ROOMY_BUY_FAIR - left, 0, math.max(0, pic - ROOMY_PIC_LEAST))
	return pic - give, math.clamp(left + give, ROOMY_BUY_LEAST, ROOMY_BUY)
end

-- (shopRoomy) A phone's card outside Featured: the picture with its "i", the name over its tag (or its one line), and
-- the buy button at the right, as the big card on Featured has them.
local function rowCard(
	entry: StoreTabRules.Entry,
	parent: Instance,
	ctx: Ctx,
	s: Sizes,
	width: number,
	height: number,
	order: number,
	picSide: number,
	buyW: number
)
	local c = card(entry.key, parent, UDim2.fromOffset(width, height), entry)
	c.LayoutOrder = order
	local inset = ROOMY_INSET
	local buyH = ctx.tap(s.buy)
	local pic = tile(entry, c, picSide, s.tag, false)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, inset, 0.5, 0)
	if entry.kind ~= "catpass" and entry.kind ~= "thankyou" then
		ctx.info(entry, pic)
		local info = pic:FindFirstChild("Info") :: GuiObject?
		if info then
			info.Position = UDim2.new(1, 11, 0, -13) -- further off the picture than on a big card: this one is small
		end
	end
	local left = inset + picSide + ROOMY_BESIDE
	local room = width - left - ROOMY_BESIDE - buyW - inset
	local middle = frame("Words", c)
	middle.Position = UDim2.fromOffset(left, 0)
	middle.Size = UDim2.new(0, room, 1, 0)
	local stack = list(middle, false, 4)
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	local name = words("Name", middle, s.name)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.name + 8)
	name.Text = entry.name
	Kit.shrinkToFit(name, s.name)
	local chip = tag(entry, middle, s.tag, ctx.isOn, true)
	if chip then
		chip.LayoutOrder = 2
	else
		local say = lineOf(entry, ctx.isOn)
		if say ~= "" and measure(say, TEXT_FLOOR) <= room then
			local what = words("What", middle, TEXT_FLOOR)
			what.LayoutOrder = 2
			what.FontFace = Kit.BODY_FACE
			what.TextColor3 = Kit.INK_SOFT
			what.Size = UDim2.new(1, 0, 0, TEXT_FLOOR + 4)
			what.Text = say
			Kit.shrinkToFit(what, TEXT_FLOOR)
		end
	end
	local holder = frame("Button", c)
	holder.AnchorPoint = Vector2.new(1, 0.5)
	holder.Position = UDim2.new(1, -inset, 0.5, 0)
	holder.Size = UDim2.fromOffset(buyW, buyH)
	ctx.button(entry, holder, buyH, s.buyText, buyW)
end

-- (shopCards) The Crates tab as one wide row: the crate's picture with its chances "i", its name and chances, and
-- each pack's buy button side by side with its count over it. Every button still opens the crate window with the
-- full chance list first (rule 9), as the pack cards did.
local function crateRow(
	entries: { StoreTabRules.Entry },
	page: Instance,
	ctx: Ctx,
	s: Sizes,
	width: number
)
	local high = s.cardH
	local c = card("CrateRow", page, UDim2.fromOffset(width - 14, high), nil)
	c.LayoutOrder = 1
	pad(c, 8)
	local inner = width - 14 - 16
	local first = entries[1]
	local picSide = math.max(56, math.min(high - 16, math.floor(inner * 0.24)))
	local pic = tile(first, c, picSide, s.tag - 2, false)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.fromScale(0, 0.5)
	ctx.info(first, pic)
	local roomW = inner - picSide - 12
	local right = frame("Right", c)
	right.Position = UDim2.fromOffset(picSide + 12, 0)
	right.Size = UDim2.new(1, -(picSide + 12), 1, 0)
	local stack = list(right, false, 4)
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	local name = words("Name", right, s.name + 4)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.name + 10)
	name.Text = CrateRules.nameOf(CrateRules.SHOP_KIND)
	Kit.shrinkToFit(name, s.name + 4)
	CrateOddsStrip.draw(right, math.min(roomW, CrateOddsStrip.need() * 2), s.tag + 12, s.tag + 2).LayoutOrder =
		2
	local gap = s.gap + 4
	local buyH = ctx.tap(s.buy)
	local buys = frame("Buys", right)
	buys.LayoutOrder = 3
	buys.Size = UDim2.new(1, 0, 0, s.tag + 6 + buyH)
	list(buys, true, gap)
	local cellW = math.floor((roomW - (#entries - 1) * gap) / math.max(#entries, 1))
	for index, entry in entries do
		local cell = frame(`Buy{index}`, buys)
		cell.LayoutOrder = index
		cell.Size = UDim2.new(0, cellW, 1, 0)
		local count = words("Count", cell, s.tag + 2)
		count.TextXAlignment = Enum.TextXAlignment.Center
		count.Size = UDim2.new(1, 0, 0, s.tag + 6)
		count.Text = entry.name
		Kit.shrinkToFit(count, s.tag + 2)
		local holder = frame("Button", cell)
		holder.AnchorPoint = Vector2.new(0, 1)
		holder.Position = UDim2.fromScale(0, 1)
		holder.Size = UDim2.new(1, 0, 0, buyH)
		ctx.button(entry, holder, buyH, s.buyText, cellW)
	end
end

local function empty(page: Instance, s: Sizes)
	if RoomFill.on() then
		-- (roomFill, issue 3646) the shop picture and the words in the middle of the page, not one line at its top
		local note = RoomFill.note(page, "Shop", ShopViewRules.EMPTY, 300, s.height - 12, s.name)
		note.frame.LayoutOrder = 1
		return
	end
	local label = words("Empty", page, s.name)
	label.LayoutOrder = 1
	label.FontFace = Kit.BODY_FACE
	label.TextColor3 = Kit.INK_SOFT
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Size = UDim2.new(1, 0, 0, s.cardH // 2)
	label.Text = ShopViewRules.EMPTY
end

-- Featured: the big card and up to three under it, sized to the page so nothing scrolls.
local function featured(page: Frame, ctx: Ctx, s: Sizes, width: number)
	list(page, false, s.gap)
	local first = ctx.entries[1]
	if first == nil then
		empty(page, s)
		return
	end
	hero(first, page, ctx, s, width)
	if #ctx.entries < 2 then
		return
	end
	local row = frame("Picks", page)
	row.LayoutOrder = 2
	local rowH = s.height - 8 - s.heroH - s.gap
	row.Size = UDim2.fromOffset(width, rowH)
	list(row, true, s.gap)
	local cellW = math.floor((width - 2 * s.gap) / 3)
	for index = 2, math.min(#ctx.entries, StoreTabRules.FEATURED_MOST) do
		small(ctx.entries[index], row, ctx, s, cellW, rowH, index)
	end
end

-- Every other tab: rows of cards in a list that scrolls when a tab has more than fits.
local function cardGrid(page: ScrollingFrame, ctx: Ctx, s: Sizes, width: number)
	local rowsList = list(page, false, s.gap)
	rowsList.HorizontalAlignment = Enum.HorizontalAlignment.Left
	if #ctx.entries == 0 then
		empty(page, s)
		return
	end
	-- (saleEnds, issue 3062) one plain line over a tab with sale cards: the date the struck prices end
	local ends = SaleRules.endsWords(ctx.isOn)
	local endsH = 0
	if ends then
		for _, entry in ctx.entries do
			if entry.was and not entry.owned and not entry.locked then
				local line = words("SaleEnds", page, s.tag)
				line.LayoutOrder = 0
				line.FontFace = Kit.BODY_FACE
				line.TextColor3 = Kit.INK_SOFT
				line.Size = UDim2.new(1, 0, 0, s.tag + 6)
				line.Text = ends
				endsH = s.tag + 6 + s.gap
				break
			end
		end
	end
	if ctx.isOn(ShopLook.CARDS_FLAG) and ctx.current == "Crates" then
		local allCrates = true
		for _, entry in ctx.entries do
			allCrates = allCrates and entry.kind == "crate"
		end
		if allCrates then
			crateRow(ctx.entries, page, ctx, s, width)
			return
		end
	end
	local perRow = StoreTabRules.perRow(ctx.short)
	local cellW = math.floor((width - 14 - (perRow - 1) * s.gap) / perRow)
	local tidy = ctx.isOn(StoreTabRules.GRID_FLAG)
	local splitRows: { { StoreTabRules.Entry } } = StoreTabRules.rows(ctx.entries, perRow)
	if tidy then
		splitRows = StoreTabRules.tidyRows(ctx.entries, perRow)
	end
	local asRows = held() and ctx.current ~= "CatPass" and ctx.current ~= "Crates"
	local cardH = s.cardH
	if asRows then
		local left = s.height - PAGE_TOP - PAGE_FOOT - endsH - (ROOMY_ROWS - 1) * s.gap
		if #splitRows > ROOMY_ROWS then
			left -= s.gap + ROOMY_PEEK
		end
		cardH = math.clamp(left // ROOMY_ROWS, ctx.tap(s.buy) + 12, ROOMY_ROW_MOST)
	end
	local previews = ctx.current == LooksPackRules.TAB and ctx.isOn(PackPreviewRules.FLAG)
	for rowIndex, row in splitRows do
		local line = frame(`Row{rowIndex}`, page)
		line.LayoutOrder = 2 * rowIndex - 1
		line.Size = UDim2.new(1, 0, 0, cardH)
		list(line, true, s.gap)
		local rowW = cellW
		if tidy and #row > 0 then
			-- (passGrid) the cards of a row fill it: a wide card the whole row (it sat alone at a third of it)
			rowW = math.floor((width - 14 - (#row - 1) * s.gap) / #row)
		end
		for index, entry in row do
			if asRows then
				local picSide, buyW = rowParts(ctx, s, cellW, cardH)
				if #row == 1 and rowW > cellW then
					buyW = ROOMY_BUY_WIDE
				end
				rowCard(entry, line, ctx, s, rowW, cardH, index, picSide, buyW)
			else
				small(entry, line, ctx, s, rowW, cardH, index)
			end
		end
		if previews then
			-- (packPreview, issue 3899) what each pack looks like in the game, under its card: one row of packs left
			-- half the page blank
			local keys: { string } = {}
			for _, entry in row do
				table.insert(keys, entry.key)
			end
			PackPreview.draw(page, keys, {
				cardW = rowW,
				gap = s.gap,
				-- (shopRoomy) two rows of packs: the second row's cards stand whole under the first row's pictures
				used = PAGE_TOP + PAGE_FOOT + endsH + cardH + s.gap + (if asRows
						and #splitRows == 2
					then s.gap + cardH + 6 - PackPreviewRules.PEEK
					else 0),
				pageW = width,
				pageH = s.height,
				rows = #splitRows,
				textSize = s.tag,
				order = 2 * rowIndex,
			})
		end
	end
end

-- (shopPage, issue 4752) UI/ShopPage draws its own cards with the same words and tags, and puts the big card (the Starter
-- Pack's) on its page as it is here.
ShopLook.hero = hero
ShopLook.lineOf = lineOf
ShopLook.tag = tag

-- Draws the rail and the current tab into `grid` (ShopWindow's body row, a horizontal list).
function ShopLook.draw(grid: Frame, ctx: Ctx)
	local s = ShopLook.sizes(ctx.short, ctx.tiny)
	if ctx.tiny and ctx.isOn(StoreTabRules.ONE_BAR_FLAG) then
		local camera = Workspace.CurrentCamera
		if camera and camera.ViewportSize.Y / Kit.screenScale() >= BAR_TINY_SCREEN then
			s = table.clone(s)
			s.height = BAR_TINY_HEIGHT
		end
	end
	grid.Size = UDim2.new(1, 0, 0, s.height)
	local railW = rail(grid, ctx, s)
	local width = ctx.inner - railW - s.gap
	if ctx.current == StoreTabRules.FIRST then
		local page = frame("Cards", grid)
		page.LayoutOrder = 2
		page.Size = UDim2.fromOffset(width, s.height)
		local fills = ctx.isOn(Window.KEEP_FULL_FLAG)
		if fills then
			-- (keepFull, issue 4705) as tall as the grid, which keeps the height a taller tab gave it (windowSteady)
			page.Size = UDim2.new(0, width, 1, 0)
		end
		local inset = Instance.new("UIPadding")
		inset.PaddingTop, inset.PaddingBottom = UDim.new(0, 6), UDim.new(0, 2)
		inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
		inset.Parent = page
		featured(page, ctx, s, width - 8)
		if fills then
			RoomFill.spread(page) -- its two rows share the room left, as every other tab's do
		end
		return
	end
	local page = Instance.new("ScrollingFrame")
	page.Name = "Cards"
	page.LayoutOrder = 2
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 6
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new()
	page.Size = UDim2.fromOffset(width, s.height)
	page.Parent = grid
	local inset = Instance.new("UIPadding")
	inset.PaddingTop, inset.PaddingBottom = UDim.new(0, PAGE_TOP), UDim.new(0, PAGE_FOOT)
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 4), UDim.new(0, 10)
	inset.Parent = page
	if ctx.current == "Codes" then
		local codes = list(page, false, s.gap)
		codes.HorizontalAlignment = Enum.HorizontalAlignment.Left
		ctx.codes(page, width)
		return
	end
	local sales = ctx.sales
	if not (ctx.current == "CatPass" and sales ~= nil and sales(page, width - 14, ctx.short)) then
		cardGrid(page, ctx, s, width)
	end
	-- (roomFill, issue 3646) a tab with fewer rows than the page holds spreads them over it, no blank band at its foot
	RoomFill.spread(page)
end

return ShopLook
