--!strict
-- PassSales: the Shop's CatPass tab as a sales page (switch passSales, issue 3377; Derek 2026-12-16: "since cat pass is
-- its own tab can make the pass much better and show what it gives with images etc here to sell it well"). From the
-- top: the unlock banner (UI/PassBanner: the ticket and the price plain), then the Free and the Paid track side by
-- side with four of their best rewards each as pictures, then one calm line on how levels fill and a button that opens
-- the CatPass window. The rewards come from the CatPass's own table (CatPassViewRules.columns), so nothing here is a
-- second list. No timer, no pulse, no pressure words; a bought Paid track says so and the banner leaves.
--
-- (passPitch, issue 4616) With that switch on the page is UI/PassPitch: a big price in the middle and only the paid
-- rewards, as real pictures.
--
--   PassSales.on()                          the switch
--   PassSales.set(state, price)             the CatPass state (nil between seasons) and the paid track's Robux price
--   PassSales.onBuy(fn)                     fn() when the banner is tapped (UI buys through the CatPass window)
--   PassSales.onOpen(fn)                    fn() on "Open the CatPass"
--   PassSales.draw(page, width, short)      draws into the tab's scroll page; false when there is no season (the tab
--                                           then keeps its plain card)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CatPassViewRules = require(Shared:WaitForChild("CatPassViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassPitchRules = require(Shared:WaitForChild("PassPitchRules"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local SmallFitRules = require(Shared:WaitForChild("SmallFitRules"))
local TrueWordsRules = require(Shared:WaitForChild("TrueWordsRules"))

local CatPassLayout = require(script.Parent:WaitForChild("CatPassLayout"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PassBanner = require(script.Parent:WaitForChild("PassBanner"))
local PassPitch = require(script.Parent:WaitForChild("PassPitch"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local PassSales = {}

local NOTE_SIZE = 18 -- (smallFit) design px: the note under the tracks on a phone

PassSales.FLAG = "passSales"

local SIZES = {
	full = {
		banner = 96,
		head = 34,
		headText = 22,
		pic = 64,
		words = 17,
		level = 15,
		pad = 10,
		gap = 10,
		note = 18,
		open = 48,
	},
	short = {
		banner = 72,
		head = 28,
		headText = 19,
		pic = 42,
		words = 15,
		level = 13,
		pad = 6,
		gap = 6,
		note = 16,
		open = 44,
	},
}
local TILES = 4 -- rewards shown for each track
local FREE_FILL, FREE_EDGE = Color3.fromHex("E9FBE3"), Color3.fromHex("3DBF3F")
local PAID_FILL, PAID_EDGE = Color3.fromHex("FFF3C4"), Color3.fromHex("F2B01E")
local OPEN_TOP, OPEN_BOTTOM = Color3.fromHex("FFFFFF"), Color3.fromHex("FFE7EF")

local state: CatPassRules.State? = nil
local price: number? = nil
local buyListeners: { () -> () } = {}
local openListeners: { () -> () } = {}

function PassSales.on(): boolean
	return LiveFlags.isOn(PassSales.FLAG)
end

function PassSales.set(newState: CatPassRules.State?, newPrice: number?)
	state, price = newState, newPrice
end

-- (passPitch) The page's pictures, fetched as the Shop opens so the tab is drawn whole.
function PassSales.preload()
	if state ~= nil and PassSales.on() then
		PassPitch.preload()
	end
end

function PassSales.onBuy(fn: () -> ())
	table.insert(buyListeners, fn)
end

function PassSales.onOpen(fn: () -> ())
	table.insert(openListeners, fn)
end

local function tell(listeners: { () -> () })
	for _, listener in listeners do
		task.spawn(listener)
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
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.TextColor3 = Kit.INK
	l.TextSize = size
	Kit.minText(l)
	l.Parent = parent
	return l
end

local function hasPicture(name: string): boolean
	local image = Icons.IMAGES[name]
	return image ~= nil and image ~= "" and not Icons.hasFailed(image)
end

-- The rewards that sell the track: outfits, themes and pets first, then crates, then the rest, `TILES` of them and in
-- level order, so the last (level 30) reward is among them when it is a pet or an outfit.
type Pick = { cell: CatPassViewRules.Cell, level: number }
type Ranked = { cell: CatPassViewRules.Cell, level: number, rank: number }

local function best(
	columns: { CatPassViewRules.Column },
	paid: boolean,
	most: number
): { { cell: CatPassViewRules.Cell, level: number } }
	local ranked: { Ranked } = {}
	for _, column in columns do
		local cell = if paid then column.paid else column.free
		local rank = if cell.pet ~= nil or cell.wearKind ~= nil
			then 1
			elseif cell.crate ~= nil then 2
			else 3
		table.insert(ranked, { cell = cell, level = column.level, rank = rank })
	end
	table.sort(ranked, function(a: Ranked, b: Ranked)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.level > b.level
	end)
	local out: { Pick } = {}
	for index = 1, math.min(most, #ranked) do
		table.insert(out, { cell = ranked[index].cell, level = ranked[index].level })
	end
	table.sort(out, function(a: Pick, b: Pick)
		return a.level < b.level
	end)
	return out
end

local function track(
	parent: Instance,
	order: number,
	name: string,
	paid: boolean,
	columns: { CatPassViewRules.Column },
	width: number,
	height: number,
	s: typeof(SIZES.full)
)
	local card = frame(if paid then "Paid" else "Free", parent)
	card.LayoutOrder = order
	card.Size = UDim2.fromOffset(width, height)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = if paid then PAID_FILL else FREE_FILL
	Kit.corner(card, UDim.new(0, 16))
	Kit.stroke(card, 3).Color = if paid then PAID_EDGE else FREE_EDGE
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	inset.PaddingTop, inset.PaddingBottom = UDim.new(0, s.pad - 2), UDim.new(0, s.pad - 2)
	inset.Parent = card
	local head = words("Head", card, s.headText)
	head.Size = UDim2.new(1, 0, 0, s.head)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.Text = name
	local row = frame("Row", card)
	row.Position = UDim2.fromOffset(0, s.head + 2)
	row.Size = UDim2.new(1, 0, 1, -(s.head + 2))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, s.gap - 2)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = row
	local inner = width - 2 * s.pad
	-- (smallFit, issue 3888) on a small phone one reward fewer, so "Snowflake" is not broken in its narrow tile
	local small = SmallFit.short()
	local tiles = if small
		then math.min(TILES, SmallFitRules.tiles(inner, s.gap - 2, (Kit.screenScale())))
		else TILES
	local tileW = math.floor((inner - (tiles - 1) * (s.gap - 2)) / tiles)
	for index, pick in best(columns, paid, tiles) do
		local tile = frame(`Tile{index}`, row)
		tile.LayoutOrder = index
		tile.Size = UDim2.new(0, tileW, 1, 0)
		tile:SetAttribute("Hint", pick.cell.says)
		local pic = frame("Pic", tile)
		pic.AnchorPoint = Vector2.new(0.5, 0)
		pic.Position = UDim2.fromScale(0.5, 0)
		pic.Size = UDim2.fromOffset(math.min(s.pic, tileW), math.min(s.pic, tileW))
		Icons.draw(
			CatPassLayout.picture(pick.cell.icon, pick.cell.wearKind, pick.cell.crate, hasPicture),
			pic
		)
		local label = words("Words", tile, s.words)
		label.FontFace = Kit.BODY_FACE
		label.Position = UDim2.fromOffset(0, s.pic + 2)
		label.Size = UDim2.new(1, 0, 0, math.ceil(s.words * 2.3))
		label.TextWrapped = true
		label.TextYAlignment = Enum.TextYAlignment.Top
		if small then
			SmallFit.name(label, pick.cell.words, s.words, tileW, math.ceil(s.words * 2.3))
		else
			label.Text = pick.cell.words
		end
		local level = words("Level", tile, s.level)
		level.FontFace = Kit.BODY_FACE
		level.TextColor3 = Kit.INK_SOFT
		level.Position = UDim2.fromOffset(0, s.pic + 2 + math.ceil(s.words * 2.3))
		level.Size = UDim2.new(1, 0, 0, math.ceil(s.level * 1.3))
		level.Text = `Level {pick.level}`
		if small then
			SmallFit.keep(level, math.floor(Kit.keepText(s.level))) -- its line has no room to grow
		end
	end
end

-- (shopPage, issue 4752) What the CatPass card shows now, as one word: the card is drawn again only when it changes.
function PassSales.mark(): string
	local now = state
	if now == nil then
		return "none"
	end
	return `{now.season} {now.owned} {price or 0} {PassPitchRules.promise(now)} {PassPitch.on()}`
end

-- (shopPage) The CatPass as one wide card (PassPitch.brief); false when there is no season or passPitch is off (the
-- page then shows its plain card).
function PassSales.brief(
	card: Frame,
	width: number,
	high: number,
	buyW: number,
	tap: number,
	short: boolean,
	ink: (label: TextLabel) -> ()
): Frame | boolean
	local now = state
	if now == nil or not (PassSales.on() and PassPitch.on()) then
		return false
	end
	return PassPitch.brief(card, {
		state = now,
		price = price,
		width = width,
		short = short,
		buy = function()
			tell(buyListeners)
		end,
		open = function()
			tell(openListeners)
		end,
	}, high, buyW, tap, ink)
end

function PassSales.draw(page: ScrollingFrame, width: number, short: boolean): boolean
	local now = state
	if now == nil then
		return false
	end
	if PassPitch.on() then
		return PassPitch.draw(page, {
			state = now,
			price = price,
			width = width,
			short = short,
			buy = function()
				tell(buyListeners)
			end,
			open = function()
				tell(openListeners)
			end,
		})
	end
	local columns = CatPassViewRules.columns(now, LiveFlags.isOn)
	if #columns == 0 then
		return false
	end
	local s = if short then SIZES.short else SIZES.full
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, s.gap)
	layout.Parent = page
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local cost = price
	if CatPassViewRules.canBuy(now) and cost ~= nil then
		local parts = PassBanner.build(page, "Banner")
		parts.button.LayoutOrder = nextOrder()
		PassBanner.apply(parts, {
			width = width,
			height = s.banner,
			title = "Unlock the Paid track",
			line = if width >= 380 and not short then "A bonus reward on every level" else "",
			price = ShopViewRules.priceText(cost),
			titleSize = s.headText + 2,
			lineSize = s.note,
			priceSize = s.headText,
			says = `Buy the Paid track for {cost} Robux`,
		})
		parts.button.Activated:Connect(function()
			tell(buyListeners)
		end)
	elseif now.owned then
		local owned = words("Owned", page, s.headText)
		owned.LayoutOrder = nextOrder()
		owned.Size = UDim2.new(1, 0, 0, s.head)
		owned.TextXAlignment = Enum.TextXAlignment.Left
		owned.Text = "You have the Paid track"
	end

	local half = math.floor((width - s.gap) / 2)
	local trackH = s.head
		+ s.pic
		+ math.ceil(s.words * 2.3)
		+ math.ceil(s.level * 1.3)
		+ 2 * s.pad
		+ 6
	local pair = frame("Tracks", page)
	pair.LayoutOrder = nextOrder()
	pair.Size = UDim2.fromOffset(width, trackH)
	local pairList = Instance.new("UIListLayout")
	pairList.FillDirection = Enum.FillDirection.Horizontal
	pairList.SortOrder = Enum.SortOrder.LayoutOrder
	pairList.Padding = UDim.new(0, s.gap)
	pairList.Parent = pair
	track(pair, 1, "Free for everyone", false, columns, half, trackH, s)
	track(pair, 2, "Paid track", true, columns, half, trackH, s)

	local note = words("Note", page, s.note)
	note.LayoutOrder = nextOrder()
	note.FontFace = Kit.BODY_FACE
	note.TextColor3 = Kit.INK_SOFT
	note.TextWrapped = true
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Size = UDim2.new(1, 0, 0, math.ceil(s.note * (if short then 1.4 else 2.7)))
	if SmallFit.short() then
		-- (smallFit, issue 3888) both its lines whole: the box held one and cut the letters of each
		SmallFit.keep(note, NOTE_SIZE)
		note.Size = UDim2.new(1, 0, 0, math.ceil(NOTE_SIZE * SmallFit.grow(NOTE_SIZE) * 2.6))
	end
	-- (trueWords) the points by the name the CatPass itself gives them ("pass stars")
	local points = if LiveFlags.isOn(TrueWordsRules.FLAG) then PawLess.words() else "paws"
	note.Text =
		`{CatPassRules.LEVELS} levels. Quests and washed cats earn {points}, and every 100 {points} fill a level. The free rewards stay free.`

	local scale = Kit.screenScale()
	local tap = math.max(s.open, math.ceil(44 / scale) + 1) -- a 44 px tap at the window's scale
	local open = Window.button("Open", "Open the CatPass", page, OPEN_TOP, OPEN_BOTTOM)
	open.LayoutOrder = nextOrder()
	open.Size = UDim2.fromOffset(math.min(width, 320), tap)
	open.TextColor3 = Kit.INK
	open.TextStrokeTransparency = 1
	open.TextSize = s.headText - 2
	open:SetAttribute("Says", "Open the CatPass")
	open.Activated:Connect(function()
		tell(openListeners)
	end)
	return true
end

return PassSales
