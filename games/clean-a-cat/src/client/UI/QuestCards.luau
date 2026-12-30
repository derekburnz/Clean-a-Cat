--!strict
-- QuestCards (issue 4750, switch questCards): the pieces of the Quests window laid out like Derek's picture. Words,
-- times, colours and the lines come from shared/QuestCardViewRules; UI/QuestBook owns the window and its
-- tab row and says which list goes where.
--
--   QuestCards.on()                                 the switch
--   QuestCards.sizes(short, slim)                   the pieces' sizes in design px, for a phone or a larger screen;
--                                                   `slim` (questRoom) for a phone's window beside Roblox's buttons
--   QuestCards.least(s)                             the narrowest column that holds every quest's words
--   QuestCards.height(count, s)                     how tall `count` cards are in a list
--   QuestCards.look(parent)                         what the columns in `parent` were drawn for, nil without any
--   QuestCards.columns(parent, look, colW, high, s) the two columns with their heads and the line between them;
--                                                   returns the Daily and the Weekly list. Weekly keeps Daily's height
--   QuestCards.kept(parent, high)                   the lists of the columns that stay, at `high` again
--   QuestCards.list(name, parent, high, s)          one list that scrolls
--   QuestCards.quest(index, entry, s)               one quest's card, for fill
--   QuestCards.crate(crate, s)                      the weekly crate's card, for fill
--   QuestCards.fill(list, cards)                    shows these cards: one that shows the same already is not made again
--   QuestCards.fresh(dayEnds, keep)                 before a redraw: the day's end is kept, the old times are let go
--                                                   unless the columns stay
--   QuestCards.time(label, kind, before)            `label` shows the time to the "day" or "week" reset
--   QuestCards.run(layer)                           the times move once a second while the window `layer` shows
--
-- A finished quest is paid by the server, so its card has no Claim: it turns green with a tick and says Done!
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestCardViewRules = require(Shared:WaitForChild("QuestCardViewRules"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local QuestCards = {}

local MIN_TAP = 44 -- real px
local WORD_SLACK = 1.12 -- a device draws words a little wider than they measure
local EDGE = 3 -- design px round a list's cards for their outlines
local BAR_SIDE = 12 -- design px at a list's right for its scroll bar

-- A card's colours, top and bottom. Easy is the window's own blush, never stark white on pink (Derek 2026-12-19).
local FACE: { [string]: { Color3 } } = {
	easy = { Color3.fromHex("FFF6F9"), Color3.fromHex("F6C9D8") },
	gold = { Color3.fromHex("FFDF57"), Color3.fromHex("FF9B3D") },
	blue = { Color3.fromHex("7CD0FF"), Color3.fromHex("3C93E6") },
	red = { Color3.fromHex("FF8F7D"), Color3.fromHex("E5455C") },
	done = { Color3.fromHex("C6F3D3"), Color3.fromHex("7FD79E") },
}
local TRACK = Color3.fromHex("33141D")
local FILL = Color3.fromHex("5FDD8C")
local FILL_DONE = Color3.fromHex("2AA562") -- a full bar still stands off the green card

local SIZES = {
	full = {
		gap = 10,
		colGap = 14,
		head = 36,
		time = 24,
		card = 104,
		pad = 10,
		pic = 56,
		say = 22,
		bar = 22,
		count = 19,
		reward = 88,
		coin = 66,
		amount = 26,
		edge = 3,
	},
	short = {
		gap = 7,
		colGap = 10,
		head = 26,
		time = 20,
		card = 76,
		pad = 7,
		pic = 40,
		say = 19,
		bar = 15,
		count = 19,
		reward = 66,
		coin = 48,
		amount = 21,
		edge = 3,
	},
}
export type Sizes = typeof(SIZES.full)

-- (questRoom, issue 5340) a phone's cards with less air across, so two columns fit beside Roblox's buttons
local SLIM: Sizes = table.clone(SIZES.short)
SLIM.colGap = 5
SLIM.pad = 5
SLIM.pic = 36
SLIM.reward = 52

export type Extra = { picture: string, amount: string } -- an Icons name and "x2"
export type Crate = {
	picture: string, -- an Icons name
	done: number,
	total: number,
	taken: boolean,
	chances: (() -> ())?, -- opens the crate's list of what is inside
	daily: boolean?, -- (cosmeticCrates) the day's crate, over the daily quests
	extra: Extra?, -- (cosmeticCrates) what comes with the crate
}

function QuestCards.on(): boolean
	return LiveFlags.isOn(QuestCardViewRules.FLAG)
end

function QuestCards.sizes(short: boolean, slim: boolean?): Sizes
	if slim then
		return SLIM
	end
	return if short then SIZES.short else SIZES.full
end

local function measure(text: string, size: number): number
	return TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X
end

function QuestCards.least(s: Sizes): number
	local size = math.max(Kit.drawnSize(s.say), Kit.floorSize())
	local most = 0
	for _, line in QuestCardViewRules.lines() do
		most = math.max(most, measure(line, size))
	end
	local fixed = EDGE + BAR_SIDE + s.pad * 4 + s.pic + s.reward
	return math.ceil(most * WORD_SLACK) + fixed
end

function QuestCards.height(count: number, s: Sizes): number
	return count * s.card + math.max(count - 1, 0) * s.gap + 2 * EDGE
end

function QuestCards.headHeight(s: Sizes): number
	return s.head + 8
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function stack(parent: Instance, gap: number, across: boolean?): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if across
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

-- White words with an ink outline, one line, kept inside the box the caller gives them.
local function words(name: string, parent: Instance, size: number, text: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.WHITE
	label.TextXAlignment = Enum.TextXAlignment.Left
	Kit.stroke(label, if size >= 24 then 3 else 2.5)
	Kit.shrinkToFit(label, size)
	label.Text = text
	label.Parent = parent
	return label
end

-- The times ---------------------------------------------------------------------------------------------------------

type Kind = "day" | "week"
type Clock = { label: TextLabel, kind: Kind, before: string?, fit: ((text: string) -> ())? }

local clocks: { Clock } = {}
local dayEnds: number? = nil
local running = false

local function timeText(kind: Kind): string
	local now = Workspace:GetServerTimeNow()
	local ends = if kind == "week" then QuestCardViewRules.weekEnds(math.floor(now)) else dayEnds
	if ends == nil then
		return QuestCardViewRules.TOMORROW
	end
	return QuestCardViewRules.left(ends, now) or QuestCardViewRules.SOON
end

local function show(clock: Clock)
	local text = timeText(clock.kind)
	if clock.fit then
		clock.fit(text)
	end
	local before = clock.before
	local full = text
	if before and text:find("%d") then
		full = `{before} {text}`
	elseif before and text == QuestCardViewRules.TOMORROW then
		full = QuestViewRules.TODAY_NOTE
	end
	if clock.label.Text ~= full then
		clock.label.Text = full
	end
end

-- `keep` true when the drawn columns stay: their times go on, to the new reset.
function QuestCards.fresh(ends: number?, keep: boolean)
	dayEnds = ends
	if not keep then
		table.clear(clocks)
		return
	end
	for _, clock in clocks do
		show(clock)
	end
end

function QuestCards.time(
	label: TextLabel,
	kind: Kind,
	before: string?,
	fit: ((text: string) -> ())?
)
	local clock: Clock = { label = label, kind = kind, before = before, fit = fit }
	table.insert(clocks, clock)
	show(clock)
end

-- One loop however often the window opens: it stops by itself once the window is shut or shows no time.
function QuestCards.run(layer: GuiObject)
	if running or not layer.Visible or #clocks == 0 then
		return
	end
	running = true
	task.spawn(function()
		while layer.Visible and #clocks > 0 do
			for _, clock in clocks do
				show(clock)
			end
			task.wait(1)
		end
		running = false
	end)
end

-- The columns -------------------------------------------------------------------------------------------------------

local LOOK = "Look" -- the attribute that says what the columns were drawn for

-- A column's name, and at its right a clock and the time left.
local function head(parent: Instance, title: string, kind: Kind, s: Sizes)
	local h = frame("Head", parent)
	h.LayoutOrder = 1
	h.Size = UDim2.new(1, 0, 0, QuestCards.headHeight(s))
	local name = words("Title", h, s.head, title)
	name.Position = UDim2.fromOffset(EDGE + 3, 0)
	name.Size = UDim2.new(0.5, -EDGE - 3, 1, 0)
	local pic = frame("Pic", h)
	pic.AnchorPoint = Vector2.new(1, 0.5)
	pic.Size = UDim2.fromOffset(s.time + 4, s.time + 4)
	Icons.draw("Clock", pic)
	local time = words("Time", h, s.time, "")
	time.AnchorPoint = Vector2.new(1, 0.5)
	time.Position = UDim2.new(1, -BAR_SIDE, 0.5, 0)
	-- the box is as wide as the time's shape (every digit counts as a 0), so nothing shifts as it ticks;
	-- the words start right beside the clock
	local shape = ""
	QuestCards.time(time, kind, nil, function(text)
		local now = text:gsub("%d", "0")
		if now ~= shape then
			shape = now
			local wide = math.ceil(measure(now, s.time) * WORD_SLACK) + 8
			time.Size = UDim2.fromOffset(wide, s.time + 8)
			pic.Position = UDim2.new(1, -(BAR_SIDE + wide + 4), 0.5, 0)
		end
	end)
end

function QuestCards.list(name: string, parent: Instance, high: number, s: Sizes): ScrollingFrame
	local cards = Instance.new("ScrollingFrame")
	cards.Name = name
	cards.LayoutOrder = 2
	cards.BackgroundTransparency = 1
	cards.BorderSizePixel = 0
	cards.ScrollBarThickness = 6
	cards.ScrollBarImageColor3 = Kit.INK_SOFT
	cards.ScrollingDirection = Enum.ScrollingDirection.Y
	cards.CanvasSize = UDim2.new()
	cards.AutomaticCanvasSize = Enum.AutomaticSize.Y
	cards.Size = UDim2.new(1, 0, 0, high)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, EDGE), UDim.new(0, BAR_SIDE)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, EDGE), UDim.new(0, EDGE)
	pad.Parent = cards
	stack(cards, s.gap)
	cards.Parent = parent
	return cards
end

function QuestCards.columns(
	parent: Instance,
	look: string,
	colW: number,
	high: number,
	s: Sizes
): (ScrollingFrame, ScrollingFrame)
	local row = frame("Columns", parent)
	row:SetAttribute(LOOK, look)
	row.LayoutOrder = 1
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.fromScale(1, 0)
	stack(row, s.colGap, true)
	local function column(name: string, order: number): Frame
		local c = frame(name, row)
		c.LayoutOrder = order
		c.AutomaticSize = Enum.AutomaticSize.Y
		c.Size = UDim2.fromOffset(colW, 0)
		stack(c, 0)
		return c
	end
	local left = column("Daily", 1)
	head(left, QuestCardViewRules.DAILY, "day", s)
	local daily = QuestCards.list("Cards", left, high, s)
	local line = frame("Line", row)
	line.LayoutOrder = 2
	line.BackgroundTransparency = 0
	line.BackgroundColor3 = Kit.INK
	Kit.corner(line, UDim.new(0.5, 0))
	local right = column("Weekly", 3)
	head(right, QuestCardViewRules.WEEKLY, "week", s)
	local weekly = QuestCards.list("WeekCards", right, high, s)
	-- the window grows or trims one list only (Window.FOLLOWS_ATTR marks the other): this one takes the same height
	local function follow()
		local tall = daily.Size.Y.Offset
		weekly.Size = UDim2.new(1, 0, 0, tall)
		line.Size = UDim2.fromOffset(4, tall + QuestCards.headHeight(s))
	end
	daily:GetPropertyChangedSignal("Size"):Connect(follow)
	follow()
	return daily, weekly
end

function QuestCards.look(parent: Instance): string?
	local row = parent:FindFirstChild("Columns")
	local look = if row then row:GetAttribute(LOOK) else nil
	return if type(look) == "string" then look else nil
end

-- At `high` again, as a new drawing has it: the window grows or trims the lists from there.
function QuestCards.kept(parent: Instance, high: number): (ScrollingFrame, ScrollingFrame)
	local row = parent:FindFirstChild("Columns") :: Instance
	local daily = row:FindFirstChild("Cards", true) :: ScrollingFrame
	local weekly = row:FindFirstChild("WeekCards", true) :: ScrollingFrame
	daily.Size = UDim2.new(1, 0, 0, high)
	return daily, weekly
end

-- The cards ---------------------------------------------------------------------------------------------------------

local KEY = "Card" -- the attribute a card's key is kept in

local function card(list: Instance, face: string, s: Sizes): Frame
	local c = frame("Card", list)
	c.Size = UDim2.new(1, 0, 0, s.card)
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = Kit.WHITE
	Kit.corner(c, UDim.new(0, 10))
	Kit.stroke(c, s.edge)
	local shade = Instance.new("UIGradient")
	shade.Name = "Face"
	shade.Rotation = 90
	shade.Color = ColorSequence.new(FACE[face][1], FACE[face][2])
	shade.Parent = c
	return c
end

-- The words, the thick bar under them and the count under that, between `left` and `right` design px of the card.
local function middle(
	c: Frame,
	left: number,
	right: number,
	text: string,
	share: number,
	count: string,
	s: Sizes
)
	local mid = frame("Middle", c)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + right), 1, 0)
	local layout = stack(mid, if s.card < 90 then 1 else 4)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local say = words("Say", mid, s.say, text)
	say.LayoutOrder = 1
	say.Size = UDim2.new(1, 0, 0, s.say + 4)
	local bar = frame("Bar", mid)
	bar.LayoutOrder = 2
	bar.Size = UDim2.new(1, 0, 0, s.bar)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = TRACK
	Kit.corner(bar, UDim.new(0.5, 0))
	local fill = frame("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = if share >= 1 then FILL_DONE else FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	RoundFill.set(fill, share)
	local n = words("Count", mid, s.count, count)
	n.LayoutOrder = 3
	n.TextXAlignment = Enum.TextXAlignment.Center
	n.Size = UDim2.new(1, 0, 0, s.count + 4)
end

-- The card's right end: the reward's picture with the amount over its foot, or a big tick once it is done.
local function reward(c: Frame, picture: string, amount: string?, done: boolean, s: Sizes)
	local box = frame("Reward", c)
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -s.pad, 0.5, 0)
	box.Size = UDim2.fromOffset(s.reward, s.card - 2 * s.pad)
	local pic = frame("Pic", box)
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.fromScale(0.5, 0)
	pic.Size = UDim2.fromOffset(s.coin, s.coin)
	if done or amount == nil then
		pic.AnchorPoint = Vector2.new(0.5, 0.5)
		pic.Position = UDim2.fromScale(0.5, 0.5)
		Icons.draw(if done then "Check" else picture, pic)
		return
	end
	Icons.draw(picture, pic)
	local n = words("Amount", box, s.amount, amount)
	n.AnchorPoint = Vector2.new(0.5, 1)
	n.Position = UDim2.new(0.5, 0, 1, 3)
	n.Size = UDim2.new(1, 0, 0, s.amount + 4)
	n.TextXAlignment = Enum.TextXAlignment.Center
	n.ZIndex = 3
