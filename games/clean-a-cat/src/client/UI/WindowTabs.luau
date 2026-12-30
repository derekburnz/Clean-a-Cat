--!strict
-- WindowTabs: picture tabs beside an open window, so a few windows read as one (switch hudQuick, issue 2193, Derek
-- 2026-12-08: "what menus we can merge together into one button"; plan docs/design/clean-a-cat/features/hud-layout.md).
-- The quick menu shows Shop, Build, Cats, Helpers and Claim, and the top bar Quests, Daily and the gear; the windows
-- they no longer have a button for are a tab of one that does: Pets and Looks in Cats, Supplies in Shop (in Build with
-- shopOnly, issue 2314), the CatPass and Trophies in Quests, the free cat in Claim. While a window of a group is open
-- and two or more of its tabs may show, a row of round picture tabs sits in its title band right after the title, the
-- open one lit gold; a tap opens that window (UI.open closes the other). In the band, not beside the card: a phone's
-- Shop fills the screen and has its own side tabs. A tab with something waiting has a red "!". Pictures only, so it
-- works without reading. Nothing opens by itself, and the UI never fires a remote.
--
--   WindowTabs.build(open)                open(window) runs on a tab's tap
--   WindowTabs.add(lead, window, icon, shown)  adds a tab to `lead`'s group (a later feature's own window, e.g.
--                                         Profile in Settings); shown() says if it may show
--   WindowTabs.show(window, frame)        a window opened (UI.onOpened): the column shows while `frame` stays visible
--   WindowTabs.waitingFrom(fn)            fn(window) -> boolean: a tab's red "!" (SideButtons.waiting); returns the old fn
--   WindowTabs.button(window)             (tabArrow, issue 4377) that window's tab in the row showing now, or nil
--   WindowTabs.grow()                     (packAfterGift, issue 5143) a tab may show from now on: the open window's row
--                                         is drawn again when it has one more
--   WindowTabs.solo(window)               (freePetSolo, issue 3765) the next open of `window` shows no tab row, until it
--                                         closes or another window opens: the free pet stand's ring opens the Gift
--                                         window on its own, with nothing beside the group Join to tap instead
--
-- Switch windowTabRow (issue 2551, Derek 2026-12-09: "make the tabs a little more obvious as to what they actually
-- are ... they're kind of colliding with each other and going out almost out of the menu"): the tabs stand in the
-- band in the title's place, as pills with a picture and a short word ("Index", "Pets", "Looks"), like the Quests
-- window's tab pills, with a gap between them and never past the coins or the X. The open one is gold and names the
-- window, so the title hides while they show; the window grows no taller (a row under the band pushed the tallest
-- windows off a small phone). A band too narrow for the words keeps the pictures alone.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local PawLess = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PawLess"))
local TrueWordsRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrueWordsRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MenuIcons = require(script.Parent:WaitForChild("MenuIcons"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))

local WindowTabs = {}

WindowTabs.FLAG = "hudQuick"
WindowTabs.BACK_FLAG = "windowBack" -- (issue 2733) no one-way tab rows
WindowTabs.ONE_WAY = { CatPass = true } :: { [string]: boolean }

local GAP = 8 -- the window's design px between tabs
local AFTER_TITLE = 14 -- the window's design px from the title to the first tab
local CLOSE_GAP = 6 -- the window's design px between the last tab and the window's X
local MIN_TAP = 44 -- real px
local LIT_TOP, LIT_EDGE = Color3.fromHex("FFE98F"), Color3.fromHex("E8A21A")
local ALERT_RED = Color3.fromHex("E83A3A")

export type Tab = { window: string, icon: string, shown: () -> boolean }

local groups: { [string]: { Tab } } = {} -- by lead window, in order
-- every tab's window to its groups' leads, in the order added: a window may sit in two groups, each tab with its own
-- `shown` (shopOnly, issue 2314: Supplies in Shop's group with the switch off, in Build's with it on)
local leadsOf: { [string]: { string } } = {}

local row: Frame? = nil -- the tabs now, in the open window's band
local soloWindow: string? = nil -- (freePetSolo) the window opened on its own, with no tab row
local soloWatch: RBXScriptConnection? = nil -- its Visible, to end the solo open when it closes
local openFn: ((window: string) -> ())? = nil
local waitingFn: ((window: string) -> boolean)? = nil
local watching: { RBXScriptConnection } = {} -- the open window's Visible, X and title, while the row shows
-- (tabRowWide, issue 2837) where across the screen the X stood for each row of this open, and how many times the row
-- was laid again: laying the pills out moved the X, whose watcher laid them out again, in a
-- loop ("Maximum event re-entrancy depth exceeded" at the watcher)
local WIDE_FLAG = "tabRowWide"
local CALM_FLAG = "tabRowCalm" -- (issue 2860) a red "!" takes no width in the row
-- (switch rowTapWide) a pill drawn as its picture alone is a 44 px tap across as well as down: three pictures in the
-- Build window's row (Build, Supplies, Spa decor) were 37.5 px wide taps on a 667 x 375 phone with a controller
local TAP_WIDE_FLAG = "rowTapWide"
local AGAIN_MAX = 3
local laidFor: { number } = {}
local laidAgain = 0

function WindowTabs.add(lead: string, window: string, icon: string, shown: () -> boolean)
	local group = groups[lead]
	if group == nil then
		group = {}
		groups[lead] = group
	end
	table.insert(group, { window = window, icon = icon, shown = shown })
	local leads = leadsOf[window]
	if leads == nil then
		leads = {}
		leadsOf[window] = leads
	end
	table.insert(leads, lead)
end

-- (rewardsOne, issue 3529) leads whose group stands down while retired() is true: the play gifts card leads its own
-- group with the switch off, and is a tab of the Rewards (Daily) group with it on
local retiredBy: { [string]: () -> boolean } = {}

function WindowTabs.retire(lead: string, retired: () -> boolean)
	retiredBy[lead] = retired
end

local function retired(lead: string): boolean
	local fn = retiredBy[lead]
	return fn ~= nil and fn()
end

-- The lead of the group `window` shows in now: the first whose own tab for it may show (a lead is always its own
-- group's, unless retired), else the first it was added to that is not retired.
local function leadNow(window: string): string?
	local leads = leadsOf[window]
	if leads == nil then
		return nil
	end
	for _, lead in leads do
		if retired(lead) then
			continue
		end
		if lead == window then
			return lead
		end
		local group: { Tab }? = groups[lead]
		if group then
			for _, tab in group do
				if tab.window == window and tab.shown() then
					return lead
				end
			end
		end
	end
	for _, lead in leads do
		if not retired(lead) then
			return lead
		end
	end
	return leads[1]
end

-- (crateBang) leads whose button is lit only by one of their tabs' alerts (UI init sets it)
WindowTabs.borrowed = {} :: { [string]: boolean }

-- (crateBang) the leads of every group `window` is a tab in (itself included when it leads one), and a group's tabs.
function WindowTabs.leadsOf(window: string): { string }
	return table.clone(leadsOf[window] or {})
end

function WindowTabs.tabsOf(lead: string): { Tab }
	return table.clone(groups[lead] or {})
end

-- The lead window of `window`'s tab group, or nil for a window in no group (UI/Window keeps a group's place).
function WindowTabs.lead(window: string): string?
	return leadNow(if window == "IndexTabs" then "CatIndex" else window)
end

function WindowTabs.waitingFrom(fn: (window: string) -> boolean): ((window: string) -> boolean)?
	local before = waitingFn
	waitingFn = fn
	return before -- the one it replaces (the UI gate puts it back)
end

-- (windowTabRow) the word under each tab's picture: short, the window's name as a player says it
local WORDS: { [string]: string } = {
	CatIndex = "Index",
	Pets = "Pets",
	Cosmetics = "Looks",
	SpaDecor = "Spa decor", -- (spaDecorTab, issue 3724)
	Shop = "Shop",
	Supplies = "Supplies",
	Build = "Build",
	Quests = "Quests",
	CatPass = "CatPass",
	Achievements = "Trophies",
	PlayGiftLadder = "Gifts",
	PlayGifts = "Gifts", -- (issue 3004) the window is registered as PlayGiftLadder.WINDOW, "PlayGifts"
	Gift = "Free cat",
	Checkin = "Daily",
	Settings = "Settings",
	Profile = "Profile",
}
WindowTabs.ROW_FLAG = "windowTabRow"
local ROW_INSET = 7 -- design px between a pill's face and the band's top and bottom
local ROW_TEXT = 22
local ROW_ICON_PAD = 8 -- design px between the pill's edge and its picture
local ROW_WORD_PAD = 16 -- design px after the word

-- Switch tabWords (issues 3922 and 3883; Derek 2026-12-22, over the Upgrades window's three round pictures: "can put
-- quick text with these tabs inside upgrades menu"): every tab keeps its word. The row starts beside the window's round
-- badge as that is drawn, never at a title standing in the band's middle, where half the room was gone and the words
-- were dropped; a band still too narrow for the full pills gets tighter ones with smaller words before any picture
-- stands alone; and the row is laid again when what it was measured from changes, not only when the X moves.
WindowTabs.WORDS_FLAG = "tabWords"
type Fit = { gap: number, iconPad: number, wordPad: number, between: number, text: number }
local FULL: Fit = {
	gap = GAP,
	iconPad = ROW_ICON_PAD,
	wordPad = ROW_WORD_PAD,
	between = 6,
	text = ROW_TEXT,
}
local TIGHT: Fit = { gap = 5, iconPad = 5, wordPad = 9, between = 3, text = 19 }
local BADGE_AFTER = 10 -- design px from the badge to the row, as UI/Window puts the title
local REFIT_MAX = 8 -- times a row is laid again per open for a changed measure
local refits = 0

local hiddenTitle: GuiObject? = nil -- (windowTabRow) the title the tabs stand in for

-- (switch padWindow, issue 3263) On a gamepad the two bumpers step through the open window's tabs (WindowTabs.step,
-- bound by UI/GamepadNav), and the row of pills (windowTabRow) shows their pictures at its two ends, as the player's
-- own controller draws them (UI/PadKey). Mouse and touch never see them.
WindowTabs.PAD_FLAG = "padWindow"
local PAD_KEY = 26 -- design px tall; a bumper's two letters make it PadKey.WIDE times as wide
local stepWindow: string? = nil -- the open window whose tabs show
local stepFrame: GuiObject? = nil
local stepTabs: { Tab } = {}

local function padKeys(): boolean
	return LiveFlags.isOn(WindowTabs.PAD_FLAG) and Comfort.input() == Enum.PreferredInput.Gamepad
end

local function hide()
	local t = hiddenTitle
	if t then
		t.Visible = true
		hiddenTitle = nil
	end
	local r = row
	if r then
		r:Destroy()
		row = nil
	end
	stepWindow = nil
	stepFrame = nil
	table.clear(stepTabs)
	for _, connection in watching do
		connection:Disconnect()
	end
	table.clear(watching)
end

-- Switch windowFit (issue 2310, Derek: "the little bubbles to tab between things ... are sticking out of the banner"):
-- a tab's circle is drawn as tall as the band leaves room for, inside a see-through button that keeps the 44 px tap;
-- its "!" sits inside the circle.
local FIT_FLAG = "windowFit"

-- (switch settingsEdges, issue 3278, Derek 2026-12-16: "profile in settings has the picture of profile sticking
-- out") The Profile tab's picture is the player's own avatar photo, a square: its corners stood past the pill's
-- round end. With the switch it is cut round, like the face in a circle it is everywhere else.
local EDGE_FLAG = "settingsEdges"
local function roundPhoto(drawn: GuiObject, icon: string)
	if icon == "Profile" and drawn:IsA("ImageLabel") and LiveFlags.isOn(EDGE_FLAG) then
		Kit.corner(drawn, UDim.new(0.5, 0))
	end
end
local function tabButton(
	tab: Tab,
	lit: boolean,
	order: number,
	side: number,
	parent: Instance,
	reach: number?
)
	local button = Instance.new("TextButton")
	button.Name = tab.window
	button.LayoutOrder = order
	button.Text = ""
	button.ZIndex = 21
	button:SetAttribute("Says", tab.window)
	button:SetAttribute("WindowTab", true) -- GamepadNav.TAB: never the first selection (issue 2666)
	-- the round face: the button itself, or (windowFit) a smaller circle inside a see-through 44 px button
	local face: GuiObject = button
	if reach then
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.Size = UDim2.fromOffset(math.max(reach, side), math.max(reach, side))
		local circle = Instance.new("Frame")
		circle.Name = "Face"
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		circle.Size = UDim2.fromOffset(side, side)
		circle.ZIndex = 21
		circle.Parent = button
		face = circle
	else
		button.AutoButtonColor = true
		button.Size = UDim2.fromOffset(side, side)
	end
	face.BackgroundColor3 = if lit then LIT_TOP else Kit.CREAM
	Kit.corner(face, UDim.new(0.5, 0))
	local edge = Kit.stroke(face, if lit then 5 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if lit then
		edge.Color = LIT_EDGE
	end
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(0.74, 0.74)
	pic.ZIndex = 22
	pic.Parent = face
	local icon = PawLess.swap(MenuIcons.icon(tab.window, tab.icon), "pass") -- (menuIcons) a merged menu's own picture
	roundPhoto(Icons.draw(icon, pic), icon)
	local check = waitingFn
	if check and not lit and check(tab.window) then
		local alert = Instance.new("TextLabel")
		alert.Name = "Alert"
		alert.AnchorPoint = Vector2.new(0.5, 0.5)
		-- (windowFit) on the circle's rim at its top right, inside the band. It hangs from the see-through button, not
		-- the circle: a round dot flush with the circle's box corner read to the UI gate as a square corner poking out
		-- of the round face (main's full check, 2026-12-08)
		alert.Position = if reach
			then UDim2.new(0.5, math.floor(side * 0.32), 0.5, -math.floor(side * 0.32))
			else UDim2.new(1, -6, 0, 6)
		alert.Size = if reach
			then UDim2.fromOffset(math.floor(side * 0.42), math.floor(side * 0.42))
			else UDim2.fromOffset(24, 24)
		alert.BackgroundColor3 = ALERT_RED
		alert.Font = Kit.FONT
		alert.Text = "!"
		alert.TextColor3 = Kit.WHITE
		alert.TextSize = if reach then math.max(12, math.floor(side * 0.3)) else 18
		alert.ZIndex = 24
		Kit.corner(alert, UDim.new(0.5, 0))
		Kit.stroke(alert, if reach then 2 else 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		alert.Parent = if reach then button else face
	end
	button.Activated:Connect(function()
		local fn = openFn
		if fn and not lit then
			fn(tab.window)
		end
	end)
	button.Parent = parent
end

function WindowTabs.wordOf(window: string): string
	return TrueWordsRules.now(WORDS[window] or window) -- (trueWords) "Free pet"
end

-- (windowTabRow) a pill: the picture, then the word (nil: the picture alone). Gold while open, else white. The
-- pill's face is `high` tall inside a see-through button at least `reach` tall, so the tap stays 44 real px while
-- the face fits the band.
local function rowPill(
	tab: Tab,
	lit: boolean,
	order: number,
	high: number,
	reach: number,
	word: string?,
	parent: Instance,
	fit: Fit
)
	local button = Instance.new("TextButton")
	button.Name = tab.window
	button.LayoutOrder = order
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.AutomaticSize = Enum.AutomaticSize.X
	local tapWide = word == nil and LiveFlags.isOn(TAP_WIDE_FLAG)
	-- (rowTapWide) AutomaticSize X still grows past the offset, so a picture alone is at least `reach` across
	button.Size = UDim2.fromOffset(if tapWide then reach else 0, math.max(high, reach))
	button.ZIndex = 21
	button:SetAttribute("Says", tab.window)
	button:SetAttribute("WindowTab", true) -- GamepadNav.TAB: never the first selection (issue 2666)
	local center = Instance.new("UIListLayout")
	center.FillDirection = Enum.FillDirection.Horizontal
	center.VerticalAlignment = Enum.VerticalAlignment.Center
	if tapWide then
		center.HorizontalAlignment = Enum.HorizontalAlignment.Center
	end
	center.Parent = button
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.AutomaticSize = Enum.AutomaticSize.X
	face.Size = UDim2.fromOffset(if word then 0 else high + 8, high)
	face.BackgroundColor3 = if lit then LIT_TOP else Kit.WHITE
	face.ZIndex = 21
	face.Parent = button
	Kit.corner(face, UDim.new(0.5, 0))
	local edge = Kit.stroke(face, if lit then 4 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if lit then
		edge.Color = LIT_EDGE
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, if word then fit.iconPad else 4)
	pad.PaddingRight = UDim.new(0, if word then fit.wordPad else 4)
	pad.Parent = face
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, fit.between)
	list.Parent = face
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(high - 8, high - 8)
	pic.ZIndex = 22
	pic.Parent = face
	local icon = PawLess.swap(MenuIcons.icon(tab.window, tab.icon), "pass") -- (pawLess) the CatPass tab's paw
	roundPhoto(Icons.draw(icon, pic), icon)
	if word then
		local label = Instance.new("TextLabel")
		label.Name = "Word"
		label.LayoutOrder = 2
		label.BackgroundTransparency = 1
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, high)
		label.Font = Kit.FONT
		label.TextSize = fit.text
		label.TextColor3 = Kit.INK
		label.Text = word
		label.ZIndex = 22
		Kit.minText(label)
		if select(2, Kit.screenScale()) then
			Kit.keepSmall(label, math.max(fit.text, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) as the row is measured
		end
		label.Parent = face
	end
	local check = waitingFn
	if check and not lit and check(tab.window) and LiveFlags.isOn(CALM_FLAG) then
		-- (tabRowCalm, issue 2860) the red "!" as a small dot on the picture's top right corner: it takes no width, so
		-- the pills after it never slide when it comes or goes (Looks moved 21 to 43 px when Pets got its "!")
		local side = math.max(18, math.floor((high - 8) * 0.55))
		local alert = Instance.new("TextLabel")
		alert.Name = "Alert"
		alert.AnchorPoint = Vector2.new(0.5, 0.5)
		alert.Position = UDim2.new(1, -2, 0, 2)
		alert.Size = UDim2.fromOffset(side, side)
		alert.BackgroundColor3 = ALERT_RED
		alert.Font = Kit.FONT
		alert.Text = "!"
		alert.TextColor3 = Kit.WHITE
		alert.TextSize = math.max(14, side - 4) -- 9 real px at least on the smallest window scale
		alert.ZIndex = 24
		Kit.corner(alert, UDim.new(0.5, 0))
		Kit.stroke(alert, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		alert.Parent = pic
	elseif check and not lit and check(tab.window) then
		-- the red "!" after the word, inside the pill, so it never pokes past the pill's round ends or the band
		local alert = Instance.new("TextLabel")
		alert.Name = "Alert"
		alert.LayoutOrder = 3
		alert.Size = UDim2.fromOffset(22, 22)
		alert.BackgroundColor3 = ALERT_RED
		alert.Font = Kit.FONT
		alert.Text = "!"
		alert.TextColor3 = Kit.WHITE
		alert.TextSize = 16
		alert.ZIndex = 24
		Kit.corner(alert, UDim.new(0.5, 0))
		Kit.stroke(alert, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		alert.Parent = face
	end
	button.Activated:Connect(function()
		local fn = openFn
		if fn and not lit then
			fn(tab.window)
		end
	end)
	button.Parent = parent
end

-- (tabRowPop, issue 3004) How far the open's pop (Motion.popIn: a UIScale named MotionScale, 85 % to full size) has
-- `gui` drawn below its settled size now, 1 when settled or with the switch off. The row is laid while the window still
-- pops in, a frame or two after the open and not at the same moment each time, so the band read the window's scale
-- smaller than it settles at: the 44 px taps came out 53 px tall in Settings and 48 in Profile on a Galaxy A06, and
-- the row, centred in the band, moved 2 to 3 px from one tab to the other.
local POP_FLAG = "tabRowPop"
local function popNow(gui: Instance): number
	if not LiveFlags.isOn(POP_FLAG) then
		return 1
	end
	local pop = 1
	local at: Instance? = gui
	while at do
		local found = at:FindFirstChild("MotionScale")
		if found and found:IsA("UIScale") and (found :: UIScale).Scale > 0 then
			pop *= (found :: UIScale).Scale
		end
		at = at.Parent
	end
	return pop
end

-- (windowTabRow) the tabs in the band in the title's place: the lit pill names the window, so the title hides while
-- they show, and the window grows no taller. Pills with words when they fit before the coins and the X, else the
-- pictures alone with a gap between them.
local showAgain: (window: string, frame: GuiObject) -> ()

-- Design px tall a pill's tap is at a window's `scale`. 2 px to spare: a window shrunk to fit a short screen takes a
-- few percent off (Fire tablet, issue 2551).
local function rowReach(scale: number): number
	return math.ceil((MIN_TAP + 2) / scale)
end

-- What a row is drawn from: its left edge in the band, the pills' face and tap height, their paddings and whether the
-- words fit, all in the window's design px.
type Plan = {
	left: number,
	face: number,
	reach: number,
	fit: Fit,
	words: boolean,
	keys: boolean,
	keyHigh: number,
}

local function rowPlan(
	window: string,
	tabs: { Tab },
	bandBox: GuiObject,
	titleBox: GuiObject,
	frame: GuiObject
): Plan
	local high = bandBox.Size.Y.Offset
	local scale = if high > 0 and bandBox.AbsoluteSize.Y > 0
		then bandBox.AbsoluteSize.Y / high / popNow(bandBox)
		else Kit.screenScale()
	local reach = rowReach(scale)
	local face = math.max(high - ROW_INSET * 2, 28)
	-- (menuFrame) a title in the band's middle keeps its old left place as an attribute: the row starts there
	local home = titleBox:GetAttribute("HomeX")
	local left = if typeof(home) == "number" then home else titleBox.Position.X.Offset
	local wordsOn = LiveFlags.isOn(WindowTabs.WORDS_FLAG)
	local stack = bandBox.Parent
	local card = if stack then stack.Parent else nil
	local badge = if wordsOn and card then card:FindFirstChild("Badge") else nil
	if badge and badge:IsA("GuiObject") then
		-- (tabWords) beside the badge as it stands in the band (windowClear puts it there; without it, it hangs outside)
		local at, wide = (badge :: GuiObject).Position.X.Offset, (badge :: GuiObject).Size.X.Offset
		if at >= 0 and wide > 0 then
			left = at + wide + BADGE_AFTER
		end
	end
	-- the room before the coins (when shown) and the X
	local right = bandBox.AbsoluteSize.X / scale
	for _, name in { "Coins" } do
		local piece = bandBox:FindFirstChild(name)
		if piece and piece:IsA("GuiObject") and (piece :: GuiObject).Visible then
			right = math.min(
				right,
				((piece :: GuiObject).AbsolutePosition.X - bandBox.AbsolutePosition.X) / scale
			)
		end
	end
	local close = frame:FindFirstChild("Close", true)
	if close and close:IsA("GuiObject") and (close :: GuiObject).AbsoluteSize.X > 0 then
		right = math.min(
			right,
			((close :: GuiObject).AbsolutePosition.X - bandBox.AbsolutePosition.X) / scale
		)
	end
	local room = right - left - CLOSE_GAP
	-- (padWindow) the bumpers' pictures at the row's two ends take room too
	local keys = padKeys()
	local keyHigh = math.min(PAD_KEY, face)
	local function across(fit: Fit): number
		local wide = 0
		for _, tab in tabs do
			local say = WindowTabs.wordOf(tab.window)
			local textW = TextService:GetTextSize(say, fit.text, Kit.FONT, Vector2.new(1000, 100)).X
			wide += fit.iconPad + (face - 8) + fit.between + math.ceil(textW) + 6 + fit.wordPad + fit.gap
			local check = waitingFn
			if
				check
				and tab.window ~= window
				and check(tab.window)
				and not LiveFlags.isOn(CALM_FLAG)
			then
				wide += 28 -- its red "!" (tabRowCalm: a corner dot on the picture, no width)
			end
		end
		if keys then
			wide += 2 * (math.round(keyHigh * PadKey.WIDE) + fit.gap)
		end
		return wide - fit.gap
	end
	local fit = FULL
	local withWords = across(FULL) <= room
	if wordsOn and not withWords then
		fit = TIGHT
		withWords = across(TIGHT) <= room
	end
	return {
		left = left,
		face = face,
		reach = reach,
		fit = fit,
		words = withWords,
		keys = keys,
		keyHigh = keyHigh,
	}
end

-- (tabWords) True when a row drawn from `a` would look different drawn from `b` (a tap height rounds by 1 px while the
-- window pops in, and has 2 to spare).
local function planMoved(a: Plan, b: Plan): boolean
	return a.words ~= b.words
		or a.fit ~= b.fit
		or a.face ~= b.face
		or math.abs(a.left - b.left) > 0.5
		or math.abs(a.reach - b.reach) > 1
end

local function rowShow(
	window: string,
	tabs: { Tab },
	bandBox: GuiObject,
	titleBox: GuiObject,
	frame: GuiObject
)
	local plan = rowPlan(window, tabs, bandBox, titleBox, frame)
	local left, face, reach, fit = plan.left, plan.face, plan.reach, plan.fit
	local withWords, keys, keyHigh = plan.words, plan.keys, plan.keyHigh
	local holder = Instance.new("Frame")
	holder.Name = "Tabs"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, left, 0.5, 0)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.ZIndex = 20
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, fit.gap)
	list.Parent = holder
	for index, tab in tabs do
		rowPill(
			tab,
			tab.window == window,
			index,
			face,
			reach,
			if withWords then WindowTabs.wordOf(tab.window) else nil,
			holder,
			fit
		)
	end
	if keys then
		local back = PadKey.new(Enum.KeyCode.ButtonL1, keyHigh, "PadTabBack")
		back.LayoutOrder = 0
		back.ZIndex = 21
		back.Parent = holder
		local on = PadKey.new(Enum.KeyCode.ButtonR1, keyHigh, "PadTabOn")
		on.LayoutOrder = #tabs + 1
		on.ZIndex = 21
		on.Parent = holder
	end
	holder.Parent = bandBox
	row = holder
	titleBox.Visible = false
	hiddenTitle = titleBox
	table.insert(
		watching,
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if not frame.Visible then
				hide()
			end
		end)
	)
	local close = frame:FindFirstChild("Close", true)
	if LiveFlags.isOn(WindowTabs.WORDS_FLAG) then
		-- (tabWords) laid again when a row drawn now would look different: the badge got its place, the band its size,
		-- or the coins or the X took or gave room
		local pending = false
		local function look()
			if pending or not frame.Visible or refits >= REFIT_MAX then
				return
			end
			pending = true
			task.defer(function()
				pending = false
				if
					row == holder
					and frame.Visible
					and planMoved(plan, rowPlan(window, tabs, bandBox, titleBox, frame))
				then
					refits += 1
					showAgain(window, frame)
				end
			end)
		end
		local function watch(piece: Instance?, props: { string })
			if piece and piece:IsA("GuiObject") then
				for _, prop in props do
					table.insert(watching, piece:GetPropertyChangedSignal(prop):Connect(look))
				end
			end
		end
		local stack = bandBox.Parent
		local card = if stack then stack.Parent else nil
		watch(bandBox, { "AbsoluteSize" })
		watch(close, { "AbsolutePosition" })
		watch(bandBox:FindFirstChild("Coins"), { "AbsolutePosition", "Visible" })
		watch(if card then card:FindFirstChild("Badge") else nil, { "Position", "Size" })
		return
	end
	-- a window can fit its width after it opened (issue 2636): the X moved, so the pills are laid out again
	if close and close:IsA("GuiObject") and LiveFlags.isOn(WIDE_FLAG) then
		-- (tabRowWide) only when the X stands somewhere across the screen no row of this open was laid out for (a
		-- window's scale also sizes the pills, so a scale change counts), and at most AGAIN_MAX times per open
		local closeBox = close :: GuiObject
		table.insert(laidFor, closeBox.AbsolutePosition.X)
		local pending = false
		table.insert(
			watching,
			closeBox:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
				if pending or not frame.Visible or laidAgain >= AGAIN_MAX then
					return
				end
				local now = closeBox.AbsolutePosition.X
				local last = laidFor[#laidFor]
				if last and math.abs(now - last) <= 1 then
					return
				end
				pending = true
				laidAgain += 1
				task.defer(function()
					if frame.Visible then
						showAgain(window, frame)
					end
				end)
			end)
		)
	elseif close and close:IsA("GuiObject") then
		local closeBox = close :: GuiObject
		local at = closeBox.AbsolutePosition.X
		table.insert(
			watching,
			closeBox:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
				if math.abs(closeBox.AbsolutePosition.X - at) > 1 and frame.Visible then
					task.defer(WindowTabs.show, window, frame)
				end
			end)
		)
	end
end

local function endSolo()
	soloWindow = nil
	local watch = soloWatch
	if watch then
		watch:Disconnect()
		soloWatch = nil
	end
end

-- (freePetSolo) The next open of `window` shows no tab row; the window's close, or another window's open, ends it.
function WindowTabs.solo(window: string)
	endSolo()
	soloWindow = window
end

function WindowTabs.show(window: string, frame: GuiObject)
	-- a window opened: a fresh count of rows laid again (tabRowWide)
	table.clear(laidFor)
	laidAgain = 0
	refits = 0
	if soloWindow ~= nil and soloWindow ~= window then
		endSolo()
	elseif soloWindow == window and soloWatch == nil then
		soloWatch = frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if not frame.Visible then
				endSolo()
			end
		end)
	end
	showAgain(window, frame)
end

-- The tabs `window`'s row shows now, or nil when it gets no row.
local function rowTabs(window: string): { Tab }?
	if not LiveFlags.isOn(WindowTabs.FLAG) or soloWindow == window then
		return nil
	end
	local lead = leadNow(window)
	local group = if lead then groups[lead] else nil
	if group == nil then
		return nil
	end
	-- (windowBack, issue 2733) a window whose own tab is hidden in its lead's group shows no row there: its tabs would
	-- be a one-way door (the CatPass with passButton on showed a Quests tab, and Quests has no CatPass tab back). Only
	-- the windows in ONE_WAY; Pets and Looks with their own icons are issue 2713's.
	if LiveFlags.isOn(WindowTabs.BACK_FLAG) and WindowTabs.ONE_WAY[window] and lead ~= window then
		for _, tab in group do
			if tab.window == window and not tab.shown() then
				return nil
			end
		end
	end
	local tabs: { Tab } = {}
	for _, tab in group do
		if tab.window == window or tab.shown() then
			table.insert(tabs, tab)
		end
	end
	return if #tabs < 2 then nil else tabs
end

-- (windowSteady, issue 3868) Design px the row `window` is about to get stands out above a band `high` px tall, its
-- taps centred in the band, at the window's `scale`; 0 when it gets no row. UI/Window keeps this room clear while the
-- row is not built yet.
function WindowTabs.overhang(window: string, high: number, scale: number): number
	if scale <= 0 or rowTabs(if window == "IndexTabs" then "CatIndex" else window) == nil then
		return 0
	end
	local tap: number
	if LiveFlags.isOn(WindowTabs.ROW_FLAG) then
		tap = rowReach(scale)
	elseif LiveFlags.isOn(FIT_FLAG) then
		tap = math.ceil(MIN_TAP / scale)
	else
		tap = math.max(high - 8, math.ceil(MIN_TAP / scale))
	end
	return math.max(0, (tap - high) / 2)
end

function showAgain(window: string, frame: GuiObject)
	hide()
	local tabs = rowTabs(window)
	if tabs == nil then
		return
	end
	stepWindow = window
	stepFrame = frame
	stepTabs = tabs
	local band = frame:FindFirstChild("Band", true)
	local title = if band then band:FindFirstChild("Title") else nil
	if band == nil or not band:IsA("GuiObject") or title == nil or not title:IsA("GuiObject") then
		return
	end
	local bandBox = band :: GuiObject
	local titleBox = title :: GuiObject
	if LiveFlags.isOn(WindowTabs.ROW_FLAG) then
		rowShow(window, tabs, bandBox, titleBox, frame)
		return
	end
	-- the window's own scale (UI/Window: its UIScale, shrunk further on a short screen), read from the band
	local high = bandBox.Size.Y.Offset
	local scale = if high > 0 and bandBox.AbsoluteSize.Y > 0
		then bandBox.AbsoluteSize.Y / high / popNow(bandBox)
		else Kit.screenScale()
	local reach = math.ceil(MIN_TAP / scale)
	local fit = LiveFlags.isOn(FIT_FLAG)
	local side = if fit then high - 10 else math.max(high - 8, reach)
	local holder = Instance.new("Frame")
	holder.Name = "Tabs"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.ZIndex = 20
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	-- (windowFit) the 44 px taps sit side by side, so the circles keep a gap between them
	list.Padding = UDim.new(0, if fit then 0 else GAP)
	list.Parent = holder
	for index, tab in tabs do
		tabButton(tab, tab.window == window, index, side, holder, if fit then reach else nil)
	end
	-- right after the title, but never under the window's X (issue 2398: with a large text size the title grew and
	-- the last tab sat under the X): the row moves left to end clear of it. Placed again whenever the X or the title
	-- moves, since a window can fit its width after it opened (issue 2636: a card narrowed and its X came
	-- down over the last tab)
	local close = frame:FindFirstChild("Close", true)
	local closeBox: GuiObject? = if close and close:IsA("GuiObject")
		then close :: GuiObject
		else nil
	local each = if fit then math.max(reach, side) else side
	local rowW = #tabs * each + (#tabs - 1) * (if fit then 0 else GAP)
	local function place()
		local left = titleBox.Position.X.Offset + titleBox.AbsoluteSize.X / scale + AFTER_TITLE
		if closeBox and closeBox.AbsoluteSize.X > 0 then
			local clear = (closeBox.AbsolutePosition.X - bandBox.AbsolutePosition.X) / scale
				- CLOSE_GAP
			left = math.max(titleBox.Position.X.Offset, math.min(left, clear - rowW))
		end
		holder.Position = UDim2.new(0, left, 0.5, 0)
	end
	place()
	holder.Parent = bandBox
	row = holder
	table.insert(
		watching,
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			if not frame.Visible then
				hide()
			end
		end)
	)
	table.insert(watching, titleBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
	table.insert(watching, bandBox:GetPropertyChangedSignal("AbsolutePosition"):Connect(place))
	if closeBox then
		table.insert(watching, closeBox:GetPropertyChangedSignal("AbsolutePosition"):Connect(place))
		table.insert(watching, closeBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(place))
	end
end

-- (tabArrow, issue 4377) The tab for `window` in the row showing now, for the goal arrow, or nil.
function WindowTabs.button(window: string): GuiObject?
	local found = if row then row:FindFirstChild(window) else nil
	return if found and found:IsA("GuiObject") then found :: GuiObject else nil
end

-- (packAfterGift, issue 5143) A tab that may show from now on comes into the row of a window that is open already. A
-- tab ringed by a gamepad keeps its ring.
function WindowTabs.grow()
	local window, frame, shown = stepWindow, stepFrame, row
	if window == nil or frame == nil or shown == nil or not frame.Visible then
		return
	end
	local tabs = rowTabs(window)
	if tabs == nil or #tabs <= #stepTabs then
		return
	end
	local ringed = GuiService.SelectedObject
	local name = if ringed and ringed:IsDescendantOf(shown) then ringed.Name else nil
	showAgain(window, frame)
	if name then
		GuiService.SelectedObject = WindowTabs.button(name)
	end
end

-- (padWindow) Opens the tab `direction` places on from the open one (-1 the one before, 1 the next; the ends wrap).
-- True when a tab was opened; false with the switch off, no row showing or one tab alone.
function WindowTabs.step(direction: number): boolean
	local window = stepWindow
	local fn = openFn
	if window == nil or fn == nil or #stepTabs < 2 or not LiveFlags.isOn(WindowTabs.PAD_FLAG) then
		return false
	end
	local at = 0
	for index, tab in stepTabs do
		if tab.window == window then
			at = index
		end
	end
	if at == 0 then
		return false
	end
	local next = (at - 1 + direction) % #stepTabs + 1
	fn(stepTabs[next].window)
	return true
end

function WindowTabs.build(open: (window: string) -> ())
	openFn = open
	-- (padWindow) the bumpers' pictures come and go with the gamepad and the switch
	local function relay()
		local window, frame = stepWindow, stepFrame
		if window and frame and frame.Visible then
			showAgain(window, frame)
		end
	end
	Comfort.onInputChanged(relay)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WindowTabs.PAD_FLAG)
		:Connect(relay)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WindowTabs.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(WindowTabs.FLAG) then
				hide()
			end
		end)
end

return WindowTabs
