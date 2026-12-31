--!strict
-- CatPassWindow: the CatPass (issue 1883, Design-Agent's spec features/catpass.md). Behind the live switch catPass,
-- off by default, the same switch as CatPassService on the server.
--
--   CatPassWindow.build(root)        makes the window once and returns its layer (UI registers "CatPass")
--   CatPassWindow.set(state, price, chances)   draws it: `state` the server's CatPassRules.State (nil: no season),
--                                    `price` the paid track's Robux price or nil, `chances` true when the crate
--                                    window can show a crate's chance list
--   CatPassWindow.onClaim(fn)        fn(track, level) when a reward's Claim is pressed
--   CatPassWindow.onClaimAll(fn)     fn() when Claim all is pressed
--   CatPassWindow.onBuy(fn)          fn() when the paid track's button is pressed
--   CatPassWindow.onChances(fn)      fn(kind) when a crate's chance badge is pressed
--   CatPassWindow.setWear(wear)      (switch passWear) the outfits and themes owned and on (PassWearRules.State),
--                                    or nil with the switch off: a claimed one's tile becomes a button
--   CatPassWindow.onWear(fn)         fn(kind, item) when such a tile is pressed; item "none" takes the kind off
--   CatPassWindow.showWear(page)     the outfits and themes page (issue 1983) in place of the track, or back
--
-- One track that scrolls sideways: a column for each level with its number, the free reward on top and the paid one
-- under it, each a big picture with a few words. A reward that waits is a green tile that says Claim, a claimed one
-- has a tick, and a paid reward not bought has a small lock. On top: the level, the points in it as a bar with the
-- paw and digits, and the days left as a plain number beside a calendar (no clock). The paid track is shown once,
-- quietly, under the free one; its button shows the real Robux price. Only the X closes the window, and it never
-- opens by itself. UI never fires remotes: CatPassController sends the claims.
--
-- (christmasEvent, issue 2177; Derek's style reference ref-13-pass.png, style only) While the Winter Bells event runs
-- (the switch on and the Workspace's ChristmasOn true) the same window wears a Christmas look: a night blue band
-- titled Christmas Pass, a red panel, and on bigger screens a winter scene on top with the level in a gold badge,
-- the days left and the next big reward. The level numbers run on one line between the free row (green, a gift) and
-- the paid row (gold, a crown), and Claim all carries a red dot with how many rewards wait. Rewards, prices, odds
-- and claims are untouched; the plain look comes back the moment the event ends.
--
-- (catPassInfo, issue 2315; Derek 2026-12-08: the pass needs "the description as to what it actually is") A row of
-- pictures under the head says what the pass is (UI/CatPassInfo), the days left read "Ends in 12 days", and the
-- season pet's tile shows the pet's own face. Off: as before.
--
-- (passPanel, issue 4751) The paid track sells in a tall panel at the window's left (UI/PassPanel) that stays while the
-- levels scroll, in place of the unlock banner; Claim all then sits in the head row on every screen, and no foot shows.
--
-- (passBright, issue 5182) The cards in the Daily rewards colours, an Unlock button with the price in place of the locked
-- Paid row's label, and no "%" on a free crate (UI/CatPassBright). The Christmas look keeps its own colours.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local CatPassInfoViewRules = require(Shared:WaitForChild("CatPassInfoViewRules"))
local CatPassKeepRules = require(Shared:WaitForChild("CatPassKeepRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CatPassViewRules = require(Shared:WaitForChild("CatPassViewRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassPanelRules = require(Shared:WaitForChild("PassPanelRules"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))

local CatPassBright = require(script.Parent:WaitForChild("CatPassBright"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
-- (catPassInfo, issue 2315) the row that says what the pass is
local CatPassInfo = require(script.Parent:WaitForChild("CatPassInfo"))
-- (switch passLayout, issue 1983) Design's layout numbers: the Paid row, its gap, the picture and words split
local CatPassLayout = require(script.Parent:WaitForChild("CatPassLayout"))
-- (christmasEvent, issue 2177) the Christmas look's scene, labels and Claim all's count
local CatPassXmas = require(script.Parent:WaitForChild("CatPassXmas"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MenuFrame = require(script.Parent:WaitForChild("MenuFrame"))
local OddsBadge = require(script.Parent:WaitForChild("OddsBadge"))
local PassBanner = require(script.Parent:WaitForChild("PassBanner"))
local PassPanel = require(script.Parent:WaitForChild("PassPanel"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local ScrollPlace = require(script.Parent:WaitForChild("ScrollPlace"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local Window = require(script.Parent:WaitForChild("Window"))

local CatPassWindow = {}

CatPassWindow.WINDOW = CatPassViewRules.WINDOW

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFC94D")
local GOT_FILL, GOT_EDGE = Color3.fromHex("F1FBF4"), Color3.fromHex("9ED9B2")
local WAIT_FILL, WAIT_EDGE = Color3.fromHex("E9FBE3"), Color3.fromHex("3DBF3F")
local WORN_FILL, WORN_EDGE = Color3.fromHex("FFF6D6"), Color3.fromHex("F2B01E")
local PUT_TOP, PUT_BOTTOM = Color3.fromHex("8FD3FF"), Color3.fromHex("4DA8F0")
local SHUT_FILL = Color3.fromHex("F3ECFB")
local BAR_BACK, BAR_FILL = Color3.fromHex("E6D9F5"), Color3.fromHex("FFC94D")
local NUM_REACHED, NUM_AHEAD = Color3.fromHex("FFE98F"), Color3.fromHex("ECE2FB")
-- (christmasEvent) the Christmas look's track: the line under the level numbers, and a tile not reached yet
local XMAS_RAIL = Color3.fromHex("7A1C24")
local XMAS_AHEAD = Color3.fromHex("EEF4FF")
local SCENE_MIN_H = 700 -- (christmasEvent) real px of screen height the winter scene needs: below it (a Fire 7) the
-- window would shrink until a crate's chance badge is under the 44 px tap size
local SCENE_LEAST = 92 -- (passRoom) design px: the least winter scene that still holds the level's badge
local INFO_PADS, INFO_GAP = 8, 2 -- (passRoom) design px: CatPassInfo's room above and below, and over its sentence
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8 -- design px below the middle on a short screen
-- (smallFit) design px: the text floor (Kit.minText's), and the room two lines of it take under a phone tile's picture
local NAME_SIZE = 19
local NAME_ROOM = 45
local MIN_TAP = 44 -- real px
-- (switch shortMenuFit, issue 2744, QA issue 2714) the X's room at the right of a short screen's head row, so Claim
-- all or the page button never sits under the X tucked in the card's corner
local FIT_BAR_MIN = 90 -- design px: the least the points bar gets (as before the switch)
local FIT_BUY_MIN = 196 -- design px: "Paid 199 Robux" still fits
local FIT_CLAIM_MIN = 140 -- design px: "Claim all" still fits
-- (passAllPic, issue 4263, off by default) Claim all shows the gift picture beside its words
local ALL_PIC_FLAG = "passAllPic"
local ALL_PIC_WIDE = 190 -- design px: the gift, "Claim all" as a phone draws it and the count, side by side
local FIT_CLOSE_ROOM = 70 -- design px: the 64 px X tucked 6 px in from the corner, less the right padding, and a gap
-- (windowBig, issues 2838 and 2861: "on iPad the main CatPass view is half empty"; then the button jumped on the first
-- tap) the two rows of rewards take the screen's spare height, so the card fills the room under the top bar. A card
-- shorter than the room hung from the room's top with an empty band under it (tabRowWide: a group's tab not drawn
-- yet may be taller) and moved to the middle once the Quests tab was known, so the first tap missed the button
-- (iPad 57 px, iPhone 14 20 px). Measured from the drawn card: each tile grows by half the room left, up to
-- FILL_MOST.
local FILL_SPARE = 40 -- design px of the room left free: the X above the card and the tab row's taps
local FILL_EDGE = 8 -- real px kept clear under the card
local FILL_MOST = 90 -- design px a tile grows at most
local FAST_FLAG = "passOpenFast" -- (issue 3376) one draw per frame, pictures fetched before the first open
local BANNER_EXTRA = 16 -- design px the unlock banner is taller than the plain button
local PANEL_CLAIM_W = 236 -- (passPanel) design px: the gift, "Claim all" and a "9+" count side by side in the head row
local PANEL_ENDS_W = 1100 -- (passPanel) design px: under this window width the days read "23 days", so the bar has room
local PANEL_BAR_MIN = 124 -- (passPanel) design px the points bar keeps there; Claim all gives up what is missing
local UNLOCK_WIDE = 116 -- (passBright) design px: "199 Robux" on the Paid row's Unlock button
local LABEL_GAP = 6 -- (passBright) design px between a row's coloured label and its cards
local PANEL_GAP = 14 -- (passPanel) design px between the panel and what stands beside it
local BANNER_MIN_LINE = 380 -- design px of banner width under which its second line is left out
local SMOOTH_FLAG = "passOpenSmooth" -- (issue 3520) the columns in view drawn on open, the rest a few a frame after
local SMOOTH_EDGE = 2 -- columns past each side of the view filled in the open frame
local SMOOTH_BATCH = 6 -- columns filled per frame after it
-- (passSteady) the window's own pictures outside the track, fetched with the track's before the first open
local STEADY_PICTURES = {
	"Paw",
	"PassStar", -- (pawLess) the points and the pass in place of the paw
	"CatPassTicket",
	"Calendar",
	"Bow",
	"Crown",
	"Gift",
	"Pets",
	"Build",
	"Moon",
	"BellsLitTree",
	"BellsSnowyRoof",
	"BellsWreath",
}
local MARK = 24 -- design px of a tile's tick or lock
local FILL_TRIES = 3 -- passes per open, so a card that cannot settle never keeps redrawing

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 1040,
		band = 72,
		title = 38,
		badge = 96,
		pad = 18,
		gap = 10,
		head = 52,
		headText = 26,
		label = 76, -- the row labels' column, left of the track
		tileW = 124,
		tileH = 128,
		num = 30,
		numText = 19,
		pic = 62,
		words = 17,
		foot = 60,
		note = 17,
		buyW = 360,
		claimW = 260,
		buttonText = 24,
		scene = 118, -- (christmasEvent) the winter scene's height; 0 hides it
		badgeWord = 19, -- (issue 4718) at most; CatPassXmas keeps it inside the round badge
		badgeNum = 40,
		bigW = 164,
		dot = 36,
		info = 46, -- (catPassInfo) the picture row's height
		infoText = 22,
		infoLine = 17, -- the sentence under it; 0 hides it
	},
	short = {
		width = 900,
		band = 56,
		title = 32,
		badge = 80,
		pad = 8,
		gap = 6,
		head = 38,
		headText = 22,
		label = 66,
		tileW = 112,
		tileH = 86, -- two lines of words under the picture: "Flower crown"
		num = 22,
		numText = 19,
		pic = 40,
		words = 17,
		foot = 60,
		note = 17,
		buyW = 236, -- on a short screen the two buttons sit in the head row, so the window needs no foot
		claimW = 176,
		buttonText = 20,
		scene = 0, -- (christmasEvent) no scene on a short screen: the window must stay on a small phone
		badgeWord = 14,
		badgeNum = 30,
		bigW = 120,
		dot = 34,
		info = 34,
		infoText = 18,
		infoLine = 0, -- a short screen has the pictures only
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: UIListLayout,
	head: Frame,
	headList: UIListLayout,
	trackList: UIListLayout,
	paw: Frame,
	level: TextLabel,
	bar: Frame,
	fill: Frame,
	points: TextLabel,
	pointsBright: TextLabel, -- (passBright) the same digits, white on the dark bar
	calendar: Frame,
	days: TextLabel,
	middle: Frame,
	labels: Frame,
	freeLabel: TextLabel,
	paidLabel: TextLabel,
	unlock: TextButton, -- (passBright)
	track: ScrollingFrame,
	foot: Frame,
	buy: TextButton,
	buyText: TextLabel,
	claimAll: TextButton,
	none: TextLabel,
	nonePic: Frame,
	wearTab: TextButton,
	wearPic: Frame,
	pageRoom: Frame,
	xmas: CatPassXmas.Parts,
	info: CatPassInfo.Parts,
	banner: PassBanner.Parts,
	panel: PassPanel.Parts?, -- (passPanel) built on the first draw that shows it
}

local parts: Parts? = nil
local festive = false -- (christmasEvent) the Christmas look is showing
local state: CatPassRules.State? = nil
local paidPrice: number? = nil
local canSeeChances = false
local wearState: PassWearRules.State? = nil -- (passWear) nil with the switch off
local wardrobe = false -- (passWear) the outfits and themes page is showing in place of the track
local EDGE_ROOM = 5 -- design px left of the first column
local focused = false -- the track already scrolled to its level since the window opened
local fillGrow = 0 -- (windowBig, issue 2861) design px each tile grows to fill the room, measured after a draw
local drawnGrow = 0 -- the grow the window was last drawn with
local tabDrawn = 0 -- (shortMenuFit) design px the page button was last drawn at, before growTaps
local fillTries = 0 -- fill passes since the window opened
local fillQueued = false
local ticketDrawn = "" -- (passBanner) the ticket is drawn in the badge and head in place of the paw
local warmed = false -- (passOpenFast) the reward pictures were asked for
local fillCheck: (() -> ())? = nil -- set once redraw exists: measures the drawn card and draws again to fill
local drawRound = 0 -- (passOpenSmooth) track draws so far: a later draw stops an earlier one's batches
-- (passKeep, issue 3601) the reward columns built, kept between draws and opens: their look's key, each column's key,
-- its holder, and whether its tiles are in it yet
type Kept = {
	layout: string,
	keys: { string },
	columns: { CatPassViewRules.Column },
	holders: { Frame },
	filled: { boolean },
	sizes: Sizes?,
}
-- (passKeep) the screen size the tiles' grow was measured for: an open on the same screen keeps it. Measured again on
-- every open, the grow wandered (52, 44, 36, then 52 again on iPad mini) and each step built the whole track again.
local grownFor: Vector2? = nil
local kept: Kept = { layout = "", keys = {}, columns = {}, holders = {}, filled = {}, sizes = nil }
local claimListeners: { (track: string, level: number) -> () } = {}
local claimAllListeners: { () -> () } = {}
local buyListeners: { () -> () } = {}
local chanceListeners: { (kind: string) -> () } = {}
local wearListeners: { (kind: string, item: string) -> () } = {}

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

-- (passNoWear) the wear state this window draws: none once Looks is the one place to put things on
local function wearNow(): PassWearRules.State?
	return if CatPassViewRules.wearsHere(LiveFlags.isOn) then wearState else nil
end

local function laidOut(): boolean
	return LiveFlags.isOn(CatPassLayout.FLAG)
end

local function fits(): boolean
	return LiveFlags.isOn(CatPassLayout.FIT_FLAG)
end

local function described(): boolean
	return LiveFlags.isOn(CatPassInfoViewRules.FLAG)
end

-- (passSteady, issue 3762) one draw per open, pieces drawn again only when they change, every picture warmed
local function steady(): boolean
	return LiveFlags.isOn(CatPassKeepRules.STEADY_FLAG)
end

-- (passSteady) How far the open's pop (Motion.popIn's MotionScale on the layer) draws the window below its settled
-- size now; 1 once settled
local function popNow(layer: Instance): number
	local found = layer:FindFirstChild("MotionScale")
	if found and found:IsA("UIScale") and (found :: UIScale).Scale > 0 then
		return (found :: UIScale).Scale
	end
	return 1
end

-- (passBright, issue 5182) the strong colours; the Christmas look keeps its own
local function bright(): boolean
	return CatPassBright.on() and not festive
end

local function hasPicture(name: string): boolean
	local image = Icons.IMAGES[name]
	return image ~= nil and image ~= "" and not Icons.hasFailed(image)
end

-- One reward's tile. A reward that waits is a button; any other is a plain card.
local function drawCell(
	cell: CatPassViewRules.Cell,
	track: string,
	level: number,
	parent: Instance,
	order: number,
	s: Sizes
)
	local waits = cell.state == CatPassViewRules.WAITS
	local got = cell.state == CatPassViewRules.GOT
	local shut = cell.state == CatPassViewRules.SHUT
	-- (passWear) a claimed outfit or theme is a button: the one that is on has a gold edge and says "On", any other
	-- the player owns says "Wear" or "Use"
	local how = CatPassViewRules.wearOf(cell, wearNow())
	local wearKind = cell.wearKind
	local worn = how == CatPassViewRules.WORN
	local card: GuiObject
	if how and wearKind then
		local button = Instance.new("TextButton")
		button.Text = ""
		button.AutoButtonColor = true
		button:SetAttribute("Says", CatPassViewRules.wearSays(cell, how))
		local ask = CatPassViewRules.wearAsk(cell, how)
		button.Activated:Connect(function()
			for _, listener in wearListeners do
				task.spawn(listener, wearKind, ask)
			end
		end)
		card = button
	elseif waits then
		local button = Instance.new("TextButton")
		button.Text = ""
		button.AutoButtonColor = true
		button:SetAttribute("Says", `Claim {cell.says}`)
		button.Activated:Connect(function()
			for _, listener in claimListeners do
				task.spawn(listener, track, level)
			end
		end)
		card = button
	else
		card = Instance.new("Frame")
		card:SetAttribute("Hint", cell.says)
	end
	card.Name = if track == CatPassRules.PAID then "Paid" else "Free"
	card.LayoutOrder = order
	card.BorderSizePixel = 0
	card.Size = UDim2.new(1, 0, 0, s.tileH)
	card.BackgroundColor3 = if waits
		then WAIT_FILL
		elseif worn then WORN_FILL
		elseif got then GOT_FILL
		elseif shut then SHUT_FILL
		elseif festive then XMAS_AHEAD
		else Kit.WHITE
	Kit.corner(card, UDim.new(0, 14))
	local edge = Kit.stroke(card, if waits or worn then 4 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if waits
		then WAIT_EDGE
		elseif worn then WORN_EDGE
		elseif got then GOT_EDGE
		else Kit.line()
	local vivid = bright()
	if vivid then
		local own = if waits or worn then nil else edge
		CatPassBright.face(card, own, track == CatPassRules.PAID, level, got and how == nil)
	end
	card.Parent = parent

	local pic = frame("Pic", card)
	local picSize = s.pic
	local room = s.tileH - s.pic - 9
	local wordSize = s.words
	if laidOut() then
		-- (passLayout) the picture centred in the card's top 60%, the words or the pill in the bottom 40%
		local _, short = Kit.screenScale()
		local fit = CatPassLayout.card(
			s.tileH,
			s.pic,
			s.words,
			if short and fits() then CatPassLayout.SHORT_PIC_SHARE else nil
		)
		if vivid then
			fit.picSize = math.min(fit.picSize, s.tileW - 2 * (MARK + 4)) -- clear of the tick or the lock
		end
		picSize, room, wordSize = fit.picSize, fit.wordsRoom - 3, fit.wordsSize
		pic.AnchorPoint = Vector2.new(0.5, 0.5)
		pic.Position = UDim2.new(0.5, 0, 0, fit.picMiddle)
		pic.Size = UDim2.fromOffset(picSize, picSize)
		Icons.draw(CatPassLayout.picture(cell.icon, cell.wearKind, cell.crate, hasPicture), pic)
	else
		pic.AnchorPoint = Vector2.new(0.5, 0)
		pic.Position = UDim2.new(0.5, 0, 0, 5)
		pic.Size = UDim2.fromOffset(s.pic, s.pic)
		Icons.draw(cell.icon, pic)
	end
	-- (smallFit, issue 3888) a name too long for one line on a phone ("Reindeer antlers" read Reindeer) gets a box for
	-- two lines, its picture a few px smaller
	local small = laidOut()
		and SmallFit.short()
		and not (waits or how)
		and SmallFit.measure(cell.words, NAME_SIZE / Kit.screenScale()) > s.tileW - 6
	if small then
		room = math.max(room, NAME_ROOM)
		local zone = s.tileH - room - 3
		picSize = math.min(picSize, zone - 4)
		pic.Position = UDim2.new(0.5, 0, 0, zone / 2 + 1)
		pic.Size = UDim2.fromOffset(picSize, picSize)
	end
	local pet = cell.pet
	if pet and described() and Portraits.imageFor(pet) ~= "" then
		-- (catPassInfo) the season pet's own face, not the plain pets picture
		for _, child in pic:GetChildren() do
			child:Destroy()
		end
		Portraits.draw(pet, CrateRules.rarityOf(pet) or "Epic", pic, true)
	elseif vivid then
		CatPassBright.glow(card, pic)
	end
	if waits or how then
		-- the green Claim in place of the words: the picture says what it is, the hint says it in words
		-- (passWear) the same pill, gold "On" or blue "Wear", on an outfit or theme the player owns
		local claim = frame(if how then "Wear" else "Claim", card)
		claim.AnchorPoint = Vector2.new(0.5, 1)
		claim.Position = UDim2.new(0.5, 0, 1, -5)
		claim.Size = UDim2.new(1, -10, 0, math.min(room - 2, wordSize + 16))
		claim.BackgroundTransparency = 0
		claim.BackgroundColor3 = Kit.WHITE
		Kit.corner(claim, UDim.new(0, 10))
		local tint = Instance.new("UIGradient")
		tint.Rotation = 90
		tint.Color = if worn
			then ColorSequence.new(GOLD_TOP, GOLD_BOTTOM)
			elseif how then ColorSequence.new(PUT_TOP, PUT_BOTTOM)
			else ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
		tint.Parent = claim
		local label = Kit.outlined("Words", claim)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.TextSize = wordSize + 2
		label.Text = if how then CatPassViewRules.wearWords(cell, how) else CatPassViewRules.CLAIM
	else
		-- (textSizeFit, issue 3075) a name that is one line today stays one line at the player's larger text size
		-- ("Flower crown" wrapped taller than the 30 px box at Largest); a long one keeps its size and its two lines
		local what = words("What", card, Kit.fitWide(cell.words, wordSize, s.tileW - 12))
		what.AnchorPoint = Vector2.new(0.5, 1)
		what.Position = UDim2.new(0.5, 0, 1, -3)
		what.Size = UDim2.new(1, -6, 0, room)
		what.TextWrapped = true
		what.TextYAlignment = Enum.TextYAlignment.Center
		what.TextColor3 = if vivid then Kit.WHITE elseif got then Kit.INK_SOFT else Kit.INK
		if vivid then
			Kit.stroke(what, 3)
		end
		what.Text = cell.words
		if small then
			SmallFit.name(what, cell.words, NAME_SIZE, s.tileW - 6, room)
		end
	end

	local kind = cell.crate
	-- (passBright) not on a free crate: nobody pays for it, and its odds are in the crate window. Nothing random stands on
	-- the paid track (CatPassRules); a crate put there would keep its badge, as Roblox asks for a paid random item
	if kind and canSeeChances and (track == CatPassRules.PAID or not CatPassBright.on()) then
		-- a crate shows its chance list, as every crate does
		local chances = OddsBadge.attach(pic, picSize, "See the chances in the crate")
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, kind)
			end
		end)
	end

	if got or shut then
		local mark = frame(if got then "Tick" else "Lock", card)
		mark.Position = UDim2.fromOffset(4, 4)
		mark.Size = UDim2.fromOffset(MARK, MARK)
		mark.ZIndex = 3
		Icons.draw(if got then "Check" else "Lock", mark)
		if vivid then
			CatPassBright.badge(mark)
		end
	end
end

-- A level's empty column: its place on the track, filled by fillColumn.
local function columnHolder(column: CatPassViewRules.Column, parent: Instance, s: Sizes): Frame
	local holder = frame(`Level{column.level}`, parent)
	holder.LayoutOrder = column.level
	holder.Size = UDim2.new(0, s.tileW, 1, 0)
	local layout = list(holder, false, s.gap - 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	return holder
end

-- A level's number and its two reward tiles, in the column columnHolder made.
local function fillColumn(column: CatPassViewRules.Column, holder: Frame, s: Sizes)
	local chip = frame("Number", holder)
	chip.LayoutOrder = 1
	chip.Size = UDim2.fromOffset(s.num * 2, s.num)
	chip.BackgroundTransparency = 0
	chip.BackgroundColor3 = if column.reached then NUM_REACHED else NUM_AHEAD
	Kit.corner(chip, UDim.new(0.5, 0))
	-- (textSizeFit, issue 2982) no bigger than the chip's round ends hold
	local n = words("N", chip, Kit.pillText(s.numText, s.num, 0))
	n.Size = UDim2.fromScale(1, 1)
	n.Text = tostring(column.level)
	if bright() and not column.reached then
		chip.BackgroundColor3 = CatPassBright.TRACK
		n.TextColor3 = Kit.WHITE
	end

	if festive then
		-- (christmasEvent) the numbers on one line between the rows: free on top, the line, paid under it
		local row = frame("NumberRow", holder)
		row.LayoutOrder = 3
		row.Size = UDim2.fromOffset(s.tileW, s.num)
		local rail = frame("Rail", row) -- reaches the next column across the track's 10 px gap
		rail.AnchorPoint = Vector2.new(0, 0.5)
		rail.Position = UDim2.fromScale(0, 0.5)
		rail.Size = UDim2.new(1, 12, 0, 6)
		rail.BackgroundTransparency = 0
		rail.BackgroundColor3 = if column.reached then Kit.GOLD else XMAS_RAIL
		chip.Parent = row
		chip.AnchorPoint = Vector2.new(0.5, 0.5)
		chip.Position = UDim2.fromScale(0.5, 0.5)
		chip.ZIndex = 2
		n.ZIndex = 2
		local edge = Kit.stroke(chip, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = if column.reached then Kit.GOLD_INK else Kit.LINE_STRONG
		local room = frame("Top", holder) -- the free row's outline clear of the track's top edge
		room.LayoutOrder = 1
		room.Size = UDim2.fromOffset(1, 2)
		drawCell(column.free, CatPassRules.FREE, column.level, holder, 2, s)
		drawCell(column.paid, CatPassRules.PAID, column.level, holder, 4, s)
		return
	end

	drawCell(column.free, CatPassRules.FREE, column.level, holder, 2, s)
	local spacer = if laidOut() then CatPassLayout.rowSpacer(s.gap - 4) else 0
	if laidOut() then
		-- (passLayout) ROW_GAP clear between the two rows: the list's padding either side plus this
		local gap = frame("RowGap", holder)
		gap.LayoutOrder = 3
		gap.Size = UDim2.fromOffset(1, spacer)
	end
	drawCell(column.paid, CatPassRules.PAID, column.level, holder, 4, s)
end

local function drawColumn(column: CatPassViewRules.Column, parent: Instance, s: Sizes)
	fillColumn(column, columnHolder(column, parent, s), s)
end

-- (passWear) One column of the outfits and themes page: an outfit on top, a theme under it where there is one.
local function drawWearColumn(
	column: CatPassViewRules.WearColumn,
	index: number,
	parent: Instance,
	s: Sizes,
	lift: number,
	between: number
)
	local holder = frame(`Wear{index}`, parent)
	holder.LayoutOrder = index
	holder.Size = UDim2.new(0, s.tileW, 1, 0)
	local layout = list(holder, false, s.gap - 4 + between)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local spacer = frame("Number", holder) -- the level chip's room, so the rows sit beside their labels
	spacer.LayoutOrder = 1
	-- (passRoom, issue 4476) the list puts `between` under the spacer too, which stood the tiles below their labels
	local above = if LiveFlags.isOn("passRoom") then lift - between else lift
	spacer.Size = UDim2.fromOffset(s.num * 2, s.num + above)
	if column.top then
		drawCell(column.top, CatPassRules.FREE, index, holder, 2, s)
	end
	if column.bottom then
		drawCell(column.bottom, CatPassRules.PAID, index, holder, 3, s)
	end
end

local function clear(holder: Instance)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- (shortMenuFit) a crate's "%" tap area and the page button keep 44 real px at the window's own scale, which can be
-- under the screen's scale when a tall window had to shrink (iPad mini: 41.7 px)
local function growTaps()
	local p = parts
	if p == nil or not fits() then
		return
	end
	local scale = p.window.scale.Scale
	if scale <= 0 then
		return
	end
	local need = math.ceil(MIN_TAP / scale) + 1
	-- the page button from its drawn size each time, not only up: grown for a tall window's small scale (the Christmas
	-- look), it kept that size in the next, bigger one and jumped 1.3 px at the first tap (iPad mini, issue 4263)
	local tab = math.max(tabDrawn, need)
	p.wearTab.Size = UDim2.fromOffset(tab, tab)
	local taps: { GuiObject } = {}
	for _, item in p.track:GetDescendants() do
		if item.Name == "Chances" and item:IsA("GuiObject") then
			table.insert(taps, item :: GuiObject)
		end
	end
	for _, tap in taps do
		if tap.Size.X.Offset < need or tap.Size.Y.Offset < need then
			tap.Size = UDim2.fromOffset(
				math.max(tap.Size.X.Offset, need),
				math.max(tap.Size.Y.Offset, need)
			)
		end
	end
end

-- Scrolls the track so column `index` is at its left. `step` is a column's design px, for before the columns are laid
-- out; after that it goes by where the column is drawn, since a draw as the window opens can change their size.
local function focusOn(track: ScrollingFrame, index: number, step: number)
	local first = math.max(1, index)
	ScrollPlace.hold(track, function(): number?
		local scale = ScrollPlace.scaleOf(track)
		local column = track:FindFirstChild(`Level{first}`)
		if column and column:IsA("GuiObject") and column.AbsoluteSize.X > 0 then
			local left = column.AbsolutePosition.X - track.AbsolutePosition.X
			return left + track.CanvasPosition.X - EDGE_ROOM * scale
		end
		return (first - 1) * step * scale
	end, true)
end

local function queueFill()
	if fillQueued then
		return
	end
	fillQueued = true
	task.defer(function()
		fillQueued = false
		local check = fillCheck
		if check then
			check()
		end
	end)
end

-- (passOpenSmooth, issue 3520) Fills the columns in view (and SMOOTH_EDGE either side) now and the rest SMOOTH_BATCH a
-- frame after, nearest the view first. A newer draw stops an older draw's batches: its holders are gone.
local function fillInView(
	columns: { CatPassViewRules.Column },
	holders: { Frame },
	s: Sizes,
	step: number,
	view: number
)
	local p = parts
	if p == nil or #holders == 0 then
		return
	end
	local round = drawRound
	local x = p.track.CanvasPosition.X / ScrollPlace.scaleOf(p.track) -- design px
	local first = math.clamp(math.floor(x / step) + 1 - SMOOTH_EDGE, 1, #holders)
	local last = math.clamp(math.ceil((x + view) / step) + SMOOTH_EDGE, 1, #holders)
	local later: { number } = {}
	for index = 1, #holders do
		if index >= first and index <= last then
			fillColumn(columns[index], holders[index], s)
		else
			table.insert(later, index)
		end
	end
	if #later == 0 then
		return
	end
	table.sort(later, function(a: number, b: number): boolean
		local da = if a < first then first - a else a - last
		local db = if b < first then first - b else b - last
		if da ~= db then
			return da < db
		end
		return a < b
	end)
	task.spawn(function()
		local at = 1
		while at <= #later do
			task.wait()
			if drawRound ~= round or parts == nil then
				return
			end
			for _ = 1, SMOOTH_BATCH do
				local index = later[at]
				if index == nil then
					break
				end
				at += 1
				local holder = holders[index]
				if holder.Parent ~= nil then
					fillColumn(columns[index], holder, s)
				end
			end
			growTaps()
		end
	end)
end

-- (passKeep, issue 3601) The picture a tile draws, as drawCell picks it.
local function pictureOf(cell: CatPassViewRules.Cell): string
	if laidOut() then
		return CatPassLayout.picture(cell.icon, cell.wearKind, cell.crate, hasPicture)
	end
	return cell.icon
end

-- (passKeep) Everything every column's look shares: the sizes, the screen's kind, the player's text size and the
-- switches drawCell and fillColumn read. Two draws with one key and one column key draw that column the same.
local function layoutKey(s: Sizes, short: boolean): string
	local sizes = `{s.tileW},{s.tileH},{s.pic},{s.words},{s.gap},{s.num},{s.numText}`
	return table.concat({
		sizes,
		if short then "short" else "full",
		tostring(Comfort.textScale()),
		if festive then "festive" else "plain",
		if laidOut() then "laid" else "-",
		if fits() then "fits" else "-",
		if described() then "described" else "-",
		if canSeeChances then "chances" else "-",
		if CatPassBright.on() then "bright" else "-",
	}, "|")
end

-- (passKeep) Fills the kept columns not filled yet: the ones in `view` (design px wide from the track's scroll; nil
-- while the window is shut) and SMOOTH_EDGE either side now, the rest SMOOTH_BATCH a frame after, nearest first.
local function keepFill(view: number?)
	local p = parts
	local holders, filled = kept.holders, kept.filled
	local s = kept.sizes
	if p == nil or s == nil or #holders == 0 then
		return
	end
	local round = drawRound
	local step = s.tileW + s.gap
	local x = p.track.CanvasPosition.X / ScrollPlace.scaleOf(p.track) -- design px
	local first = math.clamp(math.floor(x / step) + 1 - SMOOTH_EDGE, 1, #holders)
	local last = if view
		then math.clamp(math.ceil((x + view) / step) + SMOOTH_EDGE, 1, #holders)
		else first - 1
	local function fill(index: number)
		if not filled[index] and holders[index].Parent ~= nil then
			filled[index] = true
			fillColumn(kept.columns[index], holders[index], s)
		end
	end
	local later: { number } = {}
	for index = 1, #holders do
		if index >= first and index <= last then
			fill(index)
		elseif not filled[index] then
			table.insert(later, index)
		end
	end
	if #later == 0 then
		return
	end
	local from = if view then first else math.clamp(math.floor(x / step) + 1, 1, #holders)
	local to = if view then last else from
	table.sort(later, function(a: number, b: number): boolean
		local da = if a < from then from - a else a - to
		local db = if b < from then from - b else b - to
		if da ~= db then
			return da < db
		end
		return a < b
	end)
	task.spawn(function()
		local at = 1
		while at <= #later do
			task.wait()
			if drawRound ~= round or parts == nil then
				return
			end
			for _ = 1, SMOOTH_BATCH do
				local index = later[at]
				if index == nil then
					break
				end
				at += 1
				fill(index)
			end
			growTaps()
		end
	end)
end

-- (passKeep) Builds the track's columns, keeping the ones built before: a column is built again only when its key
-- changed, and the whole track only when the look's key or the number of levels changed.
local function keepTrack(
	columns: { CatPassViewRules.Column },
	s: Sizes,
	short: boolean,
	view: number?
)
	local p = parts
	if p == nil then
		return
	end
	local keys: { string } = {}
	for index, column in columns do
		keys[index] = CatPassKeepRules.columnKey(column, wearNow(), pictureOf)
	end
	local layout = layoutKey(s, short)
	local first: Frame? = kept.holders[1]
	local redo = if layout == kept.layout
			and first ~= nil
			and first.Parent == p.track
		then CatPassKeepRules.changed(kept.keys, keys)
		else nil
	drawRound += 1
	if redo == nil then
		clear(p.track)
		local holders: { Frame } = {}
		local filled: { boolean } = {}
		for index, column in columns do
			holders[index] = columnHolder(column, p.track, s)
			filled[index] = false
		end
		kept = {
			layout = layout,
			keys = keys,
			columns = columns,
			holders = holders,
			filled = filled,
			sizes = s,
		}
	else
		for _, index in redo do
			clear(kept.holders[index])
			kept.filled[index] = false
		end
		kept.keys, kept.columns, kept.sizes = keys, columns, s
	end
	keepFill(view)
end

local function forgetKept()
	kept = { layout = "", keys = {}, columns = {}, holders = {}, filled = {}, sizes = nil }
end

-- The sizes a draw uses: the screen's set, with (windowBig) the tiles grown by the room measured last.
local function sizesNow(): (Sizes, number, boolean, boolean, number)
	local scale, short, tiny = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	local grow = if LiveFlags.isOn(Window.BIG_FLAG) and not tiny then fillGrow else 0
	if grow > 0 then
		-- (windowBig, issues 2838 and 2861) the rows take the room's spare height: bigger tiles, pictures and room
		s.tileH += grow
		s.tileW += math.floor(grow / 2)
		s.pic += math.floor(grow * (if short then 0.4 else 0.6))
	end
	return s, scale, short, tiny, grow
end

local function drawNow()
	local p = parts
	if p == nil then
		return
	end
	local s: Sizes, scale: number, short: boolean, tiny: boolean, grow: number = sizesNow()
	local width = math.min(Window.wide(s.width, p.window), Kit.screenWidth(scale) - SCREEN_MARGIN)
	Window.fillPause(p.window)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	-- (roomFill, issue 3646) what the tab group's frame leaves under the outfits page goes to its rows
	local fill = 0

	if wearNow() == nil then
		wardrobe = false -- (passWear) the switch went off: back to the track
	end
	local now = state
	local columns: { CatPassViewRules.Column } = {}
	if now then
		columns = CatPassViewRules.columns(now, LiveFlags.isOn)
	end
	local shown = now ~= nil and #columns > 0
	-- (passPanel, issue 4751) the panel at the left takes `side` design px; everything else keeps to its right
	local sell = if now
			and shown
			and PassPanel.on()
		then PassPanelRules.look(now, CatPassViewRules.canBuy(now) and paidPrice ~= nil)
		else nil
	local panelW = if sell then PassPanelRules.width(width) else 0
	local side = if sell then panelW + PANEL_GAP else 0
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		UDim.new(0, s.pad + side), pad, UDim.new(0, s.pad - 2), pad
	p.stack.Padding = UDim.new(0, s.gap)
	if sell == nil and p.panel then
		p.panel.panel.Visible = false
	end
	-- (christmasEvent) the Christmas look while the event runs; the plain look otherwise
	festive = shown
		and CatPassViewRules.festive(
			LiveFlags.isOn(CatPassViewRules.EVENT_FLAG),
			Workspace:GetAttribute(CatPassViewRules.EVENT_ATTRIBUTE)
		)
	p.head.Visible = shown
	p.middle.Visible = shown
	p.none.Visible = not shown
	p.none.TextSize = s.note + 2
	p.none.Size = UDim2.new(1, 0, 0, s.head * 2)
	-- (roomFill, issue 3646) the pass's picture over "A new CatPass starts soon.", not a lone line in a blank card
	p.nonePic.Visible = not shown and RoomFill.on()
	-- offsets only: a scale-sized piece here let the card grow to the whole room
	p.nonePic.Size = UDim2.fromOffset(width - 2 * s.pad, s.head * 2)
	local noneArt = p.nonePic:FindFirstChild("Pic") :: GuiObject?
	if noneArt then
		noneArt.Size = UDim2.fromOffset(s.head * 2, s.head * 2)
	end
	if now == nil or not shown then
		Window.filled(p.window, 0)
		p.foot.Visible = false
		p.info.frame.Visible = false
		CatPassXmas.apply(p.xmas, false, {
			scene = 0,
			badgeWord = s.badgeWord,
			badgeNum = s.badgeNum,
			bigW = s.bigW,
			dot = s.dot,
			tileH = s.tileH,
			labelText = s.numText,
			level = 0,
			days = "",
			big = nil,
			bigPicture = "",
			wardrobe = false,
			waiting = 0,
		})
		return
	end

	local camera = Workspace.CurrentCamera
	drawnGrow = grow

	-- the foot's two buttons: the paid track's, and Claim all. On a short screen they sit in the head row instead,
	-- so the window is one row shorter and stays on a small phone's screen.
	local banner = PassBanner.on() and sell == nil
	local footH = Kit.tapSize(s.foot + (if banner then BANNER_EXTRA else 0))
	-- (passAllPic) a short screen's Claim all is a little wider, so the gift, the words and the red count all fit
	local claimW = if LiveFlags.isOn(ALL_PIC_FLAG)
		then math.max(s.claimW, ALL_PIC_WIDE)
		else s.claimW
	if sell and not short then
		claimW = PANEL_CLAIM_W -- (passPanel) Claim all in the head row, not a foot
		footH = Kit.tapSize(s.foot)
	end
	-- (passWear) the outfits and themes page has neither: it is only for putting things on
	local page = wardrobe and wearNow() ~= nil
	-- (issue 2838) the rewards page's buttons: the outfits page keeps their room, so the window keeps one size and its
	-- page button stays under the finger (on an iPad the window shrank 148 px and a second tap missed the button)
	local trackBuy = sell == nil and CatPassViewRules.canBuy(now) and paidPrice ~= nil
	local trackAll = CatPassViewRules.claimAll(columns, LiveFlags.isOn)
	local buy = trackBuy and not page
	local all = trackAll and not page
	-- (passBright) the Paid row's label is the buy button, the price on it, beside the locked rewards
	local vivid = bright()
	local sells = vivid and CatPassViewRules.canBuy(now) and paidPrice ~= nil
	if sells then
		s.label = UNLOCK_WIDE
	end
	local oneRow = short or sell ~= nil
	local inHead = oneRow and (trackBuy or trackAll)
	local home: Instance = if oneRow then p.head else p.foot
	p.buy.Parent, p.claimAll.Parent = home, home
	p.buy.LayoutOrder, p.claimAll.LayoutOrder = 6, 7
	p.foot.Visible = (trackBuy or trackAll) and not oneRow
	p.foot.Size = UDim2.new(1, 0, 0, footH)
	p.buy.Visible = buy and not banner
	p.banner.button.Parent, p.banner.button.LayoutOrder = home, 6
	p.buy.Size = UDim2.fromOffset(s.buyW, footH)
	p.buyText.TextSize = s.buttonText
	-- (passLayout, issue 1983; Derek 2026-12-07: "change it to paid from plus") the Buy button names the track as
	-- its row does
	local paidWord = if laidOut() then CatPassLayout.PAID_WORD else CatPassViewRules.PAID_LABEL
	p.buyText.Text = `{paidWord}  {ShopViewRules.priceText(paidPrice or 0)}`
	p.buy:SetAttribute("Says", `Buy the {paidWord} track for {paidPrice or 0} Robux`)
	-- (passBanner, issue 3376) the unlock as a banner across the foot, beside Claim all when it shows
	p.banner.button.Visible = buy and banner
	local function showBanner(w: number)
		PassBanner.apply(p.banner, {
			width = w,
			height = footH,
			title = `Unlock the {paidWord} track`,
			line = if w >= BANNER_MIN_LINE then "A bonus reward on every level" else "",
			price = ShopViewRules.priceText(paidPrice or 0),
			titleSize = s.buttonText,
			lineSize = s.note,
			priceSize = s.buttonText,
			says = `Buy the {paidWord} track for {paidPrice or 0} Robux`,
		})
	end
	if banner then
		-- on a short screen it sits in the head row at the plain button's width (cut below with it)
		showBanner(
			if short then s.buyW else (width - 2 * s.pad) - (if all then claimW + s.gap else 0)
		)
	end
	if sell then
		local shownIn = p.panel or PassPanel.build(p.window.card, CatPassWindow.buy)
		p.panel = shownIn
		PassPanel.apply(shownIn, {
			show = sell,
			x = s.pad,
			y = p.window.band.Size.Y.Offset + s.pad - 2,
			width = panelW,
			below = s.pad,
			short = short,
			price = ShopViewRules.priceText(paidPrice or 0),
			buyWord = if bright() then `Buy {paidWord} Pass` else `Unlock {paidWord}`,
			bright = bright(),
			ownWord = `{paidWord} unlocked`,
			says = `Buy the {paidWord} track for {paidPrice or 0} Robux`,
		})
	end
	-- (passBanner) the CatPass ticket in the badge and the head in place of the old paw
	-- (pawLess) the head beside "40 / 100" is a pass star, a point; the badge and band stay the pass itself
	local ticket = PassBanner.on()
	local pawLess = LiveFlags.isOn(PawLess.FLAG)
	local drawnKey = `{ticket}{pawLess}`
	if drawnKey ~= ticketDrawn then
		ticketDrawn = drawnKey
		local name = if ticket then PassBanner.TICKET else PawLess.icon("pass")
		Icons.draw(if pawLess then PawLess.icon("passPoint") else name, p.paw)
		local box = p.window.badge:FindFirstChild("IconBox")
		if box and box:IsA("GuiObject") then
			Icons.draw(name, box :: GuiObject)
		end
		MenuFrame.art(p.window, name) -- (menuFrame) the band's side pictures too
	end
	p.claimAll.Visible = all
	p.claimAll.TextSize = s.buttonText
	p.claimAll.Size = UDim2.fromOffset(claimW, footH)

	-- the head: the level, the points in it and the days left
	local inner = width - 2 * s.pad - side
	-- (issue 4952) the page button at the row's end is a full tap on a phone, taller than the row's words: with no
	-- other button in the row (nothing on sale, nothing to claim) the row under it cut its foot off
	local headH = if inHead then footH elseif wearNow() ~= nil then Kit.tapSize(s.head) else s.head
	p.head.Size = UDim2.new(1, 0, 0, headH)
	p.headList.Padding = UDim.new(0, s.gap)
	p.paw.Visible = not short
	p.paw.Size = UDim2.fromOffset(s.head, s.head)
	p.level.TextSize = s.headText
	p.level.Text = CatPassViewRules.levelText(now)
	-- (christmasEvent) with the winter scene showing, the level is in its badge and the days in its pill
	local sceneFits = camera == nil or camera.ViewportSize.Y >= SCENE_MIN_H
	local inScene = festive and s.scene > 0 and sceneFits
	p.level.Visible = not inScene
	p.calendar.Visible = not inScene
	p.days.Visible = not inScene
	p.level.TextColor3 = if festive then Kit.WHITE else Kit.INK
	p.days.TextColor3 = if festive then Kit.WHITE else Kit.INK
	p.calendar.Size = UDim2.fromOffset(s.head - 8, s.head - 8)
	p.days.TextSize = s.headText - 2
	-- (catPassInfo) "Ends in 23 days" where the head has room; a short screen's head holds the two buttons too
	local ends = described() and not short and not (sell ~= nil and width < PANEL_ENDS_W)
	p.days.Text = if ends
		then CatPassInfoViewRules.endsText(now.daysLeft)
		else CatPassViewRules.daysText(now)
	-- (passWear) the page button: a bow for the outfits and themes, the paw to come back to the rewards
	local wear = wearNow()
	local paging = wear ~= nil
	local tab = Kit.tapSize(s.head)
	p.wearTab.Visible = paging
	tabDrawn = tab
	p.wearTab.Size = UDim2.fromOffset(tab, tab)
	p.wearTab:SetAttribute(
		"Says",
		if wardrobe then CatPassViewRules.WEAR_BACK else CatPassViewRules.WEAR_OPEN
	)
	local pageIcon = if wardrobe then PawLess.icon("pass") else "Bow" -- (pawLess)
	-- (passSteady, issue 3762) drawn again only when it changes: a new image on every draw stood empty on open
	if
		not (
			steady()
			and p.wearPic:GetAttribute("PassIcon") == pageIcon
			and p.wearPic:FindFirstChild("Icon")
		)
	then
		clear(p.wearPic)
		p.wearPic:SetAttribute("PassIcon", pageIcon)
		Icons.draw(pageIcon, p.wearPic)
	end
	p.freeLabel.Text = if wardrobe then CatPassViewRules.WEAR_TOP else CatPassViewRules.FREE_LABEL
	p.paidLabel.Text = if wardrobe
		then CatPassViewRules.WEAR_BOTTOM
		elseif laidOut() then CatPassLayout.PAID_WORD
		else CatPassViewRules.PAID_LABEL
	local levelW: number = math.ceil(s.headText * 5.2)
	-- (catPassInfo) "Ends in 12 days" needs more room than "12 days"
	local daysW: number = math.ceil(s.headText * (if ends then 7.4 else 4.6))
	if short and fits() then
		-- (shortMenuFit) "Level 30" and "23 days" in boxes their words fill, so the head row keeps the X's corner
		levelW = math.ceil(s.headText * 4.4)
		daysW = math.ceil(s.headText * 4)
	end
	p.level.Size = UDim2.fromOffset(levelW, s.head)
	-- (textSizeFit, issue 3056) "Level 3" and "23 days" inside their boxes with bigger player text
	p.level.TextSize = Kit.fitWide(p.level.Text, s.headText, levelW)
	p.days.TextSize = Kit.fitWide(p.days.Text, s.headText - 2, daysW)
	p.days.Size = UDim2.fromOffset(daysW, s.head)
	local taken = if inScene then 0 else levelW + (s.head - 8) + daysW + 3 * s.gap
	if not short then
		taken += s.head + s.gap
	end
	if paging then
		taken += tab + s.gap
	end
	-- (issue 2838) the rewards page's buttons, on the outfits page too: the bar keeps its width and the page button
	-- its place at the row's end
	if inHead and trackBuy then
		taken += s.buyW + s.gap
	end
	if inHead and trackAll then
		taken += claimW + s.gap
	end
	if short and fits() then
		taken += FIT_CLOSE_ROOM -- (shortMenuFit) the X's corner stays clear
		-- the bar keeps its least width: the two head buttons give up what is missing, down to their words' room
		local over = FIT_BAR_MIN - (inner - taken)
		if over > 0 and inHead and trackBuy then
			local cut = math.min(over, s.buyW - FIT_BUY_MIN)
			p.buy.Size = UDim2.fromOffset(s.buyW - cut, footH)
			taken -= cut
			over -= cut
		end
		if over > 0 and inHead and trackAll then
			local cut = math.min(over, claimW - FIT_CLAIM_MIN)
			p.claimAll.Size = UDim2.fromOffset(claimW - cut, footH)
			taken -= cut
		end
	end
	if sell and not short and inHead and trackAll then
		local over = PANEL_BAR_MIN - (inner - taken) -- (passPanel) the row is narrower beside the panel
		if over > 0 then
			local cut = math.min(over, claimW - FIT_CLAIM_MIN)
			p.claimAll.Size = UDim2.fromOffset(claimW - cut, footH)
			taken -= cut
		end
	end
	if banner and short then
		showBanner(p.buy.Size.X.Offset) -- (passBanner) the head row's cut gave the button its width
	end
	-- (issue 2838) on a short screen's outfits page an empty room holds the head row's two hidden buttons' place, so
	-- the page button stays at the row's end
	local held = 0
	if inHead and trackBuy and not buy then
		held += p.buy.Size.X.Offset
	end
	if inHead and trackAll and not all then
		held += p.claimAll.Size.X.Offset + (if held > 0 then s.gap else 0)
	end
	p.pageRoom.Visible = held > 0
	p.pageRoom.Size = UDim2.fromOffset(held, 1)
	local barW = math.max(inner - taken, FIT_BAR_MIN)
	local points = if vivid then p.pointsBright else p.points
	p.points.Visible, p.pointsBright.Visible = not vivid, vivid
	p.bar.BackgroundColor3 = if vivid then CatPassBright.TRACK else BAR_BACK
	p.bar.Size = UDim2.fromOffset(barW, s.head - 12)
	RoundFill.set(p.fill, CatPassViewRules.fill(now)) -- (barRound) inside the round ends
	p.fill.Visible = CatPassViewRules.fill(now) > 0
	points.Text = if inScene
		then CatPassViewRules.toNext(now) -- (christmasEvent) the short bar keeps the plain digits
		else CatPassViewRules.pointsText(now)
	-- (textSizeFit, issue 3056) "40 / 100" grows with the player's text size only as far as the bar's round ends hold
	-- it: Largest text on a small phone ran it past them
	points.TextSize = Kit.fitWide(points.Text, s.headText - 4, barW - (s.head - 12) - 4)
	local _, short = Kit.screenScale()
	if short then
		Kit.keepSmall(points, math.max(s.headText - 4, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) inside the bar
	end
	if vivid then
		-- (passBright) with their outline the digits need more room than plain ink: smaller on the shortest bar
		local size = s.headText - 4
		local wide = SmallFit.measure(points.Text, size) * 1.15 + 8
		local room = barW - (s.head - 12)
		SmallFit.hold(points, math.floor(math.min(size, size * room / wide)))
	end
	local big = if festive then CatPassViewRules.nextBig(now, LiveFlags.isOn) else nil
	local xmasLook = {
		scene = if inScene then s.scene else 0,
		badgeWord = s.badgeWord,
		badgeNum = s.badgeNum,
		bigW = s.bigW,
		dot = s.dot,
		tileH = s.tileH,
		labelText = s.numText,
		level = now.level,
		days = CatPassViewRules.daysText(now),
		big = big,
		bigPicture = if big
			then CatPassLayout.picture(big.cell.icon, big.cell.wearKind, big.cell.crate, hasPicture)
			else "",
		wardrobe = wardrobe,
		waiting = CatPassViewRules.waiting(columns),
		freeLabel = if vivid then CatPassBright.FREE_LABEL else nil,
	}
	CatPassXmas.apply(p.xmas, festive, xmasLook)
	-- (passAllPic, issue 4263) the gift picture on Claim all's left, the words centred between it and the red count;
	-- only where the button is wide enough for all three (a head row button cut to its words keeps them alone)
	do
		local side = math.min(footH - 18, 26)
		local dot = p.xmas.dot
		local dotRoom = if dot.Visible then dot.Size.X.Offset + 12 else 0
		local need = ButtonPic.width(p.claimAll.Text, s.buttonText, side)
			+ (if dotRoom > 0 then dotRoom - ButtonPic.EDGE else 0)
		local shown = all and LiveFlags.isOn(ALL_PIC_FLAG) and p.claimAll.Size.X.Offset >= need
		ButtonPic.set(p.claimAll, if shown then "Gift" else nil, side)
		local pad = p.claimAll:FindFirstChild(ButtonPic.PAD) :: UIPadding?
		local right = if shown then dotRoom else 0
		if pad then
			pad.PaddingRight = UDim.new(0, right)
		end
		if not shown and dotRoom > 0 and LiveFlags.isOn("menuTidy") then
			-- (menuTidy, issue 4372) no room for the gift on a phone's head row: the words still keep clear of the
			-- count, which covered "all" once ten or more rewards waited
			right = dotRoom
			local made: UIPadding = pad or Instance.new("UIPadding")
			made.Name = ButtonPic.PAD
			made.PaddingRight = UDim.new(0, right)
			made.Parent = p.claimAll
		end
		dot.Position = UDim2.new(1, right - 8, 0.5, 0) -- the padding moves the count too: back to 8 px from the edge
		-- (issue 5382) opened first with nothing to claim, the words were fitted to a button with no count in it
		TextRoom.look(p.claimAll)
	end

	-- (catPassInfo) the row that says what the pass is; (issue 2838) on the outfits page too, so the window keeps
	-- one size
	CatPassInfo.apply(p.info, {
		-- (shortMenuFit) not on the shortest screens (705 x 338): there its row pushed the Paid row off the bottom
		shown = described() and not (tiny and fits()),
		bright = vivid,
		paidOn = now.paidOn,
		levels = #columns,
		height = s.info,
		text = s.infoText,
		-- the sentence only on a tall screen: on a Fire 7 (600 px) its room would shrink the window under the tap size
		lineText = if sceneFits then s.infoLine else 0,
		gap = s.gap,
		width = inner,
	})

	-- the track
	-- (passLayout) the rows stand ROW_GAP apart, not one list padding
	local rowGap = if festive and not wardrobe
		then s.num + 2 * (s.gap - 4) -- (christmasEvent) the numbers' line sits between the rows
		elseif laidOut() and not wardrobe then 2 * (s.gap - 4) + CatPassLayout.rowSpacer(
			s.gap - 4
		)
		else s.gap - 4
	local top = if festive and not wardrobe then 2 + (s.gap - 4) else s.num + (s.gap - 4) -- above the free row
	-- (issue 2838) the track keeps the rewards page's height on the outfits page, so the window keeps one size
	local trackGap = if festive
		then s.num + 2 * (s.gap - 4)
		elseif laidOut() then 2 * (s.gap - 4) + CatPassLayout.rowSpacer(s.gap - 4)
		else s.gap - 4
	local trackTop = if festive then 2 + (s.gap - 4) else s.num + (s.gap - 4)
	local rows = math.max(top + 2 * s.tileH + rowGap, trackTop + 2 * s.tileH + trackGap)
	local trackH = rows + 14 -- the scroll bar's room
	-- (passRoom, issue 4476) on a laptop the Christmas pass was taller than its room and the Paid row was cut in half: the
	-- sentence under the pictures goes first, then the scene gives up what is still missing
	if LiveFlags.isOn("passRoom") and shown and not short then
		local line = p.info.line
		local info = if p.info.frame.Visible then s.info + INFO_PADS + s.gap else 0
		local sentence = if info > 0 and line.Visible then line.Size.Y.Offset + INFO_GAP else 0
		local scene = xmasLook.scene
		local tall = s.band
			+ 2 * s.pad
			- 2
			+ (if scene > 0 then scene + s.gap else 0)
			+ headH
			+ s.gap
			+ info
			+ sentence
			+ trackH
			+ (if (trackBuy or trackAll) and not oneRow then s.gap + footH else 0)
		local over = tall - Window.mostTall(p.window)
		if over > 0 and sentence > 0 then
			line.Visible = false
			over -= sentence
		end
		if over > 0 and scene > 0 then
			xmasLook.scene = math.max(math.floor(scene - over), SCENE_LEAST)
			CatPassXmas.apply(p.xmas, festive, xmasLook)
		end
	end
	local lift, between = 0, 0
	if page and RoomFill.on() then
		-- (roomFill) the outfits page has no foot buttons: their room and the frame's spare go to the track, the two
		-- rows in its middle
		fill = RoomFill.spare(p.window)
		local spare = fill
		if p.foot.Visible then
			p.foot.Visible = false
			spare += p.foot.Size.Y.Offset + s.gap
		end
		-- a third above the rows, a third between them, a third under them
		lift = math.floor(spare / 3)
		between = lift
		trackH += spare
		top += lift
	end
	Window.filled(p.window, fill)
	p.middle.Size = UDim2.new(1, 0, 0, trackH)
	p.labels.Size = UDim2.fromOffset(s.label, trackH)
	for _, label in { p.freeLabel, p.paidLabel } do
		label.TextSize = s.numText
		label.Size = UDim2.fromOffset(if vivid then s.label - LABEL_GAP else s.label, s.tileH)
	end
	p.freeLabel.Position = UDim2.fromOffset(0, top)
	p.paidLabel.Position = UDim2.fromOffset(0, top + s.tileH + rowGap + between)
	p.unlock.Visible = sells and not page
	p.paidLabel.Visible = not p.unlock.Visible
	if p.unlock.Visible then
		p.unlock.Position = p.paidLabel.Position
		CatPassBright.applyUnlock(
			p.unlock,
			s.label - LABEL_GAP,
			s.tileH,
			ShopViewRules.priceText(paidPrice or 0),
			`Buy the {paidWord} track for {paidPrice or 0} Robux`
		)
	end
	p.track.Position = UDim2.fromOffset(s.label, 0)
	p.track.Size = UDim2.new(1, -s.label, 0, trackH)
	local step = s.tileW + s.gap
	p.trackList.Padding = UDim.new(0, s.gap) -- as `step` counts it: a phone's scroll ended at level 29 (issue 4832)
	if wardrobe and wear then
		local page = CatPassViewRules.wardrobe(wear, LiveFlags.isOn)
		p.track.CanvasSize = UDim2.fromOffset(#page * step + s.gap, 0)
		p.track.CanvasPosition = Vector2.zero
		clear(p.track)
		forgetKept() -- (passKeep) the track's columns are gone
		drawRound += 1
		for index, column in page do
			drawWearColumn(column, index, p.track, s, lift, between)
		end
		focused = false -- back on the track, it scrolls to its level again
		growTaps()
		queueFill()
		return
	end
	local canvas = #columns * step + s.gap
	p.track.CanvasSize = UDim2.fromOffset(canvas, 0)
	if LiveFlags.isOn(CatPassKeepRules.FLAG) then
		-- (passKeep, issue 3601) scrolled first, so the columns filled at once are the ones in view
		if not focused then
			focused = true
			focusOn(p.track, CatPassViewRules.focus(now, columns) - 1, step)
		end
		keepTrack(columns, s, short, inner - s.label)
		growTaps()
		queueFill()
		return
	end
	clear(p.track)
	forgetKept()
	drawRound += 1
	local smooth = LiveFlags.isOn(SMOOTH_FLAG)
	local holders: { Frame } = {}
	for _, column in columns do
		if smooth then
			-- (passOpenSmooth) every column's place now, its tiles once it is in view or its turn comes
			table.insert(holders, columnHolder(column, p.track, s))
		else
			drawColumn(column, p.track, s)
		end
	end
	if not focused then
		focused = true
		focusOn(p.track, CatPassViewRules.focus(now, columns) - 1, step)
	end
	if smooth then
		fillInView(columns, holders, s, step, inner - s.label)
	end
	growTaps()
	queueFill()
end

-- (passKeep, issue 3601) Builds the track while the window is shut, a few columns a frame, so an open finds its
-- columns built and only draws the head and fills what changed.
local prebuildQueued = false
local function prebuild()
	if prebuildQueued or not LiveFlags.isOn(CatPassKeepRules.FLAG) then
		return
	end
	prebuildQueued = true
	task.defer(function()
		prebuildQueued = false
		local p = parts
		local now = state
		if p == nil or now == nil or p.window.layer.Visible or wardrobe then
			return
		end
		local columns = CatPassViewRules.columns(now, LiveFlags.isOn)
		if #columns == 0 then
			return
		end
		local s, _, short = sizesNow()
		festive = CatPassViewRules.festive(
			LiveFlags.isOn(CatPassViewRules.EVENT_FLAG),
			Workspace:GetAttribute(CatPassViewRules.EVENT_ATTRIBUTE)
		)
		p.track.CanvasSize = UDim2.fromOffset(#columns * (s.tileW + s.gap) + s.gap, 0)
		keepTrack(columns, s, short, nil)
	end)
end

-- (passOpenFast, issue 3376) Redraws asked in one frame (on show, the layer's first size, a fill pass) are drawn once.
local drawQueued = false
local function redraw()
	if not LiveFlags.isOn(FAST_FLAG) then
		drawNow()
		return
	end
	if drawQueued then
		return
	end
	drawQueued = true
	task.defer(function()
		if drawQueued then
			drawQueued = false
			drawNow()
		end
	end)
end

-- (windowBig, issue 2861) The room under the top bar left by the drawn card goes to its two rows: each tile grows by
-- half of it (less FILL_SPARE), up to FILL_MOST. The card's height less the grow it was drawn with does not depend
-- on the grow, so one more draw settles it.
fillCheck = function()
	local p = parts
	local camera = Workspace.CurrentCamera
	if
		p == nil
		or camera == nil
		or not p.window.layer.Visible
		or not LiveFlags.isOn(Window.BIG_FLAG)
	then
		return
	end
	local scale = p.window.scale.Scale
	-- the room at the scale the window asks for, not the one it was drawn at: a card that had to shrink measures more
	-- room at its smaller scale, which would only grow it more
	local asked, _, tiny = Kit.screenScale()
	if scale <= 0 or tiny or fillTries >= FILL_TRIES then
		return
	end
	-- (passSteady, issue 3762) not measured while the open's pop still shrinks the card: every frame of it measured a
	-- smaller card, grew the tiles and drew the window again (the shake); the pop's last frame measures it settled
	local pop = if steady() then popNow(p.window.layer) else 1
	if pop < 0.999 then
		-- (fillOnce, issue 4425) but the first draw of the session is measured once in the pop, by the pop's own size:
		-- waiting for its end showed small tiles for 0.3 s and then drew the whole window anew
		if fillTries > 0 or not LiveFlags.isOn(Window.FILL_ONCE_FLAG) then
			return
		end
	else
		pop = 1
	end
	-- (issue 3856) no track shown yet (the pass has not loaded): the short card would measure as spare room, and the
	-- grow kept from it (passKeep) drew the track past the bottom of a phone on the next open
	if not p.middle.Visible then
		return
	end
	grownFor = camera.ViewportSize
	local inset = GuiService:GetGuiInset().Y
	local room = (camera.ViewportSize.Y - inset - FILL_EDGE) / asked - FILL_SPARE
	-- the card less its track, both as last laid out (they may lag the last draw together), plus the track as drawn
	-- without the grow
	local base = (Window.heldHeight(p.window) - p.middle.AbsoluteSize.Y) / (scale * pop)
		+ p.middle.Size.Y.Offset
		- 2 * drawnGrow
	local want = math.clamp(math.floor((room - base) / 2), 0, FILL_MOST)
	if math.abs(want - drawnGrow) >= 2 then
		fillTries += 1
		fillGrow = want
		redraw()
	end
end

-- (passOpenFast, issue 3376) Asks for the reward pictures and the ticket before the window first opens, so the first
-- draw does not wait on them.
local function warm(now: CatPassRules.State)
	warmed = true
	task.spawn(function()
		local ids: { string } = {}
		local seen: { [string]: boolean } = {}
		local function add(name: string)
			local id = Icons.IMAGES[name]
			if id ~= nil and id ~= "" and not seen[id] then
				seen[id] = true
				table.insert(ids, id)
			end
		end
		add(PassBanner.TICKET)
		if steady() then
			-- (passSteady, issue 3762) the head, the page button, the how-it-works row and the winter scene too
			for _, name in STEADY_PICTURES do
				add(name)
			end
			for _, step in CatPassInfoViewRules.steps(true) do
				add(step.icon)
			end
		end
		for _, column in CatPassViewRules.columns(now, LiveFlags.isOn) do
			for _, cell in { column.free, column.paid } do
				add(CatPassLayout.picture(cell.icon, cell.wearKind, cell.crate, hasPicture))
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(ids)
		end)
	end)
end

function CatPassWindow.set(newState: CatPassRules.State?, price: number?, chances: boolean)
	state, paidPrice, canSeeChances = newState, price, chances
	if newState ~= nil and PassPanel.on() then
		PassPanel.warm(newState)
	end
	if newState ~= nil and not warmed and LiveFlags.isOn(FAST_FLAG) then
		warm(newState)
	end
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	else
		prebuild() -- (passKeep) built while shut
	end
end

function CatPassWindow.setWear(wear: PassWearRules.State?)
	wearState = wear
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	else
		prebuild() -- (passKeep) built while shut
	end
end

-- Shows the outfits and themes page (true) or the track (false); the page button does the same.
function CatPassWindow.showWear(page: boolean)
	wardrobe = page and wearNow() ~= nil
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function CatPassWindow.onWear(fn: (kind: string, item: string) -> ())
	table.insert(wearListeners, fn)
end

function CatPassWindow.onClaim(fn: (track: string, level: number) -> ())
	table.insert(claimListeners, fn)
end

function CatPassWindow.onClaimAll(fn: () -> ())
	table.insert(claimAllListeners, fn)
end

-- (passSales, issue 3377) The Shop's CatPass sales page buys through the same listeners as this window's own button.
function CatPassWindow.buy()
	for _, listener in buyListeners do
		task.spawn(listener)
	end
end

function CatPassWindow.onBuy(fn: () -> ())
	table.insert(buyListeners, fn)
end

function CatPassWindow.onChances(fn: (kind: string) -> ())
	table.insert(chanceListeners, fn)
end

function CatPassWindow.build(root: Instance): Frame
	local window =
		Window.new(CatPassViewRules.WINDOW, CatPassViewRules.TITLE, PawLess.icon("pass"), root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	-- (roomFill, issue 3646) the tab group's frame changed: the outfits page takes its room again
	RoomFill.onFill(window, function()
		redraw()
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.layer.Visible then
			wardrobe = false -- what the next open does first, so the track is built now
			prebuild() -- (passKeep) the outfits page or a draw cut short is built again before the next open
		end
		if window.layer.Visible then
			focused = false
			wardrobe = false
			fillTries = 0
			local camera = Workspace.CurrentCamera
			if LiveFlags.isOn(CatPassKeepRules.FLAG) and camera then
				-- (passKeep) the grow measured on this screen size stays: no growing draws on a later open
				if grownFor == camera.ViewportSize then
					fillTries = FILL_TRIES
				end
			end
			drawQueued = false
			drawNow() -- (passOpenFast) shown at once; later asks in this frame join the next draw
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = list(window.body, false, 10)

	local head = frame("Head", window.body)
	head.LayoutOrder = 1
	local headList = list(head, true, 10)
	headList.VerticalAlignment = Enum.VerticalAlignment.Center
	local paw = frame("Paw", head)
	paw.LayoutOrder = 1
	Icons.draw(PawLess.icon("passPoint"), paw)
	local level = words("Level", head, 26)
	level.LayoutOrder = 2
	level.TextXAlignment = Enum.TextXAlignment.Left
	local bar = frame("Bar", head)
	bar.LayoutOrder = 3
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = BAR_BACK
	bar.ClipsDescendants = true
	Kit.corner(bar, UDim.new(0.5, 0))
	local fill = frame("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = BAR_FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	local points = words("Points", bar, 22)
	points.Size = UDim2.fromScale(1, 1)
	points.ZIndex = 2
	local pointsBright = Kit.outlined("PointsBright", bar)
	pointsBright.AutomaticSize = Enum.AutomaticSize.None
	pointsBright.Size = UDim2.fromScale(1, 1)
	pointsBright.ZIndex = 2
	pointsBright.Visible = false
	local calendar = frame("Calendar", head)
	calendar.LayoutOrder = 4
	Icons.draw("Calendar", calendar)
	local days = words("Days", head, 24)
	days.LayoutOrder = 5
	days.TextXAlignment = Enum.TextXAlignment.Left

	-- (issue 2838) the hidden buttons' place on the outfits page, before the page button
	local pageRoom = frame("PageRoom", head)
	pageRoom.LayoutOrder = 7
	pageRoom.Visible = false

	-- (passWear) the page button, last in the head row; hidden with the switch off
	local wearTab = Instance.new("TextButton")
	wearTab.Name = "WearTab"
	wearTab.LayoutOrder = 8
	wearTab.Text = ""
	wearTab.AutoButtonColor = true
	wearTab.BorderSizePixel = 0
	wearTab.BackgroundColor3 = Kit.WHITE
	wearTab.Visible = false
	Kit.corner(wearTab, UDim.new(0, 12))
	local tabEdge = Kit.stroke(wearTab, 3)
	tabEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	tabEdge.Color = Kit.line()
	wearTab.Parent = head
	local wearPic = frame("Pic", wearTab)
	wearPic.AnchorPoint = Vector2.new(0.5, 0.5)
	wearPic.Position = UDim2.fromScale(0.5, 0.5)
	wearPic.Size = UDim2.fromScale(0.76, 0.76)
	wearTab.Activated:Connect(function()
		CatPassWindow.showWear(not wardrobe)
	end)

	-- (catPassInfo) the row that says what the pass is, between the head and the track
	local info = CatPassInfo.build(window.body)
	info.frame.LayoutOrder = 2

	local middle = frame("Middle", window.body)
	middle.LayoutOrder = 3
	local labels = frame("Labels", middle)
	local freeLabel = words("FreeLabel", labels, 19)
	freeLabel.TextColor3 = Kit.INK_SOFT
	freeLabel.Text = CatPassViewRules.FREE_LABEL
	local paidLabel = words("PaidLabel", labels, 19)
	paidLabel.TextColor3 = Kit.INK_SOFT
	paidLabel.Text = CatPassViewRules.PAID_LABEL
	local unlock = CatPassBright.buildUnlock(labels, CatPassWindow.buy)
	local track = Instance.new("ScrollingFrame")
	track.Name = "Track"
	track.BackgroundTransparency = 1
	track.BorderSizePixel = 0
	track.ScrollingDirection = Enum.ScrollingDirection.X
	track.ScrollBarThickness = 8
	track.ScrollBarImageColor3 = Kit.LINE_STRONG
	track.Parent = middle
	local trackList = list(track, true, 10)
	trackList.VerticalAlignment = Enum.VerticalAlignment.Top
	local trackPad = Instance.new("UIPadding")
	trackPad.PaddingLeft, trackPad.PaddingTop = UDim.new(0, EDGE_ROOM), UDim.new(0, 2)
	trackPad.Parent = track

	local foot = frame("Foot", window.body)
	foot.LayoutOrder = 4
	local buy = Window.button("Buy", "", foot, GOLD_TOP, GOLD_BOTTOM)
	buy:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	local buyText = Kit.outlined("Words", buy)
	buyText.AnchorPoint = Vector2.new(0.5, 0.5)
	buyText.Position = UDim2.fromScale(0.5, 0.5)
	buy.Activated:Connect(function()
		for _, listener in buyListeners do
			task.spawn(listener)
		end
	end)
	local banner = PassBanner.build(foot, "Banner")
	banner.button.Visible = false
	banner.button.Activated:Connect(function()
		for _, listener in buyListeners do
			task.spawn(listener)
		end
	end)
	local claimAll =
		Window.button("ClaimAll", CatPassViewRules.CLAIM_ALL, foot, GREEN_TOP, GREEN_BOTTOM)
	claimAll.AnchorPoint = Vector2.new(1, 0)
	claimAll.Position = UDim2.fromScale(1, 0)
	claimAll.Activated:Connect(function()
		for _, listener in claimAllListeners do
			task.spawn(listener)
		end
	end)

	local none = words("None", window.body, 19)
	none.LayoutOrder = 5
	none.FontFace = Kit.BODY_FACE
	none.TextColor3 = Kit.INK_SOFT
	none.TextWrapped = true
	none.Text = "A new CatPass starts soon."
	local nonePic = frame("NonePic", window.body)
	nonePic.LayoutOrder = 4
	nonePic.Visible = false
	local noneArt = frame("Pic", nonePic)
	noneArt.AnchorPoint = Vector2.new(0.5, 0)
	noneArt.Position = UDim2.fromScale(0.5, 0)
	Icons.draw(PassBanner.TICKET, noneArt)

	parts = {
		window = window,
		pad = pad,
		stack = stack,
		head = head,
		headList = headList,
		trackList = trackList,
		paw = paw,
		level = level,
		bar = bar,
		fill = fill,
		points = points,
		pointsBright = pointsBright,
		calendar = calendar,
		days = days,
		middle = middle,
		labels = labels,
		freeLabel = freeLabel,
		paidLabel = paidLabel,
		unlock = unlock,
		track = track,
		foot = foot,
		buy = buy,
		buyText = buyText,
		claimAll = claimAll,
		none = none,
		nonePic = nonePic,
		wearTab = wearTab,
		wearPic = wearPic,
		pageRoom = pageRoom,
		xmas = CatPassXmas.build(window, { free = freeLabel, paid = paidLabel }, claimAll),
		info = info,
		banner = banner,
		panel = nil,
	}
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CatPassRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(CatPassRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	-- (christmasEvent) the look follows the event as it starts and ends, also while the window is open
	local function eventChanged()
		if window.layer.Visible then
			redraw()
		end
	end
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CatPassViewRules.EVENT_FLAG)
		:Connect(eventChanged)
	Workspace:GetAttributeChangedSignal(CatPassViewRules.EVENT_ATTRIBUTE):Connect(eventChanged)
	Window.onTextSize(window.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	window.scale:GetPropertyChangedSignal("Scale"):Connect(growTaps)
	window.card:GetPropertyChangedSignal("AbsoluteSize"):Connect(queueFill) -- (issue 2861) measured once laid out
	-- (issue 2861) a window drawn before its layer had a size (its first open) is drawn again once it has one, so the
	-- first tap never finds it wider
	local laidWidth = window.layer.AbsoluteSize.X
	window.layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		-- (passSteady, issue 3762) the width as it is once the open's pop settles: read under the pop, every frame of
		-- it was a new width and a whole new draw
		local now = window.layer.AbsoluteSize.X / (if steady() then popNow(window.layer) else 1)
		if math.abs(now - laidWidth) > 0.01 then
			laidWidth = now
			if window.layer.Visible then
				redraw()
			end
		end
	end)
	redraw()
	return window.layer
end

return CatPassWindow
