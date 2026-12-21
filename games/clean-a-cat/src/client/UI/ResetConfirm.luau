--!strict
-- ResetConfirm: the confirm for Settings' Reset save row (switch resetAnyone, issue 3783, Derek 2026-12-21: "add a
-- reset save button in settings to bottom right and make players confirm it"). It opens over the whole Settings card,
-- as the song list does, only on a tap of the row, and says it in pictures for little kids:
--   a red round reset mark and "Start over?"
--   a card "Goes away" (red X): coins, cats and the spa, each a picture
--   a card "You keep" (green tick): passes and packs bought with Robux (ResetRules.keep keeps them on the server)
--   a big cream Keep playing, and a red Reset with the reset mark. Reset's first tap only arms it ("Tap again"), a
--   second tap within ARM_SECONDS confirms; otherwise it goes back. So no single stray tap ever wipes a save.
-- Keep playing is first and is where a controller's selection starts. Nothing here decides: onConfirm's listeners ask
-- the server (ResetSaveController), which checks the switch again, resets and kicks to rejoin.
--
--   ResetConfirm.build(card)          makes it once, hidden, over `card`
--   ResetConfirm.show() / hide()      opens it (disarmed) or closes it
--   ResetConfirm.isOpen()
--   ResetConfirm.layout(short)        sizes for a short screen (phone held sideways) or not
--   ResetConfirm.onConfirm(fn)        fn() on the second tap of Reset
--   ResetConfirm.mark(parent)         draws the red round reset mark in `parent` (the Settings row's picture too)
local GuiService = game:GetService("GuiService")

local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local ResetConfirm = {}

ResetConfirm.RED_TOP, ResetConfirm.RED_BOTTOM = Color3.fromHex("FF7062"), Color3.fromHex("E83A3A")
local MARK_RED = Color3.fromHex("EE4B40") -- the mark's disc, one flat colour so the ring's gap cover matches it
local GREEN = Color3.fromHex("3DBF3F")
local SOFT_TOP, SOFT_BOTTOM = Color3.fromHex("FFF6EC"), Color3.fromHex("ECDCCA")
local GOES_TINT = Color3.fromHex("FFE9E6") -- the Goes away card: a soft red, so it reads apart from You keep
local KEEP_TINT = Color3.fromHex("E8F8E4") -- the You keep card: a soft green
local ARM_SECONDS = 4
local MIN_TAP = 44 -- real px
local SINK_SPARE = 24 -- design px at the card's bottom the sink leaves out (Settings' bottom padding is 14 or more, the list's own edge 3)

ResetConfirm.TITLE = "Start over?"
ResetConfirm.GOES = "Goes away"
ResetConfirm.GOES_LINE = "Coins, cats and your spa"
ResetConfirm.KEEP = "You keep"
ResetConfirm.KEEP_LINE = "Things bought with Robux"
ResetConfirm.BACK = "Keep playing"
ResetConfirm.GO = "Reset"
ResetConfirm.SURE = "Tap again"
ResetConfirm.BUSY = "Resetting..."
local GOES_PICTURES: { string } = { "Coins", "Pets", "Build" }
local KEEP_PICTURES: { string } = { "ShopCatPass", "ShopEveryPass", "ShopPackRoyal" }

type Sizes = {
	pad: number,
	gap: number,
	title: number,
	mark: number,
	head: number,
	pic: number,
	line: number,
	badge: number,
	button: number,
	say: number,
}
local FULL: Sizes = {
	pad = 22,
	gap = 14,
	title = 38,
	mark = 52,
	head = 26,
	pic = 72,
	line = 21,
	badge = 30,
	button = 66,
	say = 26,
}
local SHORT: Sizes = {
	pad = 14,
	gap = 8,
	title = 30,
	mark = 42,
	head = 22,
	pic = 52,
	line = 19,
	badge = 26,
	button = 72, -- 44 real px even where a window shrinks a short phone's card to 0.62
	say = 24,
}

type Side = {
	card: Frame,
	headRow: Frame,
	picRow: Frame,
	badge: Frame,
	head: TextLabel,
	pics: { Frame },
	line: TextLabel,
}

type Parts = {
	panel: Frame,
	pad: UIPadding,
	list: UIListLayout,
	top: Frame,
	topMark: Frame,
	title: TextLabel,
	sides: Frame,
	goes: Side,
	keep: Side,
	buttons: Frame,
	back: TextButton,
	go: TextButton,
	goMark: Frame,
	goWords: TextLabel,
}

local parts: Parts? = nil
local sizes: Sizes = FULL
local armedAt: number? = nil
local busy = false
local confirmListeners: { () -> () } = {}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function round(f: GuiObject)
	Kit.corner(f, UDim.new(0.5, 0))
end

-- The reset mark: a red disc with an ink rim, a white ring open at its top right and a ">" at its top, so it reads as
-- a round "go back to the start" arrow. Drawn in code from round frames and the game's font (no upload, no image
-- gate, nothing rotated, so the UI gate draws it as Roblox does). Fills `parent`.
function ResetConfirm.mark(parent: GuiObject): Frame
	local old = parent:FindFirstChild("ResetMark")
	if old then
		old:Destroy()
	end
	local disc = frame("ResetMark", parent)
	disc.Size = UDim2.fromScale(1, 1)
	disc.BackgroundTransparency = 0
	disc.BackgroundColor3 = MARK_RED
	round(disc)
	local rim = Kit.stroke(disc, 3)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local ring = frame("Ring", disc)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.53)
	ring.Size = UDim2.fromScale(0.54, 0.54)
	round(ring)
	local line = Instance.new("UIStroke")
	line.Color = Kit.WHITE
	line.Thickness = 3
	line.Parent = ring
	-- the ring's open part: a patch of the disc's own red over its top right
	local gap = frame("Gap", disc)
	gap.BackgroundTransparency = 0
	gap.BackgroundColor3 = MARK_RED
	gap.Position = UDim2.fromScale(0.53, 0.12)
	gap.Size = UDim2.fromScale(0.3, 0.3)
	local head = Instance.new("TextLabel")
	head.Name = "Head"
	head.BackgroundTransparency = 1
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(0.55, 0.25)
	head.Size = UDim2.fromScale(0.34, 0.34)
	head.Font = Kit.FONT
	head.Text = ">"
	head.TextColor3 = Kit.WHITE
	head.TextScaled = true -- a mark, not words: it fills its box
	head.Parent = disc
	local function fit()
		local side = disc.AbsoluteSize.X
		line.Thickness = if side > 0 then math.max(2, side * 0.09) else 3
	end
	disc:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return disc
