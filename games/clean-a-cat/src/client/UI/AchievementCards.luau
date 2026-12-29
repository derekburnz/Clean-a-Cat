--!strict
-- AchievementCards (issue 5174, switch achieveLook): the Achievements tab's cards in the quest cards' style (UI/QuestCards):
-- a strong coloured card, white outlined words, a thick dark bar and the prize as a big picture with its amount.
-- UI/QuestTabs places them and puts its Claim and Wear buttons in the room each leaves at its right end.
--
--   AchievementCards.height(short)                          a track card's height, design px
--   AchievementCards.track(track, parent, order, buttonW)   one track; `buttonW` px stay free at the right
--   AchievementCards.title(title, parent, order, high, rightW)  one title, `high` px tall
--   AchievementCards.head(parent, order, high)              the crown and "Titles" over the titles
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local QuestCardViewRules = require(Shared:WaitForChild("QuestCardViewRules"))
local QuestTabsViewRules = require(Shared:WaitForChild("QuestTabsViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local QuestCards = require(script.Parent:WaitForChild("QuestCards"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local AchievementCards = {}

-- A card's colours, top and bottom: gold, blue, red and done are the quest cards' own.
local FACE: { [QuestTabsViewRules.Face]: { Color3 } } = {
	gold = { Color3.fromHex("FFDF57"), Color3.fromHex("FF9B3D") },
	blue = { Color3.fromHex("7CD0FF"), Color3.fromHex("3C93E6") },
	red = { Color3.fromHex("FF8F7D"), Color3.fromHex("E5455C") },
	pink = { Color3.fromHex("FF9CC4"), Color3.fromHex("E4568F") },
	teal = { Color3.fromHex("6FE0E0"), Color3.fromHex("219FB3") },
	done = { Color3.fromHex("C6F3D3"), Color3.fromHex("7FD79E") },
	locked = { Color3.fromHex("A6A6A6"), Color3.fromHex("747474") },
}
local TRACK = Color3.fromHex("33141D")
local FILL = Color3.fromHex("5FDD8C")
local FILL_DONE = Color3.fromHex("2AA562")

local function sizes(): QuestCards.Sizes
	local _, short = Kit.screenScale()
	return QuestCards.sizes(short)
end

function AchievementCards.height(short: boolean): number
	return QuestCards.sizes(short).card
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

local function card(
	name: string,
	parent: Instance,
	order: number,
	high: number,
	face: QuestTabsViewRules.Face,
	edge: number
): Frame
	local c = frame(name, parent)
	c.LayoutOrder = order
	c.Size = UDim2.new(1, 0, 0, high)
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = Kit.WHITE
	Kit.corner(c, UDim.new(0, 10))
	Kit.stroke(c, edge)
	local shade = Instance.new("UIGradient")
	shade.Name = "Face"
	shade.Rotation = 90
	shade.Color = ColorSequence.new(FACE[face][1], FACE[face][2])
	shade.Parent = c
	return c
end

-- The card's picture at its left.
local function picture(c: Frame, icon: string, size: number, pad: number, faded: boolean?): Frame
	local pic = frame("Pic", c)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, pad, 0.5, 0)
	pic.Size = UDim2.fromOffset(size, size)
	Icons.draw(icon, pic, faded)
	return pic
end

local function middle(c: Frame, left: number, right: number, gap: number): Frame
	local mid = frame("Middle", c)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + right), 1, 0)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, gap)
	layout.Parent = mid
	return mid
end

-- The stars on a dark strip, so won and unwon ones read on every card colour. Returns the strip's width.
local function stars(parent: Frame, track: QuestTabsViewRules.Track, size: number): number
	local wide = track.tiers * (size + 2) + 14
	local strip = frame("Stars", parent)
	strip.AnchorPoint = Vector2.new(1, 0.5)
	strip.Position = UDim2.fromScale(1, 0.5)
	strip.Size = UDim2.fromOffset(wide, size + 4)
	strip.BackgroundTransparency = 0
	strip.BackgroundColor3 = TRACK
	Kit.corner(strip, UDim.new(0.5, 0))
	for index = 1, track.tiers do
		local star = frame(`Star{index}`, strip)
		star.AnchorPoint = Vector2.new(0, 0.5)
		star.Position = UDim2.new(0, 8 + (index - 1) * (size + 2), 0.5, 0)
		star.Size = UDim2.fromOffset(size, size)
		local won = index <= track.stars
		Icons.draw(if won then "StarBig" else "StarEmpty", star, not won)
	end
	return wide
end

