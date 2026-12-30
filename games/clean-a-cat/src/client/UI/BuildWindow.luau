--!strict
-- BuildWindow: "Build and upgrades" (issue 751), behind the live switch buildWindow, off by default. Opened only from
-- its HUD button, never by itself. Two lists from BuildViewRules: the builds (price and time with Build, a countdown
-- while building, what it waits for, or Built) and the upgrades (each tool, then the next bow). The lists scroll when
-- they are taller than the screen allows. The buttons ask; a row changes only when the server's state comes back.
-- UI never fires remotes: BuildWindowController asks the server. No Robux here: Finish now stays on the board.
-- With buildTabs on (issue 1392, Derek 2026-11-30: "make tabs for the build and upgrades sections"): pill tabs at the
-- top, Build, Decor and Upgrades as BuildTabRules gives them, and only the chosen tab's rows below, with no headings.
--
--   BuildWindow.build(root)          makes the window once and returns its layer (UI registers "Build")
--   BuildWindow.set(builds, upgrades)  the rows (BuildViewRules.builds and .upgrades)
--   BuildWindow.onPress(fn)          fn(kind, id) when a row's button is pressed
--   BuildWindow.choose(name)         buildTabs: the tab to show (the UI gate's scenes use it)
--   BuildWindow.setTub(view)         (tubInBuild) the Your tub tab's view (HelperTabRules.view), nil while none
--   BuildWindow.onTub(fn)            (tubInBuild) fn(id) when the Your tub tab's green button is pressed
--
-- With tubInBuild on as well (issue 2349; Derek 2026-12-08: the Tub goes into the Build menu): a Your tub tab after
-- Build holds the Tub look line as the Helpers window's tub cards drew it (UI/HelperTubTab, the same view and the same
-- button), and the Helpers window loses its tabs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildTabRules = require(Shared:WaitForChild("BuildTabRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local HelperTabRules = require(Shared:WaitForChild("HelperTabRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))
local SpaRarerRules = require(Shared:WaitForChild("SpaRarerRules"))
local TierBarRules = require(Shared:WaitForChild("TierBarRules"))
local TierClearRules = require(Shared:WaitForChild("TierClearRules"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local BuildKeep = require(script.Parent:WaitForChild("BuildKeep"))
local BuildNow = require(script.Parent:WaitForChild("BuildNow"))
local BuildSide = require(script.Parent:WaitForChild("BuildSide"))
local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local HelperTubTab = require(script.Parent:WaitForChild("HelperTubTab"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LockLook = require(script.Parent:WaitForChild("LockLook"))
local LockWordsRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LockWordsRules"))
local MenuIcons = require(script.Parent:WaitForChild("MenuIcons"))
local MomentOffer = require(script.Parent:WaitForChild("MomentOffer"))
local RarerCats = require(script.Parent:WaitForChild("RarerCats"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local ScrollPlace = require(script.Parent:WaitForChild("ScrollPlace"))
local Window = require(script.Parent:WaitForChild("Window"))

local BuildWindow = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
-- a Buy the player cannot afford yet (#825): grey, the price still readable on the row
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("C9C4CF"), Color3.fromHex("A39DAA")
local ICON_FILL = Color3.fromHex("FFF1C2")
local DONE_FILL = Color3.fromHex("E7F6EF")
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8
local PIN_SHORT_ROOM = 28 -- design px
local MIN_TAP = 44 -- real px
local BUTTON_PAD = 28
local TOPBAR = 58 -- real px of Roblox's top bar
local TEXT_FLOOR = 19
local MEASURE_SLACK = 1.08
-- (windowRoom) a phone's font draws the tab words about 15% wider than TextService measures them (the Studio phone at
-- 667 x 375, issue 2483: "Upgrades" 75 px against 65), so the tabs' fit is judged with this on top
local TAB_WORD_SLACK = 1.2
local EDGE_ROOM = 4 -- design px inside the scrolling list for the rows' outlines
local BAR_ROOM = 10 -- design px more on the list's right, beside the scroll bar
local TAB_ON = Color3.fromHex("45226B") -- the chosen tab, as in the Cat Index
local DOT = Color3.fromHex("3DBF3F") -- a tab with a Buy the player can afford now
local EDGE_ROOM_FLAG = "edgeRoom" -- (issue 2764) MoreBelowRules.FLAG: the tab dot sits clear of its word
-- (issue 2836) each tab gets the width its picture and word were measured at, not AutomaticSize: on dev in Studio the
-- chosen tab grew around its full-size ink words (ButtonInk's InkWords, with inkPlugs' copies inside) until it filled
-- the row and pushed Tub, Decor and Tools off the card at every size
local TAB_WIDTH_FLAG = "tabWidth"

local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 38,
		badge = 96,
		pad = 18,
		gap = 10,
		rowH = 84,
		icon = 60,
		name = 24,
		say = 18,
		head = 24,
		tab = 56,
		tabText = 22,
		button = 56,
		buttonText = 22,
		room = 130, -- design px of screen height kept for the X and margins
	},
	short = {
		width = 700,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		gap = 6,
		rowH = 76,
		icon = 64, -- 48 real px at the smallest scale: model icons never under 48
		name = 21,
		say = 16,
		head = 21,
		tab = 52,
		tabText = 20,
		button = 52,
		buttonText = 20,
		room = 50,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	scroller: ScrollingFrame,
	stack: UIListLayout,
	tabsRow: Frame,
	pinned: Frame,
	tierBar: Frame,
	side: Frame?, -- (spaSide) the Spa Level checklist's bar, made the first time it shows
}

local parts: Parts? = nil
-- (spaSide, issue 4205) the Spa Level checklist down the window's left side: the design px it and its gap take from
-- the rows' width (0 while it does not show), the tabs' height it stands beside, and what lays it out for a height
local sideTake = 0
local sideTabs = 0
local sideLay: ((height: number) -> ())? = nil
local buildRows: { BuildViewRules.Row } = {}
local upgradeRows: { BuildViewRules.Row } = {}
local pressListeners: { (kind: string, id: string) -> () } = {}
local finishListeners: { (id: string) -> () } = {} -- (rowFinish) a ready row's Finish pressed
local tubView: HelperTabRules.View? = nil -- (tubInBuild) the Your tub tab
local tubListeners: { (id: string) -> () } = {}
local chosenTab: string = BuildTabRules.BUILD -- buildTabs: the tab last pressed, kept while the window closes
-- Each drawn row's words and button by "<kind>_<id>", so a ticking countdown changes only its words (issue 822): a
-- row rebuilt every second costs a phone a full redraw and can drop a tap whose button is replaced mid press.
local drawnSays: { [string]: TextLabel } = {}
-- (switch buildTick, issue 4031) the rows the last redraw drew, "<kind>_<id>". A running build's next second changes
-- only words (retext), but a row on a tab that is not up has no words drawn, which read as "a row is missing" and
-- drew the whole window again every second while any build ran (about 700 pieces a second on a phone).
local TICK_FLAG = "buildTick"
local shownRows: { [string]: boolean } = {}
local drawnButtons: { [string]: GuiButton } = {}
local offerShown = false -- (busyOffer, issue 1741) the "Your builder is busy" line
local oldLine: string? = nil -- (buildPark, issue 1939) "Old builds: ..." under the rows; nil for none
local offerListeners: { () -> () } = {}
local OFFER_FILL = Color3.fromHex("F3E8FF") -- pale lilac: a note, not a build row
local LILAC_TOP, LILAC_BOTTOM = Color3.fromHex("B48CFF"), Color3.fromHex("8B5CF6")
-- (hotelMenu, issue 1717) the row lit in gold, "<kind>_<id>", after the player asked where something is built
-- from (the Cat Hotel's door); nil once the window closes
local lit: string? = nil
-- (momentOffer, issue 5142) the one row of this drawing that carries the coin pass offer, "<kind>_<id>": the first one
-- listed that the player is short of coins for
local offerOn: string? = nil
local OFFER_TEXT = 140 -- design px a row's words keep beside it
local rowWide = 0 -- design px across a row's card
local litAt: number? = nil -- design px down the list where the lit row starts
local LIT_GOLD = Color3.fromHex("FFD84D") -- the tutorial ring's gold (Spotlight)
local LIT_FILL = Color3.fromHex("FFF6CC")
local pinFit: ((width: number) -> number)? = nil -- (buildPin) HUD/BuildTracker's strip: its height for a width

local PIP, PIP_GAP = 10, 4 -- (buildLines) design px: a line's dot and the gap between two
local LOCK_FILL = Color3.fromHex("CFC6D6") -- (buildLines) a locked row's card
local BIT_GAP = 14 -- (buildBits) design px between two bonuses on a row's line
local TUB_TOP = 6 -- (tubInBuild) design px over and beside the tub cards for their outline
local TUB_FIT_FLAG = "tubTabFit" -- (issue 3149) the tub tab fits a short screen whole

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- (switch builtGone, issue 1990, Derek 2026-12-07: "instead of showing built like this when done just clear it from
-- the list when fully completed and if all upgrades/builds of a section are done just have text that is like all
-- caught up") with the tabs on, a finished row is not listed, and a tab with nothing left shows one card.
local GONE_FLAG = "builtGone"
local CAUGHT_UP = "All caught up! More coming soon."
local BUILDING_NOW = "Your builds are on the way! More coming soon." -- (roomFill) nothing to start, builds running

local function gone(row: BuildViewRules.Row): boolean
	return row.state == "done"
		and not row.maxed
		and LiveFlags.isOn(GONE_FLAG)
		and LiveFlags.isOn(BuildTabRules.FLAG)
end

-- (switch spaTiers, issue 1989) A spa tier's badge: a gold disc with the tier's number, filling `parent`.
local TIER_GOLD = Color3.fromHex("FFC94D")
local function tierBadge(
	name: string,
	tier: number,
	parent: Instance,
	fill: Color3?,
	ink: Color3?
): Frame
	local badge = frame(name, parent)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = fill or TIER_GOLD
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 3)
	local number = Instance.new("TextLabel")
	number.Name = "Number"
	number.BackgroundTransparency = 1
	number.Size = UDim2.fromScale(1, 1)
	number.Font = Kit.FONT
	number.Text = tostring(tier)
	number.TextScaled = true
	number.TextColor3 = ink or Kit.INK
	number.ZIndex = badge.ZIndex + 1
	number.Parent = badge
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad.Parent = number
	return badge
end

-- (switch buildPieces, issue 2213) a piece's number: a blue disc with a white digit, as the level's pieces count up
local PIECE_BLUE = Color3.fromHex("2F6FDB")
local PIECE_GAP = 10 -- design px between two pieces on a waiting tier up's line
local PIECE_DIGIT = 13 -- real px: a piece's disc this tall keeps its digit at the gate's 9 px floor

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function screenSize(scale: number): Vector2
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return size / scale
end

-- (shortRed, issue 3372) The face of a Buy the player cannot afford yet: the grey of #825, or the clear red. The
-- module is required here, not at the top, where this file is near Luau's 200 locals.
local function shortFace(): (Color3, Color3)
	local ShortLook = require(script.Parent:WaitForChild("ShortLook")) :: any
	return ShortLook.face(GREY_TOP, GREY_BOTTOM)
end

local function measure(text: string, size: number): number
	local drawn = math.max(size, TEXT_FLOOR)
	return TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(2000, 200)).X * MEASURE_SLACK
end

-- (buildBits) a bonus's digits and the gap before them, with room for the arrow's own width
local function bitWide(text: string, size: number): number
	return 4 + math.ceil(measure(text, size)) + 10
end

-- Switch buildPrice (issue 1888, Derek 2026-12-06: "show the price clearly with build kinda like how it is with spa
-- supplies buying"): a Build or Buy button carries the coin and the price under its word, and the row's small line
-- drops the price so it is said once.
local PRICE_FLAG = "buildPrice"
-- Switch buildPhoneFit (issue 2734, from QA issue 2714 on Derek's "you can't see enough on mobile"): on a short screen
-- the spa tier bar is the list's first entry and scrolls with it, and with the tabs the list is as tall as the room on
-- every tab, so the window keeps one height and its tab row never moves under the finger.
local PHONE_FIT_FLAG = "buildPhoneFit"
local FIRST_FLAG = "tabRowFirst" -- (issue 2868) every tab of the window grows alike (windowBig)
local PHONE_FIT_ROOM = 22 -- (buildPhoneFit) design px kept on a short screen: the X stands on the band (windowFit)
local PRICE_COIN = 26
local PRICE_HIGH = 64 -- design px: room for the word and the coin line

local function withoutPrice(row: BuildViewRules.Row, say: string): string
	local price = row.price
	if price == nil or row.state ~= "buy" or not LiveFlags.isOn(PRICE_FLAG) then
		return say
	end
	local words = `{price} coins`
	for _, form in { `{words} · `, ` · {words}`, words } do
		local from, to = string.find(say, form, 1, true)
		if from and to then
			return string.sub(say, 1, from - 1) .. string.sub(say, to + 1)
		end
	end
	return say
end

-- (buildPrice) What a button's coin and price need across, and the button with its word over them. `large` for the big
-- buttons (bigBuild).
local function priceParts(price: number, text: number, large: boolean): (number, number)
	return if large then PRICE_COIN + 4 else PRICE_COIN,
		math.ceil(measure(tostring(price), text)) + 2
end

local function priceWide(price: number, text: number, large: boolean): number
	local coinSide, priceW = priceParts(price, text, large)
	return coinSide + 4 + priceW + 24
end

local function payButton(
	button: TextButton,
	action: string,
	price: number,
	wordText: number,
	text: number,
	large: boolean,
	short: boolean?
)
	local coinSide, priceW = priceParts(price, text, large)
	button.Text = ""
	local word = words("Word", button, wordText)
	word.AnchorPoint = Vector2.new(0.5, 0.5)
	word.Position = UDim2.fromScale(0.5, 0.3)
	word.Size = UDim2.new(1, -8, 0.5, 0)
	word.TextXAlignment = Enum.TextXAlignment.Center
	word.TextColor3 = button.TextColor3
	word.TextStrokeColor3 = button.TextStrokeColor3
	word.TextStrokeTransparency = 0
	word.Text = action
	local left = -(coinSide + 4 + priceW) / 2
	local coin = frame("Coin", button)
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.new(0.5, left, 0.72, 0)
	coin.Size = UDim2.fromOffset(coinSide, coinSide)
	Icons.draw("Coins", coin)
	local cost = words("Price", button, text)
	cost.AnchorPoint = Vector2.new(0, 0.5)
	cost.Position = UDim2.new(0.5, left + coinSide + 4, 0.72, 0)
	cost.Size = UDim2.fromOffset(priceW, coinSide)
	cost.TextColor3 = Kit.INK
	cost.Text = tostring(price)
	local ShortLook = require(script.Parent:WaitForChild("ShortLook")) :: any
	if short and ShortLook.every() then
		ShortLook.words(cost, true) -- (shortEvery, issue 4017) the price reads on the red
	end
end

-- (spaEarly, issue 4765) The price the next Spa Level's own button carries, as a row's button does; nil while the level
-- costs nothing (spaTiersFree) or a switch is off.
local function levelPrice(row: BuildViewRules.Row): number?
	local price = row.price
	if
		price
		and price > 0
		and LiveFlags.isOn(PRICE_FLAG)
		and LiveFlags.isOn("spaEarly") -- SpaTierRules.EARLY_FLAG
	then
		return price
	end
	return nil
end

-- A row's line as drawn: with the switch plainWords "Tier 2 to 3" reads "Level 2 to 3" (issue 1445).
local function sayOf(row: BuildViewRules.Row): string
	local say = if LiveFlags.isOn(BuildViewRules.READ_FLAG)
		-- (buildRead) what it does has its own line, so this line keeps the rest: price, time, tier
		then PlainWordsRules.wordsNow(
			withoutPrice(row, BuildViewRules.restOf(row, BuildViewRules.doesOf(row)))
		)
		else PlainWordsRules.wordsNow(withoutPrice(row, row.say))
	if row.state == "running" and BuildNow.shows(row.id) then
		return BuildNow.rowSay(say) -- (buildNow, issue 4023) the row's bar carries the time
	end
	if row.state == "ready" and BuildNow.one() then
		return BuildNow.readySay(say) -- (buildOne, issue 4141) the strip's bar is the one thing to tap
	end
	return say
end

-- (buildRead, issue 1508) bigger pictures on a strong tile, and a "what it does" line
local READ_ICON = { full = 96, short = 72 } -- design px; never under 56 real px
local READ_ROW = { full = 120, short = 92 }
local READ_TILE = Color3.fromHex("8CC8F0") -- a mid sky blue: cream and wood models stand out on it
local DOES_GREEN = Color3.fromHex("1E7A45") -- 5.4 to 1 on white
local MIN_ART = 56 -- real px

local function heading(text: string, order: number, s: Sizes, parent: Instance): number
	local label = words(`Head{order}`, parent, s.head)
	label.LayoutOrder = order
	label.Size = UDim2.new(1, 0, 0, s.head + 8)
	label.Text = text
	return s.head + 8
end

-- (bigBuild, issue 3355) the size of a row's button with the switch on, or nil with it off. The room is the row's
-- inside beside its picture, in design px, from the window's design width.
local function bigOf(
	s: Sizes,
	height: number,
	buttonH: number,
	word: string
): BuildViewRules.BigButton?
	if not LiveFlags.isOn(BuildViewRules.BIG_FLAG) then
		return nil
	end
	local room = s.width - 2 * s.pad - 2 * EDGE_ROOM - BAR_ROOM - 20 - s.icon - 12 - sideTake
	return BuildViewRules.bigButton(height, buttonH, s.buttonText, function(size: number): number
		return measure(word, size)
	end, room)
end

-- (buildBright, issue 5181) the strong colours: what a row's state looks like, in one table (the local limit)
local Bright = {
	FLAG = "buildBright",
	FACES = {
		buy = BrightRow.ORANGE,
		running = BrightRow.YELLOW,
		ready = BrightRow.YELLOW,
		done = BrightRow.TEAL,
	} :: { [string]: BrightRow.Face },
	TAB_ON = BrightRow.YELLOW.bottom,
	TAB = BrightRow.BLUE.bottom,
}
function Bright.on(): boolean
	return LiveFlags.isOn(Bright.FLAG)
end
-- A drawn row's colours. A locked row keeps its own dark look; one still too dear is blue beside its red button.
function Bright.row(row: BuildViewRules.Row, card: Frame)
	local face = if row.short then BrightRow.BLUE else Bright.FACES[row.state]
	if face == nil then
		return
	end
	BrightRow.paint(card, face)
	BrightRow.words(card)
	local edge = card:FindFirstChildOfClass("UIStroke")
	if edge and card.Name == lit then
		(edge :: UIStroke).Color = LIT_GOLD
	end
	BrightRow.plateUnder(card:FindFirstChild("MomentOffer"))
end

local FINISH_BADGE = 0.62 -- the tick's white badge, of the button's height
local NOW_BAR = 190 -- (buildNow) design px: a running row's bar is never narrower, so its time reads big

-- (rowFinish, issue 3355; Derek 2026-12-16: "also put the tap to finish on the right of wood counter bar") A ready
-- build's own green Finish button: a tick on a white badge (never green on green) and the word. A press goes the
-- pill's way (finishListeners, then UI.onBuildTrack): the server finishes it, nothing here does. Returns the room used.
local function drawFinish(
	row: BuildViewRules.Row,
	card: Frame,
	s: Sizes,
	height: number,
	buttonH: number
): number
	local word = BuildViewRules.FINISH_WORD
	local big = bigOf(s, height, buttonH, word)
	local tall = if big then big.height else buttonH
	local textSize = if big then big.text else s.buttonText
	local badge = math.floor(tall * FINISH_BADGE)
	local width = math.max(
		math.ceil(measure(word, textSize)) + BUTTON_PAD + badge + 6,
		if big then big.width else buttonH + 24
	)
	local button = Window.button("Finish", "", card, GREEN_TOP, GREEN_BOTTOM)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.fromScale(1, 0.5)
	button.Size = UDim2.fromOffset(width, tall)
	local disc = frame("Badge", button)
	disc.AnchorPoint = Vector2.new(0, 0.5)
	disc.Position = UDim2.new(0, 10, 0.5, 0)
	disc.Size = UDim2.fromOffset(badge, badge)
	disc.BackgroundTransparency = 0
	disc.BackgroundColor3 = Kit.WHITE
	Kit.corner(disc, UDim.new(0.5, 0))
	Kit.stroke(disc, 2)
	local tick = frame("Tick", disc)
	tick.AnchorPoint = Vector2.new(0.5, 0.5)
	tick.Position = UDim2.fromScale(0.5, 0.5)
	tick.Size = UDim2.fromScale(0.78, 0.78)
	Icons.draw("Check", tick)
	local label = words("Word", button, textSize)
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.new(0, 10 + badge + 4, 0.5, 0)
	label.Size = UDim2.new(1, -(10 + badge + 8), 1, -6)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextColor3 = button.TextColor3
	label.TextStrokeColor3 = button.TextStrokeColor3
	label.TextStrokeTransparency = 0
	label.Text = word
	button:SetAttribute("Says", `{word} {row.name}`)
	drawnButtons[card.Name] = button
	local id = row.id
	button.Activated:Connect(function()
		if not BuyGuard.take(`finish:{id}`) then
			return
		end
		for _, listener in finishListeners do
			task.spawn(listener, id)
		end
	end)
	return width + 8
end

local function drawRow(
	row: BuildViewRules.Row,
	order: number,
	base: Sizes,
	parent: Instance
): number
	local scale, short = Kit.screenScale()
	local read = LiveFlags.isOn(BuildViewRules.READ_FLAG)
	local does = if read then BuildViewRules.doesOf(row) else nil
	local s: Sizes = base
	if read then
		s = table.clone(base)
		s.icon =
			math.max(if short then READ_ICON.short else READ_ICON.full, math.ceil(MIN_ART / scale))
		s.rowH = math.max(if short then READ_ROW.short else READ_ROW.full, s.icon + 16)
	end
	local buttonH = math.max(s.button, math.ceil(MIN_TAP / scale))
	local height = math.max(s.rowH, buttonH + 12)
	local card = frame(`{row.kind}_{row.id}`, parent)
	card.LayoutOrder = order
	card.Size = UDim2.new(1, 0, 0, height)
	card.BackgroundTransparency = if row.state == "locked" then 0.35 else 0
	card.BackgroundColor3 = if row.state == "done" then DONE_FILL else Kit.WHITE
	Kit.corner(card, UDim.new(0, 18))
	local edge = Kit.stroke(card, 3)
	edge.Color = if read then Kit.INK else Kit.line()
	if card.Name == lit then
		edge.Color = LIT_GOLD
		edge.Thickness = 4
		if row.state ~= "done" then
			card.BackgroundColor3 = LIT_FILL
		end
		card.BackgroundTransparency = 0
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = card

	local icon = frame("Icon", card)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromScale(0, 0.5)
	icon.Size = UDim2.fromOffset(s.icon, s.icon)
	icon.BackgroundTransparency = 0
	icon.BackgroundColor3 = if read then READ_TILE else ICON_FILL
	Kit.corner(icon, UDim.new(0, 14))
	Kit.stroke(icon, 3)
	local art = frame("Art", icon)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.9, 0.9)
	Icons.draw(row.icon, art)
	-- (buildLines, issue 1864) the line's dots along the picture's lower edge: green for a step built
	local pipsOf = row.pipsOf or 0
	if pipsOf > 1 then
		local dots = frame("Pips", icon)
		dots.AnchorPoint = Vector2.new(0.5, 0.5)
		dots.Position = UDim2.fromScale(0.5, 1)
		dots.Size = UDim2.fromOffset(pipsOf * PIP + (pipsOf - 1) * PIP_GAP, PIP)
		dots.ZIndex = icon.ZIndex + 3
		for index = 1, pipsOf do
			local dot = frame(`Pip{index}`, dots)
			dot.Position = UDim2.fromOffset((index - 1) * (PIP + PIP_GAP), 0)
			dot.Size = UDim2.fromOffset(PIP, PIP)
			dot.BackgroundTransparency = 0
			dot.BackgroundColor3 = if index <= (row.pips or 0) then Kit.TICK_STRONG else Kit.WHITE
			dot.ZIndex = dots.ZIndex
			Kit.corner(dot, UDim.new(0.5, 0))
			Kit.stroke(dot, 2)
		end
	end

	-- (spaTiers) a tier up's row carries the tier it gives on its picture's corner
	local givesTier = row.tier
	if givesTier then
		local side = math.max(math.floor(s.icon * 0.42), 20)
		local badge = tierBadge("Tier", givesTier, icon)
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, 4, 0, -4)
		badge.Size = UDim2.fromOffset(side, side)
		badge.ZIndex = icon.ZIndex + 3
	end

	-- (buildPieces) a piece of the next spa tier carries its number on its picture's other corner
	local piece = row.piece
	if piece and not LiveFlags.isOn(BuildViewRules.STEP_FLAG) then
		local side = math.max(math.floor(s.icon * 0.42), 20)
		local badge = tierBadge("Piece", piece, icon, PIECE_BLUE, Kit.WHITE)
		badge.Position = UDim2.fromOffset(-4, -4)
		badge.Size = UDim2.fromOffset(side, side)
		badge.ZIndex = icon.ZIndex + 3
	end

	local used = 0
	local action = row.action
	local lockIcon = row.lockIcon
	local lockTier = row.lockTier
	local lockIcons: { string } = row.lockIcons or {}
	if row.state == "locked" and (lockTier or #lockIcons > 0) then
		-- (spaTiers) a row that waits for a spa tier: dark, a lock and the tier's badge. A tier up that waits for
		-- builds: a lock and their pictures. No sentence either way.
		card.BackgroundColor3 = LOCK_FILL
		card.BackgroundTransparency = 0
		local side = math.min(s.icon, buttonH)
		local right = 0
		if row.pieces then
			-- (buildPieces) the pieces show under the name, so the right keeps the lock alone
			right = 0
		elseif lockTier then
			local badge = tierBadge("OpensTier", lockTier, card)
			badge.AnchorPoint = Vector2.new(1, 0.5)
			badge.Position = UDim2.fromScale(1, 0.5)
			badge.Size = UDim2.fromOffset(side, side)
			right = side + 8
		else
			for index = #lockIcons, 1, -1 do
				local key = frame(`Opens{index}`, card)
				key.AnchorPoint = Vector2.new(1, 0.5)
				key.Position = UDim2.new(1, -right, 0.5, 0)
				key.Size = UDim2.fromOffset(side, side)
				key.BackgroundTransparency = 0
				key.BackgroundColor3 = ICON_FILL
				Kit.corner(key, UDim.new(0, 12))
				Kit.stroke(key, 3)
				local keyArt = frame("Art", key)
				keyArt.AnchorPoint = Vector2.new(0.5, 0.5)
				keyArt.Position = UDim2.fromScale(0.5, 0.5)
				keyArt.Size = UDim2.fromScale(0.88, 0.88)
				Icons.draw(lockIcons[index], keyArt)
				right += side + 6
			end
			right += 2
		end
		local lock = frame("Lock", card)
		lock.AnchorPoint = Vector2.new(1, 0.5)
		lock.Position = UDim2.new(1, -right, 0.5, 0)
		lock.Size = UDim2.fromOffset(side * 0.7, side * 0.7)
		Icons.draw("Lock", lock)
		used = right + side * 0.7 + 8
	elseif row.state == "locked" and lockIcon then
		-- (buildLines) a row locked behind another build: dark, with a lock and the picture of what opens it
		card.BackgroundColor3 = LOCK_FILL
		card.BackgroundTransparency = 0
		local side = math.min(s.icon, buttonH)
		local key = frame("Opens", card)
		key.AnchorPoint = Vector2.new(1, 0.5)
		key.Position = UDim2.fromScale(1, 0.5)
		key.Size = UDim2.fromOffset(side, side)
		key.BackgroundTransparency = 0
		key.BackgroundColor3 = ICON_FILL
		Kit.corner(key, UDim.new(0, 12))
		Kit.stroke(key, 3)
		local keyArt = frame("Art", key)
		keyArt.AnchorPoint = Vector2.new(0.5, 0.5)
		keyArt.Position = UDim2.fromScale(0.5, 0.5)
		keyArt.Size = UDim2.fromScale(0.88, 0.88)
		Icons.draw(lockIcon, keyArt)
		local lock = frame("Lock", card)
		lock.AnchorPoint = Vector2.new(1, 0.5)
		lock.Position = UDim2.new(1, -(side + 8), 0.5, 0)
		lock.Size = UDim2.fromOffset(side * 0.7, side * 0.7)
		Icons.draw("Lock", lock)
		used = side + 8 + side * 0.7 + 8
	elseif row.state == "buy" and action then
		local big = bigOf(s, height, buttonH, action)
		local width = math.ceil(measure(action, s.buttonText)) + BUTTON_PAD
		width = math.max(width, buttonH + 24)
		local textSize = s.buttonText
		if big then
			width, textSize = big.width, big.text
		end
		local button = if row.short
			then Window.button("Action", action, card, shortFace())
			else Window.button("Action", action, card, GREEN_TOP, GREEN_BOTTOM)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(1, 0.5)
		button.Size = UDim2.fromOffset(width, if big then big.height else buttonH)
		button.TextSize = textSize
		local price = row.price
		if price and LiveFlags.isOn(PRICE_FLAG) then
			width =
				math.max(width, priceWide(price, if big then s.say + 6 else s.say + 2, big ~= nil))
			local high =
				math.min(height - 10, math.max(if big then big.height else buttonH, PRICE_HIGH))
			button.Size = UDim2.fromOffset(width, high)
			payButton(
				button,
				action,
				price,
				textSize,
				if big then s.say + 6 else s.say + 2,
				big ~= nil,
				row.short
			)
		end
		button:SetAttribute(
			"Says",
			if does
				then `{action} {row.name}, {does}, {sayOf(row)}`
				else `{action} {row.name}, {sayOf(row)}`
		)
		drawnButtons[card.Name] = button
		local kind, id = row.kind, row.id
		button.Activated:Connect(function()
			-- buyGuard (issue 1234): a slot steps to its next tier in place and changes its name ("Silk bow" to "Satin
			-- bow" with tierSlots off), so the spot is the kind alone: a double tap never buys two
			if not BuyGuard.take(`build:{kind}`) then
				return
			end
			for _, listener in pressListeners do
				task.spawn(listener, kind, id)
			end
		end)
		used = width + 8
		if card.Name == offerOn then
			local keeps =
				math.max(OFFER_TEXT, measure(row.name, s.name), measure(sayOf(row), s.say))
			local bits: { BuildViewRules.Bit } = row.bits or {}
			if does and #bits > 0 then
				local wide = -BIT_GAP
				for _, bit in bits do
					wide += s.say + 8 + bitWide(bit.text, s.say + 2) + BIT_GAP
				end
				keeps = math.max(keeps, wide)
			elseif does and short then
				keeps = math.max(keeps, measure(PlainWordsRules.wordsNow(does), s.say + 2)) -- one line there
			end
			local offer = MomentOffer.draw(
				card,
				MomentOffer.now(),
				MomentOfferRules.BUILD,
				buttonH,
				math.floor(rowWide - 20 - s.icon - 12 - keeps - 8 - used - 4)
			)
			if offer then
				offer.AnchorPoint = Vector2.new(1, 0.5)
				offer.Position = UDim2.new(1, -used - 4, 0.5, 0)
				used += offer.Size.X.Offset + 12
			end
		end
	elseif row.state == "running" and BuildNow.shows(row.id) then
		-- (buildNow, issue 4023) where its button was: the hammer, "Building" and a thick bar with the time left
		local big = bigOf(s, height, buttonH, "Build")
		local width = math.max(
			math.ceil(measure("Building", s.buttonText)) + BUTTON_PAD + s.buttonText,
			if big then big.width else buttonH + 24,
			NOW_BAR
		)
		used = if BuildNow.one()
			-- (buildOne, issue 4141; Derek 2026-12-23: "just onl;y use the top one") the strip has the bar and the
			-- time: the row keeps the hammer and the word
			then BuildNow.state(card, false, width, height - 8, s.buttonText)
			else BuildNow.column(card, row.id, width, height - 8, s.buttonText, s.buttonText)
	elseif row.state == "ready" and BuildNow.one() then
		-- (buildOne) the strip's bar finishes it: the row shows the tick and "Ready", and nothing to press
		used = BuildNow.state(card, true, NOW_BAR, height - 8, s.buttonText)
	elseif row.state == "ready" and LiveFlags.isOn(BuildViewRules.FINISH_FLAG) then
		used = drawFinish(row, card, s, height, buttonH)
	elseif row.state == "done" and row.maxed then
		-- (toolRows) the top level: the button stays, grey, reading Maxed, and does nothing
		local big = bigOf(s, height, buttonH, "Maxed")
		local width = math.ceil(measure("Maxed", s.buttonText)) + BUTTON_PAD
		width = math.max(width, buttonH + 24)
		local button = Window.button("Action", "Maxed", card, GREY_TOP, GREY_BOTTOM)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(1, 0.5)
		button.Size = UDim2.fromOffset(width, buttonH)
		button.TextSize = s.buttonText
		if big then
			width = big.width
			button.Size = UDim2.fromOffset(width, big.height)
			button.TextSize = big.text
		end
		button.Active = false
		button.AutoButtonColor = false
		button:SetAttribute("Says", `{row.name} is maxed`)
		used = width + 8
	elseif row.state == "done" then
		local tick = words("Tick", card, s.name + 6)
		tick.AnchorPoint = Vector2.new(1, 0.5)
		tick.Position = UDim2.fromScale(1, 0.5)
		tick.Size = UDim2.fromOffset(s.name + 10, s.name + 10)
		tick.TextXAlignment = Enum.TextXAlignment.Center
		tick.TextColor3 = Color3.fromHex("3FA868")
		tick.Text = "✓"
		used = s.name + 18
	end

	local text = frame("Text", card)
	text.Position = UDim2.fromOffset(s.icon + 12, 0)
	text.Size = UDim2.new(1, -(s.icon + 12 + used + 4), 1, 0)
	local textList = Instance.new("UIListLayout")
	textList.SortOrder = Enum.SortOrder.LayoutOrder
	textList.VerticalAlignment = Enum.VerticalAlignment.Center
	textList.Parent = text
	local name = words("Name", text, s.name)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.name + 6)
	Kit.shrinkToFit(name, s.name)
	name.Text = row.name
	local say = words("Says", text, s.say)
	say.LayoutOrder = 2
	say.FontFace = Kit.BODY_FACE
	say.TextColor3 = Kit.INK_SOFT
	say.Size = UDim2.new(1, 0, 0, s.say + 6)
	Kit.shrinkToFit(say, s.say)
	say.Text = sayOf(row)
	if say.Text == "" and row.state == "running" and BuildNow.shows(row.id) then
		say.Visible = false -- (buildNow) the bar says the time, so the name sits in the row's middle
	end
	if say.Text == "" and row.state == "ready" and BuildNow.one() then
		say.Visible = false -- (buildOne) its finish words are the strip's
	end
	drawnSays[card.Name] = say
	local pieces = row.pieces
	if pieces and #pieces > 0 then
		-- (buildPieces) every piece of the tier up, numbered, one picture each, ticked once built
		if say.Text == "" then
			say.Visible = false
		end
		-- the number's disc never under PIECE_DIGIT real px of digit, so a small phone still reads it
		local disc = math.max(math.floor((s.say + 12) * 0.5), math.ceil(PIECE_DIGIT / scale))
		local side = math.max(s.say + 12, math.ceil(disc * 1.6))
		local stepped = LiveFlags.isOn(BuildViewRules.STEP_FLAG)
		local line = frame("Pieces", text)
		line.LayoutOrder = 4
		line.Size = UDim2.new(1, 0, 0, side + 8)
		for index, each in pieces do
			local tile = frame(`Piece{index}`, line)
			tile.AnchorPoint = Vector2.new(0, 0.5)
			tile.Position = UDim2.new(0, 6 + (index - 1) * (side + PIECE_GAP), 0.5, 0)
			tile.Size = UDim2.fromOffset(side, side)
			tile.BackgroundTransparency = 0
			tile.BackgroundColor3 = if each.done then DONE_FILL else ICON_FILL
			Kit.corner(tile, UDim.new(0, 8))
			Kit.stroke(tile, 2)
			local picture = frame("Art", tile)
			picture.AnchorPoint = Vector2.new(0.5, 0.5)
			picture.Position = UDim2.fromScale(0.5, 0.5)
			picture.Size = UDim2.fromScale(0.86, 0.86)
			Icons.draw(each.icon, picture)
			if not stepped then -- (buildStepOrder, issue 2497) no blue number discs: the list's order says it
				local number = tierBadge("Number", each.number, tile, PIECE_BLUE, Kit.WHITE)
				number.AnchorPoint = Vector2.new(0.5, 0.5)
				number.Position = UDim2.fromScale(0, 0)
				number.Size = UDim2.fromOffset(disc, disc)
				number.ZIndex = tile.ZIndex + 3
			end
			if each.done then
				local tick = frame("Done", tile)
				tick.AnchorPoint = Vector2.new(0.5, 0.5)
				tick.Position = UDim2.fromScale(1, 1)
				tick.Size = UDim2.fromOffset(math.floor(side * 0.55), math.floor(side * 0.55))
				tick.ZIndex = tile.ZIndex + 3
				Icons.draw("Check", tick)
			end
		end
		-- room for the name and the pieces on a short phone, where the disc grew to stay readable
		local need = s.name + 6 + side + 8 + 12
		if need > height then
			height = need
			card.Size = UDim2.new(1, 0, 0, height)
		end
	end
	if does then
		-- (buildRead) what it does, in its own line between the name and the price
		local doesLine = words("Does", text, s.say + 2)
		doesLine.LayoutOrder = 2
		doesLine.FontFace = Kit.BODY_FACE
		doesLine.TextColor3 = DOES_GREEN
		local lines = if short then 1 else 2 -- a short screen's row has room for one line
		doesLine.TextWrapped = lines > 1
		doesLine.Size = UDim2.new(1, 0, 0, (s.say + 2) * lines + 6)
		Kit.shrinkToFit(doesLine, s.say + 2)
		doesLine.Text = PlainWordsRules.wordsNow(does)
		doesLine.AutomaticSize = Enum.AutomaticSize.None
		say.LayoutOrder = 3
		-- (buildBits, issue 1864) the same line as pictures with digits: "2 → 3" beside a seat, "+10%" beside a
		-- coin. The words stay on the button's Says for a screen reader.
		local bits = row.bits
		if bits and #bits > 0 then
			doesLine.Text = ""
			doesLine.TextWrapped = false
			local side = s.say + 8
			doesLine.Size = UDim2.new(1, 0, 0, side + 6)
			local x = 0
			for index, bit in bits do
				local pic = frame(`BitPic{index}`, doesLine)
				pic.AnchorPoint = Vector2.new(0, 0.5)
				pic.Position = UDim2.new(0, x, 0.5, 0)
				pic.Size = UDim2.fromOffset(side, side)
				Icons.draw(bit.icon, pic)
				local wide = bitWide(bit.text, s.say + 2) - 4
				local digits = words(`Bit{index}`, doesLine, s.say + 2)
				digits.AnchorPoint = Vector2.new(0, 0.5)
				digits.Position = UDim2.new(0, x + side + 4, 0.5, 0)
				digits.Size = UDim2.fromOffset(wide, side)
				digits.FontFace = Kit.BODY_FACE
				digits.TextColor3 = DOES_GREEN
				digits.Text = bit.text
				x += side + 4 + wide + BIT_GAP
			end
		end
	end
	if Bright.on() then
		Bright.row(row, card)
	end
	if row.state == "locked" and LockLook.on() and card.Name ~= lit then
		-- (lockDark, issue 2601) plainly locked: the card dark, a big lock on its picture, and what opens it bright
		-- above the shade (the tier on a white disc, so it never reads as a gold coin price)
		LockLook.shade(card, 18)
		local side = math.floor(s.icon * 0.66)
		LockLook.bigLock(card, side, UDim2.new(0, s.icon / 2, 0.5, 0))
		for _, child in card:GetChildren() do
			if not child:IsA("GuiObject") then
				continue
			end
			local gui = child :: GuiObject
			local name: string = gui.Name
			if name == "Lock" then
				gui.Visible = false -- the big lock says it
			elseif string.sub(name, 1, 5) == "Opens" then
				LockLook.lift(gui)
				if name == "OpensTier" then
					gui.BackgroundColor3 = LockLook.TIER_FILL
				end
			end
		end
		if LockLook.wordsOn() and not row.pieces then
			-- (lockTierText, issue 2786) one white line over the dark card, right of the big lock: "Locked until
			-- Tier 3" in place of the tier's disc, or the row's own reason beside the pictures of what opens it
			local tierOnly = lockTier ~= nil
			if tierOnly then
				local disc = card:FindFirstChild("OpensTier")
				if disc and disc:IsA("GuiObject") then
					(disc :: GuiObject).Visible = false
				end
			end
			local left = s.icon + 8
			local right = if tierOnly then 0 else used
			local line = LockLook.words(card, LockWordsRules.line(lockTier, row.say), s.name + 4)
			line.AnchorPoint = Vector2.new(0, 0.5)
			line.Position = UDim2.new(0, left, 0.5, 0)
			line.Size = UDim2.new(1, -(left + right), 1, -12)
		end
	end
	return height
end

-- (tierBar, issue 2601) The next spa tier up as a bar pinned over the tabs, not a list row: its picture with the tier's
-- badge, its name, a green progress bar with "built of needed", and the pieces' pictures (ticked once built). Once
-- every piece stands the pieces give way to its green button; while it is built, to its countdown. Returns its
-- height in design px. The button asks, as a row's does; the bar changes only when the server's state comes back.
local BAR_FILL = Color3.fromHex("FFF6CC")
local BAR_TRACK = Color3.fromHex("F3E8FF")
local BAR_GREEN = Color3.fromHex("5CCB45")

local function drawTierBar(row: BuildViewRules.Row, s: Sizes, holder: Frame, width: number): number
	local scale = Kit.screenScale()
	local buttonH = math.max(s.button, math.ceil(MIN_TAP / scale))
	local height = math.max(s.icon, buttonH) + 12
	if
		LiveFlags.isOn(TierClearRules.FLAG)
		and row.state == "locked"
		and TierClearRules.nextLine(row.pieces)
	then
		height = math.max(height, s.name + s.say * 2 + 40) -- room for the "Next:" line under the bar
	end
	-- (spaRarer, issue 5218) that rarer cats come has a line of its own; on a short screen the name says it, as one more
	-- line there put the window's X over the coin pill
	local _, short = Kit.screenScale()
	if row.brings and not short then
		height = math.max(height, s.name + s.say * 3 + 48)
	end
	local card = frame(`{row.kind}_{row.id}`, holder)
	card.Size = UDim2.new(1, 0, 0, height)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = BAR_FILL
	Kit.corner(card, UDim.new(0, 18))
	local edge = Kit.stroke(card, 3)
	edge.Color = Kit.INK
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 10)
	pad.Parent = card

	local icon = frame("Icon", card)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromScale(0, 0.5)
	icon.Size = UDim2.fromOffset(s.icon, s.icon)
	icon.BackgroundTransparency = 0
	icon.BackgroundColor3 = ICON_FILL
	Kit.corner(icon, UDim.new(0, 14))
	Kit.stroke(icon, 3)
	local art = frame("Art", icon)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.9, 0.9)
	Icons.draw(row.icon, art)
	local tier = row.tier
	if tier then
		local side = math.max(math.floor(s.icon * 0.42), 20)
		local badge = tierBadge("Tier", tier, icon)
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, 4, 0, -4)
		badge.Size = UDim2.fromOffset(side, side)
		badge.ZIndex = icon.ZIndex + 3
	end

	-- the right end: the button once it can be built, else the pieces' pictures
	local right = 0
	local action = row.action
	if row.state == "buy" and action then
		local wide = math.max(math.ceil(measure(action, s.buttonText)) + BUTTON_PAD, buttonH + 24)
		local button = if row.short
			then Window.button("Action", action, card, shortFace())
			else Window.button("Action", action, card, GREEN_TOP, GREEN_BOTTOM)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(1, 0.5)
		button.TextSize = s.buttonText
		local price = levelPrice(row)
		if price then
			wide = math.max(wide, priceWide(price, s.say + 2, false))
			button.Size =
				UDim2.fromOffset(wide, math.min(height - 10, math.max(buttonH, PRICE_HIGH)))
			payButton(button, action, price, s.buttonText, s.say + 2, false, row.short)
		else
			button.Size = UDim2.fromOffset(wide, buttonH)
		end
		button:SetAttribute("Says", `{action} {row.name}, {sayOf(row)}`)
		drawnButtons[card.Name] = button
		local kind, id = row.kind, row.id
		button.Activated:Connect(function()
			if not BuyGuard.take(`build:{kind}`) then
				return
			end
			for _, listener in pressListeners do
				task.spawn(listener, kind, id)
			end
		end)
		right = wide + 8
	elseif row.state == "locked" then
		local pieces: { BuildViewRules.Piece } = row.pieces or {}
		local side = math.max(math.floor(height * 0.5), math.ceil(30 / scale))
		for index = #pieces, 1, -1 do
			local each = pieces[index]
			local tile = frame(`Piece{index}`, card)
			tile.AnchorPoint = Vector2.new(1, 0.5)
			tile.Position = UDim2.new(1, -right, 0.5, 0)
			tile.Size = UDim2.fromOffset(side, side)
			tile.BackgroundTransparency = 0
			tile.BackgroundColor3 = if each.done then DONE_FILL else Kit.WHITE
			Kit.corner(tile, UDim.new(0, 10))
			Kit.stroke(tile, 2)
			local picture = frame("Art", tile)
			picture.AnchorPoint = Vector2.new(0.5, 0.5)
			picture.Position = UDim2.fromScale(0.5, 0.5)
			picture.Size = UDim2.fromScale(0.86, 0.86)
			local building = not each.done and BuildNow.building(each.icon)
			Icons.draw(each.icon, picture, not each.done and not building)
			if each.done then
				local tick = frame("Done", tile)
				tick.AnchorPoint = Vector2.new(0.5, 0.5)
				tick.Position = UDim2.fromScale(1, 1)
				tick.Size = UDim2.fromOffset(math.floor(side * 0.5), math.floor(side * 0.5))
				tick.ZIndex = tile.ZIndex + 3
				Icons.draw("Check", tick)
			elseif building then
				BuildNow.mark(tile, side) -- (buildNow, issue 4023) the piece being built wears the hammer
			end
			right += side + 6
		end
		-- a narrow window keeps the bar's middle readable: the pieces show only while they fit beside it
		if right > (width - s.icon) * 0.45 then
			for _, child in card:GetChildren() do
				if string.sub(child.Name, 1, 5) == "Piece" then
					child:Destroy()
				end
			end
			right = 0
		end
	end

	-- the middle: the name, then the progress bar (or the countdown while it is built)
	local middle = frame("Middle", card)
	middle.Position = UDim2.fromOffset(s.icon + 12, 0)
	middle.Size = UDim2.new(1, -(s.icon + 12 + right + 4), 1, 0)
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	stack.Padding = UDim.new(0, 4)
	stack.Parent = middle
	local name = words("Name", middle, s.name)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.name + 4)
	Kit.shrinkToFit(name, s.name)
	if row.brings and not short then
		local more = words("Rarer", middle, s.say)
		more.LayoutOrder = 4
		more.FontFace = Kit.BODY_FACE
		more.TextColor3 = DOES_GREEN
		more.Size = UDim2.new(1, 0, 0, s.say + 4)
		more.Text = SpaRarerRules.LINE
		Kit.shrinkToFit(more, s.say)
	end
	local clear = LiveFlags.isOn(TierClearRules.FLAG)
	local title = if clear then TierClearRules.level(row.name) else row.name
	if LiveFlags.isOn(TierClearRules.STEP_FLAG) then
		title = TierClearRules.step(title) -- (rightWords) "Spa Level 1 → 2": rows below are locked until 2
	end
	name.Text = if row.brings and short then `{title}: {string.lower(SpaRarerRules.SAY)}` else title
	local say = words("Says", middle, s.say)
	say.LayoutOrder = 3
	say.FontFace = Kit.BODY_FACE
	say.TextColor3 = Kit.INK_SOFT
	say.Size = UDim2.new(1, 0, 0, s.say + 4)
	say.Text = sayOf(row)
	say.Visible = row.state ~= "locked" and row.state ~= "buy"
	local nextLine = if clear and row.state == "locked"
		then TierClearRules.nextLine(row.pieces)
		else nil
	if nextLine then
		say.Text = nextLine
		say.TextColor3 = DOES_GREEN
		say.Visible = true
		if BuildNow.on() then
			-- (buildNow, issue 4023) "Building: Third Tub" while that piece is built. The line is not the row's own
			-- words, so a tick leaves it alone (retext).
			local list: { BuildViewRules.Piece } = row.pieces or {}
			for _, piece in list do
				if not piece.done then
					say.Text = BuildNow.nextSay(nextLine, piece.icon)
					break
				end
			end
		end
	end
	if not (nextLine and BuildNow.on()) then
		drawnSays[card.Name] = say -- the countdown ticks in place (retext)
	end
	if row.state == "running" and BuildNow.shows(row.id) then
		-- (buildNow) the level itself is built: the hammer on its picture and the thick bar with the time left
		local side = math.max(math.floor(s.icon * 0.42), 20)
		local hammer = BuildNow.badge(icon, side)
		hammer.AnchorPoint = Vector2.new(1, 1)
		hammer.Position = UDim2.new(1, 4, 1, 4)
		hammer.ZIndex = icon.ZIndex + 3
		if BuildNow.one() then
			-- (buildOne, issue 4141) the strip has the bar: the card says "Building", and a tick leaves it alone
			say.Text = BuildNow.WORD
			say.Visible = true
			drawnSays[card.Name] = nil
		else
			say.Visible = false
			local wide = math.max(60, width - 18 - (s.icon + 12 + right + 4) - 4)
			local bar = BuildNow.bar(middle, row.id, wide, s.say + 14, s.say + 2)
			bar.LayoutOrder = 2
			bar.Size = UDim2.new(1, -4, 0, s.say + 14) -- the card's own width, as its progress bar has
		end
	end
	if row.state == "ready" and BuildNow.one() then
		say.Text = BuildNow.READY_WORD -- (buildOne) the strip's bar finishes it
		say.Visible = true
		drawnSays[card.Name] = nil
	end
	if row.state == "locked" or row.state == "buy" then
		local done, total = TierBarRules.progress(row, LiveFlags.isOn(TierClearRules.EVERY_FLAG))
		local barH = s.say + 8
		local track = frame("Progress", middle)
		track.LayoutOrder = 2
		track.Size = UDim2.new(1, -4, 0, barH)
		track.BackgroundTransparency = 0
		track.BackgroundColor3 = BAR_TRACK
		Kit.corner(track, UDim.new(0.5, 0))
		Kit.stroke(track, 2)
		local fill = frame("Fill", track)
		RoundFill.set(fill, if total > 0 then done / total else 0) -- (barRound) inside the round ends
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = BAR_GREEN
		fill.Visible = done > 0
		Kit.corner(fill, UDim.new(0.5, 0))
		local count = Kit.outlined("Count", track)
		count.AnchorPoint = Vector2.new(0.5, 0.5)
		count.Position = UDim2.fromScale(0.5, 0.5)
		count.Size = UDim2.fromScale(1, 1)
		count.AutomaticSize = Enum.AutomaticSize.None
		count.TextSize = s.say
		count.TextXAlignment = Enum.TextXAlignment.Center
		count.ZIndex = fill.ZIndex + 1
		count.Text = if clear then TierClearRules.count(done, total) else `{done}/{total}`
		card:SetAttribute("Says", `{row.name}: {done} of {total} built`)
		if Bright.on() then
			track.BackgroundColor3 = BrightRow.TRACK
			fill.BackgroundColor3 = BrightRow.FILL
		end
	end
	if Bright.on() then
		BrightRow.paint(card, BrightRow.TEAL)
		BrightRow.words(card)
	end
	return height
end

-- (spaSide, issue 4205; Derek 2026-12-23: "put spa level up checklist showing whats needed as a bar along the left
-- side menu of build as its a little too cluttered right now") The next spa tier up as a bar down the window's left
-- side, in place of drawTierBar's card: UI/BuildSide draws its picture, name, count and checklist, and the level's
-- own button or word stands in its foot as on the card (the button asks; "Building" and "Ready" as buildOne has
-- them). sideFoot is the foot's height in design px; `wide` the bar's inside width. drawSide returns what lays the
-- bar out for a height.
local function sideFoot(row: BuildViewRules.Row, s: Sizes): number
	if row.state == "locked" then
		return 0
	end
	local buttonH = math.max(s.button, math.ceil(MIN_TAP / Kit.screenScale()))
	if row.state == "buy" and levelPrice(row) then
		buttonH = math.max(buttonH, PRICE_HIGH)
	end
	return if row.state == "buy" then buttonH + 14 else s.say + 26
end

local function drawSide(
	row: BuildViewRules.Row,
	s: Sizes,
	holder: Frame,
	wide: number
): (height: number) -> ()
	local clear = LiveFlags.isOn(TierClearRules.FLAG)
	local title = if clear then TierClearRules.level(row.name) else row.name
	if LiveFlags.isOn(TierClearRules.STEP_FLAG) then
		title = TierClearRules.step(title)
	end
	local done, total = TierBarRules.progress(row, LiveFlags.isOn(TierClearRules.EVERY_FLAG))
	local drawn = BuildSide.draw(holder, {
		key = `{row.kind}_{row.id}`,
		icon = row.icon,
		tier = row.tier,
		title = title,
		done = done,
		total = total,
		count = if clear then TierClearRules.count(done, total) else `{done}/{total}`,
		pieces = BuildSide.Rules.pieces(row),
		brings = row.brings,
		must = row.state == "locked",
		under = sideFoot(row, s),
		sizes = { name = s.name, say = s.say },
		bright = Bright.on(),
	})
	local card, foot = drawn.card, drawn.foot
	card:SetAttribute("Says", `{row.name}: {done} of {total} built`)
	local action = row.action
	if row.state == "buy" and action then
		local buttonH = math.max(s.button, math.ceil(MIN_TAP / Kit.screenScale()))
		local button = if row.short
			then Window.button("Action", action, foot, shortFace())
			else Window.button("Action", action, foot, GREEN_TOP, GREEN_BOTTOM)
		button.AnchorPoint = Vector2.new(0, 1)
		button.Position = UDim2.new(0, 3, 1, -3)
		button.TextSize = s.buttonText
		local price = levelPrice(row)
		if price then
			buttonH = math.max(buttonH, PRICE_HIGH)
			payButton(button, action, price, s.buttonText, s.say + 2, false, row.short)
		end
		button.Size = UDim2.new(1, -6, 0, buttonH)
		button:SetAttribute("Says", `{action} {row.name}, {sayOf(row)}`)
		drawnButtons[card.Name] = button
		local kind, id = row.kind, row.id
		button.Activated:Connect(function()
			if not BuyGuard.take(`build:{kind}`) then
				return
			end
			for _, listener in pressListeners do
				task.spawn(listener, kind, id)
			end
		end)
	elseif row.state ~= "locked" then
		local say = words("Says", foot, s.say)
		say.FontFace = Kit.BODY_FACE
		say.TextColor3 = Kit.INK_SOFT
		say.TextXAlignment = Enum.TextXAlignment.Center
		say.AnchorPoint = Vector2.new(0, 1)
		say.Position = UDim2.fromScale(0, 1)
		say.Size = UDim2.new(1, 0, 0, s.say + 10)
		say.Text = sayOf(row)
		Kit.shrinkToFit(say, s.say)
		drawnSays[card.Name] = say -- the countdown ticks in place (retext)
		if row.state == "running" and BuildNow.shows(row.id) then
			local side = math.max(math.floor(s.icon * 0.36), 20)
			local hammer = BuildNow.badge(drawn.icon, side)
			hammer.AnchorPoint = Vector2.new(1, 1)
			hammer.Position = UDim2.new(1, 4, 1, 4)
			hammer.ZIndex = drawn.icon.ZIndex + 3
			if BuildNow.one() then
				say.Text = BuildNow.WORD -- (buildOne) the strip has the bar
				drawnSays[card.Name] = nil
			else
				say.Visible = false
				local bar = BuildNow.bar(foot, row.id, wide, s.say + 14, s.say + 2)
				bar.AnchorPoint = Vector2.new(0, 1)
				bar.Position = UDim2.new(0, 2, 1, -2)
				bar.Size = UDim2.new(1, -4, 0, s.say + 14)
			end
		end
		if row.state == "ready" and BuildNow.one() then
			say.Text = BuildNow.READY_WORD -- (buildOne) the strip's bar finishes it
			drawnSays[card.Name] = nil
		end
	end
	if Bright.on() then
		BrightRow.words(card)
	end
	return drawn.lay
end

-- (busyOffer) The line's pieces: the two builders' picture, the words and See. Returns its height in design px.
local function drawOffer(holder: Frame, s: Sizes): number
	local scale = Kit.screenScale()
	local buttonH = math.max(s.button - 8, math.ceil(MIN_TAP / scale))
	local height = buttonH + 12
	local iconSize = buttonH
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local icon = frame("Icon", holder)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 8, 0.5, 0)
	icon.Size = UDim2.fromOffset(iconSize, iconSize)
	Icons.draw("ShopBuilder2", icon)
	local action = BuildViewRules.BUSY_ACTION
	local width = math.max(math.ceil(measure(action, s.buttonText)) + BUTTON_PAD, buttonH + 24)
	local button = Window.button("See", action, holder, LILAC_TOP, LILAC_BOTTOM)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -8, 0.5, 0)
	button.Size = UDim2.fromOffset(width, buttonH)
	button.TextSize = s.buttonText
	button:SetAttribute("Says", `{action}, {BuildViewRules.BUSY_SAY}`)
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	button.Activated:Connect(function()
		for _, listener in offerListeners do
			task.spawn(listener)
		end
	end)
	local text = frame("Text", holder)
	text.Position = UDim2.fromOffset(iconSize + 18, 0)
	text.Size = UDim2.new(1, -(iconSize + 18 + width + 16), 1, 0)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = text
	local name = words("Name", text, s.say + 4)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.say + 8)
	Kit.shrinkToFit(name, s.say + 4)
	name.Text = BuildViewRules.BUSY_NAME
	local say = words("Says", text, s.say)
	say.LayoutOrder = 2
	say.FontFace = Kit.BODY_FACE
	say.TextColor3 = Kit.INK_SOFT
	say.Size = UDim2.new(1, 0, 0, s.say + 6)
	Kit.shrinkToFit(say, s.say)
	say.Text = BuildViewRules.BUSY_SAY
	return height
