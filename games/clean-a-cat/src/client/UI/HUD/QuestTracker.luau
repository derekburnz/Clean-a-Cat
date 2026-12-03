--!strict
-- QuestTracker: a small card under the coins (and the friend chip) at the right edge that keeps today's goal in
-- sight (issue 1250, Derek 2026-11-29: "so people don't ever lose track of what their goal is"), behind the switch
-- questTracker (off by default; needs quests and the game HUD). Today's quests with their progress while any is
-- open, then this week's once every daily one is paid, then one line: "Come back tomorrow". What it lists is
-- QuestViewRules.tracker; the quests come from QuestController (the server's Quests remote). It only shows, it is not
-- pressable, and it fires nothing.
--
--   QuestTracker.build(root)          makes it once
--   QuestTracker.set(entries)         the server's cleaned quests (QuestViewRules.clean)
--   QuestTracker.setFocus(on)         true while the wash screen hides the coins: it steps away too
--   QuestTracker.isShown()            true while it shows
--   QuestTracker.reserved()           design px from the top of the card's place to the first thing under it: the
--                                     Starter Pack ad starts below this (0 while hidden)
--   QuestTracker.span()               design px the card and the gap beside it take from the right edge's inset: the
--                                     Starter Pack ad sits this far left when nothing fits under the card (starterStay)
--   QuestTracker.onChanged(fn)        fn() when what shows or its height changes
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))

local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local QuestTracker = {}

