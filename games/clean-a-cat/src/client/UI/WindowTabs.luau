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
--   WindowTabs.add(lead, window, icon, shown)  adds a tab to `lead`'s group (a later feature's own window, e.g. the
--                                         advent calendar in Daily or Profile in Settings); shown() says if it may show
--   WindowTabs.show(window, frame)        a window opened (UI.onOpened): the column shows while `frame` stays visible
--   WindowTabs.waitingFrom(fn)            fn(window) -> boolean: a tab's red "!" (SideButtons.waiting)
--
-- Switch windowTabRow (issue 2551, Derek 2026-12-09: "make the tabs a little more obvious as to what they actually
-- are ... they're kind of colliding with each other and going out almost out of the menu"): the tabs leave the band
-- and stand in their own row under it, inside the card, as pills with a picture and a short word ("Index", "Pets",
-- "Looks"), like the Quests window's tab pills. The open one is gold. A row too narrow for the words keeps the
-- pictures alone, still in their own row.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local WindowTabs = {}

WindowTabs.FLAG = "hudQuick"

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
local openFn: ((window: string) -> ())? = nil
local waitingFn: ((window: string) -> boolean)? = nil
local watch: RBXScriptConnection? = nil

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

-- The lead of the group `window` shows in now: the first whose own tab for it may show (a lead is always its own
-- group's), else the first it was added to.
local function leadNow(window: string): string?
	local leads = leadsOf[window]
	if leads == nil then
		return nil
	end
	for _, lead in leads do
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

function WindowTabs.waitingFrom(fn: (window: string) -> boolean)
	waitingFn = fn
end

-- (windowTabRow) the word under each tab's picture: short, the window's name as a player says it
local WORDS: { [string]: string } = {
	CatIndex = "Index",
	Pets = "Pets",
	Cosmetics = "Looks",
	Shop = "Shop",
	Supplies = "Supplies",
	Build = "Build",
	Quests = "Quests",
	CatPass = "CatPass",
	Achievements = "Trophies",
	PlayGiftLadder = "Gifts",
	Gift = "Free cat",
	Checkin = "Daily",
	Advent = "Advent",
	Settings = "Settings",
	Profile = "Profile",
}
WindowTabs.ROW_FLAG = "windowTabRow"
local ROW_PILL = 50 -- design px: a pill's height (at least 44 real px, see rowShow)
local ROW_PAD = 8 -- design px above and below the pills
local ROW_TEXT = 22
local ROW_ICON_PAD = 8 -- design px between the pill's edge and its picture
local ROW_WORD_PAD = 16 -- design px after the word
local ROW_SIDE = 20 -- design px kept clear at each side of the card

local function hide()
	local r = row
	if r then
		r:Destroy()
		row = nil
	end
	local w = watch
	if w then
		w:Disconnect()
		watch = nil
	end
end

-- Switch windowFit (issue 2310, Derek: "the little bubbles to tab between things ... are sticking out of the banner"):
-- a tab's circle is drawn as tall as the band leaves room for, inside a see-through button that keeps the 44 px tap;
-- its "!" sits inside the circle.
local FIT_FLAG = "windowFit"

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
	Icons.draw(tab.icon, pic)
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
	return WORDS[window] or window
end

-- (windowTabRow) a pill: the picture, then the word (nil: the picture alone). Gold while open, else white.
local function rowPill(
	tab: Tab,
	lit: boolean,
	order: number,
	high: number,
	word: string?,
	parent: Instance
)
	local button = Instance.new("TextButton")
	button.Name = tab.window
	button.LayoutOrder = order
	button.Text = ""
	button.AutoButtonColor = not lit
	button.AutomaticSize = Enum.AutomaticSize.X
	button.Size = UDim2.fromOffset(if word then 0 else high + 8, high)
	button.BackgroundColor3 = if lit then LIT_TOP else Kit.WHITE
	button.ZIndex = 21
	button:SetAttribute("Says", tab.window)
	Kit.corner(button, UDim.new(0.5, 0))
	local edge = Kit.stroke(button, if lit then 4 else 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if lit then
		edge.Color = LIT_EDGE
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, if word then ROW_ICON_PAD else 4)
	pad.PaddingRight = UDim.new(0, if word then ROW_WORD_PAD else 4)
	pad.Parent = button
	-- the picture, the word and any red "!" in a row
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.AutomaticSize = Enum.AutomaticSize.X
	content.Size = UDim2.fromScale(0, 1)
	content.ZIndex = 21
	content.Parent = button
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 6)
	list.Parent = content
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(high - 10, high - 10)
	pic.ZIndex = 22
	pic.Parent = content
	Icons.draw(tab.icon, pic)
	if word then
		local label = Instance.new("TextLabel")
		label.Name = "Word"
		label.LayoutOrder = 2
		label.BackgroundTransparency = 1
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, high)
		label.Font = Kit.FONT
		label.TextSize = ROW_TEXT
		label.TextColor3 = Kit.INK
		label.Text = word
		label.ZIndex = 22
		Kit.minText(label)
		label.Parent = content
	end
	local check = waitingFn
	if check and not lit and check(tab.window) then
		-- the red "!" after the word, inside the pill, so it never pokes past the pill's round ends or the card
		local alert = Instance.new("TextLabel")
		alert.Name = "Alert"
		alert.LayoutOrder = 3
		alert.Size = UDim2.fromOffset(24, 24)
		alert.BackgroundColor3 = ALERT_RED
		alert.Font = Kit.FONT
		alert.Text = "!"
		alert.TextColor3 = Kit.WHITE
		alert.TextSize = 17
		alert.ZIndex = 24
		Kit.corner(alert, UDim.new(0.5, 0))
		Kit.stroke(alert, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		alert.Parent = content
	end
	button.Activated:Connect(function()
		local fn = openFn
		if fn and not lit then
			fn(tab.window)
		end
	end)
	button.Parent = parent
end

-- (windowTabRow) the tabs in their own row between the band and the body. Returns false when the window has no
-- stack to put them in (it keeps the band row then).
local function rowShow(window: string, tabs: { Tab }, bandBox: GuiObject, frame: GuiObject): boolean
	local stack = bandBox.Parent
	local body = if stack then stack:FindFirstChild("Body") else nil
	local card = if stack then stack.Parent else nil
	if
		stack == nil
		or body == nil
		or not body:IsA("GuiObject")
		or card == nil
		or not card:IsA("GuiObject")
	then
		return false
	end
	local high = bandBox.Size.Y.Offset
	local scale = if high > 0 and bandBox.AbsoluteSize.Y > 0
		then bandBox.AbsoluteSize.Y / high
		else Kit.screenScale()
	local pillH = math.max(ROW_PILL, math.ceil(MIN_TAP / scale))
	-- the words only when every pill fits across the card with them
	local room = (card :: GuiObject).AbsoluteSize.X / scale - ROW_SIDE * 2
	local wide = 0
	for _, tab in tabs do
		local say = WindowTabs.wordOf(tab.window)
		local textW = TextService:GetTextSize(say, ROW_TEXT, Kit.FONT, Vector2.new(1000, 100)).X
		wide += ROW_ICON_PAD + (pillH - 10) + 6 + math.ceil(textW) + 4 + ROW_WORD_PAD + 8
		local check = waitingFn
		if check and tab.window ~= window and check(tab.window) then
			wide += 30 -- its red "!"
		end
	end
	wide -= 8
	local withWords = wide <= room
	local holder = Instance.new("Frame")
	holder.Name = "Tabs"
	holder.BackgroundTransparency = 1
	holder.LayoutOrder = 2
	holder.Size = UDim2.new(1, 0, 0, pillH + ROW_PAD * 2)
	holder.ZIndex = 20
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = holder
	for index, tab in tabs do
		rowPill(
			tab,
			tab.window == window,
			index,
			pillH,
			if withWords then WindowTabs.wordOf(tab.window) else nil,
			holder
		)
	end
	-- the body moves below the row (Window puts the band at 1 and the body at 2)
	local bodyBox = body :: GuiObject
	bodyBox.LayoutOrder = 3
	holder.Parent = stack
	row = holder
	watch = frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible then
			hide()
		end
	end)
	return true
