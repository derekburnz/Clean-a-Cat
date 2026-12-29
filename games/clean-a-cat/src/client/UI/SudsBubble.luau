--!strict
-- SudsBubble: Suds's help bubble (BubbleRules, switch sudsBubble, off by default). A cream card with the ink outline
-- at the bottom of the screen, Suds's round face poking up over its top edge so it reads as him talking, a title,
-- one short line that says why, one chunky mint button and a small X. Design-Agent's look (2026-11-24).
--
--   SudsBubble.build(root)              makes it once
--   SudsBubble.show(bubble, onPress, onGone)  shows one bubble; onPress() runs when the player presses its button,
--                                       then onGone(closed) once the card goes for any reason (button, X, hide, or
--                                       another bubble taking its place); closed is true only for the player's X
--   SudsBubble.hide()
--   SudsBubble.isShown(), SudsBubble.current()   whether a bubble shows, and which
--   SudsBubble.inSight()                whether its card is drawn now: a wash keeps a bubble that is up out of sight
--   SudsBubble.onPlaced(fn)             fn(min, max) with the card's corners on screen each time it moves, nil when gone
--
-- The button and the X only close the card; whatever "Show me" does is the caller's (it points the way and never
-- opens a window). The card never takes a press anywhere else, so walking and washing go on under it.
--
-- Placement: centred at the bottom when it fits, else moved sideways, and never over Roblox's touch controls: on a
-- touch screen it stays right of the thumbstick (the dynamic stick's resting circle reaches x 160; the classic stick
-- is 70 px at x 25 on a phone, 120 px at x 50 on a tablet) and left of the jump button (x W-95 on a phone, W-170 on a
-- tablet), with the X's overhang counted. At most 560 design px wide. With calmCards on (issue 3164) a card that
-- waited for calm (CalmCardRules.holds) sits at the top right under the coin pill instead, at most 460 wide.
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local CalmCardRules = require(Shared:WaitForChild("CalmCardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local ButtonInk = require(script.Parent:WaitForChild("ButtonInk"))
local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))

local SudsBubble = {}

SudsBubble.FLAG = BubbleRules.FLAG

-- (switch bubblePad, issue 3015: with a controller the bubble showed with nothing selected and B did nothing) while a
-- bubble shows and the player's last input was a gamepad, X presses its mint button and B closes it, each shown by a
-- small round button letter on the card. Bound below GamepadNav's B, so an open window still closes first; mouse and
-- touch are unchanged and nothing is bound for them.
SudsBubble.PAD_FLAG = "bubblePad"
SudsBubble.PAD_ACTION = "CleanACat_BubblePad"
SudsBubble.PAD_PRESS = Enum.KeyCode.ButtonX
SudsBubble.PAD_CLOSE = Enum.KeyCode.ButtonB
SudsBubble.ONE_X_FLAG = "likeOneX" -- (issue 3706) the X key's letter inside the mint button; the card under the goal card
-- ContextActionService.High is 2000: above movement and the default binds, below GamepadNav's High + 10
local PAD_PRIORITY = Enum.ContextActionPriority.High.Value + 5
local PAD_INK = Color3.fromHex("2E2A33") -- the button letters' dark disc, as a controller's own buttons
SudsBubble.PAD_WORD_FLAG = "padWordRoom" -- (issue 4431) the mint button is wide enough for its picture, the key's letter and its word
local PAD_DOT = 30 -- design px
local PAD_WORD_GAP = 12 -- (padWordRoom) between the key's letter and the word, its ink outline included

-- A bubble's button picture: its `icon` to the Icons name drawn (issue 2299: the notify ask's bell, so it reads
-- without words).
SudsBubble.ICONS = table.freeze({
	bell = "WinterBell",
} :: { [string]: string })

local MINT_TOP, MINT_BOTTOM = Color3.fromHex("8CF0C4"), Color3.fromHex("3FC48A")
local FACE_FILL = Color3.fromHex("E7DBFF")
local FACE_PINK = Color3.fromHex("FFE3EE") -- (sudsQuickTip) the white and pink look: no lilac behind his face

