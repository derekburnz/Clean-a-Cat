--!strict
-- PetsWindow: the pets window (issue 526 item 4), from Design-Agent's pets.html "pets" state. Behind the live switch
-- petsWindow, off by default; the HUD's Pets button opens it (HUD/SideButtons).
--
--   PetsWindow.build(root)           makes the window once and returns its layer (UI registers "Pets")
--   PetsWindow.set(pets, hired, second)   draws the player's pets (CrateRules.Pet list) and slots (hired helpers'
--                                    ids); `second` with the Second pet slot pass: two slots on each row
--   PetsWindow.onPlace(fn)           fn(petId, slot?) when a pet tile is tapped: into the picked slot, or off it
--   PetsWindow.onFuse(fn)            fn(ids) when Fuse is pressed on three of the same
--   PetsWindow.onFuseAll(fn)         fn(sig) when Fuse all is confirmed (switch fuseAll, UI/FuseAllPanel)
--   PetsWindow.fused(pet)            the server fused three pets into `pet`: the window's fuse moment (switch
--                                    fuseCheer, UI/FuseCheer)
--   PetsWindow.setNames(names, on)   the helpers' shown names ({ [id] = name }, from the server's filtered
--                                    StaffName_<id>) and whether a hired helper's row offers Rename (switch staffRename)
--   PetsWindow.onRename(fn)          fn(helperId) when a hired helper's picture (with its pencil) is tapped
--
-- Left, "Your pets": one tile per pet and star with its rarity, stars and how many (x3); a tick when one is in a slot;
-- Fuse under three of the same below the top star (free, the result is fixed: a star up). Right, "Who has a pet": you
-- and each helper, one pet each, with what it boosts; a helper not hired shows locked. Tap a slot to pick it (it
-- glows), then a pet to put in it; tap the pet in that slot again to take it off. You are picked when the window
-- opens. Nothing is timed. UI never fires remotes: PetsWindowController sends the place and the fuse.
--
-- With the switch petsTidy (issues 1761 and 1762, Derek 2026-12-04: "the pets cards in the pet menu are just a little
-- too big make it so they are slightly less long" and "move equip best for pet menu closer to the top maybe top right
-- ... its hard to see in bottom right"): the tiles keep room for Fuse only while some pet can fuse, so the empty
-- strip under every tile's lines is gone; and Equip Best sits at the top right, in the "Who has a pet" heading row,
-- where the slots used to give up its height at the bottom.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BodyTextRules = require(Shared:WaitForChild("BodyTextRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateBesideRules = require(Shared:WaitForChild("CrateBesideRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local DecorCrateRules = require(Shared:WaitForChild("DecorCrateRules"))
local EquipBestRules = require(Shared:WaitForChild("EquipBestRules"))
local FuseAllRules = require(Shared:WaitForChild("FuseAllRules"))
local FuseCheerRules = require(Shared:WaitForChild("FuseCheerRules"))
local FuseSlotRules = require(Shared:WaitForChild("FuseSlotRules"))
local HotelViewRules = require(Shared:WaitForChild("HotelViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))
local PetEvenRules = require(Shared:WaitForChild("PetEvenRules"))
local PetRowsRules = require(Shared:WaitForChild("PetRowsRules"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))

local BonusPic = require(script.Parent:WaitForChild("BonusPic"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local FuseAllPanel = require(script.Parent:WaitForChild("FuseAllPanel"))
local FuseCheer = require(script.Parent:WaitForChild("FuseCheer"))
local HelperFace = require(script.Parent:WaitForChild("HelperFace"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PetBright = require(script.Parent:WaitForChild("PetBright"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local Window = require(script.Parent:WaitForChild("Window"))

local PetsWindow = {}

local SKY_TOP, SKY_BOTTOM = Color3.fromHex("8FD3FE"), Color3.fromHex("4DB2F0")
-- Switch fuseShow (issue 1760, Derek 2026-12-04: "make this mechanic a little more obvious no need to explain in text
-- just have a button for it"): the Fuse button under three of the same is gold and shows the trade in pictures,
-- "x3 > star", and the heading's line of words about fusing goes.
local CLOSE_CLEAR = 12 -- design px more above Equip Best at the top right, so it stands clear of the window's Close (issue 1816)
local FUSE_EDGE = 8 -- design px from Fuse to the tile's bottom edge
local FUSE_GAP = 6 -- (tinyPhone) more design px between a pet's last line and Fuse, out of the tile's empty room
local FUSE_SHOW_FLAG = "fuseShow"
local FUSE_SOFT_FLAG = "fuseSoft"
-- (switch fuseCalm, issue 5339; Derek 2026-12-30: "don't extend boxes for fuse") a ready fuse is a small gold button in
-- the tile's top right corner, a star and "x3", so the tile keeps the size it has with no fuse
local FUSE_CORNER = 4 -- design px from the button to the tile's edges
local FUSE_SOFT_TOP, FUSE_SOFT_BOTTOM = Color3.fromHex("FFFDF6"), Color3.fromHex("FFF0C9")
local FUSE_GOLD_TOP, FUSE_GOLD_BOTTOM = Color3.fromHex("FFE98F"), Color3.fromHex("FFC94D")
local PICKED = Color3.fromHex("4FCF93")
local SLOT_FILL = Color3.fromHex("E8F7FF")
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 4 -- design px below the middle on a short screen (Window's default is 33)
local TOPBAR = 58 -- real px of Roblox's top bar
local ROOM = 40 -- design px kept clear above and below the window, so both lists fit the screen (#834)
local SLOTS_EDGE = 16 -- design px of the helpers' list taken by its padding (4 each side) and scroll bar (8)
local TEXT_FLOOR = 19 -- Kit's MIN_TEXT: no text is drawn smaller
local TIDY_FLAG = "petsTidy"
-- (petsRoomy, issue 2726, Derek 2026-12-09: "make it easier to see more on mobile") no "Who has a pet" heading words,
-- no "Now:" line over the slots, no crates row while none is held, and the slot rows clear of the list's scroll bar
local ROOMY_FLAG = "petsRoomy"
local LEFT_NOTE = "Three the same fuse into a star up" -- beside "Your pets"; PlainWordsRules has its easier words
local RIGHT_NOTE = "Tap a slot, then a pet"

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 1100,
		band = 72,
		title = 38,
		badge = 96,
		pad = 20,
		gap = 18,
		head = 30,
		headText = 24,
		note = 19,
		listH = 420,
		cols = 3,
		tileH = 206,
		tileGap = 10,
		pic = 76,
		name = 21,
		chip = 24,
		star = 24,
		fuse = 48,
		effect = 19,
		slotH = 84,
		pencil = 28, -- the pencil on a helper's picture: tap it to rename them
		slotGap = 10,
		who = 64,
		say = 19,
	},
	short = {
		width = 1000,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		gap = 12,
		head = 26,
		headText = 21,
		note = 19,
		listH = 310, -- with the slots below, the window fits a 332 px phone screen at the smallest scale (issue 668)
		cols = 3,
		tileH = 184,
		tileGap = 8,
		pic = 64,
		name = 20,
		chip = 22,
		star = 22,
		fuse = 46,
		effect = 19,
		slotH = 72,
		pencil = 26,
		slotGap = 4,
		who = 64,
		say = 19,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	columns: UIListLayout,
	left: Frame,
	leftHead: Frame,
	leftTitle: TextLabel,
	leftNote: TextLabel,
	scroll: ScrollingFrame,
	grid: UIGridLayout,
	empty: TextLabel,
	right: Frame,
	rightHead: Frame,
	rightTitle: TextLabel,
	rightNote: TextLabel,
	slots: ScrollingFrame,
	slotList: UIListLayout,
	totals: TextLabel,
	crates: Frame,
	cratesLine: TextLabel,
	cratesButton: TextButton,
	cratesInfo: TextButton,
	cratePic: Frame, -- (cratePics) the crates row's picture
	best: TextButton,
	bestPush: Frame,
	bestPic: Frame,
	bestWords: TextLabel,
	fuseAll: TextButton, -- (fuseAll) in the "Your pets" heading row
	fuseAllPic: Frame,
	fuseAllWords: TextLabel,
}

local parts: Parts? = nil
-- (crateMenu, issue 1518) the crates the player holds, shown as a row over their pets, and the row's Look inside tap
local crateKind: string? = nil
local crateCount = 0
local crateListeners: { (kind: string) -> () } = {}
-- (crateOpenNow, issue 1941) with a crate held the row's button says Open and opens one at once; the chance list
-- moves to the small round "i" beside it
local crateOpenListeners: { (kind: string) -> () } = {}

local function openNow(): boolean
	return crateCount > 0 and LiveFlags.isOn(CrateViewRules.OPEN_FLAG)
end
local CRATE_TOP, CRATE_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F") -- the shared green button
local CRATES_H = 56 -- design px: the crates row
-- (issue 2861) design px the crates card keeps clear at each side of its column, centred: flush on the column's left
-- its outline sat 2 px inside the window's on a Galaxy A06
local CRATES_INSET = 6
local CRATE_BANG_FLAG = "crateBang" -- (issue 2607) the crates row's red "!" and the Cats button's
local FACES_FLAG = "petFaces"
-- (petFit, issue 3511, Derek 2026-12-17: "the circles are a little too small for that box make it a little bigger")
-- the tile's round picture grows into the tile's free width and shows the whole pet (Portraits.drawPet)
local FIT_FLAG = "petFit"
local FIT_GROW = 40 -- design px the picture grows by where the tile is wide enough
local FIT_SIDE = 26 -- design px kept clear at each side of the bigger picture, for the count and the slot tick
local FIT_TOP = 4 -- the tile's top padding with petFit (was 8): the bigger circle starts nearer the tile's top
local ASLEEP = Color3.fromHex("DDEBFF") -- the hotel window's asleep blue
local ZZZ_DOWN = 12 -- design px: the "Zzz" plate's middle below the picture's top, so the list never cuts its top
local ZZZ_SLOT = 10 -- design px: under a slot tick, its right edge this far onto the picture; it grows to the left
local ZZZ_LEFT = -6 -- design px: its middle left of the picture's edge, so most of it stands off the picture
local ZZZ_LEFT_SMALL = -10 -- (petTileClear) the same on a picture a short screen shrank under ZZZ_SMALL_PIC
local ZZZ_SMALL_PIC = 72
local pets: { CrateRules.Pet } = {}
local hired: { [string]: boolean } = {}
-- (hotelPets, issue 2001) the pets asleep in the Cat Hotel, by id, and (issue 3861) the pets out on an expedition; `away`
-- is both together, the pets the server keeps out of slots and fuses
local asleepIn: { [number]: boolean } = {}
local outOn: { [number]: boolean } = {}
local away: { [number]: boolean } = {}

-- How many of a tile's pets are in `list`. With petSingles a tile is one pet and its ids hold its twins too: only its
-- own counts, or one sleeping pet marked every twin's tile (issue 3861).
local function countIn(group: CrateViewRules.Group, list: { [number]: boolean }): number
	return HotelViewRules.asleep(if group.own then { group.own } else group.ids, list)
end

local picked = CrateRules.PLAYER_SLOT
local slotTaps: { [string]: GuiObject } = {} -- the tap that picks each open slot, as last drawn (slotSpot)
local pickOnOpen: string? = nil -- the slot the next open starts on (a helper's pet box in Helpers, issue 929)
local secondSlot = false -- the Second pet slot pass (Pass_SecondPetSlot): two slots a row
local placeListeners: { (id: number, slot: string?) -> () } = {}
local bestListeners: { (moves: { EquipBestRules.Move }) -> () } = {} -- (equipBest)
local bestMoves: { EquipBestRules.Move } = {}
-- (bestAlways, issue 3773; Derek 2026-12-21: "always show equip best and just have it swap to best on temporarily if
-- clicked with best on") the button always reads Equip Best; a tap shows "Best on" with a tick until this clock time
local BEST_ALWAYS_FLAG = "bestAlways"
local YOU_FACE_FLAG = "youFace" -- (issue 3793) the You row's circle shows the player's own headshot
-- (slotsFill, issue 3880; the 2026-12-22 bug run at 705 x 338: only You showed, with a blank band under the row) the
-- slot list is as tall as its column allows. It took its room from the pets list's, so the crates row and Fuse all's
-- taller heading, which stand only in the left column, came off the slots too.
local SLOTS_FILL_FLAG = "slotsFill"
-- (slotsFill) what the last redraw measured, in design px, for the slot list to follow the pets list by: what stands
-- over each list in its column, the slot list's least and most, and what its rows need
type Follow = { leftOwn: number, rightOwn: number, least: number, most: number, rows: number }
local follow: Follow? = nil -- nil with the switch off, with no pets and while a redraw measures
-- (slotsClose, issue 4146) the slot bars as the last redraw drew them, for growBars: how many, a bar's own height and
-- gap in design px, and the most they may grow (what their insides were laid out for). nil with the switch off and
-- on a phone.
local bars: { count: number, rowH: number, gap: number, most: number, list: ScrollingFrame }? = nil
local BAR_GROW = "BarGrow" -- the UIScale a grown bar wears
local BAR_EDGE = "BarEdge" -- its outline's own thickness, kept as an attribute while it is grown
-- (fuseCheer, issue 3886) the tiles' groups as last drawn, to find a fused pet's tile by, and the pets the server
-- told of since the last moment (a Fuse all's come one after the other)
local drawnGroups: { CrateViewRules.Group } = {}
local fusedTold: { FuseCheerRules.Pet } = {}
local followOn: RBXScriptConnection? = nil -- the pets list's Size signal, hooked only with the switch on
local followOf: ScrollingFrame? = nil -- the list it is hooked to
-- (crateBeside, issue 4071) the fill the last redraw drew under the pets list with the crates card beside Fuse all:
-- the list's height without it (nil in any other state and while a redraw measures), how much of it the window was
-- told stands, and the list's Size signal
local besideKeep: { base: number?, used: number, on: RBXScriptConnection?, of: ScrollingFrame? } =
	{ used = 0 }
local BEST_FLASH_SECONDS = 1.5
local bestFlashUntil = 0
local names: { [string]: string } = {} -- helper id -> the name the server showed; the default when missing
local renamable = false
local renameListeners: { (id: string) -> () } = {}
local fuseListeners: { (ids: { number }) -> () } = {}
-- (fuseAll, issue 3519, Derek 2026-12-17: "easier to find/navigate the fusing", "maybe add a fuse all") the pets that
-- can fuse go first with a gold rim and a gold Fuse pill, and Fuse all at the top of "Your pets" opens FuseAllPanel
local fuseAllListeners: { (sig: string) -> () } = {}
local FUSE_RIM = Color3.fromHex("F2B630") -- a fusable tile's rim, the gold of the Fuse pill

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

-- Width in design px of `text` at `size` (never under the text floor).
local function measure(text: string, size: number): number
	local drawn = math.max(size, TEXT_FLOOR)
	return math.ceil(TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(10000, 1000)).X)
end

-- (bonusPics, issue 1587) a centred bonus line on a tile: the picture in front of its words, the label only as wide
-- as both so the tile's list centres them together. Off, or words that name no bonus, the line is left as it was.
local function bonusLine(label: TextLabel, text: string, size: number, cellW: number)
	local room = BonusPic.room(text, size)
	if room == 0 then
		return
	end
	local floor = math.max(size, TEXT_FLOOR)
	local want = room + BodyTextRules.width(text, floor) + 6
	if want > cellW - 8 then
		-- too narrow for the picture and the words (a small phone): the picture says which bonus, so only the number
		-- stays, "+20%" after a helper picture, never words cut with "..."
		local number = string.match(text, "^%S+") or text
		label.Text = number
		want = room + BodyTextRules.width(number, floor) + 6
	end
	label.Size = UDim2.new(0, math.min(cellW - 8, want), label.Size.Y.Scale, label.Size.Y.Offset)
	BonusPic.decorate(label, text, size)
end

local function soft(name: string, parent: Instance, size: number): TextLabel
	local label = words(name, parent, size)
	label.FontFace = Kit.BODY_FACE
	label.TextColor3 = Kit.INK_SOFT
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

local function screenHeight(scale: number): number
	local camera = Workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else 720
	return height / scale
end

-- A transparent button over the whole of `parent`, so the card under it takes the tap.
local function tapArea(parent: GuiObject, label: string): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Tap"
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Size = UDim2.fromScale(1, 1)
	b.ZIndex = 4
	b:SetAttribute("Says", label)
	b.Parent = parent
	return b
end

local function stars(parent: Instance, count: number, size: number, order: number)
	local row = frame("Stars", parent)
	row.LayoutOrder = order
	row.AutomaticSize = Enum.AutomaticSize.X
	row.Size = UDim2.fromOffset(0, size)
	list(row, true, 2)
	for index = 1, count do
		local star = frame(`Star{index}`, row)
		star.LayoutOrder = index
		star.Size = UDim2.fromOffset(size, size)
		Icons.draw("Star", star)
	end
end

-- Fuse is at least 44 real px tall at every scale; the tile grows with it.
local function fuseHeight(s: Sizes): number
	local scale = Kit.screenScale()
	return math.max(s.fuse, math.ceil(44 / scale))
end

-- A pet's "what it gives" line for its tile, and whether it takes two lines: over the helper cap "+40% tips" then
-- "+30% pay"; on a tile too narrow for "+18% tips or pay" (the smallest phones) "+18%" then "tips or pay".
local function effectLines(group: CrateViewRules.Group, s: Sizes, cellW: number): (string, boolean)
	local power = CrateViewRules.powerLines(group.kind, group.star)
	if power then
		return power, false -- (crateKinds) a Garden or Royal pet's one thing: "+8% faster wash"
	end
	local text = CrateViewRules.effectText(CrateRules.boost(group.kind, group.star), LiveFlags.isOn)
	if string.find(text, ", ", 1, true) then
		return (string.gsub(text, ", ", "\n")), true
	end
	if measure(text, s.effect) > cellW - 12 then
		return (string.gsub(text, " ", "\n", 1)), true
	end
	return text, false
end

local function breakdown(): boolean
	return LiveFlags.isOn(CrateViewRules.BREAKDOWN_FLAG)
end

-- (petOneLine, issue 1936, Derek 2026-12-06: "since these are the same for pets no need to show 2 different symbols
-- only show the coins +") a pet's bonus is the same number beside the player and beside a helper, so its tile shows
-- one line, the coin and the percent, and leaves out the helper line.
local ONE_LINE_FLAG = "petOneLine"
local helperLine = true -- (petPerks) false while the tiles leave out their helper line to fit a small phone
local fuseRow = true -- (petsTidy) false while no pet can fuse: the tiles keep no room for Fuse

-- The tile's room for Fuse: the button and the stack's gap above it, or nothing (petsTidy) while none can fuse.
local function fuseRoom(s: Sizes): number
	if fuseRow and not LiveFlags.isOn(FuseCheerRules.CALM_FLAG) then
		return fuseHeight(s)
	end
	return 2 -- a little room under the last line, as the Fuse row's gap gave
end

-- (switch petTileClear, issue 3873; Derek 2026-12-22: "fuse showing overtop of buffs") The height counted each perk
-- line but not the stack's gap above it, so on a pet with four of them the last lines ran under the Fuse button.
local STACK_GAP = 4 -- design px between a tile's lines
-- (petTileClear) True on a screen too short for the tallest tile. Every tile is as tall as the pet with the most
-- lines, so there Fuse sits right under its own pet's lines, in view, not at the foot of a tile a Legendary stretched.
local shortScreen = false

-- `fuse` (petRows): whether THIS tile keeps room for Fuse; left out, every tile does while any pet can fuse.
local function tileHeight(s: Sizes, twoLines: boolean?, also: number?, fuse: boolean?): number
	-- (petPerks) a line for each of the pet's other perks
	local gap = if LiveFlags.isOn(CrateViewRules.CLEAR_FLAG) then STACK_GAP else 0
	local alsoH = (also or 0) * (s.effect + 2 + gap)
	if LiveFlags.isOn("menuTidy") then
		-- (issue 4372) the rarity pill grows with the player's text size: with the largest text the Fuse pill sat on the
		-- last bonus
		alsoH += Kit.chipGrow()
	end
	local fuseH = fuseRoom(s)
	if fuse ~= nil then
		fuseH = if fuse and not LiveFlags.isOn(FuseCheerRules.CALM_FLAG) then fuseHeight(s) else 2
	end
	if breakdown() then
		-- (petBreakdown, issue 1249) two lines: with you, then with a helper
		local lines = if helperLine and not LiveFlags.isOn(ONE_LINE_FLAG) then 2 else 1
		return s.tileH - s.fuse + fuseH + lines * (s.effect + 2) + 4 + alsoH
	end
	-- with petLines, room for the line that says what the pet gives (issue 927), two lines when a pet's boost is over
	-- the helper cap ("+40% tips" then "+30% pay")
	local lines = if twoLines then 2 else 1
	local extra = if LiveFlags.isOn(CrateViewRules.LINES_FLAG)
		then lines * (s.effect + 2) + 4
		else 0
	return s.tileH - s.fuse + fuseH + extra + alsoH
end

-- (petsRead, issue 1461) True when a tile `cellW` wide cannot hold a pet's two lines in full at the text floor, so
-- every tile says them in fewer words ("+40% tips", "+30% helper"). All tiles change together, so the grid reads as
-- one list. BodyTextRules has the body font's own widths: the window's `measure` asks about the heading font.
local function shortLines(groups: { CrateViewRules.Group }, s: Sizes, cellW: number): boolean
	-- (issue 2711) the short words whenever the long ones would be cut with "...", petsRead or not: the small phone
	-- gate cut "+16% helper coins" in scenes without petsRead (PetsRoomy, CratesTidyPetsNoRow)
	if not breakdown() then
		return false
	end
	local size = math.max(s.effect, TEXT_FLOOR)
	for _, group in groups do
		local power = CrateViewRules.powerLines(group.kind, group.star)
		-- typed, not an if-expression: CI's checker cannot loop over the union of the two tables' types
		local lines: { string } =
			{ CrateViewRules.tileLines(CrateRules.boost(group.kind, group.star)) }
		if power then
			lines = { power }
		end
		for _, text in lines do
			if not BodyTextRules.fits(text, size, cellW - 8) then
				return true
			end
		end
	end
	return false
end

-- (fuseCalm) `fuse` as a gold button `side` px wide in `tile`'s top right corner. On a tile too narrow for both, the pet
-- in `pic` moves left, out from under it, as far as the tile goes.
local function drawFuseCorner(
	fuse: TextButton,
	tile: Frame,
	pic: Frame,
	side: number,
	cellW: number
)
	local beside = (cellW - pic.Size.X.Offset) / 2
	local left = math.min(side + FUSE_CORNER - beside, beside - FUSE_CORNER)
	if left > 0 then
		for _, piece in pic:GetChildren() do
			if piece:IsA("GuiObject") then
				local part = piece :: GuiObject
				part.Position = part.Position - UDim2.fromOffset(math.ceil(left), 0)
			end
		end
	end
	fuse.Parent = tile
	fuse.AnchorPoint = Vector2.new(1, 0)
	fuse.Position = UDim2.new(1, -FUSE_CORNER, 0, FUSE_CORNER)
	fuse.Size = UDim2.fromOffset(side, side)
	fuse.Text = ""
	local paint = fuse:FindFirstChildOfClass("UIGradient") :: UIGradient?
	if paint then
		paint.Color = ColorSequence.new(FUSE_GOLD_TOP, FUSE_GOLD_BOTTOM)
	end
	local round = fuse:FindFirstChildOfClass("UICorner") :: UICorner?
	if round then
		round.CornerRadius = UDim.new(0, 14)
	end
	local rim = fuse:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if rim then
		rim.Thickness = 3
	end
	local star = frame("Star", fuse)
	star.AnchorPoint = Vector2.new(0.5, 0)
	star.Position = UDim2.new(0.5, 0, 0, 3)
	local high = side - Kit.MIN_TEXT - 8 -- the star over "x3", which keeps its size at a bigger Roblox text size
	star.Size = UDim2.fromOffset(high, high)
	star.ZIndex = 6
	Icons.draw("Star", star)
	local three = Kit.outlined("Three", fuse)
	three.AnchorPoint = Vector2.new(0.5, 1)
	three.Position = UDim2.new(0.5, 0, 1, -4)
	three.AutomaticSize = Enum.AutomaticSize.None
	three.Size = UDim2.new(1, 0, 0, Kit.MIN_TEXT)
	three.TextSize = Kit.keepText(Kit.MIN_TEXT)
	Kit.keepSmall(three, Kit.MIN_TEXT)
	three.Text = "x3"
	three.ZIndex = 7
end

local function drawTile(
	group: CrateViewRules.Group,
	order: number,
	s: Sizes,
	container: Instance,
	cellW: number,
	fewWords: boolean,
	most: number -- the perk lines of the pet with the most, which the tile's height has room for
): Frame
	local tile = frame(`Pet{order}`, container)
	tile.LayoutOrder = order
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = Kit.WHITE
	Kit.corner(tile, UDim.new(0, 18))
	local edge = Kit.stroke(tile, 3)
	edge.Color = Kit.line()
	if group.canFuse and LiveFlags.isOn(FuseAllRules.FLAG) then
		edge.Color = FUSE_RIM -- (fuseAll) a pet that can fuse stands out in the list
		edge.Thickness = 4
	end
	-- the tile's words and pictures sit in their own stack, so the tap area over the tile is not laid out with them
	local body = frame("Stack", tile)
	body.Size = UDim2.fromScale(1, 1)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom =
		UDim.new(0, if LiveFlags.isOn(FIT_FLAG) then FIT_TOP else 8), UDim.new(0, 8)
	pad.Parent = body
	local stack = list(body, false, STACK_GAP)
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local pic = frame("Pic", body)
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(s.pic, s.pic)
	if LiveFlags.isOn(FIT_FLAG) then
		Portraits.drawPet(group.kind, group.rarity, pic)
	else
		Portraits.draw(group.kind, group.rarity, pic, true)
	end

	local name = words("Name", body, s.name)
	name.LayoutOrder = 2
	name.Size = UDim2.new(1, -8, 0, s.name + 2)
	name.Text = group.kind
	Kit.shrinkToFit(name, s.name)

	local line = frame("Line", body)
	line.LayoutOrder = 3
	line.Size = UDim2.new(1, 0, 0, s.chip)
	local lineList = list(line, true, 6)
	lineList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local chip = Kit.rarityChip(line, group.rarity, s.chip, 1, cellW - 8) -- never past the tile (issue 609)
	line.Size = UDim2.new(1, 0, 0, chip.Size.Y.Offset) -- (chipFit) the pill can be a little taller than s.chip
	if breakdown() then
		-- (petBreakdown, issue 1249) both things it does, in words, each line fitted to the tile
		local share = CrateRules.boost(group.kind, group.star)
		local mine, theirs = CrateViewRules.tileLines(share)
		if fewWords then
			mine, theirs = CrateViewRules.tileLinesShort(share)
		end
		local lines: { string } = if helperLine and not LiveFlags.isOn(ONE_LINE_FLAG)
			then { mine, theirs }
			else { mine }
		-- (crateKinds) a Garden or Royal pet does one thing wherever it sits: one line, its power
		local power, powerShort = CrateViewRules.powerLines(group.kind, group.star)
		if power and powerShort then
			lines = { if fewWords then powerShort else power }
		end
		for index, text in lines do
			local gives = words(if index == 1 then "Gives" else "GivesHelper", body, s.effect)
			gives.LayoutOrder = if index == 1 then 4 else 7 -- (petPerks) the other perks go between, at 5 and 6
			gives.FontFace = Kit.BODY_FACE
			gives.TextColor3 = if index == 1 then Kit.gain() else Kit.INK_SOFT
			gives.Size = UDim2.new(1, -8, 0, s.effect + 2)
			gives.Text = text
			Kit.shrinkToFit(gives, s.effect)
			bonusLine(gives, text, s.effect, cellW)
		end
	elseif LiveFlags.isOn(CrateViewRules.LINES_FLAG) then
		-- what it gives, true numbers at its stars: beside you your tips, beside a helper their pay (issue 927)
		local effect = words("Gives", body, s.effect)
		effect.LayoutOrder = 4
		effect.FontFace = Kit.BODY_FACE
		effect.TextColor3 = Kit.INK_SOFT
		local text, two = effectLines(group, s, cellW)
		effect.Size = UDim2.new(1, -8, 0, (if two then 2 else 1) * (s.effect + 2))
		effect.Text = text
		if two then
			effect.TextWrapped = true
		else
			Kit.shrinkToFit(effect, s.effect)
			bonusLine(effect, text, s.effect, cellW)
		end
	end
	local spare = 0 -- design px of the tile's height this pet's lines leave empty
	-- (petPerks, issue 1503) what it does beside you beyond tips, one perk a line under the tips line: "+10% rare"
	if breakdown() or LiveFlags.isOn(CrateViewRules.LINES_FLAG) then
		local also = CrateViewRules.alsoShort(group.kind, group.star, LiveFlags.isOn)
		spare = math.max(most - #also, 0) * (s.effect + 2 + STACK_GAP)
		for index, text in also do
			local line = words(`Also{index}`, body, s.effect)
			line.LayoutOrder = 4 + index
			line.FontFace = Kit.BODY_FACE
			line.TextColor3 = Kit.gain()
			line.Size = UDim2.new(1, -8, 0, s.effect + 2)
			line.Text = text
			Kit.shrinkToFit(line, s.effect)
			bonusLine(line, text, s.effect, cellW)
		end
	end
	-- the stars sit across the bottom of the picture, so a Legendary chip and three stars never crowd one line
	local starRow = frame("StarRow", pic)
	starRow.AnchorPoint = Vector2.new(0.5, 0.8)
	starRow.Position = UDim2.fromScale(0.5, 1)
	starRow.Size = UDim2.fromOffset(s.pic + 20, s.star)
	starRow.ZIndex = 3
	local starList = list(starRow, true, 0)
	starList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	if CrateViewRules.showStars(group.star, LiveFlags.isOn(CrateViewRules.SINGLES_FLAG)) then
		stars(starRow, group.star, s.star, 1)
	end

	-- the tap that puts this pet in the picked slot (or takes it off), under Fuse
	local tap = tapArea(tile, `Put {group.kind} with the picked slot`)
	local calm = LiveFlags.isOn(FuseCheerRules.CALM_FLAG)
	local fuseLow = group.canFuse and LiveFlags.isOn(TIDY_FLAG) and not calm
	if fuseLow then
		-- (petsTidy, issue 1816) Fuse sits at the tile's bottom edge and the tap stops above it, so the two never
		-- share a spot
		if not shortScreen then
			spare = 0
		elseif LiveFlags.isOn("tinyPhone") then
			-- (issue 4438) the empty room left Fuse standing on the pet's last line
			spare = math.max(0, spare - FUSE_GAP)
		end
		tap.Size = UDim2.new(1, 0, 1, -(fuseHeight(s) + FUSE_EDGE + 4 + spare))
	end
	tap.ZIndex = 2
	-- the stack draws over the tap so Fuse takes its own taps (bug hunt, issue 678: the tap, a later sibling at
	-- ZIndex 2, sat over the stack and a press on Fuse put the pet in the slot); its words and pictures are not
	-- buttons, so a press on them still reaches the tap
	body.ZIndex = 3
	tap.Activated:Connect(function()
		local id, slot = CrateViewRules.placeFor(group, picked, pets)
		if id then
			for _, listener in placeListeners do
				task.spawn(listener, id, slot)
			end
		end
	end)

	if group.canFuse then
		local fuse = Window.button("Fuse", "Fuse", body, SKY_TOP, SKY_BOTTOM)
		fuse.LayoutOrder = 9
		fuse.Size = UDim2.new(1, -20, 0, fuseHeight(s))
		if fuseLow then
			fuse.Parent = tile
			fuse.AnchorPoint = Vector2.new(0.5, 1)
			fuse.Position = UDim2.new(0.5, 0, 1, -FUSE_EDGE - spare)
		end
		fuse.TextSize = 22
		fuse.ZIndex = 5
		fuse:SetAttribute(
			"Says",
			`Fuse three {group.kind} into a star {group.star + 1} {group.kind}`
		)
		if calm then
			drawFuseCorner(fuse, tile, pic, fuseHeight(s), cellW)
		elseif LiveFlags.isOn(FUSE_SHOW_FLAG) then
			-- (fuseShow) gold, with the trade in pictures: "x3", an arrow and the star the pet gets
			local paint = fuse:FindFirstChildOfClass("UIGradient") :: UIGradient?
			if paint then
				paint.Color = ColorSequence.new(FUSE_GOLD_TOP, FUSE_GOLD_BOTTOM)
			end
			fuse.Text = ""
			local high = fuseHeight(s)
			local star = math.min(high - 12, 30)
			local say = "x3  >"
			local sayW = math.ceil(measure(say, 22)) + 4
			local row = frame("Trade", fuse)
			row.AnchorPoint = Vector2.new(0.5, 0.5)
			row.Position = UDim2.fromScale(0.5, 0.5)
			row.Size = UDim2.fromOffset(sayW + 6 + star, high - 6)
			row.ZIndex = 6
			local three = words("Three", row, 22)
			three.Size = UDim2.new(0, sayW, 1, 0)
			three.TextColor3 = Kit.INK
			three.Text = say
			three.ZIndex = 6
			local starBox = frame("Star", row)
			starBox.AnchorPoint = Vector2.new(1, 0.5)
			starBox.Position = UDim2.fromScale(1, 0.5)
			starBox.Size = UDim2.fromOffset(star, star)
			starBox.ZIndex = 6
			Icons.draw("Star", starBox)
			if LiveFlags.isOn(FUSE_SOFT_FLAG) then
				-- (fuseSoft, issue 1872, Derek 2026-12-06: "make the fuse button less big and more friendly of a ui
				-- not so aggressive") a small cream pill just round the trade, with a thinner edge; still a full tap
				if paint then
					-- (fuseAll) gold, so the button reads as one at a glance; still the small friendly pill
					paint.Color = if LiveFlags.isOn(FuseAllRules.FLAG)
						then ColorSequence.new(FUSE_GOLD_TOP, FUSE_GOLD_BOTTOM)
						else ColorSequence.new(FUSE_SOFT_TOP, FUSE_SOFT_BOTTOM)
				end
				fuse.Size = UDim2.fromOffset(sayW + 6 + star + 28, high)
				local round = fuse:FindFirstChildOfClass("UICorner") :: UICorner?
				if round then
					round.CornerRadius = UDim.new(0.5, 0)
				end
				local rim = fuse:FindFirstChildOfClass("UIStroke") :: UIStroke?
				if rim then
					rim.Thickness = 3
				end
			end
		end
		fuse.Activated:Connect(function()
			local ids = CrateViewRules.fuseIds(group)
			if ids and LiveFlags.isOn(FuseSlotRules.FLAG) then
				-- (fuseSlots) spare twins are used up before one beside you or a helper
				ids = FuseSlotRules.pick(group.ids, pets, away) or ids
			end
			if ids then
				for _, listener in fuseListeners do
					task.spawn(listener, ids)
				end
			end
		end)
	end

	-- how many, top right; a tick top left when one of them is in a slot
	if group.count > 1 then
		local count = words("Count", pic, 20)
		count.AnchorPoint = Vector2.new(0, 0)
		count.Position = if calm and group.canFuse
			then UDim2.new(1, 0, 1, -22) -- under the button
			else UDim2.new(1, 0, 0, -4)
		count.AutomaticSize = Enum.AutomaticSize.X
		count.Size = UDim2.fromOffset(0, 26)
		count.BackgroundTransparency = 0
		count.BackgroundColor3 = Kit.WHITE
		count.ZIndex = 3
		count.Text = ` x{group.count} `
		Kit.corner(count, UDim.new(0, 10))
		Kit.stroke(count, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	if #group.slots > 0 then
		local tick = frame("InSlot", pic)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.fromScale(0.05, 0.1)
		tick.Size = UDim2.fromOffset(30, 30)
		tick.ZIndex = 3
		Icons.draw("Check", tick)
	end
	-- (hotelPets) "Zzz" while one of them is asleep in the Cat Hotel: it cannot go to a slot or be fused until it is
	-- collected, and the mark says why before a tap does. Issue 2398: a small plate on the picture's top left corner,
	-- mostly off the picture (under the slot tick when there is one), so it never hides the cat's face
	local asleep = countIn(group, away)
	if asleep > 0 then
		-- (textSizeFit, issue 2982) the plate keeps its size at a bigger Roblox text size, so it never hides more of the cat
		local zzz = words("Asleep", pic, Kit.keepText(18))
		Kit.keepSmall(zzz, 18) -- (bigTextTrue, issue 4673)
		zzz.AnchorPoint = Vector2.new(if #group.slots > 0 then 1 else 0.5, 0.5)
		-- beside a slot tick it hangs under the tick, off the picture the same way (issue 3861: right of the tick it hid a
		-- third of the cat)
		local small = s.pic < ZZZ_SMALL_PIC and LiveFlags.isOn(CrateViewRules.CLEAR_FLAG)
		zzz.Position = if #group.slots > 0
			then UDim2.new(0, ZZZ_SLOT, 0.1, 15 + ZZZ_DOWN)
			else UDim2.fromOffset(if small then ZZZ_LEFT_SMALL else ZZZ_LEFT, ZZZ_DOWN)
		zzz.AutomaticSize = Enum.AutomaticSize.X
		zzz.Size = UDim2.fromOffset(0, 24)
		zzz.BackgroundTransparency = 0
		zzz.BackgroundColor3 = ASLEEP
		zzz.ZIndex = 3
		-- (issue 3861) a pet out on an expedition is not asleep: its plate says Out
		local word = if countIn(group, outOn) > 0 then "Out" else "Zzz"
		zzz.Text = if asleep > 1 then ` {word} x{asleep} ` else ` {word} `
		Kit.corner(zzz, UDim.new(0, 10))
		Kit.stroke(zzz, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	if PetBright.on() then
		PetBright.tile(tile, group.rarity, group.canFuse)
	end
	return tile
end

local function drawSlot(
	row: CrateViewRules.SlotRow,
	order: number,
	s: Sizes,
	container: GuiObject,
	rowW: number
): Frame
	local card = frame(`Slot{order}`, container)
	card.LayoutOrder = order
	card.Size = UDim2.new(1, 0, 0, s.slotH)
	card.BackgroundTransparency = if row.locked then 0.45 else 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 18))
	local mineNow = row.slot == picked or row.slot2 == picked
	local edge = Kit.stroke(card, if mineNow then 4 else 3)
	edge.Color = if mineNow and not row.locked then PICKED else Kit.line()
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = card

	local who = frame("Who", card)
	who.AnchorPoint = Vector2.new(0, 0.5)
	who.Position = UDim2.fromScale(0, 0.5)
	who.Size = UDim2.fromOffset(s.who, s.who)
	who.BackgroundTransparency = 0
	who.BackgroundColor3 = SLOT_FILL
	Kit.corner(who, UDim.new(0.5, 0))
	Kit.stroke(who, 3)
	local whoIcon = frame("Icon", who)
	whoIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	whoIcon.Position = UDim2.fromScale(0.5, 0.5)
	whoIcon.Size = UDim2.fromScale(0.7, 0.7)
	-- (switch petFaces, issue 1996, Derek 2026-12-07: "in pets the helpers all look the same for symbol/icon but
	-- should be different") a helper's row shows that helper's own face, as the Helpers window does
	-- (helperLooks, issue 2329) in the look and smock the server sent back, as in Helpers (UI/HelperFace)
	local own = if row.helper then `Staff{row.helper}` else nil
	if
		own
		and row.helper
		and not row.locked
		and Icons.IMAGES[own]
		and LiveFlags.isOn(FACES_FLAG)
	then
		whoIcon.Size = UDim2.fromScale(0.86, 0.86)
		local shown = HelperFace.shown(row.helper)
		local face, disc = HelperFace.draw(shown.look, shown.smock, whoIcon)
		if disc then
			who.BackgroundColor3 = disc
		end
		if face == "model" then
			whoIcon.Size = UDim2.fromScale(1, 1)
		end
		for _, piece in whoIcon:GetDescendants() do
			if piece:IsA("ImageLabel") and piece:FindFirstChildOfClass("UICorner") == nil then
				Kit.corner(piece, UDim.new(0.5, 0)) -- the square picture stays inside the ring
			end
		end
	elseif
		row.helper == nil
		and LiveFlags.isOn(YOU_FACE_FLAG)
		and Players.LocalPlayer ~= nil
		and Players.LocalPlayer.UserId > 0
	then
		-- (youFace, issue 3793; Derek 2026-12-21: "in the "you" icon put the players character") the player's own
		-- Roblox headshot fills the You circle; a test player with no real id keeps the paw
		whoIcon.Size = UDim2.fromScale(1, 1)
		local face = Instance.new("ImageLabel")
		face.Name = "Face"
		face.BackgroundTransparency = 1
		face.Size = UDim2.fromScale(1, 1)
		face.Image = `rbxthumb://type=AvatarHeadShot&id={Players.LocalPlayer.UserId}&w=150&h=150`
		face.ScaleType = Enum.ScaleType.Crop
		Kit.corner(face, UDim.new(0.5, 0))
		face.Parent = whoIcon
	else
		Icons.draw(
			if row.locked then "Lock" elseif row.helper then "Helper" else PawLess.icon("pet"),
			whoIcon
		)
	end

	local text = frame("Text", card)
	text.Position = UDim2.fromOffset(s.who + 12, 0)
	text.Size = UDim2.new(1, -(2 * s.who + 24), 1, 0)
	local textList = list(text, false, 0)
	textList.VerticalAlignment = Enum.VerticalAlignment.Center
	local t = words("Who", text, 22)
	t.LayoutOrder = 1
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Size = UDim2.new(1, 0, 0, 26)
	local helper = row.helper
	t.Text = if helper then names[helper] or row.who else row.who
	if helper and renamable and not row.locked then
		-- the helper's round picture is the Rename button, with a pencil on it (issue 487); over the card's own tap
		who.ZIndex = 5 -- the card's own tap is a later sibling
		local tap = tapArea(who, `Rename {t.Text}`)
		tap.Activated:Connect(function()
			for _, listener in renameListeners do
				task.spawn(listener, helper)
			end
		end)
		local pencil = frame("Pencil", who)
		pencil.AnchorPoint = Vector2.new(0.5, 0.5)
		pencil.Position = UDim2.fromScale(0.86, 0.86)
		pencil.Size = UDim2.fromOffset(s.pencil, s.pencil)
		pencil.BackgroundTransparency = 0
		pencil.BackgroundColor3 = Kit.WHITE
		pencil.ZIndex = 4
		Kit.corner(pencil, UDim.new(0.5, 0))
		Kit.stroke(pencil, 2)
		Icons.draw("Pencil", pencil)
	end

	-- the pet in the slot; with the Second pet slot pass a second box beside it. Each box picks its own slot.
	local function petBox(name: string, slot: string, pet: CrateRules.Pet?, right: number)
		local box = frame(name, card)
		-- (chipFit, issue 1586) over the card's own tap (ZIndex 4), so a tap on the pet box reaches the box's own
		box.ZIndex = if LiveFlags.isOn(Kit.CHIP_FIT_FLAG) then 5 else box.ZIndex
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -right, 0.5, 0)
		box.Size = UDim2.fromOffset(s.who, s.who)
		box.BackgroundTransparency = 0
		box.BackgroundColor3 = Kit.WHITE
		Kit.corner(box, UDim.new(0, 16))
		local boxEdge = Kit.stroke(box, if slot == picked and not row.locked then 4 else 3)
		boxEdge.Color = if slot == picked and not row.locked
			then PICKED
			elseif pet then Kit.INK
			else Kit.INK_SOFT
		if pet then
			local rarity = CrateRules.rarityOf(pet.kind) or "Common"
			local tile = if LiveFlags.isOn(FIT_FLAG)
				then Portraits.drawPet(pet.kind, rarity, box)
				else Portraits.draw(pet.kind, rarity, box, true)
			if LiveFlags.isOn(CrateViewRules.SLOT_PICS_FLAG) then
				box.BackgroundColor3 = tile.BackgroundColor3 -- the whole square in the rarity's colour
			end
		else
			local icon = frame("Icon", box)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.Size = UDim2.fromScale(0.6, 0.6)
			Icons.draw(if row.locked then "Lock" else PawLess.icon("pet"), icon, true)
			if not row.locked then
				Kit.plusBadge(box)
			end
		end
		if slot == picked and not row.locked and PetBright.on() then
			PetBright.box(boxEdge)
		end
		return box
	end
	local slot2 = if row.locked then nil else row.slot2 -- a locked helper shows one box, so its line has room
	local boxes = if slot2 then 2 else 1
	text.Size = UDim2.new(1, -(s.who + 12 + boxes * s.who + (boxes - 1) * 8 + 12), 1, 0)
	-- the helper's line takes a second row when one row is too narrow, before it ever shrinks or ends in "..." (#838)
	local d = soft("Says", text, s.say)
	d.LayoutOrder = 2
	d.TextXAlignment = Enum.TextXAlignment.Left
	local say = DeviceWords.say(PlainWordsRules.now(row.say)) -- (deviceWords) "Empty. Tap here, then tap a pet"
	d.Text = say
	local textW = rowW - 20 - (s.who + 12 + boxes * s.who + (boxes - 1) * 8 + 12)
	if
		row.pet == nil
		and boxes == 2
		and LiveFlags.isOn("menuTidy")
		and measure(say, s.say) > 1.7 * textW
	then
		-- (menuTidy, issue 4372) beside two boxes on a small phone the sentence needs three rows: it was cut off and ran
		-- into the name. The plus on each empty box already says to tap it.
		say = string.match(say, "^Empty") or say
		d.Text = say
	end
	if row.pet and row.pet2 and boxes == 2 then
		-- (issue 4861) beside two boxes on a small phone "Clover +5%, Angler +18%" needs three rows and lost "+18%": the
		-- numbers alone there, since the boxes show whose they are
		local tall = TextService:GetTextSize(say, s.say, Kit.FONT, Vector2.new(textW, 1000)).Y
		if tall > 2.5 * s.say then
			for _, pet in { row.pet, row.pet2 } do
				say = string.gsub(say, `{pet.kind} %+`, "+", 1)
			end
			d.Text = say
		end
	end
	-- (bonusPics) a line with two pets' bonuses ("+20% tips, +10% rare") gets no picture, as in the crate's list,
	-- since one picture would speak for only the first half
	local picSay = if string.find(say, ",", 1, true) then "" else say
	local twoRows = measure(say, s.say) + BonusPic.room(picSay, s.say) > textW -- the picture's room too
	-- (chipFit, issue 1586) a helper name too long for the line ("Captain Bubbles" on a small phone) shows its first
	-- word, never "..."; the Rename card still shows the whole name
	if LiveFlags.isOn(Kit.CHIP_FIT_FLAG) and measure(t.Text, 22) > textW then
		t.Text = string.match(t.Text, "^%S+") or t.Text
	end
	d.Size = UDim2.new(1, 0, 0, if twoRows then 2 * s.say + 6 else s.say + 4)
	Kit.shrinkToFit(d, s.say)
	BonusPic.decorate(d, picSay, s.say)
	-- (slotPics) pictures with a number in place of the sentence
	local bits: { CrateViewRules.SlotBit } = if LiveFlags.isOn(CrateViewRules.SLOT_PICS_FLAG)
			and not row.locked
		then CrateViewRules.slotBits(row.slot, row.pet, row.pet2, LiveFlags.isOn)
		else {}
	if #bits > 0 then
		local old = d:FindFirstChild("BonusPic")
		if old then
			old:Destroy()
		end
		local oldPad = d:FindFirstChildOfClass("UIPadding")
		if oldPad then
			oldPad:Destroy()
		end
		d.Text = ""
		d.TextWrapped = false
		local side = s.say + 4
		local lineH = side + 4
		-- too wide for one line: the numbers alone, since each picture already says which bonus it is
		local need = -12
		for _, bit in bits do
			need += side + 4 + math.ceil(measure(bit.text, s.say)) + 2 + 12
		end
		local numbersOnly = need > textW
		local gap = 12
		if numbersOnly then
			side, gap = s.say, 6 -- and closer together, so three bonuses still share a phone's one line
		end
		-- one line always: a row has no room for two under the name. Bonuses that still do not fit are counted
		-- at the end ("+2"), and the tile of the pet and the line over the slots say them all
		local moreW = math.ceil(measure("+9", s.say)) + 4
		local x = 0
		for index, bit in bits do
			local bitText = if numbersOnly
				then string.match(bit.text, "^%S+") or bit.text
				else bit.text
			local sayW = math.ceil(measure(bitText, s.say)) + 2
			local wide = side + 4 + sayW
			local left = #bits - index
			if index > 1 and x + wide + (if left > 0 then moreW else 0) > textW then
				local more = words("More", d, s.say)
				more.Position = UDim2.fromOffset(x, 0)
				more.Size = UDim2.fromOffset(moreW, lineH)
				more.TextColor3 = Kit.INK_SOFT
				Kit.keepSmall(more, math.max(s.say, Kit.MIN_TEXT)) -- (bigTextTrue)
				more.Text = `+{left + 1}`
				break
			end
			local holder = frame(`Bit{index}`, d)
			holder.Position = UDim2.fromOffset(x, 0)
			holder.Size = UDim2.fromOffset(wide, lineH)
			local pic = frame("Pic", holder)
			pic.AnchorPoint = Vector2.new(0, 0.5)
			pic.Position = UDim2.fromScale(0, 0.5)
			pic.Size = UDim2.fromOffset(side, side)
			Icons.draw(bit.icon, pic)
			local amount = words("Amount", holder, s.say)
			amount.AnchorPoint = Vector2.new(0, 0.5)
			amount.Position = UDim2.new(0, side + 4, 0.5, 0)
			amount.Size = UDim2.fromOffset(sayW, lineH)
			amount.TextColor3 = Kit.gain()
			Kit.keepSmall(amount, math.max(s.say, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) in the box measured for it
			amount.Text = bitText
			x += wide + gap
		end
		d.Size = UDim2.new(1, 0, 0, lineH)
	end
	if PetBright.on() then
		PetBright.slot(card, row.locked, mineNow)
	end
	local mine = if row.helper then `{t.Text}'s` else "your"
	if not row.locked then
		-- made before the boxes, so a box's own tap (a later sibling's child) sits over it
		local tap = tapArea(card, `Pick {mine} pet slot`)
		slotTaps[row.slot] = tap
		tap.Activated:Connect(function()
			picked = row.slot
			PetsWindow.redraw()
		end)
	end
	local first = petBox("PetIn", row.slot, row.pet, if slot2 then s.who + 8 else 0)
	local second: Frame? = if slot2 then petBox("PetIn2", slot2, row.pet2, 0) else nil

	if not row.locked then
		if second and slot2 then
			-- the second box takes its own taps, over the card's
			local tap2 = tapArea(second, `Pick {mine} second pet slot`)
			tap2.ZIndex = if LiveFlags.isOn(Kit.CHIP_FIT_FLAG) then 6 else 4
			tap2.Activated:Connect(function()
				picked = slot2
				PetsWindow.redraw()
			end)
			local tap1 = tapArea(first, `Pick {mine} pet slot`)
			slotTaps[row.slot] = tap1
			tap1.ZIndex = if LiveFlags.isOn(Kit.CHIP_FIT_FLAG) then 6 else 4
			tap1.Activated:Connect(function()
				picked = row.slot
				PetsWindow.redraw()
			end)
		end
	end
	return card
end

-- (petsQuick, issue 3352) A pet tile is kept between redraws and drawn again only when something it shows changed:
-- its portrait and words are the costly part of opening the window. `tileCache` holds each tile by its group, with the
-- signature of what it was drawn from.
local PETS_QUICK_FLAG = "petsQuick"
-- (switch petsFill, issue 3706; live bug hunt 2026-12-20: "The Pets tab has a big empty middle") with few pets the
-- grid's one row sat spread into the middle of a tall list. With the switch on the rows start at the top, and the room
-- left in the list's view is laid with soft empty slots, each a faint paw: places for more pets, from the picture alone.
-- They are only pictures (no tap, never selected by a gamepad) and never make the list scroll.
local PETS_FILL_FLAG = "petsFill"
local EMPTY_SLOT = "EmptySlot"
local EMPTY_FILL = Color3.fromHex("FFF7FA")
local EMPTY_EDGE = Color3.fromHex("F2C9D8")

-- (petsFill) One empty slot in `scroll`, after every tile: a soft card with a faint paw. `corner` is its radius.
local function emptySlot(scroll: ScrollingFrame, index: number, corner: number): Frame
	local slot = Instance.new("Frame")
	slot.Name = EMPTY_SLOT
	slot.LayoutOrder = 100000 + index -- after every tile
	slot.BackgroundTransparency = 1
	slot.Selectable = false
	-- (issue 3856) the drawn card sits inside its cell by its outline: the window can take a few px off the list
	-- after this, which left the last row flush with the list's edge and its outline cut
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.Position = UDim2.fromOffset(2, 2)
	card.Size = UDim2.new(1, -4, 1, -4)
	card.BackgroundColor3 = EMPTY_FILL
	card.BackgroundTransparency = 0.2
	card.Selectable = false
	Kit.corner(card, UDim.new(0, corner))
	local edge = Kit.stroke(card, 2)
	edge.Color = EMPTY_EDGE
	if PetBright.on() then
		PetBright.empty(card, edge)
	end
	local paw = frame("Paw", card)
	paw.AnchorPoint = Vector2.new(0.5, 0.5)
	paw.Position = UDim2.fromScale(0.5, 0.5)
	paw.Size = UDim2.fromScale(0.4, 0.4)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = paw
	Icons.draw(PawLess.icon("pet"), paw, true)
	card.Parent = slot
	slot.Parent = scroll
	return slot
end

local function clearSlots(scroll: ScrollingFrame)
	for _, child in scroll:GetChildren() do
		if child.Name == EMPTY_SLOT then
			child:Destroy()
		end
	end
end

-- (petsFill) Lays the empty slots in what is left of `scroll`'s view under `count` pet tiles, in `cols` columns.
local function fillSlots(
	scroll: ScrollingFrame,
	grid: UIGridLayout,
	count: number,
	cols: number,
	on: boolean
)
	clearSlots(scroll)
	if not on or count <= 0 or cols <= 0 then
		return
	end
	local tileH, gap = grid.CellSize.Y.Offset, grid.CellPadding.Y.Offset
	local pad = scroll:FindFirstChildOfClass("UIPadding") :: UIPadding?
	local inside = scroll.Size.Y.Offset
		- (if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0)
	local rows =
		math.max(math.floor((inside + gap) / math.max(tileH + gap, 1)), math.ceil(count / cols))
	local corner = math.max(8, math.floor(tileH / 10))
	for index = count + 1, rows * cols do
		emptySlot(scroll, index, corner)
	end
end

-- (petRows) The empty rows follow the pets list: the window's placement trims or grows that list after a redraw, and
-- rows that end at its foot would then run under its view or leave a band. `lay` lays them again for the list's
-- height now (nil with the switch off or no empty slots); `on` is the list's Size signal, hooked to `of`.
local rowsFollow: { lay: (() -> ())?, on: RBXScriptConnection?, of: ScrollingFrame? } = {}

-- (petRows, issue 3895) The same under rows of their own heights, which no grid lays: the last row's free places are
-- as tall as that row, and the rows of empty slots under it (`blank` px tall by themselves) share what the view has
-- left, down to its foot (PetRowsRules.spare). Returns what lays those rows for the list's height now: called once
-- here, and again whenever that height changes (it moves the slots it has, and makes new ones only when the number
-- of rows changes).
local function fillRows(
	scroll: ScrollingFrame,
	rows: { PetRowsRules.Row },
	total: number,
	cols: number,
	cellW: number,
	gap: number,
	blank: number,
	on: boolean
): (() -> ())?
	clearSlots(scroll)
	local last = rows[#rows]
	if not on or last == nil or cols <= 0 then
		return nil
	end
	local corner = math.max(8, math.floor(blank / 10))
	local index = last.to
	for col = last.to - last.from + 1, cols - 1 do
		index += 1
		local slot = emptySlot(scroll, index, corner)
		slot.Position = UDim2.fromOffset(col * (cellW + gap), last.top)
		slot.Size = UDim2.fromOffset(cellW, last.height)
	end
	local spare: { Frame } = {}
	local laid, laidHigh = -1, -1
	local function lay()
		local pad = scroll:FindFirstChildOfClass("UIPadding") :: UIPadding?
		local inside = scroll.Size.Y.Offset
			- (if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0)
		local more, high = PetRowsRules.spare(total, inside, blank, gap)
		if more == laid and high == laidHigh then
			return
		end
		if more ~= laid then
			for _, slot in spare do
				slot:Destroy()
			end
			table.clear(spare)
			for place = 1, more * cols do
				spare[place] = emptySlot(scroll, index + place, corner)
			end
		end
		laid, laidHigh = more, high
		for place, slot in spare do
			local row, col = (place - 1) // cols, (place - 1) % cols
			slot.Position = UDim2.fromOffset(col * (cellW + gap), total + gap + row * (high + gap))
			slot.Size = UDim2.fromOffset(cellW, high)
		end
	end
	lay()
	return lay
end

-- (petStacks, issue 4053) The same under columns of tiles of their own heights (`feet`: each column's foot, 0 with no
-- tile): each column's empty slots run from its last tile down to the foot of the list's view, or of the tallest
-- column where the list scrolls or ends near that foot, so the columns end on one line with no blank band under one
-- (PetRowsRules.stackView, stackSpare). Returns what lays them again for the list's height now, as fillRows does.
local function fillStacks(
	scroll: ScrollingFrame,
	feet: { number },
	cellW: number,
	gap: number,
	blank: number,
	on: boolean
): (() -> ())?
	clearSlots(scroll)
	if not on or #feet == 0 then
		return nil
	end
	local corner = math.max(8, math.floor(blank / 10))
	local slots: { { Frame } } = {}
	local laid: { string } = {}
	local function lay()
		local pad = scroll:FindFirstChildOfClass("UIPadding") :: UIPadding?
		local inside = scroll.Size.Y.Offset
			- (if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0)
		local view = PetRowsRules.stackView(feet, inside, blank, gap)
		for col, foot in feet do
			local more, high, top = PetRowsRules.stackSpare(foot, view, blank, gap)
			local key = `{more}:{high}`
			if laid[col] ~= key then
				laid[col] = key
				local mine: { Frame } = slots[col] or {} -- typed: CI's checker cannot loop over the union
				slots[col] = mine
				while #mine > more do
					local gone = table.remove(mine)
					if gone then
						gone:Destroy()
					end
				end
				while #mine < more do
					table.insert(mine, emptySlot(scroll, col * 1000 + #mine + 1, corner))
				end
				for place, slot in mine do
					slot.Position = UDim2.fromOffset(
						(col - 1) * (cellW + gap),
						top + (place - 1) * (high + gap)
					)
					slot.Size = UDim2.fromOffset(cellW, high)
				end
			end
		end
	end
	lay()
	return lay
end

-- (petEven) A tile drawn for the height its pets need stands `extra` px taller, its share of the list's height: the
-- picture grows into that as far as the tile's width lets it (petFit's room at its sides), and the picture, name and
-- lines move down by half of what is left, so they stand in the tile's middle and not over one blank area. The
-- tile's own sizes are kept as attributes, since the list's height can change again.
local function evenInside(tile: GuiObject, cellW: number, extra: number)
	local body = tile:FindFirstChild("Stack")
	local pad = if body then body:FindFirstChildOfClass("UIPadding") :: UIPadding? else nil
	local found = if body then body:FindFirstChild("Pic") else nil
	if pad == nil or found == nil or not found:IsA("GuiObject") then
		return
	end
	local pic = found :: GuiObject
	local picOwn = tile:GetAttribute("EvenPic")
	local padOwn = tile:GetAttribute("EvenPad")
	local basePic: number = if typeof(picOwn) == "number" then picOwn else pic.Size.Y.Offset
	local basePad: number = if typeof(padOwn) == "number" then padOwn else pad.PaddingTop.Offset
	tile:SetAttribute("EvenPic", basePic)
	tile:SetAttribute("EvenPad", basePad)
	local grow = math.floor(math.clamp(cellW - 2 * FIT_SIDE - basePic, 0, math.max(extra, 0)))
	pic.Size = UDim2.fromOffset(basePic + grow, basePic + grow)
	pad.PaddingTop = UDim.new(0, basePad + math.floor(math.max(extra - grow, 0) / 2))
	PetBright.aim(tile)
end

-- (petEven, issue 4146; Derek 2026-12-23: "make them all same size of box") Every box of the list one size, filled or
-- empty, in level rows: `count` tiles that need `need` px each, and whole rows of them share the list's height
-- (PetEvenRules.rows), the places past the last pet taken by empty boxes of that same size (`on`: petsFill). Returns
-- what lays the boxes again for the list's height now, as fillRows does: the tiles are sized here too, since their
-- height follows the list's.
local function fillEven(
	scroll: ScrollingFrame,
	count: number,
	cols: number,
	cellW: number,
	gap: number,
	need: number,
	on: boolean
): (() -> ())?
	clearSlots(scroll)
	if count <= 0 or cols <= 0 then
		return nil
	end
	local corner = math.max(8, math.floor(need / 10))
	local spare: { Frame } = {}
	local laidRows, laidHigh = -1, -1
	local function lay()
		local pad = scroll:FindFirstChildOfClass("UIPadding") :: UIPadding?
		local inside = scroll.Size.Y.Offset
			- (if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0)
		local rows, high = PetEvenRules.rows(count, cols, need, inside, gap)
		if rows == laidRows and high == laidHigh then
			return
		end
		laidRows, laidHigh = rows, high
		local more = if on then math.max(rows * cols - count, 0) else 0
		while #spare > more do
			local gone = table.remove(spare)
			if gone then
				gone:Destroy()
			end
		end
		while #spare < more do
			table.insert(spare, emptySlot(scroll, count + #spare + 1, corner))
		end
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") and child.Name ~= EMPTY_SLOT then
				local tile = child :: GuiObject
				local row, col = PetRowsRules.cell(tile.LayoutOrder, cols)
				tile.Position =
					UDim2.fromOffset(col * (cellW + gap), PetEvenRules.top(row, high, gap))
				tile.Size = UDim2.fromOffset(cellW, high)
				evenInside(tile, cellW, high - need)
			end
		end
		for place, slot in spare do
			local row, col = PetRowsRules.cell(count + place, cols)
			slot.Position = UDim2.fromOffset(col * (cellW + gap), PetEvenRules.top(row, high, gap))
			slot.Size = UDim2.fromOffset(cellW, high)
		end
	end
	lay()
	return lay
end

-- (slotsClose, issue 4146; Derek 2026-12-23: "bars on right for pet slots should not have so much white space gaps
-- invbetween") The slot bars grow into a list `tall` design px high, close together from the top: each bar wears a
-- UIScale and gives up as much width, so it stays as wide as the list. Only set heights are read, as in followSlots.
local function growBars(tall: number)
	local b = bars
	if b == nil then
		return
	end
	local grow = PetEvenRules.barGrow(tall - 8, b.count, b.rowH, b.gap, b.most)
	for _, child in b.list:GetChildren() do
		if child:IsA("GuiObject") then
			local bar = child :: GuiObject
			local scale = bar:FindFirstChild(BAR_GROW) :: UIScale?
			-- the bar's own outline keeps its thickness: grown with the bar, a picked bar's ran past the list's
			-- 4 px of padding and was cut at the list's edge
			local edge = bar:FindFirstChildOfClass("UIStroke") :: UIStroke?
			local own = bar:GetAttribute(BAR_EDGE)
			local thick: number? = if typeof(own) == "number" then own else nil
			if grow <= 1 then
				if scale then
					scale:Destroy()
					bar.Size = UDim2.new(1, 0, 0, b.rowH)
					if edge and thick then
						edge.Thickness = thick
					end
				end
			elseif scale == nil or math.abs(scale.Scale - grow) > 0.001 then
				local made: UIScale = scale or Instance.new("UIScale")
				made.Name = BAR_GROW
				made.Scale = grow
				made.Parent = bar
				bar.Size = UDim2.new(1 / grow, 0, 0, b.rowH)
				if edge then
					local base = thick or edge.Thickness
					bar:SetAttribute(BAR_EDGE, base)
					edge.Thickness = base / grow
				end
			end
		end
	end
end

local tileCache: { [string]: { tile: Frame, sig: string } } = {}

local function tileSig(group: CrateViewRules.Group, ctx: string): string
	return `{ctx}|{group.kind}|{group.rarity}|{group.star}|{group.count}|{group.canFuse}|{table.concat(
		group.ids,
		","
	)}|{table.concat(group.slots, ",")}|{countIn(group, away)}|{countIn(group, outOn)}`
end

-- (petBright, issue 5170) A slot's bar is kept between redraws as a pet's tile is, by its place in the list, and drawn
-- again only when something it shows changed: in the bright look a bar is more pieces, and every new pet drew all of them.
local barCache: { [number]: { bar: Frame, sig: string } } = {}

local function barSig(row: CrateViewRules.SlotRow, s: Sizes, rowW: number): string
	local shown = if row.helper then HelperFace.shown(row.helper) else nil
	local parts: { string } = {
		row.slot,
		row.slot2 or "",
		row.who,
		row.helper or "",
		if row.helper then names[row.helper] or "" else "",
		if shown then `{shown.look}:{shown.smock}` else "",
		tostring(row.locked),
		if row.pet then `{row.pet.kind}:{row.pet.star}` else "",
		if row.pet2 then `{row.pet2.kind}:{row.pet2.star}` else "",
		DeviceWords.say(PlainWordsRules.now(row.say)),
		if row.slot == picked then "1" elseif row.slot2 == picked then "2" else "",
		tostring(renamable),
		tostring(s.who),
		tostring(s.slotH),
		tostring(s.pencil),
		tostring(s.say),
		tostring(rowW),
		tostring((Kit.screenScale())),
		tostring(Kit.keepText(18)),
		tostring(Kit.gain()),
		tostring(Kit.line()),
		PawLess.icon("pet"),
	}
	for _, bit in CrateViewRules.slotBits(row.slot, row.pet, row.pet2, LiveFlags.isOn) do
		table.insert(parts, `{bit.icon} {bit.text}`)
	end
	for _, flag in
		{
			FACES_FLAG,
			YOU_FACE_FLAG,
			FIT_FLAG,
			Kit.CHIP_FIT_FLAG,
			CrateViewRules.SLOT_PICS_FLAG,
			"menuTidy",
			"helperModelFaces",
			"bonusPics",
			"epicLilac",
		}
	do
		table.insert(parts, tostring(LiveFlags.isOn(flag)))
	end
	return table.concat(parts, "|")
end

local function clear(container: Instance, keep: { [Instance]: boolean }?)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") and not (keep and keep[child]) then
			child:Destroy()
		end
	end
end

-- (slotsFill) The slot list ends where the pets list does: as the window drew that one, or as the window's placement
-- trimmed or grew it since (UI/Window changes the pets list alone; the slot list is marked Window.FOLLOWS_ATTR). Never
-- under one row, never over its own rows and their share of the fill. Only set heights are read, never a size on the
-- screen, so it is the same on every frame of the window's pop (issue 3868).
local function followSlots()
	local p, f = parts, follow
	if p == nil or f == nil then
		return
	end
	local column = f.leftOwn + p.scroll.Size.Y.Offset
	local tall = math.max(f.least, math.min(f.most, column - f.rightOwn))
	if math.abs(p.slots.Size.Y.Offset - tall) > 0.01 then
		p.slots.Size = UDim2.new(1, 0, 0, tall)
	end
	local scrolls = f.rows > tall
	if p.slots.ScrollingEnabled ~= scrolls then
		p.slots.ScrollingEnabled = scrolls
	end
	growBars(tall) -- (slotsClose) the bars take the room, not the gaps between them
	if RoomFill.on() then
		-- with rows out of sight the rows keep their own gaps: a share spread over a list that stood taller a pass
		-- before (a fill since taken back, the pets list not trimmed yet) is taken back with it, not a frame later,
		-- when the last row in view was still pushed out of it (the gate's loadsin, two pictures late)
		RoomFill.spread(p.slots, nil, scrolls or bars ~= nil)
	end
end

-- (fuseCheer) Hands the tile of the pet the last fuse made to UI/FuseCheer: the list stands at it and it wears the
-- gold ring. Nothing once the ring is off, or while the list does not hold the pet yet.
local function markFused()
	local p, pet = parts, FuseCheer.marked()
	if p == nil or pet == nil then
		return
	end
	for index, group in drawnGroups do
		if group.kind == pet.kind and group.star == pet.star then
			local tile = p.scroll:FindFirstChild(`Pet{index}`)
			if tile and tile:IsA("GuiObject") then
				FuseCheer.mark(p.scroll, tile :: GuiObject)
			end
			return
		end
	end
end

-- (crateBeside, issue 4071) With the crates card beside Fuse all the pets list is one whole tile at least, and a short
-- phone's room is only a little taller than that. A fill drawn for more room (a spare measured while the window held
-- less: no pets yet, crates held) was trimmed off again by the window's placement and still counted as drawn, so the
-- window read its card as that much shorter than it stands: the spare never came down, and each later open hung the
-- card for less than it holds, took the fill away and drew it back a frame later (the list 274 then 285 px on a
-- notch phone, PetsSlotsFillPop after PetsCrateEdge). So the window is told what stands of the fill once placement
-- trimmed the list: never more than the redraw drew, and only set heights are read (issue 3868).
local function keepFill()
	local p, base = parts, besideKeep.base
	if p == nil or base == nil then
		return
	end
	local stands = math.clamp(p.scroll.Size.Y.Offset - base, 0, besideKeep.used)
	if stands < besideKeep.used - 0.5 then
		besideKeep.used = stands
		Window.filled(p.window, stands)
	end
end

-- (crateBeside, issue 4052) On a short screen with Fuse all showing the crates card stands in the heading row beside
-- Fuse all, its count as "x9", so the pets list gets the height of the card's own row: a whole tile shows, down to its
-- Fuse pill. `want` false, or a row too narrow for the count, puts the card back in its own row under the heading.
-- Returns the heading row's height with the card in it, or nil while the two rows are stacked.
local function cratesBeside(
	p: Parts,
	s: Sizes,
	leftW: number,
	fuseW: number,
	tap: number,
	want: boolean
): number?
	local row: CrateBesideRules.Row? = nil
	if want then
		row = CrateBesideRules.row(
			leftW,
			fuseW,
			tap,
			math.ceil(measure(p.cratesButton.Text, s.say) * 1.2) + 36, -- a phone's wider letters allowed for (issue 2483)
			openNow(),
			math.ceil(measure(CrateBesideRules.count(crateCount), s.say) * 1.2),
			CRATES_INSET
		)
	end
	local into: Instance = if row then p.leftHead else p.left
	if p.crates.Parent ~= into then
		p.crates.Parent = into
	end
	local headRow = p.leftHead:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if headRow then
		headRow.VerticalAlignment = if row
				or (p.fuseAll.Visible and LiveFlags.isOn("menuTidy"))
			then Enum.VerticalAlignment.Center
			else Enum.VerticalAlignment.Bottom
	end
	if row == nil then
		-- as PetsWindow.build made them; redraw sizes the rest of the card on every pass
		p.crates.LayoutOrder = 1
		p.cratesButton.Size = UDim2.new(0, 132, 1, -10)
		p.cratesInfo.Position = UDim2.new(1, -(6 + 132 + 8), 0.5, 0)
		return nil
	end
	p.crates.LayoutOrder = 4 -- after Fuse all
	p.crates.Size = UDim2.fromOffset(row.card, row.high)
	p.cratesButton.Size = UDim2.new(0, row.button, 1, -2 * CrateBesideRules.INSET)
	p.cratesInfo.Size = UDim2.fromOffset(row.info, row.info)
	p.cratesInfo.Position =
		UDim2.new(1, -(CrateBesideRules.EDGE + row.button + CrateBesideRules.BETWEEN), 0.5, 0)
	p.cratesLine.Text = CrateBesideRules.count(crateCount)
	p.cratesLine.Size = UDim2.new(0, row.line, 1, 0)
	p.leftTitle.Visible = false -- the row is Fuse all and the crates; the tiles say they are pets
	p.leftHead.Size = UDim2.new(1, 0, 0, row.high)
	return row.high
end

-- (menuTidy, issue 4372) no pets yet: a crate's picture over the words in the middle of the empty list, as every other
-- empty list shows it (RoomFill.note), as tall as the helpers' rows beside it. It was one small line in a blank half.
-- The crates' own row stands over it in the same column: counted out too, or the column ran past the helpers' and a
-- phone cut a helper's row (issue 4427).
local note: { room: Frame?, on: RBXScriptConnection?, fit: (() -> ())?, words: TextLabel? } = {}
local function keepNote(p: Parts, none: boolean, size: number)
	local shown = none and RoomFill.on() and LiveFlags.isOn("menuTidy")
	if shown and note.room == nil then
		local room = frame("EmptyRoom", p.left)
		room.LayoutOrder = 3
		note.words = RoomFill.note(room, "Crate", p.empty.Text, 400, 240, size).words
		note.room = room
		local function fit()
			local over = if p.leftHead.Visible then p.leftHead.Size.Y.Offset + 8 else 0
			if p.crates.Visible and p.crates.Parent == p.left then
				over += p.crates.Size.Y.Offset + 8
			end
			room.Size = UDim2.new(1, 0, 0, math.max(p.slots.Size.Y.Offset - over, 40))
		end
		note.on = p.slots:GetPropertyChangedSignal("Size"):Connect(fit)
		note.fit = fit
	elseif not shown and note.room then
		if note.on then
			note.on:Disconnect()
		end
		(note.room :: Frame):Destroy()
		note.room, note.on, note.fit, note.words = nil, nil, nil, nil
	end
	if shown then
		p.empty.Visible = false
	end
	if note.words then
		note.words.Text = p.empty.Text -- (decorRow) the words follow the crates held
	end
	if note.fit then
		note.fit() -- the rows over it may have come, gone or changed height with the slot list as tall as before
	end
end

function PetsWindow.redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), Kit.screenWidth(scale) - SCREEN_MARGIN)
	-- (roomFill) what the card holds is drawn again: its room is not read until Window.filled
	Window.fillPause(p.window)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad
	p.columns.Padding = UDim.new(0, s.gap)

	local inner = width - 2 * s.pad - s.gap
	local leftW = math.floor(inner * 0.56)
	local rightW = inner - leftW
	p.left.Size = UDim2.fromOffset(leftW, 0)
	p.right.Size = UDim2.fromOffset(rightW, 0)
	-- (petsTidy) Equip Best in the right heading row, which takes its height; the slots give up that height in place of
	-- the button's row at the bottom (more room than before). The left column keeps its own short heading, so the pets'
	-- list keeps every pixel on a small phone.
	local tidy = LiveFlags.isOn(TIDY_FLAG)
	local bestOn = LiveFlags.isOn(EquipBestRules.FLAG) and #pets > 0
	local bestH = math.max(44, math.ceil(44 / scale))
	local bestTop = tidy and bestOn
	local headH = if bestTop then math.max(s.head, bestH) + CLOSE_CLEAR else s.head
	p.leftHead.Size = UDim2.new(1, 0, 0, s.head)
	p.rightHead.Size = UDim2.new(1, 0, 0, headH)
	local rightRow = p.rightHead:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if rightRow then
		rightRow.VerticalAlignment = Enum.VerticalAlignment.Bottom
	end
	for _, title in { p.leftTitle, p.rightTitle } do
		title.TextSize = s.headText
		title.Size = UDim2.fromOffset(0, s.head)
	end
	for _, note in { p.leftNote, p.rightNote } do
		note.TextSize = s.note
		note.Size = UDim2.fromOffset(0, s.head)
	end
	-- on a short screen the notes give way; the titles say enough
	local roomy = LiveFlags.isOn(ROOMY_FLAG)
	p.leftNote.Visible = not short and not LiveFlags.isOn(FUSE_SHOW_FLAG)
	p.leftNote.Text = PlainWordsRules.now(LEFT_NOTE)
	-- (fuseAll) Fuse all in the "Your pets" heading row while some pet can fuse; the row grows to its 44 real px tap
	local fusePlan: FuseAllRules.Plan? = if LiveFlags.isOn(FuseAllRules.FLAG)
		then FuseAllRules.plan(pets, away)
		else nil
	local fuseAllOn = fusePlan ~= nil and fusePlan.fuses > 0
	local leftHeadH = if fuseAllOn then math.max(s.head, bestH) else s.head
	p.fuseAll.Visible = fuseAllOn
	p.leftTitle.Visible = true
	local fuseW = 0
	if fuseAllOn then
		fuseW = math.ceil(measure("Fuse all", s.say) * 1.15) + (bestH - 12) + 8 + 28
		p.fuseAll.Size = UDim2.fromOffset(fuseW, bestH)
		p.fuseAllPic.Size = UDim2.fromOffset(bestH - 12, bestH - 12)
		p.fuseAllWords.TextSize = s.say
		p.leftHead.Size = UDim2.new(1, 0, 0, leftHeadH)
		p.leftNote.Visible = false
		local headRow = p.leftHead:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
		if headRow and LiveFlags.isOn("menuTidy") then
			headRow.VerticalAlignment = Enum.VerticalAlignment.Center -- (menuTidy, issue 4372) the title level with it
		end
		-- too narrow for the title and the button (a small phone): the button wins, the tiles say they are pets
		p.leftTitle.Visible = measure(p.leftTitle.Text, s.headText) * 1.15 + 10 + fuseW <= leftW - 8
	end
	FuseAllPanel.layout(width - 2 * s.pad, scale, short)
	if FuseAllPanel.isOpen() then
		if fusePlan and fusePlan.fuses > 0 then
			FuseAllPanel.show(fusePlan) -- the pets changed under it: it shows what Fuse all would do now
		else
			FuseAllPanel.hide()
		end
	end
	p.rightNote.Text = DeviceWords.say(RIGHT_NOTE) -- (deviceWords) Press a slot on a controller, Click with a mouse
	p.rightNote.Visible = not short and not roomy
	p.rightTitle.Visible = not roomy -- (petsRoomy) the slots' own faces say who has a pet
	p.rightHead.Visible = not roomy or bestTop
	p.slots.VerticalScrollBarInset = if roomy
		then Enum.ScrollBarInset.ScrollBar -- the rows end before the bar, so their right edge is never cut
		else Enum.ScrollBarInset.None
	local bestW = math.ceil(measure("Equip Best", s.say) * 1.15) + (bestH - 12) + 8 + 28
	if bestTop then
		p.best.Parent = p.rightHead
		p.best.LayoutOrder = 4
		p.best.Size = UDim2.fromOffset(bestW, bestH)
		-- (petsRoomy) Equip Best alone, with a phone's wider letters allowed for (issue 2483: about 15% wider)
		local used = if roomy
			then bestW + 28
			else measure(p.rightTitle.Text, s.headText) + bestW + 20
		if p.rightNote.Visible and used + 10 + measure(p.rightNote.Text, s.note) > rightW - 8 then
			p.rightNote.Visible = false -- too narrow for all three: the button wins over the hint
		end
		if p.rightNote.Visible then
			used += 10 + measure(p.rightNote.Text, s.note)
		end
		p.bestPush.Visible = true
		p.bestPush.Size = UDim2.fromOffset(math.max(0, rightW - 8 - used), 1)
	else
		p.best.Parent = p.right
		p.best.LayoutOrder = 4
		p.bestPush.Visible = false
	end

	-- the pets
	local groups = CrateViewRules.tiles(pets, LiveFlags.isOn(CrateViewRules.SINGLES_FLAG), away)
	if LiveFlags.isOn(FuseAllRules.FLAG) then
		-- (fuseAll) the pets that can fuse first, every tile of that pet and star together
		groups = FuseAllRules.fuseFirst(groups, function(group: CrateViewRules.Group): string
			return group.key
		end, function(group: CrateViewRules.Group): boolean
			return group.canFuse
		end)
	end
	drawnGroups = groups
	fuseRow = not tidy
	for _, group in groups do
		fuseRow = fuseRow or group.canFuse
	end
	local keepTiles = LiveFlags.isOn(PETS_QUICK_FLAG)
	if not keepTiles then
		for key, kept in tileCache do
			kept.tile:Destroy()
			tileCache[key] = nil
		end
		clear(p.scroll)
	end
	local cellW = math.floor((leftW - 20 - (s.cols - 1) * s.tileGap) / s.cols) -- the bar and the list's padding
	local twoLines = false
	for _, group in groups do
		local _, two = effectLines(group, s, cellW)
		twoLines = twoLines or two
	end
	-- (petFit) a bigger round picture: it grows into the tile's width, keeping room at its sides for the count and the
	-- tick, and the tile grows with it (less the top padding it gives up). The fit to the screen below can still take
	-- it back on a short phone.
	local fitOn = LiveFlags.isOn(FIT_FLAG)
	local fitBase = s.pic
	if fitOn then
		local grow = math.max(0, math.min(FIT_GROW, cellW - 2 * FIT_SIDE - s.pic))
		if grow > 0 then
			s = table.clone(s)
			s.pic += grow
			s.tileH += grow - (8 - FIT_TOP)
		end
	end
	local anyAlso = 0
	for _, group in groups do
		anyAlso =
			math.max(anyAlso, #CrateViewRules.alsoShort(group.kind, group.star, LiveFlags.isOn))
	end
	-- (petPerks) the perk lines make a tile taller; where it would no longer fit the screen (a small phone held
	-- sideways), the picture gives up the difference, down to 44 real px
	helperLine = true
	local tallest = math.floor(
		screenHeight(scale) - TOPBAR / scale - ROOM * 2 - s.band - s.pad * 2 - s.head - 8
	)
	local over = tileHeight(s, twoLines, anyAlso) - tallest
	if fitOn then
		-- (petFit) the picture is what Derek asked to keep big: where the tile would not fit the screen, the helper
		-- line goes first (the slot rows on the right still say it), then the picture gives back its growth,
		-- then it shrinks down to 44 real px as before
		if over > 0 and breakdown() then
			helperLine = false
			over = tileHeight(s, twoLines, anyAlso) - tallest
		end
		if over > 0 then
			local floor = math.min(s.pic, math.max(fitBase, math.ceil(44 / scale)))
			local back = math.min(over, s.pic - math.ceil(44 / scale))
			if anyAlso == 0 then
				back = math.min(over, s.pic - floor) -- without perk lines the picture never went under its old size
			end
			if back > 0 then
				s = table.clone(s)
				s.pic -= back
				s.tileH -= back
			end
		end
	elseif anyAlso > 0 and over > 0 then
		local cut = math.max(0, math.min(over, s.pic - math.ceil(44 / scale)))
		if cut > 0 then
			s = table.clone(s)
			s.pic -= cut
			s.tileH -= cut
		end
		-- still too tall: the tile leaves out its helper line, which the slot rows on the right still say
		helperLine = over - cut <= 0 or not breakdown()
	else
		helperLine = true
	end
	local tileH = tileHeight(s, twoLines, anyAlso)
	shortScreen = LiveFlags.isOn(CrateViewRules.CLEAR_FLAG) and tileH > tallest
	p.grid.CellSize = UDim2.fromOffset(cellW, tileH)
	p.grid.CellPadding = UDim2.fromOffset(s.tileGap, s.tileGap)
	-- (petRows, issue 3895) on a tablet or a PC each row is as tall as its own tallest pet: its lines, and Fuse's room
	-- where one of the row can fuse. No grid lays rows of different heights, so the grid steps out of the list and the
	-- tiles are placed below, once they are drawn. A phone (a short screen) keeps the grid.
	local rowsOn = LiveFlags.isOn(PetRowsRules.FLAG)
		and not short
		and not shortScreen
		and #groups > 0
	-- (petEven, issue 4146) every box one size: each tile as tall as the pet that needs the most, in level rows
	local evenOn = rowsOn and LiveFlags.isOn(PetEvenRules.FLAG)
	local rowList: { PetRowsRules.Row } = {}
	local rowsTotal = 0
	local stackList: { PetRowsRules.Place }? = nil
	local stackFeet: { number } = {}
	if rowsOn then
		local heights: { number } = {}
		for index, group in groups do
			local _, two = effectLines(group, s, cellW)
			local also = #CrateViewRules.alsoShort(group.kind, group.star, LiveFlags.isOn)
			heights[index] = if evenOn
				then tileH
				else tileHeight(s, two, also, group.canFuse or not tidy)
		end
		rowList, rowsTotal = PetRowsRules.rows(heights, s.cols, s.tileGap)
		if LiveFlags.isOn(PetRowsRules.STACKS_FLAG) and not evenOn then
			-- (petStacks, issue 4053) every tile as tall as its own pet, the next one right under it: no row is held
			-- open by its tallest pet. The list is then as tall as its tallest column
			stackList, stackFeet = PetRowsRules.stacks(heights, s.cols, s.tileGap)
			rowsTotal = 0
			for _, foot in stackFeet do
				rowsTotal = math.max(rowsTotal, foot)
			end
		end
	end
	local gridIn: Instance? = if rowsOn then nil else p.scroll
	if p.grid.Parent ~= gridIn then
		p.grid.Parent = gridIn
	end
	-- both lists stop above the screen's bottom edge and scroll past it (#834): the tallest a list may be is the
	-- screen under the top bar less the window's band, padding and heading
	local room = math.floor(
		screenHeight(scale) - TOPBAR / scale - ROOM * 2 - s.band - s.pad * 2 - s.head - 8
	)
	-- (petBreakdown) the line of what the pets give now, over the slots
	local totalsOn = breakdown() and not roomy
	p.totals.Visible = totalsOn
	p.totals.TextSize = s.say
	-- (petsRead) in ink: the green was picked on white and is 2.8 to 1 on the lilac panel menuContrast2 gave the window
	p.totals.TextColor3 = if LiveFlags.isOn(CrateViewRules.READ_FLAG) then Kit.INK else Kit.GAIN
	p.totals.Text = if totalsOn then CrateViewRules.totals(pets, hired, secondSlot, names) else ""
	-- one line when it fits the column, else two
	local totalsLines =
		math.clamp(math.ceil(measure(p.totals.Text, s.say) * 1.1 / (rightW - 8)), 1, 3)
	p.totals.TextWrapped = true
	p.totals.Size = UDim2.new(1, 0, 0, totalsLines * (s.say + 4) + 4)
	-- (crateMenu) the crates row over the pets, while any crate waits; the list gives up its height
	-- (crateBuyRow, issue 1801) also with none held, when the controller names a kind: the way to the buy rows
	local cratesOn = crateKind ~= nil
		and (crateCount > 0 or not roomy) -- (petsRoomy) no "No crates yet" row: the Crates window sells them
		and (
			if crateCount > 0
				then LiveFlags.isOn(CrateViewRules.MENU_FLAG)
				else LiveFlags.isOn(CrateViewRules.BUY_FLAG)
		)
	p.crates.Visible = cratesOn
	-- (crateBang, issue 2607) a red "!" on the crate while one waits; gone once every crate is opened
	local bang = p.crates:FindFirstChild("Alert") :: GuiObject?
	if bang then
		bang.Visible = cratesOn and crateCount > 0 and LiveFlags.isOn(CRATE_BANG_FLAG)
	end
	-- (cratePics, issue 1937) the held crate type's own picture
	local crateIcon = if crateKind == DecorCrateRules.KIND
		then DecorCrateRules.ICON -- (decorRow) only Decor Crates held
		elseif
			crateKind == CosmeticCrateRules.KIND
		then CosmeticCrateRules.ICON -- (cosmeticCrates) the same
		else CrateRules.icon(crateKind)
	if p.cratePic:GetAttribute("Shows") ~= crateIcon then
		p.cratePic:SetAttribute("Shows", crateIcon)
		Icons.draw(crateIcon, p.cratePic)
	end
	local cratesH = math.max(CRATES_H, math.ceil(44 / scale) + 10) -- Look inside stays a 44 real px tap
	p.crates.Size = UDim2.new(1, -2 * CRATES_INSET, 0, cratesH)
	p.cratesLine.TextSize = s.say
	PetBright.crates(p.crates, p.cratesLine, PetBright.on())
	PetBright.words(p.leftTitle, PetBright.on(), Kit.INK)
	p.cratesLine.Text = CrateViewRules.cratesLine(crateCount)
	-- (decorRow) a Decor or Cosmetic Crate holds no pet, so the empty list does not say it does
	p.empty.Text = if crateKind == DecorCrateRules.KIND
			or crateKind == CosmeticCrateRules.KIND
		then "No pets yet"
		else "No pets yet. Each crate holds one."
	p.cratesButton.TextSize = s.say
	local quick = openNow()
	p.cratesButton.Text = if quick then "Open" else "Look inside"
	p.cratesInfo.Visible = quick
	p.cratesInfo.Size = UDim2.fromOffset(cratesH - 10, cratesH - 10)
	p.cratesInfo.TextSize = s.say
	p.cratesLine.Size = UDim2.new(1, -(CRATES_H + 144 + (if quick then cratesH - 2 else 0)), 1, 0)
	-- (crateBeside, issue 4052) on a short screen with Fuse all showing the card stands in the heading row beside it.
	-- With the switch off this does nothing, unless the card still stands there from before the switch went off.
	local besideH: number? = nil
	if LiveFlags.isOn(CrateBesideRules.FLAG) or p.crates.Parent == p.leftHead then
		besideH = cratesBeside(
			p,
			s,
			leftW,
			fuseW,
			bestH,
			cratesOn
				and CrateBesideRules.wanted(
					LiveFlags.isOn(CrateBesideRules.FLAG),
					short,
					fuseAllOn,
					crateCount
				)
		)
	end
	-- on a short screen the crates row takes the "Your pets" heading's place, so the window still fits
	p.leftHead.Visible = not (cratesOn and short) or fuseAllOn -- (fuseAll) Fuse all keeps its row
	if besideH then
		room -= besideH - leftHeadH -- (crateBeside) the heading row is as tall as the card, which has no row of its own
	elseif cratesOn and (not short or fuseAllOn) then
		room -= cratesH + 8
	elseif cratesOn then
		room -= math.max(cratesH - s.head, 0)
	end
	room -= leftHeadH - s.head -- (fuseAll) the taller heading row with Fuse all in it
	-- (petsTidy) at least one whole row with the list's padding, so the tiles' outlines are not cut at the bottom
	local firstH = if rowsOn then rowList[1].height else tileH -- (petRows) the first row's own height
	local listH = math.max(firstH + (if tidy then 8 else 0), math.min(s.listH, room))
	follow = nil -- (slotsFill) the slot list waits for this pass's measures, not the last one's
	besideKeep.base = nil -- (crateBeside) and so does the fill that stands
	rowsFollow.lay = nil -- (petRows) and so do the empty rows, whose slots this pass draws again
	p.scroll.Size = UDim2.new(1, 0, 0, listH)
	local lines = math.ceil(#groups / s.cols)
	-- the rows and the list's padding, 4 above and 4 below: with 4 in all the last row's outline was cut at the end
	-- of the scroll (issue 3861)
	p.scroll.CanvasSize = UDim2.fromOffset(
		0,
		(if rowsOn then rowsTotal else lines * tileH + math.max(lines - 1, 0) * s.tileGap) + 8
	)
	local fewWords = shortLines(groups, s, cellW)
	if keepTiles then
		-- what every tile is drawn from besides its own group: sizes, scale, words and the switches it reads
		local parts: { string } = {
			tostring(s.pic),
			tostring(s.tileH),
			tostring(s.name),
			tostring(s.effect),
			tostring(s.chip),
			tostring(s.star),
			tostring(s.fuse),
			tostring(tileH),
			tostring(cellW),
			tostring(scale),
			tostring(Kit.keepText(18)),
			tostring(fewWords),
			tostring(helperLine),
			tostring(shortScreen),
			tostring(anyAlso),
			tostring(fuseRow),
			tostring(breakdown()),
			tostring(CrateRules.bellsOn()), -- a Snow pet's line changes when a winter event starts or ends
			tostring(LiveFlags.isOn(CrateViewRules.CLEAR_FLAG)),
			tostring(LiveFlags.isOn(PerkRules.TRIM_FLAG)),
			tostring(LiveFlags.isOn(CrateRules.LADDER_FLAG)),
			tostring(fitOn),
			tostring(LiveFlags.isOn(ONE_LINE_FLAG)),
			tostring(LiveFlags.isOn(CrateViewRules.LINES_FLAG)),
			tostring(LiveFlags.isOn(CrateViewRules.SINGLES_FLAG)),
			tostring(LiveFlags.isOn(TIDY_FLAG)),
			tostring(LiveFlags.isOn(FUSE_SHOW_FLAG)),
			tostring(LiveFlags.isOn(FUSE_SOFT_FLAG)),
			tostring(LiveFlags.isOn(FuseCheerRules.CALM_FLAG)),
			tostring(LiveFlags.isOn(FuseAllRules.FLAG)),
			tostring(LiveFlags.isOn(Kit.CHIP_FIT_FLAG)),
			tostring(PetBright.on()),
			tostring(evenOn), -- (petEven) a tile grown for its even box is drawn again once the switch goes off
		}
		local ctx = table.concat(parts, ",")
		local used: { [string]: boolean } = {}
		for index, group in groups do
			local key = `{group.key}:{group.own or 0}`
			local sig = tileSig(group, ctx)
			local kept: { tile: Frame, sig: string }? = tileCache[key]
			if kept and (kept.sig ~= sig or kept.tile.Parent ~= p.scroll or used[key]) then
				kept.tile:Destroy()
				kept = nil
			end
			if kept then
				kept.tile.LayoutOrder = index
				kept.tile.Name = `Pet{index}`
			else
				local made = drawTile(group, index, s, p.scroll, cellW, fewWords, anyAlso)
				tileCache[key] = { tile = made, sig = sig }
			end
			used[key] = true
		end
		for key, kept in tileCache do
			if not used[key] then
				kept.tile:Destroy()
				tileCache[key] = nil
			end
		end
		-- a tile of an older drawing that the cache lost track of: one past the list's end, or one drawn while the
		-- switch was off (it turned on with the window open; issue 3459, the nightly full check: two tiles at place 1)
		local cached: { [Instance]: boolean } = {}
		for _, kept in tileCache do
			cached[kept.tile] = true
		end
		for _, child in p.scroll:GetChildren() do
			if child:IsA("GuiObject") and (child.LayoutOrder > #groups or not cached[child]) then
				child:Destroy()
			end
		end
	else
		for index, group in groups do
			drawTile(group, index, s, p.scroll, cellW, fewWords, anyAlso)
		end
	end
	if rowsOn then
		-- (petRows) each tile at its place in its row, as tall as the row
		for _, child in p.scroll:GetChildren() do
			if child:IsA("GuiObject") and child.Name ~= EMPTY_SLOT then
				local tile = child :: GuiObject
				local row, col = PetRowsRules.cell(tile.LayoutOrder, s.cols)
				local at = rowList[row]
				local own = if stackList then stackList[tile.LayoutOrder] else nil
				if own then
					-- (petStacks) its own column, top and height
					tile.Position = UDim2.fromOffset(own.col * (cellW + s.tileGap), own.top)
					tile.Size = UDim2.fromOffset(cellW, own.height)
				elseif at then
					tile.Position = UDim2.fromOffset(col * (cellW + s.tileGap), at.top)
					tile.Size = UDim2.fromOffset(cellW, at.height)
				end
			end
		end
	end
	p.empty.Visible = #groups == 0
	p.scroll.Visible = #groups > 0
	p.empty.TextSize = s.say

	-- the slots
	local rows = CrateViewRules.slotRows(pets, hired, secondSlot, breakdown(), LiveFlags.isOn)
	local pickedOk = false
	for _, row in rows do
		pickedOk = pickedOk or ((row.slot == picked or row.slot2 == picked) and not row.locked)
	end
	if not pickedOk then
		picked = CrateRules.PLAYER_SLOT
	end
	p.slotList.Padding = UDim.new(0, s.slotGap)
	-- (slotsClose, issue 4146) on a tablet or a PC the bars grow into the list's room (growBars): their insides are
	-- laid out for the width a bar keeps at its largest. Not with no pet at all: the window is empty but for the
	-- bars then, and they stay spread over it as before
	local barMost = if not short
			and #groups > 0
			and LiveFlags.isOn(PetEvenRules.SLOTS_FLAG)
		then PetEvenRules.barMost(rightW - SLOTS_EDGE)
		else nil
	bars = if barMost
		then {
			count = #rows,
			rowH = s.slotH,
			gap = s.slotGap,
			most = barMost,
			list = p.slots,
		}
		else nil
	local barW = rightW - SLOTS_EDGE
	if barMost and barMost > 1 then
		barW = math.floor(barW / barMost * PetEvenRules.BAR_WORDS)
	end
	local sigs: { string } = {}
	local same: { [Instance]: boolean } = {}
	for index, row in rows do
		sigs[index] = `{barSig(row, s, barW)}|{barMost}`
		local kept = barCache[index]
		if PetBright.on() and kept and kept.sig == sigs[index] and kept.bar.Parent == p.slots then
			same[kept.bar] = true
		else
			barCache[index] = nil
		end
	end
	clear(p.slots, same)
	for index, row in rows do
		if barCache[index] == nil then
			local bar = drawSlot(row, index, s, p.slots, barW)
			if PetBright.on() then
				barCache[index] = { bar = bar, sig = sigs[index] }
			end
		end
	end
	for index = #rows + 1, #barCache do
		barCache[index] = nil
	end
	local slotsH = #rows * s.slotH + math.max(#rows - 1, 0) * s.slotGap + 8
	local slotsRoom = if totalsOn then room - (p.totals.Size.Y.Offset + 8) else room
	slotsRoom -= headH - s.head -- (petsTidy) the taller heading row with Equip Best in it
	if not p.rightHead.Visible then
		slotsRoom += s.head + 8 -- (petsRoomy) no heading row at all: the slots take its room
	end
	-- (equipBest) the button under the slots, a 44 real px tap; the slots give up its height (with petsTidy it sits
	-- in the heading row instead, sized above)
	p.best.Visible = bestOn
	if bestOn then
		local open: { string } = {}
		for _, row in rows do
			if not row.locked then
				table.insert(open, row.slot)
				if row.slot2 then
					table.insert(open, row.slot2)
				end
			end
		end
		-- a pet that is away takes no slot (the server skips it), so the best of the pets at home go on (issue 3861)
		local home: { CrateRules.Pet } = {}
		for _, pet in pets do
			if not away[pet.id] then
				table.insert(home, pet)
			end
		end
		bestMoves = EquipBestRules.plan(home, open)
		local ready = #bestMoves > 0
		if LiveFlags.isOn(BEST_ALWAYS_FLAG) then
			ready = os.clock() >= bestFlashUntil -- (bestAlways) Equip Best unless a tap's "Best on" is showing
		end
		if not bestTop then
			p.best.Size = UDim2.new(1, -8, 0, bestH)
		end
		p.best.AutoButtonColor = ready
		p.best.BackgroundTransparency = if ready then 0 else 0.45
		p.bestPic.Size = UDim2.fromOffset(bestH - 12, bestH - 12)
		Icons.draw(if ready then "Star" else "Check", p.bestPic)
		p.bestWords.TextSize = s.say
		p.bestWords.Text = if ready then "Equip Best" else "Best on"
		if not bestTop then
			slotsRoom -= bestH + 8
		end
	else
		bestMoves = {}
	end
	local shownH = math.max(s.slotH + 8, math.min(slotsH, slotsRoom))
	p.slots.Size = UDim2.new(1, 0, 0, shownH)
	p.slots.CanvasSize = UDim2.fromOffset(0, slotsH)
	p.slots.ScrollingEnabled = slotsH > shownH
	-- (roomFill, issue 3646) both lists grow into the room its tab group's frame leaves under them (the Looks tab's
	-- height), and their rows spread over a list taller than they are: no blank band under the last helper's row
	local fill = RoomFill.spare(p.window)
	if fill > 0 then
		p.scroll.Size = UDim2.new(1, 0, 0, p.scroll.Size.Y.Offset + fill)
		p.slots.Size = UDim2.new(1, 0, 0, shownH + fill)
	end
	if LiveFlags.isOn(SLOTS_FILL_FLAG) and #groups > 0 then
		-- (slotsFill) the slot list ends where its column does, the pets list's foot: one whole tile is that list's
		-- least, more than a short phone leaves, so placement trims it to the room (or grows it), and the slot list
		-- follows (followSlots). With no pets there is no list to follow and placement sizes the slot list as before
		follow = {
			leftOwn = (if p.leftHead.Visible then (besideH or leftHeadH) + 8 else 0)
				+ (if cratesOn and besideH == nil then cratesH + 8 else 0),
			rightOwn = (if p.rightHead.Visible then headH + 8 else 0) + (if totalsOn
				then p.totals.Size.Y.Offset + 8
				else 0) + (if bestOn and not bestTop then bestH + 8 else 0),
			least = s.slotH + 8,
			most = slotsH + fill,
			rows = slotsH,
		}
		p.slots:SetAttribute(Window.FOLLOWS_ATTR, true)
		if followOf ~= p.scroll then
			if followOn then
				followOn:Disconnect()
			end
			followOf = p.scroll
			followOn = p.scroll:GetPropertyChangedSignal("Size"):Connect(followSlots)
		end
		followSlots()
	elseif followOn then
		followOn:Disconnect()
		followOn, followOf = nil, nil
		p.slots:SetAttribute(Window.FOLLOWS_ATTR, nil)
	end
	Window.filled(p.window, fill)
	keepNote(p, #groups == 0, s.say)
	if besideH and fill > 0 then
		-- (crateBeside, issue 4071) what placement trims off this fill is not counted as drawn (keepFill)
		besideKeep.base, besideKeep.used = listH, fill
		if besideKeep.of ~= p.scroll then
			if besideKeep.on then
				besideKeep.on:Disconnect()
			end
			besideKeep.of = p.scroll
			besideKeep.on = p.scroll:GetPropertyChangedSignal("Size"):Connect(keepFill)
		end
		keepFill()
	end
	local fillOn = LiveFlags.isOn(PETS_FILL_FLAG)
	if RoomFill.on() then
		if not fillOn then
			RoomFill.spread(p.scroll)
		end
		if follow == nil then
			-- (slotsFill) else followSlots spreads them, or keeps them at the top; (slotsClose) always at the top
			RoomFill.spread(p.slots, nil, bars ~= nil)
		end
	end
	if follow == nil then
		growBars(p.slots.Size.Y.Offset) -- (slotsClose) with no pets list to follow: the room the slot list has now
	end
	if rowsOn then
		local blank = tileHeight(s, false, 0, false)
		rowsFollow.lay = if evenOn
			then fillEven(p.scroll, #groups, s.cols, cellW, s.tileGap, tileH, fillOn)
			elseif stackList then fillStacks(
				p.scroll,
				stackFeet,
				cellW,
				s.tileGap,
				blank,
				fillOn
			)
			else fillRows(
				p.scroll,
				rowList,
				rowsTotal,
				s.cols,
				cellW,
				s.tileGap,
				blank,
				fillOn
			)
		if rowsFollow.of ~= p.scroll then
			if rowsFollow.on then
				rowsFollow.on:Disconnect()
			end
			rowsFollow.of = p.scroll
			rowsFollow.on = p.scroll:GetPropertyChangedSignal("Size"):Connect(function()
				local lay = rowsFollow.lay
				if lay then
					lay()
				end
			end)
		end
	else
		rowsFollow.lay = nil -- the grid's empty slots are whole tiles and do not follow
		fillSlots(p.scroll, p.grid, #groups, s.cols, fillOn)
	end
	markFused() -- (fuseCheer) the fused pet's tile, drawn again or just arrived, keeps its ring
end

-- (crateMenu, issue 1518) The crate kind the player holds and how many crates in all (nil or 0 hides the row).
function PetsWindow.setCrates(kind: string?, count: number)
	crateKind, crateCount = kind, count
	PetsWindow.redraw()
end

-- (crateMenu) fn(kind) on the crates row's Look inside.
function PetsWindow.onCrate(fn: (kind: string) -> ())
	table.insert(crateListeners, fn)
end

-- (crateOpenNow, issue 1941) fn(kind) on the crates row's Open.
function PetsWindow.onCrateOpen(fn: (kind: string) -> ())
	table.insert(crateOpenListeners, fn)
end

-- (shelfPages, issue 4290) The crates row's button while it shows, else nil: where the goal's yellow arrow points.
function PetsWindow.crateSpot(): GuiObject?
	local p = parts
	if p == nil or not p.window.layer.Visible or not p.crates.Visible or crateCount <= 0 then
		return nil
	end
	return p.crates:FindFirstChild("LookInside") :: GuiObject?
end

function PetsWindow.set(
	newPets: { CrateRules.Pet },
	newHired: { [string]: boolean },
	second: boolean?
)
	pets, hired, secondSlot = newPets, newHired, second == true
	local p = parts
	if p and p.window.layer.Visible then
		PetsWindow.redraw()
	end
end

-- (arrowGate, issue 4607) The pets as last set, and the ones asleep in the hotel or out on an expedition.
function PetsWindow.held(): { CrateRules.Pet }
	return pets
end

function PetsWindow.awayNow(): { [number]: boolean }
	return away
end

local function awayChanged()
	away = table.clone(asleepIn)
	for id in outOn do
		away[id] = true
	end
	local p = parts
	if p and p.window.layer.Visible then
		PetsWindow.redraw()
	end
end

-- (hotelPets) Which pets are asleep in the Cat Hotel (HotelRules.away), from HotelController.
function PetsWindow.setAway(newAway: { [number]: boolean })
	asleepIn = newAway
	awayChanged()
end

-- (hotelExpeditions, issue 3861) Which pets are out on an expedition (ExpeditionRules.away), from ExpeditionController.
function PetsWindow.setOut(newOut: { [number]: boolean })
	outOn = newOut
	awayChanged()
end

function PetsWindow.setNames(newNames: { [string]: string }, on: boolean)
	names, renamable = newNames, on
	local p = parts
	if p and p.window.layer.Visible then
		PetsWindow.redraw()
	end
end

function PetsWindow.onRename(fn: (id: string) -> ())
	table.insert(renameListeners, fn)
end

-- The next open starts with `slot` picked (it glows), not the player's own: a pet tapped then goes there.
function PetsWindow.pickOnOpen(slot: string)
	pickOnOpen = slot
end

-- (questLeadLate, issue 5167) What to tap so that a pet tapped next goes to `slot`: its own box, or nil when it is picked
-- already (or has no box to tap).
function PetsWindow.slotSpot(slot: string): GuiObject?
	local tap: GuiObject? = slotTaps[slot]
	return if picked ~= slot and tap and tap.Parent ~= nil then tap else nil -- no parent: its bar was drawn again
end

function PetsWindow.onPlace(fn: (id: number, slot: string?) -> ())
	table.insert(placeListeners, fn)
end

-- (equipBest, issue 1585) fn(moves) on Equip Best: each move is a pet and the slot it goes to, best slot first.
function PetsWindow.onEquipBest(fn: (moves: { EquipBestRules.Move }) -> ())
	table.insert(bestListeners, fn)
end

-- (bestPoint, issue 4168) The Equip Best button while it is in sight with nothing over it and a press would move a
-- pet, else nil: where the first-time arrow points (EquipPointController). `held`: the crates still to open.
function PetsWindow.bestTarget(): (GuiButton?, number)
	local p = parts
	if
		p == nil
		or not p.best.Visible
		or #bestMoves == 0
		or FuseAllPanel.isOpen()
		or FuseCheer.isOpen()
	then
		return nil, crateCount
	end
	-- its tab may be the one not shown (Looks), or the window shut
	local item: Instance? = p.best.Parent
	while item and not item:IsA("LayerCollector") do
		if item:IsA("GuiObject") and not (item :: GuiObject).Visible then
			return nil, crateCount
		end
		item = item.Parent
	end
	return p.best, crateCount
end

function PetsWindow.onFuse(fn: (ids: { number }) -> ())
	table.insert(fuseListeners, fn)
end

-- (fuseAll) fn(sig) when the Fuse all confirm's Fuse all is pressed: the sig of the plan it showed.
-- (fuseCheer, issue 3886) The server fused three pets into `pet`. A Fuse all tells of its best pets one after the
-- other, so the window waits GATHER for the rest and shows ONE moment for them all (UI/FuseCheer), then stands its
-- list at the best one's tile. With the window shut meanwhile only the star up sound plays.
function PetsWindow.fused(pet: FuseCheerRules.Pet)
	if not LiveFlags.isOn(FuseCheerRules.FLAG) then
		return
	end
	table.insert(fusedTold, pet)
	if #fusedTold > 1 then
		return -- the moment for this fuse is already on its way
	end
	task.delay(FuseCheerRules.GATHER, function()
		local best = FuseCheerRules.pick(fusedTold)
		fusedTold = {}
		local p = parts
		if p == nil or #best == 0 or not LiveFlags.isOn(FuseCheerRules.FLAG) then
			return
		end
		if not p.window.layer.Visible then
			FuseCheer.sound()
			return
		end
		FuseCheer.show(p.window.body, best)
		markFused()
	end)
end

function PetsWindow.onFuseAll(fn: (sig: string) -> ())
	table.insert(fuseAllListeners, fn)
end

local function heading(parent: Instance, title: string, note: string): (Frame, TextLabel, TextLabel)
	local head = frame("Head", parent)
	head.LayoutOrder = 1
	local row = list(head, true, 10)
	row.VerticalAlignment = Enum.VerticalAlignment.Bottom
	local t = words("Title", head, 24)
	t.LayoutOrder = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Text = title
	local n = soft("Note", head, 19)
	n.LayoutOrder = 2
	n.AutomaticSize = Enum.AutomaticSize.X
	n.Text = note
	return head, t, n
end

function PetsWindow.build(root: Instance): Frame
	local window = Window.new("Pets", "Pets", "Pets", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.layer.Visible then
			local p = parts
			if p and LiveFlags.isOn(FuseCheerRules.CALM_FLAG) then
				p.scroll.CanvasPosition = Vector2.zero -- (fuseCalm) it opens at the top of the pets
			end
			FuseAllPanel.hide() -- (fuseAll) the confirm never waits behind a closed window
			if FuseCheer.marked() ~= nil then
				-- (fuseCheer) nor does the fuse moment, and its ring is off when the window opens again
				FuseCheer.hide()
				FuseCheer.unmark()
			end
		end
	end)
	DeviceWords.onChanged(function() -- (deviceWords) the slots' note names the device in use
		if window.layer.Visible then
			PetsWindow.redraw()
		end
	end)
	-- (roomFill) the room its tab group's frame leaves changed: the lists take it
	RoomFill.onFill(window, function()
		if window.layer.Visible and RoomFill.on() then
			PetsWindow.redraw()
		end
	end)
	-- (issue 2329) a helper's look or smock the server sent back redraws the open window's helper pictures
	HelperFace.onChange(function()
		if window.layer.Visible then
			PetsWindow.redraw()
		end
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			picked = pickOnOpen or CrateRules.PLAYER_SLOT
			pickOnOpen = nil
			PetsWindow.redraw()
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local row = frame("Columns", window.body)
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	local columns = list(row, true, 18)
	columns.VerticalAlignment = Enum.VerticalAlignment.Top

	local left = frame("Own", row)
	left.LayoutOrder = 1
	left.AutomaticSize = Enum.AutomaticSize.Y
	-- (issue 2861) centred, so the crates card's inset is even each side; every other row is the column's width
	list(left, false, 8).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local leftHead, leftTitle, leftNote = heading(left, "Your pets", LEFT_NOTE)
	-- (fuseAll) Fuse all, gold like the Fuse pills, after the title; it opens the confirm (UI/FuseAllPanel)
	local fuseAll = Window.button("FuseAll", "", leftHead, FUSE_GOLD_TOP, FUSE_GOLD_BOTTOM)
	fuseAll.LayoutOrder = 3
	fuseAll.Visible = false
	fuseAll:SetAttribute("Says", "Fuse all the pets that can fuse")
	local fuseAllList = list(fuseAll, true, 8)
	fuseAllList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	fuseAllList.VerticalAlignment = Enum.VerticalAlignment.Center
	local fuseAllPic = frame("Pic", fuseAll)
	fuseAllPic.LayoutOrder = 1
	Icons.draw("Star", fuseAllPic)
	local fuseAllWords = Kit.outlined("Words", fuseAll)
	fuseAllWords.LayoutOrder = 2
	fuseAllWords.Text = "Fuse all"
	fuseAll.Activated:Connect(function()
		if not LiveFlags.isOn(FuseAllRules.FLAG) then
			return
		end
		local plan = FuseAllRules.plan(pets, away)
		if plan.fuses > 0 then
			FuseAllPanel.show(plan)
		end
	end)
	FuseAllPanel.build(window.body)
	FuseAllPanel.onConfirm(function(sig: string)
		for _, listener in fuseAllListeners do
			task.spawn(listener, sig)
		end
	end)
	-- (crateMenu, issue 1518) the crates row: crate picture, "2 crates to open" and Look inside
	local crates = frame("Crates", left)
	crates.LayoutOrder = 1
	crates.BackgroundTransparency = 0
	crates.BackgroundColor3 = Kit.WHITE
	crates.Visible = false
	leftHead.LayoutOrder = 0
	Kit.corner(crates, UDim.new(0, 14))
	Kit.stroke(crates, 3).Color = Kit.INK
	local cratePic = frame("Pic", crates)
	cratePic.AnchorPoint = Vector2.new(0, 0.5)
	cratePic.Position = UDim2.new(0, 8, 0.5, 0)
	cratePic.Size = UDim2.fromOffset(CRATES_H - 14, CRATES_H - 14)
	Icons.draw("Crate", cratePic)
	cratePic:SetAttribute("Shows", "Crate")
	-- (crateBang) the red "!" on the crate picture's top right while a crate waits to be opened
	local crateBang = Instance.new("TextLabel")
	crateBang.Name = "Alert"
	crateBang.AnchorPoint = Vector2.new(0.5, 0.5)
	crateBang.Position = UDim2.fromOffset(CRATES_H - 12, 11)
	crateBang.Size = UDim2.fromOffset(20, 20)
	crateBang.BackgroundColor3 = Color3.fromHex("E83A3A")
	crateBang.Font = Kit.FONT
	crateBang.Text = "!"
	crateBang.TextColor3 = Kit.WHITE
	crateBang.TextSize = 15
	crateBang.ZIndex = 5
	crateBang.Visible = false
	Kit.corner(crateBang, UDim.new(0.5, 0))
	Kit.stroke(crateBang, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	crateBang.Parent = crates
	local cratesButton = Window.button("LookInside", "Look inside", crates, CRATE_TOP, CRATE_BOTTOM)
	cratesButton.AnchorPoint = Vector2.new(1, 0.5)
	cratesButton.Position = UDim2.new(1, -6, 0.5, 0)
	cratesButton.Size = UDim2.new(0, 132, 1, -10)
	cratesButton.Activated:Connect(function()
		local kind = crateKind
		if kind then
			local listeners: { (kind: string) -> () } = if openNow()
				then crateOpenListeners
				else crateListeners
			for _, listener in listeners do
				task.spawn(listener, kind)
			end
		end
	end)
	-- (crateOpenNow) the chance list, one tap away: a round white "i" left of Open
	local cratesInfo = Instance.new("TextButton")
	cratesInfo.Name = "Info"
	cratesInfo.AutoButtonColor = true
	cratesInfo.BackgroundColor3 = Kit.WHITE
	cratesInfo.Font = Kit.FONT
	cratesInfo.Text = "i"
	cratesInfo.TextColor3 = Kit.INK
	cratesInfo.AnchorPoint = Vector2.new(1, 0.5)
	cratesInfo.Position = UDim2.new(1, -(6 + 132 + 8), 0.5, 0)
	cratesInfo.Visible = false
	Kit.corner(cratesInfo, UDim.new(1, 0))
	local infoEdge = Kit.stroke(cratesInfo, 3)
	infoEdge.Color = Kit.INK
	infoEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border -- the outline rings the button, not the letter
	cratesInfo.Parent = crates
	cratesInfo.Activated:Connect(function()
		local kind = crateKind
		if kind then
			for _, listener in crateListeners do
				task.spawn(listener, kind)
			end
		end
	end)
	local cratesLine = words("Line", crates, 19)
	cratesLine.Position = UDim2.fromOffset(CRATES_H, 0)
	cratesLine.Size = UDim2.new(1, -(CRATES_H + 144), 1, 0)
	cratesLine.TextXAlignment = Enum.TextXAlignment.Left
	cratesLine.TextWrapped = true
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = Kit.INK_SOFT
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = left
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	local scrollPad = Instance.new("UIPadding") -- room for the tiles' outlines inside the list's edge
	scrollPad.PaddingLeft, scrollPad.PaddingTop = UDim.new(0, 4), UDim.new(0, 4)
	scrollPad.PaddingRight, scrollPad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	scrollPad.Parent = scroll
	local empty = soft("Empty", left, 19)
	empty.LayoutOrder = 3
	empty.Size = UDim2.new(1, 0, 0, 30)
	empty.Text = "No pets yet. Each crate holds one."

	local right = frame("Slots", row)
	right.LayoutOrder = 2
	right.AutomaticSize = Enum.AutomaticSize.Y
	list(right, false, 8)
	local rightHead, rightTitle, rightNote = heading(right, "Who has a pet", RIGHT_NOTE)
	local slots = Instance.new("ScrollingFrame") -- scrolls when the helpers' rows outgrow a phone screen (#834)
	slots.Name = "List"
	slots.LayoutOrder = 3
	slots.BackgroundTransparency = 1
	slots.BorderSizePixel = 0
	slots.ScrollBarThickness = 8
	slots.ScrollBarImageColor3 = Kit.INK_SOFT
	slots.ScrollingDirection = Enum.ScrollingDirection.Y
	slots.Size = UDim2.fromScale(1, 0)
	slots.Parent = right
	local slotsPad = Instance.new("UIPadding") -- room for the rows' outlines inside the list's edge
	slotsPad.PaddingLeft, slotsPad.PaddingTop = UDim.new(0, 4), UDim.new(0, 4)
	slotsPad.PaddingRight, slotsPad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	slotsPad.Parent = slots
	local slotList = list(slots, false, 10)
	-- (petBreakdown) what the pets give now, between the heading and the slots
	local totals = words("Totals", right, 18)
	totals.LayoutOrder = 2
	totals.FontFace = Kit.BODY_FACE
	totals.TextColor3 = Kit.GAIN
	totals.TextXAlignment = Enum.TextXAlignment.Left
	totals.TextYAlignment = Enum.TextYAlignment.Top
	totals.Visible = false
	-- (equipBest, issue 1585) under the slots: a star and "Equip Best"; greys with a tick when the best are on
	local best = Window.button("EquipBest", "", right, CRATE_TOP, CRATE_BOTTOM)
	best.LayoutOrder = 4
	best.Visible = false
	-- (petsTidy) the room that pushes Equip Best to the heading row's right end
	local bestPush = frame("BestPush", rightHead)
	bestPush.LayoutOrder = 3
	bestPush.Visible = false
	local bestList = list(best, true, 8)
	bestList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	bestList.VerticalAlignment = Enum.VerticalAlignment.Center
	local bestPic = frame("Pic", best)
	bestPic.LayoutOrder = 1
	local bestWords = Kit.outlined("Words", best)
	bestWords.LayoutOrder = 2
	bestWords.Text = "Equip Best"
	-- (bestAlways) the look of the button: Equip Best with its star, or "Best on" with a tick
	local function bestLook(ready: boolean)
		best.AutoButtonColor = ready
		best.BackgroundTransparency = if ready then 0 else 0.45
		Icons.draw(if ready then "Star" else "Check", bestPic)
		bestWords.Text = if ready then "Equip Best" else "Best on"
	end
	best.Activated:Connect(function()
		if LiveFlags.isOn(BEST_ALWAYS_FLAG) then
			-- (bestAlways) every tap answers at once: "Best on" for a moment, then Equip Best again
			local until_ = os.clock() + BEST_FLASH_SECONDS
			bestFlashUntil = until_
			bestLook(false)
			task.delay(BEST_FLASH_SECONDS, function()
				if bestFlashUntil == until_ and best.Parent ~= nil then
					bestLook(true)
				end
			end)
		end
		if #bestMoves == 0 then
			return
		end
		local moves = table.clone(bestMoves)
		for _, listener in bestListeners do
			task.spawn(listener, moves)
		end
	end)

	parts = {
		window = window,
		pad = pad,
		columns = columns,
		left = left,
		leftHead = leftHead,
		leftTitle = leftTitle,
		leftNote = leftNote,
		scroll = scroll,
		grid = grid,
		empty = empty,
		right = right,
		rightHead = rightHead,
		rightTitle = rightTitle,
		rightNote = rightNote,
		slots = slots,
		slotList = slotList,
		totals = totals,
		crates = crates,
		cratesLine = cratesLine,
		cratesButton = cratesButton,
		cratesInfo = cratesInfo,
		cratePic = cratePic,
		best = best,
		bestPush = bestPush,
		bestPic = bestPic,
		bestWords = bestWords,
		fuseAll = fuseAll,
		fuseAllPic = fuseAllPic,
		fuseAllWords = fuseAllWords,
	}
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CrateViewRules.PETS_FLAG)
		:Connect(function()
			if not LiveFlags.isOn(CrateViewRules.PETS_FLAG) then
				window.layer.Visible = false
			end
		end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(PetsWindow.redraw)
	end
	PetsWindow.redraw()
	return window.layer
end

return PetsWindow
