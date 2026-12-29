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
-- (giftBright, issue 5166) The cards and the strip in the Daily page's look: strong colours, rays and big prizes, drawn
-- by UI/PlayGiftBright. A pressed Claim shows Claimed at once there, and goes back if the server does not agree.
--
--   PlayGiftBoard.build(body, onClaim, onClaimAll) -> Board   the parts, hidden, inside the window's body
--   PlayGiftBoard.draw(board, seconds, got, short, width, fill?) today's state at `width` design px, the grid's cards
--                                                               `fill` design px taller in all (tabFill); shows the
--                                                               board and returns the design px of fill it drew
--   PlayGiftBoard.hide(board)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlayGiftBoardRules = require(Shared:WaitForChild("PlayGiftBoardRules"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))
local PlayGiftTopRules = require(Shared:WaitForChild("PlayGiftTopRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))
local SmallFitRules = require(Shared:WaitForChild("SmallFitRules"))

local BrightCard = require(script.Parent:WaitForChild("BrightCard"))
local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PlayGiftBright = require(script.Parent:WaitForChild("PlayGiftBright"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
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
-- (giftAllPic, issue 4263, off by default) Claim all shows the gift picture beside its words
local ALL_PIC_FLAG = "giftAllPic"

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
-- (giftBright) design px beside SIZES: the card's words, its second line, its foot and rims
local BRIGHT = {
	full = { name = 24, line = 19, foot = 22, footTall = 38, rim = 3, claimRim = 6 },
	short = { name = 22, line = 19, foot = 19, footTall = 30, rim = 3, claimRim = 5 },
	tiny = { name = 22, line = 19, foot = 19, footTall = 28, rim = 2, claimRim = 4 },
}
-- (smallFit) design px: the picture and the amount beside it on a phone's card
local BESIDE_PIC = 44
local BESIDE_WORDS = 24
local TOP_TRIM_MAX = 6 -- (giftTop) the most design px each grid row gives back to the taller strip on a phone

-- (giftTop, issue 3528) the strip as the next gift's card, design px: full, short, tiny as above. The card's picture
-- fills its tile; the countdown is the biggest words in the window after its title.
local TOP_SIZES = {
	full = {
		pad = 8,
		pic = 64,
		what = 26,
		caption = 20,
		headline = 40,
		bar = 16,
		played = 19,
		claimW = 200,
		claimH = 60,
		claimText = 28,
	},
	-- a phone's 44 px tap makes the strip about as tall as on a desktop in design px, so its words can stay big
	short = {
		pad = 5,
		pic = 64,
		what = 26,
		caption = 22,
		headline = 40,
		bar = 14,
		played = 19,
		claimW = 190,
		claimH = 60,
		claimText = 28,
	},
	tiny = {
		pad = 3,
		pic = 60,
		what = 24,
		caption = 22,
		headline = 38,
		bar = 12,
		played = 19,
		claimW = 180,
		claimH = 56,
		claimText = 26,
	},
}
type TopSizes = typeof(TOP_SIZES.full)

type TopParts = {
	bright: boolean, -- (giftBright) made in the bright look
	thing: TextLabel?, -- (giftBright) what the card's number counts
	root: Frame,
	card: Frame,
	cardStroke: UIStroke,
	pic: Frame,
	what: TextLabel,
	caption: TextLabel,
	headline: TextLabel,
	barBack: Frame,
	barFill: Frame,
	clock: Frame,
	played: TextLabel,
	claim: TextButton,
	count: Frame,
	countText: TextLabel,
	wait: Frame,
	waitText: TextLabel,
	icon: string?, -- the card's picture last drawn
	faded: boolean?,
}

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

-- (giftBright) a card in the bright look: only its button stays, PlayGiftBright draws what is in it
type BrightParts = { button: TextButton, clock: PlayGiftBright.Clock? }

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
	brights: { BrightParts }, -- (giftBright) in place of `cards` while the switch is on
	top: TopParts?, -- (giftTop) made on the first draw with the switch on
	ladder: { PlayGiftRules.Step }?, -- the ladder the cards were made for
	nextIcon: string?,
	last: {
		seconds: number,
		got: number,
		short: boolean,
		tiny: boolean,
		width: number,
		fill: number,
	}?,
	press: { at: number?, got: number?, rest: number, all: boolean },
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
	board.press.all = all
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

-- (giftBright) needs the strip of giftTop
local function isBright(): boolean
	return LiveFlags.isOn(PlayGiftBoardRules.BRIGHT_FLAG) and LiveFlags.isOn(PlayGiftTopRules.FLAG)
end

-- A card's button, which takes the gift while it is the one to take.
local function cardButton(board: Board, index: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = `Gift{index}`
	button.LayoutOrder = index
	button.AutoButtonColor = false
	button.Text = ""
	button.BackgroundColor3 = Kit.WHITE
	button.BorderSizePixel = 0
	button.Parent = board.grid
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
	return button
end

local function makeCard(board: Board, index: number): CardParts
	local button = cardButton(board, index)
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

local function rowsOf(): number
	return math.max(1, math.ceil(#PlayGiftRules.steps() / PlayGiftBoardRules.COLUMNS))
end

-- The cards for the ladder in play, made again only when the ladder itself changes (switch playGiftSteps).
local function ensureCards(board: Board)
	local steps = PlayGiftRules.steps()
	local bright = isBright()
	if board.ladder == steps and bright == (#board.brights > 0) then
		return
	end
	for _, card in board.brights do
		card.button:Destroy()
	end
	table.clear(board.brights)
	for _, card in board.cards do
		card.button:Destroy()
	end
	table.clear(board.cards)
	board.ladder = steps
	board.nextIcon = nil
	for index in steps do
		if bright then
			board.brights[index] = { button = cardButton(board, index), clock = nil }
			continue
		end
		local card = makeCard(board, index)
		card.minutes.Text = PlayGiftRules.minutesText(index)
		card.what.Text = PlayGiftBoardRules.what(index)
		board.cards[index] = card
	end
end

-- (giftTop, issue 3528) the strip's own parts, made once on the first draw with the switch on so an off switch costs
-- nothing: the next gift's card, the countdown over the bar with the time played under it, and Claim.
-- (giftBright) White outlined words straight on the strip's own colours, with no tile behind the picture.
local function buildTop(board: Board, bright: boolean): TopParts
	local root = frame("Top", board.strip)
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = board.strip.ZIndex + 1

	local card = frame("NextCard", root)
	card.AnchorPoint = Vector2.new(0, 0.5)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 14))
	local cardStroke = Kit.stroke(card, 3)
	cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pic = frame("Pic", card)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	local what = label("What", card)
	what.AnchorPoint = Vector2.new(0, 0.5)
	what.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(what)

	local caption = label("Caption", root)
	caption.TextColor3 = Kit.INK_SOFT
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.TextYAlignment = Enum.TextYAlignment.Bottom
	Kit.minText(caption)
	local headline = label("Headline", root)
	headline.TextXAlignment = Enum.TextXAlignment.Left
	headline.TextYAlignment = Enum.TextYAlignment.Bottom
	Kit.minText(headline)

	local barBack = frame("Track", root)
	barBack.BackgroundTransparency = 0
	barBack.BackgroundColor3 = TRACK
	Kit.corner(barBack, UDim.new(0.5, 0))
	Kit.stroke(barBack, 2).Color = Kit.line()
	local barFill = frame("Fill", barBack)
	barFill.BackgroundTransparency = 0
	barFill.BackgroundColor3 = TRACK_FILL
	Kit.corner(barFill, UDim.new(0.5, 0))
	local clock = frame("Clock", root)
	clock.AnchorPoint = Vector2.new(0, 0.5)
	Icons.draw("Clock", clock)
	local played = label("Played", root)
	played.AnchorPoint = Vector2.new(0, 0.5)
	played.FontFace = Kit.BODY_FACE
	played.TextColor3 = Kit.INK_SOFT
	played.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(played)

	local claim = Window.button("Claim", PlayGiftTopRules.CLAIM, root, GREEN_TOP, GREEN_BOTTOM)
	claim.AnchorPoint = Vector2.new(1, 0.5)
	claim.Visible = false
	claim.ZIndex = root.ZIndex + 1
	local count = frame("Count", claim)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromOffset(6, 6)
	count.Size = UDim2.fromOffset(30, 30)
	count.BackgroundTransparency = 0
	count.BackgroundColor3 = ClaimAllRules.DOT
	count.ZIndex = claim.ZIndex + 2
	Kit.corner(count, UDim.new(0.5, 0))
	Kit.stroke(count, 2).Color = Kit.WHITE
	local countText = label("Number", count)
	countText.Size = UDim2.fromScale(1, 1)
	countText.TextSize = 19
	Kit.keepSmall(countText, 19) -- (bigTextTrue, issue 4512)
	countText.TextColor3 = Kit.WHITE
	countText.ZIndex = count.ZIndex + 1

	-- the gray Claim while the clock runs: not a button, so nothing looks pressable that does nothing
	local wait = frame("ClaimWait", root)
	wait.AnchorPoint = Vector2.new(1, 0.5)
	wait.BackgroundTransparency = 0
	wait.BackgroundColor3 = GRAY_FILL
	Kit.corner(wait, UDim.new(0, 16))
	local waitStroke = Kit.stroke(wait, 3)
	waitStroke.Color = GRAY_EDGE
	waitStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local waitPic = frame("Pic", wait)
	waitPic.AnchorPoint = Vector2.new(0, 0.5)
	waitPic.Position = UDim2.new(0, 10, 0.5, 0)
	waitPic.Size = UDim2.fromScale(0.5, 0.5)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = waitPic
	Icons.draw("Clock", waitPic)
	local waitText = label("Words", wait)
	waitText.Text = PlayGiftTopRules.CLAIM
	waitText.TextColor3 = Kit.INK_SOFT
	Kit.minText(waitText)

	local thing: TextLabel? = nil
	if bright then
		card.BackgroundTransparency = 1
		cardStroke.Enabled = false
		local made = label("Thing", card)
		made.AnchorPoint = Vector2.new(0, 0.5)
		made.TextXAlignment = Enum.TextXAlignment.Left
		thing = made
		played.Font = Kit.FONT
		for _, words in { what, made, caption, headline, played } do
			words.TextColor3 = Kit.WHITE
			Kit.stroke(words, 3)
		end
		local edge = barBack:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if edge then
			edge.Color = Kit.INK
		end
	end

	local top: TopParts = {
		bright = bright,
		thing = thing,
		root = root,
		card = card,
		cardStroke = cardStroke,
		pic = pic,
		what = what,
		caption = caption,
		headline = headline,
		barBack = barBack,
		barFill = barFill,
		clock = clock,
		played = played,
		claim = claim,
		count = count,
		countText = countText,
		wait = wait,
		waitText = waitText,
		icon = nil,
		faded = nil,
	}
	claim.Activated:Connect(function()
		if claim.Visible and claim.AutoButtonColor then
			press(board, board.allMode.on)
		end
	end)
	return top
end

-- How wide `text` draws at design size `size`, with room on top: Roblox grows words by the player's text size even
-- while the switch textSizeFit is off, so this reads the setting itself (the gate draws a little narrower, 1.15).
local function wideOf(text: string, size: number): number
	if text == "" then
		return 0
	end
	local grow = Comfort.textGrown(size)
	return math.ceil(
		TextService:GetTextSize(text, size * grow, Kit.FONT, Vector2.new(2000, 400)).X * 1.15
	)
end

local OLD_STRIP = { "clock", "played", "bar", "all" }

local function showOldStrip(board: Board, on: boolean)
	for _, key in OLD_STRIP do
		local part = (board :: any)[key] :: GuiObject
		part.Visible = on and (key ~= "all" or board.allMode.on)
	end
end

-- (giftBright) beside the strip's picture: how many ("25") over what they are ("coins"), both at the left.
local function drawTopWords(top: TopParts, index: number?, t: TopSizes, wide: number)
	local thing = top.thing
	if thing == nil then
		return
	end
	thing.Visible = index ~= nil
	if index == nil then
		return
	end
	local says = PlayGiftBoardRules.words(index)
	local amount = BrightCard.choose(says.amount, t.played, wide)
	local under = BrightCard.choose(says.thing, t.played, wide)
	local two = under ~= amount
	local at = top.what.Position
	local up = if two then math.floor(t.played * 0.6) else 0
	top.what.Position = UDim2.new(at.X, UDim.new(0.5, -up))
	BrightCard.put(top.what, amount, t.what, wide)
	thing.Visible = two
	thing.Position = UDim2.new(at.X, UDim.new(0.5, math.floor(t.what * 0.6)))
	thing.Size = UDim2.fromOffset(wide, t.played + 6)
	BrightCard.put(thing, under, t.played, wide)
end

-- (giftTop) the strip as the next gift's card: [picture and what it gives] [caption and big countdown over the bar,
-- time played beside the bar] [Claim]. Claim is green and takes the oldest gift (or all of them) once one waits,
-- gray with a clock while the clock runs, and gone once every gift is taken.
local function drawTop(
	board: Board,
	width: number,
	seconds: number,
	got: number,
	pending: boolean,
	tiny: boolean,
	short: boolean
): number
	local t: TopSizes = if tiny
		then TOP_SIZES.tiny
		elseif short then TOP_SIZES.short
		else TOP_SIZES.full
	local bright = isBright()
	local made = board.top
	if made and made.bright ~= bright then
		made.root:Destroy()
		made = nil
		if not bright then
			PlayGiftBright.plain(board.strip)
		end
	end
	local top: TopParts = if made then made else buildTop(board, bright)
	board.top = top
	local waitCount = PlayGiftRules.waiting(seconds, got)
	local view = PlayGiftTopRules.top(seconds, got, ClaimAllRules.offer(waitCount, LiveFlags.isOn))
	local ready = view.mode == "ready" or view.mode == "all"
	board.allMode.on = view.mode == "all"
	showOldStrip(board, false)
	top.root.Visible = true

	local claimH = Kit.tapSize(t.claimH)
	local middleH = t.headline + 8 + math.max(t.bar, t.played + 4)
	local stripH = math.max(t.pic + 2 * t.pad + 8, middleH + 2 * t.pad, claimH + 2 * t.pad)
	board.strip.Size = UDim2.fromOffset(width, stripH)

	-- the next gift's card: its picture fills the tile's height, what it gives beside it
	local cardH = stripH - 2 * t.pad
	local picS = math.min(t.pic, cardH - 8)
	local whatW = math.floor(t.what * (if bright then 3.8 else 3.2))
	local cardW = picS + whatW + 22
	top.card.Position = UDim2.new(0, t.pad, 0.5, 0)
	top.card.Size = UDim2.fromOffset(cardW, cardH)
	top.pic.Position = UDim2.new(0, 8, 0.5, 0)
	top.pic.Size = UDim2.fromOffset(picS, picS)
	top.what.Position = UDim2.new(0, picS + 14, 0.5, 0)
	top.what.Size = UDim2.fromOffset(whatW, t.what + 6)
	top.what.Text = if view.mode == "done" then "" else view.what
	Kit.shrinkToFit(top.what, t.what)
	local done = view.mode == "done"
	top.card.BackgroundColor3 = if ready then GOLD_FILL elseif done then TAKEN_FILL else Kit.WHITE
	top.cardStroke.Color = if ready then GOLD_EDGE elseif done then Kit.line() else GOLD_EDGE
	top.cardStroke.Thickness = if ready then 4 else 3
	if bright then
		local steps = #PlayGiftRules.steps()
		local index = view.index or steps
		PlayGiftBright.strip(board.strip, index, index == steps, done, {
			width = width,
			tall = stripH,
			x = t.pad + (if done then cardW / 2 else 8 + picS / 2),
			y = stripH / 2,
			side = picS,
		})
		drawTopWords(top, view.index, t, whatW)
	end
	local icon = "Check"
	if view.index then
		local step = PlayGiftRules.steps()[view.index]
		icon = if step then CheckinViewRules.icon(step.reward) else "Gift"
	end
	if done then
		-- just the tick, in the middle of the card
		top.pic.Position = UDim2.new(0.5, -picS / 2, 0.5, 0)
	end
	if top.icon ~= icon then
		top.icon = icon
		Icons.draw(icon, top.pic)
	end

	-- Claim at the right: green when a gift waits, gray while the clock runs, none once all are taken
	-- Claim is as wide as its words need at the player's text size, at most a third of the strip
	local claimW = math.min(
		math.max(t.claimW, wideOf(if view.button == "" then "" else view.button, t.claimText) + 36),
		math.floor(width / 3)
	)
	-- (giftAllPic, issue 4263) the gift picture on Claim and Claim all: the button grows to hold it, and where a third
	-- of the strip is too narrow for both the words stand alone as before
	local claimPic = false
	if ready and LiveFlags.isOn(ALL_PIC_FLAG) then
		local need = ButtonPic.width(view.button, t.claimText, claimH - 18)
		claimW = math.min(math.max(claimW, need), math.floor(width / 3))
		claimPic = claimW >= need
	end
	top.claim.Visible = ready
	top.wait.Visible = view.mode == "wait"
	top.count.Visible = view.mode == "all"
	if ready then
		top.claim.Size = UDim2.fromOffset(claimW, claimH)
		top.claim.Position = UDim2.new(1, -t.pad - 2, 0.5, 0)
		top.claim.Text = if pending then "..." else view.button
		-- the words grow with the player's text size only as far as the button holds them
		top.claim.TextSize = t.claimText
		top.claim.AutoButtonColor = not pending
		top.countText.Text = tostring(view.count)
		local moved = ButtonPic.set(top.claim, if claimPic then "Gift" else nil, claimH - 18)
		top.count.Position = UDim2.fromOffset(6 - moved, 6)
	elseif view.mode == "wait" then
		top.wait.Size = UDim2.fromOffset(claimW, claimH)
		top.wait.Position = UDim2.new(1, -t.pad - 2, 0.5, 0)
		local picW = math.floor(claimH * 0.5)
		top.waitText.Position = UDim2.fromOffset(picW + 14, 0)
		top.waitText.Size = UDim2.new(1, -(picW + 22), 1, 0)
		top.waitText.TextSize = t.claimText
	end

	-- the middle: caption and big words on one line, the bar under them with the time played at its right
	local left = t.pad + cardW + 14
	local right = if done then t.pad + 8 else t.pad + claimW + 16
	local midW = math.max(80, width - left - right)
	local y0 = math.floor((stripH - middleH) / 2)
	-- the caption measured with room on top (the gate draws words a little narrower than a phone)
	local captionW = if view.caption == "" then 0 else wideOf(view.caption, t.caption) + 10
	-- at a large text size on a phone the small words give way, so the big ones keep their size
	if captionW > 0 and captionW + wideOf(view.headline, t.headline) > midW then
		captionW = 0
	end
	top.caption.Visible = captionW > 0
	local lineH = t.headline + 4
	top.caption.Position = UDim2.fromOffset(left, y0)
	top.caption.Size = UDim2.fromOffset(captionW, lineH)
	top.caption.TextSize = t.caption
	top.caption.Text = view.caption
	top.headline.Position = UDim2.fromOffset(left + captionW, y0)
	top.headline.Size = UDim2.fromOffset(math.max(40, midW - captionW), lineH)
	top.headline.TextSize = t.headline
	top.headline.Text = view.headline
	top.headline.TextColor3 = if bright then Kit.WHITE elseif ready then GREEN_EDGE else Kit.INK
	if wideOf(view.headline, t.headline) > midW - captionW then
		Kit.shrinkToFit(top.headline, t.headline) -- only when the big words truly lack room
	else
		top.headline.TextWrapped = false -- and TextScaled with it
	end

	local playedW = math.floor(t.played * 3.4)
	local rowY = y0 + lineH + 4
	local rowH = math.max(t.bar, t.played + 4)
	local barW = math.max(40, midW - playedW - t.played - 10)
	top.barBack.Position = UDim2.fromOffset(left, rowY + math.floor((rowH - t.bar) / 2))
	top.barBack.Size = UDim2.fromOffset(barW, t.bar)
	RoundFill.set(top.barFill, view.fill) -- (barRound) inside the round ends
	top.barFill.Visible = view.fill > 0
	top.clock.Size = UDim2.fromOffset(t.played, t.played)
	top.clock.Position = UDim2.fromOffset(left + barW + 6, rowY + math.floor(rowH / 2))
	top.played.Position = UDim2.fromOffset(left + barW + 8 + t.played, rowY + math.floor(rowH / 2))
	top.played.Size = UDim2.fromOffset(playedW, t.played + 4)
	top.played.TextSize = t.played
	top.played.Text = view.played
	Kit.shrinkToFit(top.played, t.played)
	return stripH
end

local function drawStrip(
	board: Board,
	s: Sizes,
	width: number,
	seconds: number,
	got: number,
	pending: boolean
): number
	local last = board.last
	if LiveFlags.isOn(PlayGiftTopRules.FLAG) and last then
		return drawTop(board, width, seconds, got, pending, last.tiny, last.short)
	end
	if board.top then
		PlayGiftBright.plain(board.strip)
		board.top.root.Visible = false
		showOldStrip(board, true)
	end
	local strip = PlayGiftBoardRules.strip(seconds, got)
	local allH = Kit.tapSize(s.pill + 10)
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
		-- (giftAllPic, issue 4263) the gift picture on Claim all's left; the red count keeps its corner
		local picOn = LiveFlags.isOn(ALL_PIC_FLAG)
			and s.allW >= ButtonPic.width(ClaimAllRules.LABEL, s.allText, allH - 18)
		local moved = ButtonPic.set(board.all, if picOn then "Gift" else nil, allH - 18)
		board.count.Position = UDim2.fromOffset(6 - moved, 6)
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
	RoundFill.set(board.barFill, math.clamp(strip.fill, 0, 1)) -- (barRound) inside the round ends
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

local function brightSizes(board: Board): typeof(BRIGHT.full)
	local last = board.last
	return if last and last.tiny
		then BRIGHT.tiny
		elseif last and last.short then BRIGHT.short
		else BRIGHT.full
end

-- (giftBright) The grid in the Daily page's look. A pressed Claim shows Claimed until the server's count has moved.
local function drawBright(
	board: Board,
	cellW: number,
	cellH: number,
	views: { PlayGiftBoardRules.CardView },
	pending: boolean,
	grey: boolean
)
	local b = brightSizes(board)
	local room: PlayGiftBright.Room = {
		width = cellW,
		tall = cellH,
		name = b.name,
		line = b.line,
		foot = b.foot,
		footTall = b.footTall,
		rim = b.rim,
		claimRim = b.claimRim,
		grey = grey,
	}
	for _, view in PlayGiftBoardRules.pressed(views, pending, board.press.all) do
		local card = board.brights[view.index]
		if card then
			card.clock = PlayGiftBright.draw(card.button, view, room, card.clock)
			card.button.AutoButtonColor = view.state == "claim"
		end
	end
end

local function drawCards(
	board: Board,
	s: Sizes,
	width: number,
	seconds: number,
	got: number,
	pending: boolean,
	comeBack: boolean,
	beside: boolean
): number
	local columns = PlayGiftBoardRules.COLUMNS
	local cardW = math.floor((width - (columns - 1) * s.gap) / columns)
	local layout = board.grid:FindFirstChildOfClass("UIGridLayout") :: UIGridLayout?
	if layout then
		layout.CellSize = UDim2.fromOffset(cardW, s.cardH)
		layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	end
	local rows = rowsOf()
	local gridH = rows * s.cardH + math.max(0, rows - 1) * s.gap
	board.grid.Size = UDim2.fromOffset(width, gridH)

	if #board.brights > 0 then
		local views = PlayGiftBoardRules.cards(seconds, got)
		drawBright(board, cardW, s.cardH, views, pending, comeBack)
		return gridH
	end
	local resting = os.clock() - board.press.rest < PlayGiftBoardRules.CLAIM_GAP
	local pillW = cardW - 16
	local smallFit = SmallFit.on()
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
		card.what.TextXAlignment = Enum.TextXAlignment.Center
		if smallFit and beside then
			-- (smallFit, issue 3888) a phone's card has no room for the amount under its picture (the pill covered
			-- half of it): the amount stands beside the picture, both in the middle of the room over the pill
			local mid = s.cardH - (s.minutes + 6) - (s.pill + 5)
			local picS = math.min(BESIDE_PIC, mid - 4)
			local wordsW = math.min(wideOf(card.what.Text, BESIDE_WORDS), cardW - picS - 18)
			local left = (cardW - picS - 6 - wordsW) / 2
			local top = s.minutes + 6
			card.pic.Position = UDim2.fromOffset(left + picS / 2, top + (mid - picS) / 2)
			card.pic.Size = UDim2.fromOffset(picS, picS)
			card.what.Position =
				UDim2.fromOffset(left + picS + 6 + wordsW / 2, top + (mid - BESIDE_WORDS - 6) / 2)
			card.what.Size = UDim2.fromOffset(wordsW, BESIDE_WORDS + 6)
			card.what.TextXAlignment = Enum.TextXAlignment.Left
			Kit.shrinkToFit(card.what, BESIDE_WORDS)
		else
			Kit.shrinkToFit(card.what, s.what)
		end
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
	-- (giftBright) right across the last row's plates, so none looks out beside it
	local bright = #board.brights > 0
	local foot = if bright then brightSizes(board).footTall else s.pill
	local h = foot + 10
	local banner = board.shadeBanner
	banner.Size = UDim2.new(if bright then 1 else 0.8, 0, 0, h)
	banner.Position =
		UDim2.new(0.5, 0, 1, -(if bright then BrightCard.PAD else 5) - math.floor(foot / 2))
	local pic = h - 8
	board.shadePic.Size = UDim2.fromOffset(pic, pic)
	board.shadePic.Position = UDim2.new(0, 10, 0.5, 0)
	board.shadeText.Size = UDim2.new(1, -(pic + 28), 1, 0)
	board.shadeText.Position = UDim2.fromOffset(pic + 18, 0)
	board.shadeText.TextXAlignment = if bright
		then Enum.TextXAlignment.Center
		else Enum.TextXAlignment.Left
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
	if (last.tiny or last.short) and stripH > s.strip and LiveFlags.isOn(PlayGiftTopRules.FLAG) then
		-- (giftTop) on a phone the next gift's card is taller than the old strip (its Claim keeps a 44 px tap): the
		-- grid's cards give that height back, so the window is no taller than before and stays on a short phone's
		-- screen (UI gate PlayGiftsCard at a06dev and smallphonedev: 4 to 5 px past the bottom)
		local rows = rowsOf()
		local trim = math.min(TOP_TRIM_MAX, math.ceil((stripH - s.strip) / rows))
		local trimmed = table.clone(s)
		trimmed.cardH = s.cardH - trim
		s = trimmed
	end
	-- (smallFit) decided before the fill below, so a tab's frame settling never moves the amounts about
	local beside = SmallFitRules.beside(s.cardH, s.minutes, s.pic, s.what, s.pill)
	local rows = rowsOf()
	local per = math.floor(last.fill / rows)
	if per > 0 then
		-- (tabFill, issue 3595) the grid's cards take the room the Rewards window's frame leaves under the board
		local taller = table.clone(s)
		taller.cardH = s.cardH + per
		s = taller
	end
	board.grid.Position = UDim2.fromOffset(0, stripH + s.gap)
	local comeBack = PlayGiftBoardRules.comeBack(
		PlayGiftBoardRules.strip(last.seconds, last.got).done,
		LiveFlags.isOn(PlayGiftBoardRules.TOMORROW_FLAG)
	)
	local gridH: number =
		drawCards(board, s, last.width, last.seconds, last.got, pending, comeBack, beside)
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
	Kit.keepSmall(countText, 19) -- (bigTextTrue, issue 4512)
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
		brights = {},
		ladder = nil,
		nextIcon = nil,
		last = nil,
		press = { at = nil, got = nil, rest = -math.huge, all = false },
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
	width: number,
	fill: number?
): number
	local _, _, tiny = Kit.screenScale()
	board.last = {
		seconds = seconds,
		got = got,
		short = short,
		tiny = tiny,
		width = width,
		fill = fill or 0,
	}
	board.root.Visible = true
	redraw(board)
	local rows = rowsOf()
	return math.floor((fill or 0) / rows) * rows
end

-- (switch giftLead, issue 4726) The button that takes a waiting gift now: the strip's Claim or Claim all, else the
-- oldest claimable card; nil with none to take.
function PlayGiftBoard.claimButton(board: Board): GuiObject?
	local top = board.top
	if top and top.root.Visible then
		return if top.claim.Visible then top.claim else nil
	end
	if board.all.Visible then
		return board.all
	end
	for _, card in board.cards do
		if card.state == "claim" then
			return card.button
		end
	end
	return nil
end

function PlayGiftBoard.hide(board: Board)
	board.root.Visible = false
end

return PlayGiftBoard