-- What the next star gives: coins with the amount over their foot and the crate beside them, or a tick once every
-- star is won.
local function prize(c: Frame, track: QuestTabsViewRules.Track, right: number, wide: number)
	local s = sizes()
	local box = frame("Reward", c)
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -right, 0.5, 0)
	box.Size = UDim2.fromOffset(wide, s.card - 2 * s.pad)
	local function pic(name: string, icon: string, at: number, size: number)
		local p = frame(name, box)
		-- coins hang from the top, so the amount at the foot covers little of them
		local up = if icon == "Coins" then 0 else 0.5
		p.AnchorPoint = Vector2.new(0.5, up)
		p.Position = UDim2.fromScale(at, up)
		p.Size = UDim2.fromOffset(size, size)
		Icons.draw(icon, p)
	end
	if QuestTabsViewRules.full(track) then
		pic("Pic", "Check", 0.5, s.coin)
		return
	end
	local kind = track.crate
	local crate = if kind == nil
		then nil
		elseif kind == CosmeticCrateRules.KIND then CosmeticCrateRules.ICON
		else CrateRules.icon(kind)
	if track.coins > 0 then
		local size = if crate then math.floor(s.coin * 0.8) else s.coin
		pic("Pic", "Coins", if crate then 0.28 else 0.5, size)
	end
	if crate then
		pic("Crate", crate, if track.coins > 0 then 0.74 else 0.5, math.floor(s.coin * 0.9))
	end
	if track.coins > 0 then
		local n = words("Amount", box, s.amount, QuestCardViewRules.amount(track.coins))
		n.AnchorPoint = Vector2.new(0, 1)
		n.Position = UDim2.new(0, 0, 1, 3)
		n.Size = UDim2.new(if crate then 0.56 else 1, 0, 0, s.amount + 4)
		n.TextXAlignment = Enum.TextXAlignment.Center
		n.ZIndex = 3
	end
end

function AchievementCards.track(
	track: QuestTabsViewRules.Track,
	parent: Instance,
	order: number,
	buttonW: number
): Frame
	local s = sizes()
	local full = QuestTabsViewRules.full(track)
	local c = card(
		`Track{order}`,
		parent,
		order,
		s.card,
		if full then "done" else QuestTabsViewRules.face(track.id),
		s.edge
	)
	c:SetAttribute(
		"Says",
		`{track.name}: {track.stars} of {track.tiers} stars. {QuestTabsViewRules.nextLine(track)}`
	)
	picture(c, track.icon, s.pic, s.pad)
	local right = s.pad + (if buttonW > 0 then buttonW + s.pad else 0)
	local wide = if track.crate and not full then math.floor(s.reward * 1.5) else s.reward
	prize(c, track, right, wide)

	local mid = middle(c, s.pad * 2 + s.pic, right + wide + s.pad, if s.card < 90 then 1 else 4)
	local top = frame("Top", mid)
	top.LayoutOrder = 1
	top.Size = UDim2.new(1, 0, 0, s.say + 4)
	local strip = stars(top, track, s.say - 2)
	local name = words("Name", top, s.say, track.name)
	name.Size = UDim2.new(1, -(strip + 8), 1, 0)

	local bar = frame("Bar", mid)
	bar.LayoutOrder = 2
	bar.Size = UDim2.new(1, 0, 0, s.bar)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = TRACK
	Kit.corner(bar, UDim.new(0.5, 0))
	local share = QuestTabsViewRules.fill(track)
	local fill = frame("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = if full then FILL_DONE else FILL
	fill.Visible = share > 0
	Kit.corner(fill, UDim.new(0.5, 0))
	RoundFill.set(fill, share)

	local count = words("Count", mid, s.count, QuestTabsViewRules.countShort(track))
	count.LayoutOrder = 3
	count.TextXAlignment = Enum.TextXAlignment.Center
	count.Size = UDim2.new(1, 0, 0, s.count + 4)
	return c
end

function AchievementCards.title(
	title: QuestTabsViewRules.Title,
	parent: Instance,
	order: number,
	high: number,
	rightW: number
): Frame
	local s = sizes()
	local c = card(
		`Title{order}`,
		parent,
		order,
		high,
		if title.worn then "done" elseif title.owned then "blue" else "locked",
		s.edge
	)
	local size = high - 14
	local pic = picture(c, title.icon, size, s.pad, not title.owned)
	local mark = frame("Crown", pic)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.new(1, -10, 0, 6)
	mark.Size = UDim2.fromOffset(math.floor(size * 0.5), math.floor(size * 0.5))
	mark.ZIndex = 4
	Icons.draw(if title.owned then "Crown" else "Lock", mark)
	if title.worn then
		local tick = frame("Tick", c)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.new(1, -(s.pad + math.floor(rightW / 2)), 0.5, 0)
		tick.Size = UDim2.fromOffset(size, size)
		Icons.draw("Check", tick)
	end
	local mid = middle(c, s.pad * 2 + size, s.pad * 2 + rightW, 0)
	local name = words("Name", mid, s.say, title.name)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.say + 4)
	local say = QuestTabsViewRules.titleLine(title)
	if say ~= "" then
		local line = words("Line", mid, s.count - 2, say)
		line.LayoutOrder = 2
		line.Size = UDim2.new(1, 0, 0, s.count + 2)
	end
	return c
end

function AchievementCards.head(parent: Instance, order: number, high: number)
	local h = frame("TitlesHead", parent)
	h.LayoutOrder = order
	h.Size = UDim2.new(1, 0, 0, high)
	picture(h, "Crown", high - 4, 0)
	local t = words("Title", h, high - 10, QuestTabsViewRules.TITLES)
	t.Position = UDim2.fromOffset(high + 4, 0)
	t.Size = UDim2.new(1, -(high + 4), 1, 0)
end

return table.freeze(AchievementCards)
