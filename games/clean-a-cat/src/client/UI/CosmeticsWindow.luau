--!strict
-- CosmeticsWindow: the Looks window (CosmeticsViewRules.WINDOW, switch cosmeticsMenu, issue 2195; reference ref-19).
-- Opened only by its small round HUD button (HUD/SideButtons); nothing opens it by itself. Pictures first:
--   the top line:  the luck picture and the collection bonus now ("+2.4%"), what each look adds, and the next
--                  milestone as "<bow> 7" then "+1%" (CosmeticsViewRules.top; the count owned with collectionBonus off)
--   the tabs:      Pet outfits (a pet) and Spa looks (a wall), the open one gold
--   the grid:      every outfit or look as a picture tile. The one on has a gold edge and a tick (a tap takes it
--                  off); an owned one is white (a tap puts it on); a locked one is dark under a lock, with where it
--                  comes from as a picture (the CatPass paw, or the bell and its bell price). An item that adds to the
--                  collection bonus has a small luck chip.
--
--   CosmeticsWindow.build(root)   makes the window once and returns its layer
--   CosmeticsWindow.set(state)    the State below
--   CosmeticsWindow.onWear(fn)    fn(kind, item) on a tap that asks to wear (item PassWearRules.NONE takes it off)
--   CosmeticsWindow.showTab(kind) opens a tab (the UI gate's scene)
--   CosmeticsWindow.showFilter(key) (looksEasy) picks the All or Mine chip (the UI gate's scene)
-- UI never fires remotes: CosmeticsController does.
--
-- Switch looksClear (issue 2552, Derek 2026-12-09: "make the section have tabs for cosmetics and make them a little
-- bit better. Also, the plus whatever under a lot of the decorations ... is not obvious at all. And the legend at the
-- top is also not that obvious"): the top line becomes one collection bar (the luck now, the looks owned toward the
-- next milestone and what it adds), the tabs are pills with a picture and a word ("Pet outfits", "Spa decor"), and a
-- tile shows its name under the picture with no luck chip. Looks stay looks only: the bar is the one place luck shows.
-- (patternLooks, issue 2997) A locked pattern look shows the coin and its price under its picture, and a tap on it
-- asks to buy it: onWear's fn gets (PatternLookRules.BUY_KIND, id). The server checks the coins.
-- Switch looksEasy (issue 3602, Derek 2026-12-19: "make the looks menu a little more clear and easy to navigate can look
-- at catch a cat cafe repo (decor part) for ideas"), on top of looksClear and after Catch a Cat Cafe's decor cards: every
-- tile ends in a pill that says what a tap does ("Wear", "Use", gold "Take off" or "Remove" on the worn one) or where a
-- locked look comes from (the CatPass paw, a bell, shard or coin price); a line under the tabs shows the worn look's
-- picture and name and "3 / 12" owned; All and Mine chips at its right narrow the grid to the looks the player has
-- (CosmeticsViewRules.action, status, filter). The grid keeps its height for every chip, so the window stays still.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
local GapTidyRules = require(Shared:WaitForChild("GapTidyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
local RoomFillRules = require(Shared:WaitForChild("RoomFillRules"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LockLook = require(script.Parent:WaitForChild("LockLook"))
local MoreBelow = require(script.Parent:WaitForChild("MoreBelow"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local CosmeticsWindow = {}

CosmeticsWindow.WINDOW = CosmeticsViewRules.WINDOW

export type State = {
	top: CosmeticsViewRules.Top,
	tiles: { [string]: { CosmeticsViewRules.Tile } }, -- by kind
}

local SCREEN_MARGIN = 64
local MIN_TAP = 48 -- real px
local SHORT_COLUMNS = 4
-- (gapTidy) a wide Spa decor card, design px: the gap round its picture, its words, its pill
local WIDE_GAP, WIDE_TEXT, WIDE_ICON, WIDE_PILL = 10, 26, 46, 190
local NAME_LEAST = 19 -- design px (shortEvery): a name starts from at least this size and shrinks only to fit
local HOVER_FILL = Color3.fromHex("FFE9F0") -- (shortEvery) a card under the mouse: a soft pink, not the engine's gray
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE38A"), Color3.fromHex("FFC94D")
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("E6E1EA"), Color3.fromHex("C9C2D0")
local LOCKED_FILL = Color3.fromHex("3E3550")
local OWNED_FILL = Color3.fromHex("FFFFFF")
local ON_FILL = Color3.fromHex("FFF1C2")
local CLEAR_FLAG = "looksClear"
-- Switch looksFill (issue 3516, Derek 2026-12-17: "stuff inside the looks section of menu get their bottom cutoff even
-- if they can fit more and make you scroll make it just show more instead below and not so much blank space at bottom
-- of menu"). The grid's list filled a holder of fixed height (MoreBelow.wrap), and Window's windowBig grows only a
-- list of a set height, so the grid kept gridHeight's one row and a peek while tabFrame padded the card to the Pets
-- tab's height: row two cut and blank room under it. With it on the list has a set height (MoreBelow keeps it, and
-- its holder follows), so windowBig grows it down to the card's frame on every tab and more rows show before any
-- scrolling. Client only; off by default.
local FILL_FLAG = "looksFill"
-- Switch looksSwap (issue 3723, Derek 2026-12-21: "little lag spikje when switching between these tabs"): a tab tap
-- drew the whole window twice. The grid's set height came from the open tab's own count, so a tab with fewer looks
-- left its group's frame more room under the card, that change fired Window.onFill, and the window drew every piece
-- again a frame later (about 1,900 pieces built per tap, the grid jumping once in between). With it on the grid's set
-- height comes from the fullest tab, the card holds the same on every tab and a tap draws once.
local SWAP_FLAG = "looksSwap"
local TAB_WORDS: { [string]: string } =
	{ outfit = "Pet outfits", theme = "Spa decor", accessory = "Accessories" } -- (looksClear) by kind
local BAR_TRACK = Color3.fromHex("F3E6FF")
local BAR_FILL = Color3.fromHex("FFC94D")
local EASY_FLAG = CosmeticsViewRules.EASY_FLAG
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F") -- as every Buy and Claim button
local PILL_LOCKED = Color3.fromHex("5E5274") -- a little lighter than the locked tile, so the pill reads on it

local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 34,
		badge = 96,
		pad = 16,
		top = 56,
		text = 26,
		small = 20,
		icon = 36,
		tile = Vector2.new(150, 176),
		pic = 96,
		tab = 56,
		grid = 380,
		gap = 12,
	},
	short = {
		width = 700,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		top = 44,
		text = 22,
		small = 17,
		icon = 26,
		tile = Vector2.new(116, 132),
		pic = 64,
		tab = 48,
		grid = 150,
		gap = 8,
	},
}
type Sizes = typeof(SIZES.full)

local state: State = {
	top = CosmeticsViewRules.top(false, nil, nil),
	tiles = {},
}
-- (spaDecorTab, issue 3724) A window this module draws: the Looks window, or the Spa decor window (a tab of
-- Upgrades). Each keeps its own open tab, chip and drawing; both draw from the one State.
type View = {
	name: string, -- the window's name: CosmeticsViewRules.WINDOW or SPA_WINDOW
	window: Window.Window?,
	content: Frame?,
	tab: string,
	filter: string, -- (looksEasy) "all" or "mine", kept across tabs
	drawn: Drawn?,
}
local looksView: View = {
	name = CosmeticsViewRules.WINDOW,
	tab = CosmeticsViewRules.TABS[1].kind,
	filter = CosmeticsViewRules.FILTERS[1],
}
local spaView: View = {
	name = CosmeticsViewRules.SPA_WINDOW,
	tab = "",
	filter = CosmeticsViewRules.FILTERS[1],
}
-- (looksSwap) a tab or chip tap: the tab row, the status line and the tiles drawn again in the grid already placed
local swap: (view: View, kind: string) -> ()
local draw: (view: View, keep: boolean?) -> ()
-- (looksEasy) a short screen: the tab row holds the chips too, so its pills are tighter and the pills' tick goes
local tight = false
local wearListeners: { (kind: string, item: string) -> () } = {}

-- (decorOwned, issue 3835) the Spa decor window lists only the decor the player has
local function ownedOn(): boolean
	return LiveFlags.isOn(CosmeticsViewRules.OWNED_FLAG)
		and LiveFlags.isOn(CosmeticsViewRules.SPA_FLAG)
end

-- (looksBare, issue 3920) no line of the worn looks and counts under the Looks tabs
local function bareOn(): boolean
	return LiveFlags.isOn(CosmeticsViewRules.BARE_FLAG)
end

-- (looksOwned, issue 3921) the Looks window lists only the looks the player has
local function looksOwnedOn(): boolean
	return LiveFlags.isOn(CosmeticsViewRules.LOOKS_OWNED_FLAG)
end

-- Whether `view` lists only owned looks: All and Mine would show the same tiles, so it has no chips
local function onlyOwned(view: View): boolean
	return if view.name == CosmeticsViewRules.SPA_WINDOW then ownedOn() else looksOwnedOn()
end

-- The tabs `view` shows now: the Looks window's kinds, or (spaDecorTab) the Spa decor window's groups.
local function tabsOf(view: View): { CosmeticsViewRules.Tab }
	return CosmeticsViewRules.tabsIn(
		view.name,
		LiveFlags.isOn(CosmeticsViewRules.ACCESSORY_FLAG),
		LiveFlags.isOn(CosmeticsViewRules.SPA_FLAG),
		state.tiles,
		ownedOn()
	)
end

-- The tiles of `view`'s tab `kind`
local function tilesOf(kind: string): { CosmeticsViewRules.Tile }
	return CosmeticsViewRules.tilesOf(state.tiles, kind, ownedOn(), looksOwnedOn())
end

local function box(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function row(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local function icon(name: string, size: number, parent: Instance, order: number): Frame
	local f = box(`Pic_{name}`, parent)
	f.LayoutOrder = order
	f.Size = UDim2.fromOffset(size, size)
	Icons.draw(name, f)
	return f
end

local function words(text: string, size: number, parent: Instance, order: number): TextLabel
	local label = Kit.outlined("Words", parent)
	label.LayoutOrder = order
	label.Text = text
	label.TextSize = size
	return label
end

local function strip(name: string, parent: Instance, height: number, order: number): Frame
	local f = box(name, parent)
	f.LayoutOrder = order
	f.AutomaticSize = Enum.AutomaticSize.X
	f.Size = UDim2.fromOffset(0, height)
	row(f, true, 6)
	return f
end

-- (looksBright, issue 5206; Derek 2026-12-29: "make most of the menus have the proper colring contrast") the looks in
-- strong colours: worn yellow, owned teal, one to buy orange, locked grey
local BRIGHT_FLAG = "looksBright"
local function brightOn(): boolean
	return LiveFlags.isOn(BRIGHT_FLAG)
end

local function easyOn(): boolean
	return LiveFlags.isOn(EASY_FLAG) and LiveFlags.isOn(CLEAR_FLAG)
end

-- (decorRarity, issue 5337) the Spa decor looks say their rarity
local RARITY_PILL = 27 -- design px: Kit.rarityChip's own height
local function rarityOn(): boolean
	return LiveFlags.isOn(CosmeticsViewRules.RARITY_FLAG)
		and LiveFlags.isOn(CosmeticsViewRules.SPA_FLAG)
		and easyOn()
end

-- (looksEasy) a pill's face: a gradient or a flat fill, round ends, an ink edge
local function pillFace(f: GuiObject, top: Color3, bottom: Color3?)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = if bottom then Kit.WHITE else top
	if bottom then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(top, bottom)
		g.Rotation = 90
		g.Parent = f
	end
	-- on a short screen softer corners than round ends, so the word with its paw has the pill's whole width
	Kit.corner(f, if tight then UDim.new(0, 8) else UDim.new(0.5, 0))
	Kit.stroke(f, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
end

-- (looksEasy) the pill at a tile's foot: what a tap does, or where a locked look comes from
local function actionPill(t: CosmeticsViewRules.Tile, s: Sizes, parent: Instance)
	local action = CosmeticsViewRules.action(t)
	local pill = box("Action", parent)
	pill.LayoutOrder = 4
	-- (Review-QA on PR 3612) on a short screen the pill takes the tile's width and smaller words, so "CatPass" with
	-- its paw and "Take off" stay inside the rim with their outline
	pill.Size = UDim2.fromOffset(s.tile.X - (if tight then 6 else 16), s.icon)
	pill:SetAttribute("Tone", action.tone)
	if action.tone == "on" then
		pillFace(pill, GOLD_TOP, GOLD_BOTTOM)
	elseif action.tone == "locked" then
		pillFace(pill, PILL_LOCKED)
	elseif action.tone == "short" then
		pillFace(pill, ShortLook.face(GREEN_TOP, GREEN_BOTTOM)) -- (shortEvery) too few coins yet
	else
		pillFace(pill, GREEN_TOP, GREEN_BOTTOM)
	end
	row(pill, true, if tight then 2 else 4)
	local pic = if tight and action.tone == "on" then nil else action.icon -- gold says worn; room for "Take off"
	if pic then
		icon(pic, s.icon - 8, pill, 1)
	end
	local say = words(action.word, s.small - (if tight then 3 else 2), pill, 2)
	say.Name = "Word"
	say.TextColor3 = Kit.WHITE
	say.ZIndex = 3
end

-- (looksEasy) the All and Mine chips ("Mine 3": the looks of the tab the player has), the picked one gold
local function filterChips(
	view: View,
	s: Sizes,
	parent: Instance,
	owned: number,
	order: number
): Frame
	local chips = strip("Filters", parent, s.tab, order)
	for index, key in CosmeticsViewRules.FILTERS do
		local open = key == view.filter
		local b = Window.button(
			`Filter_{key}`,
			"",
			chips,
			if open then GOLD_TOP elseif brightOn() then BrightRow.BLUE.top else Kit.WHITE,
			if open then GOLD_BOTTOM elseif brightOn() then BrightRow.BLUE.bottom else Kit.WHITE
		)
		b.LayoutOrder = index
		b.AutomaticSize = Enum.AutomaticSize.X
		b.Size = UDim2.fromOffset(0, s.tab)
		b:SetAttribute("Says", CosmeticsViewRules.FILTER_WORDS[key])
		local bPad = Instance.new("UIPadding")
		local wide = Instance.new("UISizeConstraint") -- a tap target as wide as it is tall, "All" too
		wide.MinSize = Vector2.new(s.tab, 0)
		wide.Parent = b
		local side = if tight then 8 else 16
		bPad.PaddingLeft, bPad.PaddingRight = UDim.new(0, side), UDim.new(0, side)
		bPad.Parent = b
		row(b, true, 4)
		if key == "mine" and not tight then
			icon(CosmeticsViewRules.ON_ICON, s.tab - 22, b, 1)
		end
		local word = CosmeticsViewRules.FILTER_WORDS[key]
		words(if key == "mine" then `{word} {owned}` else word, s.small + 2, b, 2).TextColor3 =
			Kit.WHITE
		b.Activated:Connect(function()
			if view.filter ~= key then
				view.filter = key
				swap(view, view.tab)
			end
		end)
	end
	return chips
end

-- (looksEasy) the line under the tabs: the worn look's picture and name and the count owned at the left, the All and
-- Mine chips at the right (`withChips` false: none, looksOwned)
local function statusRow(
	view: View,
	s: Sizes,
	parent: Instance,
	all: { CosmeticsViewRules.Tile },
	withChips: boolean
)
	local status = CosmeticsViewRules.status(all)
	local line = box("Status", parent)
	line.LayoutOrder = 3
	line.Size = UDim2.new(1, 0, 0, s.tab)
	line:SetAttribute("Says", status.say)
	local left = strip("Now", line, s.tab, 1)
	left.AnchorPoint = Vector2.new(0, 0.5)
	left.Position = UDim2.fromScale(0, 0.5)
	local list = left:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if list then
		list.Padding = UDim.new(0, s.gap)
	end
	local worn = strip("Worn", left, s.tab, 1)
	local first = status.on[1]
	if first then
		for index, t in status.on do
			if index > 2 then
				break
			end
			local pic = icon(t.icon, s.tab - 8, worn, index)
			local tick = box("Tick", pic)
			tick.Size = UDim2.fromScale(0.45, 0.45)
			tick.AnchorPoint = Vector2.new(1, 1)
			tick.Position = UDim2.fromScale(1.05, 1.05)
			tick.ZIndex = 4
			Icons.draw(CosmeticsViewRules.ON_ICON, tick)
		end
		words(
			if #status.on > 1 then `{first.say} +{#status.on - 1}` else first.say,
			s.small,
			worn,
			3
		)
	else
		words("Nothing on", s.small, worn, 1).TextColor3 = Kit.WHITE
	end
	local owned = strip("Owned", left, s.tab, 2)
	icon(CosmeticsViewRules.ICON, s.icon - 4, owned, 1)
	words(`{status.owned} / {status.total}`, s.small, owned, 2).TextColor3 = Kit.GOLD_TEXT
	if not withChips then
		return
	end
	local chips = filterChips(view, s, line, status.owned, 2)
	chips.AnchorPoint = Vector2.new(1, 0.5)
	chips.Position = UDim2.fromScale(1, 0.5)
end

-- The top line: the bonus now, each look's share, the next milestone.
local function topLine(s: Sizes, parent: Instance)
	local top = state.top
	local line = box("Top", parent)
	line.LayoutOrder = 1
	line.Size = UDim2.new(1, 0, 0, s.top)
	row(line, true, s.gap * 2)
	line:SetAttribute("Says", top.say)
	local now = strip("Now", line, s.top, 1)
	icon(top.icon, s.icon + 8, now, 1)
	words(top.now, s.text + 4, now, 2).TextColor3 = Kit.GOLD_TEXT
	if top.each then
		local each = strip("Each", line, s.top, 2)
		icon(CosmeticsViewRules.ICON, s.icon, each, 1)
		words(`= {top.each}`, s.small, each, 2)
	end
	local nextCount, nextText = top.next, top.nextText
	if nextCount and nextText then
		local ahead = strip("Next", line, s.top, 3)
		icon(CosmeticsViewRules.ICON, s.icon, ahead, 1)
		words(`{nextCount}`, s.small, ahead, 2)
		icon(CosmeticsViewRules.LOCK_ICON, s.icon - 8, ahead, 3)
		words(nextText, s.small, ahead, 4).TextColor3 = Kit.GOLD_TEXT
	end
end

-- (looksClear) the collection bar: the luck now, then a bar of looks owned toward the next milestone and what it adds.
-- With collectionBonus off: the count owned alone.
local function collectionBar(s: Sizes, parent: Instance)
	local top = state.top
	local count, nextCount = top.count, top.next
	local card = box("Collection", parent)
	card.LayoutOrder = 1
	card.Size = UDim2.new(1, 0, 0, s.top + 4)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card:SetAttribute("Says", top.say)
	Kit.corner(card, UDim.new(0, 16))
	Kit.stroke(card, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = card
	local list = row(card, true, s.gap)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	local now = strip("Now", card, s.top, 1)
	icon(top.icon, s.icon + 4, now, 1)
	local nowWords = words(top.now, s.text + 2, now, 2)
	nowWords.TextColor3 = Kit.GOLD_TEXT
	if count == nil then
		return
	end
	local luck = words("luck", s.small, now, 3)
	luck.TextColor3 = Kit.WHITE
	-- the bar: looks owned toward the next milestone (full once every milestone is reached)
	local bar = box("Bar", card)
	bar.LayoutOrder = 2
	bar.Size = UDim2.fromOffset(120, s.top - 16) -- fit() below gives it the room left
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = BAR_TRACK
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local share = if nextCount then math.clamp(count / nextCount, 0, 1) else 1
	local fill = box("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = BAR_FILL
	if brightOn() then
		BrightRow.paint(card, BrightRow.TEAL)
		bar.BackgroundColor3 = BrightRow.TRACK
	end
	fill.Size = UDim2.fromScale(if share > 0 then math.max(share, 0.08) else 0, 1)
	Kit.corner(fill, UDim.new(0.5, 0))
	local barWords =
		words(if nextCount then `{count} / {nextCount} looks` else `{count} looks`, s.small, bar, 1)
	barWords.AnchorPoint = Vector2.new(0.5, 0.5)
	barWords.Position = UDim2.fromScale(0.5, 0.5)
	barWords.ZIndex = 3
	local nextText = top.nextText
	local ahead: Frame? = nil
	if nextCount and nextText then
		local goal = strip("Next", card, s.top, 3)
		icon(CosmeticsViewRules.LOCK_ICON, s.icon - 6, goal, 1)
		local goalWords = words(nextText, s.small, goal, 2)
		goalWords.TextColor3 = Kit.GOLD_TEXT
		icon(top.icon, s.icon - 6, goal, 3)
		ahead = goal
	end
	-- the bar takes the room the luck and the next step leave
	local function fit()
		local room = card.AbsoluteSize.X
		local scale = if card.Size.Y.Offset > 0 and card.AbsoluteSize.Y > 0
			then card.AbsoluteSize.Y / card.Size.Y.Offset
			else 1
		local used = now.AbsoluteSize.X
			+ (if ahead then ahead.AbsoluteSize.X + s.gap else 0)
			+ s.gap
		bar.Size =
			UDim2.fromOffset(math.max(120, math.floor((room - used) / scale) - 30), s.top - 16)
	end
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	now:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- (looksClear) a tab pill: its picture and its word, the open one gold.
-- (spaDecorTab) `pills` false: a row with no tab pills (one tab only), for the chips at its end
local function clearTabs(view: View, s: Sizes, parent: Instance, pills: boolean)
	local line = box("Tabs", parent)
	line.LayoutOrder = 2
	line.Size = UDim2.new(1, 0, 0, s.tab)
	row(line, true, s.gap)
	local shownTabs: { CosmeticsViewRules.Tab } = if pills then tabsOf(view) else {}
	for index, each in shownTabs do
		local open = each.kind == view.tab
		local b = Window.button(
			`Tab_{each.kind}`,
			"",
			line,
			if open then GOLD_TOP elseif brightOn() then BrightRow.BLUE.top else Kit.WHITE,
			if open then GOLD_BOTTOM elseif brightOn() then BrightRow.BLUE.bottom else Kit.WHITE
		)
		b.LayoutOrder = index
		b.AutomaticSize = Enum.AutomaticSize.X
		b.Size = UDim2.fromOffset(0, s.tab)
		b:SetAttribute("Says", each.say)
		local bPad = Instance.new("UIPadding")
		bPad.PaddingLeft, bPad.PaddingRight =
			UDim.new(0, if tight then 4 else 10), UDim.new(0, if tight then 8 else 18)
		bPad.Parent = b
		row(b, true, 6)
		icon(each.icon, s.tab - 14, b, 1)
		local say = words(TAB_WORDS[each.kind] or each.say, s.small + 2, b, 2)
		say.TextColor3 = Kit.WHITE
		b:SetAttribute("Open", open)
		if tight then
			local wide = Instance.new("UISizeConstraint") -- a picture only tab stays a whole tap target
			wide.MinSize = Vector2.new(s.tab, 0)
			wide.Parent = b
		end
		b.Activated:Connect(function()
			if view.tab ~= each.kind then
				swap(view, each.kind)
			end
		end)
	end
end

-- (looksEasy) a short screen's tab row also holds the chips; where the words do not fit (bigger text, a narrow card:
-- Review-QA on PR 3612, phonecomfort), the closed tabs show their picture alone, then the open one too. One way only,
-- so the row never flips between the two.
local function fitTabRow(line: Frame)
	local layout = line:FindFirstChildOfClass("UIListLayout") :: UIListLayout?
	if layout == nil then
		return
	end
	local dropped = 0
	local function fit()
		if dropped >= 2 or line.AbsoluteSize.X <= 0 then
			return
		end
		if layout.AbsoluteContentSize.X <= line.AbsoluteSize.X + 1 then
			return
		end
		dropped += 1
		for _, b in line:GetChildren() do
			if b:IsA("GuiButton") and b.Name:match("^Tab_") then
				local open = b:GetAttribute("Open") == true
				local say = b:FindFirstChild("Words") :: GuiObject?
				if say and (dropped == 2 or not open) then
					say.Visible = false
				end
			end
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	line:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

local function tabs(view: View, s: Sizes, parent: Instance)
	local line = box("Tabs", parent)
	line.LayoutOrder = 2
	line.Size = UDim2.new(1, 0, 0, s.tab)
	row(line, true, s.gap)
	for index, each in tabsOf(view) do
		local open = each.kind == view.tab
		local b = Window.button(
			`Tab_{each.kind}`,
			"",
			line,
			if open then GOLD_TOP else GREY_TOP,
			if open then GOLD_BOTTOM else GREY_BOTTOM
		)
		b.LayoutOrder = index
		b.Size = UDim2.fromOffset(s.tab * 2, s.tab)
		b:SetAttribute("Says", each.say)
		row(b, true, 4)
		icon(each.icon, s.tab - 12, b, 1)
		b.Activated:Connect(function()
			if view.tab ~= each.kind then
				view.tab = each.kind
				draw(view)
			end
		end)
	end
end

-- `wide` (gapTidy): the picture at the left, the name and the pill beside it
local function tile(
	t: CosmeticsViewRules.Tile,
	s: Sizes,
	parent: Instance,
	order: number,
	wide: boolean?
)
	-- (gapTidy, issue 3895) a look that can be bought is on sale, not locked: its picture in full on a light card
	local buy = CosmeticsViewRules.buy(t)
	local locked = t.state == "locked" and not (buy ~= nil and LiveFlags.isOn(GapTidyRules.FLAG))
	local bright = brightOn()
	local fill = if bright
		then Kit.WHITE
		elseif t.state == "on" then ON_FILL
		elseif locked then LOCKED_FILL
		else OWNED_FILL
	local b = Instance.new("TextButton")
	b.Name = `Item_{t.id}`
	b.Text = ""
	-- (shortEvery, issue 4017) the engine's own hover turned a white card gray, as if it could not be used
	local ownHover = ShortLook.every()
	b.AutoButtonColor = not locked and not ownHover
	if ownHover and not locked then
		b.MouseEnter:Connect(function()
			b.BackgroundColor3 = if t.state == "on" then fill else HOVER_FILL
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = fill
		end)
		Motion.press(b)
	end
	b.BackgroundColor3 = fill
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(s.tile.X, s.tile.Y)
	Kit.corner(b, UDim.new(0, 18))
	local edge = Kit.stroke(b, if t.state == "on" then 5 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if t.state == "on" then
		edge.Color = Kit.GOLD
	end
	if bright then
		local face = BrightRow.TEAL
		if t.state == "on" then
			face = BrightRow.YELLOW
		elseif locked then
			face = BrightRow.GREY
		elseif buy then
			face = BrightRow.ORANGE
		end
		BrightRow.paint(b, face)
	end
	local rarity = if rarityOn() then CosmeticsViewRules.rarityOf(t) else nil
	local says = CosmeticsViewRules.says(t)
	b:SetAttribute("Says", DeviceWords.say(if rarity then `{rarity}. {says}` else says)) -- (deviceWords)
	b.Parent = parent
	local list = row(b, false, 2)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = b
	local pic = icon(t.icon, s.pic, b, 1)
	local beside: GuiObject = b -- what holds the name and the pill
	if wide then
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, WIDE_GAP)
		beside = box("Beside", b)
		beside.LayoutOrder = 2
		beside.Size = UDim2.fromOffset(s.tile.X - s.pic - 3 * WIDE_GAP, s.pic)
		row(beside, false, WIDE_GAP).VerticalAlignment = Enum.VerticalAlignment.Center
	end
	if locked then
		-- a dark picture under a lock: what it is still shows, so a child knows what to aim for
		local shade = box("Shade", pic)
		shade.BackgroundTransparency = 0.45
		shade.BackgroundColor3 = LOCKED_FILL
		shade.Size = UDim2.fromScale(1, 1)
		shade.ZIndex = 5
		local lock = box("Lock", pic)
		lock.Size = UDim2.fromScale(0.55, 0.55)
		lock.AnchorPoint = Vector2.new(0.5, 0.5)
		lock.Position = UDim2.fromScale(0.5, 0.5)
		lock.ZIndex = 6
		Icons.draw(CosmeticsViewRules.LOCK_ICON, lock)
		if LockLook.on() then
			-- (lockDark, issue 2601) the same dark and the same lock on a white round as every locked row
			shade.BackgroundColor3 = LockLook.SHADE
			shade.BackgroundTransparency = LockLook.see()
			lock:Destroy()
			LockLook.bigLock(pic, math.floor(s.pic * 0.6), UDim2.fromScale(0.5, 0.5))
		end
	end
	local clear = LiveFlags.isOn(CLEAR_FLAG)
	local luck = if clear then nil else t.luck
	-- (windowFit, issue 2317, Derek's phone test: "percentage labels cover the item pictures") the luck chip stands
	-- in the foot row under the picture instead of over its top right corner
	local luckBelow = LiveFlags.isOn("windowFit")
	local foot = strip("Foot", beside, s.icon, 2)
	if luck then
		local chip =
			strip("Luck", if luckBelow then foot else pic, s.icon - 8, if luckBelow then 3 else 0)
		if not luckBelow then
			chip.AnchorPoint = Vector2.new(1, 0)
			chip.Position = UDim2.fromScale(1, 0)
		end
		chip.ZIndex = 7
		icon("Sparkle", s.icon - 10, chip, 1)
		local label = words(luck, s.small - 2, chip, 2)
		label.TextColor3 = Kit.GAIN_STRONG
		label.TextStrokeTransparency = 1
		local stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if stroke then
			stroke.Color = Kit.WHITE -- dark green words read on a white edge, as on the booth's chips
		end
	end
	local pillHigh = 0 -- (decorRarity) what the rarity pill takes from the name's room
	if rarity then
		local across = if wide then s.tile.X - s.pic - 3 * WIDE_GAP else s.tile.X - 12
		local chip = Kit.rarityChip(beside, rarity, RARITY_PILL, 2, across)
		pillHigh = chip.Size.Y.Offset + (if wide then WIDE_GAP else 2)
	end
	if clear then
		-- (looksClear) the look's name under its picture
		local name = Kit.outlined("Name", beside)
		name.LayoutOrder = 3
		name.AutomaticSize = Enum.AutomaticSize.None
		-- two short lines at most ("Reindeer antlers"), so a long name wraps instead of cutting off
		name.Size = UDim2.new(1, -10, 0, (s.small - 2) * 2 + 4)
		name.TextSize = s.small - 2
		name.TextWrapped = true
		name.Text = t.say
		if ShortLook.every() and easyOn() then
			-- (shortEvery, issue 4017) all the room between the picture and the pill, and words that fit it: two lines
			-- of "Diamond wallpaper" are taller than twice their size and ran under the price
			-- (not wide: less the tile's edges, and a gap over and under the name)
			local high = if wide
				then s.pic - s.icon - WIDE_GAP - pillHigh
				else s.tile.Y - 12 - s.pic - s.icon - 4 - pillHigh
			local across = if wide then s.tile.X - s.pic - 3 * WIDE_GAP else s.tile.X
			name.Size = UDim2.new(1, -10, 0, high)
			SmallFit.name(name, t.say, math.max(s.small - 2, NAME_LEAST), across - 10, high - 4)
		end
		if t.state == "owned" then
			foot.Visible = false -- an owned look not worn: its picture and name are enough
		end
	end
	if clear and easyOn() then
		foot.Visible = false
		actionPill(t, s, beside)
		local pill = if wide then beside:FindFirstChild("Action") :: Frame? else nil
		if pill then
			pill.Size =
				UDim2.fromOffset(math.min(s.tile.X - s.pic - 4 * WIDE_GAP, WIDE_PILL), s.icon)
		end
	elseif t.state == "on" then
		icon(CosmeticsViewRules.ON_ICON, s.icon, foot, 1)
	elseif t.state == "locked" then
		icon(t.from, s.icon, foot, 1)
		local price = t.fromText
		if price then
			words(price, s.small, foot, 2).TextColor3 = Kit.WHITE
		end
	end
	if buy then
		b.AutoButtonColor = not ownHover
		b.Activated:Connect(function()
			if BuyGuard.take(`buy:{t.kind}:{t.id}`) then
				for _, fn in wearListeners do
					task.spawn(fn, PatternLookRules.BUY_KIND, buy)
				end
			end
		end)
	end
	if not locked then
		b.Activated:Connect(function()
			local ask = CosmeticsViewRules.ask(t)
			if ask and BuyGuard.take(`wear:{t.kind}:{t.id}`) then
				for _, fn in wearListeners do
					task.spawn(fn, t.kind, ask)
				end
			end
		end)
	end
end

-- Issue 2736: the grid's height in whole rows, never a name cut in half. Where a further row waits, the next row's
-- top (its picture, not its name) peeks in under the last whole one, and the scroll bar shows; a short screen with
-- room for less than one whole row still shows that one row whole.
local PEEK = 0.4 -- the share of a tile that peeks in: its picture's top
-- (decorOwned) The Spa decor window with no decor at all: where decor comes from as a big picture over one short line,
-- grown into the grid's room as the empty Mine note is (RoomFill.note). Kids read it from the picture alone.
local function emptyDecor(
	s: Sizes,
	scroll: ScrollingFrame,
	width: number,
	height: number,
	fillRoom: boolean
)
	local pictures = CosmeticsViewRules.emptyPictures()
	if fillRoom then
		RoomFill.note(scroll, pictures[1], CosmeticsViewRules.emptySay(), width, height, s.small)
		return
	end
	local card = strip("EmptyDecor", scroll, s.tab, 0)
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.new(0.5, 0, 0, s.gap)
	for index, name in pictures do
		icon(name, s.icon, card, index)
	end
	words(CosmeticsViewRules.emptySay(), s.small, card, #pictures + 1)
end

local function gridHeight(s: Sizes, short: boolean, width: number, count: number): number
	local inner = width - 2 * s.pad - 10
	local cols = if short
		then SHORT_COLUMNS
		else math.max(1, math.floor((inner + s.gap) / (s.tile.X + s.gap)))
	local rows = math.max(1, math.ceil(count / cols))
	local step = s.tile.Y + s.gap
	local fit = math.clamp(math.floor((s.grid - 12 + s.gap) / step), 1, rows)
	local whole = 12 + fit * s.tile.Y + (fit - 1) * s.gap
	if fit < rows and whole + s.gap + math.floor(s.tile.Y * PEEK) <= s.grid then
		return whole + s.gap + math.floor(s.tile.Y * PEEK)
	end
	return whole
end

-- (looksClear) the tab row, and (looksEasy) the status line or, on a short screen, the chips at the tab row's end
local function heads(
	view: View,
	s: Sizes,
	holder: Frame,
	all: { CosmeticsViewRules.Tile },
	easy: boolean,
	short: boolean
)
	-- (spaDecorTab, issue 3768; Derek 2026-12-21 on the Spa decor tab: "remove the thing showing check mark beside
	-- ginger bread counter +2 and remove that line and the 8/14 also it just adds bloat and confusion") the Spa decor
	-- window has no status line: the chips end its tab row on every screen, as on a short one.
	-- (looksBare, issue 3920; Derek 2026-12-22: "i said to remove this area from looks juts adds bloat") nor has Looks
	local inRow = short or view.name == CosmeticsViewRules.SPA_WINDOW or bareOn()
	local pills = #tabsOf(view) > 1
	-- (decorOwned, looksOwned) every look the window shows is the player's: All and Mine would be the same, so no chips,
	-- and with one group or none no tab row either (an empty row was a blank band over the empty note)
	local chips = not onlyOwned(view)
	if pills or (easy and inRow and chips) then
		clearTabs(view, s, holder, pills)
	end
	if easy and inRow and not chips then
		local tabsLine = holder:FindFirstChild("Tabs") :: Frame?
		if tabsLine then
			fitTabRow(tabsLine)
		end
	elseif easy and inRow then
		-- (looksEasy) a short screen has no room for one more line: the chips end the tab row
		local tabsLine = holder:FindFirstChild("Tabs") :: Frame?
		if tabsLine then
			local status = CosmeticsViewRules.status(all)
			tabsLine:SetAttribute("Says", status.say)
			filterChips(view, s, tabsLine, status.owned, 10)
			fitTabRow(tabsLine)
		end
	elseif easy then
		statusRow(view, s, holder, all, chips)
	end
end

-- (looksSwap) the count of looks on the fullest tab shown: every tab's grid asks for the same height
local function fullest(view: View): number
	local most = 0
	for _, each in tabsOf(view) do
		most = math.max(most, #tilesOf(each.kind))
	end
	return most
end

-- (looksSwap) what the last whole redraw drew, for a tap that only swaps the tiles
type Drawn = {
	s: Sizes,
	short: boolean,
	easy: boolean,
	scroll: ScrollingFrame,
	grid: Frame,
	note: boolean,
	-- (looksSwap) what the drawing was made for: a reopen (a Pets tab tap back to Looks) or a fill change that finds
	-- them all the same keeps it as it is
	base: string, -- the screen, the window's width and the switches it read
	state: State,
	tab: string,
	filter: string,
	spare: number, -- RoomFill.spare as it was read
	used: number, -- the fill it drew (Window.filled)
	-- the grid's rows run past its set height, so the fill is not used (windowBig grows the grid instead, and the
	-- room read flips with that growth: 9 then 67 design px on a Pets tab tap, each a whole drawing)
	overflow: boolean,
	need: number, -- design px the tab's rows ask for
	gridH: number,
	cols: number,
	tidy: boolean, -- (gapTidy) the Spa decor looks sit at the top, grown
	few: boolean, -- (gapTidy) and are drawn at a size that is this tab's own
	-- (gapTidy, issue 5199) how much larger that many looks are drawn in this window's room
	many: (count: number) -> number,
}

-- (looksSwap) the room fill as the drawing reads it (0 with its switches off)
local function spareNow(w: Window.Window): number
	return if LiveFlags.isOn(FILL_FLAG) and RoomFill.on() then RoomFill.spare(w) else 0
end

-- `keep` (looksSwap): the window opened again or its room fill changed; a drawing made for the same looks, tab, chip,
-- screen and room stays as it is. Before, a Pets tab tap to Looks built its about 500 pieces two or three times over.
draw = function(view: View, keep: boolean?)
	local w, holder = view.window, view.content
	local was = view.drawn
	if w == nil or holder == nil or not w.layer.Visible then
		return -- (looksSwap) a shut window keeps its drawing for the next open
	end
	view.drawn = nil
	-- (spaDecorTab) a tab that moved to the other window, or a Spa decor group with nothing in it: the first tab
	-- shown here opens instead
	local shownTabs = tabsOf(view)
	local here = false
	for _, each in shownTabs do
		here = here or each.kind == view.tab
	end
	if not here and shownTabs[1] then
		view.tab = shownTabs[1].kind
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	s.tab = math.max(s.tab, math.ceil(MIN_TAP / scale))
	if LiveFlags.isOn(CLEAR_FLAG) then
		-- (looksClear) room for a two line name under each picture; on a short screen a lower grid keeps the window,
		-- with its tab row, on screen
		s.tile = Vector2.new(s.tile.X, s.tile.Y + s.small)
		if short then
			s.grid = math.min(s.grid, 128)
		end
	end
	local gave = 0 -- (decorRarity) design px of the picture's height the pill took
	if rarityOn() and view.name == CosmeticsViewRules.SPA_WINDOW then
		-- the pill's room: a phone's card grows by it; elsewhere the picture gives it, so as many rows fit as before
		local high = RARITY_PILL + Kit.chipGrow() + 2
		if short then
			s.tile += Vector2.new(0, high)
		else
			s.pic -= high
			gave = high
		end
	end
	local camera = Workspace.CurrentCamera
	local screen = (if camera then camera.ViewportSize.X else 1280) / scale
	local width = math.min(Window.wide(s.width, w), screen - SCREEN_MARGIN)
	-- (roomFill) what the card holds is taken away to be drawn again: its room is not read until Window.filled (an
	-- empty card read as no height asked for the whole frame as fill, and the window shrank to hold it)
	Window.fillPause(w)
	Window.fit(w, width, s.band, s.title, s.badge)
	local base = table.concat({
		tostring(scale),
		tostring(short),
		tostring(width),
		tostring(easyOn()),
		tostring(LiveFlags.isOn(CLEAR_FLAG)),
		tostring(LiveFlags.isOn(GapTidyRules.FLAG)),
		tostring(LiveFlags.isOn(FILL_FLAG)),
		tostring(ShortLook.every()),
		tostring(RoomFill.on()),
		tostring(LiveFlags.isOn(CosmeticsViewRules.ACCESSORY_FLAG)),
		tostring(LiveFlags.isOn(CosmeticsViewRules.SPA_FLAG)),
		tostring(ownedOn()),
		tostring(bareOn()),
		tostring(looksOwnedOn()),
		tostring(rarityOn()),
	}, " ")
	local spareRead = spareNow(w)
	if
		keep
		and was
		and LiveFlags.isOn(SWAP_FLAG)
		and was.scroll.Parent ~= nil
		and was.base == base
		and was.state == state
		and was.tab == view.tab
		and was.filter == view.filter
		and (
			was.spare == spareRead
			-- rows past the grid: the fill is not drawn, so a new read changes nothing
			or was.overflow
		)
	then
		view.drawn = was
		Window.filled(w, was.used)
		return
	end
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local pad = holder:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad then
		pad.PaddingTop = UDim.new(0, s.pad)
		pad.PaddingBottom = UDim.new(0, s.pad)
		pad.PaddingLeft = UDim.new(0, s.pad)
		pad.PaddingRight = UDim.new(0, s.pad)
	end
	local easy = easyOn()
	tight = easy and short
	local all: { CosmeticsViewRules.Tile } = tilesOf(view.tab)
	-- (spaDecorTab) the collection bar is the pets' luck: the Looks window's alone
	local bar = view.name == CosmeticsViewRules.WINDOW
	if LiveFlags.isOn(CLEAR_FLAG) then
		if bar then
			collectionBar(s, holder)
		end
		heads(view, s, holder, all, easy, short)
	else
		if bar then
			topLine(s, holder)
		end
		tabs(view, s, holder)
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Grid"
	scroll.LayoutOrder = if easy then 4 else 3
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = Kit.INK_SOFT -- a bar a child can see says the list goes on
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	-- the grid in a holder with the "more below" mark over its foot (switch edgeRoom, issue 2764: on an iPhone 14 the
	-- Pet outfits list showed one row and no sign of more; off: the mark never shows)
	local fill = LiveFlags.isOn(FILL_FLAG)
	local gridHolder = MoreBelow.wrap(scroll, "GridHolder", holder, 12, fill)
	-- (gapTidy, issue 3895) on a tablet or a PC the Spa decor looks sit at the top, their pictures grown into the room
	-- the tab group's frame leaves; sized for the fullest tab, so a tab tap keeps every tile's size
	local tidy = fill
		and not short
		and RoomFill.on()
		and view.name == CosmeticsViewRules.SPA_WINDOW
		and LiveFlags.isOn(GapTidyRules.FLAG)
	local taller, took = 0, 0 -- design px each tile grew, and all the rows together
	if tidy then
		local plainH = gridHeight(s, short, width, fullest(view))
		local across =
			math.max(1, math.floor((width - 2 * s.pad - 10 + s.gap) / (s.tile.X + s.gap)))
		local rowsMost = math.ceil(fullest(view) / across)
		if rowsMost > 0 and 12 + rowsMost * (s.tile.Y + s.gap) - s.gap <= plainH then
			taller = GapTidyRules.picGrow(RoomFill.spare(w), rowsMost, s.pic, s.tile.X)
			took = rowsMost * taller
			s.pic += taller
			s.tile = Vector2.new(s.tile.X, s.tile.Y + taller)
			s.grid += took
		end
	end
	-- (looksEasy) the height of every tile of the tab, whatever the chip: the window stays still on a chip tap
	local gridH =
		gridHeight(s, short, width, if LiveFlags.isOn(SWAP_FLAG) then fullest(view) else #all)
	if fill then
		-- (looksFill) a set height windowBig can grow into the card's frame (the holder follows it)
		scroll.Size = UDim2.new(1, 0, 0, gridH)
	else
		gridHolder.Size = UDim2.new(1, 0, 0, gridH)
	end
	local grid = box("Inside", scroll)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	-- on a short screen at most SHORT_COLUMNS across, centred, so no tile reaches the thumbstick's corner
	grid.Size = if short
		then UDim2.fromOffset(SHORT_COLUMNS * s.tile.X + (SHORT_COLUMNS - 1) * s.gap, 0)
		else UDim2.new(1, -10, 0, 0)
	grid.AnchorPoint = Vector2.new(0.5, 0)
	grid.Position = UDim2.fromScale(0.5, 0)
	local room = Instance.new("UIPadding") -- the gold edge of a worn tile stays inside the scroll
	room.PaddingTop, room.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	if fill then
		-- (looksFill) a grid grown to the frame's edge by a hair less than its foot room still shows its "more below"
		-- mark with every row whole (6 px over MoreBelowRules.SLACK): the foot keeps just the worn tile's edge.
		-- (issue 3713) A worn tile's gold edge is 5 px and draws outside the tile: on a short screen windowRoom
		-- squeezes the list (2 px at 667 x 375) and the foot cut that edge, so there the rows start 1 px higher
		room.PaddingBottom = UDim.new(0, 4)
		if short then
			room.PaddingTop = UDim.new(0, 5)
		end
	end
	room.Parent = grid
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(s.tile.X, s.tile.Y)
	layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local spaOwned = ownedOn() and view.name == CosmeticsViewRules.SPA_WINDOW
	local owned = onlyOwned(view)
	local shown: { CosmeticsViewRules.Tile } = if easy and not owned
		then CosmeticsViewRules.filter(all, view.filter)
		else all
	-- (gapTidy) four looks as two rows of two wide cards in the grid's room, fewer as one row of larger ones (one row
	-- at the usual size left half of the grid blank)
	-- (issue 5199) more than four: rows of larger looks where the usual ones leave a band empty under them
	local ownS: Sizes? = nil
	local wide = false
	local many = function(_count: number): number
		return 1
	end
	if tidy and easy and LiveFlags.isOn(CLEAR_FLAG) then
		local cardW = math.max(width, w.card.Size.X.Offset) - 2 * s.pad - 10
		local gridRoom = gridH + math.max(0, RoomFill.spare(w) - took) - 12
		local wideH = GapTidyRules.wideHeight(#shown, gridRoom, s.gap)
		many = function(count: number): number
			return GapTidyRules.manyGrow(count, cardW, gridRoom, s.tile.X, s.tile.Y, s.gap)
		end
		local grow = if #shown > GapTidyRules.WIDE_COUNT
			then many(#shown)
			else GapTidyRules.fewGrow(#shown, cardW, gridRoom, s.tile.X, s.tile.Y, s.gap)
		if wideH then
			local big: Sizes = table.clone(s)
			big.tile = Vector2.new(math.floor((cardW - s.gap) / 2), wideH)
			big.pic = math.floor(math.min(wideH - 2 * WIDE_GAP, big.tile.X * 0.45))
			big.small, big.icon = WIDE_TEXT, WIDE_ICON
			ownS, wide = big, true
		elseif grow > 1 then
			local big: Sizes = table.clone(s)
			big.tile = Vector2.new(math.floor(s.tile.X * grow), math.floor(s.tile.Y * grow))
			big.pic = math.floor((s.pic + gave) * grow) - gave -- the pill does not grow, so the picture does
			big.small, big.icon = math.floor(s.small * grow), math.floor(s.icon * grow)
			ownS = big
		end
		if ownS then
			layout.CellSize = UDim2.fromOffset(ownS.tile.X, ownS.tile.Y)
		end
	end
	for index, t in shown do
		tile(t, ownS or s, grid, index, wide)
	end
	-- (roomFill, issue 3646) the grid grows into the room its tab group's frame leaves under it (the Pets tab's
	-- height), and its rows spread over a grid taller than they are, so no blank band shows under the last row
	local roomFill = fill and RoomFill.on()
	local spare = if roomFill then math.max(0, RoomFill.spare(w) - took) else 0
	-- a grid with rows out of sight is windowBig's (looksFill grows it to the frame's edge): the spare on top ran the
	-- window 24 px past a Fire tablet's bottom once earlier opens had left a frame (LooksFilloutfit, full run order)
	local inner = width - 2 * s.pad - 10
	local cols = if short
		then SHORT_COLUMNS
		else math.max(1, math.floor((inner + s.gap) / (s.tile.X + s.gap)))
	local rows = math.ceil(#all / cols) -- every tile of the tab, as gridH: a chip tap keeps the grid still
	local need = 12 + rows * s.tile.Y + math.max(rows - 1, 0) * s.gap
	local over = need > gridH and ownS == nil
	if over and #shown > 0 then
		spare = 0 -- (an empty Mine keeps it: its picture takes the room)
	end
	if spare > 0 then
		scroll.Size = UDim2.new(1, 0, 0, gridH + spare)
	end
	Window.filled(w, spare + took)
	if roomFill then
		if looksOwnedOn() and view.name == CosmeticsViewRules.WINDOW then
			grid:SetAttribute(RoomFill.MOST_ATTR, RoomFillRules.FEW_ZOOM) -- a few owned looks show bigger
		end
		RoomFill.spread(scroll, grid, tidy)
	end
	if LiveFlags.isOn(CLEAR_FLAG) then
		view.drawn = {
			s = s,
			short = short,
			easy = easy,
			scroll = scroll,
			grid = grid,
			note = (easy or owned) and #shown == 0,
			base = base,
			state = state,
			tab = view.tab,
			filter = view.filter,
			spare = spareRead,
			used = spare + took,
			overflow = spare + took == 0 and over,
			need = need,
			gridH = gridH,
			cols = cols,
			few = tidy and (#shown <= GapTidyRules.WIDE_COUNT or ownS ~= nil),
			many = many,
			tidy = tidy,
		}
	end
	if spaOwned and #shown == 0 then
		emptyDecor(s, scroll, width - 2 * s.pad, gridH + spare, roomFill)
	elseif (easy or owned) and #shown == 0 and roomFill then
		-- (roomFill) Mine with none owned yet: the CatPass's picture big in the middle of the grid's room
		local pic, say = CosmeticsViewRules.noneYet(CosmeticCrateRules.on())
		RoomFill.note(scroll, pic, say, width - 2 * s.pad, gridH + spare, s.small)
	elseif (easy or owned) and #shown == 0 then
		-- (looksEasy) Mine with none owned yet: where looks come from, as a picture
		local empty = strip("Empty", scroll, s.tab, 0)
		empty.AnchorPoint = Vector2.new(0.5, 0)
		empty.Position = UDim2.new(0.5, 0, 0, s.gap)
		local pic, say = CosmeticsViewRules.noneYet(CosmeticCrateRules.on())
		icon(pic, s.icon, empty, 1)
		words(say, s.small, empty, 2)
	end
end

-- (looksSwap) A tab or chip tap. Before, it drew the whole window again, and the card's new height (its grid's set
-- height came from the tab's own count) changed the room its group's frame left under it, so Window.onFill drew it all
-- once more a frame later. Now the card keeps its place and size: the tab row and status line (each one row high) and
-- the tiles inside the grid already placed are drawn again. An empty Mine (its note takes the grid's room) and any
-- tap before a whole redraw still draw the whole window.
swap = function(view: View, kind: string)
	view.tab = kind
	local w, holder, d = view.window, view.content, view.drawn
	if
		not LiveFlags.isOn(SWAP_FLAG)
		or w == nil
		or holder == nil
		or d == nil
		or not w.layer.Visible
		or d.scroll.Parent == nil
		or d.easy ~= easyOn()
	then
		draw(view)
		return
	end
	local all: { CosmeticsViewRules.Tile } = tilesOf(view.tab)
	local shown: { CosmeticsViewRules.Tile } = if d.easy and not onlyOwned(view)
		then CosmeticsViewRules.filter(all, view.filter)
		else all
	-- (gapTidy) a tab of few looks, or of larger ones, is a drawing of its own
	if
		d.note
		or #shown == 0
		or d.few
		or (d.tidy and (#shown <= GapTidyRules.WIDE_COUNT or d.many(#shown) > 1))
	then
		draw(view)
		return
	end
	-- a gamepad's pick on the tapped tab or chip stays on it once it is drawn again
	local picked = GuiService.SelectedObject
	local pickedName = if picked ~= nil and picked:IsDescendantOf(holder) then picked.Name else nil
	for _, name in { "Tabs", "Status" } do
		local old = holder:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	heads(view, d.s, holder, all, d.easy, d.short)
	for _, child in d.grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	d.scroll.CanvasPosition = Vector2.zero
	for index, t in shown do
		tile(t, d.s, d.grid, index)
	end
	d.tab, d.filter = view.tab, view.filter
	local rows = math.ceil(#all / d.cols)
	d.need = 12 + rows * d.s.tile.Y + math.max(rows - 1, 0) * d.s.gap
	d.overflow = d.need > d.gridH
	if pickedName then
		local found = holder:FindFirstChild(pickedName, true)
		if found and found:IsA("GuiObject") then
			local again = (found :: any) :: GuiObject
			pcall(function()
				GuiService.SelectedObject = again
			end)
		end
	end
end

-- Draws both windows again (each only while open).
function CosmeticsWindow.refresh()
	draw(looksView)
	draw(spaView)
end

function CosmeticsWindow.set(new: State)
	state = new
	CosmeticsWindow.refresh()
end

-- Opens tab `kind` in the window that shows it (the UI gate's scene): a Spa decor group goes to that window
function CosmeticsWindow.showTab(kind: string)
	local spaHas = false
	for _, each in tabsOf(spaView) do
		spaHas = spaHas or each.kind == kind
	end
	if spaHas then
		spaView.tab = kind
	else
		looksView.tab = kind
	end
	CosmeticsWindow.refresh()
end

-- (looksEasy) picks the All or Mine chip in both windows (the UI gate's scene)
function CosmeticsWindow.showFilter(key: string)
	local pick = if table.find(CosmeticsViewRules.FILTERS, key)
		then key
		else CosmeticsViewRules.FILTERS[1]
	looksView.filter = pick
	spaView.filter = pick
	CosmeticsWindow.refresh()
end

function CosmeticsWindow.onWear(fn: (kind: string, item: string) -> ())
	table.insert(wearListeners, fn)
end

local function build(view: View, title: string, badge: string, root: Instance): Frame
	local w = Window.new(view.name, title, badge, root)
	view.window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		draw(view, true)
	end)
	-- (roomFill) the room its tab group's frame leaves changed: the grid takes it
	RoomFill.onFill(w, function()
		if RoomFill.on() then
			draw(view, true)
		end
	end)
	local holder = box("Looks", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	row(holder, false, 10)
	view.content = holder
	Window.onTextSize(w.layer, function()
		draw(view)
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			draw(view)
		end)
	end
	return w.layer
end

-- The Looks window
function CosmeticsWindow.build(root: Instance): Frame
	return build(looksView, CosmeticsViewRules.TITLE, CosmeticsViewRules.ICON, root)
end

-- (spaDecorTab, issue 3724) The Spa decor window, a tab of Upgrades
function CosmeticsWindow.buildSpa(root: Instance): Frame
	return build(spaView, CosmeticsViewRules.SPA_TITLE, CosmeticsViewRules.SPA_ICON, root)
end

return CosmeticsWindow
