--!strict
-- IndexTabs: the tabbed Index window (issue 2189, switch indexTabs, off by default). With the switch on the HUD's
-- Index button opens this window instead of the old Cat Index (UI.open sends "CatIndex" here).
--
--   IndexTabs.build(root)                     makes the window once and returns its layer (UI registers "IndexTabs")
--   IndexTabs.set(entries, newCats, tier, rarer?, rush?)  the stamps IndexController holds, New! marks, star tier, Spa Sign share
--   IndexTabs.setPets(pets)                   the player's pets (CrateRules.Pet list): the Pets tab counts their kinds
--   IndexTabs.setWear(wear)                   the CatPass looks owned (PassWearRules.State or nil): the Cosmetics tab
--   IndexTabs.setMilestones(rows, bonus)      the Index milestones (switch indexMilestones), as IndexMilestones.rows
--   IndexTabs.onClaim(fn) / onClosed(fn)      fn(key) when a reached milestone's Claim is tapped; fn() on each close
--   IndexTabs.show(tab, chip?, id?)           for the UI gate: a tab, a chip and a picked card
--
-- Layout, from the reference picture (style only): the tabs with their counts at the top left and the milestone goals
-- beside them, a row of rarity chips with counts and bars, then the picked chip's cards in a scrolling list (an
-- event's section first, in its own colour) beside a side panel for the picked card. A card not found yet is a "?"
-- card with no name; tapping it still shows its rarity, its chance (odds always shown) and where to get it. Only one
-- chip's cards are drawn at a time, so a chip of 24 variants scrolls smoothly on a phone. Only the X closes the
-- window, and UI never fires remotes: a Claim tap goes to the controller, which asks the server.
--
-- (indexOneList, issue 2709) With that switch on there is no chip row: a tab is one scrolling list, every rarity one
-- under another, each under a header in its colour with its count and bar (IndexListRules). A card tap there only
-- moves the outline and fills the side panel, so the list keeps its place.
--
-- (indexLegend, issue 3284, Derek 2026-12-16) With that switch on as well the side panel is gone. In its place stands
-- a small legend: one button per rarity block in its colour (IndexLegendRules); a tap jumps the list to that block,
-- and the block in view wears the ink edge. A card tap opens a popout beside the window's card with what the panel
-- said (the chance line always, found or not); its X, a tap on the dim around it or B on a gamepad closes the
-- popout alone, and the Index stays open. The popout never opens by itself.
--
-- (indexNoGoals, issue 4001, Derek 2026-12-22: "the 12/24 thing etc is still in this menu") With that switch on there
-- are no goal boxes beside the tabs: the tabs share the row, one Claim all stands at its right end on every tab from the
-- first waiting reward, and a rarity's next reward is said in its own header in the list.
--
-- (indexQuick, issue 3284, Derek 2026-12-16: "a bit of lag when opening index") Opening drew the whole one list, over
-- a hundred cards, up to three times in one frame (the open itself, then the stamps and the milestones the controller
-- sends as the window shows). With that switch on: the stamps, pets, looks, milestones and the open ask for one draw
-- at the end of the frame; a list whose cards have not changed since they were last drawn is kept as it is (a second
-- open draws no card); and a fresh list draws its first block at once and one more block each frame after.
--
-- (indexKeep, issue 4285) A new stamp or a tab tap still built the whole list, the legend and the tabs again. With that
-- switch on (it needs the one list and indexQuick) each tab's blocks and legend buttons are kept, hidden, while another
-- tab shows, and a draw builds again only the pieces whose IndexKeepRules key changed.
--
-- (indexThin, issue 4594, Derek 2026-12-25: "Make the top bars for cats, pets, and cosmetics much thinner") On a phone
-- with that switch on (it needs indexNoGoals) each tab, the Claim all beside them and each rarity's header are one line.
-- The bars are drawn thin while a tap still lands on a full 44 px, and the list gets the room (Thin below).
--
-- (indexNoEvent, issue 4745) With that switch on nothing here is an event's: its pets and looks stand in the normal
-- lists, found or not, with the crate that gives them now (IndexTabRules.noEvent and crateLook).
--
-- (indexBright, issue 5180, Derek 2026-12-29: "redo the index coloring also the menu layout is good tho") With that
-- switch on the tabs, rarity headers, found cards and legend stand in strong colours (UI/BrightRow), each piece where it
-- was. A header's second line is the count, then a bar with a bright fill on a dark track (Bright below).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local EventGachaRules = require(Shared:WaitForChild("EventGachaRules"))
local IndexKeepRules = require(Shared:WaitForChild("IndexKeepRules"))
local IndexLegendRules = require(Shared:WaitForChild("IndexLegendRules"))
local IndexListRules = require(Shared:WaitForChild("IndexListRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local IndexScrollRules = require(Shared:WaitForChild("IndexScrollRules"))
local IndexTabRules = require(Shared:WaitForChild("IndexTabRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local MoreBelowRules = require(Shared:WaitForChild("MoreBelowRules"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local SmallFitRules = require(Shared:WaitForChild("SmallFitRules"))
local TrueWordsRules = require(Shared:WaitForChild("TrueWordsRules"))

local ClaimAllButton = require(script.Parent:WaitForChild("ClaimAllButton"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MoreBelow = require(script.Parent:WaitForChild("MoreBelow"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local Window = require(script.Parent:WaitForChild("Window"))
-- (legendPolish, issue 3513) the legend's pills and the list's themed scroll track, in one table (the local limit)
local Polish = {
	pill = require(script.Parent:WaitForChild("LegendPill")),
	track = require(script.Parent:WaitForChild("ScrollTrack")),
	bright = require(script.Parent:WaitForChild("BrightRow")), -- (indexBright)
	round = require(script.Parent:WaitForChild("RoundFill")),
	bed = require(script.Parent:WaitForChild("BedCatRow")), -- (bedCat, issue 5185) in the cat popout
	-- (indexPlainBar, issue 4003) design px: the bar the other windows' lists have, and the room every row in the list
	-- leaves at its right for the bar shown now (redraw)
	PLAIN_BAR = 8,
	barRoom = 10,
}

-- (indexBright, issue 5180) the strong colours
local Bright = {
	FLAG = "indexBright",
	LOOK = Color3.fromHex("1FB4C6"), -- a look found: looks have no rarity
	BAR = 16, -- design px: a header's bar, on the line of its count
	THIN_BAR = 84, -- design px: how long the bar beside the count is in a phone's one-line header
	TALLER = 6, -- design px: so the count stands clear of the name over it
	COUNT_W = 72, -- design px: a count's words ("24/24")
}
function Bright.on(): boolean
	return LiveFlags.isOn(Bright.FLAG)
end
-- A dark word on a pale face turns white with a dark outline.
function Bright.word(label: TextLabel)
	label.TextColor3 = Kit.WHITE
	Kit.stroke(label, 3)
end

-- (tabPics, issue 4263, off by default) a picture on each tab: a washed cat, the pets' own picture, a hat for the looks
local TabPics = {
	FLAG = "tabPics",
	ICONS = { Cats = "QuestWash", Pets = "Pets", Cosmetics = "OutfitTopHat" } :: { [string]: string },
	EDGE = 8, -- design px from the tab's edge to the picture, and from the words to the other edge
	GAP = 6, -- design px between the picture and the words
	FLOOR = 16, -- design px: a tab's name shrinks this far to make room for its picture, never further
	need = function(name: string, size: number, side: number): number
		local wide = game:GetService("TextService")
			:GetTextSize(name, size, Kit.FONT, Vector2.new(10000, 1000)).X
		return math.ceil(8 + side + 6 + wide * 1.2 + 8)
	end,
}

-- (indexThin, issue 4594) design px, on a phone only
local Thin = {
	FLAG = "indexThin",
	ROW = 38, -- a tab's and the Claim all's drawn height; the button behind it stays a full tap tall
	HEAD = 32, -- a rarity header: its name, next reward and count; the legend holds its bar
	PAD_TOP = 10, -- between the title band and the tabs
	EDGE = 6, -- in a tab, at each side
	GAP = 4, -- in a tab, between the picture, the name and the count
	PIC = 26,
	NAME = 21,
	NAME_FLOOR = 13, -- the smallest a tab's name goes (SmallFit's own floor for a name)
	COUNT = 18,
	now = false, -- this draw is a thin one (redraw)
	tap = 60, -- the buttons' height behind the thin bars (redraw)
	pictures = false, -- the tabs wear their pictures: the switch tabPics (redraw)
	counts = true, -- the tabs have room for their counts (redraw)
	name = 21, -- the three names' one size (redraw)
	-- a word's width in design px, with room for a real phone drawing it wider than it measures
	wide = function(text: string, size: number): number
		return math.ceil(
			game:GetService("TextService")
				:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X * 1.15
		)
	end,
}

-- What three tabs `width` wide hold. The pictures always stay, for players who cannot read: with little room the names
-- shrink, all three to one size, and where even their floor is too wide the counts go.
function Thin.fit(totals: { [string]: number }, width: number, pictures: boolean)
	local function nameSize(counts: boolean): number
		local least = Thin.NAME
		for name, total in totals do
			local room = width - Thin.EDGE * 2
			if counts then
				room -= Thin.GAP + Thin.wide(IndexTabRules.countText(total, total), Thin.COUNT)
			end
			if pictures then
				room -= Thin.PIC + Thin.GAP
			end
			while least > 1 and Thin.wide(name, least) > room do
				least -= 1
			end
		end
		return least
	end
	local beside = nameSize(true)
	Thin.pictures = pictures
	Thin.counts = beside >= Thin.NAME_FLOOR
	Thin.name = math.max(if Thin.counts then beside else nameSize(false), Thin.NAME_FLOOR)
end

local IndexTabs = {}

IndexTabs.WINDOW = "IndexTabs"

local TAB_ON = Color3.fromHex("45226B")
local NEW_PINK = Color3.fromHex("FF86CF")
local EVENT = Color3.fromHex("FF8A3D") -- an event's section and outline
local LOOK_FILL =
	{ Outfits = Color3.fromHex("FF86CF"), ["Spa looks"] = Color3.fromHex("4FC3B5") } :: { [string]: Color3 }
local UNKNOWN = Color3.fromHex("2B1B3D") -- a "?" card's face
local UNKNOWN_MARK = Color3.fromHex("8C7AA3")
local TRACK = Color3.fromHex("F7E9DA")
local CLAIM_TOP, CLAIM_BOTTOM = Color3.fromHex("5BD68A"), Kit.TICK_STRONG
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local TAP = 46 -- real px: every button stays at least 44 px tall on a phone, with a little to spare
local GAP = 8
local GOAL_MIN = 200 -- design px: a goal pill narrower than this shows alone (one goal on a narrow screen)
local BAR = 8 -- a chip's bar
local SCROLL_BAR = 6
local NEW_H = 24 -- design px: the New! chip
local NEW_ROOM = NEW_H // 2 + 2 -- design px over the top row for its New! chips
local PANEL_PIC_MIN = 44 -- design px: (edgeRoom) the side panel's picture shrinks no further to fit its words
local CAPTION_FLOOR = 16 -- design px: a card caption's smallest words in the one list (as CatIndex, issue 2663)
local HEAD_EXTRA = 16 -- design px: a rarity header in the one list is this much taller than a section band
-- (indexLegend) the legend's buttons and the popout
local LEGEND_ROW = 48 -- design px: a legend button's least height (a name over a count)
local LEGEND_GAP = 6
local LEGEND_TALL = 58 -- (legendPolish) design px: a pill's most height in one column
local LEGEND_PAD = 4 -- design px round the buttons, so the list never cuts their outlines
local LEGEND_ALERT = 22 -- design px: the red "!" on a legend button with a step to claim
local LEGEND_FLOOR = 16 -- design px: a legend name's smallest words (as a card's caption)
local LEGEND_CELL = { 0, 116, 104 } -- design px: a button's width in two and in three columns (one: the size's own)
local POP_W = 620 -- design px: the popout's card
local POP_PAD = 16
local POP_CLOSE = 48 -- design px: the popout's X, never under a 44 px tap
local POP_DIM = Color3.fromRGB(36, 30, 34)
local POP_RED_TOP, POP_RED_BOTTOM = Color3.fromHex("FF7062"), Color3.fromHex("E83A3A") -- Window's X
local POP_BACK = "CleanACat_IndexPopBack"
local QUICK_FLAG = "indexQuick"
-- above GamepadNav's B (High + 10), so B closes the popout before the window
local POP_BACK_PRIORITY = Enum.ContextActionPriority.High.Value + 20

local SIZES = {
	full = {
		width = 980,
		band = 64,
		title = 36,
		badge = 88,
		pad = 16,
		tab = 60,
		tabW = 140,
		chip = 62,
		panel = 270,
		legend = 150,
		popTile = 150,
		cardW = 112,
		cardH = 132,
		tile = 84,
		cardText = 19,
		section = 34,
		portrait = 132,
		minMain = 200,
		maxMain = 360,
	},
	short = {
		width = 980,
		band = 52,
		title = 30,
		badge = 72,
		pad = 10,
		tab = 56,
		tabW = 124,
		chip = 58,
		panel = 210,
		legend = 140,
		popTile = 116,
		cardW = 96,
		cardH = 110,
		tile = 64,
		cardText = 19,
		section = 30,
		portrait = 84,
		minMain = 110,
		maxMain = 260,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	topRow: Frame,
	tabsRow: Frame,
	goals: Frame,
	chipsRow: Frame,
	main: Frame,
	scroll: ScrollingFrame,
	panel: ScrollingFrame,
	panelHolder: Frame,
	panelMore: () -> (),
	panelTile: Frame,
	panelTitle: TextLabel,
	panelStatus: TextLabel,
	panelChance: TextLabel,
	panelWhere: TextLabel,
	panelStamps: TextLabel,
	legend: ScrollingFrame,
	legendGrid: UIGridLayout,
	pop: Frame,
	popCard: Frame,
	popClose: TextButton,
	popTile: Frame,
	popLines: Frame,
	popTitle: TextLabel,
	popStatus: TextLabel,
	popChance: TextLabel,
	popWhere: TextLabel,
	popStamps: TextLabel,
}

local parts: Parts? = nil
local entries: { [string]: IndexRules.Entry } = {}
local newCats: { [string]: boolean } = {}
local tier = 1
local rarerShare: number? = nil
local rushTimes: number? = nil -- (indexOdds) Lucky Day's or a rare rush's
local milestoneRows: { IndexMilestones.Row } = {}
local ownedPets: { [string]: boolean } = {}
local ownedLooks: { [string]: boolean } = {} -- "<kind>:<id>"
local claimListeners: { (key: string) -> () } = {}
local claimAllListeners: { () -> () } = {} -- (claimAllMiddle, issue 3512)
local tab = IndexTabRules.CATS
local chipPicked: string? = nil
local picked: string? = nil
local scrolledTo = "" -- the tab and chip the list last showed: a new one starts at its top
-- (indexOneList) each card's outline, so a tap moves the picked outline without drawing the list again
local cardEdges: { [string]: CardEdge } = {}
-- (indexLegend) the card whose popout is open, each legend button's outline, each block's first card, the blocks in
-- the list's order, the block in view and the block a legend tap last jumped to
local popped: string? = nil
local legendEdges: { [string]: { edge: UIStroke?, colour: Color3, mark: ((on: boolean) -> ())? } } =
	{}
-- (legendPolish) the list's themed scroll track, made the first time the switch is seen on
local listTrack: any = nil
local blockFirst: { [string]: string } = {}
local blockKeys: { string } = {}
local blocksNow: { IndexListRules.Block } = {}
local viewKey = ""
-- (indexQuick) one draw asked for this frame; what the cards in the list were drawn from; the blocks still to draw,
-- one a frame; and a count that a newer draw raises, so an older one's waiting blocks are dropped
local queued = false
local builtSig = ""
local pending: { () -> () } = {}
local buildId = 0
local textWide: { [string]: number } = {}
local jumpKey: string? = nil

-- (indexKeep) what was drawn and is kept. A piece of a tab that is not shown is hidden and named HIDDEN, so nothing
-- that looks a header, a card's grid or a legend button up by name finds another tab's.
type CardEdge = { edge: UIStroke, colour: Color3, button: TextButton }
type KeptCard = { key: string, card: CardEdge }
type KeptBlock = {
	head: Frame?,
	headKey: string,
	shape: string,
	bands: { Frame },
	grids: { { frame: Frame, cards: { [string]: KeptCard } } },
}
type KeptPage = { look: string, blocks: { [string]: KeptBlock } }
type LegendMark = { edge: UIStroke?, colour: Color3, mark: ((on: boolean) -> ())? }
type KeptButton = { key: string, button: TextButton, row: LegendMark }
local Keep = {
	HIDDEN = "Kept",
	pages = {} :: { [string]: KeptPage },
	legends = {} :: { [string]: { [string]: KeptButton } },
	tabs = {} :: { [string]: { key: string, button: TextButton } },
	tabsBright = false, -- (indexBright) each tab is kept twice, picked and not: a tap builds neither again
	claimKey = "",
}
local backBound = false
local sizesNow: Sizes = SIZES.full
local goalsRoom = 0
local claimAllTop = false -- (claimAllTop, issue 3597) the green Claim all shows at the top row's end
local goalChip = "" -- the chip whose milestone goal the top row shows
local drawGoals: () -> ()

local redraw: () -> ()
local rowH = 60 -- design px: the tabs' and goals' row, tall enough for a 44 px tap at the screen's scale (redraw)
local chipH = 60

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, colour: Color3, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = colour
	label.TextSize = size
	label.Size = UDim2.new(1, 0, 0, size + 4)
	Kit.minText(label)
	label.Parent = parent
	return label
end

-- A word's size in design px for a box `room` design px wide: `size` when it fits with a tenth to spare, else the size
-- that does, never under `floor`. The words then shrink with the window's own UIScale, which a TextScaled floor in
-- screen px does not (issue 2663).
local function fitSize(text: string, size: number, room: number, floor: number): number
	-- measured once per word and size: a list of a hundred captions asked the engine for each on every draw
	local key = `{size}|{text}`
	local known = textWide[key]
	local wide = known
		or game:GetService("TextService")
				:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X
			* 1.1
	if known == nil then
		textWide[key] = wide
	end
	if wide <= room then
		return size
	end
	return math.max(floor, math.floor(size * room / wide))
end

local function list(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local function clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function screen(scale: number): Vector2
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return size / scale
end

-- (indexLegend) the one list with the legend and the popout in place of the side panel
local function legendOn(): boolean
	return LiveFlags.isOn(IndexListRules.FLAG) and LiveFlags.isOn(IndexLegendRules.FLAG)
end

-- (legendPolish) the legend's white pills and the list's themed scroll track
local function polishOn(): boolean
	return legendOn() and LiveFlags.isOn(Polish.pill.FLAG)
end

-- (indexNoGoals, issue 4001) no goal boxes beside the tabs. Only with the top Claim all, or a reward could not be claimed
local function noGoals(): boolean
	return LiveFlags.isOn("indexNoGoals") and legendOn() and ClaimAllButton.topOn()
end

-- (indexNoGoals) what a rarity's header says of its next reward: "+10% patience at 24", or nil when it has none left
local function nextReward(group: string): string?
	if not (noGoals() and LiveFlags.isOn(IndexMilestones.FLAG) and tab == IndexTabRules.CATS) then
		return nil
	end
	local banner = IndexMilestones.banner(milestoneRows, group)
	local row = if banner then banner.row else nil
	if banner == nil or row == nil then
		return nil
	end
	return if banner.ready then `{row.text} ready!` else `{row.text} at {row.need}`
end

-- (indexKeep) the pieces drawn are kept; only for the one list with one draw a frame
local function keepOn(): boolean
	return LiveFlags.isOn(IndexKeepRules.FLAG)
		and LiveFlags.isOn(IndexListRules.FLAG)
		and LiveFlags.isOn(QUICK_FLAG)
end

local closePop: () -> ()

-- (indexQuick) one draw at the end of the frame, however many of the Index's setters asked for it
local function queueRedraw()
	if not LiveFlags.isOn(QUICK_FLAG) then
		redraw()
		return
	end
	if queued then
		return
	end
	queued = true
	task.defer(function()
		queued = false
		redraw()
	end)
end

local function edgeOf(rarity: string): Color3
	return Kit.RARITY_RIM[rarity] or Kit.RARITY[rarity] or Kit.INK
end

-- The crates a player can get now, each with its chance list: the same lists the crate window shows before opening.
local function cratesInPlay(): { IndexTabRules.CrateOdds }
	local kinds = { "normal", CrateRules.ROYAL_KIND, "star" }
	if LiveFlags.isOn(CrateRules.GIFT_FLAG) then
		table.insert(kinds, CrateRules.GIFT_KIND)
	end
	if CrateRules.kindsOn() then
		table.insert(kinds, CrateRules.GARDEN_KIND)
	end
	local out: { IndexTabRules.CrateOdds } = {}
	for _, kind in kinds do
		local name = if kind == "star" then "Star crate" else CrateRules.nameOf(kind)
		if LiveFlags.isOn(TrueWordsRules.FLAG) then
			name = CrateViewRules.title(kind) -- (trueWords) the Gift Crate by its name, not "Crate"
		end
		table.insert(out, { name = name, odds = CrateRules.odds(kind) })
	end
	return out
end

-- (indexOdds, issue 4464) The Snow Crate and its chances while the winter event that gives it runs, else none.
local function eventCrates(): { IndexTabRules.CrateOdds }
	if
		IndexTabRules.noEvent()
		or not LiveFlags.isOn(IndexTabRules.ODDS_FLAG)
		or not LiveFlags.isOn(CrateRules.SNOW_FLAG)
		or Workspace:GetAttribute(ChristmasRules.ON_ATTRIBUTE) ~= true
	then
		return {}
	end
	local kind = CrateRules.SNOW_KIND
	return { { name = CrateRules.nameOf(kind), odds = CrateRules.odds(kind) } }
end

-- The Winter Bells event's pets while it runs (the server sets the Workspace attribute), else nil. (indexNoEvent) None.
local function petEvent(): IndexTabRules.EventList?
	if IndexTabRules.noEvent() or Workspace:GetAttribute(ChristmasRules.ON_ATTRIBUTE) ~= true then
		return nil
	end
	local ids: { string } = {}
	for _, item in ChristmasRules.ITEMS do
		if item.kind == "pet" then
			table.insert(ids, item.id)
		end
	end
	ids = IndexTabRules.withCrates(ids, eventCrates())
	-- (eventGacha) the snow globe's chance for each item it can give, as its card shows them before any roll
	local chances: { [string]: string }? = nil
	if LiveFlags.isOn(EventGachaRules.FLAG) then
		local lines: { [string]: string } = {}
		for _, line in EventGachaRules.odds() do
			lines[line.id] = `Snow globe {EventGachaRules.percentText(line.percent)}`
		end
		chances = lines
	end
	return { title = "Winter Bells", ids = ids, chances = chances }
end

-- Every look the game has (PassWearRules.ITEMS), with where it comes from: the CatPass, a pack, or the Winter Bells shop
-- ((indexNoEvent) the Cosmetic Crate, for each look it holds).
local function looks(): { IndexTabRules.Cosmetic }
	local out: { IndexTabRules.Cosmetic } = {}
	local noEvent = IndexTabRules.noEvent()
	-- the crate's own card reads the same attribute, so both show one chance
	local crateOwned = if noEvent
		then CosmeticCrateRules.readOwned(
			Players.LocalPlayer:GetAttribute(CosmeticCrateRules.OWNED_ATTRIBUTE)
		)
		else {}
	for _, kind in PassWearRules.KINDS do
		local ids: { string } = PassWearRules.ITEMS[kind] or {}
		for _, id in ids do
			if PassWearRules.isBuilt(kind, id) then
				continue -- (wallLooks, issue 2578) a build's wall look: the Build window has it, not a collection
			end
			if PassWearRules.isPattern(kind, id) then
				continue -- (patternLooks, issue 2997) a coin look: the Looks window sells it, not a collection
			end
			if PassWearRules.isRoof(kind, id) then
				continue -- (roofSplit, issue 3924) it comes with its look, not one more to collect
			end
			if
				not PassWearRules.listed(id, LiveFlags.isOn(PassWearRules.ACCESSORY_FLAG))
				and not ownedLooks[`{kind}:{id}`]
				and not (noEvent and CosmeticCrateRules.lookOf(id))
			then
				-- (petAccessories, issue 2995) the accessories show once their switch is on, and a CatPass season's
				-- looks (issue 4769) while it runs; an owned one always
				continue
			end
			local shop = ChristmasRules.itemOf(id)
			local christmas = PassWearRules.isChristmas(kind, id)
			local pack = if PassWearRules.isPack(kind, id)
				then LooksPackRules.packOf(LooksPackRules.packFor(id))
				else nil
			local packName: string? = if pack then pack.name else nil
			local look: IndexTabRules.Cosmetic = {
				id = id,
				kind = kind,
				name = PassWearRules.NAMES[id] or id,
				icon = if christmas
					then `Bells{id}`
					elseif kind == "theme" then `Theme{id}`
					else `Outfit{id}`,
				where = if CosmeticCrateRules.on() and CosmeticCrateRules.lookOf(id)
					then IndexTabRules.LOOK_WHERE -- (cosmeticCrates, issue 4743)
					elseif christmas and shop then `The Winter Bells shop, {shop.price} bells`
					elseif packName then `The Shop: the {packName}` -- (looksPacks, issue 2361)
					else "The CatPass: reach its level",
				event = christmas,
			}
			table.insert(out, if noEvent then IndexTabRules.crateLook(look, crateOwned) else look)
		end
	end
	return out
end

-- The page for tab `name` with chip `chip` (or the tab's first).
local function pageOf(name: string, chip: string?): IndexTabRules.Page
	if name == IndexTabRules.COSMETICS then
		local event = petEvent()
		local list = looks()
		local rolled = if event then event.chances else nil
		if rolled then
			for _, look in list do
				look.chance = if look.event then rolled[look.id] else nil
			end
		end
		return IndexTabRules.cosmeticPage(
			ownedLooks,
			chip,
			list,
			if event then event.title else nil
		)
	end
	if name == IndexTabRules.PETS then
		local crates = cratesInPlay()
		for _, crate in eventCrates() do
			table.insert(crates, crate)
		end
		return IndexTabRules.petPage(
			ownedPets,
			chip,
			crates,
			CrateRules.rarityOf,
			petEvent(),
			nil,
			IndexTabRules.noEvent()
		)
	end
	return IndexTabRules.catPage(
		entries,
		chip,
		newCats,
		CatRules.roster(),
		CatRules.specialCats(),
		LiveFlags.isOn("specialVisitors")
	)
end

local function page(): IndexTabRules.Page
	return pageOf(tab, chipPicked)
end

local function itemOf(shown: IndexTabRules.Page, id: string?): IndexTabRules.Item?
	for _, section in shown.sections do
		for _, item in section.items do
			if item.id == id then
				return item
			end
		end
	end
	local first = shown.sections[1]
	return if first then first.items[1] else nil
end

-- (indexThin) A tab on a phone: picture, name and count on one line in a thin bar, in the middle of a clear button that
-- is a full tap tall. What fits is worked out in Thin.fit.
local function drawThinTab(button: TextButton, name: string, countText: string, width: number)
	local on = name == tab
	button.Size = UDim2.fromOffset(width, Thin.tap)
	button.BackgroundTransparency = 1
	local face = frame("Face", button)
	face.AnchorPoint = Vector2.new(0, 0.5)
	face.Position = UDim2.fromScale(0, 0.5)
	face.Size = UDim2.new(1, 0, 0, Thin.ROW)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = if on then TAB_ON else Kit.WHITE
	Kit.corner(face, UDim.new(0, 12))
	Kit.stroke(face, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if Bright.on() then
		Polish.bright.paint(face, if on then Polish.bright.YELLOW else Polish.bright.BLUE)
	end

	local countW = Thin.wide(countText, Thin.COUNT)
	local room = width - Thin.EDGE * 2 - (if Thin.counts then countW + Thin.GAP else 0)
	local left = Thin.EDGE
	local picName = TabPics.ICONS[name]
	if Thin.pictures and picName then
		local pic = frame("TabPic", face)
		pic.AnchorPoint = Vector2.new(0, 0.5)
		pic.Position = UDim2.new(0, left, 0.5, 0)
		pic.Size = UDim2.fromOffset(Thin.PIC, Thin.PIC)
		Icons.draw(picName, pic)
		left += Thin.PIC + Thin.GAP
		room -= Thin.PIC + Thin.GAP
	end
	local colour = if on then Kit.WHITE else Kit.INK
	local label = words("Name", face, colour, Thin.NAME)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Position = UDim2.fromOffset(left, 0)
	label.Size = UDim2.new(0, room, 1, 0)
	SmallFit.keep(label, Kit.keepText(Thin.name))
	Kit.keepSmall(label, Thin.name) -- (bigTextTrue, issue 4673) the room is measured for this size
	label.Text = name
	if Bright.on() then
		Bright.word(label)
	end
	if not Thin.counts then
		return
	end
	local count = words("Count", face, colour, Thin.COUNT)
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -Thin.EDGE, 0, 0)
	count.Size = UDim2.new(0, countW, 1, 0)
	SmallFit.keep(count, Kit.keepText(Thin.COUNT))
	Kit.keepSmall(count, Thin.COUNT)
	count.Text = countText
	if Bright.on() then
		Bright.word(count)
	end
end

-- A tab: its name over its count. The tab shown is ink with white words.
local function drawTab(
	name: string,
	have: number,
	total: number,
	order: number,
	width: number,
	row: Frame
): TextButton
	local on = name == tab
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.LayoutOrder = order
	button.Activated:Connect(function()
		if tab ~= name then
			closePop()
			tab = name
			chipPicked = nil
			picked = nil
			redraw()
		end
	end)
	if Thin.now then
		drawThinTab(button, name, IndexTabRules.countText(have, total), width)
		button.Parent = row
		return button
	end
	button.Size = UDim2.fromOffset(width, rowH)
	button.BackgroundColor3 = if on then TAB_ON else Kit.WHITE
	Kit.corner(button, UDim.new(0, 14))
	local edge = Kit.stroke(button, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	button.Parent = row
	local colour = if on then Kit.WHITE else Kit.INK
	local label = words("Name", button, colour, 22)
	label.Position = UDim2.fromOffset(0, 6)
	label.Text = name
	local count = words("Count", button, colour, 19)
	count.AnchorPoint = Vector2.new(0, 1)
	count.Position = UDim2.new(0, 0, 1, -4)
	count.Text = IndexTabRules.countText(have, total)
	if Bright.on() then
		Polish.bright.paint(button, if on then Polish.bright.YELLOW else Polish.bright.BLUE)
		Bright.word(label)
		Bright.word(count)
	end
	-- (tabPics, issue 4263) the tab's picture at its left, the name and count in the room beside it: a child who cannot
	-- read still tells the tabs apart. The name shrinks to fit (never under FLOOR); the tabs are one width, so where
	-- the longest name has no room at FLOOR every tab stays words only, never some with a picture and some without.
	local picName = TabPics.ICONS[name]
	local side = rowH - 18
	local roomy = picName ~= nil and LiveFlags.isOn(TabPics.FLAG)
	if roomy then
		for _, other in IndexTabRules.TABS do
			if width < TabPics.need(other, TabPics.FLOOR, side) then
				roomy = false
			end
		end
	end
	if picName and roomy then
		local pic = Instance.new("Frame")
		pic.Name = "TabPic"
		pic.BackgroundTransparency = 1
		pic.AnchorPoint = Vector2.new(0, 0.5)
		pic.Position = UDim2.new(0, TabPics.EDGE, 0.5, 0)
		pic.Size = UDim2.fromOffset(side, side)
		pic.Active = false
		pic.Parent = button
		Icons.draw(picName, pic)
		local taken = TabPics.EDGE + side + TabPics.GAP
		label.Position = UDim2.fromOffset(taken, 6)
		label.Size = UDim2.new(1, -taken - TabPics.EDGE, 0, label.Size.Y.Offset)
		label.TextSize = fitSize(name, 22, width - taken - TabPics.EDGE, TabPics.FLOOR)
		local _, short = Kit.screenScale()
		if short then
			Kit.keepSmall(label, label.TextSize) -- (bigTextTrue, issue 4512) beside its picture, as measured
		end
		count.Position = UDim2.new(0, taken, 1, -4)
		count.Size = UDim2.new(1, -taken - TabPics.EDGE, 0, count.Size.Y.Offset)
	end
	return button
end

-- A rarity chip: its name, its count and a bar. The chip shown has a white edge and a darker face.
local function drawChip(
	chip: IndexTabRules.Chip,
	on: boolean,
	order: number,
	width: number,
	_s: Sizes,
	row: Frame
)
	local fill = if chip.key == IndexTabRules.EVENT
		then EVENT
		else Kit.RARITY[chip.key] or LOOK_FILL[chip.key] or Kit.RARITY.Common
	local button = Instance.new("TextButton")
	button.Name = chip.key
	button.Text = ""
	button.LayoutOrder = order
	button.Size = UDim2.fromOffset(width, chipH)
	button.BackgroundColor3 = if on then fill else fill:Lerp(Kit.WHITE, 0.45)
	Kit.corner(button, UDim.new(0, 12))
	local edge = Kit.stroke(button, if on then 4 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if on then Kit.INK else edgeOf(chip.key)
	button.Parent = row
	local name = Kit.outlined("Name", button)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.Position = UDim2.fromOffset(0, 3)
	name.Size = UDim2.new(1, 0, 0, 22)
	Kit.shrinkToFit(name, 20)
	name.Text = chip.key
	local count = Kit.outlined("Count", button)
	count.AutomaticSize = Enum.AutomaticSize.None
	count.Position = UDim2.fromOffset(0, 24)
	count.Size = UDim2.new(1, 0, 0, 20)
	Kit.shrinkToFit(count, 19)
	count.Text = IndexTabRules.countText(chip.have, chip.total)
	local track = frame("Track", button)
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.new(0.5, 0, 1, -6)
	track.Size = UDim2.new(1, -20, 0, BAR)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = TRACK
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2)
	local share = IndexTabRules.share(chip.have, chip.total)
	local bar = frame("Fill", track)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = Kit.WHITE
	bar.Size = if share > 0
		then UDim2.fromScale(math.max(share, 0.08), 1)
		else UDim2.fromScale(0, 1)
	Kit.corner(bar, UDim.new(0.5, 0))
	button.Activated:Connect(function()
		if chipPicked ~= chip.key then
			chipPicked = chip.key
			picked = nil
			redraw()
		end
	end)
end

-- A milestone goal beside the tabs: the group, how far along and its reward, with Claim once reached.
local function drawGoal(
	group: string,
	say: string,
	rows: { IndexMilestones.Row },
	order: number,
	_s: Sizes,
	room: number
)
	local p = parts
	local banner = IndexMilestones.banner(rows, group)
	if p == nil or banner == nil then
		return
	end
	local pill = frame(`Goal{order}`, p.goals)
	pill.LayoutOrder = order
	pill.Size = UDim2.fromOffset(room, rowH)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = Kit.WHITE
	Kit.corner(pill, UDim.new(0, 14))
	local edge = Kit.stroke(pill, 3)
	edge.Color = Kit.line()
	-- (claimAllTop) beside the Claim all at the top the goal has no Claim of its own: one green button claims them all
	local claimW = if banner.ready and not claimAllTop then 100 else 0
	local head = words("Head", pill, Kit.INK, 20)
	head.AutomaticSize = Enum.AutomaticSize.None
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.Position = UDim2.fromOffset(12, 6)
	head.Size = UDim2.new(1, -24 - claimW, 0, 22)
	local headText = if banner.complete
		then `{say} {banner.have}/{banner.need} all done`
		else `{say} {banner.have}/{banner.need}`
	if LiveFlags.isOn(IndexListRules.FLAG) then
		-- (issue 2709) sized in design px: beside a Claim on an iPad mini "Common 12/12" ran past its box at the floor
		head.TextScaled = false
		head.TextWrapped = false
		head.TextTruncate = Enum.TextTruncate.None
		head.TextSize = fitSize(headText, 20, room - 24 - claimW, 14)
	else
		Kit.shrinkToFit(head, 20)
	end
	head.Text = headText
	local reward = words("Reward", pill, Kit.INK_SOFT, 19)
	reward.FontFace = Kit.BODY_FACE
	reward.AutomaticSize = Enum.AutomaticSize.None
	reward.TextXAlignment = Enum.TextXAlignment.Left
	reward.Position = UDim2.fromOffset(12, 28)
	reward.Size = UDim2.new(1, -24 - claimW, 0, 22)
	local row = banner.row
	local rewardText = if row then row.text else ""
	if LiveFlags.isOn(IndexListRules.FLAG) then
		-- (issue 2872) as the head above: on a Fire 7 and an A06 "a Royal Crate and 4,000 coins" was cut with "..."
		-- at shrinkToFit's floor; Fredoka's widths run wider than the body font's, so the size errs small
		reward.TextScaled = false
		reward.TextWrapped = false
		reward.TextTruncate = Enum.TextTruncate.None
		reward.TextSize = fitSize(rewardText, 19, room - 24 - claimW, 12)
	else
		Kit.shrinkToFit(reward, 19)
	end
	reward.Text = rewardText
	if banner.ready and row and claimW > 0 then
		local key = row.key
		local claim = Window.button("Claim", "Claim", pill, CLAIM_TOP, CLAIM_BOTTOM)
		claim.AnchorPoint = Vector2.new(1, 0.5)
		claim.Position = UDim2.new(1, -6, 0.5, 0)
		claim.Size = UDim2.fromOffset(claimW - 8, rowH - 8)
		claim.TextSize = 20
		claim.Activated:Connect(function()
			for _, listener in claimListeners do
				task.spawn(listener, key)
			end
		end)
	end
end

-- (indexOneList) a caption's size in design px: the card's own size when the word fits with a tenth to spare (a phone
-- draws a little wider than the gate), else the size that does, never under CAPTION_FLOOR (as CatIndex, issue 2663).
local function captionSize(text: string, s: Sizes): number
	return fitSize(text, s.cardText, s.cardW - 8 - 2, CAPTION_FLOOR)
end

local pickInList: (item: IndexTabRules.Item) -> ()

local function drawCard(
	item: IndexTabRules.Item,
	event: boolean,
	order: number,
	s: Sizes,
	grid: Frame
)
	-- (indexLegend) no card is picked until one is tapped: the outline marks the card whose popout is open
	local on = if legendOn() then item.id == popped else item.id == picked
	local button = Instance.new("TextButton")
	button.Name = item.id
	button.Text = ""
	button.LayoutOrder = order
	button.BackgroundColor3 = if item.found then Kit.WHITE else UNKNOWN
	Kit.corner(button, UDim.new(0, 14))
	local edge = Kit.stroke(button, if on then 5 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	-- the picked card wears the ink outline, thicker, so it reads on the cream window
	local rim = if event then EVENT else edgeOf(item.rarity)
	edge.Color = if on then Kit.INK else rim
	if item.found and Bright.on() then
		local face =
			Polish.bright.of(if event then EVENT else Kit.RARITY[item.rarity] or Bright.LOOK)
		Polish.bright.paint(button, face)
		rim = face.rim
		edge.Color = if on then Kit.INK else rim
	end
	cardEdges[item.id] = { edge = edge, colour = rim, button = button }
	button.Parent = grid
	local tile = frame("Tile", button)
	tile.AnchorPoint = Vector2.new(0.5, 0)
	tile.Position = UDim2.new(0.5, 0, 0, 8)
	tile.Size = UDim2.fromOffset(s.tile, s.tile)
	if item.found and item.icon then
		Icons.draw(item.icon, tile)
	elseif item.found then
		Portraits.draw(item.id, item.rarity, tile)
	else
		local mark = words("Mark", tile, UNKNOWN_MARK, math.floor(s.tile * 0.7))
		mark.Size = UDim2.fromScale(1, 1)
		mark.Text = "?"
	end
	local caption =
		words("Caption", button, if item.found then Kit.INK else UNKNOWN_MARK, s.cardText)
	caption.AutomaticSize = Enum.AutomaticSize.None
	caption.AnchorPoint = Vector2.new(0.5, 1)
	caption.Position = UDim2.new(0.5, 0, 1, -4)
	caption.Size = UDim2.new(1, -8, 0, s.cardText + 4)
	if LiveFlags.isOn(IndexListRules.FLAG) then
		-- (issue 2663) sized in design px, never TextScaled, so the window's own scale shrinks the words with the card
		caption.TextScaled = false
		caption.TextWrapped = false
		caption.TextTruncate = Enum.TextTruncate.None
		caption.TextSize = captionSize(item.name, s)
	else
		Kit.shrinkToFit(caption, s.cardText)
	end
	caption.Text = item.name
	if item.found and Bright.on() then
		Bright.word(caption)
	end
	if LiveFlags.isOn("menuTidy") and LiveFlags.isOn(IndexListRules.FLAG) then
		-- (issue 4372) the name with its spaces ("Lilac Cloud"), and over two rows where one is wider than the card, the
		-- picture a little smaller to make room: "Marshmallow" lost both its ends
		local name = CatRules.displayName(item.name)
		local rows = if fitSize(name, s.cardText, s.cardW - 8, 1) < s.cardText
			then IndexListRules.twoRows(name)
			else nil
		local rowSize = s.cardText
		if rows then
			-- (issue 4985) a row wider than the card ("Gingerbread") is drawn smaller; the floor goes before the words do
			for row in string.gmatch(rows, "[^\n]+") do
				rowSize = math.min(rowSize, fitSize(row, s.cardText, s.cardW - 8, CAPTION_FLOOR))
			end
			if rowSize < s.cardText then
				SmallFit.keep(caption, rowSize)
			end
		end
		caption.Text = rows or name
		if rows then
			-- (bigTextTrue, issue 4512) on a phone the name keeps its size, so the picture keeps its own
			local held = Comfort.textAdded() > 0 and select(2, Kit.screenScale())
			local high = 2 * math.ceil(if held then s.cardText else Kit.drawnSize(s.cardText)) + 4
			caption.TextSize = rowSize
			caption.Size = UDim2.new(1, -8, 0, high)
			local side = math.min(s.tile, s.cardH - 8 - high - 4)
			tile.Size = UDim2.fromOffset(side, side)
		end
	end
	if select(2, Kit.screenScale()) and not caption.TextScaled then
		Kit.keepSmall(caption, caption.TextSize) -- (bigTextTrue, issue 4512) as wide as it was measured
	end
	if item.isNew then
		-- (issue 2398) the chip sits across the card's top edge, above the picture, so "New!" never hides the cat
		local chip = frame("New", button)
		chip.AnchorPoint = Vector2.new(0.5, 0.5)
		chip.Position = UDim2.fromScale(0.5, 0)
		chip.Size = UDim2.fromOffset(78, NEW_H) -- half of it reaches up into the gap, never to the caption above
		chip.BackgroundTransparency = 0
		chip.BackgroundColor3 = NEW_PINK
		chip.ZIndex = 4
		Kit.corner(chip, UDim.new(0.5, 0))
		Kit.stroke(chip, 2)
		local text = Kit.outlined("Text", chip)
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.Position = UDim2.fromScale(0.5, 0.5)
		text.TextSize = Kit.pillText(19, NEW_H, 3) -- (textSizeFit, issue 2982) inside the chip's round ends
		local _, short = Kit.screenScale()
		if short then
			Kit.keepSmall(text, 19) -- (bigTextTrue, issue 4512) the chip's height is set
		end
		text.ZIndex = 5
		text.Text = "New!"
	end
	button.Activated:Connect(function()
		if LiveFlags.isOn(IndexListRules.FLAG) then
			-- a kept card may be older than what it stands for (a cat washed again, a new resident, a look's new chance)
			local now = IndexListRules.itemOf(blocksNow, item.id)
			pickInList(if now and now.id == item.id then now else item)
			return
		end
		picked = item.id
		redraw()
	end)
end

local function drawBand(
	section: IndexTabRules.Section,
	order: number,
	s: Sizes,
	scroll: ScrollingFrame
): Frame
	local head = frame(`Section{order}`, scroll)
	head.LayoutOrder = order
	head.Size = UDim2.new(1, -Polish.barRoom, 0, s.section)
	head.BackgroundTransparency = 0
	head.BackgroundColor3 = if section.event then EVENT else Kit.INK
	Kit.corner(head, UDim.new(0, 10))
	local title = Kit.outlined("Title", head)
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, 12, 0.5, 0)
	title.TextSize = 20
	title.Text = if section.event then `{section.title} • Event` else section.title
	return head
end

local function drawGrid(
	items: { IndexTabRules.Item },
	event: boolean,
	order: number,
	s: Sizes,
	scroll: ScrollingFrame
): Frame
	local grid = frame(`Grid{order}`, scroll)
	grid.LayoutOrder = order
	grid.Size = UDim2.new(1, -Polish.barRoom, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	local pad = Instance.new("UIPadding")
	-- the top row's New! chips stand half above their cards (issue 2398): room for them under the section's band
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, NEW_ROOM), UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.Parent = grid
	local layout = Instance.new("UIGridLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.CellSize = UDim2.fromOffset(s.cardW, s.cardH)
	layout.CellPadding = UDim2.fromOffset(GAP, GAP)
	layout.Parent = grid
	for index, item in items do
		drawCard(item, event, index, s, grid)
	end
	return grid
end

local function drawSection(
	section: IndexTabRules.Section,
	order: number,
	s: Sizes,
	scroll: ScrollingFrame
)
	drawBand(section, order * 2, s, scroll)
	drawGrid(section.items, section.event, order * 2 + 1, s, scroll)
end

-- (indexOneList) a rarity's header in the one list: a band in the rarity's colour, its name on the left and its
-- count on the right in outlined white, and a bar of how many are found along the bottom, so it reads like the chip
-- it replaces and divides the list by colour alone.
local function drawHeader(
	block: IndexListRules.Block,
	order: number,
	s: Sizes,
	headerW: number, -- design px: the header's width (for the next reward's words)
	scroll: ScrollingFrame
): Frame
	local fill = if block.event
		then EVENT
		else Kit.RARITY[block.key] or LOOK_FILL[block.key] or Kit.RARITY.Common
	local head = frame(`Head{block.key}`, scroll)
	head.LayoutOrder = order
	head.Size =
		UDim2.new(1, -Polish.barRoom, 0, if Thin.now then Thin.HEAD else s.section + HEAD_EXTRA)
	head.BackgroundTransparency = 0
	head.BackgroundColor3 = fill
	Kit.corner(head, UDim.new(0, 12))
	local edge = Kit.stroke(head, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if block.event then Kit.INK else edgeOf(block.key)
	local bright = Bright.on()
	if bright then
		Polish.bright.paint(head, Polish.bright.of(fill))
	end
	local under = bright and not Thin.now -- the count stands before the bar, on the line under the name
	local thinBar = bright and Thin.now and block.total > 0
	local countW = if under then 0 else 90
	local name = Kit.outlined("Name", head)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Position = UDim2.fromOffset(14, 4)
	name.Size = UDim2.new(1, -28 - countW, 0, 24)
	Kit.shrinkToFit(name, 22)
	name.Text = block.title
	local count = Kit.outlined("Count", head)
	count.AutomaticSize = Enum.AutomaticSize.None
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -14, 0, 4)
	count.Size = UDim2.fromOffset(countW, 24)
	count.TextSize = 21
	count.Text = IndexTabRules.countText(block.have, block.total)
	if under then
		head.Size += UDim2.fromOffset(0, Bright.TALLER)
		count.TextSize = 19
		count.TextXAlignment = Enum.TextXAlignment.Left
		count.AnchorPoint = Vector2.new(0, 1)
		count.Position = UDim2.new(0, 14, 1, -2)
		count.Size = UDim2.fromOffset(Bright.COUNT_W, 24)
	end
	local reward = nextReward(block.key)
	if reward then
		-- (indexNoGoals) the next reward right after the name: a gift and what it is, sized to the room before the count
		local nameW = game:GetService("TextService")
			:GetTextSize(block.title, 22, Kit.FONT, Vector2.new(10000, 1000)).X * 1.1
		local left = 14 + math.ceil(nameW) + 10
		local top = 4
		local pic = frame("NextPic", head)
		pic.Position = UDim2.fromOffset(left, 4)
		pic.Size = UDim2.fromOffset(24, 24)
		Icons.draw("Gift", pic)
		local beside = 30 + (if under then 0 else 70) + 14 + 6 -- 70: the count's own words ("24/24") in its box
		local size = fitSize(reward, 19, headerW - left - beside, 1)
		if thinBar then
			-- the bar beside the count only where the reward keeps its size and its line
			local less = beside + Bright.THIN_BAR + 8
			if fitSize(reward, 19, headerW - left - less, 1) >= 19 then
				beside = less
			else
				thinBar = false
			end
		end
		-- (menuTidy, issue 4372) no word is drawn under the text floor, so a line fitted smaller than that ran past its
		-- end: "a Royal Crate and 2,000 coins at 6" on a phone
		if size < (if LiveFlags.isOn("menuTidy") then 19 else 14) then
			-- a small phone with a long name or reward: a line of its own under the name
			left, beside = 14, 30 + 14
			size = fitSize(reward, 19, headerW - left - beside, 12)
			top = 28
			head.Size += UDim2.fromOffset(0, 24)
			pic.Position = UDim2.fromOffset(left, top)
		end
		local say = Kit.outlined("Next", head)
		say.AutomaticSize = Enum.AutomaticSize.None
		say.TextXAlignment = Enum.TextXAlignment.Left
		say.Position = UDim2.fromOffset(left + 30, top)
		say.Size = UDim2.new(1, -left - beside, 0, 24)
		say.TextSize = size
		say.Text = reward
	end
	head:SetAttribute("DesignH", head.Size.Y.Offset)
	if bright then
		if under or thinBar then
			local wide = Bright.COUNT_W + 8
			local track = Polish.bright.track(if thinBar then "ThinTrack" else "Track", head)
			track.AnchorPoint = Vector2.new(1, 1)
			track.Position = UDim2.new(1, -14, 1, -6)
			track.Size = UDim2.new(1, -28 - wide, 0, Bright.BAR)
			if thinBar then
				track.AnchorPoint = Vector2.new(1, 0)
				track.Position = UDim2.new(1, -14, 0, 8)
				track.Size = UDim2.fromOffset(Bright.THIN_BAR, Bright.BAR)
				count.Position = UDim2.new(1, -14 - Bright.THIN_BAR - 8, 0, 4)
			end
			Polish.round.set(
				track:FindFirstChild("Fill") :: Frame,
				IndexTabRules.share(block.have, block.total)
			)
		end
		return head
	end
	if Thin.now then
		return head -- (indexThin) no bar of its own: the legend's button for this rarity has the same one
	end
	local track = frame("Track", head)
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.new(0.5, 0, 1, -6)
	track.Size = UDim2.new(1, -28, 0, BAR)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = TRACK
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2)
	local share = IndexTabRules.share(block.have, block.total)
	local bar = frame("Fill", track)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = Kit.WHITE
	bar.Size = if share > 0
		then UDim2.fromScale(math.max(share, 0.04), 1)
		else UDim2.fromScale(0, 1)
	Kit.corner(bar, UDim.new(0.5, 0))
	return head
end

-- (indexKeep) a block of the one list brought up to date: its header, bands and cards are built only where missing or
-- changed, the rest stay and take their place in the list's order.
local function keepBlock(
	page: KeptPage,
	block: IndexListRules.Block,
	first: number,
	s: Sizes,
	headerW: number,
	scroll: ScrollingFrame
)
	local shape = IndexKeepRules.shapeKey(block)
	local before: KeptBlock? = page.blocks[block.key]
	local kept: KeptBlock = before
		or { head = nil :: Frame?, headKey = "", shape = shape, bands = {}, grids = {} }
	page.blocks[block.key] = kept
	local at = first + 1
	local headKey =
		`{IndexKeepRules.headKey(block, nextReward(block.key), headerW)}|{Thin.now}|{Bright.on()}`
	local oldHead = kept.head
	if oldHead and kept.headKey ~= headKey then
		oldHead:Destroy()
		oldHead = nil
	end
	local head: Frame = oldHead or drawHeader(block, at, s, headerW, scroll)
	kept.head = head
	kept.headKey = headKey
	head.Name = `Head{block.key}`
	head.LayoutOrder = at
	head.Visible = true
	if kept.shape ~= shape then
		for _, band in kept.bands do
			band:Destroy()
		end
		for _, grid in kept.grids do
			grid.frame:Destroy()
		end
		kept.shape, kept.bands, kept.grids = shape, {}, {}
	end
	for index, section in block.sections do
		if block.bands then
			at += 1
			local old: Frame? = kept.bands[index]
			local band = old or drawBand(section, at, s, scroll)
			kept.bands[index] = band
			band.Name = `Section{at}`
			band.LayoutOrder = at
			band.Visible = true
		end
		at += 1
		local grid = kept.grids[index]
		if grid == nil then
			grid = { frame = drawGrid({}, section.event, at, s, scroll), cards = {} }
			kept.grids[index] = grid
		end
		grid.frame.Name = `Grid{at}`
		grid.frame.LayoutOrder = at
		grid.frame.Visible = true
		local old = grid.cards
		local stays: { [string]: boolean } = {}
		local cards: { [string]: KeptCard } = {}
		local ids = IndexKeepRules.cardIds(section.items)
		for order, item in section.items do
			local id = ids[order]
			local key = `{IndexKeepRules.cardKey(item)}|{Bright.on()}`
			local card: KeptCard? = old[id]
			if card and card.key == key then
				stays[id] = true
				card.card.button.LayoutOrder = order
				cardEdges[item.id] = card.card
				cards[id] = card
			else
				drawCard(item, section.event, order, s, grid.frame)
				cards[id] = { key = key, card = cardEdges[item.id] }
			end
		end
		for id, gone in old do
			if not stays[id] then
				gone.card.button:Destroy()
			end
		end
		grid.cards = cards
	end
end

-- (indexKeep) every piece of a kept block, hidden or gone
local function dropBlock(block: KeptBlock, destroy: boolean)
	local pieces: { Frame } = table.clone(block.bands)
	if block.head then
		table.insert(pieces, block.head)
	end
	for _, grid in block.grids do
		table.insert(pieces, grid.frame)
	end
	for _, piece in pieces do
		if destroy then
			piece:Destroy()
		else
			piece.Visible = false
			piece.Name = Keep.HIDDEN
		end
	end
end

-- (indexKeep) the list made ready for tab `name` with these `blocks`: the other tabs' blocks are hidden, and a block
-- that is gone, or a page drawn for another size, is destroyed. `look`: the size its cards were drawn for.
local function keepPage(name: string, look: string, blocks: { IndexListRules.Block }): KeptPage
	for other, page in Keep.pages do
		if other ~= name then
			for _, block in page.blocks do
				dropBlock(block, false)
			end
		end
	end
	local page: KeptPage? = Keep.pages[name]
	if page and page.look ~= look then
		for _, block in page.blocks do
			dropBlock(block, true)
		end
		page = nil
	end
	local now: KeptPage = page or { look = look, blocks = {} }
	Keep.pages[name] = now
	local wanted: { [string]: boolean } = {}
	for _, block in blocks do
		wanted[block.key] = true
	end
	for key, block in now.blocks do
		if not wanted[key] then
			dropBlock(block, true)
			now.blocks[key] = nil
		end
	end
	return now
end

local function drawPanel(item: IndexTabRules.Item?, s: Sizes, portrait: number?)
	local p = parts
	if p == nil then
		return
	end
	local side = portrait or s.portrait
	-- (edgeRoom) a portrait of 0 leaves the picture out: the picked card beside the panel shows it already
	p.panelTile.Visible = side > 0
	p.panelTile.Size = UDim2.fromOffset(side, side)
	clear(p.panelTile)
	if item == nil then
		p.panelTitle.Text = ""
		p.panelStatus.Text = ""
		p.panelChance.Text = ""
		p.panelWhere.Text = ""
		p.panelStamps.Text = ""
		return
	end
	if item.found and item.icon then
		Icons.draw(item.icon, p.panelTile)
	elseif item.found then
		Portraits.draw(item.id, item.rarity, p.panelTile)
	else
		local face = frame("Unknown", p.panelTile)
		face.Size = UDim2.fromScale(1, 1)
		face.BackgroundTransparency = 0
		face.BackgroundColor3 = UNKNOWN
		Kit.corner(face, UDim.new(0.14, 0))
		local edge = Kit.stroke(face, 4)
		edge.Color = edgeOf(item.rarity)
		local mark = words("Mark", face, UNKNOWN_MARK, math.floor(side * 0.6))
		mark.Size = UDim2.fromScale(1, 1)
		mark.Text = "?"
	end
	local detail = if tab == IndexTabRules.CATS
		then IndexTabRules.catDetail(item, tier, rarerShare, rushTimes)
		else IndexTabRules.itemDetail(item, "pet") -- a cosmetic brings its own status line
	p.panelTitle.Text = if LiveFlags.isOn("menuTidy")
		then CatRules.displayName(detail.title)
		else detail.title
	p.panelStatus.Text = detail.status
	p.panelStatus.TextColor3 = edgeOf(item.rarity):Lerp(Kit.INK, 0.35)
	p.panelChance.Text = detail.chance
	p.panelWhere.Text = `Where: {detail.where}`
	local stamps = {}
	if item.washed then
		table.insert(stamps, "Washed")
	end
	if item.resident then
		table.insert(stamps, "Resident")
	end
	p.panelStamps.Text = table.concat(stamps, " and ")
	-- (edgeRoom) an empty stamps line takes no room
	p.panelStamps.Visible = #stamps > 0 or not LiveFlags.isOn(MoreBelowRules.FLAG)
	if portrait == nil and LiveFlags.isOn(MoreBelowRules.FLAG) then
		-- (edgeRoom, issue 2764) on a short screen the words ran past the panel's foot ("Not random: you choose it" on
		-- an iPhone 14): the picture shrinks by what is over, down to PANEL_PIC_MIN, once the lines are laid out; where
		-- that is not enough the picture goes (the picked card shows it), and past that the panel scrolls under its mark.
		-- The words never go under the text floor.
		local shown: IndexTabRules.Item = item
		local id = shown.id
		task.defer(function()
			local q = parts
			if q == nil or picked ~= id then
				return
			end
			local layout = q.panel:FindFirstChildOfClass("UIListLayout")
			local k = if q.panelTile.AbsoluteSize.Y > 0
				then q.panelTile.AbsoluteSize.Y / side
				else 0
			if layout == nil or k <= 0 then
				return
			end
			local over = (layout.AbsoluteContentSize.Y + 20 * k - q.panel.AbsoluteWindowSize.Y) / k
			if over > 1 then
				local newSide = side - math.ceil(over)
				drawPanel(shown, s, if newSide >= PANEL_PIC_MIN then newSide else 0)
			end
			q.panelMore()
		end)
	end
end

-- (indexDoneGone, issue 3931) `group` has every step claimed: no goal box, the legend and the tab show its count
local function goalGone(group: string): boolean
	if not (LiveFlags.isOn("indexDoneGone") and legendOn()) then
		return false
	end
	local banner = IndexMilestones.banner(milestoneRows, group)
	return banner ~= nil and banner.complete
end

-- The milestone goals beside the tabs, for goalChip (the chip shown, or in the one list the picked card's rarity).
drawGoals = function()
	local p = parts
	if p == nil then
		return
	end
	clear(p.goals)
	if noGoals() then
		return
	end
	local s = sizesNow
	local goalsW = goalsRoom
	local chip = goalChip
	if LiveFlags.isOn(IndexMilestones.FLAG) and tab == IndexTabRules.CATS then
		if LiveFlags.isOn(IndexLegendRules.CLAIM_FLAG) then
			-- (indexClaimSeen) a step reached in another rarity shows its Claim here, where the one in view has none:
			-- the Index button's "!" always has a Claim to find
			local keys: { string } = {}
			for _, rarity in CatRules.RARITIES do
				table.insert(keys, rarity)
			end
			if IndexMilestones.specialOn() then
				table.insert(keys, CatRules.SPECIAL)
			end
			chip = IndexLegendRules.claimGroup(milestoneRows, keys, chip)
		end
		local chipGoal = chip ~= CatRules.SPECIAL or IndexMilestones.specialOn()
		local chipDone = goalGone(chip)
		local wholeDone = goalGone(IndexMilestones.WHOLE)
		local pillW = math.floor((goalsW - GAP) / 2)
		if pillW >= GOAL_MIN then
			-- a goal left alone keeps its half at the right, so nothing changes size as the list scrolls
			if chipGoal and not chipDone then
				drawGoal(chip, chip, milestoneRows, 1, s, pillW)
			end
			if not wholeDone then
				drawGoal(IndexMilestones.WHOLE, "Index", milestoneRows, 2, s, pillW)
			end
		else
			-- a narrow screen has room for one goal: the chip's while it has a step to claim, else the whole Index's
			local banner = if chipGoal then IndexMilestones.banner(milestoneRows, chip) else nil
			if banner and (banner.ready or (wholeDone and not chipDone)) then
				drawGoal(chip, chip, milestoneRows, 1, s, goalsW)
			elseif not wholeDone then
				drawGoal(IndexMilestones.WHOLE, "Index", milestoneRows, 2, s, goalsW)
			end
		end
	end
end

-- (indexLegend) a card's outline: ink and thicker while its popout is open
local function markCard(id: string, on: boolean)
	local card = cardEdges[id]
	if card then
		card.edge.Color = if on then Kit.INK else card.colour
		card.edge.Thickness = if on then 5 else 3
	end
end

-- (indexLegend) the legend button of the block in view wears the ink edge
local function markLegend()
	for key, row in legendEdges do
		local on = key == viewKey
		local mark = row.mark
		local edge = row.edge
		if mark then
			mark(on)
		elseif edge then
			edge.Color = if on then Kit.INK else row.colour
			edge.Thickness = if on then 4 else 3
		end
	end
end

-- (indexLegend) the popout's picture and lines for `item`
local function fillPop(item: IndexTabRules.Item, s: Sizes)
	local p = parts
	if p == nil then
		return
	end
	local scale = Kit.screenScale()
	local side = math.max(POP_CLOSE, math.ceil(TAP / scale))
	p.popClose.Size = UDim2.fromOffset(side, side)
	p.popCard.Size = UDim2.fromOffset(POP_W, 0)
	local tile = s.popTile
	p.popTile.Size = UDim2.fromOffset(tile, tile)
	p.popLines.Size = UDim2.fromOffset(POP_W - POP_PAD * 2 - tile - 12, 0)
	-- the name stays clear of the X, which stands over the card's corner
	p.popTitle.Size = UDim2.new(1, -(side - POP_PAD), 0, 32)
	clear(p.popTile)
	if item.found and item.icon then
		Icons.draw(item.icon, p.popTile)
	elseif item.found then
		Portraits.draw(item.id, item.rarity, p.popTile)
	else
		local face = frame("Unknown", p.popTile)
		face.Size = UDim2.fromScale(1, 1)
		face.BackgroundTransparency = 0
		face.BackgroundColor3 = UNKNOWN
		Kit.corner(face, UDim.new(0.14, 0))
		local edge = Kit.stroke(face, 4)
		edge.Color = edgeOf(item.rarity)
		local mark = words("Mark", face, UNKNOWN_MARK, math.floor(tile * 0.6))
		mark.Size = UDim2.fromScale(1, 1)
		mark.Text = "?"
	end
	local detail = if tab == IndexTabRules.CATS
		then IndexTabRules.catDetail(item, tier, rarerShare, rushTimes)
		else IndexTabRules.itemDetail(item, "pet") -- a cosmetic brings its own status line
	p.popTitle.Text = if LiveFlags.isOn("menuTidy")
		then CatRules.displayName(detail.title)
		else detail.title
	p.popStatus.Text = detail.status
	p.popStatus.TextColor3 = edgeOf(item.rarity):Lerp(Kit.INK, 0.5) -- on the cream card
	p.popChance.Text = detail.chance
	p.popChance.Visible = detail.chance ~= ""
	p.popWhere.Text = `Where: {detail.where}`
	local stamps = IndexLegendRules.stamps(item)
	p.popStamps.Text = stamps
	p.popStamps.Visible = stamps ~= ""
	Polish.bed.set(
		if tab == IndexTabRules.CATS then item.id else nil,
		item.washed == true,
		POP_W - POP_PAD * 2 - tile - 12
	)
end

local function popBack(
	_action: string,
	state: Enum.UserInputState,
	_input: InputObject
): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin or popped == nil then
		return Enum.ContextActionResult.Pass
	end
	closePop()
	return Enum.ContextActionResult.Sink
end

-- (indexLegend) B on a gamepad closes the popout first, while it is open
local function bindBack(want: boolean)
	if want == backBound then
		return
	end
	backBound = want
	if want then
		ContextActionService:BindActionAtPriority(
			POP_BACK,
			popBack,
			false,
			POP_BACK_PRIORITY,
			Enum.KeyCode.ButtonB
		)
	else
		ContextActionService:UnbindAction(POP_BACK)
	end
end

-- (indexLegend) a card tapped: its popout opens over the Index, and a gamepad's selection moves onto its X
local function openPop(item: IndexTabRules.Item)
	local p = parts
	if p == nil then
		return
	end
	if popped then
		markCard(popped, false)
	end
	popped = item.id
	picked = item.id
	markCard(item.id, true)
	fillPop(item, sizesNow)
	p.pop.Visible = true
	bindBack(true)
	if GuiService.SelectedObject ~= nil then
		GuiService.SelectedObject = p.popClose
	end
end

-- (indexLegend) the popout closes; the Index stays open, and a gamepad's selection goes back to the card
closePop = function()
	local p = parts
	local id = popped
	popped = nil
	bindBack(false)
	if p == nil then
		return
	end
	p.pop.Visible = false
	if id == nil then
		return
	end
	markCard(id, false)
	local selected = GuiService.SelectedObject
	if selected ~= nil and selected:IsDescendantOf(p.pop) then
		local card = cardEdges[id]
		GuiService.SelectedObject = if card then card.button else nil
	end
end

-- (indexOneList) a card tapped in the one list: its outline turns ink, the last one's goes back, the side panel and
-- the rarity's goal follow, and nothing else is drawn again, so the list stays where the player scrolled it.
pickInList = function(item: IndexTabRules.Item)
	if legendOn() then
		openPop(item)
		return
	end
	if picked == item.id then
		return
	end
	local old = if picked then cardEdges[picked] else nil
	if old then
		old.edge.Color = old.colour
		old.edge.Thickness = 3
	end
	local now = cardEdges[item.id]
	if now then
		now.edge.Color = Kit.INK
		now.edge.Thickness = 5
	end
	picked = item.id
	if tab == IndexTabRules.CATS and goalChip ~= item.rarity then
		goalChip = item.rarity
		drawGoals()
	end
	drawPanel(item, sizesNow)
end

-- (indexQuick) the blocks still waiting for their frame are drawn now (a jump to one of them, the gate)
local function finishBuild()
	local jobs = pending
	pending = {}
	for _, job in jobs do
		job()
	end
end

-- (indexQuick) what the one list's cards are drawn from: when it has not changed, the cards are kept
local function listSig(blocks: { IndexListRules.Block }, short: boolean): string
	local out = {
		tab,
		if short then "short" else "full",
		tostring(Polish.barRoom),
		tostring(Thin.now),
		tostring(Bright.on()),
		tostring(Comfort.textAdded()),
	}
	for _, block in blocks do
		table.insert(
			out,
			`#{block.key}|{block.title}|{block.have}|{block.total}|{block.bands}|{block.event}|{nextReward(
				block.key
			)}`
		)
		for _, section in block.sections do
			table.insert(out, `~{section.title}|{section.event}`)
			for _, item in section.items do
				table.insert(
					out,
					`{item.id}|{item.name}|{item.rarity}|{item.found}|{item.isNew}|{item.icon}`
				)
			end
		end
	end
	return table.concat(out, "\n")
end

-- (indexOneList) the one list scrolled so the block `key`'s header is at its top, once the list is laid out.
local function scrollToBlock(key: string)
	finishBuild()
	task.defer(function()
		local p = parts
		if p == nil then
			return
		end
		local head = p.scroll:FindFirstChild(`Head{key}`)
		if head == nil or not head:IsA("GuiObject") then
			return
		end
		local tall = head:GetAttribute("DesignH") -- (indexNoGoals) a second line, (indexThin) a thin one
		local designH = if type(tall) == "number" then tall else sizesNow.section + HEAD_EXTRA
		local k = if head.AbsoluteSize.Y > 0 then head.AbsoluteSize.Y / designH else 1
		local y = (head.AbsolutePosition.Y - p.scroll.AbsolutePosition.Y) / k
			+ p.scroll.CanvasPosition.Y
			- 4
		p.scroll.CanvasPosition = Vector2.new(0, math.max(0, y))
	end)
end

-- (indexLegend) the block in view, from where the list is scrolled: its legend button is marked and, on the Cats
-- tab, the goal beside the tabs follows it. A jump to a block too near the list's end to reach its top keeps that
-- block marked while the list rests at its end.
local function updateView()
	local p = parts
	if p == nil or not legendOn() or #blockKeys == 0 then
		return
	end
	local tops: { number } = {}
	for _, key in blockKeys do
		local head = p.scroll:FindFirstChild(`Head{key}`)
		table.insert(
			tops,
			if head and head:IsA("GuiObject") then head.AbsolutePosition.Y else math.huge
		)
	end
	local k = p.window.scale.Scale
	local index = IndexLegendRules.inView(tops, p.scroll.AbsolutePosition.Y + 16 * k)
	local atEnd = p.scroll.CanvasPosition.Y
		>= p.scroll.AbsoluteCanvasSize.Y - p.scroll.AbsoluteWindowSize.Y - 2
	local jumped = if jumpKey then table.find(blockKeys, jumpKey) else nil
	if jumped and atEnd and jumped > index then
		index = jumped
	elseif not atEnd then
		jumpKey = nil
	end
	local key = blockKeys[index]
	if key == nil or key == viewKey then
		return
	end
	viewKey = key
	markLegend()
	if tab == IndexTabRules.CATS and goalChip ~= key then
		goalChip = key
		drawGoals()
	end
end

-- (indexLegend) a legend button: the block's colour, its name over its count. A tap jumps the list to the block; on
-- a gamepad the selection goes to the block's first card.
local function drawLegendRow(
	row: IndexLegendRules.Row,
	order: number,
	width: number,
	height: number
)
	local p = parts
	if p == nil then
		return
	end
	local fill = if row.event
		then EVENT
		else Kit.RARITY[row.key] or LOOK_FILL[row.key] or Kit.RARITY.Common
	local rim = if row.event then EVENT:Lerp(Kit.INK, 0.4) else edgeOf(row.key)
	local countText = IndexTabRules.countText(row.have, row.total)
	local name = `Jump{row.key}`
	-- (indexClaimSeen) a step of this rarity waits to be claimed
	local alert = tab == IndexTabRules.CATS
		and LiveFlags.isOn(IndexMilestones.FLAG)
		and LiveFlags.isOn(IndexLegendRules.CLAIM_FLAG)
		and (row.key ~= CatRules.SPECIAL or IndexMilestones.specialOn())
		and IndexLegendRules.ready(milestoneRows, row.key)
	-- (indexKeep) the same button as last drawn on this tab stays
	local keepKey = ""
	if keepOn() then
		local kept = Keep.legends[tab]
		if kept == nil then
			kept = {}
			Keep.legends[tab] = kept
		end
		keepKey =
			`{row.label}|{row.have}|{row.total}|{row.event}|{alert}|{width}|{height}|{polishOn()}|{Bright.on()}`
		local old: KeptButton? = kept[row.key]
		if old and old.key == keepKey then
			old.button.Name = name
			old.button.LayoutOrder = order
			old.button.Visible = true
			legendEdges[row.key] = old.row
			return
		elseif old then
			old.button:Destroy()
		end
	end
	local button: TextButton
	local alertAt = nil
	if polishOn() then
		-- (legendPolish) a white pill: the colour strip, the name, a bar and the count; the block in view in pale pink
		local pill = Polish.pill.draw({
			parent = p.legend,
			name = name,
			order = order,
			label = row.label,
			count = countText,
			share = if row.total > 0 then row.have / row.total else 0,
			colour = fill,
			rim = rim,
			width = width,
			height = height,
			nameSize = fitSize(row.label, 19, Polish.pill.nameRoom(width), LEGEND_FLOOR),
			alert = alert,
			on = row.key == viewKey,
			face = if Bright.on() then Polish.bright.of(fill) else nil,
		})
		button = pill.button
		alertAt = pill.alertAt
		legendEdges[row.key] = { colour = rim, mark = pill.mark }
	else
		button = Instance.new("TextButton")
		button.Name = name
		button.Text = ""
		button.LayoutOrder = order
		button.BackgroundColor3 = fill
		Kit.corner(button, UDim.new(0, 12))
		local on = row.key == viewKey
		local edge = Kit.stroke(button, if on then 4 else 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = if on then Kit.INK else rim
		legendEdges[row.key] = { edge = edge, colour = rim }
		button.Parent = p.legend
		local top = (height - 44) // 2
		local label = Kit.outlined("Name", button)
		label.AutomaticSize = Enum.AutomaticSize.None
		label.Position = UDim2.fromOffset(4, top + 1)
		label.Size = UDim2.new(1, -8, 0, 22)
		-- sized in design px (as a card's caption, issue 2663): "Uncommon" in a narrow column shrinks with the window
		label.TextSize = fitSize(row.label, 20, width - 8, LEGEND_FLOOR)
		label.Text = row.label
		local count = Kit.outlined("Count", button)
		count.AutomaticSize = Enum.AutomaticSize.None
		count.Position = UDim2.fromOffset(4, top + 23)
		count.Size = UDim2.new(1, -8, 0, 20)
		count.TextSize = 19
		count.Text = countText
	end
	if select(2, Kit.screenScale()) then
		-- (bigTextTrue, issue 4512) a phone's legend column has no room for a wider word
		for _, piece in { "Name", "Count" } do
			local label = button:FindFirstChild(piece) :: TextLabel?
			if label then
				Kit.keepSmall(label, label.TextSize)
			end
		end
	end
	button:SetAttribute("Says", `{row.label} {countText}`)
	if keepKey ~= "" then
		Keep.legends[tab][row.key] = { key = keepKey, button = button, row = legendEdges[row.key] }
	end
	if alert then
		-- (indexClaimSeen) a red "!" on the button
		local dot = frame("Alert", button)
		dot.AnchorPoint = Vector2.new(1, 0)
		dot.Position = UDim2.new(1, -2, 0, 2)
		dot.Size = UDim2.fromOffset(LEGEND_ALERT, LEGEND_ALERT)
		if alertAt then
			-- (legendPolish) under the name, before the bar: in the corner it hid the end of "Uncommon" (issue 5014)
			dot.AnchorPoint = Vector2.zero
			dot.Position = UDim2.fromOffset(alertAt.x, alertAt.y)
			dot.Size = UDim2.fromOffset(alertAt.w, alertAt.h)
		end
		dot.BackgroundTransparency = 0
		dot.BackgroundColor3 = POP_RED_BOTTOM
		dot.ZIndex = 3
		Kit.corner(dot, UDim.new(0.5, 0))
		local dotEdge = Kit.stroke(dot, 2)
		dotEdge.Color = Kit.WHITE
		local bang = words("Bang", dot, Kit.WHITE, 19)
		bang.Size = UDim2.fromScale(1, 1)
		bang.ZIndex = 4
		bang.Text = "!"
	end
	local key = row.key
	button.Activated:Connect(function()
		local byPad = GuiService.SelectedObject == button
		jumpKey = key
		scrollToBlock(key)
		if viewKey ~= key then
			viewKey = key
			markLegend()
			if tab == IndexTabRules.CATS and goalChip ~= key then
				goalChip = key
				drawGoals()
			end
		end
		local first = cardEdges[blockFirst[key]]
		if byPad and first then
			GuiService.SelectedObject = first.button
		end
	end)
end

-- (indexKeep) the legend made ready for tab `name` with these rows: the other tabs' buttons are hidden, and the button
-- of a row that is gone is destroyed.
local function keepLegend(name: string, rows: { IndexLegendRules.Row })
	local wanted: { [string]: boolean } = {}
	for _, row in rows do
		wanted[row.key] = true
	end
	for other, buttons in Keep.legends do
		for key, kept in buttons do
			if other ~= name then
				if kept.button.Visible then
					-- hidden with its "in view" mark off, so only the shown tab's button ever wears it
					local mark, edge = kept.row.mark, kept.row.edge
					if mark then
						mark(false)
					elseif edge then
						edge.Color = kept.row.colour
						edge.Thickness = 3
					end
				end
				kept.button.Visible = false
				kept.button.Name = Keep.HIDDEN
			elseif not wanted[key] then
				kept.button:Destroy()
				buttons[key] = nil
			end
		end
	end
end

redraw = function()
	local p = parts
	if p == nil or not p.window.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local room = screen(scale)
	local tapH = math.ceil(TAP / scale)
	Thin.now = short and LiveFlags.isOn(Thin.FLAG) and noGoals()
	Thin.tap = tapH
	rowH = if Thin.now then Thin.ROW else math.max(s.tab, tapH + 8)
	chipH = math.max(s.chip, tapH)
	local width = math.min(s.width, room.X - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge)
	p.pad.PaddingLeft, p.pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	-- (smallFit) the tabs and goals start just under the X tucked into a full height card's corner
	local cardRoom = SmallFit.cardRoom()
	local padTop = if cardRoom then math.max(s.pad, SmallFitRules.UNDER_CLOSE) else s.pad
	-- (indexThin) they stand beside that X instead, and end short of it
	local besideClose = 0
	if Thin.now then
		padTop = Thin.PAD_TOP
		besideClose = SmallFit.closeRoom()
	end
	p.pad.PaddingTop, p.pad.PaddingBottom = UDim.new(0, padTop), UDim.new(0, s.pad)
	local inner = width - s.pad * 2

	local listMode = LiveFlags.isOn(IndexListRules.FLAG)
	local shown = page()
	chipPicked = shown.chip
	sizesNow = s
	local blocks: { IndexListRules.Block } = {}
	local item: IndexTabRules.Item? = nil
	if listMode then
		blocks = IndexListRules.blocks(shown.chips, function(key: string): { IndexTabRules.Section }
			return if key == shown.chip then shown.sections else pageOf(tab, key).sections
		end)
		local found, key = IndexListRules.itemOf(blocks, picked)
		item = found
		goalChip = key or shown.chip
		blocksNow = blocks
		table.clear(blockKeys)
		table.clear(blockFirst)
		for _, block in blocks do
			table.insert(blockKeys, block.key)
			for _, section in block.sections do
				local first = section.items[1]
				if first then
					blockFirst[block.key] = first.id
					break
				end
			end
		end
	else
		item = itemOf(shown, picked)
		goalChip = shown.chip
	end
	picked = if item then item.id else nil
	local legend = listMode and LiveFlags.isOn(IndexLegendRules.FLAG)
	local where = if listMode then `{tab}.list` else `{tab}.{shown.chip}`
	if legend then
		-- the goal beside the tabs follows the block in view, the first one on a tab's first showing
		if where ~= scrolledTo or table.find(blockKeys, viewKey) == nil then
			viewKey = blockKeys[1] or ""
			jumpKey = nil
		end
		goalChip = if viewKey ~= "" then viewKey else shown.chip
	end

	-- Tabs, and the milestone goals beside them
	p.topRow.Size = UDim2.new(1, 0, 0, rowH)
	-- (claimAllMiddle, issue 3512) the green Claim all under the tabs while two or more steps wait on any rarity;
	-- (claimAllTop, issue 3597) at the top row's right end instead, beside the goals
	local stack = p.topRow.Parent :: Frame
	local oldAll = stack:FindFirstChild("ClaimAllRow")
	if oldAll then
		oldAll:Destroy()
	end
	local keeping = keepOn()
	local oldTop = p.topRow:FindFirstChild("ClaimAllTop")
	if oldTop and not keeping then
		oldTop:Destroy()
		oldTop = nil
	end
	local claimKey = "" -- (indexKeep) what the top Claim all was drawn from; "" while it does not show
	local allTaken = 0
	local topTaken = 0
	local bare = noGoals() -- the button stays from tab to tab, so the tabs keep their size
	claimAllTop = false
	if
		ClaimAllButton.isOn()
		and LiveFlags.isOn(IndexMilestones.FLAG)
		and (tab == IndexTabRules.CATS or bare)
	then
		local waiting = 0
		for _, r in milestoneRows do
			if r.reached and not r.claimed then
				waiting += 1
			end
		end
		-- (indexNoGoals) from the first waiting reward: there is no goal box with a Claim of its own
		if ClaimAllRules.offer(waiting, LiveFlags.isOn) or (bare and waiting > 0) then
			local function claimAll()
				for _, listener in claimAllListeners do
					task.spawn(listener)
				end
			end
			if ClaimAllButton.topOn() then
				claimKey = `{waiting}|{tapH}|{rowH}`
				if oldTop == nil or Keep.claimKey ~= claimKey then
					if oldTop then
						oldTop:Destroy()
					end
					if Thin.now then
						ClaimAllButton.drawThin(p.topRow, 3, tapH, rowH, waiting, claimAll)
					else
						ClaimAllButton.drawTop(p.topRow, 3, tapH, rowH, waiting, claimAll)
					end
				end
				topTaken = ClaimAllButton.topWidth(if Thin.now then rowH else tapH) + GAP
				claimAllTop = true
			else
				ClaimAllButton.draw(stack, 2, tapH, waiting, claimAll)
				allTaken = ClaimAllButton.height(tapH) + GAP
			end
		end
	end
	if oldTop and claimKey == "" then
		oldTop:Destroy()
	end
	Keep.claimKey = claimKey
	local tabCount = #IndexTabRules.TABS
	-- (indexNoGoals) the tabs share the whole row
	local tabW = if bare
		then math.floor((inner - besideClose - topTaken - GAP * (tabCount - 1)) / tabCount)
		else s.tabW
	if not keeping or next(Keep.tabs) == nil or Keep.tabsBright ~= Bright.on() then
		Keep.tabsBright = Bright.on()
		clear(p.tabsRow)
		table.clear(Keep.tabs)
	end
	local pages: { [string]: IndexTabRules.Page } = {}
	local totals: { [string]: number } = {}
	for _, name in IndexTabRules.TABS do
		pages[name] = if name == tab then shown else pageOf(name, nil)
		totals[name] = pages[name].total
	end
	if Thin.now then
		Thin.fit(totals, tabW, LiveFlags.isOn(TabPics.FLAG))
	end
	for order, name in IndexTabRules.TABS do
		local counted = pages[name]
		local key = `{name == tab}|{counted.have}|{counted.total}|{tabW}|{rowH}|{LiveFlags.isOn(
			TabPics.FLAG
		)}|{Thin.now}|{Thin.pictures}|{Thin.counts}|{Thin.name}|{Comfort.textAdded()}|{Bright.on()}`
		local slot = name
		if Bright.on() then
			slot = `{name}/{name == tab}`
			local other = Keep.tabs[`{name}/{name ~= tab}`]
			if other then
				other.button.Visible = false
				other.button.Name = Keep.HIDDEN
			end
		end
		local old = Keep.tabs[slot]
		if old and old.key == key then
			old.button.Name = name
			old.button.Visible = true
			continue -- (indexKeep) the same tab as last drawn stays
		elseif old then
			old.button:Destroy()
		end
		local button = drawTab(name, counted.have, counted.total, order, tabW, p.tabsRow)
		if keeping then
			Keep.tabs[slot] = { key = key, button = button }
		end
	end
	local tabsW = if bare then inner - besideClose - topTaken else tabCount * (tabW + GAP)
	p.tabsRow.Size = UDim2.fromOffset(tabsW, rowH)
	p.goals.Visible = not bare
	goalsRoom = math.max(0, inner - tabsW - GAP - topTaken)
	p.goals.Size = UDim2.fromOffset(goalsRoom, rowH)
	drawGoals()

	-- Chips (none in the one list: its headers do their job)
	p.chipsRow.Visible = not listMode
	p.chipsRow.Size = UDim2.new(1, 0, 0, chipH)
	clear(p.chipsRow)
	if not listMode then
		local count = math.max(#shown.chips, 1)
		local chipW = math.floor((inner - GAP * (count - 1)) / count)
		for order, chip in shown.chips do
			drawChip(chip, chip.key == shown.chip, order, chipW, s, p.chipsRow)
		end
	end

	-- The cards and the side panel, as tall as the screen has room for
	-- under the top bar, the coin pill and the X's overhang (the old Index's own room rule)
	local chipsTaken = if listMode then 0 else chipH + GAP
	local chrome = s.band
		+ (if Thin.now then padTop else s.pad)
		+ s.pad
		+ rowH
		+ chipsTaken
		+ GAP
		+ allTaken
	local mainH = math.clamp(
		math.floor(IndexScrollRules.room(room.Y, scale, chrome)),
		s.minMain,
		s.maxMain + chipH + GAP - chipsTaken - allTaken -- the one list takes the chip row's room too
	)
	if cardRoom then
		-- (smallFit, issue 3888) a small phone: the coin pill steps away for a window, so the cards take the whole height
		-- under the top bar, the X tucked into the corner, as the Rewards window does
		mainH = math.max(
			mainH,
			cardRoom
				- p.window.band.Size.Y.Offset
				- padTop
				- s.pad
				- rowH
				- chipsTaken
				- GAP
				- allTaken
		)
	end
	p.main.Size = UDim2.new(1, 0, 0, mainH)
	local sideW = s.panel
	p.panelHolder.Visible = not legend
	p.legend.Visible = legend
	if not (keeping and legend) or next(Keep.legends) == nil then
		clear(p.legend)
		table.clear(Keep.legends)
	end
	table.clear(legendEdges)
	if legend then
		-- the legend in the side panel's place: one column where its buttons fit the room, else two or three
		local rows = IndexLegendRules.rows(blocks)
		local legendH = math.max(LEGEND_ROW, tapH)
		local columns = IndexLegendRules.columns(
			#rows,
			legendH,
			LEGEND_GAP,
			mainH - LEGEND_PAD * 2,
			#LEGEND_CELL
		)
		if columns == 1 and polishOn() and #rows > 0 then
			-- (legendPolish) one column with room to spare: the pills grow a little taller, so they breathe
			local each = (mainH - LEGEND_PAD * 2 - LEGEND_GAP * (#rows - 1)) // #rows
			legendH = math.max(legendH, math.min(LEGEND_TALL, each))
		end
		local cellW = if columns == 1 then s.legend - LEGEND_PAD * 2 else LEGEND_CELL[columns]
		sideW = columns * cellW + (columns - 1) * LEGEND_GAP + LEGEND_PAD * 2
		p.legendGrid.CellSize = UDim2.fromOffset(cellW, legendH)
		p.legend.Size = UDim2.new(0, sideW, 1, 0)
		if keeping then
			keepLegend(tab, rows)
		end
		for order, row in rows do
			drawLegendRow(row, order, cellW, legendH)
		end
		if keeping then
			markLegend() -- a kept button may still wear the mark it had
		end
	end
	-- (legendPolish) the list's own thin bar gives way to the themed track between the list and the legend
	-- (indexPlainBar, issue 4003, Derek 2026-12-22: "scroll bar in index looks weird") the list's own bar instead, as
	-- wide and in the same soft ink as in Pets, Quests, Build and Looks
	local plain = LiveFlags.isOn("indexPlainBar")
	local polished = legend and polishOn() and not plain
	if polished and (listTrack == nil or listTrack.scroll ~= p.scroll) then
		if listTrack then
			listTrack.destroy()
		end
		local window = p.window
		listTrack = Polish.track.new(p.scroll, p.main, function()
			return window.scale.Scale
		end)
		listTrack.track.LayoutOrder = 2
	end
	if listTrack then
		listTrack.track.Visible = polished
	end
	local bar = if plain then Polish.PLAIN_BAR else SCROLL_BAR
	p.scroll.ScrollBarThickness = if polished then 0 else bar
	p.scroll.ScrollBarImageColor3 = if plain then Kit.INK_SOFT else Kit.INK
	Polish.barRoom = if plain then bar + 6 else bar + 4
	local trackW = if polished then Polish.track.WIDTH + GAP else 0
	p.scroll.Size = UDim2.new(1, -sideW - GAP - trackW, 1, 0)
	p.panelHolder.Size = UDim2.new(0, s.panel, 1, 0)
	local keep = p.scroll.CanvasPosition
	local quick = listMode and LiveFlags.isOn(QUICK_FLAG)
	-- 4 for the list's left padding
	local headerW = inner - sideW - GAP - trackW - Polish.barRoom - 4 - p.scroll.ScrollBarThickness
	local sig = if quick then listSig(blocks, short) else ""
	if keeping then
		sig = `{sig}\n{headerW}` -- (indexKeep) a header's next reward is sized to it
	end
	if quick and sig == builtSig and next(cardEdges) ~= nil then
		-- (indexQuick) the same cards as last drawn: they stay, and only the outline of the picked one is set again
		for id in cardEdges do
			markCard(id, if legend then id == popped else id == picked)
		end
	elseif listMode then
		buildId += 1
		pending = {}
		builtSig = sig
		if not keeping or next(Keep.pages) == nil then
			clear(p.scroll)
			table.clear(Keep.pages)
		end
		table.clear(cardEdges)
		local scroll = p.scroll
		local kept: KeptPage? = if keeping
			then keepPage(
				tab,
				`{short}|{Polish.barRoom}|{legend}|{Kit.pillText(19, NEW_H, 3)}|{Comfort.textAdded()}`,
				blocks
			)
			else nil
		local order = 0
		for index, block in blocks do
			local first = order
			order += 1 + #block.sections * 2
			local function draw()
				if kept then
					keepBlock(kept, block, first, s, headerW, scroll)
					return
				end
				local at = first + 1
				drawHeader(block, at, s, headerW, scroll)
				for _, section in block.sections do
					if block.bands then
						at += 1
						drawBand(section, at, s, scroll)
					end
					at += 1
					drawGrid(section.items, section.event, at, s, scroll)
				end
			end
			-- (indexQuick) a fresh list shows its first block now and the rest one a frame; a list drawn again in
			-- place (a new stamp, a claim) is whole at once, so the player's place in it holds
			-- (indexKeep) a block kept from before shows at once
			local ready = kept ~= nil and kept.blocks[block.key] ~= nil
			if quick and where ~= scrolledTo and index > 1 and not ready then
				table.insert(pending, draw)
			else
				draw()
			end
		end
		if keeping then
			-- a kept card may still wear the picked outline, or lack it: only those are written
			for id, card in cardEdges do
				local on = if legend then id == popped else id == picked
				if card.edge.Thickness ~= (if on then 5 else 3) then
					markCard(id, on)
				end
			end
		end
		if #pending > 0 then
			local mine = buildId
			task.spawn(function()
				while buildId == mine and #pending > 0 do
					task.wait()
					if buildId ~= mine then
						return
					end
					local job = table.remove(pending, 1)
					if job then
						job()
					end
				end
			end)
		end
	else
		buildId += 1
		pending = {}
		builtSig = ""
		clear(p.scroll)
		table.clear(Keep.pages)
		table.clear(cardEdges)
		for order, section in shown.sections do
			drawSection(section, order, s, p.scroll)
		end
	end
	if where ~= scrolledTo then
		p.scroll.CanvasPosition = Vector2.zero -- a new chip starts at its top
		scrolledTo = where
	elseif listMode then
		p.scroll.CanvasPosition = keep -- a redraw (a new stamp, a claim) keeps the player's place in the one list
	end
	if legend then
		-- an open popout follows its card (a new stamp); it closes when the card is gone
		local open, _ = IndexListRules.itemOf(blocks, popped)
		if popped ~= nil and open and open.id == popped then
			fillPop(open, s)
		elseif popped ~= nil or p.pop.Visible then
			closePop()
		end
		return
	end
	if popped ~= nil or p.pop.Visible then
		closePop() -- the switch went off under an open popout
	end
	drawPanel(item, s)
end

function IndexTabs.set(
	newEntries: { [string]: IndexRules.Entry },
	marks: { [string]: boolean },
	starTier: number,
	rarer: number?,
	rush: number?
)
	entries = newEntries
	newCats = marks
	tier = starTier
	rarerShare = rarer
	rushTimes = rush
	queueRedraw()
end

function IndexTabs.setPets(pets: { CrateRules.Pet })
	local kinds: { [string]: boolean } = {}
	for _, pet in pets do
		kinds[CrateRules.renamed(pet.kind)] = true
	end
	ownedPets = kinds
	queueRedraw()
end

function IndexTabs.setWear(wear: PassWearRules.State?)
	local keys: { [string]: boolean } = {}
	if wear then
		for kind, ids in wear.owned do
			for _, id in ids do
				keys[`{kind}:{id}`] = true
			end
		end
	end
	ownedLooks = keys
	queueRedraw()
end

function IndexTabs.setMilestones(rows: { IndexMilestones.Row }, _bonus: { string })
	milestoneRows = rows
	queueRedraw()
end

function IndexTabs.onClaim(fn: (key: string) -> ())
	table.insert(claimListeners, fn)
end

-- (claimAllMiddle, issue 3512) fn() when the Claim all under the tabs is tapped
function IndexTabs.onClaimAll(fn: () -> ())
	table.insert(claimAllListeners, fn)
end

function IndexTabs.onClosed(fn: () -> ())
	local p = parts
	if p == nil then
		return
	end
	local layer = p.window.layer
	layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if not layer.Visible then
			fn()
		end
	end)
end

-- For the UI gate: tab `name`, chip `chip` (nil: the first) and card `id` (nil: the first).
function IndexTabs.show(name: string, chip: string?, id: string?)
	tab = name
	chipPicked = chip
	picked = id
	redraw()
	finishBuild() -- (indexQuick) the gate sees the whole list
	if chip and LiveFlags.isOn(IndexListRules.FLAG) then
		scrollToBlock(chip) -- the one list has no chips: it shows that rarity's header at the top
		jumpKey = chip
		if legendOn() and table.find(blockKeys, chip) then
			viewKey = chip
			markLegend()
			if tab == IndexTabRules.CATS and goalChip ~= chip then
				goalChip = chip
				drawGoals()
			end
		end
	end
	if id and legendOn() then
		-- (indexLegend) the gate's picked card shows its popout, as a tap on it would
		local item, _ = IndexListRules.itemOf(blocksNow, id)
		if item and item.id == id then
			openPop(item)
		end
	end
end

-- The side panel's lines: words in the panel's column, left aligned and wrapped.
local function panelLine(
	name: string,
	parent: Instance,
	order: number,
	size: number,
	colour: Color3
): TextLabel
	local label = words(name, parent, colour, size)
	label.LayoutOrder = order
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end

function IndexTabs.build(root: Instance): Frame
	local window = Window.new(IndexTabs.WINDOW, "Index", "Index", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		-- Each opening starts on the Cats tab's first chip.
		if window.layer.Visible then
			closePop() -- no popout opens by itself
			tab = IndexTabRules.CATS
			chipPicked = nil
			picked = nil
			scrolledTo = ""
			queueRedraw()
		else
			closePop()
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = frame("Stack", window.body)
	stack.Size = UDim2.fromScale(1, 0)
	stack.AutomaticSize = Enum.AutomaticSize.Y
	list(stack, false, GAP)

	local topRow = frame("TopRow", stack)
	topRow.LayoutOrder = 1
	list(topRow, true, GAP)
	local tabsRow = frame("Tabs", topRow)
	tabsRow.LayoutOrder = 1
	list(tabsRow, true, GAP)
	local goals = frame("Goals", topRow)
	goals.LayoutOrder = 2
	local goalsList = list(goals, true, GAP)
	goalsList.HorizontalAlignment = Enum.HorizontalAlignment.Right

	local chipsRow = frame("Chips", stack)
	chipsRow.LayoutOrder = 3 -- (claimAllMiddle) 2 is the Claim all row's
	list(chipsRow, true, GAP)

	local main = frame("Main", stack)
	main.LayoutOrder = 4
	list(main, true, GAP)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Cards"
	scroll.LayoutOrder = 1
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = SCROLL_BAR
	scroll.ScrollBarImageColor3 = Kit.INK
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = main
	local scrollPad = Instance.new("UIPadding")
	scrollPad.PaddingTop, scrollPad.PaddingLeft = UDim.new(0, 4), UDim.new(0, 4)
	scrollPad.Parent = scroll
	list(scroll, false, 6).VerticalAlignment = Enum.VerticalAlignment.Top

	-- the panel scrolls when its lines are taller than the room (a short phone)
	local panel = Instance.new("ScrollingFrame")
	panel.Name = "Panel"
	panel.BorderSizePixel = 0
	panel.ScrollBarThickness = SCROLL_BAR
	panel.ScrollBarImageColor3 = Kit.INK
	panel.CanvasSize = UDim2.new()
	panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
	panel.ScrollingDirection = Enum.ScrollingDirection.Y
	panel.LayoutOrder = 2
	-- the panel in a holder, which wears the panel's white card, with the "more below" mark in a strip at its foot
	-- (switch edgeRoom; off: the mark never shows and the lines fill the card as before)
	panel.BackgroundTransparency = 1
	local panelHolder, panelMore = MoreBelow.wrap(panel, "PanelHolder", main, nil)
	panelHolder.BackgroundTransparency = 0
	panelHolder.BackgroundColor3 = Kit.WHITE
	Kit.corner(panelHolder, UDim.new(0, 16))
	local panelEdge = Kit.stroke(panelHolder, 3)
	panelEdge.Color = Kit.line()
	local panelPad = Instance.new("UIPadding")
	panelPad.PaddingTop, panelPad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	panelPad.PaddingLeft, panelPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	panelPad.Parent = panel
	local panelList = list(panel, false, 4)
	panelList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	panelList.VerticalAlignment = Enum.VerticalAlignment.Top
	local panelTile = frame("Tile", panel)
	panelTile.LayoutOrder = 1
	local panelTitle = panelLine("Title", panel, 2, 24, Kit.INK)
	local panelStatus = panelLine("Status", panel, 3, 19, Kit.INK)
	local panelChance = panelLine("Chance", panel, 4, 19, Kit.INK)
	panelChance.FontFace = Kit.BODY_FACE
	local panelWhere = panelLine("Where", panel, 5, 19, Kit.TICK_STRONG)
	panelWhere.FontFace = Kit.BODY_FACE
	local panelStamps = panelLine("Stamps", panel, 6, 19, Kit.INK_SOFT)

	-- (indexLegend) the legend, in the side panel's place while its switch is on: the buttons in a grid of one to
	-- three columns, with room round them for their outlines; it scrolls only where three columns are not enough
	local legend = Instance.new("ScrollingFrame")
	legend.Name = "Legend"
	legend.LayoutOrder = 3
	legend.BackgroundTransparency = 1
	legend.BorderSizePixel = 0
	legend.ScrollBarThickness = 0
	legend.CanvasSize = UDim2.new()
	legend.AutomaticCanvasSize = Enum.AutomaticSize.Y
	legend.ScrollingDirection = Enum.ScrollingDirection.Y
	legend.Visible = false
	legend.Parent = main
	local legendPad = Instance.new("UIPadding")
	legendPad.PaddingTop, legendPad.PaddingBottom = UDim.new(0, LEGEND_PAD), UDim.new(0, LEGEND_PAD)
	legendPad.PaddingLeft, legendPad.PaddingRight = UDim.new(0, LEGEND_PAD), UDim.new(0, LEGEND_PAD)
	legendPad.Parent = legend
	local legendGrid = Instance.new("UIGridLayout")
	legendGrid.SortOrder = Enum.SortOrder.LayoutOrder
	legendGrid.CellPadding = UDim2.fromOffset(LEGEND_GAP, LEGEND_GAP)
	legendGrid.Parent = legend
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(updateView)

	-- (indexLegend) the popout: a layer of its own over the window's card and X, with the window's scale. Its dim
	-- (large enough to cover a TV's inset, as the window's) holds a blank button over the screen that closes the
	-- popout alone; a blank sink under the card's contents keeps a tap on the card from reaching it.
	local pop = frame("IndexPop", window.layer)
	pop.Size = UDim2.fromScale(1, 1)
	pop.ZIndex = 30
	pop.Visible = false
	local popShade = frame("Shade", pop)
	popShade.AnchorPoint = Vector2.new(0.5, 0.5)
	popShade.Position = UDim2.fromScale(0.5, 0.5)
	popShade.Size = UDim2.fromScale(1.5, 1.5)
	popShade.BackgroundTransparency = 0.5
	popShade.BackgroundColor3 = POP_DIM
	popShade:SetAttribute("WarmDim", true)
	popShade.Active = true
	local popDim = Instance.new("TextButton")
	popDim.Name = "PopDim"
	popDim.AnchorPoint = Vector2.new(0.5, 0.5)
	popDim.Position = UDim2.fromScale(0.5, 0.5)
	popDim.Size = UDim2.fromScale(1 / 1.5, 1 / 1.5) -- the screen, inside the shade's 1.5 times cover
	popDim.BackgroundTransparency = 1
	popDim.AutoButtonColor = false
	popDim.Text = ""
	popDim.Selectable = false
	popDim.Parent = popShade
	popDim.Activated:Connect(function()
		closePop()
	end)
	local popHolder = frame("Holder", pop)
	popHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	popHolder.Position = UDim2.fromScale(0.5, 0.5)
	popHolder.Size = UDim2.fromScale(1, 1)
	popHolder.ZIndex = 2
	local popScale = Instance.new("UIScale")
	popScale.Scale = window.scale.Scale
	popScale.Parent = popHolder
	window.scale:GetPropertyChangedSignal("Scale"):Connect(function()
		popScale.Scale = window.scale.Scale
	end)
	local popCard = frame("PopCard", popHolder)
	TextRoom.hold(popCard) -- (bigTextTrue, issue 4512) grown, its lines pushed a phone's card under Roblox's buttons
	popCard.AnchorPoint = Vector2.new(0.5, 0.5)
	popCard.Position = window.card.Position
	popCard.Size = UDim2.fromOffset(POP_W, 0)
	popCard.AutomaticSize = Enum.AutomaticSize.Y
	popCard.BackgroundTransparency = 0
	popCard.BackgroundColor3 = Kit.CREAM
	popCard.ZIndex = 2
	popCard.SelectionGroup = true
	popCard.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	popCard.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	popCard.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	popCard.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	Kit.corner(popCard, UDim.new(0, 22))
	Kit.stroke(popCard, 4)
	window.card:GetPropertyChangedSignal("Position"):Connect(function()
		popCard.Position = window.card.Position
	end)
	local popSink = Instance.new("TextButton")
	popSink.Name = "Sink"
	popSink.Size = UDim2.fromScale(1, 1)
	popSink.BackgroundTransparency = 1
	popSink.AutoButtonColor = false
	popSink.Text = ""
	popSink.Selectable = false
	popSink.ZIndex = 0
	popSink.Parent = popCard
	local popRow = frame("Row", popCard)
	popRow.Size = UDim2.fromScale(1, 0)
	popRow.AutomaticSize = Enum.AutomaticSize.Y
	local popPad = Instance.new("UIPadding")
	popPad.PaddingTop, popPad.PaddingBottom = UDim.new(0, POP_PAD), UDim.new(0, POP_PAD)
	popPad.PaddingLeft, popPad.PaddingRight = UDim.new(0, POP_PAD), UDim.new(0, POP_PAD)
	popPad.Parent = popRow
	list(popRow, true, 12)
	local popTile = frame("Tile", popRow)
	popTile.LayoutOrder = 1
	local popLines = frame("Lines", popRow)
	popLines.LayoutOrder = 2
	popLines.AutomaticSize = Enum.AutomaticSize.Y
	list(popLines, false, 4).VerticalAlignment = Enum.VerticalAlignment.Top
	local function popLine(name: string, order: number, size: number, colour: Color3): TextLabel
		local label = panelLine(name, popLines, order, size, colour)
		label.TextXAlignment = Enum.TextXAlignment.Left
		return label
	end
	local popTitle = popLine("Title", 1, 28, Kit.INK)
	local popStatus = popLine("Status", 2, 21, Kit.INK)
	local popChance = popLine("Chance", 3, 21, Kit.INK)
	popChance.FontFace = Kit.BODY_FACE
	local popWhere = popLine("Where", 4, 21, Kit.TICK_STRONG)
	popWhere.FontFace = Kit.BODY_FACE
	local popStamps = popLine("Stamps", 5, 19, Kit.INK_SOFT)
	Polish.bed.build(popLines, 6)
	local popClose = Window.button("Close", "X", popCard, POP_RED_TOP, POP_RED_BOTTOM)
	popClose.AnchorPoint = Vector2.new(1, 0)
	popClose.Position = UDim2.new(1, POP_PAD, 0, -POP_PAD)
	popClose.Size = UDim2.fromOffset(POP_CLOSE, POP_CLOSE)
	popClose.TextSize = 28
	popClose.ZIndex = 3
	popClose.Activated:Connect(function()
		closePop()
	end)

	parts = {
		window = window,
		pad = pad,
		topRow = topRow,
		tabsRow = tabsRow,
		goals = goals,
		chipsRow = chipsRow,
		main = main,
		scroll = scroll,
		panel = panel,
		panelHolder = panelHolder,
		panelMore = panelMore,
		panelTile = panelTile,
		panelTitle = panelTitle,
		panelStatus = panelStatus,
		panelChance = panelChance,
		panelWhere = panelWhere,
		panelStamps = panelStamps,
		legend = legend,
		legendGrid = legendGrid,
		pop = pop,
		popCard = popCard,
		popClose = popClose,
		popTile = popTile,
		popLines = popLines,
		popTitle = popTitle,
		popStatus = popStatus,
		popChance = popChance,
		popWhere = popWhere,
		popStamps = popStamps,
	}
	Window.onTextSize(window.layer, queueRedraw)
	return window.layer
end

return IndexTabs
