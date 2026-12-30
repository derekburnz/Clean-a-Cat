--!strict
-- TitleCards (issues 5220 and 5308, switch titlesTab): the Quests window's Titles tab. A slim card with the title worn,
-- then two sections of equal tiles, two a row: "Your titles" and "Next to win" (the next title of each achievement with
-- its stars). One colour a state: owned blue, worn green, not won yet pale. A whole owned tile is its Wear button.
-- UI/QuestTabs places it; the server decides every wear.
--
--   TitleCards.draw(list, parent, onWear)   onWear(titleId), or onWear("") for Take off
--   TitleCards.height(list)                 the whole list's height, design px
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestTabsViewRules = require(Shared:WaitForChild("QuestTabsViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local QuestCards = require(script.Parent:WaitForChild("QuestCards"))

local TitleCards = {}

-- Colours, top and bottom: the quest cards' own blue, blush and done green, and the tab's raspberry.
local OWNED = { Color3.fromHex("7CD0FF"), Color3.fromHex("3C93E6") }
local WORN = { Color3.fromHex("8FE8B0"), Color3.fromHex("35B56C") }
local LOCKED = { Color3.fromHex("FFF6F9"), Color3.fromHex("F6C9D8") }
local TOP = { Color3.fromHex("F27FB2"), Color3.fromHex("C93D74") }
local WEAR_FILL = Color3.fromHex("4FCF93")
local OFF_FILL = Color3.fromHex("8C8C8C")
local MIN_TAP = 44 -- real px
local GAP = 8 -- design px between two tiles
local BUTTON_W = 116
local STATE_W = 92 -- a tile's right end: Wear, a tick or the stars

local function sizes(): QuestCards.Sizes
	local _, short = Kit.screenScale()
	return QuestCards.sizes(short)
end

local function topH(): number
	return Kit.tapSize(MIN_TAP) + 14
end

local function headH(s: QuestCards.Sizes): number
	return s.say + 8
end

local function tileH(s: QuestCards.Sizes): number
	return Kit.tapSize(math.max(MIN_TAP, s.say + s.count + 22))
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- White outlined words on a strong colour, or plain ink words on a pale one.
local function words(
	name: string,
	parent: Instance,
	size: number,
	text: string,
	ink: boolean?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = if ink then Kit.INK else Kit.WHITE
	label.TextXAlignment = Enum.TextXAlignment.Left
	if not ink then
		Kit.stroke(label, if size >= 24 then 3 else 2.5)
	end
	Kit.shrinkToFit(label, size)
	label.Text = text
	label.Parent = parent
	return label
end

local function paint(to: GuiObject, colours: { Color3 }, edge: number)
	to.BackgroundTransparency = 0
	to.BackgroundColor3 = Kit.WHITE
	Kit.corner(to, UDim.new(0, 12))
	Kit.stroke(to, edge).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local shade = Instance.new("UIGradient")
	shade.Name = "Face"
	shade.Rotation = 90
	shade.Color = ColorSequence.new(colours[1], colours[2])
	shade.Parent = to
end

local function picture(name: string, parent: Instance, icon: string, size: number, x: number): Frame
	local pic = frame(name, parent)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, x, 0.5, 0)
	pic.Size = UDim2.fromOffset(size, size)
	Icons.draw(icon, pic)
	return pic
end

-- A name over one line, in the middle of a card.
local function twoLines(
	parent: Instance,
	left: number,
	right: number,
	s: QuestCards.Sizes,
	name: string,
	line: string,
	ink: boolean
)
	local mid = frame("Middle", parent)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + right), 1, 0)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = mid
	local first = words("Name", mid, s.say, name, ink)
	first.LayoutOrder = 1
	first.Size = UDim2.new(1, 0, 0, s.say + 6)
	local second = words("Line", mid, s.count - 2, line, ink)
	second.LayoutOrder = 2
	second.Size = UDim2.new(1, 0, 0, s.count + 4)
end

