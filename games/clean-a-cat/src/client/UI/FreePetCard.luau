--!strict
-- FreePetCard (issue 3599, switch freePetCard): the free pet card's body as two big gift cards side by side, drawn in
-- the Gift window's body in place of GiftCard's rows while FreePetViewRules.on. Each card has its picture filling the
-- top (the gift crate, or the good crate), its number, a coins chip, a lock or a tick on the picture, its name and a
-- line (what it is, or the answer to the last press), the pets that can come out with their chances or the playtime
-- bar, and its own button or a pill saying why it waits. The picture takes whatever height the screen leaves, so the
-- window fills a phone without scrolling. Built once; a draw only changes what changed, so nothing flashes or moves
-- while the window is open.
--
--   FreePetCard.build(parent, hooks)   makes the body (hidden) and returns it
--   FreePetCard.draw(state, width, scale, short, tiny)   draws GiftViewRules' state at `width` design px
--   FreePetCard.hide()                 collapses the body (the old card shows)
--
-- UI never fires remotes: a press calls `hooks.claim()` (GiftCard's claim: the join prompt, then the server checks the
-- group) or `hooks.step(key)` (the playtime gift's "playClaim"), which GiftCardController answers.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FreePetViewRules = require(Shared:WaitForChild("FreePetViewRules"))
local GiftViewRules = require(Shared:WaitForChild("GiftViewRules"))
local GroupCratesRules = require(Shared:WaitForChild("GroupCratesRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local FreePetCard = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BLUE_TOP, BLUE_BOTTOM = Color3.fromHex("8FD8FF"), Color3.fromHex("4FB3F0")
local WAIT_TOP, WAIT_BOTTOM = Color3.fromHex("FFF3E6"), Color3.fromHex("F4E2D2")
local PIC_TOP = { group = Color3.fromHex("E9F9F1"), play = Color3.fromHex("FFF1D6") }
local DONE_TOP = Color3.fromHex("E3F7E9")
local BAR_FILL = Color3.fromHex("FF8FB8")
local NUMBER_FILL = Color3.fromHex("FF7FAE")
local CHIP_FILL, CHIP_EDGE = Color3.fromHex("FFF4C9"), Color3.fromHex("E8B23A")
local MIN_TAP = 44 -- real px
local TOP_BAR = 58 -- real px: Roblox's top bar, when GuiService cannot say
local ROOM_SLACK = 14 -- design px kept clear under the window
local MIN_PIC = 64 -- design px: the picture never smaller

export type Hooks = { claim: () -> (), step: (key: string) -> () }

-- Sizes in design px: full, then a short screen (a phone held sideways), then a very short one (Kit.screenScale).
local SIZES = {
	full = {
		width = 860,
		band = 72,
		title = 34,
		badge = 96,
		pad = 18,
		gap = 16,
		cardPad = 12,
		listGap = 6,
		pic = 210,
		number = 22,
		mark = 44,
		name = 28,
		line = 19,
		face = 50,
		faceGap = 6,
		pct = 19,
		bar = 36,
		barText = 20,
		action = 62,
		actionText = 26,
		pillIcon = 32,
		footer = 19,
		chip = 22,
	},
	short = {
		width = 760,
		band = 56,
		title = 28,
		badge = 80,
		pad = 10,
		gap = 10,
		cardPad = 8,
		listGap = 4,
		pic = 150,
		number = 19,
		mark = 36,
		name = 24,
		line = 19,
		face = 44,
		faceGap = 4,
		pct = 19,
		bar = 30,
		barText = 19,
		action = 50,
		actionText = 22,
		pillIcon = 28,
		footer = 19,
		chip = 19,
	},
}
type Sizes = typeof(SIZES.full)

type Chip = { box: Frame, pic: Frame, text: TextLabel }

type CardParts = {
	card: Frame,
	edge: UIStroke,
	tint: UIGradient,
	pad: UIPadding,
	list: UIListLayout,
	picBox: Frame,
	picTint: UIGradient,
	pic: Frame,
	number: TextLabel,
	numberPill: Frame,
	coins: Chip,
	boost: Chip,
	mark: Frame,
	name: TextLabel,
	line: TextLabel,
	middle: Frame,
	faces: Frame,
	faceList: UIListLayout,
	barBox: Frame,
	bar: Frame,
	fill: Frame,
	count: TextLabel,
	slot: Frame,
	button: TextButton?,
	buttonStyle: string?,
	pill: Frame,
	pillTint: UIGradient,
	pillEdge: UIStroke,
	pillIcon: Frame,
	pillText: TextLabel,
	-- what is drawn now, so a draw only changes what changed (no image made again, no flash)
	drawn: { [string]: string },
	actionKey: string?,
}

type Parts = {
	root: Frame,
	rootList: UIListLayout,
	row: Frame,
	rowList: UIListLayout,
	cards: { CardParts },
	footer: Frame,
	footerIcon: Frame,
	footerText: TextLabel,
}

local parts: Parts? = nil
local hooks: Hooks? = nil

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
	Kit.minText(label)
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

-- Draws icon `name` into `holder` only when it is not already drawn there (faded or not).
local function icon(card: CardParts, slot: string, holder: Frame, name: string, faded: boolean)
	local want = `{name}:{faded}`
	if card.drawn[slot] == want then
		return
	end
	card.drawn[slot] = want
	Icons.draw(name, holder, faded)
end

-- A small pill on the picture with an icon and a few words.
local function buildChip(name: string, parent: Instance, picture: string): Chip
	local box = frame(name, parent)
	box.BackgroundTransparency = 0
	box.BackgroundColor3 = CHIP_FILL
	box.ZIndex = 2
	Kit.corner(box, UDim.new(0.5, 0))
	local edge = Kit.stroke(box, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = CHIP_EDGE
	local row = list(box, true, 4)
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local pic = frame("Coin", box)
	pic.LayoutOrder = 1
	pic.ZIndex = 3
	Icons.draw(picture, pic)
	local text = words("Amount", box, 19)
	text.LayoutOrder = 2
	text.TextColor3 = Kit.GOLD_INK
	text.AutomaticSize = Enum.AutomaticSize.X
	text.ZIndex = 3
	return { box = box, pic = pic, text = text }
end

local function drawChip(chip: Chip, text: string?, size: number, position: UDim2)
	chip.box.Visible = text ~= nil
	if text == nil then
		return
	end
	chip.box.Position = position
	chip.pic.Size = UDim2.fromOffset(size + 2, size + 2)
	chip.text.TextSize = size
	chip.text.Size = UDim2.fromOffset(0, size + 4)
	chip.text.Text = text
	local wide = math.ceil((#text + 0.5) * size * 0.62)
	chip.box.Size = UDim2.fromOffset(size + 2 + 4 + wide + 20, size + 12)
end

local function buildCard(parent: Frame, order: number): CardParts
	local card = frame(`Gift{order}`, parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 18))
	local edge = Kit.stroke(card, 3)
	edge.Color = Kit.line()
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(Kit.WHITE, Kit.WHITE)
	tint.Parent = card
	local pad = Instance.new("UIPadding")
	pad.Parent = card
	local cardList = list(card, false, 4)
	cardList.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- the picture, filling the card's top
	local picBox = frame("PicBox", card)
	picBox.LayoutOrder = 1
	picBox.BackgroundTransparency = 0
	picBox.BackgroundColor3 = Kit.WHITE
	Kit.corner(picBox, UDim.new(0, 14))
	local picTint = Instance.new("UIGradient")
	picTint.Rotation = 90
	picTint.Parent = picBox
	local pic = frame("Pic", picBox)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	-- its number, top left
	local numberPill = frame("Number", picBox)
	numberPill.BackgroundTransparency = 0
	numberPill.BackgroundColor3 = NUMBER_FILL
	numberPill.Position = UDim2.fromOffset(6, 6)
	numberPill.ZIndex = 2
	Kit.corner(numberPill, UDim.new(0.5, 0))
	Kit.stroke(numberPill, 3)
	local number = Kit.outlined("Text", numberPill)
	number.AutomaticSize = Enum.AutomaticSize.None
	number.Size = UDim2.fromScale(1, 1)
	number.ZIndex = 3
	-- the coins chip, top right
	local coins = buildChip("Coins", picBox, "Coins")
	coins.box.AnchorPoint = Vector2.new(1, 0)
	-- (groupCrates, issue 4511) the 2x coins chip, bottom right
	local boost = buildChip("Boost", picBox, "Coins")
	boost.box.AnchorPoint = Vector2.new(1, 1)
	-- a lock (waiting) or a tick (taken), bottom right
	local mark = frame("Mark", picBox)
	mark.AnchorPoint = Vector2.new(1, 1)
	mark.ZIndex = 2

	local name = words("Name", card, 28)
	name.LayoutOrder = 2
	local line = words("Line", card, 19)
	line.LayoutOrder = 3
	line.FontFace = Kit.BODY_FACE
	line.TextColor3 = Kit.INK_SOFT

	-- the pets that can come out, or the playtime bar
	local middle = frame("Middle", card)
	middle.LayoutOrder = 4
	local faces = frame("Faces", middle)
	faces.Size = UDim2.fromScale(1, 1)
	local faceList = list(faces, true, 6)
	faceList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	faceList.VerticalAlignment = Enum.VerticalAlignment.Center
	local barBox = frame("Play", middle)
	barBox.Size = UDim2.fromScale(1, 1)
	local bar = frame("Bar", barBox)
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale(0.5, 0.5)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = Kit.WHITE
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2)
	local fill = frame("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = BAR_FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	local count = Kit.outlined("Count", bar)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromScale(0.5, 0.5)
	count.ZIndex = 2

	-- the button, or the pill in its place
	local slot = frame("Action", card)
	slot.LayoutOrder = 5
	local pill = frame("Pill", slot)
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = Kit.WHITE
	Kit.corner(pill, UDim.new(0, 16))
	local pillEdge = Kit.stroke(pill, 3)
	pillEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pillTint = Instance.new("UIGradient")
	pillTint.Rotation = 90
	pillTint.Parent = pill
	local pillList = list(pill, true, 8)
	pillList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pillList.VerticalAlignment = Enum.VerticalAlignment.Center
	local pillIcon = frame("Pic", pill)
	pillIcon.LayoutOrder = 1
	local pillText = words("Text", pill, 22)
	pillText.LayoutOrder = 2
	pillText.AutomaticSize = Enum.AutomaticSize.X

	return {
		card = card,
		edge = edge,
		tint = tint,
		pad = pad,
		list = cardList,
		picBox = picBox,
		picTint = picTint,
		pic = pic,
		number = number,
		numberPill = numberPill,
		coins = coins,
		boost = boost,
		mark = mark,
		name = name,
		line = line,
		middle = middle,
		faces = faces,
		faceList = faceList,
		barBox = barBox,
		bar = bar,
		fill = fill,
		count = count,
		slot = slot,
		button = nil,
		buttonStyle = nil,
		pill = pill,
		pillTint = pillTint,
		pillEdge = pillEdge,
		pillIcon = pillIcon,
		pillText = pillText,
		drawn = {},
		actionKey = nil,
	}
end

local function press(card: CardParts)
	local h = hooks
	local key = card.actionKey
	if h == nil or key == nil then
		return
	end
	if key == "claim" then
		h.claim()
	else
		h.step(key)
	end
end

-- The faces of the pets that can come out, each with its chance under it; made again only when the list changes.
local function drawFaces(card: CardParts, gift: FreePetViewRules.Gift, s: Sizes, inner: number)
	local pets: { FreePetViewRules.Odds } = gift.pets or {}
	local count = #pets
	local face = s.face
	if count > 0 then
		face = math.min(s.face, math.floor((inner - (count - 1) * s.faceGap) / count))
	end
	local keys = {}
	for _, odds in pets do
		table.insert(keys, `{odds.pet}={odds.percent}`)
	end
	local want = `{table.concat(keys, ",")}@{face}`
	card.faceList.Padding = UDim.new(0, s.faceGap)
	if card.drawn.faces == want then
		return
	end
	card.drawn.faces = want
	for _, child in card.faces:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for index, odds in pets do
		local holder = frame(odds.pet, card.faces)
		holder.LayoutOrder = index
		holder.Size = UDim2.fromOffset(face, face + s.pct + 2)
		local circle = frame("Face", holder)
		circle.Size = UDim2.fromOffset(face, face)
		local tile = Portraits.drawPet(odds.pet, odds.rarity, circle)
		local ring = Kit.stroke(tile, 3)
		ring.Color = Kit.RARITY[odds.rarity] or Kit.INK
		local pct = words("Chance", holder, s.pct)
		pct.Position = UDim2.fromOffset(-6, face + 1)
		pct.Size = UDim2.new(1, 12, 0, s.pct + 1)
		pct.TextColor3 = (Kit.RARITY[odds.rarity] or Kit.INK):Lerp(Kit.INK, 0.5)
		pct.Text = `{odds.percent}%`
		Kit.shrinkToFit(pct, s.pct)
	end
end

local function drawAction(card: CardParts, gift: FreePetViewRules.Gift, s: Sizes, actionH: number)
	local action = gift.action
	card.actionKey = if action then action.key else nil
	if action then
		local style = action.style
		local button = card.button
		if button == nil or card.buttonStyle ~= style then
			if button then
				button:Destroy()
			end
			local top, bottom = GREEN_TOP, GREEN_BOTTOM
			if style == "join" then
				top, bottom = BLUE_TOP, BLUE_BOTTOM
			end
			local made = Window.button("Button", "", card.slot, top, bottom)
			made.AnchorPoint = Vector2.new(0.5, 0.5)
			made.Position = UDim2.fromScale(0.5, 0.5)
			made.Activated:Connect(function()
				press(card)
			end)
			card.button = made
			card.buttonStyle = style
			button = made
		end
		local b = button :: TextButton
		b.Visible = true
		b.Size = UDim2.new(1, -4, 0, actionH - 4) -- its 4 px outline inside the card's padding
		b.TextSize = s.actionText
		b.Text = PlainWordsRules.wordsNow(action.text)
		card.pill.Visible = false
		return
	end
	if card.button then
		(card.button :: TextButton).Visible = false
	end
	card.pill.Visible = true
	local done = gift.done
	card.pillTint.Color = if done
		then ColorSequence.new(DONE_TOP, Kit.WHITE)
		else ColorSequence.new(WAIT_TOP, WAIT_BOTTOM)
	card.pillEdge.Color = if done then Kit.tick() else Kit.line()
	local side = math.min(s.pillIcon, actionH - 10)
	card.pillIcon.Size = UDim2.fromOffset(side, side)
	local pillIcon = gift.pillIcon
	card.pillIcon.Visible = pillIcon ~= nil
	if pillIcon then
		icon(card, "pill", card.pillIcon, pillIcon, false)
	end
	card.pillText.TextSize = s.actionText
	card.pillText.Size = UDim2.fromOffset(0, actionH - 8)
	card.pillText.TextColor3 = if done then Kit.tick() else Kit.INK_SOFT
	card.pillText.Text = PlainWordsRules.wordsNow(gift.pill or "")
end

local function middleHeight(s: Sizes): number
	return s.face + s.pct + 3
end

local function actionHeight(s: Sizes, scale: number): number
	return math.max(s.action, math.ceil(MIN_TAP / scale) + 4)
end

local function drawCard(
	card: CardParts,
	gift: FreePetViewRules.Gift,
	s: Sizes,
	cardW: number,
	scale: number,
	picH: number
)
	card.card.Visible = true
	card.card.Size = UDim2.fromOffset(cardW, 0)
	card.card.AutomaticSize = Enum.AutomaticSize.Y
	local pad = UDim.new(0, s.cardPad)
	card.pad.PaddingLeft, card.pad.PaddingRight, card.pad.PaddingTop, card.pad.PaddingBottom =
		pad, pad, pad, pad
	card.list.Padding = UDim.new(0, s.listGap)
	card.edge.Color = if gift.done then Kit.tick() else Kit.line()
	card.tint.Color = if gift.done
		then ColorSequence.new(DONE_TOP, Kit.WHITE)
		else ColorSequence.new(Kit.WHITE, Kit.WHITE)
	local inner = cardW - 2 * s.cardPad

	-- the picture
	card.picBox.Size = UDim2.new(1, 0, 0, picH)
	local top = PIC_TOP[gift.key] or Kit.WHITE
	card.picTint.Color = ColorSequence.new(if gift.done then DONE_TOP else top, Kit.WHITE)
	card.pic.Size = UDim2.fromOffset(picH - 8, picH - 8)
	icon(card, "pic", card.pic, gift.icon, gift.locked)
	local numberH = s.number + 10
	-- a little wider than tall: a round pill left the outlined digit 0.7 px over its rim at fire7dev (UI gate pillfit)
	-- (groupCrates) or how many crates come, "x3"
	local times = gift.times
	card.numberPill.Size = UDim2.fromOffset(numberH + (if times then s.number else 8), numberH)
	card.number.TextSize = s.number
	Kit.keepSmall(card.number, s.number) -- (bigTextTrue, issue 4512) in the pill sized for it
	card.number.Text = if times then `x{times}` else tostring(gift.number)
	-- (freePetSolo, issue 3800; Derek 2026-12-21: "not sure what the 1/2 are ... remove it not needed") no step number
	card.numberPill.Visible = times ~= nil or not LiveFlags.isOn(FreePetViewRules.SOLO_FLAG)
	local coins, boost = gift.coins, gift.boost
	drawChip(card.coins, if coins then `+{coins}` else nil, s.chip, UDim2.new(1, -6, 0, 6))
	drawChip(card.boost, if boost then `2x {boost} min` else nil, s.chip, UDim2.new(1, -6, 1, -6))
	local markIcon = if gift.done then "Check" elseif gift.locked then "Lock" else nil
	card.mark.Visible = markIcon ~= nil
	card.mark.Size = UDim2.fromOffset(s.mark, s.mark)
	card.mark.Position = UDim2.new(1, -6, 1, -6)
	if markIcon then
		icon(card, "mark", card.mark, markIcon, false)
	end

	-- its name and line
	card.name.TextSize = s.name
	card.name.Size = UDim2.new(1, 0, 0, s.name + 4)
	card.name.Text = gift.name
	Kit.shrinkToFit(card.name, s.name)
	card.line.TextSize = s.line
	card.line.Size = UDim2.new(1, 0, 0, s.line + 2)
	card.line.Text = DeviceWords.say(PlainWordsRules.now(gift.line)) -- "tap" reads click or press on those devices
	Kit.shrinkToFit(card.line, s.line)

	-- the pets, or the bar
	local middleH = middleHeight(s)
	card.middle.Size = UDim2.new(1, 0, 0, middleH)
	card.faces.Visible = gift.pets ~= nil
	card.barBox.Visible = gift.bar ~= nil
	if gift.pets then
		drawFaces(card, gift, s, inner)
	end
	local bar = gift.bar
	if bar then
		card.bar.Size = UDim2.new(1, -8, 0, s.bar)
		RoundFill.set(card.fill, bar.fill) -- (barRound) inside the round ends
		card.fill.Visible = bar.fill > 0
		card.count.TextSize = s.barText
		card.count.Text = bar.text
	end

	-- the button, or the pill in its place
	local actionH = actionHeight(s, scale)
	card.slot.Size = UDim2.new(1, 0, 0, actionH)
	drawAction(card, gift, s, actionH)
end

-- The picture's height: what the screen's height leaves once everything else in the window is placed (the band, the
-- body's padding, each card's name, line, pets or bar and button, the footer), between MIN_PIC and the size's own.
local function pictureHeight(s: Sizes, scale: number, band: number, footer: boolean): number
	local camera = Workspace.CurrentCamera
	local viewY = if camera then camera.ViewportSize.Y else 720
	local ok, inset = pcall(function(): Vector2
		return (GuiService:GetGuiInset())
	end)
	local top = if ok and typeof(inset) == "Vector2" and inset.Y > 0 then inset.Y else TOP_BAR
	local room = (viewY - top) / scale - ROOM_SLACK
	local fixed = band
		+ 2 * s.pad
		+ 2 * s.cardPad
		+ 4 * s.listGap
		+ (s.name + 4)
		+ (s.line + 2)
		+ middleHeight(s)
		+ actionHeight(s, scale)
		+ (if footer then 8 + s.footer + 6 else 0)
	return math.floor(math.clamp(room - fixed, MIN_PIC, s.pic))
end

function FreePetCard.build(parent: Instance, given: Hooks): Frame
	hooks = given
	local root = frame("FreePet", parent)
	root.Size = UDim2.fromScale(1, 0)
	root.Visible = false
	local rootList = list(root, false, 8)
	rootList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local row = frame("Gifts", root)
	row.LayoutOrder = 1
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	local rowList = list(row, true, 16)
	rowList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local cards = { buildCard(row, 1), buildCard(row, 2) }
	local footer = frame("Footer", root)
	footer.LayoutOrder = 2
	footer.Size = UDim2.fromScale(1, 0)
	local footerList = list(footer, true, 8)
	footerList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	footerList.VerticalAlignment = Enum.VerticalAlignment.Center
	local footerIcon = frame("Icon", footer)
	footerIcon.LayoutOrder = 1
	Icons.draw("Heart", footerIcon)
	local footerText = words("Text", footer, 19)
	footerText.LayoutOrder = 2
	footerText.FontFace = Kit.BODY_FACE
	footerText.TextColor3 = Kit.INK_SOFT
	footerText.AutomaticSize = Enum.AutomaticSize.X
	parts = {
		root = root,
		rootList = rootList,
		row = row,
		rowList = rowList,
		cards = cards,
		footer = footer,
		footerIcon = footerIcon,
		footerText = footerText,
	}
	return root
end

-- The window's sizes for this screen, for GiftCard's Window.fit.
function FreePetCard.sizes(short: boolean): Sizes
	return if short then SIZES.short else SIZES.full
end

function FreePetCard.draw(
	state: GiftViewRules.State,
	width: number,
	scale: number,
	short: boolean,
	tiny: boolean,
	fill: number?
): number
	local p = parts
	if p == nil then
		return 0
	end
	local s = FreePetCard.sizes(short)
	-- the shortest screens (a small Android phone) leave the like ask out, for a bigger picture
	local gifts = FreePetViewRules.gifts(state, LiveFlags.isOn)
	local footerText = FreePetViewRules.footer(
		gifts,
		LiveFlags.isOn(FreePetViewRules.SOLO_FLAG),
		GroupCratesRules.on(LiveFlags.isOn)
	)
	-- (freePetSolo) no line at all while it has nothing to say
	local footer = not tiny and footerText ~= ""
	local picH = pictureHeight(s, scale, if tiny then math.min(s.band, 46) else s.band, footer)
	local shown = #gifts
	local cardW = if shown > 1 then math.floor((width - s.gap) / 2) else math.floor(width * 0.6)
	-- (roomFill, issue 3646) room the tab group's frame leaves under the cards goes to the pictures, up to square
	local grow = math.floor(math.max(0, math.min(fill or 0, cardW - 2 * s.cardPad - picH)))
	picH += grow
	p.root.Visible = true
	p.root.AutomaticSize = Enum.AutomaticSize.Y
	p.rowList.Padding = UDim.new(0, s.gap)
	for index, card in p.cards do
		local gift = gifts[index]
		if gift then
			drawCard(card, gift, s, cardW, scale, picH)
		else
			card.card.Visible = false
		end
	end
	p.footer.Visible = footer
	p.footer.Size = UDim2.new(1, 0, 0, s.footer + 6)
	p.footerIcon.Size = UDim2.fromOffset(s.footer + 4, s.footer + 4)
	p.footerText.TextSize = s.footer
	p.footerText.Size = UDim2.fromOffset(0, s.footer + 6)
	p.footerText.Text = footerText
	return grow
end

function FreePetCard.hide()
	local p = parts
	if p == nil then
		return
	end
	p.root.Visible = false
	p.root.AutomaticSize = Enum.AutomaticSize.None
	p.root.Size = UDim2.fromScale(1, 0)
end

-- The window's title while the card shows.
function FreePetCard.title(): string
	return FreePetViewRules.TITLE
end

return FreePetCard