end

-- A small round badge: a red disc with a white "X", or a green disc with the tick picture.
local function badge(parent: Instance, goes: boolean): Frame
	local disc = frame("Badge", parent)
	disc.LayoutOrder = 1
	disc.BackgroundTransparency = 0
	disc.BackgroundColor3 = if goes then MARK_RED else Kit.WHITE
	round(disc)
	Kit.stroke(disc, 2)
	if goes then
		local x = Instance.new("TextLabel")
		x.Name = "X"
		x.BackgroundTransparency = 1
		x.AnchorPoint = Vector2.new(0.5, 0.5)
		x.Position = UDim2.fromScale(0.5, 0.52)
		x.Size = UDim2.fromScale(0.62, 0.62)
		x.Font = Kit.FONT
		x.Text = "X"
		x.TextColor3 = Kit.WHITE
		x.TextScaled = true -- a mark, not words
		x.Parent = disc
	else
		local tick = frame("Tick", disc)
		tick.Size = UDim2.fromScale(1, 1)
		Icons.draw("Check", tick)
	end
	return disc
end

local function side(parent: Instance, goes: boolean, order: number): Side
	local card = frame(if goes then "Goes" else "Keep", parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = if goes then GOES_TINT else KEEP_TINT
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 3).Color = if goes then ResetConfirm.RED_BOTTOM else GREEN
	card:SetAttribute(
		"Says",
		if goes
			then "Goes away: your coins, cats and spa start again"
			else "You keep: passes, packs and everything bought with Robux"
	)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.Parent = card

	local headRow = frame("HeadRow", card)
	headRow.LayoutOrder = 1
	headRow.AutomaticSize = Enum.AutomaticSize.X
	local headList = Instance.new("UIListLayout")
	headList.FillDirection = Enum.FillDirection.Horizontal
	headList.VerticalAlignment = Enum.VerticalAlignment.Center
	headList.SortOrder = Enum.SortOrder.LayoutOrder
	headList.Padding = UDim.new(0, 8)
	headList.Parent = headRow
	local mark = badge(headRow, goes)
	local head = words("Head", headRow)
	head.LayoutOrder = 2
	head.AutomaticSize = Enum.AutomaticSize.X
	head.Text = if goes then ResetConfirm.GOES else ResetConfirm.KEEP
	head.TextColor3 = if goes then Color3.fromHex("B8261F") else Color3.fromHex("23802A")

	local picRow = frame("Pictures", card)
	picRow.LayoutOrder = 2
	picRow.Size = UDim2.fromScale(1, 0)
	local picList = Instance.new("UIListLayout")
	picList.FillDirection = Enum.FillDirection.Horizontal
	picList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	picList.VerticalAlignment = Enum.VerticalAlignment.Center
	picList.SortOrder = Enum.SortOrder.LayoutOrder
	picList.Padding = UDim.new(0, 10)
	picList.Parent = picRow
	local pics: { Frame } = {}
	local names: { string } = if goes then GOES_PICTURES else KEEP_PICTURES
	for index, name in names do
		local pic = frame(`Pic{index}`, picRow)
		pic.LayoutOrder = index
		Icons.draw(name, pic)
		pics[index] = pic
	end

	local line = words("Line", card)
	line.LayoutOrder = 3
	line.FontFace = Kit.BODY_FACE
	line.TextColor3 = Kit.INK_SOFT
	line.Size = UDim2.new(1, -16, 0, 0)
	line.Text = if goes then ResetConfirm.GOES_LINE else ResetConfirm.KEEP_LINE
	return {
		card = card,
		headRow = headRow,
		picRow = picRow,
		badge = mark,
		head = head,
		pics = pics,
		line = line,
	}
