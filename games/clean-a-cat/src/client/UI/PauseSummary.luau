--!strict
-- PauseSummary: the full screen summary behind Roblox's Escape menu (issue 2539, switch pauseSummary, off by
-- default). An opaque soft backdrop over the whole screen, the top bar strip included (IgnoreGuiInset, no safe area
-- insets), drawn over every ScreenGui of ours so no HUD piece shows through (the HUD itself stays enabled, issue 2651). Two
-- cards sit in the strips beside Roblox's menu (PauseSummaryRules.sideWidth): "This visit" with the coins added this
-- visit, and "Next time" with PauseSummaryRules' rows, each a picture first. With no room beside the menu (phones,
-- issue 2721: only the blank backdrop showed there) the same things go in the strips Roblox's centred leave prompt
-- keeps clear: a "This visit" coin pill along the top, under the top bar, and one picture chip per row along the
-- bottom, both clear of a notch. Nothing here is pressable, and it never opens anything by itself.
--
--   PauseSummary.build(playerGui, hud)    makes its ScreenGui once, hidden
--   PauseSummary.set(visit, rows)         this visit's "+284" (nil leaves the card out) and the Next time rows
--   PauseSummary.setPlain(on)             (leaveSell) only the backdrop; UI/LeaveSell draws the hooks over it
--   PauseSummary.setShown(on)             shows it at once, hides it at once (no fade: Derek, 2026-12-09)
local GuiService = game:GetService("GuiService")

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PauseSummaryRules = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PauseSummaryRules")
)
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local PauseSummary = {}

local BACKDROP_TOP, BACKDROP_BOTTOM = Color3.fromHex("FFE3F1"), Color3.fromHex("DCEBFF") -- soft pink to sky
local ROW_FILL = Color3.fromHex("FFF6FB")
local DOT_ON = Color3.fromHex("FFD45C")
local BAR_ON = Color3.fromHex("6FE3B0")
local CARD_TOP = 0.17 -- of the screen's height: level with Roblox's menu
local CARD_H = 0.68
-- (phones, issue 2721)
local PHONE_EDGE_PX = 48 -- kept clear at each side: a notch phone held sideways keeps 47 px out of the safe area
local PHONE_GAP_PX = 8 -- under the top bar and above the screen's bottom edge
local PILL_H = 0.15 -- of the screen's height, held between PILL_MIN_PX and PILL_MAX_PX
local PILL_MIN_PX, PILL_MAX_PX = 48, 72
local PILL_W = 0.42 -- of the screen's width, at most PILL_MAX_W_PX
local PILL_MAX_W_PX = 340
local CHIP_H = 0.17 -- of the screen's height, held between CHIP_MIN_PX and CHIP_MAX_PX
local CHIP_MIN_PX, CHIP_MAX_PX = 52, 84

type RowParts = {
	frame: Frame,
	pic: Frame,
	big: TextLabel,
	small: TextLabel,
	dots: Frame,
	bar: Frame,
	barFill: Frame,
}

type ChipParts = {
	frame: Frame,
	pic: Frame,
	words: TextLabel,
}

type Parts = {
	gui: ScreenGui,
	hud: ScreenGui?,
	visitCard: Frame,
	visitNumber: TextLabel,
	nextCard: Frame,
	rows: { RowParts },
	pill: Frame,
	pillNumber: TextLabel,
	chipRow: Frame,
	chips: { ChipParts },
}

local parts: Parts? = nil
local shown = false
local plain = false -- (leaveSell, issue 3299) only the backdrop: UI/LeaveSell draws the hooks over it
local visitText: string? = nil
local rows: { PauseSummaryRules.Row } = {}

local function label(
	name: string,
	parent: Instance,
	font: Enum.Font,
	colour: Color3,
	max: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextColor3 = colour
	l.TextScaled = true
	l.TextWrapped = true -- stays on: turning it off turns TextScaled off (issue 4861)
	l.TextXAlignment = Enum.TextXAlignment.Left
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 14
	limit.MaxTextSize = max
	limit.Parent = l
	l.Parent = parent
	return l
end

local function card(name: string, parent: Instance, heading: string): Frame
	local c = Instance.new("Frame")
	c.Name = name
	c.BackgroundColor3 = Kit.WHITE
	c.Position = UDim2.fromScale(0, CARD_TOP)
	Kit.corner(c, UDim.new(0, 24))
	Kit.stroke(c, 4)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 18)
	pad.PaddingBottom = UDim.new(0, 18)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = c
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0.02, 0)
	list.Parent = c
	local head = label("Heading", c, Kit.FONT, Kit.INK, 34)
	head.LayoutOrder = 0
	head.Size = UDim2.fromScale(1, 0.08)
	head.TextXAlignment = Enum.TextXAlignment.Center
	head.Text = heading
	c.Parent = parent
	return c