end

local function pictureReady(name: string): boolean
	local image: string? = Icons.IMAGES[name]
	return image ~= nil and image ~= "" and not Icons.hasFailed(image)
end

-- One card to show: its key says all it shows, so a card with the same key is left as it is.
export type Item = { key: string, name: string, draw: (list: Instance) -> Frame }

-- Shows `items` in `list`, in their order. A card already there stays; only a new or changed one is made (nine cards
-- with outlined words are hundreds of pieces, made on every opening before this).
function QuestCards.fill(list: Instance, items: { Item })
	local there: { [string]: Frame } = {}
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			local key = child:GetAttribute(KEY)
			local wanted = false
			for _, item in items do
				wanted = wanted or item.key == key
			end
			if wanted and child:IsA("Frame") then
				there[key :: string] = child :: Frame
			else
				child:Destroy()
			end
		end
	end
	for index, item in items do
		local c = there[item.key] or item.draw(list)
		c:SetAttribute(KEY, item.key)
		c.Name = item.name
		c.LayoutOrder = index
	end
end

function QuestCards.quest(index: number, entry: QuestViewRules.Entry, s: Sizes): Item
	local picture =
		QuestViewRules.picture(entry.id, LiveFlags.isOn(QuestViewRules.PICTURES_FLAG), pictureReady)
	local say = QuestCardViewRules.say(entry.id, entry.text)
	return {
		key = `{say}|{picture}|{entry.progress}|{entry.goal}|{entry.coins}|{entry.done}`,
		name = `Quest{index}`,
		draw = function(list)
			local c =
				card(list, if entry.done then "done" else QuestCardViewRules.size(entry.coins), s)
			local pic = frame("Pic", c)
			pic.AnchorPoint = Vector2.new(0, 0.5)
			pic.Position = UDim2.new(0, s.pad, 0.5, 0)
			pic.Size = UDim2.fromOffset(s.pic, s.pic)
			Icons.draw(picture, pic)
			middle(
				c,
				s.pad * 2 + s.pic,
				s.pad * 2 + s.reward,
				say,
				QuestViewRules.fill(entry),
				if entry.done
					then QuestCardViewRules.DONE
					else QuestCardViewRules.count(entry.progress, entry.goal),
				s
			)
			reward(c, "Coins", QuestCardViewRules.amount(entry.coins), entry.done, s)
			return c
		end,
	}
