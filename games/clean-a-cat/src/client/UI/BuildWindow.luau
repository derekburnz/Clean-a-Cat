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
--   BuildWindow.mark(kind, id, seconds)  (showMeRow, issue 1811) that row first on its tab, ringed in gold with a
--                                    hand on its button, until it is pressed, the window closes or the time is up
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildTabRules = require(Shared:WaitForChild("BuildTabRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local ShowMeRules = require(Shared:WaitForChild("ShowMeRules"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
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
local EDGE_ROOM = 4 -- design px inside the scrolling list for the rows' outlines
local TAB_ON = Color3.fromHex("45226B") -- the chosen tab, as in the Cat Index
local DOT = Color3.fromHex("3DBF3F") -- a tab with a Buy the player can afford now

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
}

local parts: Parts? = nil
local buildRows: { BuildViewRules.Row } = {}
local upgradeRows: { BuildViewRules.Row } = {}
local pressListeners: { (kind: string, id: string) -> () } = {}
local chosenTab: string = BuildTabRules.BUILD -- buildTabs: the tab last pressed, kept while the window closes
-- Each drawn row's words and button by "<kind>_<id>", so a ticking countdown changes only its words (issue 822): a
-- row rebuilt every second costs a phone a full redraw and can drop a tap whose button is replaced mid press.
local drawnSays: { [string]: TextLabel } = {}
local drawnButtons: { [string]: GuiButton } = {}
local offerShown = false -- (busyOffer, issue 1741) the "Your builder is busy" line
local offerListeners: { () -> () } = {}
local OFFER_FILL = Color3.fromHex("F3E8FF") -- pale lilac: a note, not a build row
local LILAC_TOP, LILAC_BOTTOM = Color3.fromHex("B48CFF"), Color3.fromHex("8B5CF6")
local pinFit: ((width: number) -> number)? = nil -- (buildPin) HUD/BuildTracker's strip: its height for a width
-- (showMeRow, issue 1811) the row a guide card's "Show me" pointed at, by "<kind>_<id>", and os.clock() when the
-- mark goes
local markedKey: string? = nil
local markedUntil = 0
local MARK_GOLD = Color3.fromHex("FFD84D") -- Spotlight's ring gold
local MARK_RING = 5 -- design px
local MARK_FILL = Color3.fromHex("FFF6CF")
local MARK_HAND = 0.9 -- of the button's height

local function rowKey(row: BuildViewRules.Row): string
	return `{row.kind}_{row.id}`
end

local function markOf(): string?
	if markedKey ~= nil and os.clock() >= markedUntil then
		markedKey = nil
	end
	return markedKey
end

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

local function measure(text: string, size: number): number
	local drawn = math.max(size, TEXT_FLOOR)
	return TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(2000, 200)).X * MEASURE_SLACK
end