end

-- (switch builderAd, issue 1991, Derek 2026-12-07: "make this 2 builders look more like a sale ... make it look like
-- an advertisement for a pass not a tab of the build menu") the pill stops looking like a fourth tab: it is a gold
-- card with square shoulders, pushed to the far right end of the row, away from the tabs.
local AD_FLAG = "builderAd"
-- (offerFits, issue 4583, Derek 2026-12-25: "The two builders pop-up UI bubble goes off the right side of the menu for
-- build on mobile") the pill keeps a set width inside the room the tabs leave and its words shrink to it. Before, it
-- grew around its words, which a phone never draws under 19 screen px (Kit.minText) however small the window is.
local OFFER_FITS_FLAG = "offerFits"
local TAB_GAP = 12 -- design px between two pieces of the tabs row

-- (busyOffer) The small pill at the end of the tabs row: the two builders' picture and "2 builders". False, with
-- nothing drawn, when even "x2" does not fit the room the tabs leave (four tabs on a small phone, tubInBuild): the
-- window then lists the offer as a line instead.
local function drawOfferPill(row: Frame, s: Sizes, height: number, room: number): boolean
	local fits = LiveFlags.isOn(OFFER_FITS_FLAG)
	if fits then
		room -= EDGE_ROOM -- the pill's outline draws outside it, inside the row's end
	end
	-- a phone draws words wider than TextService says; "x2" is let in without that room, as it can shrink
	local slack = if fits then TAB_WORD_SLACK else 1
	local around = height - 10 + 12 + 18 -- the picture and the padding beside the words
	local tiny = math.ceil(measure(BuildViewRules.BUSY_TINY, s.tabText)) + around
	if tiny > room then
		return false
	end
	local button = Instance.new("TextButton")
	button.Name = "BusyOffer"
	button.LayoutOrder = 99
	button.AutoButtonColor = true
	button.AutomaticSize = Enum.AutomaticSize.X
	button.Size = UDim2.fromOffset(0, height)
	button.Font = Kit.FONT
	button.TextSize = s.tabText
	-- the short words when the tabs leave no room for "2 builders" (three tabs on a small phone)
	local long = math.ceil(measure(BuildViewRules.BUSY_SHORT, s.tabText) * slack) + around
	button.Text = if long <= room then BuildViewRules.BUSY_SHORT else BuildViewRules.BUSY_TINY
	-- (busyBuy) the tap opens the purchase prompt, so the pill says the price first when there is room for it
	-- (Review-QA on PR 1901: a child should know before tapping)
	local price = ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. BuildViewRules.BUSY_PASS)
	if LiveFlags.isOn(BuildViewRules.BUSY_BUY_FLAG) and type(price) == "number" and price > 0 then
		local priced = `{BuildViewRules.BUSY_SHORT} · {price} Robux`
		local wide = math.ceil(measure(priced, s.tabText) * slack) + around
		if wide <= room then
			button.Text = priced
		end
	end
	local ad = LiveFlags.isOn(AD_FLAG)
	button.BackgroundColor3 = if ad then Kit.GOLD else OFFER_FILL
	button.TextColor3 = Kit.INK
	button:SetAttribute("Says", `{BuildViewRules.BUSY_NAME}. {BuildViewRules.BUSY_SAY}`)
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	local across = math.ceil(measure(button.Text, s.tabText) * slack) + around
	if fits then
		across = math.min(across, room)
		button.AutomaticSize = Enum.AutomaticSize.None
		button.Size = UDim2.fromOffset(across, height)
		local label = words("Words", button, s.tabText)
		label.Size = UDim2.fromScale(1, 1)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Text = button.Text
		Kit.shrinkToFit(label, s.tabText)
		button.Text = ""
	else
		Kit.minText(button)
		Kit.keepSmall(button, s.tabText) -- (bigTextTrue, issue 4512) as measured above: grown it left the screen
	end
	Kit.corner(button, if ad then UDim.new(0, 12) else UDim.new(0.5, 0))
	if ad then
		-- the room left over goes between the tabs and the card, so the card sits at the row's right end
		local spare = room - across - (if fits then TAB_GAP else s.gap)
		if spare > 0 or not fits then -- (offerFits) an empty push still takes the row's gap
			local push = frame("OfferPush", row)
			push.LayoutOrder = 98
			push.Size = UDim2.fromOffset(math.max(0, spare), 1)
		end
	end
	local edge = Kit.stroke(button, if ad then 4 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	local iconSize = height - 10
	local side = Instance.new("UIPadding")
	side.PaddingLeft, side.PaddingRight = UDim.new(0, iconSize + 12), UDim.new(0, 18)
	side.Parent = button
	local icon = frame("Icon", button)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, -(iconSize + 6), 0.5, 0)
	icon.Size = UDim2.fromOffset(iconSize, iconSize)
	Icons.draw("ShopBuilder2", icon)
	button.Activated:Connect(function()
		for _, listener in offerListeners do
			task.spawn(listener)
		end
	end)
	button.Parent = row
	return true
end

local redraw: () -> ()

-- (buildKeep, issue 4286) A row, or the Spa Level's bar or card, in `parent`: the one drawn before when nothing it shows
-- has changed, else `draw`n now. `draw` returns its height and its top piece (nil: its card, "<kind>_<id>", in
-- `parent`). `place` tells the three looks of the Spa Level from each other and from a row. Returns the height.
local function keptRow(
	row: BuildViewRules.Row,
	place: string,
	parent: Instance,
	draw: () -> (number, GuiObject?),
	order: number?
): number
	if not BuildKeep.on() then
		return (draw())
	end
	local name = `{row.kind}_{row.id}`
	local spot = `{place}:{name}`
	local marks = {
		tostring(name == lit),
		tostring(sideTake),
		tostring(BuildNow.on()),
		tostring(BuildNow.shows(row.id)),
	}
	local offer = MomentOffer.now()
	if offer and name == offerOn then
		table.insert(marks, `{offer.key} {offer.price} {rowWide}`)
	end
	local pieces: { BuildViewRules.Piece } = row.pieces or {}
	for _, piece in pieces do
		table.insert(marks, tostring(BuildNow.building(piece.icon)))
	end
	local key = BuildKeep.Rules.rowKey(row, sayOf(row), marks)
	local was = BuildKeep.find(spot, key)
	if was then
		if was.say then
			drawnSays[name] = was.say
		end
		if was.button then
			drawnButtons[name] = was.button
		end
		if was.lay then
			sideLay = was.lay
		end
		if order then
			was.guis[1].LayoutOrder = order
		end
		return was.high
	end
	local high, top = draw()
	local gui: Instance? = top or parent:FindFirstChild(name)
	if gui and gui:IsA("GuiObject") then
		BuildKeep.put(spot, {
			key = key,
			guis = { gui :: GuiObject },
			high = high,
			say = drawnSays[name],
			button = drawnButtons[name],
			lay = if place == "side" then sideLay else nil,
		})
	end
	return high
end

-- buildTabs: the pill tabs, the chosen one filled; a dot on a tab with a Buy the player can afford. Returns the row's
-- height in design px.
-- A tab's words: with menuIcons on the window itself is "Upgrades", so its tools and bows tab reads "Tools" (#2601).
local function tabWord(name: string, pics: boolean): string
	if name == BuildTabRules.UPGRADES and MenuIcons.of(BuildViewRules.WINDOW) then
		return "Tools"
	end
	return BuildTabRules.label(name, pics)
end

local function drawTabs(
	tabs: { BuildTabRules.Tab },
	chosen: string,
	s: Sizes,
	row: Frame,
	room: number
): (number, number)
	for _, child in row:GetChildren() do
		if child:IsA("GuiObject") and not BuildKeep.holds(child) then
			child:Destroy()
		end
	end
	local scale = Kit.screenScale()
	local height = math.max(s.tab, math.ceil(MIN_TAP / scale))
	local pics = LiveFlags.isOn(BuildTabRules.PICS_FLAG)
	local picSize = height - 12
	local function wide(tab: BuildTabRules.Tab, slack: number): number
		return math.max(
			height + 24,
			math.ceil(measure(tabWord(tab.name, pics), s.tabText) * slack)
				+ (if pics then picSize + 14 else 22)
				+ (if tab.dot then 32 else 22)
		) + 12
	end
	-- (windowRoom, issue 2483: on the Studio phone at 667 x 375 the Upgrades tab stuck out past the window) when the
	-- words, measured with the room a phone's font takes over TextService's width, do not fit across, the tabs not
	-- chosen show their picture alone; the chosen one keeps its word
	local bare = false
	if pics and LiveFlags.isOn(Window.ROOM_FLAG) then
		local across = EDGE_ROOM
		for _, tab in tabs do
			across += wide(tab, TAB_WORD_SLACK)
		end
		bare = across > room
	end
	-- (tabWidth) the words get a phone font's room on top of TextService's width when the row still fits with it
	local fixed = LiveFlags.isOn(TAB_WIDTH_FLAG)
	local slack = 1
	if fixed then
		local across = EDGE_ROOM
		for _, tab in tabs do
			across += if bare and tab.name ~= chosen
				then height + 24 + 12
				else wide(tab, TAB_WORD_SLACK)
		end
		if across <= room then
			slack = TAB_WORD_SLACK
		end
	end
	local used = EDGE_ROOM -- design px across the tabs take, for the busy pill's room (busyOffer)
	for index, tab in tabs do
		local on = tab.name == chosen
		local pictureOnly = bare and not on
		local across = if pictureOnly then height + 24 + 12 else wide(tab, slack)
		used += across
		local button = Instance.new("TextButton")
		button.Name = `Tab{tab.name}`
		button.LayoutOrder = index
		button.AutoButtonColor = true
		if fixed then
			button.Size = UDim2.fromOffset(across - 12, height) -- the row's gap is the 12 left over
		else
			button.AutomaticSize = Enum.AutomaticSize.X
			button.Size = UDim2.fromOffset(0, height)
		end
		button.Font = Kit.FONT
		button.TextSize = s.tabText
		button.Text = if pictureOnly then "" else tabWord(tab.name, pics)
		button.BackgroundColor3 = if on then TAB_ON else Kit.WHITE
		button.TextColor3 = if on then Kit.WHITE else Kit.INK
		local label = tabWord(tab.name, pics)
		button:SetAttribute("Says", if tab.dot then `{label}, something to buy` else label)
		Kit.minText(button)
		Kit.corner(button, UDim.new(0.5, 0))
		local edge = Kit.stroke(button, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = Kit.INK
		if Bright.on() then
			button.BackgroundColor3 = if on then Bright.TAB_ON else Bright.TAB
			button.TextColor3 = Kit.WHITE
			Kit.stroke(button, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		end
		local least = Instance.new("UISizeConstraint")
		least.MinSize = Vector2.new(height + 24, 0)
		least.Parent = button
		local side = Instance.new("UIPadding")
		side.PaddingLeft, side.PaddingRight =
			UDim.new(0, if pics then picSize + 14 else 22), UDim.new(0, if tab.dot then 32 else 22)
		if pictureOnly then
			side.PaddingLeft, side.PaddingRight = UDim.new(0, 0), UDim.new(0, 0)
		end
		side.Parent = button
		local picture = BuildTabRules.PICTURES[tab.name]
		if pics and picture then
			-- (buildTabPics) the tab's picture on a white round, so it reads on the chosen tab's dark fill too
			local pic = frame("Picture", button)
			pic.AnchorPoint = if pictureOnly then Vector2.new(0.5, 0.5) else Vector2.new(0, 0.5)
			pic.Position = if pictureOnly
				then UDim2.fromScale(0.5, 0.5)
				else UDim2.new(0, -(picSize + 8), 0.5, 0)
			pic.Size = UDim2.fromOffset(picSize, picSize)
			pic.BackgroundTransparency = 0
			pic.BackgroundColor3 = Kit.WHITE
			Kit.corner(pic, UDim.new(0.5, 0))
			local art = frame("Art", pic)
			art.AnchorPoint = Vector2.new(0.5, 0.5)
			art.Position = UDim2.fromScale(0.5, 0.5)
			art.Size = UDim2.fromScale(0.86, 0.86)
			Icons.draw(picture, art)
		end
		if tab.dot then
			local dot = frame("Dot", button)
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = if pictureOnly
				then UDim2.new(1, -10, 0.5, 0) -- the pill's right end, beside the picture
				-- just after the word, inside the pill's right padding; (edgeRoom) further from it: on Studio's iPhone 14
				-- the dot touched the end of "Buildings", as a phone draws words a little wider than TextService says
				else UDim2.new(1, if LiveFlags.isOn(EDGE_ROOM_FLAG) then 15 else 10, 0.5, 0)
			dot.Size = UDim2.fromOffset(14, 14)
			dot.BackgroundTransparency = 0
			dot.BackgroundColor3 = DOT
			Kit.corner(dot, UDim.new(0.5, 0))
		end
		local name = tab.name
		button.Activated:Connect(function()
			if chosenTab ~= name then
				chosenTab = name
				redraw()
			end
		end)
		button.Parent = row
	end
	row.Size = UDim2.new(1, 0, 0, height + EDGE_ROOM * 2)
	return height + EDGE_ROOM * 2, used
end

function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local screen = screenSize(scale)
	-- (tierBar, issue 2601) the next spa tier up in its own bar under the pinned strip, and out of the list
	local tierRow = if LiveFlags.isOn(TierBarRules.FLAG) then TierBarRules.pick(buildRows) else nil
	local listRows = TierBarRules.without(buildRows, tierRow)
	-- (spaSide, issue 4205) while the level may stand at the side the window asks for the bar's width on top of its
	-- own, so on a PC the rows keep the width they were laid out for. Not on a short screen: a phone's window is the
	-- room's width already (windowBig), and one made wider without that put its X over the coin pill.
	local sideOn = tierRow ~= nil and BuildSide.on()
	local asks = s.width + (if sideOn and not short then BuildSide.Rules.EXTRA else 0)
	local width = math.min(Window.wide(asks, p.window), screen.X - SCREEN_MARGIN)
	MenuIcons.dress(p.window, BuildViewRules.WINDOW, BuildViewRules.TITLE, "Build") -- (menuIcons, issue 2601) its word and picture
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad
	p.stack.Padding = UDim.new(0, s.gap)
	-- (buildKeep, issue 4286) the pieces whose look has not changed stay, and are placed again below
	BuildKeep.start(`{scale}|{short}|{screen.X}|{width}`)
	for _, child in p.scroller:GetChildren() do
		if child:IsA("GuiObject") and not BuildKeep.holds(child) then
			child:Destroy()
		end
	end
	table.clear(drawnSays)
	table.clear(drawnButtons)
	table.clear(shownRows)
	local total = 0
	local order = 0
	local tubFrame: Frame? = nil -- (roomFill) the Tub tab's cards, button and line
	litAt = nil
	local function add(height: number)
		total += height + (if order > 1 then s.gap else 0)
	end
	offerOn = nil
	local function addRow(row: BuildViewRules.Row)
		order += 1
		if offerOn == nil and MomentOffer.now() and row.state == "buy" and row.short then
			offerOn = `{row.kind}_{row.id}`
		end
		shownRows[`{row.kind}_{row.id}`] = true
		local high = keptRow(row, "row", p.scroller, function(): (number, GuiObject?)
			return drawRow(row, order, s, p.scroller), nil
		end, order)
		add(high)
		if `{row.kind}_{row.id}` == lit then
			litAt = total - high
		end
	end
	-- (buildPin, issue 1591) the running builds pinned in one row at the top, over the tabs
	local pinHigh = 0
	local fit = pinFit
	if fit then
		local strip = fit(width - s.pad * 2 - EDGE_ROOM * 2)
		p.pinned.Visible = strip > 0
		if strip > 0 then
			pinHigh = strip + EDGE_ROOM * 2 + s.gap
			p.pinned.Size = UDim2.new(1, 0, 0, strip + EDGE_ROOM * 2)
		end
	end
	for _, child in p.tierBar:GetChildren() do
		if child:IsA("GuiObject") and not BuildKeep.holds(child) then
			child:Destroy()
		end
	end
	local barHigh = 0
	-- a short screen that already pins running builds has no height left for a second strip: there the bar is the
	-- list's first entry and scrolls with it (the gate's BuildPinnedFinish on a small phone)
	-- (buildPhoneFit, issue 2734) on every short screen: one build row showed on a 667 x 375 phone under the tabs, the
	-- tier bar and the second tab row
	local phoneFit = LiveFlags.isOn(PHONE_FIT_FLAG)
	local tabbed = LiveFlags.isOn(BuildTabRules.FLAG)
	-- the list's room under the tabs: never past the room under Roblox's top bar
	local function roomLeft(tabs: number): number
		return screen.Y
			- TOPBAR / scale
			- (if phoneFit and short then PHONE_FIT_ROOM else s.room)
			- s.band
			- s.pad * 2
			- tabs
			- pinHigh
			- (if short and pinHigh > 0 and tabbed then PIN_SHORT_ROOM else 0)
	end
	-- (spaSide, issue 4205) the level as a bar down the left side, beside the tabs and the rows, where the window is
	-- wide enough for both and the room under the strip is as tall as the bar's least; else the card as it was
	local sideWide = 0
	local sideGood = 0
	if tierRow and sideOn then
		local wide = BuildSide.Rules.width(width - s.pad * 2)
		local count = #BuildSide.Rules.pieces(tierRow)
		local fixed = BuildSide.fixed({ name = s.name, say = s.say }) + sideFoot(tierRow, s)
		if
			wide > 0
			and roomLeft(0) >= BuildSide.Rules.least(fixed, count, tierRow.state == "locked")
		then
			sideWide = wide
			sideGood = BuildSide.Rules.good(fixed, count)
				-- not on a short screen: a taller window there puts its X over the coin pill
				+ (
					if tierRow.brings and not short
						then RarerCats.high(wide - EDGE_ROOM * 2 - 12, true)
						else 0
				)
		end
	end
	local take = if sideWide > 0 then sideWide + BuildSide.Rules.GAP else 0
	local listWide = width - take
	rowWide = listWide - s.pad * 2 - EDGE_ROOM * 2 - BAR_ROOM
	-- what the bar takes from the width the rows' buttons were sized for (bigOf)
	sideTake = if take > 0 then math.clamp(s.width - (width - take), 0, take) else 0
	sideLay = nil
	local sideFrame = p.side
	if sideFrame then
		sideFrame.Visible = sideWide > 0
		for _, child in sideFrame:GetChildren() do
			if not BuildKeep.holds(child) then
				child:Destroy()
			end
		end
	end
	if tierRow and sideWide > 0 then
		local holder: Frame = sideFrame or frame("Side", p.window.body)
		p.side = holder
		holder.Visible = true
		holder.Position = UDim2.fromOffset(EDGE_ROOM, pinHigh + EDGE_ROOM)
		holder.Size = UDim2.fromOffset(sideWide - EDGE_ROOM * 2, 0)
		shownRows[`{tierRow.kind}_{tierRow.id}`] = true
		keptRow(tierRow, "side", holder, function(): (number, GuiObject?)
			sideLay = drawSide(tierRow, s, holder, sideWide - EDGE_ROOM * 2 - 16)
			return 0, nil
		end)
	end
	local barInList = tierRow ~= nil and sideWide == 0 and short and (pinHigh > 0 or phoneFit)
	local function addBar()
		local row = tierRow
		if row == nil or not barInList then
			return
		end
		order += 1
		shownRows[`{row.kind}_{row.id}`] = true
		add(keptRow(row, "listBar", p.scroller, function(): (number, GuiObject?)
			local holder = frame("TierBarRow", p.scroller)
			holder.LayoutOrder = order
			local high = drawTierBar(row, s, holder, width - s.pad * 2 - EDGE_ROOM * 2)
			holder.Size = UDim2.new(1, 0, 0, high)
			return high, holder
		end, order))
	end
	p.tierBar.Visible = tierRow ~= nil and not barInList and sideWide == 0
	if tierRow and not barInList and sideWide == 0 then
		shownRows[`{tierRow.kind}_{tierRow.id}`] = true
		local high = keptRow(tierRow, "topBar", p.tierBar, function(): (number, GuiObject?)
			return drawTierBar(tierRow, s, p.tierBar, width - s.pad * 2 - EDGE_ROOM * 2), nil
		end)
		p.tierBar.Position = UDim2.fromOffset(EDGE_ROOM, pinHigh + EDGE_ROOM)
		p.tierBar.Size = UDim2.new(1, -EDGE_ROOM * 2, 0, high)
		barHigh = high + EDGE_ROOM * 2 + s.gap
	end
	pinHigh += barHigh
	p.tabsRow.Position = UDim2.fromOffset(take, pinHigh)
	local tabsHigh = 0
	p.tabsRow.Visible = tabbed
	-- (busyOffer, issue 1741) while the one builder is busy: with the tabs, a small "2 builders" pill at the tabs'
	-- end, so no build row is pushed off a phone; with no tabs, a calm line first in the list
	local offered = offerShown and LiveFlags.isOn(BuildViewRules.BUSY_FLAG)
	if offered and not tabbed then
		order += 1
		local offer = frame("BusyOffer", p.scroller)
		offer.LayoutOrder = order
		offer.BackgroundTransparency = 0
		offer.BackgroundColor3 = OFFER_FILL
		Kit.corner(offer, UDim.new(0, 16))
		Kit.stroke(offer, 2)
		local high = drawOffer(offer, s)
		offer.Size = UDim2.new(1, 0, 0, high)
		add(high)
	end
	local onBuildTab = not tabbed -- (buildPark) the old builds' line goes with the builds
	if tabbed then
		local view = tubView
		local tubbed = view ~= nil and HelperTabRules.inBuild(LiveFlags.isOn)
		local tabs = BuildTabRules.tabs(
			listRows,
			upgradeRows,
			tubbed,
			LiveFlags.isOn(BuildTabRules.MERGE_FLAG)
		)
		local shownTab = BuildTabRules.pick(tabs, chosenTab)
		local chosen = if shownTab then shownTab.name else chosenTab
		onBuildTab = chosen == BuildTabRules.BUILD
		local tabsKey = if BuildKeep.on()
			then BuildKeep.Rules.tabsKey(tabs, {
				chosen,
				tostring(listWide),
				tostring(offered),
				tostring(
					ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. BuildViewRules.BUSY_PASS)
				),
			})
			else ""
		local tabsWas = BuildKeep.find("tabs", tabsKey)
		local tabsTall, tabsWide, pillFits
		if tabsWas then
			tabsTall, tabsWide, pillFits = tabsWas.high, tabsWas.wide or 0, tabsWas.fits == true
		else
			tabsTall, tabsWide = drawTabs(tabs, chosen, s, p.tabsRow, listWide - s.pad * 2)
			pillFits = offered
				and drawOfferPill(
					p.tabsRow,
					s,
					tabsTall - EDGE_ROOM * 2,
					listWide - s.pad * 2 - tabsWide
				)
			local drawn: { GuiObject } = {}
			for _, child in p.tabsRow:GetChildren() do
				if child:IsA("GuiObject") then
					table.insert(drawn, child :: GuiObject)
				end
			end
			BuildKeep.put(
				"tabs",
				{ key = tabsKey, guis = drawn, high = tabsTall, wide = tabsWide, fits = pillFits }
			)
		end
		p.tabsRow.Size = UDim2.new(1, -take, 0, tabsTall)
		tabsHigh = tabsTall + s.gap
		if #tabs == 0 and not offered and RoomFill.on() then
			-- (roomFill, issue 3663) no tabs to show (nothing left to build): no empty tab row over the list (it left
			-- a 60 px band under the pinned strip on a phone)
			tabsHigh = 0
			p.tabsRow.Visible = false
		end
		if offered and not pillFits then
			-- no room beside the tabs: the calm line first in the list, as with no tabs
			order += 1
			local offer = frame("BusyOffer", p.scroller)
			offer.LayoutOrder = order
			offer.BackgroundTransparency = 0
			offer.BackgroundColor3 = OFFER_FILL
			Kit.corner(offer, UDim.new(0, 16))
			Kit.stroke(offer, 2)
			local high = drawOffer(offer, s)
			offer.Size = UDim2.new(1, 0, 0, high)
			add(high)
		end
		local onTub = shownTab ~= nil and shownTab.name == BuildTabRules.TUB and view ~= nil
		-- (tubTabFit, issue 3149: on the iPhone 14 in Studio the tub tab's cards were cut at the window's bottom and
		-- its green button was out of sight) on a short screen the tub tab leaves the spa tier bar to the Buildings
		-- tab and its pictures shrink until the cards, the look line and the button fit the window
		local tubFit = onTub and short and LiveFlags.isOn(TUB_FIT_FLAG)
		if not tubFit then
			addBar()
		end
		if shownTab and shownTab.name == BuildTabRules.TUB and view then
			-- (tubInBuild) the tub cards, the look line and the one button, as the Helpers window drew them
			order += 1
			local tub = frame("YourTub", p.scroller)
			tubFrame = tub
			tub.LayoutOrder = order
			-- the cards' outline reaches above their box: room for it under the tabs, as the list's rows have
			local most = if tubFit then roomLeft(tabsHigh) - TUB_TOP - EDGE_ROOM * 2 else nil
			local high = HelperTubTab.height(view, short, most) + TUB_TOP
			tub.Size = UDim2.new(1, 0, 0, high)
			local room = Instance.new("UIPadding")
			room.PaddingTop = UDim.new(0, TUB_TOP)
			room.PaddingLeft, room.PaddingRight = UDim.new(0, TUB_TOP), UDim.new(0, TUB_TOP)
			room.Parent = tub
			-- the list's inside, less the tub's own room: the cards were drawn BAR_ROOM too wide, overflowed their
			-- centred strip and lost the first card's left outline to the list's edge (issue 2801)
			HelperTubTab.draw(
				view,
				tub,
				short,
				listWide - s.pad * 2 - EDGE_ROOM * 2 - BAR_ROOM - TUB_TOP * 2,
				function(id: string)
					for _, fn in tubListeners do
						task.spawn(fn, id)
					end
				end,
				most
			)
			add(high)
		elseif shownTab then
			local listed = 0
			for _, row in shownTab.rows do
				if not gone(row) then
					listed += 1
					addRow(row)
				end
			end
			if listed == 0 and #shownTab.rows > 0 and RoomFill.on() then
				-- (roomFill, issue 3646) a big tick and the line in the middle of the list's room
				order += 1
				local note = RoomFill.note(
					p.scroller,
					"Check",
					CAUGHT_UP,
					listWide - 2 * s.pad,
					roomLeft(tabsHigh),
					s.head
				)
				note.frame.LayoutOrder = order
				add(s.rowH)
			elseif listed == 0 and #shownTab.rows > 0 then
				-- (builtGone) everything here is built: a tick and one friendly line
				order += 1
				local card = frame("CaughtUp", p.scroller)
				card.LayoutOrder = order
				card.BackgroundTransparency = 0
				card.BackgroundColor3 = Kit.WHITE
				card.Size = UDim2.new(1, 0, 0, s.rowH)
				Kit.corner(card, UDim.new(0, 16))
				Kit.stroke(card, 2)
				local tick = frame("Tick", card)
				tick.AnchorPoint = Vector2.new(0, 0.5)
				tick.Position = UDim2.new(0, s.pad, 0.5, 0)
				tick.Size = UDim2.fromOffset(s.rowH * 0.5, s.rowH * 0.5)
				Icons.draw("Check", tick)
				local say = words("Say", card, s.head)
				say.Position = UDim2.fromOffset(s.pad * 2 + s.rowH * 0.5, 0)
				say.Size = UDim2.new(1, -(s.pad * 3 + s.rowH * 0.5), 1, 0)
				say.TextWrapped = true
				say.Text = CAUGHT_UP
				add(s.rowH)
			end
		end
	elseif #listRows > 0 or barInList then
		addBar()
		order += 1
		add(heading("Builds", order, s, p.scroller))
		for _, row in listRows do
			addRow(row)
		end
	end
	if not tabbed and #upgradeRows > 0 then
		order += 1
		add(heading("Upgrades", order, s, p.scroller))
		for _, row in upgradeRows do
			addRow(row)
		end
	end
	-- (buildPark, issue 1939) the parked builds' bonuses a save keeps, one quiet line under the rows of the Build tab
	local old = oldLine
	if old and onBuildTab then
		order += 1
		local label = words("OldBuilds", p.scroller, s.head - 2)
		label.LayoutOrder = order
		label.TextWrapped = true
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextTransparency = 0.25
		label.Text = old
		local wide = listWide - s.pad * 2 - EDGE_ROOM * 2
		local rows = math.max(1, math.ceil(measure(old, s.head - 2) / math.max(wide, 1)))
		local high = rows * (s.head + 2) + 4
		label.Size = UDim2.new(1, 0, 0, high)
		add(high)
	end
	-- (roomFill, issue 3663) nothing left to list (late game: the last builds running in the pinned strip, nothing to
	-- start): the Build picture big in the list's room and one line, not a blank list under the strip
	if total == 0 and tubFrame == nil and RoomFill.on() then
		order += 1
		-- (buildInstant, issue 4734) builds take no time, so none is ever on its way
		local onWay = pinHigh > 0 and not LiveFlags.isOn("buildInstant")
		local note = RoomFill.note(
			p.scroller,
			if onWay then "Clock" else "Check",
			if onWay then BUILDING_NOW else CAUGHT_UP,
			listWide - 2 * s.pad,
			roomLeft(tabsHigh),
			s.head
		)
		note.frame.LayoutOrder = order
		-- as tall as the list's room, so the spread below adds no band over it (a row's height left an 83 px band
		-- between the pinned strip and the picture on a phone)
		add(math.max(s.rowH, roomLeft(tabsHigh)))
	end
	BuildKeep.sweep() -- (buildKeep) what this drawing no longer shows goes, before the rows are measured
	-- as tall as the rows, but never past the room under Roblox's top bar; past that it scrolls
	-- on a short screen with the pinned strip and the tabs both showing, the X came up over the coin pill: keep
	-- PIN_SHORT_ROOM more clear there
	local room = roomLeft(tabsHigh)
	local shown = math.max(s.rowH, math.min(total, room))
	if phoneFit and tabbed then
		-- (buildPhoneFit) every tab as tall as the room: the window kept changing height between its tabs and moved
		-- its tab row under the finger, so a second tap landed outside it
		shown = math.max(s.rowH, room)
	end
	if sideWide > 0 then
		-- (spaSide) the list is never shorter than the bar beside it and the tabs reads well at
		shown = math.max(shown, math.min(room, sideGood - tabsHigh))
	end
	sideTabs = tabsHigh
	p.scroller.Position = UDim2.fromOffset(take, tabsHigh + pinHigh)
	p.scroller.Size = UDim2.new(1, -take, 0, shown + EDGE_ROOM * 2)
	local laySide = sideLay
	if laySide then
		laySide(tabsHigh + shown)
	end
	p.scroller.CanvasSize = UDim2.fromOffset(0, total + EDGE_ROOM * 2)
	-- (tabRowFirst, issue 2868) windowBig grew the list only on a tab with rows out of sight, so on a tablet the window
	-- was 72 px taller on Buildings than on Decor and moved on the first tap: every tab says the room is its tallest
	-- tab's, so each grows alike to the room left
	p.scroller:SetAttribute(
		Window.TALLEST_ATTR,
		if phoneFit and tabbed and LiveFlags.isOn(FIRST_FLAG) then screen.Y else nil
	)
	p.scroller.ScrollingEnabled = total > shown
	-- (roomFill, issue 3646) the rows spread over a list taller than they are: no blank band under the last row. The
	-- list keeps its own height (a redraw on the group frame's spare lost a controller's selected button)
	local tub = tubFrame
	if tub and RoomFill.on() and total <= shown and not short then
		-- (roomFill) the Tub tab is one block: it takes the whole list, and its cards, line and button spread over it
		-- (not on a short screen, where windowRoom may trim the list after this and the button would go out of sight)
		local before = tub.Size.Y.Offset
		local high = shown - (total - before)
		if high > before then
			tub.Size = UDim2.new(1, 0, 0, high)
			p.scroller.CanvasSize = UDim2.fromOffset(0, total - before + high + EDGE_ROOM * 2)
		end
		RoomFill.spread(tub)
	end
	-- (buildTop, issue 3764, Derek 2026-12-21: "if not many ugprades left bring them to the top no need for so much
	-- blank space") the rows sit at the top of the list, under the tabs, and are not spread to its middle
	-- The Tub tab's block keeps its spread over the whole list (it is one block, already as tall as the room).
	RoomFill.spread(p.scroller, nil, LiveFlags.isOn("buildTop") and tub == nil)
	local at = litAt
	if at ~= nil then
		-- the lit row in view: at the top of the list, or as far down as the list scrolls
		local scroller = p.scroller
		local down = math.max(0, math.min(at, total - shown))
		ScrollPlace.hold(scroller, function(): number?
			return down * ScrollPlace.scaleOf(scroller)
		end)
	end
end

-- Changes only the words of rows already drawn; false when one is missing and the window must draw again.
local function retext(rows: { BuildViewRules.Row }): boolean
	local steady = LiveFlags.isOn(TICK_FLAG)
	for _, row in rows do
		if gone(row) then
			continue -- (builtGone) not listed, so nothing to change
		end
		local key = `{row.kind}_{row.id}`
		if steady and not shownRows[key] then
			continue -- (buildTick) on a tab that is not up: nothing of it is drawn, so nothing to change
		end
		local say: TextLabel? = drawnSays[key]
		if say == nil and BuildNow.on() then
			-- (buildNow, issue 4023) a row on another tab, or the Spa Level card's "Next:" line: nothing of it is
			-- drawn, so nothing changes. Without this every tick drew the whole window again once it had tabs, and a
			-- bar could never glide.
			continue
		end
		if say == nil or say.Parent == nil then
			return false
		end
		say.Text = sayOf(row)
		local button: GuiButton? = drawnButtons[key]
		local action = row.action
		if button and action then
			button:SetAttribute("Says", `{action} {row.name}, {sayOf(row)}`)
		end
	end
	return true
end

function BuildWindow.set(builds: { BuildViewRules.Row }, upgrades: { BuildViewRules.Row })
	local same = BuildViewRules.sameShape(buildRows, builds)
		and BuildViewRules.sameShape(upgradeRows, upgrades)
	buildRows, upgradeRows = builds, upgrades
	local p = parts
	if p and p.window.layer.Visible then
		if not (same and retext(builds) and retext(upgrades)) then
			redraw()
		end
	end
end

-- (buildPark) The "Old builds: ..." line, nil for none (BuildViewRules.oldBuilds).
function BuildWindow.setOld(text: string?)
	if oldLine == text then
		return
	end
	oldLine = text
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- buildTabs: shows tab `name` (one of BuildTabRules.ORDER) the next time the window draws, as a press on it does.
-- (tubInBuild) The Your tub tab's view, from BuildWindowController through UI.setHelperTub.
function BuildWindow.setTub(view: HelperTabRules.View?)
	local had = tubView ~= nil
	tubView = view
	local p = parts
	-- only while its tab is up (the controller sends it every second, and the other tabs change only their words),
	-- or when the tab comes or goes
	if
		p
		and p.window.layer.Visible
		and HelperTabRules.inBuild(LiveFlags.isOn)
		and (chosenTab == BuildTabRules.TUB or had ~= (view ~= nil))
	then
		redraw()
	end
end

function BuildWindow.onTub(fn: (id: string) -> ())
	table.insert(tubListeners, fn)
end

function BuildWindow.choose(name: string)
	chosenTab = name
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- (buildPin) The strip at the window's top for the running builds, and `fit(width)` giving its height in design px
-- for a strip that wide (0 hides it). HUD/BuildTracker draws into the strip and calls BuildWindow.refresh when its
-- count changes.
function BuildWindow.usePin(fit: (width: number) -> number): Frame?
	pinFit = fit
	local p = parts
	return if p then p.pinned else nil
end

function BuildWindow.refresh()
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- (busyOffer, issue 1741) Shows or hides the "Your builder is busy" line; fn runs on its See button.
function BuildWindow.setOffer(show: boolean)
	if offerShown ~= show then
		offerShown = show
		BuildWindow.refresh()
	end
end

function BuildWindow.onOffer(fn: () -> ())
	table.insert(offerListeners, fn)
end

-- (hotelMenu, issue 1717) Lights one row in gold, on its tab and scrolled into view, until the window closes. It
-- presses nothing: the player still taps Build.
function BuildWindow.light(kind: string, id: string)
	lit = `{kind}_{id}`
	if LiveFlags.isOn(BuildTabRules.FLAG) then
		for _, tab in BuildTabRules.tabs(buildRows, upgradeRows) do
			for _, row in tab.rows do
				if row.kind == kind and row.id == id then
					chosenTab = tab.name
				end
			end
		end
	end
	BuildWindow.refresh()
end

-- (switch showMeArrow, issue 2595) The row's Buy or Build button as last drawn, or nil while the row is not drawn.
function BuildWindow.buttonFor(kind: string, id: string): GuiButton?
	return drawnButtons[`{kind}_{id}`]
end

-- (rowFinish, issue 3355) `fn(id)` when a ready build's own Finish button is pressed; UI passes it on as a pill tap.
function BuildWindow.onFinish(fn: (id: string) -> ())
	table.insert(finishListeners, fn)
end

-- (readyArrow, issue 3356) The first ready build row's id, or nil; and a build row's state as last set ("buy",
-- "running", "ready", "locked", "done"), or nil when no row has that id.
function BuildWindow.readyRow(): string?
	for _, row in buildRows do
		if row.kind == "build" and row.state == "ready" then
			return row.id
		end
	end
	return nil
end

function BuildWindow.rowState(kind: string, id: string): string?
	for _, list in { buildRows, upgradeRows } do
		for _, row in list do
			if row.kind == kind and row.id == id then
				return row.state
			end
		end
	end
	return nil
end

-- (arrowGate, issue 4607) That row as last set, or nil when no row has that id.
function BuildWindow.rowOf(kind: string, id: string): BuildViewRules.Row?
	for _, list in { buildRows, upgradeRows } do
		for _, row in list do
			if row.kind == kind and row.id == id then
				return row
			end
		end
	end
	return nil
end

-- (arrowGate) Whether the window has been given its rows yet.
function BuildWindow.hasRows(): boolean
	return #buildRows > 0
end

-- (goAfford, issue 4295) True while that row is for sale and costs more coins than the player has.
function BuildWindow.rowShort(kind: string, id: string): boolean
	for _, list in { buildRows, upgradeRows } do
		for _, row in list do
			if row.kind == kind and row.id == id then
				return row.short == true
			end
		end
	end
	return false
end

function BuildWindow.onPress(fn: (kind: string, id: string) -> ())
	table.insert(pressListeners, fn)
end

function BuildWindow.build(root: Instance): Frame
	local window = Window.new(BuildViewRules.WINDOW, BuildViewRules.TITLE, "Build", root)
	-- (buildNow, issue 4023) a build that starts or ends changes which row and piece wear the hammer
	BuildNow.onChanged(BuildWindow.refresh)
	MomentOffer.onChanged(BuildWindow.refresh)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		else
			lit = nil
		end
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = "Rows"
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.ScrollBarThickness = 8
	scroller.ScrollBarImageColor3 = Kit.INK_SOFT
	scroller.ScrollingDirection = Enum.ScrollingDirection.Y
	scroller.Size = UDim2.fromScale(1, 0)
	scroller.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 10)
	stack.Parent = scroller
	-- room inside the list's edge for the rows' outlines (the list clips what crosses it)
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft, inset.PaddingRight =
		UDim.new(0, EDGE_ROOM), UDim.new(0, EDGE_ROOM + BAR_ROOM)
	inset.PaddingTop, inset.PaddingBottom = UDim.new(0, EDGE_ROOM), UDim.new(0, EDGE_ROOM)
	inset.Parent = scroller

	-- buildTabs: the tabs above the list (issue 1392)
	local tabsRow = frame("Tabs", window.body)
	tabsRow.Visible = false
	tabsRow.Size = UDim2.fromScale(1, 0)
	local tabsList = Instance.new("UIListLayout")
	tabsList.FillDirection = Enum.FillDirection.Horizontal
	tabsList.SortOrder = Enum.SortOrder.LayoutOrder
	tabsList.VerticalAlignment = Enum.VerticalAlignment.Center
	tabsList.Padding = UDim.new(0, 12)
	tabsList.Parent = tabsRow
	local tabsInset = Instance.new("UIPadding")
	tabsInset.PaddingLeft = UDim.new(0, EDGE_ROOM)
	tabsInset.Parent = tabsRow

	-- buildPin: the running builds' strip at the top (issue 1591); HUD/BuildTracker fills it
	local pinned = frame("Pinned", window.body)
	pinned.Visible = false
	pinned.Size = UDim2.fromScale(1, 0)
	local pinList = Instance.new("UIListLayout")
	pinList.FillDirection = Enum.FillDirection.Horizontal
	pinList.SortOrder = Enum.SortOrder.LayoutOrder
	pinList.VerticalAlignment = Enum.VerticalAlignment.Center
	pinList.Padding = UDim.new(0, 8)
	pinList.Parent = pinned
	local pinInset = Instance.new("UIPadding")
	pinInset.PaddingLeft = UDim.new(0, EDGE_ROOM)
	pinInset.Parent = pinned

	-- tierBar: the next spa tier up's bar under the pinned strip (issue 2601)
	local tierBar = frame("TierBar", window.body)
	tierBar.Visible = false
	-- (spaSide, issue 4205) the level's bar at the side ends where the list does: placement trims or grows the list
	-- after a redraw (windowRoom, windowBig), and the bar follows. Nothing to do while the bar does not show.
	scroller:GetPropertyChangedSignal("Size"):Connect(function()
		local lay = sideLay
		if lay then
			lay(sideTabs + scroller.Size.Y.Offset - EDGE_ROOM * 2)
		end
	end)

	parts = {
		window = window,
		pad = pad,
		scroller = scroller,
		stack = stack,
		tabsRow = tabsRow,
		pinned = pinned,
		tierBar = tierBar,
	}
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BuildViewRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(BuildViewRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	Window.onTextSize(window.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return BuildWindow
