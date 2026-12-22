--!strict
-- StepList: the tick list of this cat's wash steps (switch washChecklist, off by default), from the reference
-- screens' idea in our own look (Design-Agent, 2026-11-24). A cream card with the ink outline at the top left, under
-- Roblox's menu where the HUD's button row sits (that row and the starter Menu step aside during a wash), one row per
-- step this cat's wash takes: its tool icon and words, a green tick once done, the current row gold. It takes the
-- place of the step bar's pips; the top line keeps the words ("Step 1 of 4 · Scrub the mud"). On a short screen (a
-- phone held sideways) the card does not show: there the tool tray at the bottom is already the row of this cat's
-- icons, and with the switch on its finished slots wear the ticks (HUD), as a separate row of model icons at 48 px or
-- more would not fit beside the step line, nor a column above the thumbstick.
--
--   StepList.build(root)               makes it once
--   StepList.set(steps, current)       draws `steps` ({ icon, say }, in order) with step `current` (1-based) up now;
--                                      an empty list hides it
--   StepList.isShown()                 true while it shows (switches on, a wash under way, not a short screen)
--   StepList.isCompact()               true while it shows in its small form (a phone with switch phoneList, or
--                                      any screen while setSmall(true))
--   StepList.setSmall(on)              the small form on any screen (HUD: the bow step with switch listStays)
--
-- (phoneList, issue 3297; Derek on a phone 2026-12-16: "its missing the side bar list of tasks being cleared") On a
-- short screen the card had two stand-ins, the numbered circles and the tool tray's ticks, and both went since
-- (noStepCount, autoTool), so a phone showed no progress at all. With the switch on a short screen gets the card in a
-- compact form: one small row per step with its picture alone, the tick beside it once done, the current row gold.
-- The step's word stays on the top line. Off: no card on a short screen, as before.
--   StepList.isOn()                    true while its switch and the game HUD's are on
--
-- (listTrim, issue 3361; Derek 2026-12-16: "have the completed steps fade out and the rest shift upward that way the
-- list never gets too long") With the switch on a finished step keeps its tick for TRIM_HOLD, then its row fades and
-- folds shut and leaves the list, and the rows under it move up. A list first drawn mid-wash holds only the steps
-- left. With Reduced Motion the row leaves at once. Off: done rows stay, ticked, as before.
--
-- (oneList, issue 3496; Derek 2026-12-17: "the tasks for minigames should just be a standard side list ... not mixes
-- of sometimes tasks appearing on top just one consistent way of showing") With the switch on the list is the only
-- step display: the HUD hides the top step line while it shows, it shows on a short screen too, and every row keeps
-- its picture, word and tick on every screen and step. On a short screen the rows are a phone size (PHONE) in place
-- of pictures alone; the bow step keeps the same form (setSmall does nothing). Off: as above.
--   StepList.isPhone()                 true while it shows in its phone size (the switch on a short screen)
--
-- It only shows; it is not pressable.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local StepList = {}

StepList.FLAG = "washChecklist"
StepList.PHONE_FLAG = "phoneList"
StepList.TRIM_FLAG = "listTrim"
StepList.ONE_FLAG = "oneList"
StepList.TRIM_HOLD = 0.5 -- seconds a finished row keeps its tick before it goes
StepList.TRIM_FOLD = 0.25 -- seconds its fade and fold take
local HUD_FLAG = "gameHud"

export type Step = { icon: string, say: string }

local MAX_STEPS = 8 -- HUD.STEPS' length and the dry's own row (washTidy): one row each at most
local EDGE = Vector2.new(16, 14) -- real px from the root's top left, as the HUD's button row
local DONE_FILL = Color3.fromHex("E7F6EF")
-- Design px. Model icons are never drawn under 48 (Design-Agent).
local ICON, ROW, WORDS, WIDTH, PAD, GAP, TICK = 48, 56, 22, 262, 10, 4, 24
-- hudRead (issue 1462): "Drag the bow to the yellow outline" is twice as wide as the words' box and ended in "...".
-- With the switch on the rows are wider and the words wrap to a second line, which the row's height already holds.
local WIDTH_READ = 316
-- (phoneList) the compact form, design px: the picture as large as the step line's own, the tick beside it
local SMALL =
	{ icon = 34, row = 38, width = 64, pad = 6, gap = 2, tick = 18, corner = 12, edge = 3 }
local CORNER, EDGE_LINE = 18, 4
-- (oneList) the phone size, design px: the compact row's picture with the word beside it (20 design px is 15 real at
-- the 0.75 scale floor, over the 14 px text floor)
local PHONE = {
	icon = 34,
	row = 40,
	words = 20,
	width = 150,
	pad = 6,
	gap = 2,
	tick = 18,
	corner = 12,
	edge = 3,
	space = 8,
	-- (switch washTidy, issue 3893) a row's height while Give up has the corner under the list: a seven step wash still
	-- ends above it on the shortest phone (705 x 338)
	tidyRow = 36,
}

type Row = {
	frame: Frame,
	iconBox: Frame,
	words: TextLabel,
	tick: TextLabel,
	icon: string?,
	faded: boolean?,
	-- (listTrim) seen: drawn while its step was not done yet; leaving: ticked and on its way out; folding: its
	-- height is the tween's; left: out of the list; turn: counts its leaves, so a stale one stops
	seen: boolean?,
	leaving: boolean?,
	folding: boolean?,
	left: boolean?,
	turn: number,
	fold: { Tween }?,
}
type Parts = {
	card: Frame,
	scale: UIScale,
	rows: { Row },
	layout: UIListLayout,
	padding: UIPadding,
	corner: UICorner,
	edge: UIStroke,
}

local parts: Parts? = nil
local steps: { Step } = {}
local current = 0
local forcedSmall = false

function StepList.isOn(): boolean
	return LiveFlags.isOn(StepList.FLAG) and LiveFlags.isOn(HUD_FLAG)
end

local function oneList(): boolean
	return LiveFlags.isOn(StepList.ONE_FLAG)
end

function StepList.isShown(): boolean
	local _, short = Kit.screenScale()
	return #steps > 0
		and StepList.isOn()
		and (not short or LiveFlags.isOn(StepList.PHONE_FLAG) or oneList())
end

function StepList.isCompact(): boolean
	local _, short = Kit.screenScale()
	return not oneList() and (short or forcedSmall) and StepList.isShown()
end

function StepList.isPhone(): boolean
	local _, short = Kit.screenScale()
	return short and oneList() and StepList.isShown()
end

local redraw: () -> ()

-- (listTrim) A finished row: its tick shows for a moment, then it fades, folds shut and leaves the list.
local function leave(row: Row)
	row.leaving = true
	row.turn += 1
	local turn = row.turn
	local function out()
		if row.turn ~= turn then
			return
		end
		row.leaving, row.folding, row.left = false, false, true
		redraw()
	end
	task.delay(StepList.TRIM_HOLD, function()
		if row.turn ~= turn then
			return
		end
		if Comfort.reducedMotion() then
			out()
			return
		end
		row.folding = true
		row.frame.ClipsDescendants = true
		local info =
			TweenInfo.new(StepList.TRIM_FOLD, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local fold = {
			TweenService:Create(row.frame, info, {
				Size = UDim2.fromOffset(row.frame.Size.X.Offset, 0),
				BackgroundTransparency = 1,
			}),
			TweenService:Create(row.tick, info, { TextTransparency = 1 }),
		}
		row.fold = fold
		for _, tween in fold do
			tween:Play()
		end
		task.delay(StepList.TRIM_FOLD, out)
	end)
end

-- (listTrim) Puts a row back as it was before it left or began to: whole, in the list's own look.
local function stay(row: Row)
	if row.leaving or row.folding or row.left then
		row.turn += 1
		row.leaving, row.folding, row.left = false, false, false
		local fold: { Tween }? = row.fold
		if fold then
			for _, tween in fold do
				tween:Cancel()
			end
		end
		row.fold = nil
		row.frame.ClipsDescendants = false
		row.tick.TextTransparency = 0
	end
end

redraw = function()
	local p = parts
	if p == nil then
		return
	end
	local shown = StepList.isShown()
	p.card.Visible = shown
	if not shown then
		return
	end
	local scale = Kit.screenScale()
	p.scale.Scale = scale
	local small = StepList.isCompact()
	local phone = StepList.isPhone()
	local tight = small or phone
	local phoneRow = if LiveFlags.isOn("washTidy") then PHONE.tidyRow else PHONE.row
	local pad = UDim.new(0, if small then SMALL.pad elseif phone then PHONE.pad else PAD)
	p.padding.PaddingLeft, p.padding.PaddingRight = pad, pad
	p.padding.PaddingTop, p.padding.PaddingBottom = pad, pad
	p.layout.Padding = UDim.new(0, if small then SMALL.gap elseif phone then PHONE.gap else GAP)
	p.corner.CornerRadius = UDim.new(0, if tight then SMALL.corner else CORNER)
	p.edge.Thickness = if tight then SMALL.edge else EDGE_LINE
	for index, row in p.rows do
		local step = steps[index]
		-- a row past this cat's steps leaves the list (Parent, not Visible: a hidden row still counts in some
		-- layouts' gaps)
		row.frame.Parent = if step then p.card else nil
		if step == nil then
			stay(row)
			row.seen = false
			continue
		end
		local done = index < current
		local now = index == current
		-- (listTrim) a finished step leaves the list: at once when it was never drawn unfinished (a list first
		-- drawn mid-wash), else after its tick showed
		if done and LiveFlags.isOn(StepList.TRIM_FLAG) then
			if row.left or not row.seen then
				row.turn += 1
				row.leaving, row.folding, row.left = false, false, true
				row.frame.Parent = nil
				continue
			elseif not row.leaving then
				leave(row)
			end
		else
			stay(row)
			row.seen = not done
		end
		if row.folding then
			continue -- its look is the fold's until it is out
		end
		row.frame.BackgroundTransparency = if now or done then 0 else 1
		row.frame.BackgroundColor3 = if now then Kit.GOLD else DONE_FILL
		if row.icon ~= step.icon or row.faded ~= done then
			row.icon, row.faded = step.icon, done
			Icons.draw(step.icon, row.iconBox, done)
		end
		local read = LiveFlags.isOn(Kit.HUD_READ_FLAG)
		row.frame.Size = if small
			then UDim2.fromOffset(SMALL.width, SMALL.row)
			elseif phone then UDim2.fromOffset(PHONE.width, phoneRow)
			else UDim2.fromOffset(if read then WIDTH_READ else WIDTH, ROW)
		local iconSide = if small then SMALL.icon elseif phone then PHONE.icon else ICON
		local tickSide = if small then SMALL.tick elseif phone then PHONE.tick else TICK
		row.iconBox.Size = UDim2.fromOffset(iconSide, iconSide)
		row.tick.Size = UDim2.fromOffset(tickSide, tickSide)
		row.tick.Position = UDim2.new(1, if tight then -4 else -6, 0.5, 0)
		row.words.Visible = not small -- the picture alone; the top line says the step's word
		-- (oneList) the phone row's word sits closer to its smaller picture
		local space = if phone then PHONE.space else 14
		row.words.Position = UDim2.fromOffset(iconSide + space, 0)
		row.words.Size = UDim2.new(1, -(iconSide + space + 4 + tickSide), 1, 0)
		row.words.TextSize = if phone then PHONE.words else WORDS
		row.words.TextWrapped = read and not phone -- (oneList) one line in the phone row
		row.words.Text = step.say
		row.words.TextColor3 = if done then Kit.INK_SOFT else Kit.INK
		row.tick.TextColor3 = Kit.tick()
		row.tick.Visible = done
	end
end

function StepList.set(newSteps: { Step }, newCurrent: number)
	steps = table.clone(newSteps)
	current = newCurrent
	redraw()
end

-- (listStays, issue 3297) The small form on any screen: pictures alone, a quarter of the card's width, so the list
-- can stay up through a step that draws on the cat beside it (the bow).
function StepList.setSmall(on: boolean)
	if forcedSmall ~= on then
		forcedSmall = on
		redraw()
	end
end

function StepList.onFlagsChanged(fn: () -> ())
	for _, name in
		{
			StepList.FLAG,
			StepList.PHONE_FLAG,
			StepList.TRIM_FLAG,
			StepList.ONE_FLAG,
			"listStays",
			"washTidy",
			HUD_FLAG,
			Kit.HUD_READ_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name):Connect(fn)
	end
end

function StepList.build(root: Instance)
	local card = Instance.new("Frame")
	card.Name = "StepList"
	card.Position = UDim2.fromOffset(EDGE.X, EDGE.Y)
	card.AutomaticSize = Enum.AutomaticSize.XY
	card.Size = UDim2.fromOffset(0, 0)
	card.BackgroundColor3 = Kit.CREAM
	card.BorderSizePixel = 0
	card.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, CORNER)
	corner.Parent = card
	local edge = Kit.stroke(card, EDGE_LINE)
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = card
	local padding = Instance.new("UIPadding")
	local pad = UDim.new(0, PAD)
	padding.PaddingLeft, padding.PaddingRight, padding.PaddingTop, padding.PaddingBottom =
		pad, pad, pad, pad
	padding.Parent = card

	local rows: { Row } = {}
	for index = 1, MAX_STEPS do
		local frame = Instance.new("Frame")
		frame.Name = `Step{index}`
		frame.LayoutOrder = index
		frame.BorderSizePixel = 0
		frame.Size = UDim2.fromOffset(WIDTH, ROW)
		Kit.corner(frame, UDim.new(0, 12))
		local iconBox = Instance.new("Frame")
		iconBox.Name = "IconBox"
		iconBox.BackgroundTransparency = 1
		iconBox.AnchorPoint = Vector2.new(0, 0.5)
		iconBox.Position = UDim2.new(0, 4, 0.5, 0)
		iconBox.Size = UDim2.fromOffset(ICON, ICON)
		iconBox.Parent = frame
		local words = Instance.new("TextLabel")
		words.Name = "Words"
		words.BackgroundTransparency = 1
		words.FontFace = Kit.BODY_FACE
		words.TextXAlignment = Enum.TextXAlignment.Left
		words.TextTruncate = Enum.TextTruncate.AtEnd
		words.TextSize = WORDS
		words.Position = UDim2.fromOffset(ICON + 14, 0)
		words.Size = UDim2.new(1, -(ICON + 18 + TICK), 1, 0)
		Kit.minText(words)
		words.Parent = frame
		local tick = Instance.new("TextLabel")
		tick.Name = "Tick"
		tick.BackgroundTransparency = 1
		tick.AnchorPoint = Vector2.new(1, 0.5)
		tick.Position = UDim2.new(1, -6, 0.5, 0)
		tick.Size = UDim2.fromOffset(TICK, TICK)
		tick.Text = "✓"
		tick.TextScaled = true -- a mark, not words
		tick.TextColor3 = Kit.tick()
		tick.Font = Kit.FONT
		tick.Parent = frame
		table.insert(
			rows,
			{ frame = frame, iconBox = iconBox, words = words, tick = tick, turn = 0 }
		)
	end
	card.Parent = root

	parts = {
		card = card,
		scale = scale,
		rows = rows,
		layout = layout,
		padding = padding,
		corner = corner,
		edge = edge,
	}
	StepList.onFlagsChanged(redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

return StepList