end

local function square(name: string, parent: Instance, size: UDim2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = size
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = f
	f.Parent = parent
	return f
end

local function row(parent: Instance, order: number): RowParts
	local frame = Instance.new("Frame")
	frame.Name = `Row{order}`
	frame.LayoutOrder = order
	frame.Size = UDim2.fromScale(1, 0.2)
	frame.BackgroundColor3 = ROW_FILL
	frame.Visible = false
	Kit.corner(frame, UDim.new(0, 18))
	local pic = square("Pic", frame, UDim2.fromScale(0.28, 0.8)) -- fits inside: the smaller side wins
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, 10, 0.5, 0)
	local words = Instance.new("Frame")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.AnchorPoint = Vector2.new(1, 0.5)
	words.Position = UDim2.new(1, -10, 0.5, 0)
	words.Size = UDim2.new(0.68, -10, 0.84, 0)
	words.Parent = frame
	local big = label("Big", words, Kit.FONT, Kit.INK, 40)
	local small = label("Small", words, Kit.FONT, Kit.INK_SOFT, 24)
	local dots = Instance.new("Frame")
	dots.Name = "Dots"
	dots.BackgroundTransparency = 1
	dots.Position = UDim2.fromScale(0, 0.56)
	dots.Size = UDim2.fromScale(1, 0.34)
	local dotList = Instance.new("UIListLayout")
	dotList.FillDirection = Enum.FillDirection.Horizontal
	dotList.VerticalAlignment = Enum.VerticalAlignment.Center
	dotList.Padding = UDim.new(0.02, 0)
	dotList.Parent = dots
	for i = 1, 7 do
		local dot = square(`Dot{i}`, dots, UDim2.fromScale(0.11, 1))
		dot.LayoutOrder = i
		dot.BackgroundTransparency = 0
		dot.BackgroundColor3 = Kit.WHITE
		Kit.corner(dot, UDim.new(0.5, 0))
		Kit.stroke(dot, 2)
	end
	dots.Parent = words
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.fromScale(0, 0.8)
	bar.Size = UDim2.fromScale(0.9, 0.16)
	bar.BackgroundColor3 = Kit.WHITE
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2)
	local barFill = Instance.new("Frame")
	barFill.Name = "Fill"
	barFill.BorderSizePixel = 0
	barFill.BackgroundColor3 = BAR_ON
	barFill.Size = UDim2.fromScale(0, 1)
	Kit.corner(barFill, UDim.new(0.5, 0))
	barFill.Parent = bar
	bar.Parent = words
	frame.Parent = parent
	return {
		frame = frame,
		pic = pic,
		big = big,
		small = small,
		dots = dots,
		bar = bar,
		barFill = barFill,
	}
end

local function drawRow(r: RowParts, data: PauseSummaryRules.Row?)
	r.frame.Visible = data ~= nil
	if data == nil then
		return
	end
	if r.pic:GetAttribute("Drawn") ~= data.icon then
		Icons.draw(data.icon, r.pic)
		r.pic:SetAttribute("Drawn", data.icon)
	end
	r.big.Text = data.big
	r.big.TextColor3 = if data.key == "away" or data.key == "helpers"
		then Kit.TICK_STRONG
		else Kit.INK
	r.small.Text = data.small
	local dots = data.dots
	r.dots.Visible = dots ~= nil
	r.small.Visible = dots == nil
	for i = 1, 7 do
		local dot = r.dots:FindFirstChild(`Dot{i}`) :: Frame?
		if dot then
			dot.BackgroundColor3 = if dots ~= nil and i <= dots then DOT_ON else Kit.WHITE
		end
	end
	local fill = data.fill
	r.bar.Visible = fill ~= nil
	-- the longer of the two gets three lines at the text floor on the narrowest card (1280 px wide, issue 4861): "window
	-- cats, while you're away" lost its last word there
	local split = if fill ~= nil then 0.57 else 0.43
	r.big.Size = UDim2.fromScale(1, split - 0.01)
	r.small.Position = UDim2.fromScale(0, split)
	r.small.Size = UDim2.fromScale(1, if fill ~= nil then 0.21 else 1 - split)
	RoundFill.set(r.barFill, fill or 0) -- (barRound) inside the round ends