end

local function disarm()
	armedAt = nil
	busy = false
	local p = parts
	if p then
		p.goWords.Text = ResetConfirm.GO
		p.go.Active = true
		p.go.AutoButtonColor = true
	end
end

local function drawSide(one: Side, s: Sizes)
	local headH = math.max(s.badge, s.head + 4)
	one.badge.Size = UDim2.fromOffset(s.badge, s.badge)
	one.head.TextSize = s.head
	one.head.Size = UDim2.fromOffset(0, headH)
	one.headRow.Size = UDim2.fromOffset(0, headH)
	for _, pic in one.pics do
		pic.Size = UDim2.fromOffset(s.pic, s.pic)
	end
	one.picRow.Size = UDim2.new(1, 0, 0, s.pic)
	one.line.TextSize = s.line
	one.line.Size = UDim2.new(1, -16, 0, s.line + 6)
	Kit.shrinkToFit(one.line, s.line)
	one.card.Size = UDim2.new(0.5, -s.gap / 2, 0, headH + s.pic + s.line + 6 + 2 * 6 + 2 * 10)
end

-- The panel's real scale: every UIScale above it but the open's pop (the window's fit shrinks a card past the screen's own scale).
local function drawnScale(panel: Instance): number
	local scale = 1
	local at: Instance? = panel
	while at do
		local found = at:FindFirstChildOfClass("UIScale")
		if found and found.Name ~= "MotionScale" then -- not the open's pop, which ends at 1
			scale *= (found :: UIScale).Scale
		end
		at = at.Parent
	end
	return math.max(scale, 0.01)
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local s = sizes
	local screen = Kit.screenScale()
	local scale = math.min(drawnScale(p.panel), screen)
	local buttonH = math.max(s.button, math.ceil(MIN_TAP / scale) + 1) -- 1 spare: the scale is rounded
	p.pad.PaddingLeft, p.pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	p.pad.PaddingTop, p.pad.PaddingBottom = UDim.new(0, s.pad), UDim.new(0, s.pad)
	p.list.Padding = UDim.new(0, s.gap)
	p.topMark.Size = UDim2.fromOffset(s.mark, s.mark)
	p.title.TextSize = s.title
	p.title.Size = UDim2.fromOffset(0, s.mark)
	p.top.Size = UDim2.fromOffset(0, s.mark)
	drawSide(p.goes, s)
	drawSide(p.keep, s)
	local sidesList = p.sides:FindFirstChildOfClass("UIListLayout")
	if sidesList then
		(sidesList :: UIListLayout).Padding = UDim.new(0, s.gap)
	end
	p.sides.Size = UDim2.new(1, 0, 0, p.goes.card.Size.Y.Offset)
	p.buttons.Size = UDim2.new(1, 0, 0, buttonH)
	local buttonsList = p.buttons:FindFirstChildOfClass("UIListLayout")
	if buttonsList then
		(buttonsList :: UIListLayout).Padding = UDim.new(0, s.gap + 6)
	end
	p.back.Size = UDim2.new(0.5, -(s.gap + 6) / 2, 1, 0)
	p.back.TextSize = s.say
	p.go.Size = UDim2.new(0.5, -(s.gap + 6) / 2, 1, 0)
	p.goMark.Size = UDim2.fromOffset(buttonH - 18, buttonH - 18)
	p.goWords.TextSize = s.say
