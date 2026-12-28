--!strict
-- CrateHaul: the summary Open all shows inside the Crates window (switch crateOpenAll, issue 4589; OpenAllRules). It
-- stands in the cards' place, at their size, so the window's frame never moves: "You got 12 pets and 2 decor!" over one
-- tile a prize (its picture, name and rarity, "x3" when it came more than once, "New!" on one not owned before), best
-- first, and one green Nice! that brings the crates back. The tiles are as big as shows them all; many scroll down.
-- A tile's tags stand on a line of their own over the picture, never on it (issue 4652).
-- On a short screen (a phone held sideways) Nice! stands at the right of the title, so the tiles get its row.
--
--   CrateHaul.draw(parent, haul, width, height, scale, onDone)   draws it, `width` by `height` design px; returns its
--                                                               frame and its Nice! button. `scale`: the window's
-- Nothing here opens a crate or fires a remote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OpenAllRules = require(Shared:WaitForChild("OpenAllRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local CrateHaul = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local NEW_FILL = Color3.fromHex("E83A3A")
local WOOD, COIN = Color3.fromHex("E9A35B"), Color3.fromHex("FFC94D")
local MIN_TAP = 44 -- real px
local EDGE = 6 -- design px kept clear round the tiles, for their outlines
local GAP = 6 -- design px between the title, the tiles and the button
local BAR = 8 -- design px: the scroll bar when the tiles do not all fit
local SHORT = 300 -- design px: a lower summary puts Nice! beside the title
local TITLE = 28 -- design px
local TAG = 19 -- design px: the text of a tile's count and New! tags
local TAG_TOP = 4 -- design px between a tile's top and its tags
local TAG_CLEAR = 4 -- design px between a tag and the picture: its outline and a hair

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, text: string, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.Text = text
	label.TextSize = size
	Kit.minText(label)
	label.Parent = parent
	return label
end

-- How tall a tag's words draw: at every player text size the same, so two tags fit one tile.
local function tagHigh(): number
	return if Comfort.textAdded() > 0 then TAG else Kit.drawnSize(TAG)
end

-- A small pill with outlined words on a tile's top corner: `right` or left.
local function tag(name: string, parent: Instance, text: string, fill: Color3, right: boolean)
	local drawn = tagHigh()
	local pill = frame(name, parent)
	pill.AnchorPoint = Vector2.new(if right then 1 else 0, 0)
	pill.Position = UDim2.new(if right then 1 else 0, if right then -4 else 4, 0, TAG_TOP)
	pill.Size = UDim2.fromOffset(math.ceil(#text * drawn * 0.62) + 18, drawn + 6)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = fill
	pill.ZIndex = 4
	Kit.corner(pill, UDim.new(0, 9))
	Kit.stroke(pill, 2)
	local label = Kit.outlined("Text", pill)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.Size = UDim2.fromScale(1, 1)
	label.TextSize = Kit.keepText(TAG)
	Kit.keepSmall(label, TAG)
	label.Text = text
	label.ZIndex = 5
end

local function drawTile(
	tile: OpenAllRules.Tile,
	tier: OpenAllRules.Tier,
	order: number,
	parent: Instance,
	head: number
)
	local card = frame(`Got_{tile.id}`, parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card:SetAttribute("Count", tile.count)
	card:SetAttribute("Fresh", tile.fresh)
	Kit.corner(card, UDim.new(0, 14))
	Kit.stroke(card, 3).Color = if tile.rarity
		then Kit.RARITY[tile.rarity] or Kit.line()
		elseif tile.id == "coins" then COIN
		else WOOD
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	local inside = frame("Inside", card)
	inside.Position = UDim2.fromOffset(0, head)
	inside.Size = UDim2.new(1, 0, 1, -head)
	list.Parent = inside

	-- (cosmeticCrates, issue 4743) a look's name wider than its tile ("Snowflake collar") takes a second line from the
	-- picture's height
	local drawn = Kit.drawnSize(tier.name)
	local long = tile.rarity ~= nil
		and tile.pet == nil
		and TextService:GetTextSize(tile.name, drawn, Kit.FONT, Vector2.new(10000, 1000)).X
			> tier.wide - 16
	local extra = if long then drawn else 0
	local pic = frame("Pic", inside)
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(tier.pic - extra, tier.pic - extra)
	if tile.pet and tile.rarity then
		Portraits.draw(tile.pet, tile.rarity, pic, true)
	elseif tile.icon then
		Icons.draw(tile.icon, pic)
	end
	local name = words("Name", inside, tile.name, tier.name)
	name.LayoutOrder = 2
	local low = tier.name + 4 + (if long then drawn else 0)
	if tile.rarity == nil and tile.word == nil then
		low += tier.word + 8 -- the second line too
	end
	name.Size = UDim2.new(1, -12, 0, low)
	if long then
		name.TextWrapped = true
	else
		Kit.shrinkToFit(name, tier.name)
		name.TextWrapped = low > tier.name + 4
	end
	if tile.rarity then
		Kit.rarityChip(inside, tile.rarity, tier.word + 6, 3, tier.wide - 12)
	elseif tile.word then
		local word = words("Word", inside, tile.word, tier.word)
		word.LayoutOrder = 3
		word.Size = UDim2.new(1, -12, 0, tier.word + 6)
		word.TextColor3 = Kit.INK_SOFT
	end
	if tile.count > 1 then
		tag("Count", card, `x{tile.count}`, Kit.GOLD, true)
	end
	if tile.fresh then
		tag("New", card, "New!", NEW_FILL, false)
	end
end

function CrateHaul.draw(
	parent: Instance,
	haul: OpenAllRules.Haul,
	width: number,
	height: number,
	scale: number,
	onDone: () -> ()
): (Frame, TextButton)
	local panel = frame("Haul", parent)
	panel.Size = UDim2.fromOffset(width, height)

	local buttonH = math.max(46, math.ceil(MIN_TAP / math.max(scale, 0.01)))
	local short = height < SHORT
	local buttonW = if short then 150 else 240
	local titleH = Kit.drawnSize(TITLE) + 6
	if short then
		titleH = math.max(titleH, buttonH + 8)
	end
	local title = words("Title", panel, OpenAllRules.title(haul), TITLE)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Position = UDim2.fromScale(0.5, 0)
	title.Size = UDim2.new(1, if short then -2 * (buttonW + 12) else 0, 0, titleH)
	Kit.shrinkToFit(title, TITLE)

	local done = Window.button("Nice", "Nice!", panel, GREEN_TOP, GREEN_BOTTOM)
	done.AnchorPoint = if short then Vector2.new(1, 0) else Vector2.new(0.5, 1)
	done.Position = if short then UDim2.new(1, -6, 0, 4) else UDim2.new(0.5, 0, 1, -4)
	done.Size = UDim2.fromOffset(buttonW, buttonH)
	done.TextSize = 26
	done.Activated:Connect(function()
		onDone()
	end)

	local tiles = OpenAllRules.tiles(haul)
	local roomH = height - titleH - GAP - (if short then 0 else buttonH + 4 + GAP)
	local head = if OpenAllRules.tagged(tiles) then TAG_TOP + tagHigh() + 6 + TAG_CLEAR else 0
	local fit = OpenAllRules.fit(width - 2 * EDGE - BAR, roomH - 2 * EDGE, #tiles, head)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Tiles"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, titleH + GAP)
	list.Size = UDim2.new(1, 0, 0, roomH)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = if fit.scrolls then BAR else 0
	list.ScrollBarImageColor3 = Kit.INK
	list.ScrollBarImageTransparency = 0.35
	list.CanvasSize = UDim2.fromOffset(0, if fit.scrolls then fit.height + 2 * EDGE else 0)
	list:SetAttribute(Window.FOLLOWS_ATTR, true) -- the window neither grows nor trims it: its frame stays
	list.Parent = panel
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, EDGE), UDim.new(0, EDGE)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, EDGE), UDim.new(0, EDGE)
	pad.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(fit.tier.wide, fit.tier.tall)
	grid.CellPadding = UDim2.fromOffset(OpenAllRules.GAP, OpenAllRules.GAP)
	grid.FillDirectionMaxCells = fit.cols
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = if fit.scrolls
		then Enum.VerticalAlignment.Top
		else Enum.VerticalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list
	for index, tile in tiles do
		drawTile(tile, fit.tier, index, list, head)
	end
	return panel, done
end

return CrateHaul