end

-- (phones) A white rounded strip with a picture on the left and its words beside it.
local function strip(name: string, parent: Instance): (Frame, Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = Kit.WHITE
	Kit.corner(f, UDim.new(0.5, 0))
	Kit.stroke(f, 3)
	local pic = square("Pic", f, UDim2.fromScale(0.5, 0.7))
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, 8, 0.5, 0)
	local words = label("Words", f, Kit.FONT, Kit.INK, 40)
	words.TextXAlignment = Enum.TextXAlignment.Center
	words.AnchorPoint = Vector2.new(1, 0.5)
	f.Parent = parent
	return f, pic, words
end

-- (phones) Lays out the top pill and the bottom chips for a screen `size` px big; the words sit right of the picture,
-- whose width is the strip's height.
local function placeWords(f: Frame, words: TextLabel, h: number)
	local picW = math.floor(h * 0.7)
	words.Position = UDim2.new(1, -10, 0.5, 0)
	words.Size = UDim2.new(1, -(picW + 22), 0.66, 0)
	f.Size = UDim2.fromOffset(f.Size.X.Offset, h)
end

local function drawPhone(p: Parts, size: Vector2)
	local top = GuiService:GetGuiInset().Y + PHONE_GAP_PX
	local pillH = math.clamp(math.floor(size.Y * PILL_H), PILL_MIN_PX, PILL_MAX_PX)
	local pillW = math.min(math.floor(size.X * PILL_W), PILL_MAX_W_PX)
	p.pill.Visible = visitText ~= nil
	p.pill.AnchorPoint = Vector2.new(0.5, 0)
	p.pill.Position = UDim2.new(0.5, 0, 0, top)
	p.pill.Size = UDim2.fromOffset(pillW, pillH)
	placeWords(p.pill, p.pillNumber, pillH)
	p.pillNumber.Text = visitText or ""
	local shownRows = PauseSummaryRules.phoneRows(rows, size.X, PHONE_EDGE_PX)
	local count = math.min(#shownRows, #p.chips)
	local chipH = math.clamp(math.floor(size.Y * CHIP_H), CHIP_MIN_PX, CHIP_MAX_PX)
	local chipW = PauseSummaryRules.chipWidth(size.X, count, PHONE_EDGE_PX)
	p.chipRow.Visible = count > 0
	p.chipRow.Size = UDim2.new(1, -2 * PHONE_EDGE_PX, 0, chipH)
	p.chipRow.Position = UDim2.new(0.5, 0, 1, -PHONE_GAP_PX)
	for i, c in p.chips do
		local data = shownRows[i]
		c.frame.Visible = data ~= nil and i <= count
		if data ~= nil then
			c.frame.Size = UDim2.fromOffset(chipW, chipH)
			placeWords(c.frame, c.words, chipH)
			if c.pic:GetAttribute("Drawn") ~= data.icon then
				Icons.draw(data.icon, c.pic)
				c.pic:SetAttribute("Drawn", data.icon)
			end
			c.words.Text = PauseSummaryRules.chipText(data)
			c.words.TextColor3 = if data.key == "away" or data.key == "helpers"
				then Kit.TICK_STRONG
				else Kit.INK
		end
	end
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	-- The HUD stays enabled: the opaque backdrop over every ScreenGui of ours already hides it, and turning the HUD
	-- off and on made an open window refit in a loop (issue 2651: the CatPass window's scale flipped 20 times a second
	-- in the UI gate).
	p.gui.Enabled = shown
	if not shown then
		return
	end
	if plain then
		p.visitCard.Visible = false
		p.nextCard.Visible = false
		p.pill.Visible = false
		p.chipRow.Visible = false
		return
	end
	local side = PauseSummaryRules.sideWidth(p.gui.AbsoluteSize.X)
	local gap = PauseSummaryRules.GAP_PX
	p.visitCard.Visible = side ~= nil and visitText ~= nil
	p.nextCard.Visible = side ~= nil and #rows > 0
	if side == nil then
		drawPhone(p, p.gui.AbsoluteSize)
	else
		p.pill.Visible = false
		p.chipRow.Visible = false
	end
	if side ~= nil then
		p.visitCard.Size = UDim2.new(0, side, CARD_H, 0)
		p.visitCard.Position = UDim2.new(0, gap, CARD_TOP, 0)
		p.nextCard.Size = UDim2.new(0, side, CARD_H, 0)
		p.nextCard.Position = UDim2.new(1, -gap - side, CARD_TOP, 0)
	end
	p.visitNumber.Text = visitText or ""
	for i, r in p.rows do
		drawRow(r, rows[i])
	end
end

function PauseSummary.set(visit: string?, newRows: { PauseSummaryRules.Row })
	visitText, rows = visit, newRows
	redraw()
end

-- (leaveSell, issue 3299) With `on` only the backdrop is drawn: the cards, pill and chips make way for UI/LeaveSell.
function PauseSummary.setPlain(on: boolean)
	if on == plain then
		return
	end
	plain = on
	redraw()
end

function PauseSummary.setShown(on: boolean)
	if on == shown then
		return
	end
	shown = on
	redraw()
end

function PauseSummary.build(playerGui: Instance, hud: ScreenGui?)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PauseSummary"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true -- over the top bar strip too; Roblox's own buttons still draw above it
	gui.ScreenInsets = Enum.ScreenInsets.None -- no bars left at a notch phone's sides
	gui.DisplayOrder = 1000 -- over every ScreenGui of ours
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	local screen = Instance.new("Frame")
	screen.Name = "Backdrop"
	screen.Size = UDim2.fromScale(1, 1)
	screen.BorderSizePixel = 0
	screen.BackgroundColor3 = Kit.WHITE
	screen.BackgroundTransparency = 0
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Color = ColorSequence.new(BACKDROP_TOP, BACKDROP_BOTTOM)
	wash.Parent = screen
	screen.Parent = gui
	-- This visit
	local visitCard = card("Visit", gui, "This visit")
	local coin = square("Pic", visitCard, UDim2.fromScale(0.45, 0.3))
	coin.LayoutOrder = 1
	Icons.draw("Coins", coin)
	local number = label("Number", visitCard, Kit.FONT, Kit.TICK_STRONG, 96)
	number.LayoutOrder = 2
	number.Size = UDim2.fromScale(1, 0.18)
	number.TextXAlignment = Enum.TextXAlignment.Center
	local edge = Instance.new("UIStroke")
	edge.Color = Kit.WHITE
	edge.Thickness = 3
	edge.Parent = number
	-- Next time
	local nextCard = card("Next", gui, "Next time")
	local made: { RowParts } = {}
	for i = 1, PauseSummaryRules.MAX_ROWS do
		table.insert(made, row(nextCard, i))
	end
	-- Phones (issue 2721): the coin pill along the top and a chip per row along the bottom
	local pill, pillPic, pillNumber = strip("Pill", gui)
	pill.Visible = false
	Icons.draw("Coins", pillPic)
	pillNumber.TextColor3 = Kit.TICK_STRONG
	local chipRow = Instance.new("Frame")
	chipRow.Name = "Chips"
	chipRow.BackgroundTransparency = 1
	chipRow.AnchorPoint = Vector2.new(0.5, 1)
	chipRow.Visible = false
	local chipList = Instance.new("UIListLayout")
	chipList.FillDirection = Enum.FillDirection.Horizontal
	chipList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	chipList.VerticalAlignment = Enum.VerticalAlignment.Bottom
	chipList.SortOrder = Enum.SortOrder.LayoutOrder
	chipList.Padding = UDim.new(0, PauseSummaryRules.GAP_PX)
	chipList.Parent = chipRow
	chipRow.Parent = gui
	local chips: { ChipParts } = {}
	for i = 1, PauseSummaryRules.MAX_ROWS do
		local f, pic, words = strip(`Chip{i}`, chipRow)
		f.LayoutOrder = i
		f.Visible = false
		table.insert(chips, { frame = f, pic = pic, words = words })
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
	gui.Parent = playerGui
	parts = {
		gui = gui,
		hud = hud,
		visitCard = visitCard,
		visitNumber = number,
		nextCard = nextCard,
		rows = made,
		pill = pill,
		pillNumber = pillNumber,
		chipRow = chipRow,
		chips = chips,
	}
	redraw()
end

return PauseSummary