end

function ResetConfirm.layout(short: boolean)
	sizes = if short then SHORT else FULL
	redraw()
end

function ResetConfirm.isOpen(): boolean
	local p = parts
	return p ~= nil and p.panel.Visible
end

function ResetConfirm.hide()
	local p = parts
	if p == nil then
		return
	end
	p.panel.Visible = false
	disarm()
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(p.panel) then
		GuiService.SelectedObject = nil
	end
end

function ResetConfirm.show()
	local p = parts
	if p == nil then
		return
	end
	disarm()
	redraw()
	p.panel.Visible = true
	-- a controller in use: its selection starts on Keep playing, never on Reset
	if GuiService.SelectedObject ~= nil then
		GuiService.SelectedObject = p.back
	end
end

function ResetConfirm.onConfirm(fn: () -> ())
	table.insert(confirmListeners, fn)
end

function ResetConfirm.build(card: Instance): Frame
	local panel = frame("ResetConfirm", card)
	panel.Size = UDim2.fromScale(1, 1)
	panel.ZIndex = 40
	panel.Visible = false
	panel.BackgroundTransparency = 0
	panel.BackgroundColor3 = Kit.CREAM
	Kit.corner(panel, UDim.new(0, 26)) -- the card's own corner, as the song list's
	Kit.stroke(panel, 4).Color = Kit.INK
	-- a blank button over the rows under it, so a tap on the panel never reaches a row (a Frame's Active does not).
	-- It leaves the card's bottom padding out: on a phone the Settings card's padding can stand past the screen's
	-- bottom (the UI gate's offscreen), and no row sits there.
	local sink = Instance.new("TextButton")
	sink.Name = "Sink"
	sink.BackgroundTransparency = 1
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.Selectable = false
	sink.Size = UDim2.new(1, 0, 1, -SINK_SPARE)
	sink.Parent = panel
	local inside = frame("Inside", panel)
	inside.Size = UDim2.fromScale(1, 1)
	inside.ZIndex = 2
	local pad = Instance.new("UIPadding")
	pad.Parent = inside
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = inside

	local top = frame("Top", inside)
	top.LayoutOrder = 1
	top.AutomaticSize = Enum.AutomaticSize.X
	local topList = Instance.new("UIListLayout")
	topList.FillDirection = Enum.FillDirection.Horizontal
	topList.VerticalAlignment = Enum.VerticalAlignment.Center
	topList.SortOrder = Enum.SortOrder.LayoutOrder
	topList.Padding = UDim.new(0, 12)
	topList.Parent = top
	local topMark = frame("Mark", top)
	topMark.LayoutOrder = 1
	ResetConfirm.mark(topMark)
	local title = words("Title", top)
	title.LayoutOrder = 2
	title.AutomaticSize = Enum.AutomaticSize.X
	title.Text = ResetConfirm.TITLE

	local sides = frame("Sides", inside)
	sides.LayoutOrder = 2
	local sidesList = Instance.new("UIListLayout")
	sidesList.FillDirection = Enum.FillDirection.Horizontal
	sidesList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sidesList.SortOrder = Enum.SortOrder.LayoutOrder
	sidesList.Parent = sides
	local goes = side(sides, true, 1)
	local keep = side(sides, false, 2)

	local buttons = frame("Buttons", inside)
	buttons.LayoutOrder = 3
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = buttons
	local back = Window.button("Back", ResetConfirm.BACK, buttons, SOFT_TOP, SOFT_BOTTOM)
	back.LayoutOrder = 1
	back.TextColor3 = Kit.INK
	back.TextStrokeTransparency = 1
	back:SetAttribute("Says", "Keep playing: nothing is reset")
	back.Activated:Connect(ResetConfirm.hide)
	local go = Window.button("Go", "", buttons, ResetConfirm.RED_TOP, ResetConfirm.RED_BOTTOM)
	go.LayoutOrder = 2
	go:SetAttribute("Says", "Reset: tap twice to start over from the beginning")
	local goList = Instance.new("UIListLayout")
	goList.FillDirection = Enum.FillDirection.Horizontal
	goList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	goList.VerticalAlignment = Enum.VerticalAlignment.Center
	goList.SortOrder = Enum.SortOrder.LayoutOrder
	goList.Padding = UDim.new(0, 10)
	goList.Parent = go
	local goMark = frame("Mark", go)
	goMark.LayoutOrder = 1
	ResetConfirm.mark(goMark)
	local goWords = Kit.outlined("Words", go)
	goWords.LayoutOrder = 2
	goWords.Text = ResetConfirm.GO
	go.Activated:Connect(function()
		if busy then
			return
		end
		local at = armedAt
		if at and os.clock() - at <= ARM_SECONDS then
			armedAt = nil
			busy = true
			goWords.Text = ResetConfirm.BUSY
			go.Active = false
			go.AutoButtonColor = false
			for _, listener in confirmListeners do
				task.spawn(listener)
			end
			-- the server kicks to rejoin; if it said no, the button reads as before
			task.delay(ARM_SECONDS * 2, function()
				if busy then
					disarm()
				end
			end)
			return
		end
		local mine = os.clock()
		armedAt = mine
		goWords.Text = DeviceWords.say(ResetConfirm.SURE) -- (deviceWords) Click again, Press again
		task.delay(ARM_SECONDS, function()
			if armedAt == mine then
				armedAt = nil
				goWords.Text = ResetConfirm.GO
			end
		end)
	end)

	parts = {
		panel = panel,
		pad = pad,
		list = list,
		top = top,
		topMark = topMark,
		title = title,
		sides = sides,
		goes = goes,
		keep = keep,
		buttons = buttons,
		back = back,
		go = go,
		goMark = goMark,
		goWords = goWords,
	}
	redraw()
	-- the window settles its scale after it opens: the buttons keep the 44 px tap size
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if panel.Visible then
			redraw()
		end
	end)
	return panel
end

return ResetConfirm