-- Design px (the card's UIScale takes them to the screen), full then compact for a short screen.
local SIZES = {
	full = {
		height = 112,
		face = 96,
		poke = 34,
		title = 30,
		line = 23,
		button = 64,
		buttonWidth = 156,
	},
	short = {
		height = 100,
		face = 84,
		poke = 30,
		title = 26,
		line = 21,
		button = 60,
		buttonWidth = 140,
	},
}
local MAX_WIDTH = 560
local PAD = 14 -- design px inside the card's edge
local LINE_SLACK = 1.12 -- the body font draws a little taller than the measuring font
local GAP = 12 -- design px between the face, the words and the button
local CLOSE = 60 -- design px: the X's press area (45 real px at the smallest scale, over the 44 px floor)
local CLOSE_DOT = 40 -- design px: the X's drawn circle inside it
local BOTTOM_GAP = 12 -- real px between the card and the screen's bottom
local EDGE = 16 -- real px from the side with no touch controls
-- Real px each side keeps clear on a touch screen: the thumbstick's right edge and the jump button's left edge, plus
-- a margin (TouchThumbstick and TouchJump in Roblox's PlayerModule; the UI gate's zones are the same).
local SMALL_SIDE = 500 -- real px: a screen whose short side is this or less gets the phone's smaller controls
local STICK_CLEAR = { small = 168, large = 180 }
local JUMP_CLEAR = { small = 103, large = 178 }

type Parts = {
	card: Frame,
	scale: UIScale,
	face: Frame,
	title: TextLabel,
	line: TextLabel,
	button: TextButton,
	icon: Frame,
	pad: UIPadding,
	picture: Frame,
	close: TextButton,
	padPress: TextLabel, -- (bubblePad) "X" on the mint button
	padClose: TextLabel, -- (bubblePad) "B" by the X
}

local parts: Parts? = nil
local shown: BubbleRules.Bubble? = nil
local pressed: (() -> ())? = nil
local gone: ((closed: boolean) -> ())? = nil
local drawnIcon: string? = nil -- the Icons name drawn on the button's picture
local drawnPicture: string? = nil -- (sudsQuickTip) the Icons name drawn beside the words
-- (showMePic, issue 4263, off by default) "Show me" carries the guide's arrow picture on its left, so a child who
-- cannot read sees the button points the way; the button grows by the picture's room. Any other button keeps its look.
local SHOW_PIC_FLAG = "showMePic"
local SHOW_PIC = "Pointer"
-- (bubblePics, issue 4268, off by default) a bubble button that carries its own word and no picture gets a tick
local OWN_PIC_FLAG = "bubblePics"
local OWN_PIC = "Check"
local OK_WIDTH = 110 -- design px: a quick tip's "OK!" button, narrower to make room for its picture

function SudsBubble.isShown(): boolean
	return shown ~= nil and LiveFlags.isOn(SudsBubble.FLAG)
end

function SudsBubble.current(): BubbleRules.Bubble?
	return shown
end

function SudsBubble.inSight(): boolean
	local p = parts
	return p ~= nil and p.card.Visible
end

local function viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1280, 720)
end

-- Where the card goes: its centre x and width in real px, from the screen and its touch controls; `more` design px
-- wider than usual where the screen has the room.
local function span(screen: Vector2, scale: number, more: number): (number, number)
	local lo, hi = EDGE, screen.X - EDGE
	if Comfort.input() == Enum.PreferredInput.Touch then
		local small = math.min(screen.X, screen.Y) <= SMALL_SIDE
		lo = if small then STICK_CLEAR.small else STICK_CLEAR.large
		hi = screen.X - (if small then JUMP_CLEAR.small else JUMP_CLEAR.large)
	end
	hi -= CLOSE / 2 * scale -- the X hangs half over the card's right edge
	local width = math.max(0, math.min((MAX_WIDTH + more) * scale, hi - lo))
	-- at join the viewport can still be 0 wide (issue 608): then hi is below lo, and the card just centres
	local left, right = lo + width / 2, hi - width / 2
	local centre = if right >= left then math.clamp(screen.X / 2, left, right) else screen.X / 2
	return centre, width
end

-- switch bubbleTitle: the title's width on one line at `size`, in design px (BubbleRules.fitTitle)
local function titleWidth(text: string, size: number): number
	return TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X