-- A row's line as drawn: with the switch plainWords "Tier 2 to 3" reads "Level 2 to 3" (issue 1445).
local function sayOf(row: BuildViewRules.Row): string
	if LiveFlags.isOn(BuildViewRules.READ_FLAG) then
		-- (buildRead) what it does has its own line, so this line keeps the rest: price, time, tier
		return PlainWordsRules.wordsNow(BuildViewRules.restOf(row, BuildViewRules.doesOf(row)))
	end
	return PlainWordsRules.wordsNow(row.say)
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
	local marked = markOf() == card.Name
	if marked then
		-- a gold ring just inside the row's ink edge (the list clips anything past the edge) on a pale gold fill
		edge.Color = Kit.INK
		card.BackgroundColor3 = MARK_FILL
		card:SetAttribute("Marked", true)
		local ring = frame("ShowMeRing", card)
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		-- the card pads its sides by 10: 20 wider than the room inside it is the card's own width
		ring.Size = UDim2.new(1, 20 - MARK_RING * 2, 1, -MARK_RING * 2)
		Kit.corner(ring, UDim.new(0, 18 - MARK_RING))
		local gold = Kit.stroke(ring, MARK_RING)
		gold.Color = MARK_GOLD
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

	local used = 0
	local action = row.action
	if row.state == "buy" and action then
		local width = math.ceil(measure(action, s.buttonText)) + BUTTON_PAD
		width = math.max(width, buttonH + 24)
		local button = if row.short
			then Window.button("Action", action, card, GREY_TOP, GREY_BOTTOM)
			else Window.button("Action", action, card, GREEN_TOP, GREEN_BOTTOM)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(1, 0.5)
		button.Size = UDim2.fromOffset(width, buttonH)
		button.TextSize = s.buttonText
		button:SetAttribute(
			"Says",
			if does
				then `{action} {row.name}, {does}, {sayOf(row)}`
				else `{action} {row.name}, {sayOf(row)}`
		)
		drawnButtons[card.Name] = button
		if marked then
			-- the show-how hand, its finger on the button's lower right corner; it takes no press
			local hand = frame("ShowMeHand", button)
			hand.AnchorPoint = Vector2.new(0.5, 0)
			hand.Position = UDim2.fromScale(0.9, 0.5)
			hand.Size = UDim2.fromOffset(buttonH * MARK_HAND, buttonH * MARK_HAND)
			hand.ZIndex = button.ZIndex + 2
			Icons.draw("Hand", hand).ZIndex = hand.ZIndex
		end
		local kind, id = row.kind, row.id
		button.Activated:Connect(function()
			if markedKey == `{kind}_{id}` then
				markedKey = nil -- pressed: the mark goes with the next draw
			end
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
	drawnSays[card.Name] = say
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
	end
	return height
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

-- (busyOffer) The small pill at the end of the tabs row: the two builders' picture and "2 builders".
local function drawOfferPill(row: Frame, s: Sizes, height: number)
	local button = Instance.new("TextButton")
	button.Name = "BusyOffer"
	button.LayoutOrder = 99
	button.AutoButtonColor = true
	button.AutomaticSize = Enum.AutomaticSize.X
	button.Size = UDim2.fromOffset(0, height)
	button.Font = Kit.FONT
	button.TextSize = s.tabText
	button.Text = BuildViewRules.BUSY_SHORT
	button.BackgroundColor3 = OFFER_FILL
	button.TextColor3 = Kit.INK
	button:SetAttribute("Says", `{BuildViewRules.BUSY_NAME}. {BuildViewRules.BUSY_SAY}`)
	Kit.minText(button)
	Kit.corner(button, UDim.new(0.5, 0))
	local edge = Kit.stroke(button, 3)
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
end

local redraw: () -> ()

-- buildTabs: the pill tabs, the chosen one filled; a dot on a tab with a Buy the player can afford. Returns the row's
-- height in design px.
local function drawTabs(tabs: { BuildTabRules.Tab }, chosen: string, s: Sizes, row: Frame): number
	for _, child in row:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local scale = Kit.screenScale()
	local height = math.max(s.tab, math.ceil(MIN_TAP / scale))
	for index, tab in tabs do
		local on = tab.name == chosen
		local button = Instance.new("TextButton")
		button.Name = `Tab{tab.name}`
		button.LayoutOrder = index
		button.AutoButtonColor = true
		button.AutomaticSize = Enum.AutomaticSize.X
		button.Size = UDim2.fromOffset(0, height)
		button.Font = Kit.FONT
		button.TextSize = s.tabText
		button.Text = tab.name
		button.BackgroundColor3 = if on then TAB_ON else Kit.WHITE
		button.TextColor3 = if on then Kit.WHITE else Kit.INK
		button:SetAttribute("Says", if tab.dot then `{tab.name}, something to buy` else tab.name)
		Kit.minText(button)
		Kit.corner(button, UDim.new(0.5, 0))
		local edge = Kit.stroke(button, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = Kit.INK
		local least = Instance.new("UISizeConstraint")
		least.MinSize = Vector2.new(height + 24, 0)
		least.Parent = button
		local side = Instance.new("UIPadding")
		side.PaddingLeft, side.PaddingRight =
			UDim.new(0, 22), UDim.new(0, if tab.dot then 32 else 22)
		side.Parent = button
		if tab.dot then
			local dot = frame("Dot", button)
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.new(1, 10, 0.5, 0) -- just after the word, inside the pill's right padding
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
	return height + EDGE_ROOM * 2
end

function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local screen = screenSize(scale)
	local width = math.min(s.width, screen.X - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad
	p.stack.Padding = UDim.new(0, s.gap)
	for _, child in p.scroller:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	table.clear(drawnSays)
	table.clear(drawnButtons)
	local total = 0
	local order = 0
	local function add(height: number)
		total += height + (if order > 1 then s.gap else 0)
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
	p.tabsRow.Position = UDim2.fromOffset(0, pinHigh)
	local tabsHigh = 0
	local tabbed = LiveFlags.isOn(BuildTabRules.FLAG)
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
	if tabbed then
		local tabs = BuildTabRules.tabs(buildRows, upgradeRows)
		local shownTab = BuildTabRules.pick(tabs, chosenTab)
		local chosen = if shownTab then shownTab.name else chosenTab
		tabsHigh = drawTabs(tabs, chosen, s, p.tabsRow) + s.gap
		if offered then
			drawOfferPill(p.tabsRow, s, tabsHigh - s.gap - EDGE_ROOM * 2)
		end
		if shownTab then
			-- (showMeRow) the marked row first, so it is in sight without a scroll
			local rows = ShowMeRules.first(shownTab.rows, rowKey, markOf())
			for _, row in rows do
				order += 1
				add(drawRow(row, order, s, p.scroller))
			end
		end
	elseif #buildRows > 0 then
		order += 1
		add(heading("Builds", order, s, p.scroller))
		for _, row in ShowMeRules.first(buildRows, rowKey, markOf()) do
			order += 1
			add(drawRow(row, order, s, p.scroller))
		end
	end
	if not tabbed and #upgradeRows > 0 then
		order += 1
		add(heading("Upgrades", order, s, p.scroller))
		for _, row in ShowMeRules.first(upgradeRows, rowKey, markOf()) do
			order += 1
			add(drawRow(row, order, s, p.scroller))
		end
	end
	-- as tall as the rows, but never past the room under Roblox's top bar; past that it scrolls
	-- on a short screen with the pinned strip and the tabs both showing, the X came up over the coin pill: keep
	-- PIN_SHORT_ROOM more clear there
	local room = screen.Y
		- TOPBAR / scale
		- s.room
		- s.band
		- s.pad * 2
		- tabsHigh
		- pinHigh
		- (if short and pinHigh > 0 and tabbed then PIN_SHORT_ROOM else 0)
	local shown = math.max(s.rowH, math.min(total, room))
	p.scroller.Position = UDim2.fromOffset(0, tabsHigh + pinHigh)
	p.scroller.Size = UDim2.new(1, 0, 0, shown + EDGE_ROOM * 2)
	p.scroller.CanvasSize = UDim2.fromOffset(0, total + EDGE_ROOM * 2)
	p.scroller.ScrollingEnabled = total > shown
end

-- Changes only the words of rows already drawn; false when one is missing and the window must draw again.
local function retext(rows: { BuildViewRules.Row }): boolean
	for _, row in rows do
		local key = `{row.kind}_{row.id}`
		local say: TextLabel? = drawnSays[key]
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

-- buildTabs: shows tab `name` (one of BuildTabRules.ORDER) the next time the window draws, as a press on it does.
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
-- (showMeRow, issue 1811) Marks row `kind`, `id` for `seconds`: its tab is chosen, it is drawn first, ringed in gold
-- with the show-how hand on its button. Called before UI.open, so the window draws it as it shows. A row that is not
-- in the lists marks nothing.
function BuildWindow.mark(kind: string, id: string, seconds: number)
	local key = `{kind}_{id}`
	local found: BuildViewRules.Row? = nil
	for _, list in { buildRows, upgradeRows } do
		for _, row in list do
			if row.kind == kind and row.id == id then
				found = row
			end
		end
	end
	if found == nil then
		return
	end
	markedKey, markedUntil = key, os.clock() + seconds
	chosenTab = BuildTabRules.tabOf(found)
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
	task.delay(seconds, function()
		if markedKey == key and os.clock() >= markedUntil then
			markedKey = nil
			BuildWindow.refresh()
		end
	end)
end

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

function BuildWindow.onPress(fn: (kind: string, id: string) -> ())
	table.insert(pressListeners, fn)
end

function BuildWindow.build(root: Instance): Frame
	local window = Window.new(BuildViewRules.WINDOW, BuildViewRules.TITLE, "Build", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
		else
			markedKey = nil -- (showMeRow) a mark lasts one look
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
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, EDGE_ROOM), UDim.new(0, EDGE_ROOM + 10)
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

	parts = {
		window = window,
		pad = pad,
		scroller = scroller,
		stack = stack,
		tabsRow = tabsRow,
		pinned = pinned,
	}
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BuildViewRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(BuildViewRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return BuildWindow
