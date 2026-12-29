--!strict
-- TitleCards (issue 5220, switch titlesTab): the Quests window's Titles tab. On top the title worn now, what it gives
-- and how many are won; under it one coloured card per achievement with its three titles, bronze, silver and gold. The
-- whole tile is the button: an owned one is worn with a tap, a locked one shows the stars won of those it asks for.
-- UI/QuestTabs places it; the server decides every wear.
--
--   TitleCards.draw(groups, parent, onWear)   onWear(titleId), or onWear("") for Take off
--   TitleCards.height(groups)                 the whole list's height, design px
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestTabsViewRules = require(Shared:WaitForChild("QuestTabsViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local QuestCards = require(script.Parent:WaitForChild("QuestCards"))

local TitleCards = {}

-- Colours, top and bottom. A group's card is its achievement's colour on the Achievements tab.
local GROUP: { [QuestTabsViewRules.Face]: { Color3 } } = {
	blue = { Color3.fromHex("7CD0FF"), Color3.fromHex("3C93E6") },
	red = { Color3.fromHex("FF8F7D"), Color3.fromHex("E5455C") },
	pink = { Color3.fromHex("FF9CC4"), Color3.fromHex("E4568F") },
	gold = { Color3.fromHex("FFDF57"), Color3.fromHex("FF9B3D") },
	teal = { Color3.fromHex("6FE0E0"), Color3.fromHex("219FB3") },
}
local RANK = {
	{ Color3.fromHex("F2B27C"), Color3.fromHex("C4743A") },
	{ Color3.fromHex("EAF1F8"), Color3.fromHex("9DB3CA") },
	{ Color3.fromHex("FFE784"), Color3.fromHex("F0A41C") },
}
local WORN = { Color3.fromHex("8FE8B0"), Color3.fromHex("35B56C") }
local LOCKED = { Color3.fromHex("A6A6A6"), Color3.fromHex("747474") }
local WEARING = { Color3.fromHex("F27FB2"), Color3.fromHex("C93D74") }
local WEAR_FILL = Color3.fromHex("4FCF93")
local OFF_FILL = Color3.fromHex("8C8C8C")
local MIN_TAP = 44 -- real px
local GAP = 8 -- design px between tiles
local BUTTON_W = 124

local function sizes(): QuestCards.Sizes
	local _, short = Kit.screenScale()
	return QuestCards.sizes(short)
end

local function headH(s: QuestCards.Sizes): number
	return s.say + 10
end

local function tileH(s: QuestCards.Sizes): number
	return Kit.tapSize(math.max(MIN_TAP, 2 * s.say + 26))
end

local function groupH(s: QuestCards.Sizes): number
	return s.pad * 2 + headH(s) + 4 + tileH(s)
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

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

local function paint(to: GuiObject, colours: { Color3 }, edge: number)
	to.BackgroundTransparency = 0
	to.BackgroundColor3 = Kit.WHITE
	Kit.corner(to, UDim.new(0, 10))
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

local function drawTile(
	tile: QuestTabsViewRules.TitleTile,
	perkIcon: string,
	parent: Instance,
	order: number,
	s: QuestCards.Sizes,
	onWear: (id: string) -> ()
)
	local b = Instance.new("TextButton")
	b.Name = `Title{order}`
	b.LayoutOrder = order
	b.Text = ""
	b.Size = UDim2.new(1 / 3, -math.ceil(GAP * 2 / 3), 1, 0)
	local canWear = tile.owned and not tile.worn
	b.AutoButtonColor = canWear
	b.Active = canWear
	b.Selectable = canWear
	paint(
		b,
		if tile.worn then WORN elseif tile.owned then RANK[math.min(tile.rank, #RANK)] else LOCKED,
		s.edge
	)
	b:SetAttribute(
		"Says",
		`{tile.name}, {tile.bonus}, {if tile.worn
			then "worn"
			elseif tile.owned then "tap to wear"
			else `{tile.stars} stars`}`
	)
	b.Parent = parent

	local inset = 8
	local name = words("Name", b, s.say, tile.name)
	name.Position = UDim2.fromOffset(inset, 3)
	name.Size = UDim2.new(1, -2 * inset, 0, s.say + 6)
	name.TextXAlignment = Enum.TextXAlignment.Center

	-- under the name: what it gives, then Wear, a tick or a lock with the stars
	local foot = frame("Foot", b)
	foot.Position = UDim2.fromOffset(inset, s.say + 10)
	foot.Size = UDim2.new(1, -2 * inset, 1, -(s.say + 15))
	local pic = s.say + 5
	picture("Perk", foot, perkIcon, pic, 0)
	local bonus = words("Bonus", foot, s.say, tile.bonus)
	bonus.Position = UDim2.fromOffset(pic + 5, 0)
	bonus.Size = UDim2.new(0.5, -(pic + 7), 1, 0)

	local state = frame("State", foot)
	state.AnchorPoint = Vector2.new(1, 0.5)
	state.Position = UDim2.fromScale(1, 0.5)
	state.Size = UDim2.new(0.5, 0, 0, s.say + 10)
	if tile.worn then
		local tick = picture("Tick", state, "Check", s.say + 10, 0)
		tick.AnchorPoint = Vector2.new(1, 0.5)
		tick.Position = UDim2.fromScale(1, 0.5)
	elseif tile.owned then
		state.BackgroundTransparency = 0
		state.BackgroundColor3 = WEAR_FILL
		Kit.corner(state, UDim.new(0, 8))
		Kit.stroke(state, 2)
		local wear = words("Wear", state, s.say, QuestTabsViewRules.WEAR)
		wear.Size = UDim2.fromScale(1, 1)
		wear.TextXAlignment = Enum.TextXAlignment.Center
	else
		local lock = s.say + 4
		picture("Lock", state, "Lock", lock, 0)
		local star = picture("Star", state, "StarBig", lock, 0)
		star.AnchorPoint = Vector2.new(1, 0.5)
		star.Position = UDim2.fromScale(1, 0.5)
		local count = words("Stars", state, s.say, tile.stars)
		count.Position = UDim2.fromOffset(lock + 2, 0)
		count.Size = UDim2.new(1, -2 * (lock + 2), 1, 0)
		count.TextXAlignment = Enum.TextXAlignment.Right
	end
	if canWear then
		b.Activated:Connect(function()
			onWear(tile.id)
		end)
	end
end

local function drawGroup(
	group: QuestTabsViewRules.TitleGroup,
	parent: Instance,
	order: number,
	s: QuestCards.Sizes,
	onWear: (id: string) -> ()
)
	local c = frame(`Group{order}`, parent)
	c.LayoutOrder = order
	c.Size = UDim2.new(1, 0, 0, groupH(s))
	paint(c, GROUP[QuestTabsViewRules.face(group.id)] or GROUP.blue, s.edge)

	local head = frame("Head", c)
	head.Position = UDim2.fromOffset(s.pad, s.pad - 2)
	head.Size = UDim2.new(1, -2 * s.pad, 0, headH(s))
	local pic = headH(s)
	picture("Pic", head, group.icon, pic, 0)
	local name = words("Name", head, s.say, group.name)
	name.Position = UDim2.fromOffset(pic + 6, 0)
	name.Size = UDim2.new(0.5, -(pic + 6), 1, 0)
	local perk = words("Perk", head, s.say, group.perk)
	perk.AnchorPoint = Vector2.new(1, 0)
	perk.Position = UDim2.fromScale(1, 0)
	perk.Size = UDim2.new(0.5, -6, 1, 0)
	perk.TextXAlignment = Enum.TextXAlignment.Right

	local tiles = frame("Tiles", c)
	tiles.Position = UDim2.fromOffset(s.pad, s.pad + headH(s) + 2)
	tiles.Size = UDim2.new(1, -2 * s.pad, 0, tileH(s))
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, GAP)
	row.Parent = tiles
	for index, tile in group.tiles do
		drawTile(tile, group.perkIcon, tiles, index, s, onWear)
	end
end

local function drawWearing(
	view: QuestTabsViewRules.Wearing,
	parent: Instance,
	s: QuestCards.Sizes,
	onWear: (id: string) -> ()
)
	local c = frame("Wearing", parent)
	c.LayoutOrder = 0
	c.Size = UDim2.new(1, 0, 0, s.card)
	paint(c, WEARING, s.edge)
	local size = s.card - 2 * s.pad
	picture("Pic", c, "Crown", size, s.pad)
	local count = words("Owned", c, s.amount, `{view.owned}/{view.total}`)
	local right = s.pad
	if view.name then
		local high = Kit.tapSize(MIN_TAP)
		local off = Instance.new("TextButton")
		off.Name = "TakeOff"
		off.Text = ""
		off.AnchorPoint = Vector2.new(1, 0.5)
		off.Position = UDim2.new(1, -s.pad, 0.5, 0)
		off.Size = UDim2.fromOffset(BUTTON_W, high)
		off.BackgroundColor3 = OFF_FILL
		Kit.corner(off, UDim.new(0, 14))
		Kit.stroke(off, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local label = words("Label", off, s.say, QuestTabsViewRules.TAKE_OFF)
		label.Position = UDim2.fromOffset(6, 0)
		label.Size = UDim2.new(1, -12, 1, 0)
		label.TextXAlignment = Enum.TextXAlignment.Center
		off.Parent = c
		off.Activated:Connect(function()
			onWear("")
		end)
		right += BUTTON_W + s.pad
	end
	local countW = s.amount * 3 + 6
	count.AnchorPoint = Vector2.new(1, 0.5)
	count.Position = UDim2.new(1, -right, 0.5, 0)
	count.Size = UDim2.fromOffset(countW, s.amount + 8)
	count.TextXAlignment = Enum.TextXAlignment.Right

	local mid = frame("Middle", c)
	mid.Position = UDim2.fromOffset(s.pad * 2 + size, 0)
	mid.Size = UDim2.new(1, -(s.pad * 3 + size + right + countW), 1, 0)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 2)
	layout.Parent = mid
	local name = words("Name", mid, s.amount, view.name or "No title on")
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.amount + 6)
	local line = words("Line", mid, s.count, view.line)
	line.LayoutOrder = 2
	line.Size = UDim2.new(1, 0, 0, s.count + 6)
end

function TitleCards.height(groups: { QuestTabsViewRules.TitleGroup }): number
	local s = sizes()
	return s.card + #groups * (groupH(s) + s.gap)
end

function TitleCards.draw(
	groups: { QuestTabsViewRules.TitleGroup },
	parent: Instance,
	onWear: (id: string) -> ()
)
	local s = sizes()
	drawWearing(QuestTabsViewRules.wearing(groups), parent, s, onWear)
	for index, group in groups do
		drawGroup(group, parent, index, s, onWear)
	end
end

return table.freeze(TitleCards)