end
-- (switch bigTextHud, issue 4383) With Roblox's largest text the words were measured at their normal size, so a title
-- that wraps lay over the line under it. bigTitle gives the size and rows of a title there: the biggest size that keeps
-- it to TITLE_ROWS rows and no smaller than the line under it, else its full size over as many rows as it takes.
SudsBubble.BIG_FLAG = "bigTextHud"
local TITLE_ROWS = 2
-- The rows of `text` at design size `size` in `room`, and their height, as the player's text size draws them. Whether
-- GetTextSize counts that setting itself is not documented: one letter's height tells, so it is never counted twice.
local function drawnRows(text: string, size: number, room: number, grow: number): (number, number)
	local one = TextService:GetTextSize("A", size, Kit.FONT, Vector2.new(10000, 1000)).Y
	local counted = one > size * (1 + grow) / 2
	local high = TextService:GetTextSize(
		text,
		if counted then size else size * grow,
		Kit.FONT,
		Vector2.new(math.max(room, 1), 2000)
	).Y
	return math.max(1, math.floor(high / (size * grow) + 0.5)), high
end
local function bigTitle(
	text: string,
	size: number,
	least: number,
	room: number,
	grow: number
): (number, number)
	for fits = size, least, -1 do
		local rows = drawnRows(text, fits, room / BubbleRules.TITLE_SLACK, grow)
		if rows <= TITLE_ROWS then
			return fits, rows
		end
	end
	return size, (drawnRows(text, size, room / BubbleRules.TITLE_SLACK, grow))
end
local TITLE_LINE_H = 1.05 -- a wrapped title's row height, in text sizes
local wrapTitle: string? = nil -- a title the measure said fits on one line but Roblox drew cut (TextFits false)

local focus = false -- the wash screen (issue 856): a bubble that is up waits out of sight and comes back after
local lift = 0 -- real px the card sits higher, over the compact recap strip (issue 626)
-- (switch calmCards, issue 3164) the bottom of the top right pieces (coin pill, friend tag) in the card's
-- layer, in real px; set by UI. A card that waited for calm sits under them at the top right.
local calmTop: (() -> number)? = nil
local REFIT = 0.25 -- seconds: (bigTextTrue) the pieces above rest before the card is placed under them again
local CALM_GAP = 10 -- real px between those pieces and the card's X
local CALM_LOW = 0.72 -- of the screen's height: the lowest the top right card may reach

-- (bubblePad) the gamepad's X and B while the card shows on a gamepad; set by redraw
local padBound = false
local padPressed: () -> () = function() end
local padClosed: () -> () = function() end

local function onPad(
	_action: string,
	state: Enum.UserInputState,
	input: InputObject
): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if input.KeyCode == SudsBubble.PAD_PRESS then
		padPressed()
	else
		padClosed()
	end
	return Enum.ContextActionResult.Sink
end

local function bindPad(want: boolean)
	if want == padBound then
		return
	end
	padBound = want
	if want then
		ContextActionService:BindActionAtPriority(
			SudsBubble.PAD_ACTION,
			onPad,
			false,
			PAD_PRIORITY,
			SudsBubble.PAD_PRESS,
			SudsBubble.PAD_CLOSE
		)
	else
		ContextActionService:UnbindAction(SudsBubble.PAD_ACTION)
	end
end

-- Where the card stands now for whoever must keep clear of it (TownMapRules.CARD_FLAG, issue 4110): its corners in
-- screen px with the face's poke and the X's overhang counted, or nil while no card shows. Worked out from where
-- redraw put it, not read back from the card, whose pop-in is still scaling it.
local placedMin: Vector2? = nil
local placedMax: Vector2? = nil
local placeListeners: { (min: Vector2?, max: Vector2?) -> () } = {}

