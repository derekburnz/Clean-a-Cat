--!strict
-- FuseAllPanel: the Pets window's Fuse all confirm (switch fuseAll, issue 3519, Derek 2026-12-17: "easier to
-- find/navigate the fusing", "maybe add a fuse all"). It opens inside the Pets window, over its two lists, only on a
-- tap of Fuse all, and shows every fuse the plan makes in pictures: a pet at its stars "x9", an arrow, the same pet a
-- star higher "x3". Back closes it; the green Fuse all sends the plan's sig. Nothing here decides a fuse: the server
-- works the plan out again (PetService, FuseAllRules).
--
--   FuseAllPanel.build(body)            makes the panel once, hidden, over the window's body
--   FuseAllPanel.show(plan)             fills it with `plan` (FuseAllRules.plan) and shows it; the same plan
--                                       again keeps the list where it was scrolled
--   FuseAllPanel.hide()                 hides it
--   FuseAllPanel.isOpen()               whether it shows
--   FuseAllPanel.layout(innerW, scale, short)   sizes it for the window's inside width (design px) and scale
--   FuseAllPanel.onConfirm(fn)          fn(sig) on its Fuse all; the panel closes
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FuseAllRules = require(Shared:WaitForChild("FuseAllRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local Window = require(script.Parent:WaitForChild("Window"))

local FuseAllPanel = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local SOFT_TOP, SOFT_BOTTOM = Color3.fromHex("FFF6EC"), Color3.fromHex("ECDCCA")
local CARD = Color3.fromHex("FFF8EC") -- the panel's own cream, a step off the window's so it reads as on top
local PAD = 12 -- design px inside the panel
local GAP = 8 -- design px between its rows
local ROW_GAP = 8 -- design px between the fuse cards
local MIN_TAP = 44 -- real px

type Sizes = { title: number, row: number, pic: number, star: number, say: number, button: number }
local FULL: Sizes = { title = 30, row = 72, pic = 56, star = 18, say = 24, button = 52 }
local SHORT: Sizes = { title = 26, row = 60, pic = 46, star = 16, say = 21, button = 46 }

type Parts = {
	panel: Frame,
	head: Frame,
	title: TextLabel,
	counts: TextLabel,
	list: ScrollingFrame,
	grid: UIGridLayout,
	buttons: Frame,
	back: TextButton,
	go: TextButton,
	goWords: TextLabel,
	goPic: Frame,
}

local parts: Parts? = nil
local plan: FuseAllRules.Plan? = nil
local sizes: Sizes = FULL
local innerWidth = 600
local tapScale = 1
local confirmListeners: { (sig: string) -> () } = {}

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

-- A pet's round picture with its stars across the bottom, as the Pets window's tiles draw it.
local function petPic(
	parent: Instance,
	kind: string,
	rarity: string,
	star: number,
	order: number
): Frame
	local s = sizes
	local pic = frame(`Pic{order}`, parent)
	pic.LayoutOrder = order
	pic.Size = UDim2.fromOffset(s.pic, s.pic)
	Portraits.draw(kind, rarity, pic, true)
	local row = frame("Stars", pic)
	row.AnchorPoint = Vector2.new(0.5, 0.7)
	row.Position = UDim2.fromScale(0.5, 1)
	row.Size = UDim2.fromOffset(s.pic + 12, s.star)
	row.ZIndex = 3
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	for index = 1, star do
		local one = frame(`Star{index}`, row)
		one.LayoutOrder = index
		one.Size = UDim2.fromOffset(s.star, s.star)
		Icons.draw("Star", one)
	end
	return pic
end

local function count(parent: Instance, text: string, order: number): TextLabel
	local label = words(`Count{order}`, parent, sizes.say)
	label.LayoutOrder = order
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, sizes.pic)
	label.Text = text
	return label
end

-- One fuse card: the pets that go in, an arrow, the pets that come out.
local function drawRow(row: FuseAllRules.Row, order: number, parent: Instance)
	local card = frame(`Fuse{order}`, parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 14))
	Kit.stroke(card, 3).Color = Kit.line()
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = card
	petPic(card, row.kind, row.rarity, row.star, 1)
	count(card, `x{row.times * CrateRules.FUSE_COUNT}`, 2)
	local arrow = words("Arrow", card, sizes.say + 4)
	arrow.LayoutOrder = 3
	arrow.Size = UDim2.fromOffset(sizes.say + 6, sizes.pic)
	arrow.Text = ">"
	arrow.TextColor3 = Kit.gain()
	petPic(card, row.kind, row.rarity, row.star + 1, 4)
	count(card, `x{row.times}`, 5)
	card:SetAttribute(
		"Says",
		`{row.times * CrateRules.FUSE_COUNT} {row.kind} at star {row.star} become {row.times} at star {row.star + 1}`
	)