local function drawTile(
	tile: QuestTabsViewRules.TitleTile,
	parent: Instance,
	order: number,
	s: QuestCards.Sizes,
	onWear: (id: string) -> ()
)
	local b = Instance.new("TextButton")
	b.Name = `Title{order}`
	b.LayoutOrder = order
	b.Text = ""
	b.Size = UDim2.new(0.5, -GAP / 2, 1, 0)
	local canWear = tile.owned and not tile.worn
	b.AutoButtonColor = canWear
	b.Active = canWear
	b.Selectable = canWear
	paint(b, if tile.worn then WORN elseif tile.owned then OWNED else LOCKED, s.edge)
	b:SetAttribute(
		"Says",
		`{tile.name}, {tile.line}, {if tile.worn
			then "worn"
			elseif tile.owned then "tap to wear"
			else `{tile.stars} stars in {tile.track}`}`
	)
	b.Parent = parent

	local pic = tileH(s) - 18
	picture("Pic", b, tile.icon, pic, 9)
	twoLines(b, pic + 18, STATE_W + 16, s, tile.name, tile.line, not tile.owned)

	local state = frame("State", b)
	state.AnchorPoint = Vector2.new(1, 0.5)
	state.Position = UDim2.new(1, -9, 0.5, 0)
	state.Size = UDim2.fromOffset(STATE_W, s.say + 14)
	if tile.worn then
		local tick = picture("Tick", state, "Check", s.say + 14, 0)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.fromScale(0.5, 0.5)
	elseif tile.owned then
		state.BackgroundTransparency = 0
		state.BackgroundColor3 = WEAR_FILL
		Kit.corner(state, UDim.new(0, 10))
		Kit.stroke(state, 2)
		local wear = words("Wear", state, s.say, QuestTabsViewRules.WEAR)
		wear.Size = UDim2.fromScale(1, 1)
		wear.TextXAlignment = Enum.TextXAlignment.Center
	else
		local lock = s.say + 6
		local star = picture("Star", state, "StarBig", lock, 0)
		star.AnchorPoint = Vector2.new(1, 0.5)
		star.Position = UDim2.fromScale(1, 0.5)
		local count = words("Stars", state, s.say, tile.stars, true)
		count.Size = UDim2.new(1, -(lock + 4), 1, 0)
		count.TextXAlignment = Enum.TextXAlignment.Right
	end
	if canWear then
		b.Activated:Connect(function()
			onWear(tile.id)
		end)
	end
end

-- A section: its name on the left, a few words on the right, and its tiles two a row. Returns the next free order.
local function section(
	name: string,
	note: string,
	tiles: { QuestTabsViewRules.TitleTile },
	parent: Instance,
	order: number,
	s: QuestCards.Sizes,
	onWear: (id: string) -> ()
): number
	if #tiles == 0 then
		return order
	end
	local head = frame("Head", parent)
	head.LayoutOrder = order
	head.Size = UDim2.new(1, 0, 0, headH(s))
	local left = words("Name", head, s.say, name, true)
	left.Size = UDim2.new(0.5, -4, 1, 0)
	local right = words("Note", head, s.count - 2, note, true)
	right.AnchorPoint = Vector2.new(1, 0)
	right.Position = UDim2.fromScale(1, 0)
	right.Size = UDim2.new(0.5, -4, 1, 0)
	right.TextXAlignment = Enum.TextXAlignment.Right
	right.TextColor3 = Kit.INK_SOFT
	for from = 1, #tiles, 2 do
		order += 1
		local row = frame("Row", parent)
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, tileH(s))
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, GAP)
		layout.Parent = row
		for index = from, math.min(from + 1, #tiles) do
			drawTile(tiles[index], row, index, s, onWear)
		end
	end
	return order + 1
end

local function drawTop(
	list: QuestTabsViewRules.TitleList,
	parent: Instance,
	s: QuestCards.Sizes,
	onWear: (id: string) -> ()
)
	local c = frame("Wearing", parent)
	c.LayoutOrder = 0
	c.Size = UDim2.new(1, 0, 0, topH())
	paint(c, TOP, s.edge)
	local pic = topH() - 18
	picture("Pic", c, "Crown", pic, 9)
	local right = 9
	if list.worn then
		local off = Instance.new("TextButton")
		off.Name = "TakeOff"
		off.Text = ""
		off.AnchorPoint = Vector2.new(1, 0.5)
		off.Position = UDim2.new(1, -9, 0.5, 0)
		off.Size = UDim2.fromOffset(BUTTON_W, Kit.tapSize(MIN_TAP))
		off.BackgroundColor3 = OFF_FILL
		Kit.corner(off, UDim.new(0, 12))
		Kit.stroke(off, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local label = words("Label", off, s.say, QuestTabsViewRules.TAKE_OFF)
		label.Position = UDim2.fromOffset(6, 0)
		label.Size = UDim2.new(1, -12, 1, 0)
		label.TextXAlignment = Enum.TextXAlignment.Center
		off.Parent = c
		off.Activated:Connect(function()
			onWear("")
		end)
		right += BUTTON_W + 9
	end
	local name, line = QuestTabsViewRules.wornWords(list)
	twoLines(c, pic + 18, right, s, name, line, false)
end

function TitleCards.height(list: QuestTabsViewRules.TitleList): number
	local s = sizes()
	local total = topH()
	for _, tiles in { list.owned, list.next } do
		if #tiles > 0 then
			total += headH(s) + s.gap + math.ceil(#tiles / 2) * (tileH(s) + s.gap)
		end
	end
	return total + 6
end

function TitleCards.draw(
	list: QuestTabsViewRules.TitleList,
	parent: Instance,
	onWear: (id: string) -> ()
)
	local s = sizes()
	drawTop(list, parent, s, onWear)
	local order = section(
		QuestTabsViewRules.TITLES_OWNED,
		`{#list.owned} of {list.total}`,
		list.owned,
		parent,
		1,
		s,
		onWear
	)
	section(
		QuestTabsViewRules.TITLES_NEXT,
		QuestTabsViewRules.TITLES_HOW,
		list.next,
		parent,
		order,
		s,
		onWear
	)
end

return table.freeze(TitleCards)
