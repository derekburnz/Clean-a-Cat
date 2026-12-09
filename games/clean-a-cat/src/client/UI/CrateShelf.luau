--!strict
-- CrateShelf: the Crates window (switch crateShelf, issue 2622; CrateShelfRules, spec features/crate-shelf.md). One
-- card per crate, side by side in a row that scrolls sideways, each in its own colour (Catch a Cat Cafe's Market
-- crates tab):
--   the band      the crate's name on its colour
--   the top       the crate's picture with how many are held ("x3"), what its pets do as a picture and a few words,
--                 the chance of an Epic or better and the luck counter
--   the pets      every pet the crate can give, rarest last, framed in its rarity's colour; one not owned yet is a
--                 dark shape, so a child sees at a glance which pets each crate holds and which are still to find
--   the buttons   Open (that very crate) while one is held; else where it comes from, or Get more on the Bubble
--                 Crate where Robux crates may be bought; and always the round odds button, which opens the crate
--                 window with every pet's chance (and the buy rows beside them), so the odds are one tap from every
--                 card and on screen before any buy
-- A crate none of is held still shows, faded, so the crates on offer are seen. Only the player opens the window (the
-- Pets window's crates row) and only the X closes it. Nothing is timed.
--
--   CrateShelf.build(root)          makes the window once and returns its layer (UI registers "CrateShelf")
--   CrateShelf.set(cards)           the cards (CrateShelfRules.cards)
--   CrateShelf.onOpen(fn)           fn(kind) on a card's Open
--   CrateShelf.onOdds(fn)           fn(kind) on a card's odds button or Get more
-- UI never fires remotes: CrateShelfController does, and the server checks the crate is held and rolls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local TextInk = require(script.Parent:WaitForChild("TextInk"))
local Window = require(script.Parent:WaitForChild("Window"))

local CrateShelf = {}

local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local MIN_TAP = 44 -- real px
local CORNER = 14 -- design px: the card's rounding and its band's, no more than half the short band's height
local EDGE = 7 -- design px kept clear round the cards inside the row, so their outlines are never cut
local PER_ROW = 5 -- pets on a line of the card
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BLUE_TOP, BLUE_BOTTOM = Color3.fromHex("8FD8FF"), Color3.fromHex("4FB3F0")
local CREAM_TOP, CREAM_BOTTOM = Color3.fromHex("FFFDF6"), Color3.fromHex("FFF0C9")
local CARD_FILL = Color3.fromHex("FFFBF3")
local SHADE = 0.45 -- how far a card with none held fades its picture and band

-- Design px: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 1240, -- four cards side by side where the screen has room; more scroll sideways
		band = 72,
		title = 36,
		badge = 96,
		pad = 14,
		cardW = 280,
		cardGap = 14,
		cardBand = 46,
		name = 28,
		pic = 92,
		text = 21,
		small = 19,
		does = 28,
		tile = 44,
		tileGap = 6,
		button = 54,
		gap = 8,
	},
	short = {
		width = 860,
		band = 56,
		title = 28,
		badge = 80,
		pad = 6,
		cardW = 232,
		cardGap = 10,
		cardBand = 30,
		name = 20,
		pic = 52,
		text = 19,
		small = 19,
		does = 22,
		tile = 31,
		tileGap = 4,
		button = 46,
		gap = 4,
	},
}
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local cards: { CrateShelfRules.Card } = {}
local openListeners: { (kind: string) -> () } = {}
local oddsListeners: { (kind: string) -> () } = {}

local function fire(list: { (kind: string) -> () }, kind: string)
	for _, fn in list do
		task.spawn(fn, kind)
	end
end

