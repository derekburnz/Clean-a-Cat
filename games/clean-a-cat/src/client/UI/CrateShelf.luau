--!strict
-- CrateShelf: the Crates window (switch crateShelf, issue 2622; CrateShelfRules, spec features/crate-shelf.md). One
-- card per crate, side by side in a row that scrolls sideways, each in its own colour (Catch a Cat Cafe's Market
-- crates tab):
--   the band      the crate's name on its colour, and how many are held ("x3") in a pill at its right end
--   the top       the crate's picture, then what its pets do as a picture and a few words, the chance of an Epic or
--                 better and the luck counter; as tall as those lines, so none runs under the pets (issue 2712)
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
--   CrateShelf.onShut(fn)           (crateHeldFirst) fn() when the window has shut
--   CrateShelf.whenReady(open)      (shelfWhole) calls open() once the cards' pictures are ready, OPEN_WAIT at most
--   CrateShelf.warmWith(pets)       (shelfReady) the Pets window's layer, the one way in: while it or this window is
--                                   open, the cards' pictures are kept ready to draw
--   CrateShelf.spot()               (shelfPages) what the yellow arrow points at to open a held pet crate: its card's
--                                   Open while in view, else the side arrow toward it; nil with none held
--   CrateShelf.setOpenAll(state)    (crateOpenAll) Open all at the band's right: "off", "ready" or "wait" (tapped)
--   CrateShelf.onOpenAll(fn)        fn() on its tap
--   CrateShelf.showHaul(haul)       (crateOpenAll) its summary in the cards' place (UI/CrateHaul) until Nice! or the X;
--                                   false with the window shut
-- (cosmeticCrates, issue 4743) The Cosmetic Crate's card has a line for each rarity's chance in place of "Epic+", its
-- luck, and its looks in the pets' place, framed in their rarity's colour with a tick on the ones owned; no odds button,
-- as every chance is on the card. With it in the row every card's buttons stand on one line at the card's foot, and on
-- a phone a line holds DENSE_ROW pets: the Bubble Crate then has 19.
-- UI never fires remotes: CrateShelfController does, and the server checks the crate is held and rolls.
--
-- (shelfReady, issue 3584; Derek 2026-12-19: "crates menu when opened you can see everything load in quickly but its
-- weird seeing it all load in") The window draws its cards on open, and each crate picture, perk icon and pet portrait
-- then came down and showed one by one. With the switch on: while the Pets window is open (the only way in) every
-- picture the cards draw is fetched and drawn at 1 px, all but see-through, under everything (as Preload does), so it
-- is ready to draw when the window opens; and a picture still not loaded on open keeps the body covered in the card's
-- colour, band and X showing, until all are in or READY_WAIT has passed, then the whole body fades in at once.
--
-- (shelfShow, issue 3722; Derek 2026-12-21: "crates not just shows this for a second fix that", a screenshot of the
-- window empty under its band) That cover showed on every open, not just the first: the shelf was rebuilt on each
-- open, so every picture was a new label not yet drawn. With the switch on there is no cover: the cards are kept
-- between opens and rebuilt only when the crates or the screen change, so a reopen shows them at once; and on an
-- open where a picture is still coming down, the cards show at once and only that picture fades in when ready
-- (READY_WAIT at most), never a blank window.
--
-- (shelfWhole, issue 3874; Derek 2026-12-22: "crates can still be seen loading in when menu opens") The kept cards were
-- never kept: the controller sets the cards again right before each open, and every set counted as a change, so each
-- open drew every picture afresh and faded it in. With the switch on: the cards are compared by what they show
-- (CrateShelfRules.cardsKey); they are drawn while the Pets window is open, before the tap; the pictures kept ready
-- include the Decor Crate's pieces and stay ready for KEEP_WARM after the windows shut (a crate's odds and back); a
-- picture that is ready never fades; and a tap before all are ready waits OPEN_WAIT at most, the Pets window still
-- showing, so the window opens whole.
--
-- (shelfPages, issue 4290) A row that does not all fit shows whole cards between two side arrows (UI/SidePager) in
-- place of the scroll bar, and keeps its place when the cards are drawn again.
--
-- (crateOpenAll, issue 4589; Derek 2026-12-25: "adding an open all button to the top right of crates so that people can
-- just skip everything and give them a summary of what they got from it") Open all stands left of the X while the
-- controller says so. While its summary shows, the cards set meanwhile wait, so the window keeps its frame.
--
-- (crateHeldFirst, issue 4698; Derek 2026-12-25: "crate menu always opens on first slots and can click arrow to go
-- right") Every open starts at the row's first card, wherever it was left; the controller puts the held crates there.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MoreBelowRules = require(Shared:WaitForChild("MoreBelowRules"))
local OpenAllRules = require(Shared:WaitForChild("OpenAllRules"))
local ShelfPageRules = require(Shared:WaitForChild("ShelfPageRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local CrateHaul = require(script.Parent:WaitForChild("CrateHaul"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MenuFrame = require(script.Parent:WaitForChild("MenuFrame"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local SidePager = require(script.Parent:WaitForChild("SidePager"))
local TextInk = require(script.Parent:WaitForChild("TextInk"))
local Window = require(script.Parent:WaitForChild("Window"))

local CrateShelf = {}

local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local MIN_TAP = 44 -- real px
local CORNER = 14 -- design px: the card's rounding and its band's, no more than half the short band's height
local NAME_TAKES = CORNER + 12 -- design px of the band a crate's name leaves beside the count pill: its ends and the gap
local NAME_SPARE = 1.1 -- (shelfPages) the room a name gets over its measured width, for its outline
local NAME_IN = 2 -- design px more between the band's round end and a crate's name (issue 2979)
local EDGE = 7 -- design px kept clear round the cards inside the row, so their outlines are never cut
-- (edgeRoom, issue 2764) design px more at each side of the row: on Studio's iPhone 14 the last card (the Royal Crate)
-- sat on the window's edge
local SIDE_ROOM = 8
local PER_ROW = 5 -- pets on a line of the card
local DENSE_ROW = 7 -- (cosmeticCrates) the same on a phone, so the most a crate holds takes three lines
-- (phoneFill, issue 3239: a shelf with one crate was 26 to 31% of a phone's free width) on a phone the window is at
-- least this share of the room wide, its cards wider to fill it, with more pets on a line
local PHONE_SHARE = 0.7
local GAP_MIN = 6 -- (issue 2838) design px: the least gap between two cards, their outlines still apart
local PAGE_W, PAGE_H = 44, 84 -- (shelfPages) design px: a side arrow; never under MIN_TAP real px wide
local PAGE_CLEAR = 4 -- (shelfPages) design px between an arrow's outline and the row
local PAGE_EDGE = 5 -- (shelfPages) design px kept at each end of the row: a card's outline and a hair
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BLUE_TOP, BLUE_BOTTOM = Color3.fromHex("8FD8FF"), Color3.fromHex("4FB3F0")
local CREAM_TOP, CREAM_BOTTOM = Color3.fromHex("FFFDF6"), Color3.fromHex("FFF0C9")
local CARD_FILL = Color3.fromHex("FFFBF3")
local SHADE = 0.45 -- how far a card with none held fades its picture and band
local READY_FLAG = "shelfReady"
local READY_WAIT = 0.6 -- (shelfReady) seconds at most the body stays covered for pictures still coming down
local SHOW_FLAG = "shelfShow"
local WHOLE_FLAG = "shelfWhole"
local OPEN_WAIT = 0.5 -- (shelfWhole) seconds at most a tap waits for pictures still coming down
local AHEAD_WAIT = 0.25 -- (shelfWhole) seconds after the Pets window opens (its pop done) before the cards are drawn
local ROOM_FLAG = "openRoom"
local BUTTON_LINE = 4 -- design px: the outline Window.button draws round each button
local BUTTON_CLEAR = 10 -- (openRoom, issue 4006) design px kept clear between the outlines of Open and the odds button
local KEEP_WARM = 60 -- (shelfWhole) seconds the pictures stay ready after both windows shut
local SHOW_FADE = 0.16 -- (shelfShow) seconds a picture that came down after the window opened takes to fade in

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
		bar = 10,
		-- the narrowest a card gets to fit them all: its five pets a line and its padding (5 x 44 + 4 x 6 + 2 x 14).
		-- (issue 2838) 280 left four cards 4 px too wide for an iPad mini's window, so the row scrolled by 4 px and the
		-- last card's outline sat cut on the window's edge
		minCard = 272,
		perRow = PER_ROW,
		countGrows = true, -- the count pill's words grow with the player's Roblox text size (textSizeFit)
	},
	short = {
		width = 1000, -- (issue 2712) four cards side by side on a phone held sideways (844 x 390), not three and a cut one
		band = 56,
		title = 28,
		badge = 80,
		pad = 6,
		cardW = 246, -- room for "Gold Bubble Crate" beside its count (issue 2712)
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
		bar = 8,
		minCard = 214,
		perRow = PER_ROW,
		-- (issue 3045) on a phone the count keeps its size at every player text size: a bigger count took its room from
		-- the name, and "Gold Bubble Crate" ended with "..." at Large and Largest text
		countGrows = false,
	},
}
type Sizes = typeof(SIZES.full)

-- How many lines a card's top holds: what its pets do, the Epic chance and the luck counter when it has one.
-- (cosmeticCrates) The Cosmetic Crate's: a line for each rarity's chance, then the luck.
local function lineCount(card: CrateShelfRules.Card): number
	local chances = card.chances
	return (if chances then #chances else 2) + (if card.luck then 1 else 0)
end

-- How many tiles a card draws: its pets, or the Cosmetic Crate's looks.
local function tileCount(card: CrateShelfRules.Card): number
	return if card.looks then #card.looks else #card.pets
end

-- (cosmeticCrates) How wide `text` draws in design px at `size`, with a hair to spare.
local function textWide(text: string, size: number): number
	local drawn = Kit.drawnSize(size)
	local at = TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(10000, 1000)).X
	return math.ceil(at * 1.07) + 4
end

-- The top's height: the picture, or the lines beside it when they need more (issue 2712: on a phone held sideways
-- three lines ran 18 px past the picture, under the pets).
local function topHeight(s: Sizes, lines: number): number
	return math.max(s.pic, lines * s.does + (lines - 1) * 2)
end

-- The count pill's size in design px for the band (wide enough for the words and their outline with room each side,
-- the UI gate's pillfit; with textInk the words on this pale pill get a thicker outline and the pill grows by it).
local TEXT_SIZE_FLAG = "textSizeFit" -- Comfort.TEXT_SIZE_FLAG

local function pillSize(says: string, s: Sizes): (number, number, number)
	local size = math.min(s.text, s.cardBand - 10)
	-- (textSizeFit, issue 2982) measured at the size the words draw: the text floor and the player's text size
	local drawn = if s.countGrows then Kit.drawnSize(size) else size
	-- TextInk.edge takes the player's text size itself: a count that keeps its size keeps its outline too
	local extra =
		math.max(0, TextInk.edge(if s.countGrows then drawn else Kit.keepText(size), 3) - 3)
	if not s.countGrows and (Comfort.textAdded() > 0 or LiveFlags.isOn(Kit.FLOOR_FLAG)) then
		-- (bigTextTrue, issue 4512; textFloorTrue, issue 4517) TextInk's outline follows the words as drawn, at their
		-- least size too: a hair wider than on ones that grow
		extra += 1
	end
	return math.ceil(#says * drawn * 0.62) + 24 + 2 * extra,
		drawn + 6 + 2 * extra,
		if s.countGrows then size else Kit.keepText(size)
end

local window: Window.Window? = nil
local content: Frame? = nil
local cards: { CrateShelfRules.Card } = {}
local cardsVersion = 0 -- (shelfShow) counts set() calls, so a reopen knows whether its cards changed
local builtKey: string? = nil -- (shelfShow) what the shelf on screen was built for
local pager: SidePager.Pager? = nil -- (shelfPages) the side arrows of the row on screen
local cardFrames: { GuiObject } = {} -- the card frames on screen, in the order of `cards`
local openListeners: { (kind: string) -> () } = {}
local oddsListeners: { (kind: string) -> () } = {}
local shutListeners: { () -> () } = {} -- (crateHeldFirst)
type AllState = "off" | "ready" | "wait"
local allState: AllState = "off" -- (crateOpenAll)
local allListeners: { () -> () } = {}
local haul: OpenAllRules.Haul? = nil -- (crateOpenAll) the summary showing in the cards' place
local haulCount = 0 -- counts summaries, so each is drawn once
local haulPopped = 0 -- the last one that popped in
local heldCards: { CrateShelfRules.Card }? = nil -- the cards set while it shows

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

-- (decorCrates, issue 3582) A decor piece the Decor Crate may build: its build picture in a wood rim, faded with a
-- tick once built (no longer in the crate).
local function decorTile(
	piece: { id: string, icon: string, open: boolean },
	size: number,
	parent: Instance,
	order: number
)
	local holder = box(`Decor_{piece.id}`, parent, order)
	holder.Size = UDim2.fromOffset(size, size)
	holder.BackgroundTransparency = 0
	holder.BackgroundColor3 = Kit.WHITE
	holder:SetAttribute("Open", piece.open)
	Kit.corner(holder, UDim.new(0, 8))
	Kit.stroke(holder, 3).Color = if piece.open then Color3.fromHex("E9A35B") else Kit.line()
	local pic = box("Pic", holder)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(CrateViewRules.ODDS_PIC_FIT, CrateViewRules.ODDS_PIC_FIT)
	Icons.draw(piece.icon, pic, not piece.open)
	if not piece.open then
		local tick = box("Tick", holder)
		tick.AnchorPoint = Vector2.new(1, 1)
		tick.Position = UDim2.fromScale(1, 1)
		tick.Size = UDim2.fromScale(0.45, 0.45)
		tick.ZIndex = 3
		Icons.draw("Check", tick)
	end
end

-- (cosmeticCrates) A look the Cosmetic Crate holds: its picture in its rarity's colour, faded with a tick once owned.
local function lookTile(
	look: { id: string, icon: string, rarity: string, owned: boolean },
	size: number,
	parent: Instance,
	order: number
)
	local holder = box(`Look_{look.id}`, parent, order)
	holder.Size = UDim2.fromOffset(size, size)
	holder.BackgroundTransparency = 0
	holder.BackgroundColor3 = Kit.WHITE
	holder:SetAttribute("Owned", look.owned)
	Kit.corner(holder, UDim.new(0, 8))
	Kit.stroke(holder, 3).Color = Kit.RARITY[look.rarity] or Kit.INK
	local pic = box("Pic", holder)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(CrateViewRules.ODDS_PIC_FIT, CrateViewRules.ODDS_PIC_FIT)
	Icons.draw(look.icon, pic, look.owned)
	if look.owned then
		local tick = box("Tick", holder)
		tick.AnchorPoint = Vector2.new(1, 1)
		tick.Position = UDim2.fromScale(1, 1)
		tick.Size = UDim2.fromScale(0.5, 0.5)
		tick.ZIndex = 3
		Icons.draw("Check", tick)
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

-- (shelfPages) The narrowest card, design px, that shows every card's name whole beside its count (drawCard's band);
-- never more than the usual width, which has the room.
local function leastCard(s: Sizes): number
	local least = s.minCard
	for _, card in cards do
		local pillW = pillSize(`x{card.count}`, s)
		local nameW = TextService:GetTextSize(
			card.name,
			Kit.drawnSize(s.name),
			Kit.FONT,
			Vector2.new(10000, 1000)
		).X * NAME_SPARE
		least = math.max(least, math.ceil(nameW) + pillW + NAME_TAKES)
	end
	return math.min(least, s.cardW)
end

local function drawCard(
	card: CrateShelfRules.Card,
	s: Sizes,
	parent: Instance,
	order: number,
	height: number,
	footed: boolean -- (cosmeticCrates) the buttons stand at the card's foot
): Frame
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
	-- how many are held: a pill at the band's right end, off the picture and the words (issue 2712)
	local says = `x{card.count}`
	local pillW, pillH, pillText = pillSize(says, s)
	local pill = box("Count", band)
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -6, 0.5, 0)
	-- (textSizeFit) its edge stays inside the band, off the list's top edge, when bigger words want a taller pill
	pill.Size = UDim2.fromOffset(
		pillW,
		math.min(pillH, s.cardBand - (if LiveFlags.isOn(TEXT_SIZE_FLAG) then 6 else 2))
	)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = if held then Kit.GOLD else Kit.LINE
	pill.ZIndex = 3
	Kit.corner(pill, UDim.new(0.5, 0))
	Kit.stroke(pill, 2).Color = Kit.INK
	local count = outlined("Words", pill)
	count.Size = UDim2.fromScale(1, 1)
	count.TextSize = pillText
	if not s.countGrows then
		Kit.keepSmall(count, math.min(s.text, s.cardBand - 10)) -- (bigTextTrue, issue 4512) as pillSize counts it
	end
	count.Text = says
	count.ZIndex = 4
	band:SetAttribute("Says", says)
	-- the name in the rest of the band, centred in the room left of the pill
	local name = outlined("Name", band)
	-- clear of the band's round corner (the UI gate's pillfit), and of the outline of a name that fills its box
	-- (issue 2979: "Bubble Crate" at 749 x 388 was 0.7 px over the rim)
	name.Position = UDim2.fromOffset(CORNER + NAME_IN, 0)
	name.Size = UDim2.new(1, -(pillW + NAME_TAKES), 1, 0) -- as wide as before: a long name keeps its room
	name.TextSize = s.name
	name.Text = card.name
	name.TextXAlignment = Enum.TextXAlignment.Center
	Kit.shrinkToFit(name, s.name)

	-- the top: the picture, then what the pets do, the Epic chance and the luck counter
	local chances = card.chances
	local gemW = if chances then math.ceil(s.does * 0.6) else s.does
	local picSize = s.pic
	if chances then
		-- (cosmeticCrates) every chance is read in full: the picture gives its lines the room they need
		local widest = 0
		for _, chance in chances do
			widest = math.max(widest, textWide(chance.text, s.small))
		end
		local left = s.cardW - 2 * s.pad - s.gap - gemW - 4 - widest
		picSize = math.min(left, s.pic)
		if picSize < s.pic * 0.4 then
			picSize = 0 -- too small to read as a crate: the lines take the whole width
		end
	end
	local tall = topHeight(s, lineCount(card))
	local top = box("Top", f, 2)
	top.Size = UDim2.new(1, -2 * s.pad, 0, tall)
	list(top, true, s.gap).HorizontalAlignment = Enum.HorizontalAlignment.Left
	local pic = box("Pic", top, 1)
	pic.Size = UDim2.fromOffset(picSize, picSize)
	pic.Visible = picSize > 0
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
	local side = box("Side", top, 2)
	side.Size = UDim2.new(1, -(if picSize > 0 then picSize + s.gap else 0), 1, 0)
	local sideList = list(side, false, 2)
	sideList.HorizontalAlignment = Enum.HorizontalAlignment.Left
	sideList.VerticalAlignment = Enum.VerticalAlignment.Center
	local function line(rowName: string, iconName: string?, text: string, order: number): TextLabel
		local row = box(rowName, side, order)
		row.Size = UDim2.new(1, 0, 0, s.does)
		list(row, true, 4).HorizontalAlignment = Enum.HorizontalAlignment.Left
		if iconName then
			local i = box("Pic", row, 1)
			i.Size = UDim2.fromOffset(gemW, gemW)
			Icons.draw(iconName, i)
		end
		local label = words(text, s.small, row, 2)
		label.Size = UDim2.new(1, -(gemW + 4), 1, 0)
		Kit.shrinkToFit(label, s.small)
		row:SetAttribute("Says", text)
		return label
	end
	if chances then
		for index, chance in chances do
			line(`Chance{chance.rarity}`, nil, chance.text, index)
			-- a gem in the rarity's colour, the one its looks are framed in
			local row = side:FindFirstChild(`Chance{chance.rarity}`) :: Frame
			local slot = box("Gem", row, 1)
			slot.Size = UDim2.fromOffset(gemW, gemW)
			local gem = box("Dot", slot)
			gem.AnchorPoint = Vector2.new(0.5, 0.5)
			gem.Position = UDim2.fromScale(0.5, 0.5)
			gem.Size = UDim2.fromScale(0.85, 0.85)
			gem.BackgroundTransparency = 0
			gem.BackgroundColor3 = Kit.RARITY[chance.rarity] or Kit.INK
			Kit.corner(gem, UDim.new(0.5, 0))
			Kit.stroke(gem, 2)
		end
	else
		line("Does", card.doesIcon, card.doesText, 1)
		line("Rare", "Sparkle", card.rareLine or `Epic+ {card.rare}`, 2)
	end
	if card.luck then
		line("Luck", "Star", card.luck, 4)
	end

	-- the pets inside, rarest last; (decorCrates) the Decor Crate's pieces
	local decor = card.decor
	local looks = card.looks
	local rows = math.max(1, math.ceil((if decor then #decor else tileCount(card)) / s.perRow))
	local pets = box("Pets", f, 3)
	pets.Size = UDim2.fromOffset(
		s.cardW - 2 * s.pad,
		if footed
			then height - s.cardBand - tall - s.button - 4 * s.gap - 4
			else rows * s.tile + (rows - 1) * s.tileGap
	)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(s.tile, s.tile)
	grid.CellPadding = UDim2.fromOffset(s.tileGap, s.tileGap)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirectionMaxCells = s.perRow
	grid.Parent = pets
	for index, pet in card.pets do
		petTile(pet, s.tile, pets, index)
	end
	if decor then
		for index, piece in decor do
			decorTile(piece, s.tile, pets, index)
		end
	end
	if looks then
		for index, look in looks do
			lookTile(look, s.tile, pets, index)
		end
	end

	-- the buttons: Open, Get more or where it comes from, and the round odds button
	local buttons = box("Buttons", f, 4)
	buttons.Size = UDim2.new(1, -2 * s.pad, 0, s.button)
	-- (openRoom, issue 4006) both buttons have an outline outside their size, so the plain gap left Open's and the odds
	-- button's lines on each other; the wide button gives up the room for both lines and a clear strip
	local whole = decor ~= nil or looks ~= nil -- no odds button: the chances are on the card itself
	local gap = if (held or card.canBuy)
			and not whole
			and LiveFlags.isOn(ROOM_FLAG)
		then 2 * BUTTON_LINE + BUTTON_CLEAR
		else s.gap
	list(buttons, true, gap)
	local mainW = s.cardW - 2 * s.pad - (if whole then 0 else s.button + gap)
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
		-- (issue 2712) the perk lines' size, two lines at most in its slot beside the odds button: the text floor here
		-- was in screen px, so under the window's scale these words drew a third bigger than the perk lines
		local floor = label:FindFirstChildOfClass("UITextSizeConstraint")
		if floor then
			floor:Destroy()
		end
		label.TextSize = s.small
		label.TextWrapped = true
		from:SetAttribute("Says", card.fromText)
	end
	if whole then
		return f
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
	return f
end

-- (shelfReady) Every picture id the cards draw: the crates, the perk and odds icons, the pets.
local function imagesOf(list: { CrateShelfRules.Card }): { string }
	local seen: { [string]: boolean } = {}
	local out: { string } = {}
	local function add(id: string?)
		if id ~= nil and id ~= "" and not seen[id] and not Icons.hasFailed(id) then
			seen[id] = true
			table.insert(out, id)
		end
	end
	local images: { [string]: string } = Icons.IMAGES :: any
	for _, name in { Icons.oddsIcon(), "Sparkle", "Star" } do
		add(images[name])
	end
	if LiveFlags.isOn(WHOLE_FLAG) then
		add(images[CrateShelfRules.BADGE])
	end
	for _, card in list do
		add(images[card.icon])
		add(images[card.doesIcon])
		add(images[card.fromIcon])
		for _, pet in card.pets do
			add(Portraits.imageFor(pet.pet))
		end
		if LiveFlags.isOn(WHOLE_FLAG) and card.decor then
			add(images.Check) -- the tick on a piece already built
			for _, piece in card.decor do
				add(images[piece.icon])
			end
		end
		if card.looks then
			add(images.Check)
			for _, look in card.looks do
				add(images[look.icon])
			end
		end
	end
	return out
end

local warmLayer: ScreenGui? = nil
local warmKey = ""
local warmLabels: { [string]: ImageLabel } = {} -- by picture id

-- (shelfWhole) Whether a picture is ready to draw. Read as any: IsLoaded is nil where it is not known (the UI gate).
local function isWarm(id: string): boolean
	local label: ImageLabel? = warmLabels[id]
	return label ~= nil and (label :: any).IsLoaded ~= false
end

-- (shelfWhole) Whether every kept picture is ready; one that will never load is not waited for.
local function allWarm(): boolean
	for id in warmLabels do
		if not isWarm(id) and not Icons.hasFailed(id) then
			return false
		end
	end
	return true
end

local function warmStop()
	local layer = warmLayer
	if layer then
		layer:Destroy()
	end
	warmLayer, warmKey = nil, ""
	table.clear(warmLabels)
end

-- (shelfReady) Draws the cards' pictures at 1 px, all but see-through, in a layer under everything, and fetches them.
local function warmStart()
	local ids = imagesOf(cards)
	local key = table.concat(ids, " ")
	if warmLayer ~= nil and key == warmKey then
		return
	end
	warmStop()
	local player = Players.LocalPlayer
	local playerGui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	if playerGui == nil or #ids == 0 then
		return
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "CrateShelfWarm"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.DisplayOrder = -1000
	local labels: { Instance } = {}
	for _, id in ids do
		local label = Instance.new("ImageLabel")
		label.Name = "Warm"
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.Size = UDim2.fromOffset(1, 1)
		label.ImageTransparency = 0.99
		label.Active = false
		label.Image = id
		label.Parent = layer
		table.insert(labels, label)
		warmLabels[id] = label
	end
	layer.Parent = playerGui
	warmLayer, warmKey = layer, key
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(labels)
		end)
	end)
end

local warmCheck: (() -> ())? = nil

-- (shelfReady) On open: a picture not loaded yet keeps the body covered until all are, READY_WAIT at most.
local function holdUntilReady()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local waiting: { ImageLabel } = {}
	for _, d in holder:GetDescendants() do
		-- read as any: a picture reports false until Roblox can draw it (nil where IsLoaded is not known)
		if d:IsA("ImageLabel") and (d :: any).IsLoaded == false then
			table.insert(waiting, d :: ImageLabel)
		end
	end
	if #waiting == 0 then
		return
	end
	local release = Motion.coverBody(w.card, w.band)
	local started = os.clock()
	task.spawn(function()
		while os.clock() - started < READY_WAIT and w.layer.Visible do
			local all = true
			for _, label in waiting do
				if label.Parent ~= nil and (label :: any).IsLoaded == false then
					all = false
					break
				end
			end
			if all then
				break
			end
			task.wait()
		end
		release()
	end)
end

-- (shelfShow) On open: a picture not drawn yet is held clear and fades in when it is (READY_WAIT at most); the card
-- round it, its words and buttons show at once.
local function fadeInCold()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local whole = LiveFlags.isOn(WHOLE_FLAG)
	local waiting: { { label: ImageLabel, see: number } } = {}
	for _, d in holder:GetDescendants() do
		if not d:IsA("ImageLabel") then
			continue
		end
		local label = d :: ImageLabel
		-- read as any: a picture reports false until Roblox can draw it (nil where IsLoaded is not known)
		if
			label.Image ~= ""
			and (label :: any).IsLoaded == false
			and label.ImageTransparency < 1
			and not (whole and isWarm(label.Image)) -- (shelfWhole) kept ready: it draws at once, no fade
		then
			table.insert(waiting, { label = label, see = label.ImageTransparency })
			label.ImageTransparency = 1
		end
	end
	if #waiting == 0 then
		return
	end
	local info = TweenInfo.new(SHOW_FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function show(entry: { label: ImageLabel, see: number })
		if entry.label.Parent == nil then
			return
		end
		if Comfort.reducedMotion() then
			entry.label.ImageTransparency = entry.see
		else
			TweenService:Create(entry.label, info, { ImageTransparency = entry.see }):Play()
		end
	end
	local started = os.clock()
	task.spawn(function()
		while #waiting > 0 and os.clock() - started < READY_WAIT do
			for i = #waiting, 1, -1 do
				local entry = waiting[i]
				if entry.label.Parent == nil or (entry.label :: any).IsLoaded ~= false then
					show(entry)
					table.remove(waiting, i)
				end
			end
			task.wait()
		end
		for _, entry in waiting do
			show(entry)
		end
	end)
end

-- (crateOpenAll) Open all in the title band, left of the X: a green pill with the crate and the words, inside a tap as
-- tall as a thumb needs. Made on the first show; hidden while a summary shows.
local ALL_RIGHT = 78 -- design px from the card's right edge: the X tucked into the corner, and a gap
local ALL_INSET = 6 -- design px between the pill and the band's top and bottom
local function drawOpenAll(s: Sizes, scale: number)
	local w = window
	if w == nil then
		return
	end
	local tap = w.band:FindFirstChild("OpenAll") :: TextButton?
	local shown = allState ~= "off" and haul == nil
	if tap == nil then
		if not shown then
			return
		end
		local made = Instance.new("TextButton")
		made.Name = "OpenAll"
		made.BackgroundTransparency = 1
		made.AutoButtonColor = false
		made.Text = ""
		made.AnchorPoint = Vector2.new(1, 0.5)
		made.Position = UDim2.new(1, -ALL_RIGHT, 0.5, 0)
		made.ZIndex = 2
		local pill = box("Pill", made)
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.Position = UDim2.fromScale(0.5, 0.5)
		pill.BackgroundTransparency = 0
		pill.BackgroundColor3 = Kit.WHITE
		Kit.corner(pill, UDim.new(0, 14))
		Kit.stroke(pill, 3)
		gradient(pill, GREEN_TOP, GREEN_BOTTOM)
		local row = list(pill, true, 6)
		row.VerticalAlignment = Enum.VerticalAlignment.Center
		local pic = box("Pic", pill, 1)
		Icons.draw(CrateShelfRules.BADGE, pic)
		outlined("Words", pill).LayoutOrder = 2
		Motion.press(made)
		made.Activated:Connect(function()
			if allState ~= "ready" then
				return
			end
			for _, fn in allListeners do
				task.spawn(fn)
			end
		end)
		made.Parent = w.band
		tap = made
	end
	local button = tap :: TextButton
	local changed = button.Visible ~= shown
	button.Visible = shown
	if shown then
		local high = w.band.Size.Y.Offset - 2 * ALL_INSET
		local size = math.min(s.text + 2, high - 8)
		local pill = button:FindFirstChild("Pill") :: Frame
		local pic = pill:FindFirstChild("Pic") :: Frame
		local label = pill:FindFirstChild("Words") :: TextLabel
		local side = high - 8
		-- the room of "Open all" whatever it says, so the pill keeps its size while it waits
		local wordsW = math.ceil(
			TextService:GetTextSize(
				OpenAllRules.WORDS,
				Kit.drawnSize(size),
				Kit.FONT,
				Vector2.new(10000, 1000)
			).X
		) + 12
		label.TextSize = size
		label.Size = UDim2.fromOffset(wordsW, high)
		label.Text = if allState == "wait" then "..." else OpenAllRules.WORDS
		pic.Size = UDim2.fromOffset(side, side)
		pill.Size = UDim2.fromOffset(side + 6 + wordsW + 16, high)
		button.Size =
			UDim2.fromOffset(side + 6 + wordsW + 16, math.max(high, math.ceil(MIN_TAP / scale)))
	end
	if changed or shown then
		MenuFrame.place(w)
	end
end

-- (crateOpenAll) The summary goes and the crates come back as they are now.
local function endHaul()
	if haul == nil then
		return
	end
	haul = nil
	local waiting = heldCards
	heldCards = nil
	if waiting then
		CrateShelf.set(waiting)
	else
		CrateShelf.refresh()
	end
end

-- `ahead` (shelfWhole): draws the cards while the window is still shut, for the open to come.
local function redraw(ahead: boolean)
	local w, holder = window, content
	if w == nil or holder == nil or not (w.layer.Visible or ahead) then
		return
	end
	local scale, short, tiny = Kit.screenScale()
	if LiveFlags.isOn(SHOW_FLAG) then
		-- (shelfShow) the same crates on the same screen: keep the cards already drawn
		local size = w.layer.AbsoluteSize
		local key = table.concat({
			if LiveFlags.isOn(WHOLE_FLAG)
				then CrateShelfRules.cardsKey(cards)
				else tostring(cardsVersion),
			tostring(size.X),
			tostring(size.Y),
			tostring(scale),
			tostring(short),
			tostring(tiny),
			tostring(Comfort.textAdded()),
			tostring(LiveFlags.isOn(TEXT_SIZE_FLAG)),
			tostring(LiveFlags.isOn(MoreBelowRules.FLAG)),
			tostring(LiveFlags.isOn(ROOM_FLAG)),
			tostring(LiveFlags.isOn(ShelfPageRules.FLAG)),
			if haul then `haul{haulCount}` else allState,
		}, " ")
		if
			key == builtKey
			and holder:FindFirstChild(if haul then "Haul" else "Shelf", true) ~= nil
		then
			return
		end
		builtKey = key
	else
		builtKey = nil
	end
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	if tiny then
		-- (issue 2712) a very short screen (a Galaxy A06 held sideways): slimmer lines, pets and gaps, so the three
		-- perk lines fit and the window keeps its bottom on screen
		s.cardBand, s.does, s.tile, s.gap, s.bar = 28, 19, 29, 3, 6
	end
	s.button = math.max(s.button, math.ceil(MIN_TAP / scale))
	if LiveFlags.isOn(TEXT_SIZE_FLAG) then
		-- (textSizeFit, issue 2982) the band grows with the player's Roblox text size: room for the count pill's bigger
		-- words and their outline, its edge clear of the list's top
		local _, pillH = pillSize("x00", s)
		s.cardBand = math.max(s.cardBand, pillH + 6)
	end
	local footed = false -- (cosmeticCrates) the Cosmetic Crate's card is in the row
	local dense = false -- and a card holds more than any did before: 19 pets
	for _, card in cards do
		footed = footed or card.looks ~= nil
		dense = dense or tileCount(card) > 2 * DENSE_ROW
	end
	local side = EDGE + (if LiveFlags.isOn(MoreBelowRules.FLAG) then SIDE_ROOM else 0) -- design px at each side
	local camera = Workspace.CurrentCamera
	-- the layer's width, not the camera's: a notch phone held sideways keeps its sides out of the safe area
	local wide = w.layer.AbsoluteSize.X
	if wide <= 0 then
		wide = if camera then camera.ViewportSize.X else 1280
	end
	local screen = wide / scale
	-- as wide as the cards need, never wider than the screen; the row scrolls sideways past that
	local want = #cards * s.cardW + math.max(#cards - 1, 0) * s.cardGap + 2 * s.pad + 2 * side
	s.width =
		math.min(math.max(want, s.cardW + 2 * s.pad + 2 * side), s.width, screen - SCREEN_MARGIN)
	local _, phone = Window.phoneWidth(w, s.width)
	if phone then
		s.width = math.max(s.width, math.floor((screen - SCREEN_MARGIN) * PHONE_SHARE)) -- (phoneFill)
	end
	-- (issue 2712) the cards narrow a little so every one fits the window where it can: a card cut at the window's
	-- edge looked broken on a phone held sideways. Where they cannot all fit they keep their size and the row scrolls
	-- under a clear bar.
	local n = math.max(#cards, 1)
	local inside = s.width - 2 * s.pad - 2 * side
	local fitW = math.floor((inside - (n - 1) * s.cardGap) / n)
	if fitW < s.minCard and n > 1 then
		-- (issue 2838) a row only a little too wide closes its gaps before it scrolls: a row that scrolls by a few px
		-- leaves the last card (the Royal Crate on an iPhone 14) flush on the window's edge, its outline cut, and an
		-- uneven margin each side
		local gap = math.floor((inside - n * s.minCard) / (n - 1))
		if gap >= GAP_MIN and gap < s.cardGap then
			s.cardGap = gap
			fitW = math.floor((inside - (n - 1) * gap) / n)
		end
	end
	if fitW < s.cardW and fitW >= s.minCard then
		s.cardW = fitW
	elseif phone and fitW > s.cardW then
		-- (phoneFill) one or two crates: the cards fill the wider window, and a line holds as many pets as fit
		s.cardW = fitW
		s.perRow =
			math.max(PER_ROW, math.floor((s.cardW - 2 * s.pad + s.tileGap) / (s.tile + s.tileGap)))
	end
	want = #cards * s.cardW + math.max(#cards - 1, 0) * s.cardGap + 2 * s.pad + 2 * side
	-- (shelfPages) a row that does not all fit: whole cards between the side arrows, the window wider by the arrows'
	-- own room where the screen has it
	local page: ShelfPageRules.Row? = nil
	local arrowW = math.max(PAGE_W, math.ceil(MIN_TAP / scale))
	if want > s.width and LiveFlags.isOn(ShelfPageRules.FLAG) then
		local gutters = 2 * (arrowW + SidePager.LINE + PAGE_CLEAR)
		s.width = math.min(s.width + gutters, math.floor(screen - SCREEN_MARGIN))
		side = PAGE_EDGE
		local found = ShelfPageRules.row(
			n,
			s.width - 2 * s.pad - gutters,
			side,
			s.cardGap,
			leastCard(s),
			s.cardW,
			phone
		)
		s.cardW = found.cardW
		s.width = found.view + gutters + 2 * s.pad
		s.bar = 0 -- the arrows say there is more
		want = n * s.cardW + (n - 1) * s.cardGap + 2 * s.pad + 2 * side
		page = found
	end
	if (footed or dense) and short then
		-- (cosmeticCrates) more pets on a line, each as big as the card's width lets it
		s.perRow = math.max(s.perRow, DENSE_ROW)
		s.tile = math.min(
			s.tile,
			math.floor((s.cardW - 2 * s.pad - (s.perRow - 1) * s.tileGap) / s.perRow)
		)
	end
	Window.fit(w, s.width, s.band, s.title, s.badge)
	local before = if pager then holder:FindFirstChild("Shelf", true) else nil
	local wasAt = if before then (before :: ScrollingFrame).CanvasPosition else nil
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
	local most, lines = 1, 2
	local inner = 0 -- (cosmeticCrates) the most a card's top and its tiles take together
	for _, card in cards do
		local rows = math.ceil(tileCount(card) / s.perRow)
		most = math.max(most, rows)
		lines = math.max(lines, lineCount(card))
		inner = math.max(
			inner,
			topHeight(s, lineCount(card)) + math.max(1, rows) * (s.tile + s.tileGap) - s.tileGap
		)
	end
	if not footed then
		inner = topHeight(s, lines) + most * s.tile + (most - 1) * s.tileGap
	end
	local height = s.cardBand + inner + s.button + 5 * s.gap + 4
	drawOpenAll(s, scale)
	local got = haul
	if got then
		-- (crateOpenAll) the summary at the cards' own size
		pager = nil
		table.clear(cardFrames)
		local panel, nice = CrateHaul.draw(
			holder,
			got,
			s.width - 2 * s.pad,
			height + 2 * EDGE + s.bar + 2,
			w.scale.Scale,
			endHaul
		)
		if haulPopped ~= haulCount then
			haulPopped = haulCount
			Motion.popIn(panel)
			if GuiService.SelectedObject ~= nil then
				GuiService.SelectedObject = nice -- a controller in use: on Nice!
			end
		end
		return
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Shelf"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	-- a clear bar under the cards when they scroll, so a child sees there is more to the right
	scroll.ScrollBarThickness = s.bar
	scroll.ScrollBarImageColor3 = Kit.INK
	scroll.ScrollBarImageTransparency = 0.35
	scroll.ScrollingDirection = Enum.ScrollingDirection.X
	-- (issue 2861) the canvas and the row's place are set here, not left to AutomaticCanvasSize and a centred list: in
	-- Studio the Royal Crate, last in a row that fit, still sat 0 to 5 px from the window's right edge with 27 px on its
	-- left. A row that fits is centred by its own left room; one that does not starts at the side room and its canvas
	-- holds the side room after the last card too (edgeRoom), so the last card keeps its room scrolled to the end.
	local inside = s.width - 2 * s.pad
	local cardsW = want - 2 * s.pad - 2 * side -- the cards and the gaps between them
	local fitsRow = page == nil and want <= s.width
	local lead = if fitsRow then math.floor((inside - cardsW) / 2) else side
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
	scroll.CanvasSize = UDim2.fromOffset(if fitsRow then inside else cardsW + 2 * side, 0)
	scroll.Size = UDim2.new(1, 0, 0, height + 2 * EDGE + s.bar + 2)
	local pageRow: Frame? = nil
	if page then
		-- (shelfPages) the row keeps its set height and its holder follows it, so the window can still size it
		local around = box("ShelfRow", holder)
		around.Size = UDim2.fromScale(1, 0)
		around.AutomaticSize = Enum.AutomaticSize.Y
		scroll.AnchorPoint = Vector2.new(0.5, 0)
		scroll.Position = UDim2.fromScale(0.5, 0)
		scroll.Size = UDim2.fromOffset(page.view, scroll.Size.Y.Offset)
		scroll.ElasticBehavior = Enum.ElasticBehavior.Never
		scroll.Parent = around
		pageRow = around
	else
		scroll.Parent = holder
	end
	local row = list(scroll, true, s.cardGap)
	row.HorizontalAlignment = Enum.HorizontalAlignment.Left
	row.VerticalAlignment = Enum.VerticalAlignment.Top
	local inset = Instance.new("UIPadding")
	inset.PaddingTop, inset.PaddingBottom = UDim.new(0, EDGE), UDim.new(0, EDGE)
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, lead), UDim.new(0, side)
	inset.Parent = scroll
	pager = nil
	table.clear(cardFrames)
	for index, card in cards do
		table.insert(cardFrames, drawCard(card, s, scroll, index, height, footed))
	end
	if page and pageRow then
		if wasAt then
			scroll.CanvasPosition = wasAt
		end
		pager = SidePager.build(
			scroll,
			pageRow,
			table.clone(cardFrames),
			{ width = arrowW, height = PAGE_H, page = page.page, side = side }
		)
	end
end

-- `kind`: (firstWalls) that card alone; nil: the first held pet crate.
function CrateShelf.spot(kind: string?): GuiObject?
	local w = window
	if w == nil or not w.layer.Visible or not LiveFlags.isOn(ShelfPageRules.FLAG) then
		return nil
	end
	local arrows = pager
	local out: number? = nil -- the first held crate out of view
	for index, card in cards do
		local f: GuiObject? = cardFrames[index]
		local other = if kind then card.kind ~= kind else card.decor ~= nil or card.looks ~= nil
		if card.count <= 0 or other or f == nil then
			continue -- (decorCrates, cosmeticCrates) no pet crate: the goal does not count it
		end
		if arrows == nil or arrows.sees(index) then
			return f:FindFirstChild("Open", true) :: GuiObject?
		end
		out = out or index
	end
	return if arrows and out then arrows.toward(out) else nil
end

function CrateShelf.refresh()
	redraw(false)
end

local petsLayer: GuiObject? = nil -- the Pets window's layer (warmWith)
local aheadSoon = false

-- (shelfWhole) Draws the cards while the Pets window is open and this one is not, a moment later and once for a burst
-- of changes, so the tap only has to show them.
local function drawAhead()
	if aheadSoon or not (LiveFlags.isOn(WHOLE_FLAG) and LiveFlags.isOn(SHOW_FLAG)) then
		return
	end
	aheadSoon = true
	task.delay(AHEAD_WAIT, function()
		aheadSoon = false
		local pets, w = petsLayer, window
		if pets and pets.Visible and w and not w.layer.Visible and #cards > 0 then
			redraw(true)
		end
	end)
end

local openAsk = 0 -- (shelfWhole) counts taps, so only the newest one opens the window

-- (shelfWhole) Calls `open` at once when the cards' pictures are ready to draw, else as soon as they are, OPEN_WAIT at
-- most. The Pets window shut in between calls it off: the player went elsewhere.
function CrateShelf.whenReady(open: () -> ())
	openAsk += 1
	local pets = petsLayer
	if not LiveFlags.isOn(WHOLE_FLAG) or pets == nil or not pets.Visible or allWarm() then
		open()
		return
	end
	local ask = openAsk
	local started = os.clock()
	task.spawn(function()
		while not allWarm() and os.clock() - started < OPEN_WAIT do
			task.wait()
			if ask ~= openAsk or not pets.Visible then
				return
			end
		end
		open()
	end)
end

function CrateShelf.set(new: { CrateShelfRules.Card })
	if haul ~= nil then
		heldCards = new -- (crateOpenAll) they show once the summary goes
		return
	end
	cards = new
	cardsVersion += 1
	CrateShelf.refresh()
	local pets = petsLayer
	if pets and pets.Visible then
		drawAhead()
	end
	local check = warmCheck
	if check then
		check()
	end
end

-- (shelfReady) Keeps the cards' pictures ready to draw while the Pets window (`pets`, the one way in) or this window is
-- open; drops them once both are shut. Does nothing with the switch off.
function CrateShelf.warmWith(pets: GuiObject)
	petsLayer = pets
	local shutCount = 0 -- (shelfWhole) counts checks, so an old KEEP_WARM timer never drops a newer open's pictures
	local function check()
		shutCount += 1
		if not LiveFlags.isOn(READY_FLAG) then
			if warmLayer ~= nil then
				warmStop()
			end
			return
		end
		local w = window
		if #cards > 0 and (pets.Visible or (w ~= nil and w.layer.Visible)) then
			warmStart()
		elseif LiveFlags.isOn(WHOLE_FLAG) then
			if warmLayer ~= nil then
				local shut = shutCount
				task.delay(KEEP_WARM, function()
					if shut == shutCount then
						warmStop()
					end
				end)
			end
		else
			warmStop()
		end
	end
	warmCheck = check
	pets:GetPropertyChangedSignal("Visible"):Connect(function()
		check()
		if pets.Visible then
			drawAhead()
		end
	end)
	local w = window
	if w then
		w.layer:GetPropertyChangedSignal("Visible"):Connect(check)
	end
end

function CrateShelf.onOpen(fn: (kind: string) -> ())
	table.insert(openListeners, fn)
end

function CrateShelf.setOpenAll(state: AllState)
	if allState ~= state then
		allState = state
		CrateShelf.refresh()
	end
end

function CrateShelf.onOpenAll(fn: () -> ())
	table.insert(allListeners, fn)
end

function CrateShelf.showHaul(new: OpenAllRules.Haul): boolean
	local w = window
	if w == nil or not w.layer.Visible then
		return false
	end
	haul = new
	haulCount += 1
	CrateShelf.refresh()
	return true
end

function CrateShelf.onOdds(fn: (kind: string) -> ())
	table.insert(oddsListeners, fn)
end

function CrateShelf.onShut(fn: () -> ())
	table.insert(shutListeners, fn)
end

function CrateShelf.build(root: Instance): Frame
	local w = Window.new(CrateShelfRules.WINDOW, CrateShelfRules.TITLE, CrateShelfRules.BADGE, root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if not w.layer.Visible then
			endHaul() -- (crateOpenAll) a reopened window shows the crates
		end
		CrateShelf.refresh()
		if w.layer.Visible and LiveFlags.isOn(CrateShelfRules.HELD_FLAG) then
			local shelf = w.body:FindFirstChild("Shelf", true)
			if shelf then
				(shelf :: ScrollingFrame).CanvasPosition = Vector2.zero
			end
		end
		if pager then
			pager.paint()
		end
		if w.layer.Visible and LiveFlags.isOn(SHOW_FLAG) then
			fadeInCold() -- (shelfShow) the cards at once, a picture still coming down fades in, never a blank body
		elseif w.layer.Visible and LiveFlags.isOn(READY_FLAG) then
			holdUntilReady() -- (shelfReady) the body shows whole, never its pictures one by one
		end
		if not w.layer.Visible then
			for _, fn in shutListeners do
				task.spawn(fn)
			end
		end
	end)
	local holder = box("Crates", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	list(holder, false, 8)
	content = holder
	Window.onTextSize(w.layer, CrateShelf.refresh)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(CrateShelf.refresh)
	end
	return w.layer
end

return CrateShelf