end

function WindowTabs.show(window: string, frame: GuiObject)
	hide()
	if not LiveFlags.isOn(WindowTabs.FLAG) then
		return
	end
	local lead = leadNow(window)
	local group = if lead then groups[lead] else nil
	if group == nil then
		return
	end
	local tabs: { Tab } = {}
	for _, tab in group do
		if tab.window == window or tab.shown() then
			table.insert(tabs, tab)
		end
	end
	if #tabs < 2 then
		return
	end
	local band = frame:FindFirstChild("Band", true)
	local title = if band then band:FindFirstChild("Title") else nil
	if band == nil or not band:IsA("GuiObject") or title == nil or not title:IsA("GuiObject") then
		return
	end
	local bandBox = band :: GuiObject
	local titleBox = title :: GuiObject
	if LiveFlags.isOn(WindowTabs.ROW_FLAG) and rowShow(window, tabs, bandBox, frame) then
		return
	end
	-- the window's own scale (UI/Window: its UIScale, shrunk further on a short screen), read from the band
	local high = bandBox.Size.Y.Offset
	local scale = if high > 0 and bandBox.AbsoluteSize.Y > 0
		then bandBox.AbsoluteSize.Y / high
		else Kit.screenScale()
	local reach = math.ceil(MIN_TAP / scale)
	local fit = LiveFlags.isOn(FIT_FLAG)
	local side = if fit then high - 10 else math.max(high - 8, reach)
	-- right after the title, but never under the window's X (issue 2398: with a large text size the title grew and
	-- the last tab sat under the X): the row moves left to end clear of it
	local left = titleBox.Position.X.Offset + titleBox.AbsoluteSize.X / scale + AFTER_TITLE
	local close = frame:FindFirstChild("Close", true)
	if close and close:IsA("GuiObject") and (close :: GuiObject).AbsoluteSize.X > 0 then
		local each = if fit then math.max(reach, side) else side
		local rowW = #tabs * each + (#tabs - 1) * (if fit then 0 else GAP)
		local clear = ((close :: GuiObject).AbsolutePosition.X - bandBox.AbsolutePosition.X) / scale
			- CLOSE_GAP
		left = math.max(titleBox.Position.X.Offset, math.min(left, clear - rowW))
	end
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
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	-- (windowFit) the 44 px taps sit side by side, so the circles keep a gap between them
	list.Padding = UDim.new(0, if fit then 0 else GAP)
	list.Parent = holder
	for index, tab in tabs do
		tabButton(tab, tab.window == window, index, side, holder, if fit then reach else nil)
	end
	holder.Parent = bandBox
	row = holder
	watch = frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible then
			hide()
		end
	end)
end

function WindowTabs.build(open: (window: string) -> ())
	openFn = open
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WindowTabs.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(WindowTabs.FLAG) then
				hide()
			end
		end)
end

return WindowTabs