local function place(min: Vector2?, max: Vector2?)
	if min == placedMin and max == placedMax then
		return
	end
	placedMin, placedMax = min, max
	for _, listener in placeListeners do
		listener(min, max)
	end
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local current = shown
	local on = current ~= nil and LiveFlags.isOn(SudsBubble.FLAG) and not focus
	p.card.Visible = on
	local pad = on
		and LiveFlags.isOn(SudsBubble.PAD_FLAG)
		and Comfort.input() == Enum.PreferredInput.Gamepad
	p.padPress.Visible = pad
	p.padClose.Visible = pad
	if pad then
		-- (padNames) the button's picture on the controller in the player's hands
		PadKey.dress(p.padPress, SudsBubble.PAD_PRESS, "X", PAD_DOT)
		PadKey.dress(p.padClose, SudsBubble.PAD_CLOSE, "B", PAD_DOT)
	end
	-- (switch likeOneX, issue 3706; live bug hunt 2026-12-20 with a controller: "shows two close X buttons") the
	-- controller's X letter for the mint button sat on its top left corner, a dark disc like a second close X. With
	-- the switch on it stands inside the button, left of its word, so it reads as the button's own key.
	local inline = pad and LiveFlags.isOn(SudsBubble.ONE_X_FLAG)
	p.padPress.AnchorPoint = if inline then Vector2.new(0, 0.5) else Vector2.new(0.5, 0.5)
	p.padPress.Position = UDim2.fromOffset(4, 4) -- inline: placed with the button's padding below
	bindPad(pad)
	if not on or current == nil then
		place(nil, nil)
		return
	end
	local scale, short = Kit.screenScale()
	local s = if short then SIZES.short else SIZES.full
	local screen = viewport()
	-- (padWordRoom) the key's letter in the mint button takes this much more, and the card grows by it, not its words' room
	local letterRoom = if inline and LiveFlags.isOn(SudsBubble.PAD_WORD_FLAG)
		then PAD_DOT + PAD_WORD_GAP
		else 0
	local centre, width = span(screen, scale, letterRoom)
	-- (calmCards) a guide card that waited for calm is a small card at the top right
	local topRight = calmTop ~= nil and CalmCardRules.holds(current.id, LiveFlags.isOn)
	if topRight then
		width = math.min(width, (CalmCardRules.WIDTH + letterRoom) * scale)
	end
	-- (calmCards) the small card leaves Suds's face out: the thing's picture says what it is about
	local wordsLeft = PAD + if topRight then 0 else s.face + GAP
	p.face.Visible = not topRight
	local designWidth = width / scale
	p.scale.Scale = scale
	-- (sudsQuickTip) a picture of the thing between the words and a narrower OK button
	local pictureName = current.picture
	local buttonWidth = if pictureName and not current.showMe then OK_WIDTH else s.buttonWidth
	if
		current.showMe
		and current.button == nil
		and current.icon == nil
		and LiveFlags.isOn(SHOW_PIC_FLAG)
	then
		-- (showMePic) room for the arrow beside the words, measured as ButtonPic does
		buttonWidth = math.max(
			buttonWidth,
			ButtonPic.width(BubbleRules.SHOW_ME, if short then 24 else 26, s.button - 18)
		)
	end
	if current.button ~= nil and current.icon == nil and LiveFlags.isOn(OWN_PIC_FLAG) then
		-- (bubblePics) room for the tick beside a button's own word
		buttonWidth = math.max(
			buttonWidth,
			ButtonPic.width(current.button, if short then 24 else 26, s.button - 18)
		)
	end
	if letterRoom > 0 then
		-- (padWordRoom) the key's letter stands between the picture and the word; the button had no room for it, so the
		-- word ran under it and "Sure!" and "Show me" lost their first letter
		local word = current.button
			or if current.showMe then BubbleRules.SHOW_ME else BubbleRules.OK
		local needs = ButtonPic.width(word, if short then 24 else 26, s.button - 18)
		buttonWidth = math.max(buttonWidth, needs + letterRoom)
	end
	local pictureRoom = if pictureName then s.button + GAP else 0
	local wordsWidth = math.max(0, designWidth - wordsLeft - GAP - pictureRoom - buttonWidth - PAD)
	local buttonRow = false -- the button stands under the words, not beside them
	-- the card grows to hold the whole line when it wraps past two rows on a narrow phone (#835)
	local big = LiveFlags.isOn(SudsBubble.BIG_FLAG) and not TextRoom.holds(p.card)
	local grow = if big then Comfort.textScale(s.title) else 1
	local lineGrow = if big then Comfort.textScale(s.line) else 1
	local function lineHigh(room: number): number
		if grow > 1 then
			local _, high = drawnRows(current.line, s.line, room, lineGrow)
			return high * LINE_SLACK
		end
		return TextService:GetTextSize(
			current.line,
			s.line,
			Kit.FONT,
			Vector2.new(math.max(room, 1), 2000)
		).Y * LINE_SLACK
	end
	local function titleHigh(size: number, rows: number): number
		return if rows > 1 or grow > 1
			then math.ceil(size * grow * TITLE_LINE_H * rows)
			else s.title
	end
	local lineH = lineHigh(wordsWidth)
	-- switch bubbleTitle (issue 1182): a title too wide for one line wraps to two, and the card grows to hold them
	local titleSize, titleLines = s.title, 1
	if LiveFlags.isOn(BubbleRules.TITLE_FLAG) then
		titleSize, titleLines = BubbleRules.fitTitle(current.title, s.title, wordsWidth, titleWidth)
		if titleLines == 1 and wrapTitle == current.title then
			titleLines = 2 -- it fit by the measure but Roblox drew it cut (TextFits)
		end
		if grow > 1 then
			titleSize, titleLines = bigTitle(current.title, s.title, s.line, wordsWidth, grow)
		end
	end
	local titleH = titleHigh(titleSize, titleLines)
	local height = math.max(s.height, math.ceil(PAD * 2 + titleH + 4 + lineH))
	if grow > 1 and LiveFlags.isOn(BubbleRules.TITLE_FLAG) then
		-- (bigTextHud) words that would stand in a tall thin column beside the button take the card's whole width with
		-- the button on a row of its own under them, when that makes the card shorter
		local wide = math.max(0, designWidth - wordsLeft - PAD - CLOSE_DOT / 2)
		local size, rows = bigTitle(current.title, s.title, s.line, wide, grow)
		local high = titleHigh(size, rows)
		local line = lineHigh(wide)
		local tall = math.max(s.height, math.ceil(PAD * 2 + high + 4 + line + GAP + s.button))
		if tall < height then
			wordsWidth, titleSize, titleLines, titleH, lineH = wide, size, rows, high, line
			height = tall
			buttonRow = true
		end
	end
	p.card.Size = UDim2.fromOffset(designWidth, height)
	local holder = p.card.Parent
	local layer = if holder and holder:IsA("GuiObject")
		then (holder :: GuiObject).AbsoluteSize
		else screen
	-- (issue 3234) the holder's own padding (the TV's safe edge, 5% a side): a child's Position counts from inside it,
	-- so a place worked out on the whole screen put the card that far right and its button off a TV
	local padLeft, padRight = 0, 0
	local holderPad = if holder then holder:FindFirstChildOfClass("UIPadding") else nil
	if holderPad then
		padLeft = holderPad.PaddingLeft.Offset + holderPad.PaddingLeft.Scale * layer.X
		padRight = holderPad.PaddingRight.Offset + holderPad.PaddingRight.Scale * layer.X
	end
	local inside = layer.X - padLeft - padRight
	local origin = if holder and holder:IsA("GuiObject")
		then (holder :: GuiObject).AbsolutePosition
		else Vector2.zero
	local padTop, padBottom = 0, 0
	if holderPad then
		padTop = holderPad.PaddingTop.Offset + holderPad.PaddingTop.Scale * layer.Y
		padBottom = holderPad.PaddingBottom.Offset + holderPad.PaddingBottom.Scale * layer.Y
	end
	local over = CLOSE / 2 * scale -- the X hangs half out at the top right corner
	local calmY = if topRight and calmTop ~= nil
		then math.ceil(calmTop() + CALM_GAP + CLOSE / 2 * scale)
		else nil
	-- the top right only while the card ends above CALM_LOW of the screen (clear of the jump button); a tall piece
	-- above it (the starter ad on a short phone) sends it back to the bottom
	if calmY ~= nil and calmY + height * scale <= layer.Y * CALM_LOW then
		p.card.AnchorPoint = Vector2.new(1, 0)
		local right = math.floor(inside - EDGE - CLOSE / 2 * scale)
		p.card.Position = UDim2.fromOffset(right, calmY)
		local corner = origin + Vector2.new(padLeft + right, padTop + calmY)
		place(corner - Vector2.new(width, over), corner + Vector2.new(over, height * scale))
	else
		p.card.AnchorPoint = Vector2.new(0.5, 1)
		local middle = centre - padLeft
		if padLeft > 0 or padRight > 0 then
			-- the whole card, and its X at the right corner, inside the padded room
			local half = width / 2
			middle = math.max(math.min(middle, inside - half - CLOSE / 2 * scale), half)
		end
		p.card.Position = UDim2.new(0, middle, 1, -BOTTOM_GAP - lift)
		local foot = origin + Vector2.new(padLeft + middle, layer.Y - padBottom - BOTTOM_GAP - lift)
		place(
			foot - Vector2.new(width / 2, (height + s.poke) * scale),
			foot + Vector2.new(width / 2 + over, 0)
		)
	end

	p.face.Size = UDim2.fromOffset(s.face, s.face)
	p.face.BackgroundColor3 = if LiveFlags.isOn(BubbleRules.QUICK_FLAG)
		then FACE_PINK
		else FACE_FILL
	-- The face sits on the card's left with its top s.poke above the card's top edge.
	p.face.Position = UDim2.fromOffset(PAD, -s.poke)

	p.title.Position = UDim2.fromOffset(wordsLeft, PAD - 2)
	p.title.Size = UDim2.fromOffset(wordsWidth, titleH + 6)
	p.title.Text = current.title
	if LiveFlags.isOn(BubbleRules.TITLE_FLAG) then
		local limit = p.title:FindFirstChildOfClass("UITextSizeConstraint")
		if limit then
			limit:Destroy()
		end
		p.title.TextScaled = false
		p.title.TextSize = titleSize
		p.title.TextWrapped = titleLines > 1
		p.title.TextTruncate = Enum.TextTruncate.AtEnd
	else
		Kit.shrinkToFit(p.title, s.title)
	end
	p.line.Position = UDim2.fromOffset(wordsLeft, PAD + titleH + 4)
	p.line.Size = UDim2.fromOffset(
		wordsWidth,
		if buttonRow then math.ceil(lineH) else height - PAD * 2 - titleH - 4
	)
	p.line.Text = current.line
	p.line.TextSize = s.line

	p.button.Size = UDim2.fromOffset(buttonWidth, s.button)
	p.button.Position = UDim2.fromOffset(designWidth - PAD - buttonWidth, height - PAD - s.button)
	p.picture.Visible = pictureName ~= nil
	if pictureName ~= nil then
		if drawnPicture ~= pictureName then
			drawnPicture = pictureName
			Icons.draw(pictureName, p.picture)
		end
		p.picture.Size = UDim2.fromOffset(s.button, s.button)
		p.picture.Position = UDim2.fromOffset(
			designWidth - PAD - buttonWidth - GAP - s.button,
			if buttonRow then height - PAD - s.button else (height - s.button) / 2
		)
	end
	p.button.Text = current.button or if current.showMe then BubbleRules.SHOW_ME else BubbleRules.OK
	p.button.TextSize = if short then 24 else 26
	-- a picture on the button's left (issue 2299), the word moved right to make room
	local name = if current.icon then SudsBubble.ICONS[current.icon] else nil
	if
		name == nil
		and current.showMe
		and current.button == nil
		and LiveFlags.isOn(SHOW_PIC_FLAG)
	then
		name = SHOW_PIC -- (showMePic, issue 4263) "Show me" with the guide's own arrow, for a child who cannot read
	end
	if name == nil and current.button ~= nil and LiveFlags.isOn(OWN_PIC_FLAG) then
		name = OWN_PIC -- (bubblePics, issue 4268) a button with its own word ("Sure!") says yes with a tick
	end
	local iconSize = s.button - 18
	p.icon.Visible = name ~= nil
	if name ~= nil and drawnIcon ~= name then
		drawnIcon = name
		Icons.draw(name, p.icon)
	end
	p.icon.Size = UDim2.fromOffset(iconSize, iconSize)
	local padLeft = if p.icon.Visible then iconSize + 6 else 0
	if inline then
		-- (likeOneX) the key's letter left of the word (after the picture when there is one)
		local keyRoom = if letterRoom > 0 then letterRoom else PAD_DOT + 4
		p.padPress.Position = UDim2.new(0, 8 + padLeft - (padLeft + keyRoom), 0.5, 0)
		padLeft += keyRoom
	end
	p.pad.PaddingLeft = UDim.new(0, padLeft)
	p.icon.Position = UDim2.new(0, 8 - padLeft, 0.5, 0) -- the padding moves children too: put it back at 8 px
