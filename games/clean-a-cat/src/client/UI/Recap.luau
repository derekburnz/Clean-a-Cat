--!strict
-- Recap: the card after a customer's cat goes home (#224), from Design-Agent's draft (recap.html, full and compact).
-- Behind the live switch recapCard, off by default: while it is off nothing here shows.
--
--   Recap.build(root)            makes the card and the strip once, inside the starter HUD's root
--   Recap.show(recap, onClose)   shows a RecapRules.Recap: the full card or the slim strip, as recap.full says
--   Recap.close(how?, pick?)     hides it and calls that show's onClose once, with how it closed (washUiFixes:
--                                WashUiFixesRules.NEXT for Next cat, CLOSE for the X; nil otherwise) and, for a
--                                tap on a waiting cat's face (recapPick, RecapPickRules.PICK), that cat
--   Recap.setPick(cards, pickable)   the waiting cats and the places the server would take (switch recapPick,
--                                issue 3195): up to three faces in a pill beside Next cat on a customer's card
--   Recap.pickReady              set by the caller: whether the cat at a counter place is out of its crate
--   Recap.hire                   set by the caller (recapHire, issue 5168; recapDaily, 5354; recapShampoo, 5416): the
--                                quest's own way now (RecapHireRules.WAYS) or nil; its button then stands where the faces do, and a tap
--                                closes the card with the way's `how`
--   Recap.gift, giftSeen         set by the caller (tomorrowRecap, issue 5316): tomorrow's gift for the card that opens now,
--                                or nil, and told once it is on screen. That card shows it big in the coin rows' place
--   Recap.isOpen()
--   Recap.setHidden(on)          hides the card or strip while a window is open over it, without closing it: opening
--                                the Cat Index or Settings is not "Next cat" (Review-QA); UI shows it again once
--                                that window closes
--   Recap.sideShown()            true while the full card shows in its side place (switch recapSide)
--   Recap.onShownChanged(fn)     fn runs each time the card or strip shows, hides or moves
--   Recap.padNext()              (padKeep, issue 3294) the Next cat button that shows now (card or strip) or nil,
--                                and the recap's layer, for a gamepad's first pick (UI/init, GamepadNav.focus)
--
-- (issue 1175) A customer's cat that walks home is not hidden
-- behind the card: the card is open at once but draws only when the walk-out has played (CatWalkOut.left, at most
-- WALK_WAIT seconds).
--
-- The full card: the cat's portrait, name, rarity chip and a New! chip beside it (never on the star badge), the spa
-- stars it earned, one row per coin source (rows worth 0 are left out) and the total, then Next cat. The strip is the
-- same news in one line at the bottom centre. Only Next cat or the X closes it: no countdown, nothing closes by
-- itself, so it is a natural place to stop. Both are laid out in design pixels and scaled like the HUD (Kit).
--
-- With the switch recapSide on (off by default, Design-Agent's recap.html "side"), the full card is a narrow column
-- at the left, vertically centred under Roblox's top bar, with no dim, so the clean cat stays in view in the middle:
-- the portrait with the name, stars and chips beside it, then the rows, the total and a full-width Next cat. On a
-- short screen it is narrower, with the total and Next cat side by side, and it waits for the close-up wash camera's
-- slide (Recap.sideOnPhones) before a phone uses it. It stays on the left on every screen, away
-- from the bottom right corner where Roblox's badge note shows, and UI hides the phone's thumbstick and jump button
-- while it shows, so its button is never under them. The strip is unchanged.
-- UI never fires remotes: the caller's onClose does (RecapController asks for the next cat).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FiveStarRules = require(Shared:WaitForChild("FiveStarRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local RecapCalmRules = require(Shared:WaitForChild("RecapCalmRules"))
local RecapClaimRules = require(Shared:WaitForChild("RecapClaimRules"))
local RecapEvenRules = require(Shared:WaitForChild("RecapEvenRules"))
local RecapHireRules = require(Shared:WaitForChild("RecapHireRules"))
local RecapMiddleRules = require(Shared:WaitForChild("RecapMiddleRules"))
local RecapPickRules = require(Shared:WaitForChild("RecapPickRules"))
local RecapPickWideRules = require(Shared:WaitForChild("RecapPickWideRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local RecapStarsRules = require(Shared:WaitForChild("RecapStarsRules"))
local RecapTidyRules = require(Shared:WaitForChild("RecapTidyRules"))
local ReturnGiftRules = require(Shared:WaitForChild("ReturnGiftRules"))
local Settle = require(Shared:WaitForChild("Settle"))

local ButtonInk = require(script.Parent:WaitForChild("ButtonInk"))
local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local CatWalkOut = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CatWalkOut"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MomentOffer = require(script.Parent:WaitForChild("MomentOffer"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local RarityTag = require(script.Parent:WaitForChild("RarityTag"))
local RecapBeforeAfter = require(script.Parent:WaitForChild("RecapBeforeAfter"))
local RecapMore = require(script.Parent:WaitForChild("RecapMore"))
local RecapStars = require(script.Parent:WaitForChild("RecapStars"))
local TomorrowCard = require(script.Parent:WaitForChild("TomorrowCard"))

local Recap = {}

-- HUD pieces the card's X must not cover (the coin pill; UI/init sets it to HUD.topRight, as for Window.avoid).
Recap.avoid = nil :: (() -> { GuiObject })?
local CLOSE_OUT = UDim2.new(1, 20, 0, -20) -- the X over the card's top right corner
local CLOSE_IN = UDim2.new(1, -8, 0, 8) -- tucked into the corner, when out it would cover the coins (issue 873)

-- Whether two screen boxes overlap.
local function overlaps(a: GuiObject, b: GuiObject): boolean
	local a0, a1 = a.AbsolutePosition, a.AbsolutePosition + a.AbsoluteSize
	local b0, b1 = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
	return a0.X < b1.X and a1.X > b0.X and a0.Y < b1.Y and a1.Y > b0.Y
end

-- (switch recapMiddle, issue 3223) set by redraw while the middle card is drawn as one frame in the middle of the room:
-- the frame's height and body padding (design px) for `steady`, and whether the card is the wide one (for the faces)
-- (`width` on a phone only: there every card is the wide one and Next cat ends its foot at the frame's right end)
local midRef: { height: number, pad: number, width: number? }? = nil
local wideNow = false

-- The X sits over the card's corner, unless there it would cover the coin pill on a small phone: then it tucks in.
local function placeClose(close: GuiObject)
	close.Position = CLOSE_OUT
	if midRef then
		-- (recapMiddle) the coin pill steps away for the card (UI/init), so the X only tucks in when a card taller
		-- than the room (the largest text size) would put it above the room's top
		local layer = close:FindFirstAncestor("Recap")
		if
			layer
			and layer:IsA("GuiObject")
			and close.AbsolutePosition.Y < layer.AbsolutePosition.Y
		then
			close.Position = CLOSE_IN
		end
		return
	end
	local avoid = Recap.avoid
	if not avoid then
		return
	end
	for _, piece in avoid() do
		if piece.Visible and overlaps(close, piece) then
			close.Position = CLOSE_IN
			return
		end
	end
end

Recap.FLAG = "recapCard"
Recap.SIDE_FLAG = "recapSide"
-- (issue 3002: in Studio on an iPhone 14 a customer's Next cat grew 510 px wide and ran off the
-- card and the screen) Next cat beside the total gets a width measured from its words, not AutomaticSize: Studio grew
-- the button around its full-size ink words (ButtonInk) as it did the Build tabs (issue 2836)
-- (switch sudsFill, issue 3706) the "Meet Suds!" card has no rows, so it does not keep the four row card's height
Recap.SUDS_FILL_FLAG = "sudsFill"
local NEXT_PAD = 28 -- design px each side of Next cat's words (its UIPadding)
-- (claimPic, issue 4263, off by default) the coin picture on the card's Claim! button, left of its word, so a child
-- who cannot read sees what the button gives; Suds's "Open the spa!" gets the spa's house. `set` shows the picture
-- `icon` (nil hides it) and gives the words' left padding its size.
local ClaimPic = {
	FLAG = "claimPic",
	ICON = "Coins",
	SPA_ICON = "Home", -- Suds's naming card, "Open the spa!": the spa's own house picture
	EDGE = 8, -- design px from the button's left edge to the picture
	GAP = 6, -- design px between the picture and the words
	set = function(button: TextButton, icon: string?, side: number, pad: number)
		local padding = button:FindFirstChildOfClass("UIPadding") :: UIPadding?
		local pic = button:FindFirstChild("ClaimPic") :: Frame?
		if padding == nil then
			return
		end
		if icon == nil then
			if pic then
				pic.Visible = false
			end
			padding.PaddingLeft = UDim.new(0, NEXT_PAD)
			return
		end
		if pic == nil then
			local made = Instance.new("Frame")
			made.Name = "ClaimPic"
			made.BackgroundTransparency = 1
			made.BorderSizePixel = 0
			made.AnchorPoint = Vector2.new(0, 0.5)
			made.Active = false
			made.Parent = button
			pic = made
		end
		local p = pic :: Frame
		if p:GetAttribute("Drawn") ~= icon then
			p:SetAttribute("Drawn", icon)
			Icons.draw(icon, p)
		end
		p.Visible = true
		p.ZIndex = button.ZIndex + 1
		p.Size = UDim2.fromOffset(side, side)
		padding.PaddingLeft = UDim.new(0, pad)
		-- the padding moves children too: put the picture back at EDGE from the button's own left edge
		p.Position = UDim2.new(0, 8 - pad, 0.5, 0)
	end,
}
local NEXT_SLACK = 1.2 -- a phone draws the words about 15% wider than TextService measures (issue 2483)
local NEXT_FLOOR = 19 -- design px: Kit's text floor, the least the words draw at
Recap.WALK_WAIT = 3 -- seconds at most
-- True once the close-up wash camera slides the cat clear of the side card on a phone (Design-Agent); the UI gate
-- sets it to check the phone layout.
Recap.sideOnPhones = false

local MAX_STARS_SHOWN = 5
-- speed: the stars it earned; early: picked in the first tenth of its heart bar; dirt: the extra steps; bow: the bow tier (tuning.md)
local ROW_ICONS = {
	wash = "Paw",
	tip = "Heart",
	bonus = "Station",
	speed = "Star",
	early = "Sparkle",
	dirt = "Mud",
	bow = "Bow",
	beat = "Perfume", -- the perfume's circles hit in time (switch perfumeBeat, issue 4730)
	pass = "Coins", -- 2x Coins and the Golden Sponge (switch passes)
	friends = "Helper", -- "Friends here", the friend bonus (switch friendBonus, issue 520)
	plus = "PlusMark", -- "Roblox Plus", the members' coins (switch plusPerks, issue 2531): the gold + drawn in code
	bonuses = "TabUpgrades", -- (recapStars, issue 4762) the small bonuses in one row
} :: { [string]: string }
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local RED_TOP, RED_BOTTOM = Color3.fromHex("FF7062"), Color3.fromHex("E83A3A")
local NEW_PINK = Color3.fromHex("FF86CF")
local TOTAL_FILL, TOTAL_LINE = Color3.fromHex("FFF1C7"), Color3.fromHex("F0CF6B")
local BACKDROP = Color3.fromRGB(36, 16, 56)
local BODY_GAP = 22 -- design px between the portrait column and the rows
local STRIP_LIFT = 28 -- design px from the bottom
local STRIP_SHIFT = 34 -- design px right on a short screen: clear of the touch thumbstick (Review-QA on #229)
local CHIP_GAP = 6 -- design px between the rarity and New! chips
local TITLE = "Great job!"
local TITLE_SCORED = "Nice wash!" -- (fiveStars, issue 1751) at any score out of 5
local FIVE_STAR_MIN = 14 -- design px: the least a star place shrinks to
local NEXT_CAT = "Next cat"
local PICK_LOOK_SECONDS = 0.5 -- (recapPick) how often an open card's pill looks at the counter again
local WELCOME = "He's your spa cat now!" -- the naming card only (#285)
local OPEN_SPA = "Open the spa!" -- the naming card's button: the first customer comes next
local TOPBAR_SHIFT = 33 -- real px: the card sits a little below the middle, clear of Roblox's top bar
local SIDE_LEFT = { side = 22, sideShort = 14 } -- design px from the left edge
-- design px under Roblox's top bar and above the bottom edge (recap.html): the side card is centred between them.
-- The HUD's root already starts under the top bar.
local SIDE_TOP_GAP, SIDE_BOTTOM_GAP = 12, 18

-- Sizes in design pixels: full, then compact for a short screen.
local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 38,
		badge = 96,
		who = 230,
		tile = 210,
		name = 30,
		chip = 30,
		chipText = 19,
		star = 60,
		starText = 30,
		row = 40,
		rowText = 20,
		rowIcon = 26,
		rowValue = 22,
		total = 34,
		totalIcon = 48,
		button = 64,
		buttonText = 28,
		pad = 22,
	},
	short = {
		width = 700,
		band = 56,
		title = 32,
		badge = 80,
		who = 150,
		tile = 128,
		name = 26,
		chip = 28,
		chipText = 19,
		star = 40,
		starText = 26,
		row = 34,
		rowText = 19,
		rowIcon = 24,
		rowValue = 22,
		total = 30,
		totalIcon = 48,
		button = 60,
		buttonText = 26,
		pad = 14,
	},
	-- The side column (switch recapSide): the who row is the portrait (tile) with the name, stars and chips beside it.
	side = {
		width = 430,
		band = 62,
		title = 32,
		badge = 0,
		who = 14, -- the gap between the portrait and the words beside it
		tile = 112,
		name = 30,
		chip = 28,
		chipText = 17,
		star = 30,
		starText = 22,
		row = 36,
		rowText = 18,
		rowIcon = 24,
		rowValue = 20,
		total = 30,
		totalIcon = 48,
		button = 60,
		buttonText = 28,
		pad = 16,
	},
	sideShort = {
		width = 330, -- a phone held sideways (recap.html): it fits under the top bar on the smallest one
		band = 46,
		title = 27,
		badge = 0,
		who = 10,
		tile = 76,
		name = 24,
		chip = 22,
		chipText = 15,
		star = 22,
		starText = 17,
		row = 28,
		rowText = 15,
		rowIcon = 22,
		rowValue = 19,
		total = 24,
		totalIcon = 48,
		button = 60, -- 45 real px on a phone: the tap minimum is 44
		buttonText = 22,
		pad = 10,
	},
}
type Sizes = typeof(SIZES.full)
-- (switch recapBeforeAfter, issue 3093) a picture's side in the before and after pair, design px, per layout. The
-- pair sits where the one portrait was: the middle card's portrait column grows to hold it, the side card grows wider
-- by what it adds, so the rows, stars and Next cat keep their room. Each is 48 real px or more at the smallest scale.
local PAIR_SIDE = { full = 100, short = 72, side = 84, sideShort = 64, strip = 64 }
local SIDE_GAP = { side = 8, sideShort = 6 } -- design px between the side card's parts
-- On a short screen a card with more than PAIR_ABOVE coin rows shows them two to a line on a wider card, so Next cat
-- stays on screen (issue 991: eight rows put it under the bottom of an iPhone 13).
local PAIR_ABOVE = 4
local PAIR_WIDER = 180 -- design px the card widens by for the second row in a line
local PAIR_GAP = 6 -- design px between the two rows of a line
local LIFT_EDGE = 4 -- real px kept clear under a card that had to rise

local STRIP =
	{ tile = 64, star = 30, starText = 22, got = 28, gotIcon = 48, button = 60, buttonText = 24 }
-- (issue 3120) the strip's gap between its four pieces, and the least it closes to (with the two below) when the strip would pass the
-- screen's side (a star split wash at Largest text on a 667 x 375 phone ran Next cat 8.8 px off); only past that
-- does the whole strip scale down. STRIP_EDGE is the real px kept clear at each side.
local STRIP_GAP, STRIP_GAP_MIN = 12, 4
local STRIP_NEXT_PAD, STRIP_NEXT_PAD_MIN = 20, 10 -- Next cat's words to its sides
local STRIP_STAR_GAP, STRIP_STAR_GAP_MIN = 4, 2
local STRIP_SHIFT_MIN = 14 -- design px: a wide strip's left end is already far left, so it gives up some of its shift
local STRIP_EDGE = 6
local STRIP_TAP_MIN = 44.5 -- real px: Next cat's least height (44 and a little for rounding)

type Parts = {
	layer: Frame,
	backdrop: Frame,
	cardHolder: Frame,
	cardScale: UIScale,
	card: Frame,
	band: Frame,
	title: TextLabel,
	badge: Frame,
	close: TextButton,
	body: Frame,
	bodyPad: UIPadding,
	bodyList: UIListLayout,
	who: Frame,
	whoList: UIListLayout,
	info: Frame,
	tileBox: Frame,
	name: TextLabel,
	chipRow: Frame,
	chipList: UIListLayout,
	rarityChip: Frame,
	rarityText: TextLabel,
	newChip: Frame,
	newText: TextLabel,
	right: Frame,
	stars: Frame,
	starsList: UIListLayout,
	welcome: TextLabel,
	rows: Frame,
	rowsBox: Frame,
	rowsScroll: ScrollingFrame,
	rowsList: UIListLayout,
	giftBox: Frame,
	foot: Frame,
	footList: UIListLayout,
	offerSpot: Frame,
	total: Frame,
	totalIcon: Frame,
	totalText: TextLabel,
	next: TextButton,
	stripScale: UIScale,
	strip: Frame,
	stripTile: Frame,
	stripList: UIListLayout,
	stripNextPad: UIPadding,
	stripStars: Frame,
	stripGotIcon: Frame,
	stripGot: TextLabel,
	stripNext: TextButton,
	pickScale: UIScale,
	pick: Frame,
	pickSay: TextLabel,
	pickPill: Frame,
	pickIn: Frame,
}

local parts: Parts? = nil
local shown: RecapRules.Recap? = nil
local offerFor: MomentOffer.Offer? = nil -- (momentOffer) the coin pass this recap may offer, picked once as it opens
local offerTold = false -- it has been on screen
local giftFor: ReturnGiftRules.Pic? = nil -- (tomorrowRecap) tomorrow's gift on this recap, picked once as it opens
local OFFER_TILE = 0.6 -- the portrait keeps at least this much of its side beside the offer
local onClosed: ((how: string?, pick: RecapPickRules.Pick?) -> ())? = nil
local hidden = false -- a window is open over it (Recap.setHidden)
local waiting = false -- open, but not drawn until the cat's walk-out has played (Recap.show)
local wasShown: string? = nil -- what onShownChanged last told: nil, "card", "side" or "strip"
local shownListeners: { () -> () } = {}
-- (switch claimCoins, issue 3770) told as a card closes, while its total still shows: how, the recap, the total's
-- middle in real px (nil when the full card is not what shows)
local closingListeners: { (how: string?, recap: RecapRules.Recap, from: Vector2?) -> () } = {}
local wipedFor: RecapRules.Recap? = nil -- (recapBeforeAfter) the recap whose wipe has played: once per show
-- (switch recapPick, issue 3195) the waiting cats as UI.setQueue last gave them, and the pill as it is drawn now
local pickCards: { RecapPickRules.Card } = {}
local pickable: { [number]: boolean } = {}
local pickKey = ""
local pickInKey = "" -- (recapPickWide, issue 3212) the faces inside the wide card, as drawn now
-- Whether the cat at counter place `place` sits there, out of its crate (RecapController sets it from
-- CarryController); while it is nil no face shows.
Recap.pickReady = nil :: ((place: number) -> boolean)?
Recap.hire = nil :: (() -> (RecapHireRules.Way?, number?))?
Recap.gift = nil :: (() -> ReturnGiftRules.Pic?)?
Recap.giftSeen = nil :: (() -> ())?

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function list(
	parent: Instance,
	horizontal: boolean,
	gap: number,
	centre: boolean?
): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = if centre
		then Enum.HorizontalAlignment.Center
		else Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local function padding(parent: Instance, x: number, y: number): UIPadding
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, x), UDim.new(0, x)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, y), UDim.new(0, y)
	pad.Parent = parent
	return pad
end

local function gradient(parent: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
end

-- Ink words on cream, or gold-ink numbers (no outline: they sit on a light card).
local function words(name: string, parent: Instance, font: Enum.Font, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextColor3 = colour
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	Kit.minText(label)
	label.Parent = parent
	return label
end

-- A chunky button: ink outline, a two-tone face and outlined words (the screens' .btn).
local function chunky(
	name: string,
	text: string,
	parent: Instance,
	top: Color3,
	bottom: Color3
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.Font = Kit.FONT
	b.Text = text
	b.TextColor3 = Kit.WHITE
	b.TextStrokeColor3 = Kit.INK
	b.TextStrokeTransparency = 0 -- a solid ink edge: white on bright green or red needs it to read on a phone
	Kit.minText(b)
	gradient(b, top, bottom)
	Kit.corner(b, UDim.new(0, 16))
	local s = Kit.stroke(b, 4)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = parent
	Motion.press(b) -- trial springs, switch springUi (#183)
	return b
end

local function chip(name: string, parent: Instance, fill: Color3, order: number): (Frame, TextLabel)
	local c = frame(name, parent)
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = fill
	c.AutomaticSize = Enum.AutomaticSize.X
	c.LayoutOrder = order
	Kit.corner(c, UDim.new(0.5, 0))
	Kit.stroke(c, 2)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = c
	local text = Kit.outlined("Text", c)
	text.AnchorPoint = Vector2.new(0, 0.5)
	text.Position = UDim2.fromScale(0, 0.5)
	return c, text
end

local STARS_PLAIN_FLAG = "starsPlain"

-- (starSplit, issue 1750) A rarer cat's extra stars: a small pill in the cat's rarity colour with a star and "+N",
-- after the wash's own stars, so the stars drawn never disagree with the number.
local function drawBonus(
	holder: Frame,
	extra: number,
	rarity: string,
	size: number,
	textSize: number
)
	local pill = frame("Bonus", holder)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = Kit.RARITY[rarity] or Kit.RARITY.Common
	pill.AutomaticSize = Enum.AutomaticSize.X
	-- (textSizeFit, issue 2982) taller, with a longer end, by what the player's text size adds to the words
	local grow = Kit.textGrow(textSize)
	pill.Size = UDim2.fromOffset(0, size + grow)
	pill.LayoutOrder = MAX_STARS_SHOWN + 1
	Kit.corner(pill, UDim.new(0.5, 0))
	Kit.stroke(pill, 2)
	Kit.rim(pill, rarity, Kit.INK)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 10 + grow)
	pad.Parent = pill
	list(pill, true, 2)
	local star = frame("Star", pill)
	star.Size = UDim2.fromOffset(size - 6, size - 6)
	star.LayoutOrder = 1
	Icons.draw("Star", star)
	local text = Kit.outlined("Text", pill)
	text.LayoutOrder = 2
	text.TextSize = textSize
	text.Text = `+{extra}`
end

-- Fills `holder` with `count` stars of `size` design px, then "+N stars"; a `score` (the opening's kitten, #285)
-- adds nothing to the spa, so it says "N stars". With starSplit, `recap` splits the stars into the wash's own (drawn)
-- and a rarer cat's extra (a "+N" pill); the words still give the total the spa earned.
local function drawStars(
	holder: Frame,
	count: number,
	size: number,
	textSize: number,
	score: boolean?,
	recap: RecapRules.Recap?,
	room: number?,
	gap: number?
)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local wash, extra = count, 0
	-- (fiveStars, issue 1751) the score out of 5: five places, a gold star where that star was earned and, faded,
	-- the picture of what earns it where it was not (clock: steady pace, bolt: quick, heart: picked up with half
	-- the heart bar left, sparkle: all of it, super fast); then "3/5". A rarer cat's extra stays its own "+N" pill.
	local set = if recap and (recap.score or 0) >= 1
		then FiveStarRules.unpack(recap.earned)
		else nil
	if recap and set then
		wash, extra = RecapRules.starSplit(recap)
		-- (starsPlain, issues 1869 and 1885, Derek 2026-12-06: "this breakdown is way too complex" and "it should just
		-- be 5 star no +2 there") five stars, gold or faded, and "3/5": no "+N" pill and no other pictures
		local plain = LiveFlags.isOn(STARS_PLAIN_FLAG)
		local pill = extra > 0 and not recap.mascot and not plain
		if room then
			-- five places are always drawn, so they shrink to leave the "+N" pill and "3/5" their room in the row
			-- (`room` design px wide, `gap` between pieces): the pill is a star, its "+N" and its padding wide
			local between = gap or 8
			local fit = if pill
				then (room - 6 * between - 12 - 3 * textSize) / 6
				else (room - 5 * between - 1.8 * textSize) / 5
			size = math.clamp(math.floor(fit), FIVE_STAR_MIN, size)
		end
		-- (starsPlain, issue 1929, Derek 2026-12-06: "if it shows 2/5 stars it should juts be the first 2 don't stagger
		-- them") plain stars fill from the left: as many gold ones as were earned, whichever they were
		local earned = 0
		for index in FiveStarRules.STARS do
			if set[index] then
				earned += 1
			end
		end
		for index, star in FiveStarRules.STARS do
			local box = frame(`Star{index}`, holder)
			box.Size = UDim2.fromOffset(size, size)
			box.LayoutOrder = index
			local gold: boolean = if plain then index <= earned else set[index] == true
			if gold then
				Icons.draw("Star", box)
			else
				box.Name = `Missed{index}`
				box:SetAttribute("Says", star.say)
				Icons.draw(if plain then "Star" else PawLess.swap(star.icon, "wash"), box, true)
			end
		end
		if pill then
			drawBonus(holder, extra, recap.rarity, size, textSize)
		end
		local outOf = words("Earned", holder, Kit.FONT, Kit.GOLD_INK)
		outOf.LayoutOrder = MAX_STARS_SHOWN + 2
		outOf.TextSize = textSize
		outOf.Text = FiveStarRules.outOf(wash)
		return
	end
	if recap and not score and LiveFlags.isOn(RecapRules.STAR_SPLIT_FLAG) then
		wash, extra = RecapRules.starSplit(recap)
	end
	for index = 1, math.clamp(wash, 1, MAX_STARS_SHOWN) do
		local box = frame(`Star{index}`, holder)
		box.Size = UDim2.fromOffset(size, size)
		box.LayoutOrder = index
		Icons.draw("Star", box)
	end
	if extra > 0 and recap then
		drawBonus(holder, extra, recap.rarity, size, textSize)
	end
	local caption = words("Earned", holder, Kit.FONT, Kit.GOLD_INK)
	caption.LayoutOrder = MAX_STARS_SHOWN + 2
	caption.TextSize = textSize
	caption.Text = `{if score then "" else "+"}{count} {if count == 1 then "star" else "stars"}`
end

-- (switch recapStars, issue 4762) The pictures of the bonuses joined in a row, small, right after its words: as many as
-- the room before the amount holds. `from` and `room` are design px inside the row, `side` a picture's side.
local function drawJoined(line: Frame, of: { string }, from: number, room: number, side: number)
	local gap = 3
	local count = math.min(#of, math.floor((room + gap) / (side + gap)))
	for index = 1, count do
		local box = frame(`Joined_{of[index]}`, line)
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.new(0, from + (index - 1) * (side + gap), 0.5, 0)
		box.Size = UDim2.fromOffset(side, side)
		Icons.draw(PawLess.swap(ROW_ICONS[of[index]] or "Sparkle", "wash"), box)
	end
end

-- (switch recapStars) A card's rows with the small bonuses joined, two to a line when there are many: the rows scroll
-- in `rowsScroll` when their lines (`row` tall) do not fit the room the stars leave, else they stand in the column as
-- before.
local function placeRows(p: Parts, room: number, content: number, scrolls: boolean, row: number)
	p.rowsBox.Visible = scrolls
	if scrolls then
		if p.rows.Parent ~= p.rowsScroll then
			p.rows.Parent = p.rowsScroll
			p.rowsScroll.CanvasPosition = Vector2.zero
		end
		p.rowsBox.Size = UDim2.new(1, 0, 0, room)
		-- 2 design px all round for the rows' outlines, which the list would cut
		p.rows.Position = UDim2.fromOffset(2, 2)
		p.rows.Size = UDim2.new(1, -RecapMore.ROOM, 0, content)
		p.rowsScroll.CanvasSize = UDim2.fromOffset(0, content + 4)
		RecapMore.show(p.rowsBox, p.rowsScroll, room, row)
	else
		if p.rows.Parent ~= p.right then
			p.rows.Parent = p.right
		end
		p.rows.Position = UDim2.new()
		p.rows.Size = UDim2.new(1, 0, 0, room)
	end
end

-- (switch tomorrowRecap, issue 5316) Tomorrow's gift in the rows' place, `width` by `room` design px: the total, Claim! and
-- what stands beside them stay where they are. Without the room (a card that is not recapMiddle's) the rows stay.
local function placeGift(p: Parts, width: number, room: number)
	local pic = giftFor
	local shows = pic ~= nil and room > 0
	p.giftBox.Visible = shows
	p.rows.Visible = not shows
	if pic == nil or not shows then
		return
	end
	p.rowsBox.Visible = false
	p.giftBox.Size = UDim2.new(1, 0, 0, room)
	local key = `{pic.icon}|{pic.words}|{width}|{room}|{Kit.textGrow(20)}`
	if p.giftBox:GetAttribute("Drawn") ~= key then
		p.giftBox:SetAttribute("Drawn", key)
		p.giftBox:ClearAllChildren()
		TomorrowCard.paint(p.giftBox, pic, width, room)
	end
	local seen = Recap.giftSeen
	if seen then
		seen()
	end
end

-- `column` (recapMiddle): the rows' width in design px; with it a row's words keep to their room beside the amount at
-- the bigger text sizes (Kit.fitWide), instead of running under it and off the card.
-- `tidy` (recapTidy, issue 3242): the card's scale; with it a row's words shrink to the room before its amount at every
-- text size (RecapTidyRules.fitRow: "Happy owner tip, doubled" ran under a three digit amount in a paired row), and a
-- row squeezed under its usual height (nine rows in the one frame) draws its picture and amount to match.
local function drawRows(
	holder: Frame,
	recap: RecapRules.Recap,
	s: Sizes,
	paired: boolean,
	column: number?,
	tidy: number?,
	even: boolean?,
	loneLeft: boolean?,
	joined: boolean?
)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local pair: Frame? = nil
	-- (groupAsk, issue 4507) the boost is "2x coins" on the group tile, so its row says the same
	local GroupAskRules = require(Shared:WaitForChild("GroupAskRules"))
	local plainRows = RecapRules.rows(
		recap,
		if LiveFlags.isOn(GroupAskRules.FLAG) then GroupAskRules.BOOST_LINE else nil
	)
	-- (recapStars) the small bonuses in one row
	local rows: { RecapStarsRules.Row } = if joined
		then RecapStarsRules.rows(plainRows)
		else plainRows :: { any }
	-- (recapTidy) a paired row is half as wide: less padding and a closer picture leave the words more room
	local sidePad = if tidy and paired then 10 else 14
	local iconGap = if tidy and paired then 8 else 10
	local rowIcon = if tidy then math.min(s.rowIcon, s.row - 4) else s.rowIcon
	-- (recapTidy) each row's words and amount as they draw at the player's text size, neither taller than the row
	-- holds, and the width the row needs to show both; the two rows of a line share it by that need
	-- (RecapTidyRules.pairSplit), so long words beside short ones shrink less
	local measured: { { say: number, value: number, wide: number, amount: number, across: number } } =
		{}
	if tidy and column then
		local far = Vector2.new(4000, 200)
		local tall = math.max(1, s.row - 6)
		local fixed = 2 * sidePad + rowIcon + iconGap
		for index, row in rows do
			local valueDrawn = math.min(Kit.drawnSize(s.rowValue), tall)
			local sayDrawn = math.min(Kit.drawnSize(s.rowText), tall)
			measured[index] = {
				say = sayDrawn,
				value = valueDrawn,
				-- measured as drawn: TextService does not know the player's text size (bigTextTrue, issue 4512; the
				-- guess before that said it did)
				wide = TextService:GetTextSize(
					-- (issue 3249) the doubled tip's short words, (recapEven) the pass row's
					if even
						then RecapEvenRules.say(RecapTidyRules.say(row.key, row.say))
						else RecapTidyRules.say(row.key, row.say),
					if Comfort.textAdded() > 0 then sayDrawn else Kit.keepText(sayDrawn),
					Enum.Font.Nunito,
					far
				).X, -- Kit.BODY_FACE's family
				amount = TextService:GetTextSize(
					`+{row.value}`,
					if Comfort.textAdded() > 0 then valueDrawn else Kit.keepText(valueDrawn),
					Kit.FONT,
					far
				).X,
				across = column,
			}
		end
		if paired and even then
			-- (recapEven, issue 3501) every row box the same width, half the line; long words shrink to it
			local half = RecapEvenRules.width(column, PAIR_GAP)
			for _, fit in measured do
				fit.across = half
			end
		elseif paired then
			local total = column - PAIR_GAP
			for index = 1, #rows, 2 do
				local a, b = measured[index], measured[index + 1]
				-- a last row alone on its line takes the width it needs, half the line at least
				a.across = math.clamp(
					RecapTidyRules.rowNeed(fixed, a.wide, a.amount, tidy),
					total / 2,
					column
				)
				if b then
					a.across = RecapTidyRules.pairSplit(
						total,
						RecapTidyRules.rowNeed(fixed, a.wide, a.amount, tidy),
						RecapTidyRules.rowNeed(fixed, b.wide, b.amount, tidy)
					)
					b.across = total - a.across
				end
			end
		end
	end
	for index, row in rows do
		local parent: Frame = holder
		if paired then
			-- two rows to a line (PAIR_ABOVE): a new line for every odd row
			if index % 2 == 1 or pair == nil then
				local newPair = frame(`Pair_{(index + 1) // 2}`, holder)
				newPair.LayoutOrder = index
				newPair.Size = UDim2.new(1, 0, 0, s.row)
				-- (recapEven) a lone last row stands centred; (recapLoneLeft, issue 3735) it keeps to the left column
				list(
					newPair,
					true,
					PAIR_GAP,
					RecapEvenRules.centreLines(even == true, loneLeft == true)
				)
				pair = newPair
			end
			parent = pair :: Frame
		end
		local line = frame(`Row_{row.key}`, parent)
		line.LayoutOrder = index
		line.BackgroundTransparency = 0
		line.BackgroundColor3 = Kit.WHITE
		line.Size = if paired
			then UDim2.new(0.5, -PAIR_GAP / 2, 0, s.row)
			else UDim2.new(1, 0, 0, s.row)
		Kit.corner(line, UDim.new(0, 12))
		local edge = Kit.stroke(line, 2)
		edge.Color = Kit.line()
		local fit = measured[index]
		if fit and paired then
			line.Size = UDim2.fromOffset(fit.across, s.row)
		end
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, sidePad), UDim.new(0, sidePad)
		pad.Parent = line
		local icon = frame("IconBox", line)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0, 0.5)
		icon.Size = UDim2.fromOffset(rowIcon, rowIcon)
		Icons.draw(PawLess.swap(ROW_ICONS[row.key] or "Paw", "wash"), icon) -- (pawLess)
		local say = words("Say", line, Kit.FONT, Kit.INK)
		say.FontFace = Kit.BODY_FACE
		say.AnchorPoint = Vector2.new(0, 0.5)
		say.Position = UDim2.new(0, rowIcon + iconGap, 0.5, 0)
		say.TextSize = s.rowText
		say.Text = if tidy and even
			then RecapEvenRules.say(RecapTidyRules.say(row.key, row.say))
			elseif tidy then RecapTidyRules.say(row.key, row.say)
			else row.say
		local value = words("Value", line, Kit.FONT, Kit.GOLD_INK)
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.fromScale(1, 0.5)
		value.TextSize = s.rowValue
		if fit and tidy then
			local size, valueDrawn, room, fits = RecapTidyRules.fitRow(
				fit.across - 2 * sidePad,
				rowIcon,
				iconGap,
				fit.say,
				fit.wide,
				fit.value,
				fit.amount,
				tidy
			)
			value.TextSize = Kit.keepText(valueDrawn)
			say.TextSize = Kit.keepText(size)
			-- the words' own floor (Kit.minText) would draw them back at their usual size
			for _, label in { say, value } do
				local floor =
					label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
				if floor then
					floor.MinTextSize = math.min(floor.MinTextSize, math.floor(label.TextSize))
				end
			end
			if not fits then
				-- still too long at the floor: the words end at their room, never under the amount
				say.AutomaticSize = Enum.AutomaticSize.Y
				say.Size = UDim2.fromOffset(room, 0)
				say.TextXAlignment = Enum.TextXAlignment.Left
				say.TextTruncate = Enum.TextTruncate.AtEnd
			end
		elseif column then
			local across = if paired then (column - PAIR_GAP) / 2 else column
			local amount = TextService:GetTextSize(
				`+{row.value}`,
				Kit.drawnSize(s.rowValue),
				Kit.FONT,
				Vector2.new(4000, 200)
			).X
			say.TextSize = Kit.fitWide(
				row.say,
				s.rowText,
				across - 28 - s.rowIcon - 10 - amount * NEXT_SLACK - 6
			)
		end
		value.Text = `+{row.value}`
		if row.of and fit then
			local from = rowIcon + iconGap + fit.wide * NEXT_SLACK + 4
			local upTo = fit.across - 2 * sidePad - fit.amount * NEXT_SLACK - 6
			drawJoined(line, row.of, from, upTo - from, math.min(rowIcon, s.row - 8))
		end
	end
end

-- What shows now: nil, the full card in the middle ("card"), at the side ("side"), or the strip.
local function shownAs(): string?
	local recap = shown
	if recap == nil or hidden or waiting or not LiveFlags.isOn(Recap.FLAG) then
		return nil
	end
	if not recap.full then
		return "strip"
	end
	-- On a phone the 330 px column would cover the cat until the close-up wash camera slides him right (Design-Agent):
	-- until that is wired, a phone keeps the card in the middle even with the switch on.
	local _, short = Kit.screenScale()
	return if LiveFlags.isOn(Recap.SIDE_FLAG) and (Recap.sideOnPhones or not short)
		then "side"
		else "card"
end

local function tellShown()
	local now = shownAs()
	if now ~= wasShown then
		wasShown = now
		for _, fn in shownListeners do
			task.spawn(fn)
		end
	end
end

-- The card's place and the order of its parts: in the middle with the portrait column beside the rows, or the side
-- column with the portrait, name, stars and chips in one row above the rows (switch recapSide). Returns the width of
-- the side card's words beside the portrait.
local function arrange(p: Parts, side: boolean, short: boolean, s: Sizes): number
	local gap = if short then SIDE_GAP.sideShort else SIDE_GAP.side
	if side then
		p.cardHolder.AnchorPoint = Vector2.new(0, 0.5)
		p.cardHolder.Position = UDim2.fromScale(0, 0.5)
		p.card.AnchorPoint = Vector2.new(0, 0.5)
		-- centred in the space from under the top bar down to the bottom gap
		local shift = (SIDE_TOP_GAP - SIDE_BOTTOM_GAP) / 2
		p.card.Position =
			UDim2.new(0, if short then SIDE_LEFT.sideShort else SIDE_LEFT.side, 0.5, shift)
	else
		p.cardHolder.AnchorPoint = Vector2.new(0.5, 0.5)
		p.cardHolder.Position = UDim2.fromScale(0.5, 0.5)
		p.card.AnchorPoint = Vector2.new(0.5, 0.5)
		p.card.Position = UDim2.new(0.5, 0, 0.5, TOPBAR_SHIFT)
	end
	p.badge.Visible = not side
	p.title.Position = UDim2.new(0, if side then 20 else s.badge + 4, 0.5, 0)

	p.bodyList.FillDirection = if side
		then Enum.FillDirection.Vertical
		else Enum.FillDirection.Horizontal
	p.bodyList.Padding = UDim.new(0, if side then gap else BODY_GAP)
	p.whoList.FillDirection = if side
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	p.whoList.HorizontalAlignment = if side
		then Enum.HorizontalAlignment.Left
		else Enum.HorizontalAlignment.Center
	p.whoList.VerticalAlignment = if side
		then Enum.VerticalAlignment.Center
		else Enum.VerticalAlignment.Top
	p.whoList.Padding = UDim.new(0, if side then s.who else 8)
	p.rowsList.Padding = UDim.new(0, if short then 4 else 6)
	local rightList = p.right:FindFirstChild("RightList") :: UIListLayout?
	if rightList then
		rightList.Padding = UDim.new(0, if short and s.row < 28 then 4 else 8) -- tighter on a very short screen
	end
	p.starsList.Padding = UDim.new(0, if side then 4 else 8) -- five stars and "+5 stars" fit beside the portrait
	p.name.TextXAlignment = if side then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	p.chipList.HorizontalAlignment = if side
		then Enum.HorizontalAlignment.Left
		else Enum.HorizontalAlignment.Center
	local inner = s.width - 2 * s.pad
	local beside = inner - s.tile - s.who
	if side then
		p.who.Size = UDim2.fromOffset(inner, 0)
		p.info.Parent = p.who
		p.name.Parent, p.name.LayoutOrder = p.info, 1
		p.stars.Parent, p.stars.LayoutOrder = p.info, 2
		p.chipRow.Parent, p.chipRow.LayoutOrder = p.info, 3
		p.name.Size = UDim2.fromOffset(beside, s.name + 6)
		p.stars.Size = UDim2.fromOffset(beside, s.star)
		p.right.Size = UDim2.fromOffset(inner, 0)
	else
		p.who.Size = UDim2.fromOffset(s.who, 0)
		p.info.Parent = nil
		p.name.Parent, p.name.LayoutOrder = p.who, 2
		p.chipRow.Parent, p.chipRow.LayoutOrder = p.who, 3
		p.stars.Parent, p.stars.LayoutOrder = p.right, 1
		p.name.Size = UDim2.new(1, 0, 0, s.name + 8)
		p.stars.Size = UDim2.new(1, 0, 0, s.star)
		p.right.Size = UDim2.fromOffset(inner - s.who - BODY_GAP, 0)
	end

	-- The side card's foot: the total above a full-width Next cat, or side by side on a short screen.
	local stackedFoot = side and not short
	p.footList.FillDirection = if stackedFoot
		then Enum.FillDirection.Vertical
		else Enum.FillDirection.Horizontal
	p.footList.Padding = UDim.new(0, if side then gap else 12)
	-- (recapCalm, issue 3182) on the middle card Next cat ends the foot, at the column's right end, so the total's
	-- digits before it never move it
	-- digits before it never move it. A card made wider (rows two to a line) ends its foot short by half of what it
	-- grew, so the button keeps its place from the card's middle and the card need not leave the middle for it.
	local calm = not side and LiveFlags.isOn(RecapCalmRules.FLAG)
	p.footList.HorizontalAlignment = if calm
		then Enum.HorizontalAlignment.Right
		else Enum.HorizontalAlignment.Left
	local footHeight = if stackedFoot then 2 * s.button + gap + 6 else s.button + 6 -- room for the outline
	local wider = if calm and not (midRef and midRef.width)
		then math.max(0, s.width - (if short then SIZES.short else SIZES.full).width)
		else 0
	p.foot.Size = UDim2.new(1, -wider / 2, 0, footHeight)
	if stackedFoot then
		p.next.AutomaticSize = Enum.AutomaticSize.None
		p.next.Size = UDim2.new(1, 0, 0, s.button)
	else
		p.next.AutomaticSize = Enum.AutomaticSize.X
		p.next.Size = UDim2.fromOffset(0, s.button)
	end
	return beside
end

-- The highest the middle card's top may go, in screen px: under the HUD root's top with room for the X, which stands
-- CLOSE_OUT's 20 design px above the card, and under the coin pill when the pill is over the card's right end (the X
-- then tucks in, placeClose). `cardRight` is the card's right edge.
local function topLine(p: Parts, scale: number, cardRight: number): number
	local top = p.layer.AbsolutePosition.Y + LIFT_EDGE + 20 * scale
	local avoid = Recap.avoid
	if avoid and midRef == nil then -- (recapMiddle) the coin pill steps away for the card, so nothing to stay under
		local right = cardRight + 20 * scale
		local left = right - 64 * scale
		for _, piece in avoid() do
			local x0 = piece.AbsolutePosition.X
			if piece.Visible and x0 < right and x0 + piece.AbsoluteSize.X > left then
				top = math.max(top, piece.AbsolutePosition.Y + piece.AbsoluteSize.Y + LIFT_EDGE)
			end
		end
	end
	return top
end

-- (switch recapCalm, issue 3182; Studio round 4: "the Next cat button moves between the common and special visitor
-- recap cards, so the same tap spot missed once") The middle card is placed by its button, not its middle: Next cat's
-- bottom right corner goes where the usual card has it (RecapCalmRules.nextSpot), so a card with more or fewer rows
-- grows up from the button, and a wider one (rows two to a line) grows left of it. The card still stays on the
-- screen first: a card too tall for that keeps its top under the top line and its button comes down.
local function steady(p: Parts, scale: number, popScale: number)
	local _, short = Kit.screenScale()
	local base = if short then SIZES.short else SIZES.full
	local layerAt, layerSize = p.layer.AbsolutePosition, p.layer.AbsoluteSize
	local bottom = layerAt.Y + layerSize.Y - LIFT_EDGE
	-- (recapMiddle, issue 3223) the frame every card fills, in the middle of the room: no drop under the top bar
	-- (the layer starts under it already)
	local mid = midRef
	local spot = RecapCalmRules.nextSpot(
		if mid
			then RecapMiddleRules.middle(layerAt, layerSize)
			else Vector2.new(
				layerAt.X + layerSize.X / 2,
				layerAt.Y + layerSize.Y / 2 + TOPBAR_SHIFT * scale
			),
		if mid and mid.width then mid.width else base.width,
		if mid then mid.pad else base.pad,
		if mid
			then mid.height
			else RecapCalmRules.refHeight(
				base.band,
				base.pad,
				base.star,
				base.row,
				base.button
			),
		scale,
		bottom
	)
	-- mid pop-in the card is drawn small about its middle: place it by where its parts settle
	local size = p.card.AbsoluteSize / popScale
	local centre = p.card.AbsolutePosition + p.card.AbsoluteSize / 2
	local cardMin = centre - size / 2
	-- the foot's corner, not the button's own: a press shrinks the button, and the card must not follow that. Next
	-- cat ends the foot (arrange), with 3 design px of outline room under it.
	local footEnd = p.foot.AbsolutePosition
		+ p.foot.AbsoluteSize
		- Vector2.new(0, 3 * scale * popScale)
	local corner = centre + (footEnd - centre) / popScale
	if mid and size.Y > mid.height * scale + 1 and RecapTidyRules.on(LiveFlags.isOn) then
		-- (recapTidy) a card taller than the frame (more rows than the frame can squeeze in) keeps the middle too
		spot += Vector2.new(0, (size.Y - mid.height * scale) / 2)
	elseif
		mid
		and shown ~= nil
		and shown.mascot
		and size.Y < mid.height * scale
		and LiveFlags.isOn(Recap.SUDS_FILL_FLAG)
	then
		-- (sudsFill) Suds's shorter card stands in the frame's middle, not at its foot
		spot -= Vector2.new(0, (mid.height * scale - size.Y) / 2)
	end
	local shift = RecapCalmRules.cardShift(
		corner,
		spot,
		cardMin,
		cardMin + size,
		Vector2.new(layerAt.X + LIFT_EDGE, topLine(p, scale, cardMin.X + size.X)),
		Vector2.new(layerAt.X + layerSize.X - LIFT_EDGE, bottom)
	)
	if math.abs(shift.X) >= 1 or math.abs(shift.Y) >= 1 then -- a whole pixel: rounding never moves it back and forth
		local at = p.card.Position
		p.card.Position =
			UDim2.new(0.5, at.X.Offset + shift.X / scale, 0.5, at.Y.Offset + shift.Y / scale)
	end
	placeClose(p.close)
end

-- The middle card rises when its bottom would pass the screen's (issue 991: a tall card on a short screen or with
-- many rows), but never above the top of the HUD's root, which already starts under Roblox's top bar.
local function lift(p: Parts)
	if shownAs() ~= "card" then
		return
	end
	local scale = p.cardScale.Scale
	local pop = p.card:FindFirstChildOfClass("UIScale")
	local popScale = if pop then (pop :: UIScale).Scale else 1
	if LiveFlags.isOn(RecapCalmRules.FLAG) then
		if scale > 0 and popScale > 0.2 and p.card.AbsoluteSize.Y > 0 then
			steady(p, scale, popScale)
		end
		return
	end
	if scale <= 0 or popScale < 0.99 then
		return -- mid pop-in: the settled size calls again
	end
	local layerTop, layerH = p.layer.AbsolutePosition.Y, p.layer.AbsoluteSize.Y
	local cardH = p.card.AbsoluteSize.Y
	local middle = layerTop + layerH / 2 + TOPBAR_SHIFT * scale
	local over = middle + cardH / 2 - (layerTop + layerH - LIFT_EDGE)
	if over > 0 then
		local top = topLine(p, scale, p.card.AbsolutePosition.X + p.card.AbsoluteSize.X)
		middle = math.max(middle - over, top + cardH / 2)
	end
	local shift = (middle - (layerTop + layerH / 2)) / scale
	local position = UDim2.new(0.5, 0, 0.5, shift)
	if p.card.Position ~= position then
		p.card.Position = position
	end
	placeClose(p.close) -- the X's room beside the coin pill, from where the card now sits
end

-- (switch recapHire, issue 5168) The quest's button: the gold of the goal card's Go, as Claim! is green.
local HIRE = {
	top = Color3.fromHex("FFE9A8"),
	bottom = Color3.fromHex("FFC94D"),
	face = 60, -- design px: the button's least width, its picture alone
	line = 26, -- (recapHireNow) the price under the words: its height, and the words' size there
	small = 22,
}

-- (recapHireNow) `price` on the quest's button, a coin and the number: at its right end, `wide` design px of its own, or
-- (`under`) below the words, where the card has no room beside them.
local function drawPrice(
	button: TextButton,
	price: number,
	wide: number,
	coin: number,
	under: boolean
)
	local pad = button:FindFirstChild(ButtonPic.PAD) :: UIPadding
	local box = frame("Price", button)
	box.AnchorPoint = Vector2.new(1, if under then 1 else 0.5)
	local number = words("Amount", box, Kit.FONT, Kit.WHITE)
	number.TextStrokeColor3 = Kit.INK
	number.TextStrokeTransparency = 0
	number.Text = tostring(price)
	number.TextSize = button.TextSize
	number.TextXAlignment = Enum.TextXAlignment.Left
	number.Position = UDim2.fromOffset(coin + 4, 0)
	number.Size = UDim2.new(1, -(coin + 4), 1, 0)
	local icon = frame("CoinIcon", box)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromScale(0, 0.5)
	icon.Size = UDim2.fromOffset(coin, coin)
	Icons.draw("Coins", icon)
	-- the padding moves this box too, so it is put back to the button's own edges
	if under then
		local lift = HIRE.line + 4
		pad.PaddingRight = UDim.new(0, ButtonPic.EDGE)
		pad.PaddingBottom = UDim.new(0, lift)
		local pic = button:FindFirstChild(ButtonPic.PIC) :: Frame
		pic.Position += UDim2.fromOffset(0, lift / 2) -- the button's own middle
		box.AnchorPoint = Vector2.new(0.5, 1)
		box.Position = UDim2.new(0.5, 0, 1, lift - 4)
		box.Size = UDim2.fromOffset(wide, HIRE.line)
	else
		pad.PaddingRight = UDim.new(0, wide - ButtonPic.EDGE)
		box.Position = UDim2.new(1, wide - ButtonPic.EDGE, 0.5, 0)
		box.Size = UDim2.new(0, wide - ButtonPic.EDGE, 1, 0)
	end
end

-- (recapHire) The quest's button inside the card's foot, in the faces' spot: its picture and words, or the picture
-- alone where `room` (design px) is short. False when neither fits. (recapHireNow) `price`: with it where it fits.
-- (recapHireIn) `wordsOnly`: false too where only the picture fits.
local function syncHireIn(
	p: Parts,
	room: number,
	way: RecapHireRules.Way,
	price: number?,
	wordsOnly: boolean?
): boolean
	local high = p.next.Size.Y.Offset
	local side = math.min(high - 12, 44)
	local text = p.next.TextSize
	-- measured at the size the player's own text setting draws them, or the words shrink to fit
	local words = ButtonPic.width(way.say, text * Comfort.textScale(text), side)
	local width = RecapHireRules.inside(room, words, HIRE.face)
	local coin, more, under = 30, 0, false
	local named: number? = nil
	if price then
		more = ButtonPic.width(tostring(price), text * Comfort.textScale(text), coin)
		if words + more <= room then
			named, width = price, words + more
		else
			local small = HIRE.small * Comfort.textScale(HIRE.small)
			coin = 22
			-- the coin and the number without a button's edges, all of it right of Jo's picture
			more = ButtonPic.width(tostring(price), small, coin) - 2 * ButtonPic.EDGE
			local least = math.max(
				ButtonPic.width(way.say, small, side),
				2 * ButtonPic.EDGE + side + ButtonPic.GAP + more
			)
			if least <= room then
				named, under, text = price, true, HIRE.small
				width, words = math.min(math.max(least, words), room), least
			end
		end
	end
	if width == nil or (wordsOnly and width < words) then
		return false
	end
	local key = `{way.how}|{high}|{width}|{text}|{named}|{under}`
	if key ~= pickInKey then
		pickInKey = key
		for _, child in p.pickIn:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		p.pickIn.Size = UDim2.fromOffset(width, high)
		local says = width > HIRE.face
		local button =
			chunky(way.name, if says then way.say else "", p.pickIn, HIRE.top, HIRE.bottom)
		button.Size = UDim2.fromScale(1, 1)
		button.TextSize = text
		button:SetAttribute("Says", way.say)
		if says then
			ButtonPic.set(button, way.picture, side)
			if named then
				button:SetAttribute("Says", `{way.say} {named} coins`)
				drawPrice(button, named, more, coin, under)
			end
		else
			local jo = frame("Picture", button)
			jo.AnchorPoint = Vector2.new(0.5, 0.5)
			jo.Position = UDim2.fromScale(0.5, 0.5)
			jo.Size = UDim2.fromOffset(side, side)
			Icons.draw(way.picture, jo)
		end
		button.NextSelectionRight = p.next
		button.Activated:Connect(function()
			Recap.close(if named then RecapHireRules.now(way) else way.how)
		end)
	end
	p.next.NextSelectionLeft = p.pickIn:FindFirstChild(way.name) :: any
	p.pickIn.Visible = true
	return true
end

-- (switch recapPick, issue 3195) One waiting cat's face in the pill: RarityTag's own face and gem made pressable. The
-- button is the whole face (66 design px: 49 real px or more; 60 and 45 in the tight look of the small phones, issue
-- 3202), pictures only.
local function pickFace(
	pill: Frame,
	index: number,
	face: RecapPickRules.Face,
	upright: boolean,
	tight: boolean,
	spot: Vector2?
): TextButton
	local look = RecapPickRules.look(tight)
	-- (recapPickWide) `spot`: the face's own place, inside the wide card's foot
	local at = spot or RecapPickRules.faceAt(index, upright, tight)
	local button = Instance.new("TextButton")
	button.Name = `PickFace{index}`
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Kit.INK -- the ink edge round the ring
	button.BorderSizePixel = 0
	button.Position = UDim2.fromOffset(at.X, at.Y)
	button.Size = UDim2.fromOffset(look.face, look.face)
	button.Selectable = true
	button:SetAttribute("Says", `Wash {face.cat} next`)
	Kit.corner(button, UDim.new(0.5, 0))
	local way = RecapHireRules.of(face)
	if way then
		button.Name = way.name
		button.BackgroundColor3 = HIRE.bottom
		Kit.stroke(button, look.ink).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		button:SetAttribute("Says", way.say)
		local jo = frame("Picture", button)
		jo.AnchorPoint = Vector2.new(0.5, 0.5)
		jo.Position = UDim2.fromScale(0.5, 0.5)
		jo.Size = UDim2.fromScale(0.84, 0.84)
		Icons.draw(way.picture, jo)
		button.Parent = pill
		Motion.press(button)
		button.Activated:Connect(function()
			Recap.close(way.how)
		end)
		return button
	end
	local inside = look.face - 2 * (look.ink + look.ring)
	local picture = RarityTag.drawFace(button, face.cat, face.rarity, face.dirt, inside, look.ring)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	local gem = RarityTag.drawGem(button, face.rarity, look.gem, look.gemEdge)
	gem.Position = UDim2.new(1, look.gemOut.X, 1, look.gemOut.Y)
	if face.isNew then
		-- not in the Cat Index yet: the small star on the upper left
		local new = frame("New", button)
		new.Position = UDim2.fromOffset(-look.newOut, -look.newOut)
		new.Size = UDim2.fromOffset(look.new, look.new)
		new.ZIndex = 5
		Icons.draw("Sparkle", new)
	end
	button.Parent = pill
	Motion.press(button) -- a press scales the face; none with Reduced Motion (Motion)
	local pick: RecapPickRules.Pick = { place = face.place, cat = face.cat }
	button.Activated:Connect(function()
		Recap.close(RecapPickRules.PICK, pick)
	end)
	return button
end

-- (switch recapPickWide, issue 3212) The waiting cats inside the wide card: `count` faces in one row in the foot, just
-- left of Next cat (the total moves left of them; Next cat ends the foot and does not move). 0 takes them away.
local function syncPickIn(p: Parts, faces: { RecapPickRules.Face }, count: number)
	if count <= 0 then
		if p.pickIn.Visible then
			p.pickIn.Visible = false
			p.next.NextSelectionLeft = nil :: any
		end
		return
	end
	local button = p.next.Size.Y.Offset
	local side = RecapPickWideRules.face(button)
	local key =
		`{button}|{RecapPickRules.key(faces, { count = count, upright = false, tight = true })}`
	if key ~= pickInKey then
		pickInKey = key
		for _, child in p.pickIn:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		p.pickIn.Size = UDim2.fromOffset(RecapPickWideRules.row(count, side), button)
		-- a gamepad: Next cat keeps the first focus, the faces go on to its left
		local before: GuiButton? = nil
		for index = 1, count do
			local at = Vector2.new(RecapPickWideRules.faceAt(index, side), (button - side) / 2)
			local face = pickFace(p.pickIn, index, faces[index], false, true, at)
			if before then
				face.NextSelectionLeft = before
				before.NextSelectionRight = face
			end
			before = face
		end
		if before then
			before.NextSelectionRight = p.next
		end
	end
	p.next.NextSelectionLeft = p.pickIn:FindFirstChild(`PickFace{count}`) :: any
	if not p.pickIn.Visible then
		p.pickIn.Visible = true
	end
end

-- (switch recapPick, issue 3195) The waiting cats' pill: outside the card at its right, its bottom level with Next
-- cat, so the card and the button keep their size and spot. Shown only on a customer's full card, with a cat to pick
-- (RecapPickRules.faces) and room beside the card (RecapPickRules.layout); built again only when its faces change.
local function placePick(p: Parts)
	local function none()
		if p.pick.Visible then
			p.pick.Visible = false
		end
		p.next.NextSelectionRight = nil :: any
		syncPickIn(p, {}, 0)
	end
	local recap = shown
	local as = shownAs()
	local scale = p.cardScale.Scale
	if
		recap == nil
		or not recap.full
		or recap.mascot
		or (as ~= "card" and as ~= "side")
		or not RecapPickRules.on(LiveFlags.isOn)
		or scale <= 0
		or p.card.AbsoluteSize.Y <= 0
	then
		none()
		return
	end
	local hire: RecapHireRules.Way?, price: number? = nil, nil
	if Recap.hire then
		hire, price = Recap.hire()
	end
	local faces = if hire
		then { hire.face }
		else RecapPickRules.faces(pickCards, pickable, Recap.pickReady)
	if #faces == 0 then
		none()
		return
	end
	-- mid pop-in the card is drawn small about its middle: measure where its parts settle (as `steady` does)
	local pop = p.card:FindFirstChildOfClass("UIScale")
	local popScale = if pop then (pop :: UIScale).Scale else 1
	if popScale <= 0.2 then
		return
	end
	local layerAt, layerSize = p.layer.AbsolutePosition, p.layer.AbsoluteSize
	local centre = p.card.AbsolutePosition + p.card.AbsoluteSize / 2
	local cardRight = centre.X + p.card.AbsoluteSize.X / popScale / 2
	local footEnd = p.foot.AbsolutePosition.Y + p.foot.AbsoluteSize.Y - 3 * scale * popScale
	local bottom = centre.Y + (footEnd - centre.Y) / popScale -- Next cat's bottom (the foot's 3 px of outline room off)
	local clear = RecapPickRules.CLEAR * scale
	-- The room for the quest's button in the card's foot, design px.
	local function hireRoom(): number
		return (
			p.foot.AbsoluteSize.X
			- (if p.total.Visible then p.total.AbsoluteSize.X else 0)
			- p.next.AbsoluteSize.X
		)
				/ (scale * popScale)
			- 2 * p.footList.Padding.Offset
			- RecapPickWideRules.ROOM
	end
	-- (recapHireIn, issue 5168) by Claim! wherever its words fit, not small and round beside the card
	if
		hire
		and as == "card"
		and LiveFlags.isOn(RecapHireRules.IN_FLAG)
		and syncHireIn(p, hireRoom(), hire, price, true)
	then
		p.pick.Visible = false
		p.next.NextSelectionRight = nil :: any
		return
	end
	-- How the pill fits with its left edge at `left`: from there to the screen's side, and from Next cat's bottom up to
	-- the first thing over it (the layer's top, the card's X, which pokes past the card's corner, or a HUD piece the
	-- recap keeps clear of: the coins).
	local function fit(left: number, tight: boolean): RecapPickRules.Layout
		local roomRight = (layerAt.X + layerSize.X - clear - left) / scale
		return RecapPickRules.layout(#faces, roomRight, function(width: number): number
			local right = left + width * scale
			local top = layerAt.Y + clear
			local over: { GuiObject } = { p.close }
			local avoid = Recap.avoid
			if avoid then
				for _, piece in avoid() do
					table.insert(over, piece)
				end
			end
			for _, piece in over do
				local x0 = piece.AbsolutePosition.X
				local y1 = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
				if
					piece.Visible
					and x0 < right
					and x0 + piece.AbsoluteSize.X > left
					and y1 < bottom
				then
					top = math.max(top, y1 + clear)
				end
			end
			return (bottom - top) / scale
		end, tight)
	end
	-- Close beside the card, or (when more faces fit that way: a column rising past the X) clear of the X's side.
	-- (issue 3202) Where that leaves a waiting face out (the small phones: 93 design px beside the card at 667 x 375),
	-- the same two spots are tried with the tight look, which is kept only when it shows more faces.
	local wanted = math.min(#faces, RecapPickRules.MAX)
	local left = 0
	local layout: RecapPickRules.Layout = { count = 0, upright = false, tight = false }
	for _, tight in { false, true } do
		if tight and (layout.count >= wanted or not RecapPickRules.tightFits(scale)) then
			break
		end
		local at = cardRight + RecapPickRules.look(tight).off * scale
		local found = fit(at, tight)
		if found.count < wanted then
			local past = cardRight + CLOSE_OUT.X.Offset * scale + clear
			local further = fit(past, tight)
			if further.count > found.count then
				at, found = past, further
			end
		end
		if found.count > layout.count then
			left, layout = at, found
		end
	end
	-- (recapPickWide, issue 3212) the wide card (rows two to a line) fills a phone's width, so the pill shows a face too
	-- few or none: where a row inside the card's foot shows more of them, the faces stand there instead
	if
		layout.count < wanted
		and as == "card"
		and (#RecapRules.rows(recap) > PAIR_ABOVE or wideNow)
		and RecapPickWideRules.on(LiveFlags.isOn)
	then
		local real = scale * popScale
		if hire then
			if syncHireIn(p, hireRoom(), hire, price) then
				p.pick.Visible = false
				p.next.NextSelectionRight = nil :: any
				return
			end
		end
		local inside = if hire
			then 0
			else RecapPickWideRules.fit(
				#faces,
				p.foot.AbsoluteSize.X / real,
				if p.total.Visible then p.total.AbsoluteSize.X / real else 0,
				p.next.AbsoluteSize.X / real,
				p.footList.Padding.Offset,
				RecapPickWideRules.face(p.next.Size.Y.Offset),
				scale
			)
		if RecapPickWideRules.inside(true, layout.count, inside) then
			if p.pick.Visible then
				p.pick.Visible = false
			end
			p.next.NextSelectionRight = nil :: any
			syncPickIn(p, faces, inside)
			return
		end
	end
	syncPickIn(p, {}, 0)
	if layout.count == 0 then
		none()
		return
	end
	local tight = layout.tight == true
	local look = RecapPickRules.look(tight)
	local size = RecapPickRules.pill(layout.count, layout.upright, tight)
	local key = RecapPickRules.key(faces, layout)
	if key ~= pickKey then
		pickKey = key
		for _, child in p.pickPill:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		p.pickPill.Size = UDim2.fromOffset(size.X, size.Y)
		p.pickSay.Size = UDim2.fromOffset(size.X, look.sayRoom - 8)
		-- the words keep to the pill's width at the bigger text sizes too (Kit.fitWide, switch textSizeFit)
		p.pickSay.Text = if hire then hire.short else RecapPickRules.SAY
		p.pickSay.TextSize = Kit.fitWide(p.pickSay.Text, look.saySize, size.X)
		p.pick.Size = UDim2.fromOffset(size.X, size.Y + look.sayRoom)
		-- a gamepad: Next cat keeps the first focus, the faces follow to its right (down a column)
		local before: GuiButton = p.next
		for index = 1, layout.count do
			local button = pickFace(p.pickPill, index, faces[index], layout.upright, tight)
			button.NextSelectionLeft = if layout.upright or index == 1 then p.next else before
			if index > 1 then
				if layout.upright then
					button.NextSelectionUp = before
					before.NextSelectionDown = button
				else
					before.NextSelectionRight = button
				end
			end
			before = button
		end
	end
	p.next.NextSelectionRight = p.pickPill:FindFirstChildWhichIsA("GuiButton") :: any
	p.pickScale.Scale = scale
	local position = UDim2.fromOffset((left - layerAt.X) / scale, (bottom - layerAt.Y) / scale)
	if p.pick.Position ~= position then
		p.pick.Position = position
	end
	if not p.pick.Visible then
		p.pick.Visible = true
	end
end

-- (switch momentOffer, issue 5142) The next coin pass, with what it would have added to this wash: a small row in the
-- card's foot, left of the total, in room nothing else uses, so the total, the faces and Claim never move. It may
-- reach under the portrait where that column ends above the foot. Without the room it does not show.
local function syncOffer(p: Parts)
	local offer = offerFor
	local now = MomentOffer.now()
	local spot = p.offerSpot
	local pop = p.card:FindFirstChildOfClass("UIScale") -- mid pop-in the card is drawn small
	local real = p.cardScale.Scale * (if pop then (pop :: UIScale).Scale else 1)
	if
		offer == nil
		or now == nil
		or now.key ~= offer.key
		or shownAs() ~= "card"
		or not wideNow
		or real <= 0
		or p.total.AbsoluteSize.X <= 0
	then
		if spot.Visible then
			spot.Visible = false
			MomentOffer.draw(spot, nil, "", 0, 0)
		end
		return
	end
	local footTop = p.foot.AbsolutePosition.Y
	local card = p.body.AbsolutePosition.X + p.bodyPad.PaddingLeft.Offset * real
	local left, over = card, 0
	for _, piece in { p.tileBox, p.name, p.rarityChip, p.newChip } :: { GuiObject } do
		local past = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y - footTop
		if piece.Visible and past > 0 then
			left = math.max(left, piece.AbsolutePosition.X + piece.AbsoluteSize.X + 8 * real)
			over = math.max(over, past / real)
		end
	end
	-- the room beside three faces, also before they come, so the offer does not go when one does
	local side = RecapPickWideRules.face(p.next.Size.Y.Offset)
	local faces = if RecapPickWideRules.on(LiveFlags.isOn) and select(2, Kit.screenScale())
		then RecapPickWideRules.row(RecapPickRules.MAX, side)
		else 0
	-- (issue 5375) and what stands there now: faces on a tablet too, or the quest's button, wider than the faces
	if p.pickIn.Visible then
		faces = math.max(faces, p.pickIn.Size.X.Offset)
	end
	if faces > 0 then
		faces += p.footList.Padding.Offset
	end
	local footRight = p.foot.AbsolutePosition.X + p.foot.AbsoluteSize.X
	local taken = p.next.Size.X.Offset
		+ faces
		+ p.total.AbsoluteSize.X / real
		+ 2 * p.footList.Padding.Offset
	local high = p.next.Size.Y.Offset
	local function place(from: number): TextButton?
		local room = math.floor((footRight - from) / real - taken)
		return MomentOffer.draw(spot, offer, MomentOfferRules.RECAP, high, room)
	end
	local button = place(left)
	if button == nil and over > 0 and not RecapBeforeAfter.isOn() then
		-- a phone's portrait column ends beside the foot: a smaller portrait lifts its chips clear of it
		local full = p.tileBox.Size.X.Offset
		local small = math.floor(full - over - 4)
		if small >= full * OFFER_TILE then
			button = place(card)
			if button then
				p.tileBox.Size = UDim2.fromOffset(small, small)
			end
		end
	end
	spot.Size = UDim2.fromOffset(0, high)
	spot.Visible = button ~= nil
	if button then
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.fromScale(1, 0)
		local told = MomentOffer.onRecap
		if told and not offerTold then
			offerTold = true
			told()
		end
	end
end

local function syncPick(p: Parts)
	placePick(p)
	syncOffer(p)
end

-- (issue 3120) Keeps the whole strip on screen: when it would pass the screen's side (wide stars, big text), the strip
-- squeezes first (the gaps between its pieces and its stars close, Next cat's side padding halves and the short
-- screen's shift right shrinks; the button keeps its tap height and words), and only past that does the whole strip
-- scale down (only down, until the next redraw, so it cannot flip between two scales). Worked out from the strip's width
-- unsqueezed and the screen's scale, so a second call after the layout settles gives the same answer (no flicker).
local stripBase, stripShift = 1, 0
local function fitStrip(p: Parts)
	if shownAs() == nil or not p.strip.Visible or stripBase <= 0 then
		return
	end
	local scale = p.stripScale.Scale
	local layerW = p.layer.AbsoluteSize.X
	local starList = p.stripStars:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if scale <= 0 or layerW <= 0 or starList == nil then
		return
	end
	local function between(holder: Instance): number
		local count = 0
		for _, child in holder:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				count += 1
			end
		end
		return math.max(count - 1, 0)
	end
	local gaps, starGaps = between(p.strip), between(p.stripStars)
	local shiftGive = math.max(stripShift - STRIP_SHIFT_MIN, 0)
	local shiftNow = p.strip.Position.X.Offset
	-- design px the strip narrows by at full squeeze, and how squeezed it is now
	local most = (STRIP_GAP - STRIP_GAP_MIN) * gaps
		+ 2 * (STRIP_NEXT_PAD - STRIP_NEXT_PAD_MIN)
		+ (STRIP_STAR_GAP - STRIP_STAR_GAP_MIN) * starGaps
		+ 2 * shiftGive
	local now = (STRIP_GAP - p.stripList.Padding.Offset) * gaps
		+ 2 * (STRIP_NEXT_PAD - p.stripNextPad.PaddingLeft.Offset)
		+ (STRIP_STAR_GAP - starList.Padding.Offset) * starGaps
		+ 2 * (stripShift - shiftNow)
	-- the width at no squeeze counts the shift twice: the strip must fit a screen whose middle is that far left
	local natural = p.strip.AbsoluteSize.X / scale + 2 * shiftNow + now
	local room = 2 * (layerW / 2 - STRIP_EDGE) / stripBase
	local squeeze = if most > 0 then math.clamp((natural - room) / most, 0, 1) else 0
	local width = natural - most * squeeze
	local fit = scale
	if width > room then
		-- still too wide at full squeeze: scale so that it fits the screen less its edges, but never so far that Next
		-- cat drops under the 44 px tap size (Theme.sizes.touchMin)
		local floor = math.min(scale, STRIP_TAP_MIN / STRIP.button)
		fit = math.clamp((layerW - 2 * STRIP_EDGE) / width, floor, scale)
	end
	local function lerp(full: number, least: number): UDim
		return UDim.new(0, math.floor(full - (full - least) * squeeze + 0.5))
	end
	local gap, pad, starGap =
		lerp(STRIP_GAP, STRIP_GAP_MIN),
		lerp(STRIP_NEXT_PAD, STRIP_NEXT_PAD_MIN),
		lerp(STRIP_STAR_GAP, STRIP_STAR_GAP_MIN)
	if p.stripList.Padding ~= gap then
		p.stripList.Padding = gap
	end
	if p.stripNextPad.PaddingLeft ~= pad then
		p.stripNextPad.PaddingLeft, p.stripNextPad.PaddingRight = pad, pad
	end
	if starList.Padding ~= starGap then
		starList.Padding = starGap
	end
	local shift = UDim2.new(0.5, stripShift - math.floor(shiftGive * squeeze + 0.5), 1, -STRIP_LIFT)
	if p.strip.Position ~= shift then
		p.strip.Position = shift
	end
	if math.abs(scale - fit) > 1e-3 then
		p.stripScale.Scale = fit
	end
end

-- Sizes, scale and contents for the recap on show.
local function redraw()
	local p = parts
	local recap = shown
	if p == nil then
		return
	end
	local as = shownAs()
	if as == nil and p.layer.Visible and p.backdrop.Visible then
		-- (giftsNoFlash, issue 4741) a window opened over the card: its own dark sheet takes this one's place at once
		require(script.Parent:WaitForChild("WindowDim")).gone()
	end
	p.layer.Visible = as ~= nil
	if recap == nil or as == nil then
		midRef, wideNow = nil, false
		RecapStars.stop() -- (recapStars) no chime from a card that closed
		syncPick(p)
		tellShown()
		return
	end
	local scale, short, tiny = Kit.screenScale()
	p.cardScale.Scale = scale
	p.stripScale.Scale = scale
	local side = as == "side"
	p.backdrop.Visible = as == "card" -- no dim at the side: the clean cat stays in view
	p.card.Visible = recap.full
	p.strip.Visible = not recap.full

	local total = `+{RecapRules.total(recap)}`
	if not recap.full then
		-- On a phone held sideways the strip moves a little right, clear of the thumbstick at the bottom left.
		stripShift = if short then STRIP_SHIFT else 0
		p.strip.Position = UDim2.new(0.5, stripShift, 1, -STRIP_LIFT)
		if RecapBeforeAfter.isOn() then
			local side = PAIR_SIDE.strip
			p.stripTile.Size = UDim2.fromOffset(RecapBeforeAfter.width(side), side)
			RecapBeforeAfter.draw(p.stripTile, recap, side, wipedFor ~= recap)
			wipedFor = recap
		else
			RecapBeforeAfter.clear(p.stripTile)
			p.stripTile.Size = UDim2.fromOffset(STRIP.tile, STRIP.tile)
			Portraits.wear(
				Portraits.draw(recap.cat, recap.rarity, p.stripTile),
				recap.cat,
				recap.worn
			)
		end
		drawStars(p.stripStars, recap.stars, STRIP.star, STRIP.starText, false, recap)
		p.stripGot.Text = total
		-- (recapClaim, issue 3333) the strip is always a customer's
		p.stripNext.Text = RecapClaimRules.says(NEXT_CAT, LiveFlags.isOn(RecapClaimRules.FLAG))
		stripBase = scale
		fitStrip(p)
		syncPick(p) -- (recapPick) no pill beside the strip
		tellShown()
		return
	end

	local s: Sizes = if side
		then (if short then SIZES.sideShort else SIZES.side)
		else (if short then SIZES.short else SIZES.full)
	local paired = not side and #RecapRules.rows(recap) > PAIR_ABOVE
	-- (switch recapStars, issue 4762) the score as five big stars, its rows joined
	local big = if not side and RecapStarsRules.on(LiveFlags.isOn)
		then RecapStarsRules.score(recap)
		else nil
	local bigRows = if big then #RecapStarsRules.rows(RecapRules.rows(recap)) else 0
	if big then
		paired = bigRows > RecapStarsRules.ALONE
	end
	local beforeAfter = RecapBeforeAfter.isOn()
	-- (switch recapMiddle, issue 3223) the middle card is one frame on a screen, in the middle of the room
	local mid = not side and RecapMiddleRules.on(LiveFlags.isOn)
	local tidy = mid and RecapTidyRules.on(LiveFlags.isOn) -- (issue 3242) its leftovers
	-- the frame's height: the four row card's, in the slim look where the screen is very short (as below)
	local ref: Sizes = s
	if mid and tiny and short then
		ref = table.clone(s)
		ref.band, ref.star, ref.pad, ref.row = 46, 32, 8, 26
	end
	if paired or tiny or beforeAfter or mid then
		s = table.clone(s)
	end
	-- (recapBeforeAfter) the pair's picture side; s.tile becomes the pair's width
	local pairSide = 0
	if beforeAfter then
		pairSide = if side
			then (if short then PAIR_SIDE.sideShort else PAIR_SIDE.side)
			else (if short then PAIR_SIDE.short else PAIR_SIDE.full)
		local across = RecapBeforeAfter.width(pairSide)
		if side then
			s.width += math.max(0, across - s.tile)
		else
			s.who = math.max(s.who, across)
		end
		s.tile = across
	end
	if paired or (mid and short) or big then
		-- (recapMiddle) on a phone every card is the wide one, so each recap fills the same frame; the room is the
		-- layer's (a notch phone's side strips are out of it)
		local camera = Workspace.CurrentCamera
		local across = if mid and p.layer.AbsoluteSize.X > 0
			then p.layer.AbsoluteSize.X
			elseif camera then camera.ViewportSize.X
			else math.huge
		local room = across / scale - 48
		s.width = math.max(s.width, math.min(s.width + PAIR_WIDER, room))
	end
	wideNow = mid and (short or big ~= nil)
	if mid then
		local height = RecapCalmRules.refHeight(ref.band, ref.pad, ref.star, ref.row, ref.button)
		midRef = { height = height, pad = ref.pad, width = if wideNow then s.width else nil }
		scale = RecapMiddleRules.scale(
			scale,
			short,
			p.layer.AbsoluteSize.X,
			p.layer.AbsoluteSize.Y,
			s.width,
			height
		)
		if tidy and not short then
			-- (recapTidy) a tablet, a desktop, a TV: the card grows to a fair share of the room, by the widest card
			-- (rows two to a line) whatever this one's rows, so every card there has one scale
			scale = RecapTidyRules.grow(
				scale,
				p.layer.AbsoluteSize.X,
				p.layer.AbsoluteSize.Y,
				if paired or big then s.width else s.width + PAIR_WIDER,
				height
			)
		end
		p.cardScale.Scale = scale
	else
		midRef = nil
	end
	-- (recapMiddle) the frame is as tall as four full rows, so a card with rows two to a line keeps its full look
	if (tiny or (paired and not mid)) and short and not side then
		-- a short screen with many rows, or a very short one (issue 991): a slimmer band, stars and rows, so Next cat
		-- stays on screen under the coin pill
		s.band, s.title, s.badge = 46, 28, 68
		s.star, s.starText = 32, 22
		s.row = 28
		if tiny then
			s.pad, s.row = 8, 26
		end
	end
	if big then
		-- the badge's star says nothing the big ones do not, so the title has the band's middle to itself
		local sizes = RecapStarsRules.SIZE
		local want = if not short then sizes.full elseif tiny then sizes.tiny else sizes.short
		s.star = RecapStarsRules.side(want, s.width - 2 * s.pad - s.who - BODY_GAP)
		s.total += RecapStarsRules.TOTAL_MORE
	end
	local beside = arrange(p, side, short, s)
	p.title.AnchorPoint = Vector2.new(if big then 0.5 else 0, 0.5)
	p.starsList.HorizontalAlignment = if big
		then Enum.HorizontalAlignment.Center
		else Enum.HorizontalAlignment.Left
	local column = p.right:FindFirstChild("RightList") :: UIListLayout?
	if column then
		-- Suds's line stands under the middle of the stars; everything else is as wide as the column
		column.HorizontalAlignment = p.starsList.HorizontalAlignment
	end
	if big then
		p.badge.Visible = false
		p.title.Position = UDim2.fromScale(0.5, 0.5)
		p.starsList.Padding = UDim.new(0, RecapStarsRules.GAP)
	end
	p.card.Size = UDim2.fromOffset(s.width, 0)
	p.band.Size = UDim2.new(1, 0, 0, s.band)
	-- (textSizeFit, issue 2982) words in a fixed-height band or chip grow with the player's text size as far as its
	-- round ends hold them
	-- (the side card's band is too narrow for a bigger title: it keeps its size there)
	p.title.TextSize = if side then Kit.keepText(s.title) else Kit.pillText(s.title, s.band)
	-- The opening's kitten's naming card (#285, Design-Agent): Meet Suds!, his line, and Open the spa!
	-- (fiveStars) the same kind words at any score
	p.title.Text = if recap.mascot
		then `Meet {recap.cat}!`
		elseif (recap.score or 0) >= 1 then TITLE_SCORED
		else TITLE
	-- out of the column on a customer's card, so its list gap never pushes the card taller
	p.welcome.Parent = if recap.mascot then p.right else nil
	p.welcome.TextSize = s.starText
	-- (switch recapClaim, issue 3333) a customer's card says "Claim!": the button only closes the card
	local claims = LiveFlags.isOn(RecapClaimRules.FLAG)
	p.next.Text = if recap.mascot then OPEN_SPA else RecapClaimRules.says(NEXT_CAT, claims)
	p.badge.Size = UDim2.fromOffset(s.badge, s.badge)
	local bodyPad = p.bodyPad
	bodyPad.PaddingLeft, bodyPad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	bodyPad.PaddingTop, bodyPad.PaddingBottom = UDim.new(0, s.pad - 4), UDim.new(0, s.pad)
	if beforeAfter then
		p.tileBox.Size = UDim2.fromOffset(s.tile, pairSide)
		RecapBeforeAfter.draw(p.tileBox, recap, pairSide, wipedFor ~= recap)
		wipedFor = recap
	else
		RecapBeforeAfter.clear(p.tileBox)
		p.tileBox.Size = UDim2.fromOffset(s.tile, s.tile)
		Portraits.wear(Portraits.draw(recap.cat, recap.rarity, p.tileBox), recap.cat, recap.worn)
	end
	Kit.shrinkToFit(p.name, s.name)
	p.name.Text = RecapRules.nameOf(recap, LiveFlags.isOn) -- (recapDryWord) "Lilac Cloud", not "LilacCloud"
	-- The short card's column is narrower than "Legendary" plus "New!" side by side (Sync-Agent on an iPhone 14), so
	-- there the New! chip goes under the rarity chip. The side card's words beside the portrait fit both in a row.
	local stacked = short and recap.isNew and not side
	p.chipList.FillDirection = if stacked
		then Enum.FillDirection.Vertical
		else Enum.FillDirection.Horizontal
	local chipHeight = if stacked then 2 * s.chip + CHIP_GAP else s.chip
	p.chipRow.Size = if side
		then UDim2.fromOffset(beside, chipHeight)
		else UDim2.new(1, 0, 0, chipHeight)
	p.rarityChip.Size = UDim2.fromOffset(0, s.chip)
	p.rarityChip.BackgroundColor3 = Kit.RARITY[recap.rarity] or Kit.RARITY.Common
	Kit.rim(p.rarityChip, recap.rarity, Kit.INK)
	p.rarityText.TextSize = Kit.pillText(s.chipText, s.chip, 3)
	local held = select(2, Kit.screenScale()) == true
	if held then
		Kit.keepSmall(p.rarityText, s.chipText) -- (bigTextTrue, issue 4512) a phone's tags are lower than the text floor
	end
	p.rarityText.Text = recap.rarity
	-- (recapMiddle) at the largest text size on the shortest phone a chip's word stood half a px over its round end
	for _, tag in { p.rarityChip, p.newChip } do
		local tagPad = tag:FindFirstChildOfClass("UIPadding") :: UIPadding?
		local sidePad = UDim.new(0, if mid then 14 else 12)
		if tagPad and tagPad.PaddingLeft ~= sidePad then
			tagPad.PaddingLeft, tagPad.PaddingRight = sidePad, sidePad
		end
	end
	p.newChip.Visible = recap.isNew
	-- The opening's kitten (#285) has no rarity and pays nothing: his card is his name and his stars.
	p.chipRow.Visible = not recap.mascot
	p.newChip.Size = UDim2.fromOffset(0, s.chip)
	p.newText.TextSize = Kit.pillText(s.chipText, s.chip, 3)
	if held then
		Kit.keepSmall(p.newText, s.chipText)
	end
	if big then
		RecapStars.draw(p.stars, big, s.star)
	else
		RecapStars.stop()
		drawStars(
			p.stars,
			recap.stars,
			s.star,
			s.starText,
			recap.mascot,
			recap,
			if side then beside else s.width - 2 * s.pad - s.who - BODY_GAP,
			if side then 4 else 8
		)
	end
	-- (recapMiddle) the rows keep the four row card's height at least, so the foot and Next cat stay where they are
	local rowsMin = if mid
		then RecapMiddleRules.rowsMin(
			(midRef :: { height: number, pad: number, width: number? }).height,
			s.band,
			s.pad,
			s.star,
			s.button
		)
		else 0
	if recap.mascot and LiveFlags.isOn(Recap.SUDS_FILL_FLAG) then
		-- (sudsFill, issue 3706; live bug hunt 2026-12-20: "the lower half is a big empty space") his card pays
		-- nothing and has no rows: it is as tall as his name, stars and line, its button right under them. Rows he
		-- does get keep their own height (issue 3715: a 0 floor counted them as over the frame, and recapTidy then
		-- scaled the whole card down until Claim was under the 44 px tap on a short phone)
		local count = #RecapRules.rows(recap)
		local lines = if paired then (count + 1) // 2 else count
		rowsMin = if lines > 0 then lines * s.row + (lines - 1) * p.rowsList.Padding.Offset else 0
	elseif mid and short and s.row < 28 then
		rowsMin += 2 * (8 - 4) -- the very short screen's tighter gaps in the column (arrange): the frame keeps its height
	end
	local scrolls = false
	if big then
		local lines = if paired then (bigRows + 1) // 2 else bigRows
		if lines > 0 and rowsMin > 0 then
			s.row, scrolls = RecapStarsRules.fit(lines, rowsMin, s.row)
			p.rowsList.Padding = UDim.new(0, RecapStarsRules.LINE_GAP)
		end
	elseif tidy then
		-- (recapTidy) more lines of rows than the frame's four (nine rows are five lines) share its height, so the
		-- card keeps the frame and its middle; one too tall even so is scaled to the room (steady centres it)
		local count = #RecapRules.rows(recap)
		local lines = if paired then (count + 1) // 2 else count
		local gap = p.rowsList.Padding.Offset
		if lines * s.row + (lines - 1) * gap > rowsMin then
			gap = math.min(gap, RecapTidyRules.LINE_GAP) -- squeezed lines stand closer (arrange puts the gap back)
			p.rowsList.Padding = UDim.new(0, gap)
		end
		s.row = RecapTidyRules.rowHeight(lines, rowsMin, gap, s.row)
		local over = lines * s.row + (lines - 1) * gap - rowsMin
		if over > 0 and midRef then
			local fitted =
				RecapTidyRules.fitTall(scale, midRef.height + over, p.layer.AbsoluteSize.Y)
			if fitted < scale then
				scale = fitted
				p.cardScale.Scale = scale
			end
		end
	end
	drawRows(
		p.rows,
		recap,
		s,
		paired,
		if mid
			then s.width - 2 * s.pad - s.who - BODY_GAP - (if scrolls then RecapMore.ROOM else 0)
			else nil,
		if tidy then scale else nil,
		tidy and RecapEvenRules.on(LiveFlags.isOn),
		tidy and RecapEvenRules.loneLeftOn(LiveFlags.isOn),
		big ~= nil
	)
	local lines = (bigRows + 1) // 2
	placeRows(
		p,
		rowsMin,
		if scrolls then lines * s.row + (lines - 1) * RecapStarsRules.LINE_GAP else rowsMin,
		scrolls,
		s.row
	)
	placeGift(p, s.width - 2 * s.pad - s.who - BODY_GAP, if mid then rowsMin else 0)
	p.total.Size = UDim2.fromOffset(0, s.button)
	p.totalIcon.Size = UDim2.fromOffset(s.totalIcon, s.totalIcon)
	p.totalText.TextSize = s.total
	p.totalText.Text = total
	p.total.Visible = not recap.mascot
	p.next.TextSize = s.buttonText
	-- (claimPic, issue 4263) Claim! carries the coin picture on its left: the card's coins are what it claims. The
	-- words keep their room: the button is wider by what the picture takes over the usual padding.
	local picSide = s.button - 20
	local picPad = ClaimPic.EDGE + picSide + ClaimPic.GAP
	local picMore = math.max(0, picPad - NEXT_PAD)
	local claimPic = (claims or recap.mascot == true) and LiveFlags.isOn(ClaimPic.FLAG)
	if not (side and not short) then
		-- (issue 3002) beside the total: as wide as its words, never past the column's room left of the total
		local function width(text: string, size: number): number
			local measured = TextService:GetTextSize(
				text,
				math.max(size, NEXT_FLOOR),
				Kit.FONT,
				Vector2.new(4000, 200)
			)
			return math.ceil(measured.X * NEXT_SLACK)
		end
		local column = if side then s.width - 2 * s.pad else s.width - 2 * s.pad - s.who - BODY_GAP
		local totalW = if recap.mascot then 0 else s.totalIcon + 8 + width(total, s.total) + 28 + 12
		local want = width(p.next.Text, s.buttonText) + 2 * NEXT_PAD
		local room = column - totalW - 6
		-- (claimPic) only where the row has room for the picture beside the words
		claimPic = claimPic and want + picMore <= room
		if claimPic then
			want += picMore
		end
		p.next.AutomaticSize = Enum.AutomaticSize.None
		p.next.Size = UDim2.fromOffset(math.max(math.min(want, room), 2 * NEXT_PAD), s.button)
	end
	ClaimPic.set(
		p.next,
		if not claimPic then nil elseif recap.mascot then ClaimPic.SPA_ICON else ClaimPic.ICON,
		picSide,
		picPad
	)
	placeClose(p.close)
	lift(p)
	syncPick(p)
	tellShown()
end

function Recap.setHidden(on: boolean)
	if hidden ~= on then
		hidden = on
		redraw()
	end
end

function Recap.isOpen(): boolean
	return shown ~= nil
end

function Recap.sideShown(): boolean
	return shownAs() == "side"
end

-- True while the full card shows in the middle of the screen (not at the side, not the strip).
function Recap.cardShown(): boolean
	return shownAs() == "card"
end

-- True while the compact strip is what shows (not the full card).
function Recap.stripShown(): boolean
	return shownAs() == "strip"
end

-- Real px from the screen's bottom to the strip's top edge while it shows, else 0: Suds's bubble sits above it.
function Recap.stripTop(): number
	local p = parts
	if p == nil or shownAs() ~= "strip" then
		return 0
	end
	local scale = Kit.screenScale()
	return p.strip.AbsoluteSize.Y + STRIP_LIFT * scale
end

-- (switch claimCoins, issue 3770) fn(how, recap, from) as a card closes; `from` is the total's middle in real px
function Recap.onClosing(fn: (how: string?, recap: RecapRules.Recap, from: Vector2?) -> ())
	table.insert(closingListeners, fn)
end

function Recap.onShownChanged(fn: () -> ())
	table.insert(shownListeners, fn)
end

function Recap.padNext(): (GuiObject?, GuiObject?)
	local p = parts
	if p == nil then
		return nil, nil
	end
	local as = shownAs()
	local layer = p.cardHolder.Parent :: GuiObject?
	if as == "strip" then
		return p.stripNext, layer
	elseif as ~= nil then
		return p.next, layer
	end
	return nil, layer
end

function Recap.close(how: string?, pick: RecapPickRules.Pick?)
	local was = shown
	if was == nil then
		return
	end
	-- (claimCoins, issue 3770) the coins fly from the total as it still shows
	local p = parts
	local as = shownAs()
	local from: Vector2? = nil
	if p and (as == "card" or as == "side") and p.total.AbsoluteSize.X > 0 then
		from = p.total.AbsolutePosition + p.total.AbsoluteSize / 2
	end
	for _, fn in closingListeners do
		task.spawn(fn, how, was, from)
	end
	shown = nil
	waiting = false
	redraw()
	local closed = onClosed
	onClosed = nil
	if closed then
		closed(how, pick)
	end
end

-- (switch recapPick, issue 3195) The waiting cats (QueueViewRules.cards, as UI.setQueue gets them) and the places the
-- server would take a pick from. An open card's pill follows the line.
function Recap.setPick(cards: { RecapPickRules.Card }, places: { [number]: boolean })
	pickCards = cards
	pickable = places
	local p = parts
	if p then
		syncPick(p)
	end
end

local function reveal(recap: RecapRules.Recap)
	redraw()
	local p = parts
	if p and shownAs() ~= nil then
		Motion.popIn(if recap.full then p.card else p.strip) -- trial springs, switch springUi (#183)
		local score = RecapStarsRules.score(recap)
		if score and shownAs() == "card" and RecapStarsRules.on(LiveFlags.isOn) then
			p.rowsScroll.CanvasPosition = Vector2.zero
			RecapStars.play(p.stars, score) -- (recapStars) the stars fill one after another; Claim! does not wait
		end
	end
end

function Recap.show(
	recap: RecapRules.Recap,
	onClose: ((how: string?, pick: RecapPickRules.Pick?) -> ())?
)
	if shown ~= nil then
		Recap.close()
	end
	shown = recap
	local forRecap = MomentOffer.forRecap
	local gift = Recap.gift
	giftFor = if gift and recap.full and not recap.mascot then gift() else nil
	-- one thing to look at: no pass offer on the card with tomorrow's gift
	offerFor, offerTold = if forRecap and giftFor == nil then forRecap(recap) else nil, false
	onClosed = onClose
	-- (switch recapPick, issue 3195) a waiting cat comes out of its crate with no word from the line: while this card
	-- is open its pill looks again twice a second
	if recap.full and not recap.mascot and RecapPickRules.on(LiveFlags.isOn) then
		task.spawn(function()
			while shown == recap do
				task.wait(PICK_LOOK_SECONDS)
				local p = parts
				if p and shown == recap then
					syncPick(p)
				end
			end
		end)
	end
	-- (issue 1175, Sync's C4 run): the customer's cat walked home behind the card. The card is open
	-- from now (the tub stays empty, Next cat waits for it), but it draws only once the walk-out has played, at most
	-- WALK_WAIT seconds later.
	-- (washNoWait, issue 3126) at most WashWaitRules.RECAP_AFTER_PRINT seconds instead: the walk starts as the print ends
	local WashWaitRules = require(Shared:WaitForChild("WashWaitRules")) :: any
	local wait = WashWaitRules.walkWait(
		LiveFlags.isOn(WashWaitRules.FLAG),
		CatWalkOut.left(),
		Recap.WALK_WAIT
	)
	-- (switch loopQuick, issue 3183) with washNoWait the card no longer waits for the walk-out: it draws as the photo's
	-- print ends, while the cat walks out beside it (LoopQuickRules.cardWait)
	if LiveFlags.isOn("loopQuick") and LiveFlags.isOn(WashWaitRules.FLAG) then
		local LoopQuickRules = require(Shared:WaitForChild("LoopQuickRules")) :: any
		local PhotoFx =
			require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PhotoFx")) :: any
		wait = LoopQuickRules.cardWait(true, PhotoFx.left(), wait)
	end
	if wait > 0 then
		waiting = true
		redraw()
		task.delay(wait, function()
			if shown == recap and waiting then
				waiting = false
				reveal(recap)
			end
		end)
		return
	end
	waiting = false
	reveal(recap)
end

function Recap.build(root: Frame)
	local layer = frame("Recap", root)
	layer.Size = UDim2.fromScale(1, 1)
	layer.Visible = false
	layer.ZIndex = 10

	-- The dim behind the full card; large enough to cover the TV inset around the root too. It takes presses, so a tap
	-- beside the card does not reach the world, but it does not close the card.
	local backdrop = frame("Backdrop", layer)
	backdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	backdrop.Position = UDim2.fromScale(0.5, 0.5)
	backdrop.Size = UDim2.fromScale(1.5, 1.5)
	backdrop.BackgroundTransparency = 0.58
	backdrop.BackgroundColor3 = BACKDROP
	backdrop:SetAttribute("WarmDim", true) -- (warmTheme, issue 2543) a plain charcoal dim, not a purple tint
	backdrop.Active = true

	-- The screen scale goes on a see-through holder the size of the layer, scaled about the point the piece is
	-- anchored to, so Motion.popIn can use its own UIScale on the piece itself (one UIScale per object).
	local function scaledHolder(name: string, anchor: Vector2): (Frame, UIScale)
		local holder = frame(name, layer)
		holder.AnchorPoint = anchor
		holder.Position = UDim2.fromScale(anchor.X, anchor.Y)
		holder.Size = UDim2.fromScale(1, 1)
		local scale = Instance.new("UIScale")
		scale.Name = "RecapScale"
		scale.Parent = holder
		return holder, scale
	end

	-- The full card.
	local cardHolder, cardScale = scaledHolder("CardHolder", Vector2.new(0.5, 0.5))
	local card = frame("Card", cardHolder)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, TOPBAR_SHIFT)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.CREAM
	Kit.corner(card, UDim.new(0, 26))
	Kit.stroke(card, 4)

	local stack = frame("Stack", card)
	stack.Size = UDim2.fromScale(1, 0)
	stack.AutomaticSize = Enum.AutomaticSize.Y
	list(stack, false, 0)

	local band = frame("Band", stack)
	band.LayoutOrder = 1
	band.BackgroundTransparency = 0
	band.BackgroundColor3 = Kit.WHITE
	gradient(band, Color3.fromHex("E7DBFF"), Color3.fromHex("F6A9C9"))
	Kit.corner(band, UDim.new(0, 22))
	local title = Kit.outlined("Title", band)
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Text = TITLE

	local body = frame("Body", stack)
	body.LayoutOrder = 2
	body.Size = UDim2.fromScale(1, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	local bodyPad = padding(body, 22, 18)
	local bodyList = list(body, true, BODY_GAP)
	bodyList.HorizontalAlignment = Enum.HorizontalAlignment.Left
	bodyList.VerticalAlignment = Enum.VerticalAlignment.Top

	local who = frame("Who", body)
	who.LayoutOrder = 1
	who.AutomaticSize = Enum.AutomaticSize.Y
	local whoList = list(who, false, 8, true)
	whoList.VerticalAlignment = Enum.VerticalAlignment.Top
	local tileBox = frame("TileBox", who)
	tileBox.LayoutOrder = 1
	-- The side card's words beside the portrait (switch recapSide): the name, stars and chips move in here.
	local info = Instance.new("Frame")
	info.Name = "Info"
	info.BackgroundTransparency = 1
	info.BorderSizePixel = 0
	info.LayoutOrder = 2
	info.AutomaticSize = Enum.AutomaticSize.XY
	local infoList = list(info, false, 4)
	infoList.VerticalAlignment = Enum.VerticalAlignment.Top
	local name = words("Name", who, Kit.FONT, Kit.INK)
	name.LayoutOrder = 2
	name.AutomaticSize = Enum.AutomaticSize.None -- one line: names are at most 11 letters (Design-Agent)
	local chipRow = frame("Tags", who)
	chipRow.LayoutOrder = 3
	chipRow.Size = UDim2.fromScale(1, 0)
	local chipList = list(chipRow, true, CHIP_GAP, true)
	-- New! sits beside the rarity tag under the name, never on the star badge (decisions.md 2026-11-24).
	local rarityChip, rarityText = chip("Rarity", chipRow, Kit.RARITY.Common, 1)
	local newChip, newText = chip("New", chipRow, NEW_PINK, 2)
	newText.Text = "New!"

	local right = frame("Right", body)
	right.LayoutOrder = 2
	right.AutomaticSize = Enum.AutomaticSize.Y
	local rightList = list(right, false, 8)
	rightList.VerticalAlignment = Enum.VerticalAlignment.Top
	rightList.Name = "RightList"
	local stars = frame("Stars", right)
	stars.LayoutOrder = 1
	stars.Size = UDim2.fromScale(1, 0)
	local starsList = list(stars, true, 8)
	-- The naming card's line under the stars (the opening's kitten, #285); hidden on a customer's card.
	local welcome = words("Welcome", right, Kit.FONT, Kit.INK)
	welcome.LayoutOrder = 2
	welcome.Text = WELCOME
	welcome.Parent = nil -- in the column only on the naming card (redraw)
	local rows = frame("Rows", right)
	rows.LayoutOrder = 3
	rows.Size = UDim2.fromScale(1, 0)
	rows.AutomaticSize = Enum.AutomaticSize.Y
	local rowsList = list(rows, false, 6)
	-- (switch recapStars, issue 4762) holds the rows while they do not fit the room under the big stars
	local rowsBox = frame("RowsBox", right)
	rowsBox.LayoutOrder = 3
	rowsBox.Visible = false
	local rowsScroll = Instance.new("ScrollingFrame")
	rowsScroll.Name = "RowsScroll"
	rowsScroll.Size = UDim2.fromScale(1, 1)
	rowsScroll.BackgroundTransparency = 1
	rowsScroll.BorderSizePixel = 0
	rowsScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	rowsScroll.CanvasSize = UDim2.new()
	rowsScroll.Parent = rowsBox
	local giftBox = frame("GiftBox", right)
	giftBox.LayoutOrder = 3
	giftBox.Visible = false
	local foot = frame("Foot", right)
	foot.LayoutOrder = 4
	foot.Size = UDim2.fromScale(1, 0)
	local footList = list(foot, true, 12)
	-- (momentOffer) no width of its own: the offer hangs off its right edge, left of the total
	local offerSpot = frame("OfferSpot", foot)
	offerSpot.LayoutOrder = 0
	offerSpot.Visible = false
	local total = frame("Total", foot)
	total.LayoutOrder = 1
	total.AutomaticSize = Enum.AutomaticSize.X
	total.BackgroundTransparency = 0
	total.BackgroundColor3 = TOTAL_FILL
	Kit.corner(total, UDim.new(0, 14))
	local totalEdge = Kit.stroke(total, 3)
	totalEdge.Color = TOTAL_LINE
	local totalPad = Instance.new("UIPadding")
	totalPad.PaddingLeft, totalPad.PaddingRight = UDim.new(0, 12), UDim.new(0, 16)
	totalPad.Parent = total
	list(total, true, 8)
	local totalIcon = frame("CoinIcon", total)
	totalIcon.LayoutOrder = 1
	Icons.draw("Coins", totalIcon)
	local totalText = words("Amount", total, Kit.FONT, Kit.GOLD_INK)
	totalText.LayoutOrder = 2
	local nextButton = chunky("NextCat", NEXT_CAT, foot, GREEN_TOP, GREEN_BOTTOM)
	nextButton.LayoutOrder = 3
	-- (switch recapPickWide, issue 3212) the waiting cats' faces inside the wide card, between the total and Next cat;
	-- hidden (and out of the foot's row) until syncPick puts faces in it
	local pickIn = frame("RecapPickIn", foot)
	pickIn.LayoutOrder = 2
	pickIn.Visible = false
	nextButton.AutomaticSize = Enum.AutomaticSize.X
	local nextPad = Instance.new("UIPadding")
	nextPad.PaddingLeft, nextPad.PaddingRight = UDim.new(0, 28), UDim.new(0, 28)
	nextPad.Parent = nextButton

	local badge = frame("Badge", card)
	badge.Position = UDim2.fromOffset(-6, -14)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = Kit.CREAM
	badge.ZIndex = 2
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 4)
	local badgeStar = frame("StarBox", badge)
	badgeStar.AnchorPoint = Vector2.new(0.5, 0.5)
	badgeStar.Position = UDim2.fromScale(0.5, 0.5)
	badgeStar.Size = UDim2.fromScale(0.6, 0.6)
	Icons.draw("Star", badgeStar)

	local close = chunky("Close", "X", card, RED_TOP, RED_BOTTOM)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = CLOSE_OUT
	close.Size = UDim2.fromOffset(64, 64)
	close.TextSize = 34
	close.ZIndex = 3

	-- The strip: the same news in one line, bottom centre, no backdrop.
	local stripHolder, stripScale = scaledHolder("StripHolder", Vector2.new(0.5, 1))
	local strip = frame("Strip", stripHolder)
	strip.AnchorPoint = Vector2.new(0.5, 1)
	strip.Position = UDim2.new(0.5, 0, 1, -STRIP_LIFT)
	strip.AutomaticSize = Enum.AutomaticSize.XY
	strip.BackgroundTransparency = 0
	strip.BackgroundColor3 = Kit.CREAM
	Kit.corner(strip, UDim.new(0, 22))
	Kit.stroke(strip, 4)
	local stripPad = Instance.new("UIPadding")
	stripPad.PaddingLeft, stripPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 12)
	stripPad.PaddingTop, stripPad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	stripPad.Parent = strip
	local stripList = list(strip, true, STRIP_GAP) -- kept narrow: clear of the thumbstick on a small phone
	local stripTile = frame("TileBox", strip)
	stripTile.LayoutOrder = 1
	stripTile.Size = UDim2.fromOffset(STRIP.tile, STRIP.tile)
	local stripStars = frame("Stars", strip)
	stripStars.LayoutOrder = 2
	stripStars.AutomaticSize = Enum.AutomaticSize.XY
	list(stripStars, true, STRIP_STAR_GAP)
	local got = frame("Got", strip)
	got.LayoutOrder = 3
	got.AutomaticSize = Enum.AutomaticSize.XY
	list(got, true, 6)
	local stripGotIcon = frame("CoinIcon", got)
	stripGotIcon.LayoutOrder = 1
	stripGotIcon.Size = UDim2.fromOffset(STRIP.gotIcon, STRIP.gotIcon)
	Icons.draw("Coins", stripGotIcon)
	local stripGot = words("Amount", got, Kit.FONT, Kit.GOLD_INK)
	stripGot.LayoutOrder = 2
	stripGot.TextSize = STRIP.got
	local stripNext = chunky("NextCat", "Next cat", strip, GREEN_TOP, GREEN_BOTTOM)
	stripNext.LayoutOrder = 4
	stripNext.AutomaticSize = Enum.AutomaticSize.X
	stripNext.Size = UDim2.fromOffset(0, STRIP.button)
	stripNext.TextSize = STRIP.buttonText
	local stripNextPad = Instance.new("UIPadding")
	stripNextPad.PaddingLeft, stripNextPad.PaddingRight =
		UDim.new(0, STRIP_NEXT_PAD), UDim.new(0, STRIP_NEXT_PAD)
	stripNextPad.Parent = stripNext

	-- (switch recapPick, issue 3195) The waiting cats' pill, outside the card: a holder at the layer's top left with
	-- the screen scale, so the pill is placed in design px from where Next cat is on screen (syncPick).
	local pickHolder, pickScale = scaledHolder("PickHolder", Vector2.new(0, 0))
	local pick = frame("RecapPick", pickHolder)
	pick.AnchorPoint = Vector2.new(0, 1)
	pick.Visible = false
	local pickSay = Kit.outlined("Say", pick)
	pickSay.AutomaticSize = Enum.AutomaticSize.None
	pickSay.Text = RecapPickRules.SAY
	pickSay.TextSize = RecapPickRules.SAY_SIZE
	local pickPill = frame("Pill", pick)
	pickPill.AnchorPoint = Vector2.new(0, 1)
	pickPill.Position = UDim2.fromScale(0, 1)
	pickPill.BackgroundTransparency = 0
	pickPill.BackgroundColor3 = Kit.CREAM
	pickPill.Active = true -- a tap between two faces does not reach the world
	Kit.corner(pickPill, UDim.new(0, 44))
	Kit.stroke(pickPill, RecapPickRules.EDGE)

	-- "Next cat" in the windows' thick ink outline, on the card and on the strip (issue 1463, switch inkReach)
	ButtonInk.watch(card, ButtonInk.REACH_FLAG)
	ButtonInk.watch(strip, ButtonInk.REACH_FLAG)
	parts = {
		layer = layer,
		backdrop = backdrop,
		cardHolder = cardHolder,
		cardScale = cardScale,
		card = card,
		band = band,
		title = title,
		badge = badge,
		close = close,
		body = body,
		bodyPad = bodyPad,
		bodyList = bodyList,
		who = who,
		whoList = whoList,
		info = info,
		tileBox = tileBox,
		name = name,
		chipRow = chipRow,
		chipList = chipList,
		rarityChip = rarityChip,
		rarityText = rarityText,
		newChip = newChip,
		newText = newText,
		right = right,
		stars = stars,
		starsList = starsList,
		welcome = welcome,
		rows = rows,
		rowsBox = rowsBox,
		rowsScroll = rowsScroll,
		rowsList = rowsList,
		giftBox = giftBox,
		foot = foot,
		footList = footList,
		offerSpot = offerSpot,
		total = total,
		totalIcon = totalIcon,
		totalText = totalText,
		next = nextButton,
		stripScale = stripScale,
		strip = strip,
		stripTile = stripTile,
		stripList = stripList,
		stripNextPad = stripNextPad,
		stripStars = stripStars,
		stripGotIcon = stripGotIcon,
		stripGot = stripGot,
		stripNext = stripNext,
		pickScale = pickScale,
		pick = pick,
		pickSay = pickSay,
		pickPill = pickPill,
		pickIn = pickIn,
	}
	-- (settleLoop, issue 4519) both move the card they listen to: run again after a change of their own, not inside it
	local function settles(): boolean
		return LiveFlags.isOn(Settle.FLAG)
	end
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(Settle.wrap(function()
		local p = parts
		if p then
			lift(p)
			syncPick(p)
		end
	end, settles))
	strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local p = parts
		if p then
			fitStrip(p)
		end
	end)
	-- (recapCalm, issue 3182) the foot moved, also inside a card that kept its size (its column grew): place again.
	-- With the switch off this does nothing.
	foot:GetPropertyChangedSignal("AbsolutePosition"):Connect(Settle.wrap(function()
		local p = parts
		if p and LiveFlags.isOn(RecapCalmRules.FLAG) then
			lift(p)
		end
		if p then
			syncPick(p) -- (recapPick) the pill stays level with Next cat
		end
	end, settles))

	-- (recapPickWide, issue 3212) the total grew or shrank under the same card: the faces inside the card are fitted
	-- again. With the switch off this does nothing.
	total:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local p = parts
		if p and LiveFlags.isOn(RecapPickWideRules.FLAG) then
			syncPick(p)
		end
	end)

	-- (washUiFixes, issue 3166) each button says how it closed: the X only closes, Next cat also fetches
	-- (recapClaim, issue 3333) Claim! closes as "claim", which fetches nothing; Suds's naming card keeps "next"
	local function nextHow(): string
		local recap = shown
		local claims = LiveFlags.isOn(RecapClaimRules.FLAG) and not (recap and recap.mascot)
		return RecapClaimRules.how("next", claims)
	end
	nextButton.Activated:Connect(function()
		Recap.close(nextHow())
	end)
	close.Activated:Connect(function()
		Recap.close("close")
	end)
	-- (padGaps, issue 3707) on a gamepad the X wears B's picture and B closes the card, as every window's X
	require(script.Parent:WaitForChild("RecapPad")).attach(close, function(): boolean
		local q = parts
		return q ~= nil and shown ~= nil and q.layer.Visible and q.card.Visible
	end, function()
		Recap.close("close")
	end)
	stripNext.Activated:Connect(function()
		Recap.close(nextHow())
	end)
	-- (momentOffer) its prompt was closed, the pass was bought or the switch went off: the open card's row goes
	MomentOffer.onChanged(function()
		local p = parts
		if p then
			syncOffer(p)
		end
	end)
	-- Switched off while open: close it, so the next cat still comes.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Recap.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(Recap.FLAG) then
				Recap.close()
			end
		end)
	-- The side switch moves an open card.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Recap.SIDE_FLAG)
		:Connect(redraw)
	-- (recapPick) its switch, or one it stands on, flipped while a card is open: the pill comes or goes
	for _, name in { RecapPickRules.FLAG, table.unpack(RecapPickRules.NEEDS) } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(redraw)
	end
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. RecapPickWideRules.FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. RecapClaimRules.FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. RecapStarsRules.FLAG)
		:Connect(redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

return Recap