end

function QuestCards.crate(crate: Crate, s: Sizes): Item
	local chances = if crate.taken then nil else crate.chances
	local extra = if crate.taken then nil else crate.extra
	return {
		key = `Crate|{crate.picture}|{crate.done}|{crate.total}|{crate.taken}|{chances ~= nil}|{if extra
			then extra.picture
			else ""}`,
		name = if crate.daily then "DailyCrate" else "Crate",
		draw = function(list)
			local c = card(list, if crate.taken then "done" else "gold", s)
			-- (cosmeticCrates) two prizes side by side want half a prize more room
			local wide = if extra then math.floor(s.reward * 1.5) else s.reward
			local right = s.pad * 2 + wide
			if chances then
				local open: () -> () = chances
				-- what is inside stays one tap away before the crate is won (CLAUDE.md rule 9)
				local side = math.ceil(MIN_TAP / Kit.screenScale())
				local tap = Instance.new("TextButton")
				tap.Name = "Chances"
				tap.AnchorPoint = Vector2.new(1, 0.5)
				tap.Position = UDim2.new(1, -right, 0.5, 0)
				tap.Size = UDim2.fromOffset(side, side)
				tap.BackgroundColor3 = Kit.WHITE
				tap.AutoButtonColor = true
				tap.Text = ""
				tap:SetAttribute("Hint", "See the chances in the crate")
				Kit.corner(tap, UDim.new(0, 12))
				Kit.stroke(tap, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				tap.Parent = c
				local odds = frame("Pic", tap)
				odds.AnchorPoint = Vector2.new(0.5, 0.5)
				odds.Position = UDim2.fromScale(0.5, 0.5)
				odds.Size = UDim2.fromScale(0.7, 0.7)
				Icons.draw(Icons.oddsIcon(), odds)
				tap.Activated:Connect(function()
					open()
				end)
				right += side + s.pad
			end
			middle(
				c,
				s.pad + 3,
				right,
				if crate.daily then QuestCardViewRules.DAILY_CRATE else QuestCardViewRules.CRATE,
				if crate.taken then 1 elseif crate.total > 0 then crate.done / crate.total else 0,
				if crate.taken
					then QuestCardViewRules.DONE
					elseif crate.daily then QuestCardViewRules.dailyCrateCount(
						crate.done,
						crate.total
					)
					else QuestCardViewRules.crateCount(crate.done, crate.total),
				s
			)
			if extra then
				-- both prizes in the reward's place: the crate, then what comes with it and how many
				local side = math.min(math.floor(wide / 2), s.card - 2 * s.pad)
				local box = frame("Reward", c)
				box.AnchorPoint = Vector2.new(1, 0.5)
				box.Position = UDim2.new(1, -s.pad, 0.5, 0)
				box.Size = UDim2.fromOffset(wide, s.card - 2 * s.pad)
				for index, name in { crate.picture, extra.picture } do
					local pic = frame(if index == 1 then "Pic" else "Extra", box)
					local at = index - 1
					pic.AnchorPoint = Vector2.new(at, 0.5)
					pic.Position = UDim2.fromScale(at, 0.5)
					pic.Size = UDim2.fromOffset(side, side)
					pic.ZIndex = index
					Icons.draw(name, pic)
				end
				local n = words("Amount", box, s.amount, extra.amount)
				n.AnchorPoint = Vector2.new(1, 1)
				n.Position = UDim2.new(1, 2, 1, 5)
				n.Size = UDim2.new(1, 0, 0, s.amount + 4)
				n.TextXAlignment = Enum.TextXAlignment.Right
				n.ZIndex = 4
				return c
			end
			reward(c, crate.picture, nil, crate.taken, s)
			return c
		end,
	}
end

return table.freeze(QuestCards)