local HUD_FLAG = "gameHud"
local QUESTS_FLAG = "quests"
local EDGE = 22 -- design px from the right edge, as the coins
local TOP = 108 -- design px from the top: under the coin pill and the friend tag (StarterAd.TOP's old place)
local GAP = 10 -- design px between this card and the Starter Pack ad under it
local WIDTH = 256
local PAD, ROW, TEXT, SMALL = 10, 26, 18, 16
local MAX_ROWS = 3
-- Switch hudCompact (issue 1575, Derek 2026-12-03: "mobile ui is too cluttered and pushes stuff on screen maybe shrink
-- quests ui for mobile and move everything closer to top right"): on a short screen (a phone held sideways) the card
-- is drawn smaller and sits closer to the top right corner, so the Starter Pack ad fits under it at the side.
QuestTracker.COMPACT_FLAG = "hudCompact"
local COMPACT = 0.85 -- the card's size on a short screen, of its usual size
local COMPACT_ROWS = 2 -- quests listed on a short screen: the open ones first
local COMPACT_EDGE = 14 -- design px from the right edge on a short screen
local COMPACT_TOP = 96 -- design px from the top on a short screen: straight under the coin pill

type Row = { frame: Frame, words: TextLabel, count: TextLabel }
type Parts = {
	holder: Frame,
	card: Frame,
	scale: UIScale,
	title: TextLabel,
	rows: { Row },
	rest: TextLabel,
}

local parts: Parts? = nil
local entries: { QuestViewRules.Entry } = {}
local focus = false
local listeners: { () -> () } = {}
local lastReserved = 0

-- Switch trackerClear (issue 1289): while any window is open the tracker steps away, so a window's close X never sits
-- over its first line (Sync on 1250: the Settings card's X on desktop). UI.syncControls calls setCovered.
QuestTracker.CLEAR_FLAG = "trackerClear"
local covered = false

local function flagsOn(): boolean
	return LiveFlags.isOn(QuestViewRules.TRACKER_FLAG)
		and LiveFlags.isOn(QUESTS_FLAG)
		and LiveFlags.isOn(HUD_FLAG)
end

function QuestTracker.isShown(): boolean
	if covered and LiveFlags.isOn(QuestTracker.CLEAR_FLAG) then
		return false
	end
	return flagsOn() and not focus and QuestViewRules.tracker(entries).mode ~= "none"
end

function QuestTracker.reserved(): number
	local p = parts
	if p == nil or not p.holder.Visible then
		return 0
	end
	local scale = math.max(p.scale.Scale, 0.01)
	return p.card.AbsoluteSize.Y / scale + GAP
end

function QuestTracker.span(): number
	return WIDTH + GAP
end

function QuestTracker.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

local function announce()
	local now = QuestTracker.reserved()
	if math.abs(now - lastReserved) > 0.5 then
		lastReserved = now
		for _, fn in listeners do
			fn()
		end
	end
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local view = QuestViewRules.tracker(entries)
	local shown = QuestTracker.isShown()
	p.holder.Visible = shown
	if not shown then
		announce()
		return
	end
	local scale, short = Kit.screenScale()
	local compact = short and LiveFlags.isOn(QuestTracker.COMPACT_FLAG)
	p.scale.Scale = scale * (if compact then COMPACT else 1)
	p.holder.Position = if compact
		then UDim2.new(1, -COMPACT_EDGE * scale, 0, COMPACT_TOP * scale)
		else UDim2.new(1, -EDGE * scale, 0, TOP * scale)
	local resting = view.mode == "rest"
	p.title.Visible = not resting
	p.title.Text = view.title
	p.rest.Visible = resting
	p.rest.Text = QuestViewRules.TRACKER_REST
	local lines: { QuestViewRules.Entry } = view.lines
	if compact then
		-- the open quests first, and only COMPACT_ROWS of them, so the card stays short on a phone
		local open: { QuestViewRules.Entry } = {}
		local done: { QuestViewRules.Entry } = {}
		for _, entry in lines do
			if entry.done then
				table.insert(done, entry)
			else
				table.insert(open, entry)
			end
		end
		lines = {}
		for _, entry in open do
			table.insert(lines, entry)
		end
		for _, entry in done do
			table.insert(lines, entry)
		end
		while #lines > COMPACT_ROWS do
			table.remove(lines)
		end
	end
	for index, row in p.rows do
		local entry = lines[index]
		row.frame.Visible = entry ~= nil
		if entry == nil then
			continue
		end
		row.words.Text = entry.text
		row.words.TextColor3 = if entry.done then Kit.INK_SOFT else Kit.INK
		row.count.Text = if entry.done then "✓" else QuestViewRules.progressText(entry)
		row.count.TextColor3 = if entry.done then Kit.tick() else Kit.GOLD_INK -- deeper with hudRead (issue 1462)
		-- (hudCompact) the count keeps its own room with a large text size, so it never sits on the words
		local countW = if compact
			then math.max(58, math.ceil(row.count.TextBounds.X / math.max(p.scale.Scale, 0.01)) + 6)
			else 58
		row.count.Size = UDim2.fromOffset(countW, ROW)
		row.words.Size = UDim2.new(1, -(countW + 4), 0, ROW)
	end
	announce()
end

function QuestTracker.set(newEntries: { QuestViewRules.Entry })
	entries = newEntries
	redraw()
end

-- true while any window is open (trackerClear)
function QuestTracker.setCovered(on: boolean)
	if covered ~= on then
		covered = on
		redraw()
	end
end

function QuestTracker.setFocus(on: boolean)
	if focus ~= on then
		focus = on
		redraw()
	end
end

local function label(name: string, parent: Instance, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.FontFace = Kit.BODY_FACE
	text.TextSize = size
	text.TextColor3 = Kit.INK
	Kit.minText(text)
	text.Parent = parent
	return text
end

function QuestTracker.build(root: Instance)
	local holder = Instance.new("Frame")
	holder.Name = "QuestTracker"
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.BackgroundTransparency = 1
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	holder.Parent = root
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.BackgroundColor3 = Kit.CREAM
	card.BorderSizePixel = 0
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Size = UDim2.fromOffset(WIDTH, 0)
	Kit.corner(card, UDim.new(0, 16))
	Kit.stroke(card, 3)
	card.Parent = holder
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = card
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, PAD), UDim.new(0, PAD)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	padding.Parent = card

	local title = label("Title", card, SMALL)
	title.LayoutOrder = 0
	title.TextColor3 = Kit.INK_SOFT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Size = UDim2.new(1, 0, 0, SMALL + 4)

	local rows: { Row } = {}
	for index = 1, MAX_ROWS do
		local frame = Instance.new("Frame")
		frame.Name = `Quest{index}`
		frame.LayoutOrder = index
		frame.BackgroundTransparency = 1
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.Size = UDim2.new(1, 0, 0, ROW)
		frame.Parent = card
		local count = label("Count", frame, TEXT)
		count.AnchorPoint = Vector2.new(1, 0)
		count.Position = UDim2.fromScale(1, 0)
		count.Size = UDim2.fromOffset(58, ROW)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.Font = Kit.FONT
		local words = label("Words", frame, TEXT)
		words.TextXAlignment = Enum.TextXAlignment.Left
		words.TextWrapped = true -- a long quest takes a second line, never a cut-off word
		words.AutomaticSize = Enum.AutomaticSize.Y
		words.Size = UDim2.new(1, -62, 0, ROW)
		table.insert(rows, { frame = frame, words = words, count = count })
	end

	local rest = label("Rest", card, TEXT)
	rest.LayoutOrder = MAX_ROWS + 1
	rest.Font = Kit.FONT
	rest.TextXAlignment = Enum.TextXAlignment.Center
	rest.Size = UDim2.new(1, 0, 0, ROW)
	rest.Visible = false

	parts = { holder = holder, card = card, scale = scale, title = title, rows = rows, rest = rest }
	for _, name in
		{
			QuestViewRules.TRACKER_FLAG,
			QUESTS_FLAG,
			HUD_FLAG,
			Kit.HUD_READ_FLAG,
			QuestTracker.COMPACT_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(redraw)
	end
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(announce)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

return QuestTracker
