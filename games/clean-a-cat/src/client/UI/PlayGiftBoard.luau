--!strict
-- PlayGiftBoard: the Play gifts window's body as a board of gift cards (issue 2710, switch giftBoard). Derek,
-- 2026-12-09: the timed rewards window "is not structured or menu updated properly". Built after the Tip Jar in his
-- Catch a Cat Cafe, with our own pictures:
--   a strip on top: a clock with the time played today, a bar filling to the next gift with that gift's picture and
--   countdown (or "Ready!", or a tick once all are taken), and Claim all at its right while two or more gifts wait;
--   under it a grid of cards, five to a row, each with its minutes, its prize picture and what it gives, and one
--   state at the bottom: its countdown, a green Claim on the next gift to take, a gold "Ready" on later gifts whose
--   time has come, or a tick once taken.
-- Every part is made once for a ladder and only its properties change after that, each second, so nothing blinks or
-- jumps while the window is open (the old tiles were destroyed and drawn again every second). A pressed Claim reads
-- "..." until the server's count moves (PlayGiftGot) or PENDING_SECONDS pass, and every Claim rests CLAIM_GAP after
-- a press, as the server takes one claim a second. The whole card of the gift to take is the button, so the tap
-- target is big on a phone. The UI never fires a remote: Claim calls onClaim, and PlayGiftController asks the server.
--
--   PlayGiftBoard.build(body, onClaim, onClaimAll) -> Board   the parts, hidden, inside the window's body
--   PlayGiftBoard.draw(board, seconds, got, short, width)       today's state at `width` design px; shows the board
--   PlayGiftBoard.hide(board)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlayGiftBoardRules = require(Shared:WaitForChild("PlayGiftBoardRules"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local PlayGiftBoard = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local GREEN_EDGE = Color3.fromHex("2E9A35")
local GOLD_FILL, GOLD_EDGE = Color3.fromHex("FFF1C2"), Color3.fromHex("E8A21A")
local PILL_GOLD = Color3.fromHex("FFD97A")
local TRACK, TRACK_FILL = Color3.fromHex("F1E6DA"), Color3.fromHex("4FCF93")
local GRAY_FILL, GRAY_EDGE = Color3.fromHex("D9D3CE"), Color3.fromHex("B3ABA5")
local TAKEN_FILL = Color3.fromHex("F4EEE7")
local SOFT_PINK = Color3.fromHex("FFF3F5")
local MIN_TAP = 44 -- real px

-- Design px: full, then short (a phone held sideways).
local SIZES = {
	full = {
		strip = 76,
		stripIcon = 48,
		played = 32,
		bar = 16,
		barIcon = 40,
		barText = 24,
		allW = 230,
		allText = 26,
		gap = 12,
		cardH = 172,
		minutes = 22,
		pic = 64,
		what = 22,
		pill = 38,
		pillText = 22,
	},
	short = {
		strip = 60,
		stripIcon = 38,
		played = 26,
		bar = 12,
		barIcon = 32,
		barText = 20,
		allW = 200,
		allText = 22,
		gap = 8,
		cardH = 122,
		minutes = 19,
		pic = 36,
		what = 19,
		pill = 28,
		pillText = 19,
	},
	-- a very short screen (a small Android phone held sideways): the ten gifts' two rows still fit under the band
	tiny = {
		strip = 52,
		stripIcon = 34,
		played = 24,
		bar = 10,
		barIcon = 28,
		barText = 19,
		allW = 180,
		allText = 20,
		gap = 6,
		cardH = 106,
		minutes = 19,
		pic = 28,
		what = 19,
		pill = 24,
		pillText = 19,
	},
}
type Sizes = typeof(SIZES.full)

type CardParts = {
	button: TextButton,
	stroke: UIStroke,
	minutes: TextLabel,
	pic: Frame,
	what: TextLabel,
	pill: Frame,
	pillGradient: UIGradient,
	pillStroke: UIStroke,
	pillText: TextLabel,
	pillInk: UIStroke,
	tick: Frame,
	state: string?, -- the state last drawn, so the picture is drawn again only when it fades or comes back
}

export type Board = {
	root: Frame,
	strip: Frame,
	clock: Frame,
	played: TextLabel,
	bar: Frame,
	barBack: Frame,
	barFill: Frame,
	nextPic: Frame,
	nextText: TextLabel,
	all: TextButton,
	count: Frame,
	countText: TextLabel,
	grid: Frame,
	shade: TextButton, -- (giftsTomorrow) grays the grid out once every gift is taken
	shadeBanner: Frame,
	shadeText: TextLabel,
	shadePic: Frame,
	shadeIcon: string?,
	cards: { CardParts },
	ladder: { PlayGiftRules.Step }?, -- the ladder the cards were made for
	nextIcon: string?,
	last: { seconds: number, got: number, short: boolean, tiny: boolean, width: number }?,
	press: { at: number?, got: number?, rest: number },
	allMode: { on: boolean },
	onClaim: () -> (),
	onClaimAll: () -> (),
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function label(name: string, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.TextColor3 = Kit.INK
	l.Parent = parent
	return l
end

local function tapSize(size: number): number
	return math.max(size, math.ceil(MIN_TAP / Kit.screenScale()))
end

local function gradient(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
	return g
end

local redraw: (board: Board) -> ()

-- A press on the card of the gift to take, or on Claim all: marks the press, asks, and lights again on time.
local function press(board: Board, all: boolean)
	local now = os.clock()
	if now - board.press.rest < PlayGiftBoardRules.CLAIM_GAP then
		return
	end
	local last = board.last
	board.press.at = now
	board.press.got = if last then last.got else 0
	board.press.rest = now
	if all then
		board.onClaimAll()
	else
		board.onClaim()
	end
	redraw(board)
	task.delay(PlayGiftBoardRules.PENDING_SECONDS + 0.05, function()
		redraw(board)
	end)
end

local function makeCard(board: Board, index: number): CardParts
	local button = Instance.new("TextButton")
	button.Name = `Gift{index}`
	button.LayoutOrder = index
	button.AutoButtonColor = false
	button.Text = ""
	button.BackgroundColor3 = Kit.WHITE
	button.BorderSizePixel = 0
	button.Parent = board.grid
	Kit.corner(button, UDim.new(0, 16))
	local stroke = Kit.stroke(button, 2)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local minutes = label("Minutes", button)
	minutes.AnchorPoint = Vector2.new(0.5, 0)
	Kit.minText(minutes)

	local pic = frame("Pic", button)
	pic.AnchorPoint = Vector2.new(0.5, 0)

	local what = label("What", button)
	what.AnchorPoint = Vector2.new(0.5, 0)

	local pill = frame("Pill", button)
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = Kit.WHITE
	Kit.corner(pill, UDim.new(0.5, 0))
	local pillGradient = gradient(pill, GREEN_TOP, GREEN_BOTTOM)
	local pillStroke = Kit.stroke(pill, 2)
	local pillText = label("Text", pill)
	pillText.Size = UDim2.fromScale(1, 1)
	Kit.minText(pillText)
	-- (issue 3028) Claim's green edge on its white word is its own UIStroke, shown only on Claim. As Roblox's old
	-- TextStroke, switch inkWorld turned it into a UIStroke on the first Claim, and the countdown that came after (it
	-- writes TextStrokeTransparency 1, already 1 there, so no change fired) kept the green edge round its dark time.
	local pillInk = Instance.new("UIStroke")
	pillInk.Color = GREEN_EDGE
	pillInk.Thickness = 1
	pillInk.LineJoinMode = Enum.LineJoinMode.Round
	pillInk.Enabled = false
	pillInk.Parent = pillText

	local tick = frame("Tick", button)
	tick.AnchorPoint = Vector2.new(1, 0)
	tick.Position = UDim2.new(1, -4, 0, 4)
	tick.Visible = false
	tick.ZIndex = button.ZIndex + 2
	Icons.draw("Check", tick)

	button.Activated:Connect(function()
		local cards = PlayGiftBoardRules.cards(
			if board.last then board.last.seconds else 0,
			if board.last then board.last.got else 0
		)
		local view = cards[index]
		if view and view.state == "claim" then
			press(board, false)
		end
	end)

	return {
		button = button,
		stroke = stroke,
		minutes = minutes,
		pic = pic,
		what = what,
		pill = pill,
		pillGradient = pillGradient,
		pillStroke = pillStroke,
		pillText = pillText,
		pillInk = pillInk,
		tick = tick,
		state = nil,
	}
end

-- The cards for the ladder in play, made again only when the ladder itself changes (switch playGiftSteps).
local function ensureCards(board: Board)
	local steps = PlayGiftRules.steps()
	if board.ladder == steps then
		return
	end
	for _, card in board.cards do
		card.button:Destroy()
	end
	table.clear(board.cards)
	board.ladder = steps
	board.nextIcon = nil
	for index in steps do
		local card = makeCard(board, index)
		card.minutes.Text = PlayGiftRules.minutesText(index)
		card.what.Text = PlayGiftBoardRules.what(index)
		board.cards[index] = card
	end
end

local function drawStrip(
	board: Board,
	s: Sizes,
	width: number,
	seconds: number,
	got: number,
	pending: boolean
): number
	local strip = PlayGiftBoardRules.strip(seconds, got)
	local allH = tapSize(s.pill + 10)
	local stripH = math.max(s.strip, allH + 6)
	board.strip.Size = UDim2.fromOffset(width, stripH)

	board.clock.Size = UDim2.fromOffset(s.stripIcon, s.stripIcon)
	board.clock.Position = UDim2.new(0, 12, 0.5, 0)
	board.played.Position = UDim2.new(0, 12 + s.stripIcon + 8, 0.5, 0)
	board.played.Size = UDim2.fromOffset(math.floor(s.played * 3.4), s.played + 6)
	board.played.TextSize = s.played
	board.played.Text = PlayGiftBoardRules.played(strip.played)

	-- Claim all at the right while two or more wait and the switch is on
	local all = ClaimAllRules.offer(strip.waiting, LiveFlags.isOn)
	board.allMode.on = all
	board.all.Visible = all
	if all then
		board.all.Size = UDim2.fromOffset(s.allW, allH)
		board.all.Position = UDim2.new(1, -4, 0.5, 0)
		board.all.TextSize = s.allText
		board.all.Text = if pending then "..." else ClaimAllRules.LABEL
		board.all.AutoButtonColor = not pending
		board.countText.Text = tostring(strip.waiting)
	end

	-- the bar between the played time and Claim all, with the next gift's picture and countdown over its end
	local left = 12 + s.stripIcon + 8 + math.floor(s.played * 3.4) + 12
	local right = if all then s.allW + 22 else 14
	local barW = math.max(60, width - left - right)
	board.bar.Position = UDim2.fromOffset(left, 0)
	board.bar.Size = UDim2.new(0, barW, 1, 0)
	local textW = math.floor(s.barText * 5)
	board.nextPic.Size = UDim2.fromOffset(s.barIcon, s.barIcon)
	board.nextPic.Position = UDim2.new(1, -textW - 4, 0.5, -s.bar / 2 - 2)
	board.nextText.Size = UDim2.fromOffset(textW, s.barText + 6)
	board.nextText.Position = UDim2.new(1, 0, 0.5, -s.bar / 2 - 2)
	board.nextText.TextSize = s.barText
	board.barBack.Position = UDim2.new(0, 0, 0.5, s.barIcon / 2 - 2)
	board.barBack.Size = UDim2.new(1, 0, 0, s.bar)
	board.barFill.Size = UDim2.fromScale(math.clamp(strip.fill, 0, 1), 1)
	board.barFill.Visible = strip.fill > 0

	local nextIcon: string
	if strip.done then
		nextIcon = "Check"
		board.nextText.Text = "Tomorrow"
	elseif strip.waiting > 0 then
		nextIcon = "Gift"
		board.nextText.Text = "Ready!"
	else
		local step = PlayGiftRules.steps()[got + 1]
		for index, view in PlayGiftBoardRules.cards(seconds, got) do
			if view.state == "next" then
				step = PlayGiftRules.steps()[index]
				break
			end
		end
		nextIcon = if step then CheckinViewRules.icon(step.reward) else "Gift"
		board.nextText.Text = PlayGiftRules.clock(strip.nextIn or 0)
	end
	if board.nextIcon ~= nextIcon then
		board.nextIcon = nextIcon
		Icons.draw(nextIcon, board.nextPic)
	end
	return stripH
end

local function drawCards(
	board: Board,
	s: Sizes,
	width: number,
	seconds: number,
	got: number,
	pending: boolean,
	comeBack: boolean
): number
	local columns = PlayGiftBoardRules.COLUMNS
	local cardW = math.floor((width - (columns - 1) * s.gap) / columns)
	local layout = board.grid:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout?
	if layout then
		layout.CellSize = UDim2.fromOffset(cardW, s.cardH)
		layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	end
	local rows = math.ceil(#board.cards / columns)
	local gridH = rows * s.cardH + math.max(0, rows - 1) * s.gap
	board.grid.Size = UDim2.fromOffset(width, gridH)

	local resting = os.clock() - board.press.rest < PlayGiftBoardRules.CLAIM_GAP
	local pillW = cardW - 16
	for _, view in PlayGiftBoardRules.cards(seconds, got) do
		local card = board.cards[view.index]
		if card == nil then
			continue
		end
		local state = view.state
		local taken = state == "taken"
		local claim = state == "claim"
		local gold = claim or state == "ready"
		local gray = comeBack and taken

		-- top to bottom: minutes, picture, what it gives, then the pill at the foot
		card.minutes.Position = UDim2.new(0.5, 0, 0, 3)
		card.minutes.Size = UDim2.new(1, -8, 0, s.minutes + 3)
		card.minutes.TextSize = s.minutes
		card.pic.Position = UDim2.new(0.5, 0, 0, s.minutes + 6)
		card.pic.Size = UDim2.fromOffset(s.pic, s.pic)
		card.what.Position = UDim2.new(0.5, 0, 0, s.minutes + 6 + s.pic)
		card.what.Size = UDim2.new(1, -8, 0, s.what + 3)
		Kit.shrinkToFit(card.what, s.what)
		card.pill.Position = UDim2.new(0.5, 0, 1, -5)
		card.pill.Size = UDim2.fromOffset(pillW, s.pill)
		-- (textSizeFit, issue 3045) the word grows with the player's text size only as far as the pill's round ends hold
		-- it: at Largest "Claim" was 5 px over the rim
		card.pillText.TextSize = Kit.pillText(s.pillText, s.pill)
		card.tick.Size = UDim2.fromOffset(math.floor(s.pic * 0.5), math.floor(s.pic * 0.5))

		if card.state ~= state then
			-- the picture fades once taken and comes back on a new day
			if (card.state == "taken") ~= taken or card.state == nil then
				local step = PlayGiftRules.steps()[view.index]
				if step then
					Icons.draw(CheckinViewRules.icon(step.reward), card.pic, taken)
				end
			end
			card.state = state
		end

		card.button.BackgroundColor3 = if gray
			then GRAY_FILL
			elseif taken then TAKEN_FILL
			elseif gold then GOLD_FILL
			else Kit.WHITE
		card.button.AutoButtonColor = claim and not pending and not resting
		card.stroke.Thickness = if claim then 4 elseif gold or state == "next" then 3 else 2
		card.stroke.Color = if gray
			then GRAY_EDGE
			elseif claim then GREEN_EDGE
			elseif gold or state == "next" then GOLD_EDGE
			else Kit.line()
		card.tick.Visible = taken
		local soft = if taken then Kit.INK_SOFT else Kit.INK
		card.minutes.TextColor3 = soft
		card.what.TextColor3 = soft

		-- the pill: green Claim, gold Ready, the countdown, or none once taken
		card.pill.Visible = not taken
		card.pillInk.Enabled = claim
		if claim then
			card.pillGradient.Enabled = true
			card.pillGradient.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
			card.pillStroke.Color = GREEN_EDGE
			card.pillText.TextColor3 = Kit.WHITE
			card.pillText.Text = if pending then "..." else "Claim"
		elseif state == "ready" then
			card.pillGradient.Enabled = false
			card.pill.BackgroundColor3 = PILL_GOLD
			card.pillStroke.Color = GOLD_EDGE
			card.pillText.TextColor3 = Kit.INK
			card.pillText.Text = "Ready"
		else
			card.pillGradient.Enabled = false
			card.pill.BackgroundColor3 = if state == "next" then SOFT_PINK else TRACK
			card.pillStroke.Color = if state == "next" then GOLD_EDGE else Kit.line()
			card.pillText.TextColor3 = if state == "next" then Kit.INK else Kit.INK_SOFT
			card.pillText.Text = PlayGiftRules.clock(view.left)
		end
	end
	return gridH
end

-- (giftsTomorrow, issue 3375) every gift taken: the cards go grey (drawCards) and a "Come back tomorrow" banner sits
-- over the pill line of the last row, clear of every picture. The shade is a clear button over the grid, so a tap
-- reaches nothing under it.
local function drawShade(board: Board, s: Sizes, width: number, gridH: number, on: boolean)
	board.shade.Visible = on
	if not on then
		return
	end
	board.shade.Position = board.grid.Position
	board.shade.Size = UDim2.fromOffset(width, gridH)
	local h = s.pill + 10
	local banner = board.shadeBanner
	banner.Size = UDim2.new(0.8, 0, 0, h)
	banner.Position = UDim2.new(0.5, 0, 1, -5 - math.floor(s.pill / 2))
	local pic = h - 8
	board.shadePic.Size = UDim2.fromOffset(pic, pic)
	board.shadePic.Position = UDim2.new(0, 10, 0.5, 0)
	board.shadeText.Size = UDim2.new(1, -(pic + 28), 1, 0)
	board.shadeText.Position = UDim2.fromOffset(pic + 18, 0)
	board.shadeText.TextSize = s.pillText
	Kit.shrinkToFit(board.shadeText, s.pillText)
	if board.shadeIcon == nil then
		board.shadeIcon = "Clock"
		Icons.draw("Clock", board.shadePic)
	end
end

redraw = function(board: Board)
	local last = board.last
	if last == nil or not board.root.Visible then
		return
	end
	local s: Sizes = if last.tiny then SIZES.tiny elseif last.short then SIZES.short else SIZES.full
	ensureCards(board)
	local pending =
		PlayGiftBoardRules.pending(board.press.at, board.press.got, last.got, os.clock())
	local stripH: number = drawStrip(board, s, last.width, last.seconds, last.got, pending)
	board.grid.Position = UDim2.fromOffset(0, stripH + s.gap)
	local comeBack = PlayGiftBoardRules.comeBack(
		PlayGiftBoardRules.strip(last.seconds, last.got).done,
		LiveFlags.isOn(PlayGiftBoardRules.TOMORROW_FLAG)
	)
	local gridH: number = drawCards(board, s, last.width, last.seconds, last.got, pending, comeBack)
	drawShade(board, s, last.width, gridH, comeBack)
	board.root.Size = UDim2.fromOffset(last.width, stripH + s.gap + gridH)
end

function PlayGiftBoard.build(body: Instance, onClaim: () -> (), onClaimAll: () -> ()): Board
	local root = frame("GiftBoard", body)
	root.LayoutOrder = 0
	root.Visible = false

	local strip = frame("Strip", root)
	strip.BackgroundTransparency = 0
	strip.BackgroundColor3 = SOFT_PINK
	Kit.corner(strip, UDim.new(0, 18))
	Kit.stroke(strip, 2).Color = Kit.line()
	local clock = frame("Clock", strip)
	clock.AnchorPoint = Vector2.new(0, 0.5)
	Icons.draw("Clock", clock)
	local played = label("Played", strip)
	played.AnchorPoint = Vector2.new(0, 0.5)
	played.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(played)

	local bar = frame("Bar", strip)
	local barBack = frame("Track", bar)
	barBack.AnchorPoint = Vector2.new(0, 0.5)
	barBack.BackgroundTransparency = 0
	barBack.BackgroundColor3 = TRACK
	Kit.corner(barBack, UDim.new(0.5, 0))
	Kit.stroke(barBack, 2).Color = Kit.line()
	local barFill = frame("Fill", barBack)
	barFill.BackgroundTransparency = 0
	barFill.BackgroundColor3 = TRACK_FILL
	Kit.corner(barFill, UDim.new(0.5, 0))
	local nextPic = frame("NextPic", bar)
	nextPic.AnchorPoint = Vector2.new(1, 0.5)
	local nextText = label("NextText", bar)
	nextText.AnchorPoint = Vector2.new(1, 0.5)
	nextText.TextXAlignment = Enum.TextXAlignment.Left
	nextText.TextColor3 = Kit.INK
	Kit.minText(nextText)

	local all = Window.button("ClaimAll", ClaimAllRules.LABEL, strip, GREEN_TOP, GREEN_BOTTOM)
	all.AnchorPoint = Vector2.new(1, 0.5)
	all.Visible = false
	all.ZIndex = strip.ZIndex + 1
	-- the red count on Claim all's top left corner, clear of the window's X at the top right
	local count = frame("Count", all)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromOffset(6, 6)
	count.Size = UDim2.fromOffset(30, 30)
	count.BackgroundTransparency = 0
	count.BackgroundColor3 = ClaimAllRules.DOT
	count.ZIndex = all.ZIndex + 2
	Kit.corner(count, UDim.new(0.5, 0))
	Kit.stroke(count, 2).Color = Kit.WHITE
	local countText = label("Number", count)
	countText.Size = UDim2.fromScale(1, 1)
	countText.TextSize = 19
	countText.TextColor3 = Kit.WHITE
	countText.ZIndex = count.ZIndex + 1

	local grid = frame("Grid", root)
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.FillDirectionMaxCells = PlayGiftBoardRules.COLUMNS
	layout.Parent = grid

	local shade = Instance.new("TextButton")
	shade.Name = "ComeBackShade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundTransparency = 1
	shade.BorderSizePixel = 0
	shade.Visible = false
	shade.ZIndex = 20
	shade.Parent = root
	local banner = frame("Banner", shade)
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.BackgroundTransparency = 0
	banner.BackgroundColor3 = GOLD_FILL
	banner.ZIndex = 21
	Kit.corner(banner, UDim.new(0, 12))
	Kit.stroke(banner, 3).Color = GOLD_EDGE
	local shadePic = frame("Pic", banner)
	shadePic.AnchorPoint = Vector2.new(0, 0.5)
	shadePic.ZIndex = 22
	local shadeText = label("Words", banner)
	shadeText.Text = PlayGiftBoardRules.TOMORROW_TEXT
	shadeText.TextColor3 = Kit.INK
	shadeText.TextXAlignment = Enum.TextXAlignment.Left
	shadeText.ZIndex = 22
	Kit.minText(shadeText)

	local board: Board = {
		root = root,
		strip = strip,
		clock = clock,
		played = played,
		bar = bar,
		barBack = barBack,
		barFill = barFill,
		nextPic = nextPic,
		nextText = nextText,
		all = all,
		count = count,
		countText = countText,
		grid = grid,
		shade = shade,
		shadeBanner = banner,
		shadeText = shadeText,
		shadePic = shadePic,
		shadeIcon = nil,
		cards = {},
		ladder = nil,
		nextIcon = nil,
		last = nil,
		press = { at = nil, got = nil, rest = -math.huge },
		allMode = { on = false },
		onClaim = onClaim,
		onClaimAll = onClaimAll,
	}
	all.Activated:Connect(function()
		if board.allMode.on then
			press(board, true)
		end
	end)
	return board
end

function PlayGiftBoard.draw(
	board: Board,
	seconds: number,
	got: number,
	short: boolean,
	width: number
)
	local _, _, tiny = Kit.screenScale()
	board.last = { seconds = seconds, got = got, short = short, tiny = tiny, width = width }
	board.root.Visible = true
	redraw(board)
end

function PlayGiftBoard.hide(board: Board)
	board.root.Visible = false
end

return PlayGiftBoard