local function box(name: string, parent: Instance, order: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.LayoutOrder = order or 0
	f.Parent = parent
	return f
end

local function list(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

-- Ink words on the cream card: no outline, left aligned, in a box the caller sizes.
local function words(text: string, size: number, parent: Instance, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Words"
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.LayoutOrder = order
	label.Text = text
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(label)
	label.Parent = parent
	return label
end

-- White outlined words in a box the caller sizes (Kit.outlined grows to its words by itself).
local function outlined(name: string, parent: Instance): TextLabel
	local label = Kit.outlined(name, parent)
	label.AutomaticSize = Enum.AutomaticSize.None
	return label
end

local function gradient(parent: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = parent
end

-- A pet's round tile in its rarity's colour; a pet not owned yet is a dark shape, as on the crate's chance list.
local function petTile(pet: CrateShelfRules.Pet, size: number, parent: Instance, order: number)
	local holder = box(`Pet_{pet.pet}`, parent, order)
	holder.Size = UDim2.fromOffset(size, size)
	holder:SetAttribute("Owned", pet.owned)
	local tile = Portraits.draw(pet.pet, pet.rarity, holder, true)
	local stroke = Kit.stroke(tile, 3)
	stroke.Color = Kit.RARITY[pet.rarity] or Kit.INK
	local found = tile:FindFirstChild("Image")
	if found and found:IsA("ImageLabel") then
		local image = found :: ImageLabel
		image.Size = UDim2.fromScale(CrateViewRules.ODDS_PIC_FIT, CrateViewRules.ODDS_PIC_FIT)
		if not pet.owned then
			image.ImageColor3 = CrateViewRules.SHAPE_INK
		end
	end
end

-- A chunky button with words, as wide as its slot.
local function wordButton(
	name: string,
	text: string,
	s: Sizes,
	parent: Instance,
	order: number,
	top: Color3,
	bottom: Color3
): TextButton
	local b = Window.button(name, text, parent, top, bottom)
	b.LayoutOrder = order
	b.TextSize = s.text + 3
	return b
end

local function drawCard(
	card: CrateShelfRules.Card,
	s: Sizes,
	parent: Instance,
	order: number,
	height: number
)
	local held = card.count > 0
	local f = box(`Card_{card.kind}`, parent, order)
	f.Size = UDim2.fromOffset(s.cardW, height)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = CARD_FILL
	f.ClipsDescendants = true
	f:SetAttribute("Kind", card.kind)
	f:SetAttribute("Count", card.count)
	Kit.corner(f, UDim.new(0, CORNER))
	local edge = Kit.stroke(f, 4)
	edge.Color = if held then card.bottom else Kit.line()
	list(f, false, s.gap).VerticalAlignment = Enum.VerticalAlignment.Top

	-- the band: the crate's name on its own colour
	local band = box("Band", f, 1)
	band.Size = UDim2.new(1, 0, 0, s.cardBand)
	band.BackgroundTransparency = if held then 0 else SHADE
	band.BackgroundColor3 = Kit.WHITE
	Kit.corner(band, UDim.new(0, CORNER)) -- the card's own rounding, so the band's colour never pokes past its corners
	gradient(band, card.top, card.bottom)
	local name = outlined("Name", band)
	name.Size = UDim2.fromScale(1, 1)
	name.TextSize = s.name
	name.Text = card.name
	name.TextXAlignment = Enum.TextXAlignment.Center
	Kit.shrinkToFit(name, s.name)

	-- the top: the picture with the count, then what the pets do, the Epic chance and the luck counter
	local top = box("Top", f, 2)
	top.Size = UDim2.new(1, -2 * s.pad, 0, s.pic)
	list(top, true, s.gap).HorizontalAlignment = Enum.HorizontalAlignment.Left
	local pic = box("Pic", top, 1)
	pic.Size = UDim2.fromOffset(s.pic, s.pic)
	Icons.draw(card.icon, pic, not held)
	if card.gold then
		-- (goldCrates, issue 2628) a gold star on the crate's corner: this one gives Epic or better only
		local star = box("Gold", pic)
		star.AnchorPoint = Vector2.new(0.25, 0.75)
		star.Position = UDim2.fromScale(0, 1)
		star.Size = UDim2.fromOffset(math.floor(s.pic * 0.42), math.floor(s.pic * 0.42))
		star.ZIndex = 3
		Icons.draw("Star", star)
	end
	-- how many are held: a small pill on the picture's top right corner, so it hides little of the crate
	local pill = box("Count", pic)
	pill.AnchorPoint = Vector2.new(0.75, 0.25)
	pill.Position = UDim2.fromScale(1, 0)
	local says = `x{card.count}`
	-- wide enough for the words and their outline with room each side (the UI gate's pillfit); with textInk the
	-- words on this pale pill get a thicker outline (their holes inked), and the pill grows by it
	local extra = math.max(0, TextInk.edge(s.text, 3) - 3)
	pill.Size =
		UDim2.fromOffset(math.ceil(#says * s.text * 0.62) + 18 + 2 * extra, s.text + 8 + 2 * extra)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = if held then Kit.GOLD else Kit.LINE
	pill.ZIndex = 3
	Kit.corner(pill, UDim.new(0.5, 0))
	Kit.stroke(pill, 2).Color = Kit.INK
	local count = outlined("Words", pill)
	count.Size = UDim2.fromScale(1, 1)
	count.TextSize = s.text
	count.Text = says
	count.ZIndex = 4
	pic:SetAttribute("Says", says)
	local side = box("Side", top, 2)
	side.Size = UDim2.new(1, -(s.pic + s.gap), 1, 0)
	list(side, false, 2).HorizontalAlignment = Enum.HorizontalAlignment.Left
	local function line(rowName: string, iconName: string?, text: string, order: number): TextLabel
		local row = box(rowName, side, order)
		row.Size = UDim2.new(1, 0, 0, s.does)
		list(row, true, 4).HorizontalAlignment = Enum.HorizontalAlignment.Left
		if iconName then
			local i = box("Pic", row, 1)
			i.Size = UDim2.fromOffset(s.does, s.does)
			Icons.draw(iconName, i)
		end
		local label = words(text, s.small, row, 2)
		label.Size = UDim2.new(1, -(s.does + 4), 1, 0)
		Kit.shrinkToFit(label, s.small)
		row:SetAttribute("Says", text)
		return label
	end
	line("Does", card.doesIcon, card.doesText, 1)
	line("Rare", "Sparkle", `Epic+ {card.rare}`, 2)
	if card.luck then
		line("Luck", "Star", card.luck, 3)
	end

	-- the pets inside, rarest last
	local rows = math.max(1, math.ceil(#card.pets / PER_ROW))
	local pets = box("Pets", f, 3)
	pets.Size = UDim2.fromOffset(s.cardW - 2 * s.pad, rows * s.tile + (rows - 1) * s.tileGap)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(s.tile, s.tile)
	grid.CellPadding = UDim2.fromOffset(s.tileGap, s.tileGap)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirectionMaxCells = PER_ROW
	grid.Parent = pets
	for index, pet in card.pets do
		petTile(pet, s.tile, pets, index)
	end

	-- the buttons: Open, Get more or where it comes from, and the round odds button
	local buttons = box("Buttons", f, 4)
	buttons.Size = UDim2.new(1, -2 * s.pad, 0, s.button)
	list(buttons, true, s.gap)
	local mainW = s.cardW - 2 * s.pad - s.button - s.gap
	if held then
		local open = wordButton("Open", "Open", s, buttons, 1, GREEN_TOP, GREEN_BOTTOM)
		open.Size = UDim2.fromOffset(mainW, s.button)
		open.Activated:Connect(function()
			fire(openListeners, card.kind)
		end)
	elseif card.canBuy then
		local more = wordButton("GetMore", "Get more", s, buttons, 1, BLUE_TOP, BLUE_BOTTOM)
		more.Size = UDim2.fromOffset(mainW, s.button)
		more.Activated:Connect(function()
			fire(oddsListeners, card.kind)
		end)
	else
		local from = box("From", buttons, 1)
		from.Size = UDim2.fromOffset(mainW, s.button)
		list(from, true, 4)
		local i = box("Pic", from, 1)
		i.Size = UDim2.fromOffset(s.does, s.does)
		Icons.draw(card.fromIcon, i)
		local label = words(card.fromText, s.small, from, 2)
		label.Size = UDim2.new(1, -(s.does + 4), 1, 0)
		label.TextColor3 = Kit.INK_SOFT
		label.TextWrapped = true
		from:SetAttribute("Says", card.fromText)
	end
	local odds = Window.button("Odds", "", buttons, CREAM_TOP, CREAM_BOTTOM)
	odds.LayoutOrder = 2
	odds.Size = UDim2.fromOffset(s.button, s.button)
	Kit.corner(odds, UDim.new(0.5, 0))
	local oddsPic = box("Pic", odds)
	oddsPic.AnchorPoint = Vector2.new(0.5, 0.5)
	oddsPic.Position = UDim2.fromScale(0.5, 0.5)
	oddsPic.Size = UDim2.fromScale(0.7, 0.7)
	Icons.draw(Icons.oddsIcon(), oddsPic)
	odds.Activated:Connect(function()
		fire(oddsListeners, card.kind)
	end)
end

function CrateShelf.refresh()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	s.button = math.max(s.button, math.ceil(MIN_TAP / scale))
	local camera = Workspace.CurrentCamera
	-- the layer's width, not the camera's: a notch phone held sideways keeps its sides out of the safe area
	local wide = w.layer.AbsoluteSize.X
	if wide <= 0 then
		wide = if camera then camera.ViewportSize.X else 1280
	end
	local screen = wide / scale
	-- as wide as the cards need, never wider than the screen; the row scrolls sideways past that
	local want = #cards * s.cardW + math.max(#cards - 1, 0) * s.cardGap + 2 * s.pad + 2 * EDGE
	s.width =
		math.min(math.max(want, s.cardW + 2 * s.pad + 2 * EDGE), s.width, screen - SCREEN_MARGIN)
	Window.fit(w, s.width, s.band, s.title, s.badge)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local pad = holder:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad then
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, s.pad), UDim.new(0, s.pad)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	end
	local most = 1
	for _, card in cards do
		most = math.max(most, math.ceil(#card.pets / PER_ROW))
	end
	local height = s.cardBand
		+ s.pic
		+ most * s.tile
		+ (most - 1) * s.tileGap
		+ s.button
		+ 5 * s.gap
		+ 4
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Shelf"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.new(1, 0, 0, height + 2 * EDGE + 8)
	scroll.Parent = holder
	local row = list(scroll, true, s.cardGap)
	row.HorizontalAlignment = if want <= s.width
		then Enum.HorizontalAlignment.Center
		else Enum.HorizontalAlignment.Left
	row.VerticalAlignment = Enum.VerticalAlignment.Top
	local inset = Instance.new("UIPadding")
	inset.PaddingTop, inset.PaddingBottom = UDim.new(0, EDGE), UDim.new(0, EDGE)
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, EDGE), UDim.new(0, EDGE)
	inset.Parent = scroll
	for index, card in cards do
		drawCard(card, s, scroll, index, height)
	end
end

function CrateShelf.set(new: { CrateShelfRules.Card })
	cards = new
	CrateShelf.refresh()
end

function CrateShelf.onOpen(fn: (kind: string) -> ())
	table.insert(openListeners, fn)
end

function CrateShelf.onOdds(fn: (kind: string) -> ())
	table.insert(oddsListeners, fn)
end

function CrateShelf.build(root: Instance): Frame
	local w = Window.new(CrateShelfRules.WINDOW, CrateShelfRules.TITLE, CrateShelfRules.BADGE, root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(CrateShelf.refresh)
	local holder = box("Crates", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	list(holder, false, 8)
	content = holder
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(CrateShelf.refresh)
	end
	return w.layer
end

return CrateShelf