end

local function clearRows(list: ScrollingFrame)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function redraw()
	local p = parts
	local shown = plan
	if p == nil or shown == nil then
		return
	end
	local s = sizes
	local buttonH = math.max(s.button, math.ceil(MIN_TAP / tapScale))
	local headH = s.title + 6
	p.head.Size = UDim2.new(1, 0, 0, headH)
	p.title.TextSize = s.title
	p.counts.TextSize = s.say - 2
	local used, made = FuseAllRules.counts(shown)
	p.counts.Text = `{used} pets  >  {made}`
	p.list.Position = UDim2.fromOffset(0, headH + GAP)
	p.list.Size = UDim2.new(1, 0, 1, -(headH + GAP + GAP + buttonH))
	p.buttons.Size = UDim2.new(1, 0, 0, buttonH)
	-- the cards: two across where a card's pictures and numbers fit twice, else one
	local listW = innerWidth - 2 * PAD - 12 -- the scroll bar and the list's padding
	local cardW = 2 * s.pic + 2 * (s.say * 2 + 8) + s.say + 6 + 4 * 6 + 24
	local cols = if listW >= 2 * cardW + ROW_GAP then 2 else 1
	p.grid.CellSize = UDim2.new(1 / cols, -(cols - 1) * ROW_GAP / cols, 0, s.row)
	p.grid.CellPadding = UDim2.fromOffset(ROW_GAP, ROW_GAP)
	clearRows(p.list)
	for index, row in shown.rows do
		drawRow(row, index, p.list)
	end
	local lines = math.ceil(#shown.rows / cols)
	p.list.CanvasSize = UDim2.fromOffset(0, lines * s.row + math.max(lines - 1, 0) * ROW_GAP + 8)
	local buttonW = math.floor(math.min(240, (innerWidth - 2 * PAD - 12) / 2))
	p.back.Size = UDim2.fromOffset(buttonW, buttonH)
	p.back.TextSize = s.say
	p.go.Size = UDim2.fromOffset(buttonW, buttonH)
	p.goPic.Size = UDim2.fromOffset(buttonH - 14, buttonH - 14)
	p.goWords.TextSize = s.say
end

function FuseAllPanel.layout(innerW: number, scale: number, short: boolean)
	innerWidth, tapScale, sizes = innerW, math.max(scale, 0.01), if short then SHORT else FULL
	if FuseAllPanel.isOpen() then
		redraw()
	end
end

function FuseAllPanel.isOpen(): boolean
	local p = parts
	return p ~= nil and p.panel.Visible
end

function FuseAllPanel.hide()
	local p = parts
	if p then
		p.panel.Visible = false
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(p.panel) then
			GuiService.SelectedObject = nil
		end
	end
	plan = nil
end

function FuseAllPanel.show(newPlan: FuseAllRules.Plan)
	local p = parts
	if p == nil or newPlan.fuses == 0 then
		return
	end
	local same = p.panel.Visible and plan ~= nil and plan.sig == newPlan.sig
	plan = newPlan
	p.panel.Visible = true
	redraw()
	if not same then
		p.list.CanvasPosition = Vector2.zero
		-- a controller in use: its selection starts on Fuse all, not on a pet tile under the panel
		if GuiService.SelectedObject ~= nil then
			GuiService.SelectedObject = p.go
		end
	end
end

function FuseAllPanel.onConfirm(fn: (sig: string) -> ())
	table.insert(confirmListeners, fn)
end

function FuseAllPanel.build(body: Instance): Frame
	local panel = frame("FuseAll", body)
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundTransparency = 0
	panel.BackgroundColor3 = CARD
	panel.ZIndex = 20
	panel.Visible = false
	Kit.corner(panel, UDim.new(0, 18))
	Kit.stroke(panel, 3).Color = Kit.line()
	-- a blank button over the lists under it, so a tap on the panel never reaches a pet tile (a Frame's Active does not
	-- stop buttons under it)
	local sink = Instance.new("TextButton")
	sink.Name = "Sink"
	sink.BackgroundTransparency = 1
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.Selectable = false
	sink.Size = UDim2.fromScale(1, 1)
	sink.Parent = panel
	local inside = frame("Inside", panel)
	inside.Size = UDim2.fromScale(1, 1)
	inside.ZIndex = 2
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, PAD), UDim.new(0, PAD)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, PAD), UDim.new(0, PAD)
	pad.Parent = inside

	local head = frame("Head", inside)
	local headList = Instance.new("UIListLayout")
	headList.FillDirection = Enum.FillDirection.Horizontal
	headList.VerticalAlignment = Enum.VerticalAlignment.Center
	headList.SortOrder = Enum.SortOrder.LayoutOrder
	headList.Padding = UDim.new(0, 10)
	headList.Parent = head
	local icon = frame("Icon", head)
	icon.LayoutOrder = 1
	icon.Size = UDim2.fromOffset(34, 34)
	Icons.draw("Star", icon)
	local title = words("Title", head, 30)
	title.LayoutOrder = 2
	title.AutomaticSize = Enum.AutomaticSize.X
	title.Size = UDim2.fromScale(0, 1)
	title.Text = "Fuse all?"
	local counts = words("Counts", head, 22)
	counts.LayoutOrder = 3
	counts.AutomaticSize = Enum.AutomaticSize.X
	counts.Size = UDim2.fromScale(0, 1)
	counts.FontFace = Kit.BODY_FACE
	counts.TextColor3 = Kit.INK_SOFT

	local list = Instance.new("ScrollingFrame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = Kit.INK_SOFT
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	list.Parent = inside
	local listPad = Instance.new("UIPadding") -- room for the cards' outlines inside the list's edge
	listPad.PaddingLeft, listPad.PaddingTop = UDim.new(0, 4), UDim.new(0, 4)
	listPad.PaddingRight, listPad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	listPad.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	local buttons = frame("Buttons", inside)
	buttons.AnchorPoint = Vector2.new(0, 1)
	buttons.Position = UDim2.fromScale(0, 1)
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 12)
	row.Parent = buttons
	local back = Window.button("Back", "Back", buttons, SOFT_TOP, SOFT_BOTTOM)
	back.LayoutOrder = 1
	back.TextColor3 = Kit.INK
	back.TextStrokeTransparency = 1
	back.Activated:Connect(FuseAllPanel.hide)
	local go = Window.button("Go", "", buttons, GREEN_TOP, GREEN_BOTTOM)
	go.LayoutOrder = 2
	go:SetAttribute("Says", "Fuse all of these")
	local goList = Instance.new("UIListLayout")
	goList.FillDirection = Enum.FillDirection.Horizontal
	goList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	goList.VerticalAlignment = Enum.VerticalAlignment.Center
	goList.SortOrder = Enum.SortOrder.LayoutOrder
	goList.Padding = UDim.new(0, 8)
	goList.Parent = go
	local goPic = frame("Pic", go)
	goPic.LayoutOrder = 1
	Icons.draw("Star", goPic)
	local goWords = Kit.outlined("Words", go)
	goWords.LayoutOrder = 2
	goWords.Text = "Fuse all"
	go.Activated:Connect(function()
		local shown = plan
		FuseAllPanel.hide()
		if shown == nil or shown.sig == "" then
			return
		end
		for _, listener in confirmListeners do
			task.spawn(listener, shown.sig)
		end
	end)

	parts = {
		panel = panel,
		head = head,
		title = title,
		counts = counts,
		list = list,
		grid = grid,
		buttons = buttons,
		back = back,
		go = go,
		goWords = goWords,
		goPic = goPic,
	}
	return panel
end

return FuseAllPanel