end

-- Takes the card away and runs the gone callback of the bubble that was up, once.
local function takeAway(closed: boolean)
	local after = gone
	shown, pressed, gone = nil, nil, nil
	redraw()
	if after then
		after(closed)
	end
end

-- The wash screen (issue 856): true keeps the card out of sight. Its bubble stays current, so its callbacks still run
-- once, and it shows again when the screen ends.
function SudsBubble.setFocus(on: boolean)
	if focus ~= on then
		focus = on
		redraw()
	end
end

function SudsBubble.hide()
	if shown ~= nil then
		takeAway(false)
	end
end

function SudsBubble.show(
	bubble: BubbleRules.Bubble,
	onPress: (() -> ())?,
	onGone: ((closed: boolean) -> ())?
)
	SudsBubble.hide()
	shown = bubble
	pressed = onPress
	gone = onGone
	redraw()
	local p = parts
	if p and SudsBubble.isShown() then
		Motion.popIn(p.card) -- trial springs, switch springUi (#183)
	end
end

local function chunky(name: string, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.Font = Kit.FONT
	b.TextColor3 = Kit.WHITE
	b.TextStrokeColor3 = Kit.INK
	b.TextStrokeTransparency = 0 -- a solid ink edge: white on bright mint needs it to read on a phone
	Kit.minText(b)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(MINT_TOP, MINT_BOTTOM)
	g.Parent = b
	Kit.corner(b, UDim.new(0, 16))
	local stroke = Kit.stroke(b, 4)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = parent
	Motion.press(b) -- trial springs, switch springUi (#183)
	return b
end

function SudsBubble.build(root: Frame)
	local card = Instance.new("Frame")
	card.Name = "SudsBubble"
	TextRoom.hold(card) -- (bigTextTrue) grown on a phone the card reached over the goal card
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.BackgroundColor3 = Kit.CREAM
	card.BorderSizePixel = 0
	card.Visible = false
	Comfort.backdrop(card, 0.04)
	Kit.corner(card, UDim.new(0, 24))
	Kit.stroke(card, 4)
	local scale = Instance.new("UIScale")
	scale.Name = "BubbleScale"
	scale.Parent = card

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundColor3 = FACE_FILL
	face.BorderSizePixel = 0
	Kit.corner(face, UDim.new(0.5, 0))
	Kit.stroke(face, 4)
	face.Parent = card
	Portraits.draw(SudsRules.NAME, "Common", face, true)

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Font = Kit.FONT
	title.TextColor3 = Kit.INK
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Center
	title.Parent = card
	-- switch bubbleTitle: a one-line title Roblox draws cut, though it fit by the measure, wraps on the next draw
	title:GetPropertyChangedSignal("TextFits"):Connect(function()
		if
			LiveFlags.isOn(BubbleRules.TITLE_FLAG)
			and not title.TextFits
			and not title.TextWrapped
			and title.Text ~= ""
			and wrapTitle ~= title.Text
		then
			wrapTitle = title.Text
			redraw()
		end
	end)

	local line = Instance.new("TextLabel")
	line.Name = "Line"
	line.BackgroundTransparency = 1
	line.FontFace = Kit.BODY_FACE
	line.TextColor3 = Kit.INK_SOFT
	line.TextWrapped = true
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextYAlignment = Enum.TextYAlignment.Top
	line.Parent = card

	local button = chunky("Go", card)
	local icon = Instance.new("Frame")
	icon.Name = "Picture"
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 8, 0.5, 0)
	icon.BackgroundTransparency = 1
	icon.Visible = false
	icon.Parent = button
	local pad = Instance.new("UIPadding")
	pad.Parent = button
	-- (sudsQuickTip) the thing the tip is about, as a picture: little kids read the picture, not the words
	local picture = Instance.new("Frame")
	picture.Name = "TipPicture"
	picture.BackgroundTransparency = 1
	picture.Visible = false
	picture.Parent = card
	local function press()
		local fn = pressed
		pressed = nil
		if fn then
			fn() -- the press first (it points the way), then whatever waits for the card to go
		end
		SudsBubble.hide()
	end
	button.Activated:Connect(press)
	padPressed = press

	-- The small X: a 40 px ink-edged circle centred on the card's top right corner, in a 60 px press area.
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(0.5, 0.5)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromOffset(CLOSE, CLOSE)
	close.BackgroundTransparency = 1
	close.Text = ""
	close.Parent = card
	local dot = Instance.new("TextLabel")
	dot.Name = "Dot"
	TextRoom.hold(dot, true) -- (bigTextTrue) a grown X spilt over its ring
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(CLOSE_DOT, CLOSE_DOT)
	dot.BackgroundColor3 = Kit.WHITE
	dot.Font = Kit.FONT
	dot.Text = "X"
	dot.TextColor3 = Kit.INK
	dot.TextSize = 22
	Kit.corner(dot, UDim.new(0.5, 0))
	local ring = Kit.stroke(dot, 3)
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border -- the ring round the dot, not round the X
	dot.Parent = close
	local function closeIt()
		if shown ~= nil then
			takeAway(true)
		end
	end
	close.Activated:Connect(closeIt)
	padClosed = closeIt

	-- (bubblePad) the controller's button letters: a dark disc with a white letter, at the mint button's top left
	-- corner and beside the X, shown only on a gamepad
	local function padLetter(name: string, letter: string, parent: Instance): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Size = UDim2.fromOffset(PAD_DOT, PAD_DOT)
		l.BackgroundColor3 = PAD_INK
		l.Font = Kit.FONT
		l.Text = letter
		l.TextColor3 = Kit.WHITE
		-- the letter keeps its size at every player text size (textSizeFit): at Largest a 30 px letter spilt its 30 px
		-- disc (issue 3045)
		l.TextSize = Kit.keepText(20)
		l.ZIndex = 4
		l.Visible = false
		Kit.corner(l, UDim.new(0.5, 0))
		local edge = Kit.stroke(l, 2)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = Kit.WHITE
		l.Parent = parent
		return l
	end
	local padPress = padLetter("PadPress", "X", button)
	padPress.Position = UDim2.fromOffset(4, 4)
	local padClose = padLetter("PadClose", "B", close)
	padClose.Position = UDim2.new(0, -2, 0.5, 0) -- left of the X's dot, on the card's top edge

	parts = {
		card = card,
		scale = scale,
		face = face,
		title = title,
		line = line,
		button = button,
		icon = icon,
		pad = pad,
		picture = picture,
		close = close,
		padPress = padPress,
		padClose = padClose,
	}
	card.Parent = root
	ButtonInk.watch(card, ButtonInk.REACH_FLAG) -- "Show me" in the windows' thick ink outline (issue 1463)

	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	Comfort.onInputChanged(function()
		redraw()
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SudsBubble.FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SudsBubble.PAD_FLAG)
		:Connect(redraw)
end

-- (switch calmCards, issue 3164) `fn` gives the bottom of the top right pieces in real px: a card that waited for calm
-- sits under them.
function SudsBubble.atTopRight(): boolean
	local p = parts
	return p ~= nil and p.card.Visible and p.card.AnchorPoint.Y == 0
end

-- (TownMapRules.CARD_FLAG, issue 4110) fn(min, max) each time the card's place on screen changes: its corners in
-- screen px, or nil for both once no card shows. Told at once of a card that is already up.
function SudsBubble.onPlaced(fn: (min: Vector2?, max: Vector2?) -> ())
	table.insert(placeListeners, fn)
	if placedMin ~= nil then
		fn(placedMin, placedMax)
	end
end

-- (crateNotes, issue 5137) the card's corners now, nil with none up.
function SudsBubble.placed(): (Vector2?, Vector2?)
	return placedMin, placedMax
end

function SudsBubble.setCalmTop(fn: (() -> number)?)
	calmTop = fn
	redraw()
end

-- (bigTextTrue, issue 4512) The top right pieces changed height while a card stands under them: with the text size
-- changed in Roblox's menu the goal card grew under "Find us again!". Looked at once their new layout is in.
local refitWaits = false
function SudsBubble.refit()
	if refitWaits or shown == nil or calmTop == nil or not LiveFlags.isOn(Comfort.TRUE_FLAG) then
		return
	end
	refitWaits = true
	task.delay(REFIT, function()
		refitWaits = false
		redraw()
	end)
end

-- Lifts the card `px` real px higher, so it sits above the compact recap strip and never over it (issue 626).
function SudsBubble.setLift(px: number)
	local value = math.max(0, math.floor(px))
	if value ~= lift then
		lift = value
		redraw()
	end
end

return SudsBubble
