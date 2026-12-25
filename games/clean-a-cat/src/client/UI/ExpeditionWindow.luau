--!strict
-- ExpeditionWindow: the Expedition Desk's card (issue 3417, switch hotelExpeditions; spec
-- docs/design/clean-a-cat/features/pet-expeditions.md). It opens from the desk's prompt, never by itself.
--
--   ExpeditionWindow.build(root)       makes the window once and returns its layer ("Expeditions")
--   ExpeditionWindow.set(view, skew, pets)  the server's state (ExpeditionViewRules.clean), server time minus os.time(),
--                                      and the player's pets
--   ExpeditionWindow.onStart(fn)       fn(key, petIds) when Start is pressed
--   ExpeditionWindow.onCollect(fn)     fn(slot) when a back crew is tapped
--   ExpeditionWindow.showResult(r)     the result card after a crew checks in
--
-- Top: the four expeditions as pictures with their time, locked ones with a padlock. Below, one scrolling area: the
-- chosen expedition's coins and the bonus list with its percents (always shown, since the bonus is random), the crew's
-- four slots, the pet picker (rarest first, a ring in each rarity's colour, a tick on the chosen), and the crews away.
-- At the bottom, always in view: the success chance, Auto fill and Start. UI never fires remotes; the controller does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionBoardRules = require(Shared:WaitForChild("ExpeditionBoardRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))

local ExpeditionBoard = require(script.Parent:WaitForChild("ExpeditionBoard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local TrueWordsRules = require(Shared:WaitForChild("TrueWordsRules"))
local Window = require(script.Parent:WaitForChild("Window"))

local ExpeditionWindow = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local PINK_TOP, PINK_BOTTOM = Color3.fromHex("FFB3CC"), Color3.fromHex("FF86AE")
local CARD = Color3.fromHex("FFF6F0")
local PICKED = Color3.fromHex("DFF7DA")
local OFF = Color3.fromHex("E8E0DC")
local READY = Color3.fromHex("FFE98F")
local SCREEN_MARGIN = 64
local CHROME = 80 -- what the sums do not see: the card's outline, the badge and the shift under the top bar
local MIN_TAP = 44 -- real px
local SCROLL_BAR = 6
local EDGE = 5 -- room round the scrolling cards, or the list's edge cuts their outline

local SIZES = {
	full = {
		width = 820,
		band = 72,
		title = 34,
		badge = 96,
		pad = 16,
		gap = 10,
		tabH = 92,
		tabName = 19,
		tabTime = 17,
		slot = 72,
		pet = 82,
		foot = 76,
		text = 24,
		line = 20,
		chip = 52,
	},
	short = {
		width = 760,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		gap = 6,
		tabH = 52,
		tabName = 19,
		tabTime = 19,
		slot = 46,
		pet = 56,
		foot = 52,
		text = 21,
		line = 19,
		chip = 32,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: UIListLayout,
	result: Frame,
	resultText: TextLabel,
	resultOk: TextButton,
	tabRow: Frame,
	tabs: { TextButton },
	info: Frame,
	main: ScrollingFrame,
	content: Frame,
	contentList: UIListLayout,
	detail: TextLabel,
	chips: Frame,
	chipList: UIListLayout,
	slotRow: Frame,
	slots: { Frame },
	picker: Frame,
	pickerGrid: UIGridLayout,
	pickerNote: TextLabel,
	crews: Frame,
	foot: Frame,
	chance: TextLabel,
	auto: TextButton,
	start: TextButton,
}

local parts: Parts? = nil
local view: ExpeditionViewRules.View = ExpeditionViewRules.EMPTY
local skew = 0
local pets: { CrateRules.Pet } = {}
local selected = "easy" -- the expedition tab on show
local picked: { number } = {}
local startListeners: { (key: string, ids: { number }) -> () } = {}
local collectListeners: { (slot: number) -> () } = {}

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

local function card(name: string, parent: Instance, fill: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = fill
	Kit.corner(b, UDim.new(0, 14))
	local edge = Kit.stroke(b, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = parent
	return b
end

local function now(): number
	return os.time() + skew
end

local function screenHeight(scale: number): number
	local camera = Workspace.CurrentCamera
	return (if camera then camera.ViewportSize.Y else 720) / scale
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	return (if camera then camera.ViewportSize.X else 1280) / scale
end

local function clear(parent: Instance, keep: { string }?)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") and not (keep and table.find(keep, child.Name)) then
			child:Destroy()
		end
	end
end

local function spareList(): { CrateRules.Pet }
	-- the picker shows the pets that can go: none equipped, none already away on a crew or asleep
	local away: { [number]: boolean } = {}
	for _, crew in view.crews do
		for _, id in crew.pets do
			away[id] = true
		end
	end
	local out: { CrateRules.Pet } = {}
	for _, pet in ExpeditionRules.spare(pets, { wins = view.wins, crews = view.crews }, away) do
		table.insert(out, pet)
	end
	return out
end

local function current(): ExpeditionRules.Expedition
	return ExpeditionRules.get(selected) or ExpeditionRules.LIST[1]
end

-- (firstSure, issue 4234) Whether the crew being picked cannot miss, by the rule the server marks it with.
local function sureNow(): boolean
	return ExpeditionRules.sureNext(
		{ wins = view.wins, crews = view.crews },
		current(),
		LiveFlags.isOn(ExpeditionRules.SURE_FLAG)
	)
end

-- A pet's face on a tile framed in its rarity's colour, inset in `parent` so the face's own corners sit in a holder
-- with none (a rounded parent with a differently rounded child fails the gate's corner check).
local function face(kind: string, rarity: string, parent: GuiObject)
	local holder = parent:FindFirstChild("Face") :: Frame?
	if holder == nil then
		local made = frame("Face", parent)
		made.AnchorPoint = Vector2.new(0.5, 0.5)
		made.Position = UDim2.fromScale(0.5, 0.5)
		made.Size = UDim2.new(1, -12, 1, -12)
		holder = made
	end
	Portraits.draw(kind, rarity, holder :: Frame)
end

local redraw: () -> ()
local lastSig = "" -- what the window last drew: a redraw of the same thing is skipped, so a tap is never lost to a rebuild

-- Everything the drawing depends on, as one line.
local function signature(scale: number, width: number): string
	local crews = {}
	for _, card in ExpeditionViewRules.crewCards(view, now()) do
		table.insert(crews, `{card.slot}{card.name}{card.line}`)
	end
	local spare = {}
	for _, pet in spareList() do
		table.insert(spare, pet.id)
	end
	local wins = {}
	for key, count in view.wins do
		table.insert(wins, `{key}{count}`)
	end
	table.sort(wins)
	return table.concat({
		selected,
		table.concat(picked, ","),
		table.concat(spare, ","),
		table.concat(crews, ";"),
		table.concat(wins, ","),
		tostring(scale),
		tostring(width),
		tostring(#pets),
	}, "|")
end

local function pick(id: number)
	picked = ExpeditionViewRules.toggle(picked, id)
	redraw()
end

-- The scrolling area is as tall as its content needs, or the room the screen leaves, whichever is less. The content's
-- height is summed from the sizes this file sets, not read back from the layout, so it is right on the first draw.
local function fitMain(
	p: Parts,
	scale: number,
	tap: number,
	s: Sizes,
	content: number,
	info: number
)
	local room = screenHeight(scale)
		- SCREEN_MARGIN
		- CHROME
		- s.band
		- 2 * s.pad
		- math.max(s.tabH, tap)
		- info
		- math.max(s.foot, tap)
		- 4 * s.gap
	local height = math.min(content, math.max(room, math.floor(tap * 1.5)))
	p.main.Size = UDim2.new(1, 0, 0, math.floor(height))
	p.content.Size = UDim2.new(1, 0, 0, content)
	p.main.CanvasSize = UDim2.fromOffset(0, content)
	p.main.ScrollBarThickness = if content > height then SCROLL_BAR else 0
end

-- (expeditionBoard, issue 3571) The reworked board draws the body while its switch is on; the old pieces hide.
local function boardOn(p: Parts): boolean
	local on = ExpeditionBoardRules.on(LiveFlags.isOn)
	p.tabRow.Visible = not on
	p.info.Visible = not on
	p.main.Visible = not on
	p.foot.Visible = not on
	if on then
		p.result.Visible = false
		ExpeditionBoard.set(view, skew, pets)
	end
	ExpeditionBoard.setShown(on)
	return on
end

redraw = function()
	local p = parts
	if p == nil then
		return
	end
	if boardOn(p) then
		lastSig = ""
		ExpeditionBoard.redraw()
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), screenWidth(scale) - SCREEN_MARGIN)
	local spareNow = spareList()
	picked = ExpeditionViewRules.keepPicks(picked, spareNow)
	local sig = signature(scale, width)
	if sig == lastSig then
		return
	end
	lastSig = sig
	Window.fit(p.window, width, s.band, s.title, s.badge, nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad + 4), pad
	p.stack.Padding = UDim.new(0, s.gap)
	p.contentList.Padding = UDim.new(0, s.gap)
	local inner = width - 2 * s.pad
	local tap = math.ceil(MIN_TAP / scale)
	local expedition = current()
	local spare = spareNow
	local summary = ExpeditionViewRules.summary(view, expedition, picked, pets, sureNow())

	-- the four expeditions
	local tabH = math.max(s.tabH, tap)
	p.tabRow.Size = UDim2.new(1, 0, 0, tabH)
	local tabW = math.floor((inner - 3 * s.gap) / 4)
	for index, tab in ExpeditionViewRules.tabs(view) do
		local button = p.tabs[index]
		button.Size = UDim2.fromOffset(tabW, tabH)
		local isSelected = tab.key == selected
		button.BackgroundColor3 = if tab.locked then OFF elseif isSelected then PICKED else CARD
		local edge = button:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if edge then
			edge.Color = if isSelected then Color3.fromHex("3DBF3F") else Kit.INK
			edge.Thickness = if isSelected then 5 else 3
		end
		local glyph = button:FindFirstChild("Glyph") :: TextLabel
		glyph.Text = if tab.locked then "🔒" else tab.glyph
		glyph.TextSize = if short then 26 else 36
		local name = button:FindFirstChild("Name") :: TextLabel
		name.Text = tab.name
		name.TextSize = s.tabName
		Kit.shrinkToFit(name, s.tabName)
		local time = button:FindFirstChild("Time") :: TextLabel
		time.Text = if tab.locked then "Locked" else tab.time
		time.TextSize = s.tabTime
		local ranks = { easy = "Easy", medium = "Medium", hard = "Hard", extreme = "Extreme" }
		time.Text = `{ranks[tab.key] or ""} · {time.Text}`
		Kit.shrinkToFit(time, s.tabTime)
	end

	-- what the chosen expedition pays
	local locked =
		not ExpeditionRules.unlocked({ wins = view.wins, crews = view.crews }, expedition.key)
	local lockText: string? = nil
	for _, tab in ExpeditionViewRules.tabs(view) do
		if tab.key == expedition.key then
			lockText = tab.lockText
		end
	end
	local needLine = `Needs {expedition.need} power`
	if expedition.requires then
		needLine ..= `, and a {expedition.requires} pet or better`
	end
	-- a short screen keeps one line (the need, or what unlocks this one); the theme is in the tab's name
	local detailLines = if short then 1 else 2
	local detailH = (s.line + 6) * detailLines
	p.info.Size = UDim2.new(1, 0, 0, detailH + s.gap + s.chip + 4)
	p.detail.Size = UDim2.new(1, 0, 0, detailH)
	p.detail.TextSize = s.line
	p.detail.Text = if locked and lockText
		then lockText
		elseif short then needLine
		else `{expedition.theme}\n{needLine}`
	Kit.shrinkToFit(p.detail, s.line)
	clear(p.chips, { "List" })
	p.chips.Size = UDim2.new(1, 0, 0, s.chip + 4)
	local function chip(iconName: string, text: string, fill: Color3)
		local c = Instance.new("Frame")
		c.BackgroundColor3 = fill
		Kit.corner(c, UDim.new(0, 12))
		local edge = Kit.stroke(c, 2)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		c.Parent = p.chips
		local label = words("Label", c, s.line)
		local iconSize = math.max(s.chip - 8, 16)
		local holder = Instance.new("Frame")
		holder.Name = "RewardIcon"
		holder.BackgroundTransparency = 1
		holder.Position = UDim2.fromOffset(6, 4)
		holder.Size = UDim2.fromOffset(iconSize, iconSize)
		holder.Parent = c
		Icons.draw(iconName, holder)
		label.Position = UDim2.fromOffset(iconSize + 10, 0)
		label.Size = UDim2.new(1, -(iconSize + 12), 1, 0)
		label.Text = text
		Kit.shrinkToFit(label, s.line)
		c.Size = UDim2.fromOffset(
			math.max(s.chip * 1.4, #text * s.line * 0.55 + iconSize + s.line * 2),
			s.chip
		)
		return c
	end
	local coinChip = chip(ExpeditionViewRules.REWARD_ICONS.coins, tostring(expedition.coins), READY)
	coinChip.LayoutOrder = 0
	for order, row in ExpeditionRules.oddsRows(expedition) do
		local c = chip(
			ExpeditionViewRules.REWARD_ICONS[row.reward] or "",
			`{TrueWordsRules.now(ExpeditionViewRules.REWARD_SHORT[row.reward] or "")} {row.percent}%`,
			CARD
		)
		c.LayoutOrder = order
	end

	-- the crew's four slots
	local slotsW = ExpeditionRules.MAX_CREW * s.slot + (ExpeditionRules.MAX_CREW - 1) * 8
	p.slotRow.Size = UDim2.fromOffset(slotsW, s.slot)
	for index, slot in ExpeditionViewRules.slots(picked, pets) do
		local tile = p.slots[index]
		tile.Size = UDim2.fromOffset(s.slot, s.slot)
		local oldFace = tile:FindFirstChild("Face")
		if oldFace then
			oldFace:Destroy()
		end
		local plus = tile:FindFirstChild("Plus") :: TextLabel
		plus.Visible = slot.petId == nil
		if slot.petId and slot.kind then
			face(slot.kind, slot.rarity or "Common", tile)
		end
	end

	-- the pet picker: spare pets only, rarest first
	clear(p.picker, { "Grid", "Note" })
	local petSize = math.max(s.pet, tap)
	p.pickerGrid.CellSize = UDim2.fromOffset(petSize, petSize)
	p.pickerGrid.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	p.pickerNote.Visible = #spare == 0
	p.pickerNote.TextSize = s.line
	p.pickerNote.Text = if #pets == 0
		then "No pets yet. Open crates to find some!"
		else "No spare pets. Pets beside you or a helper stay home."
	p.pickerNote.Size = UDim2.new(1, 0, 0, if #spare == 0 then s.line * 2 + 10 else 0)
	for order, pet in spare do
		local tile =
			card(`Pet{pet.id}`, p.picker, if table.find(picked, pet.id) then PICKED else CARD)
		tile.LayoutOrder = order
		local edge = tile:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if edge then
			edge.Color = Kit.RARITY[CrateRules.rarityOf(pet.kind) or "Common"] or Kit.INK
			edge.Thickness = if table.find(picked, pet.id) then 6 else 4
		end
		face(pet.kind, CrateRules.rarityOf(pet.kind) or "Common", tile)
		if table.find(picked, pet.id) then
			local tick = words("Tick", tile, s.line)
			tick.AnchorPoint = Vector2.new(1, 0)
			tick.Position = UDim2.new(1, -2, 0, 2)
			tick.Size = UDim2.fromOffset(s.line + 6, s.line + 6)
			tick.Text = "✔"
			tick.TextColor3 = Color3.fromHex("1E7A45")
			tick.ZIndex = 5
		end
		local id = pet.id
		tile.Activated:Connect(function()
			pick(id)
		end)
	end

	-- the crews away
	clear(p.crews)
	local cards = ExpeditionViewRules.crewCards(view, now())
	p.crews.Visible = #cards > 0
	for order, crew in cards do
		local row = card(`Crew{crew.slot}`, p.crews, if crew.ready then READY else CARD)
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, math.max(s.slot, tap))
		local inside = Instance.new("UIPadding")
		inside.PaddingLeft, inside.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
		inside.Parent = row
		local line = words("Line", row, s.line)
		line.Size = UDim2.fromScale(1, 1)
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Text = `{crew.glyph} {crew.name}: {crew.line}`
		Kit.shrinkToFit(line, s.line)
		local slot = tonumber(crew.slot) or 0
		row.Activated:Connect(function()
			if crew.ready then
				for _, listener in collectListeners do
					task.spawn(listener, slot)
				end
			end
		end)
	end

	-- the footer: the chance, Auto fill and Start, always in view
	local foot = math.max(s.foot, tap)
	p.foot.Size = UDim2.new(1, 0, 0, foot)
	local footList = p.foot:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	footList.Padding = UDim.new(0, s.gap)
	local rest = inner - slotsW - 3 * s.gap
	local chanceW = math.floor(rest * 0.2)
	local autoW = math.floor(rest * 0.34)
	local startW = rest - chanceW - autoW
	p.chance.Size = UDim2.fromOffset(chanceW, foot)
	p.chance.TextSize = s.text + 6
	p.chance.Text = `{summary.chance}%`
	p.chance.TextColor3 = if summary.chance >= 100 then Color3.fromHex("1E7A45") else Kit.INK
	p.auto.Size = UDim2.fromOffset(autoW, foot)
	p.auto.TextSize = s.text
	p.auto.Visible = not locked
	p.start.Size = UDim2.fromOffset(startW, foot)
	p.start.TextSize = s.text
	p.start.Text = summary.startText
	p.start.AutoButtonColor = summary.canStart
	p.start.BackgroundTransparency = if summary.canStart then 0 else 0.45
	p.start:SetAttribute("CanStart", summary.canStart)
	local bar = SCROLL_BAR
	local perRow = math.max(1, math.floor((inner - bar - 2 * EDGE + s.gap) / (petSize + s.gap)))
	local rows = math.ceil(#spare / perRow)
	local pickerH = if #spare == 0 then s.line * 2 + 10 else rows * (petSize + s.gap) - s.gap
	p.picker.Size = UDim2.new(1, -bar, 0, pickerH)
	local crewsH = #cards * (math.max(s.slot, tap) + s.gap) - (if #cards > 0 then s.gap else 0)
	p.crews.Size = UDim2.new(1, -bar, 0, math.max(crewsH, 0))
	local content = (s.line + 6) * 2
		+ s.chip
		+ 4
		+ s.slot
		+ pickerH
		+ math.max(crewsH, 0)
		+ (if #cards > 0 then 4 else 3) * s.gap
	fitMain(p, scale, tap, s, content, detailH + s.gap + s.chip + 4)
end

function ExpeditionWindow.set(
	newView: ExpeditionViewRules.View,
	newSkew: number,
	newPets: { CrateRules.Pet }
)
	view, skew, pets = newView, newSkew, newPets
	local p = parts
	if p and p.window.layer.Visible then
		if not view.open then
			p.window.layer.Visible = false
			return
		end
		redraw()
	end
end

function ExpeditionWindow.onStart(fn: (key: string, ids: { number }) -> ())
	table.insert(startListeners, fn)
end

function ExpeditionWindow.onCollect(fn: (slot: number) -> ())
	table.insert(collectListeners, fn)
end

-- The result card: what a crew that checked in brought home. `reward` and `crewPets` feed the board's result card
-- (expeditionBoard); the old card words it from `what`.
function ExpeditionWindow.showResult(
	key: string,
	success: boolean,
	coins: number,
	what: string,
	reward: string?,
	crewPets: { number }?
)
	local p = parts
	local expedition = ExpeditionRules.get(key)
	if p == nil or expedition == nil then
		return
	end
	if ExpeditionBoardRules.on(LiveFlags.isOn) then
		ExpeditionBoard.addResult(key, success, coins, reward or "none", what, crewPets or {})
		redraw()
		return
	end
	p.result.Visible = true
	p.resultText.Text = if success
		then `{expedition.name}: Success!\n{coins} coins and {what}`
		else `{expedition.name}: Not this time\nThe pets are home safe. {coins} coins`
end

function ExpeditionWindow.build(root: Instance): Frame
	local window = Window.new(ExpeditionViewRules.WINDOW, ExpeditionViewRules.TITLE, "Hotel", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = list(window.body, false, 10)
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- the result of a crew that came back, over everything else until it is tapped away
	local result = frame("Result", window.body)
	result.LayoutOrder = 0
	result.AutomaticSize = Enum.AutomaticSize.Y
	result.Size = UDim2.fromScale(1, 0)
	result.Visible = false
	list(result, false, 6)
	local resultText = words("Text", result, 24)
	resultText.AutomaticSize = Enum.AutomaticSize.Y
	resultText.Size = UDim2.fromScale(1, 0)
	resultText.TextWrapped = true
	local resultOk = Window.button("Ok", "Nice!", result, GREEN_TOP, GREEN_BOTTOM)
	resultOk.Size = UDim2.new(1, 0, 0, 52)
	resultOk.Activated:Connect(function()
		result.Visible = false
	end)

	local tabRow = frame("Tabs", window.body)
	tabRow.LayoutOrder = 1
	list(tabRow, true, 10)
	local tabs: { TextButton } = {}
	for index, entry in ExpeditionRules.LIST do
		local button = card(`Tab{index}`, tabRow, CARD)
		button.LayoutOrder = index
		local column = list(button, false, 0)
		column.HorizontalAlignment = Enum.HorizontalAlignment.Center
		column.VerticalAlignment = Enum.VerticalAlignment.Center
		local glyph = words("Glyph", button, 34)
		glyph.LayoutOrder = 1
		glyph.Size = UDim2.fromScale(1, 0.4)
		local name = words("Name", button, 19)
		name.LayoutOrder = 2
		name.Size = UDim2.new(1, -8, 0.3, 0)
		local time = words("Time", button, 17)
		time.LayoutOrder = 3
		time.Size = UDim2.new(1, -8, 0.3, 0)
		time.FontFace = Kit.BODY_FACE
		local key = entry.key
		button.Activated:Connect(function()
			selected = key
			picked = {}
			redraw()
		end)
		table.insert(tabs, button)
	end

	local info = frame("Info", window.body)
	info.LayoutOrder = 2
	list(info, false, 10)
	local main = Instance.new("ScrollingFrame")
	main.Name = "Main"
	main.LayoutOrder = 3
	main.BackgroundTransparency = 1
	main.BorderSizePixel = 0
	main.ScrollingDirection = Enum.ScrollingDirection.Y
	main.ScrollBarImageColor3 = Kit.LINE_STRONG
	main.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	main.CanvasSize = UDim2.new()
	main.Parent = window.body
	local content = frame("Content", main)
	content.Size = UDim2.fromScale(1, 0)
	local contentList = list(content, false, 10)
	local edgePad = Instance.new("UIPadding")
	edgePad.PaddingTop, edgePad.PaddingBottom = UDim.new(0, EDGE), UDim.new(0, EDGE)
	edgePad.PaddingLeft, edgePad.PaddingRight = UDim.new(0, EDGE), UDim.new(0, EDGE)
	edgePad.Parent = content
	local detail = words("Detail", info, 20)
	detail.LayoutOrder = 1
	detail.TextWrapped = true
	detail.FontFace = Kit.BODY_FACE
	local chips = frame("Chips", info)
	chips.LayoutOrder = 2
	local chipList = list(chips, true, 8)
	chipList.Name = "List"
	chipList.Wraps = true
	local foot = frame("Foot", window.body)
	foot.LayoutOrder = 4
	local footList = list(foot, true, 10)
	footList.VerticalAlignment = Enum.VerticalAlignment.Center
	local slotRow = frame("Slots", foot)
	slotRow.LayoutOrder = 1
	local slotList = list(slotRow, true, 8)
	slotList.VerticalAlignment = Enum.VerticalAlignment.Center
	local slots: { Frame } = {}
	for index = 1, ExpeditionRules.MAX_CREW do
		local tile = frame(`Slot{index}`, slotRow)
		tile.LayoutOrder = index
		tile.BackgroundTransparency = 0
		tile.BackgroundColor3 = OFF
		Kit.corner(tile, UDim.new(0, 14))
		local edge = Kit.stroke(tile, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local plus = words("Plus", tile, 30)
		plus.Size = UDim2.fromScale(1, 1)
		plus.Text = "+"
		plus.TextColor3 = Kit.INK_SOFT
		table.insert(slots, tile)
	end
	local picker = frame("Picker", content)
	picker.LayoutOrder = 5
	picker.Size = UDim2.fromScale(1, 0)
	local pickerGrid = Instance.new("UIGridLayout")
	pickerGrid.Name = "Grid"
	pickerGrid.SortOrder = Enum.SortOrder.LayoutOrder
	pickerGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pickerGrid.Parent = picker
	local pickerNote = words("Note", picker, 20)
	pickerNote.TextWrapped = true
	pickerNote.FontFace = Kit.BODY_FACE
	pickerNote.TextColor3 = Kit.INK_SOFT
	local crews = frame("Crews", content)
	crews.LayoutOrder = 4
	list(crews, false, 8)

	local chance = words("Chance", foot, 30)
	chance.LayoutOrder = 2
	local auto = Window.button("Auto", "Auto fill", foot, PINK_TOP, PINK_BOTTOM)
	auto.LayoutOrder = 3
	local start = Window.button("Start", "Start", foot, GREEN_TOP, GREEN_BOTTOM)
	start.LayoutOrder = 4

	parts = {
		window = window,
		pad = pad,
		stack = stack,
		result = result,
		resultText = resultText,
		resultOk = resultOk,
		tabRow = tabRow,
		tabs = tabs,
		info = info,
		main = main,
		content = content,
		contentList = contentList,
		detail = detail,
		chips = chips,
		chipList = chipList,
		slotRow = slotRow,
		slots = slots,
		picker = picker,
		pickerGrid = pickerGrid,
		pickerNote = pickerNote,
		crews = crews,
		foot = foot,
		chance = chance,
		auto = auto,
		start = start,
	}

	ExpeditionBoard.attach(window, pad)
	ExpeditionBoard.onStart(function(key: string, ids: { number })
		for _, listener in startListeners do
			task.spawn(listener, key, ids)
		end
	end)
	ExpeditionBoard.onCollect(function(slot: number)
		for _, listener in collectListeners do
			task.spawn(listener, slot)
		end
	end)

	auto.Activated:Connect(function()
		local crew = ExpeditionRules.autoFill(spareList(), current(), sureNow())
		picked = {}
		for _, pet in crew do
			table.insert(picked, pet.id)
		end
		redraw()
	end)
	start.Activated:Connect(function()
		local summary = ExpeditionViewRules.summary(view, current(), picked, pets, sureNow())
		if not summary.canStart then
			return
		end
		local ids = table.clone(picked)
		picked = {}
		for _, listener in startListeners do
			task.spawn(listener, selected, ids)
		end
		redraw()
	end)
	local opens = 0
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			result.Visible = false
			lastSig = ""
			ExpeditionBoard.opened()
			redraw()
			-- the crews' times change by the minute: read each second while open
			-- (issue 4031) one loop per open: a tab tap to the Hotel and back inside a second found the old loop still
			-- going and started another, and each of them drew the window again every second
			opens += 1
			local own = opens
			task.spawn(function()
				while window.layer.Visible and own == opens do
					task.wait(1)
					if window.layer.Visible and own == opens then
						redraw()
					end
				end
			end)
		end
	end)
	return window.layer
end

return ExpeditionWindow
