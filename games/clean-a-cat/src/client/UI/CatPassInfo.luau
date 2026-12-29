--!strict
-- CatPassInfo: the row at the top of the CatPass window that says what the pass is, in pictures (switch catPassInfo,
-- issue 2315; CatPassInfoViewRules). A quest and a washed cat give paws, the paws fill a level, each level gives a
-- reward, and the Paid crown while it can be bought; on a big screen a plain sentence under it. Looks only: nothing
-- in it is a button, and it never opens anything.
--
--   CatPassInfo.build(body)          makes the row once in the window's body and returns its parts
--   CatPassInfo.apply(parts, look)   shows or hides it at the window's sizes (CatPassWindow's redraw)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassInfoViewRules = require(Shared:WaitForChild("CatPassInfoViewRules"))
local CatPassKeepRules = require(Shared:WaitForChild("CatPassKeepRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CatPassBright = require(script.Parent:WaitForChild("CatPassBright"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))

local CatPassInfo = {}

local STRIP_FILL = Color3.fromHex("FFF9EF")
local PAID_FILL, PAID_EDGE = Color3.fromHex("FFF3C4"), Color3.fromHex("F2B01E")
local SIDE_PAD = 8 -- design px of the strip's padding at each side
local MEASURE_SLACK = 1.2 -- real phones draw words about 15% wider than measured (ui CONTEXT, issue 2483)

export type Parts = {
	frame: Frame,
	row: Frame,
	list: UIListLayout,
	line: TextLabel,
	drawn: string?, -- (passSteady) the key of the steps row as last built
}

export type Look = {
	shown: boolean,
	bright: boolean, -- (passBright) a dark strip under the white words
	paidOn: boolean,
	levels: number,
	height: number, -- design px of the picture row
	text: number, -- the numbers' text size
	lineText: number, -- the sentence's text size; 0 hides the sentence (a short screen)
	gap: number,
	-- design px across the strip; with it the sentence gets a height set in design px. Grown by AutomaticSize its
	-- wrap followed the real px at the window's scale, so one more line at one scale made the window shrink, the
	-- sentence lost that line, the window grew again, and so on (issue 2815: the CatPass flickered on an iPad mini)
	width: number?,
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- A small ink chevron pointing right, from two bars: an arrow without a glyph.
local function arrow(parent: Instance, order: number, side: number, color: Color3)
	local holder = frame("Arrow", parent)
	holder.LayoutOrder = order
	holder.Size = UDim2.fromOffset(math.floor(side * 0.5), side)
	local length = math.floor(side * 0.32)
	local thick = math.max(3, math.floor(side * 0.09))
	for i, turn in { 45, -45 } do
		local bar = frame(`Bar{i}`, holder)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = color
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromOffset(length, thick)
		bar.Rotation = turn
		-- each bar's right end meets the other's at the chevron's point
		local reach = length * 0.35
		bar.Position = UDim2.new(0.5, 0, 0.5, if i == 1 then -reach else reach)
		Kit.corner(bar, UDim.new(0.5, 0))
	end
end

-- A step's width without its words, and its words' width for each px of text size.
local function measure(step: CatPassInfoViewRules.Step, look: Look): (number, number)
	return look.height - 2 + (if step.paid then 14 else 0), #step.words * 0.62 + 0.6
end

-- How much larger than `look.text` the steps' words draw, and whether that is less than the player's text size asks.
-- (issue 4860) Beside the sell panel the strip is a quarter narrower: with Roblox's largest text the row ran out of
-- it, on a small phone past the screen's edge. The words grow only as far as the strip holds the whole row.
local function growth(steps: { CatPassInfoViewRules.Step }, look: Look): (number, boolean)
	-- (bigTextMenus, issue 4386) with Roblox's largest text "Reward" ran under the next step
	local asked = if LiveFlags.isOn("bigTextMenus") then Comfort.textScale(look.text) else 1
	if look.width == nil or asked <= 1 then
		return asked, false
	end
	local set, words, pieces = 0, 0, 0
	for _, step in steps do
		local own, each = measure(step, look)
		set += own + 1 -- its words' width is rounded up
		words += each
		pieces += 1
		if step.arrow then
			set += math.floor(look.height * 0.5)
			pieces += 1
		end
	end
	local room = look.width - 2 * SIDE_PAD - set - look.gap * (pieces - 1)
	local most = math.max(1, room / (words * look.text))
	return math.min(asked, most), asked > most
end

local function drawStep(
	step: CatPassInfoViewRules.Step,
	parent: Instance,
	order: number,
	look: Look,
	grow: number,
	held: boolean
)
	local chip = frame(`Step{order}`, parent)
	chip.LayoutOrder = order
	chip:SetAttribute("Hint", step.says)
	local pic = look.height - 6
	local own, each = measure(step, look)
	local wordsW = math.ceil(look.text * each * grow)
	chip.Size = UDim2.fromOffset(own + wordsW, look.height)
	if step.paid then
		chip.BackgroundTransparency = 0
		chip.BackgroundColor3 = PAID_FILL
		Kit.corner(chip, UDim.new(0, 12))
		local edge = Kit.stroke(chip, 3)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color = PAID_EDGE
	end
	local holder = frame("Pic", chip)
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, if step.paid then 7 else 0, 0.5, 0)
	holder.Size = UDim2.fromOffset(pic, pic)
	Icons.draw(step.icon, holder)
	-- (passSteady, issue 3762) the words are written before they are put in the window: an outline's hole fillers
	-- (TextInkPlugs) first drawn with a new label's own "Label" could stay on screen over "Paid"
	local steady = LiveFlags.isOn(CatPassKeepRules.STEADY_FLAG)
	local words = Kit.outlined("Words", if steady then nil :: any else chip)
	if steady then
		words.Text = step.words
	end
	words.AnchorPoint = Vector2.new(0, 0.5)
	words.Position = UDim2.new(0, pic + 4 + (if step.paid then 7 else 0), 0.5, 0)
	words.Size = UDim2.fromOffset(wordsW, look.height)
	words.TextSize = look.text
	words.TextXAlignment = Enum.TextXAlignment.Left
	words.Text = step.words
	if held then
		SmallFit.hold(words, look.text * grow)
	end
	words.Parent = chip
end

function CatPassInfo.build(body: Instance): Parts
	local holder = frame("Info", body)
	holder.LayoutOrder = 1
	holder.Visible = false
	holder.BackgroundTransparency = 0
	holder.BackgroundColor3 = STRIP_FILL
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	Kit.corner(holder, UDim.new(0, 14))
	local edge = Kit.stroke(holder, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.line()
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, SIDE_PAD), UDim.new(0, SIDE_PAD)
	pad.Parent = holder
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.Padding = UDim.new(0, 2)
	stack.Parent = holder

	local row = frame("Steps", holder)
	row.LayoutOrder = 1
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = row

	local line = Instance.new("TextLabel")
	line.Name = "Line"
	line.LayoutOrder = 2
	line.BackgroundTransparency = 1
	line.FontFace = Kit.BODY_FACE
	line.TextColor3 = Kit.INK_SOFT
	line.TextWrapped = true
	line.Size = UDim2.fromScale(1, 0)
	line.AutomaticSize = Enum.AutomaticSize.Y
	line.Parent = holder
	return { frame = holder, row = row, list = list, line = line }
end

function CatPassInfo.apply(parts: Parts, look: Look)
	parts.frame.Visible = look.shown
	if not look.shown then
		return
	end
	parts.frame.BackgroundColor3 = if look.bright then CatPassBright.NIGHT.top else STRIP_FILL
	parts.line.TextColor3 = if look.bright then Kit.WHITE else Kit.INK_SOFT
	local steps = CatPassInfoViewRules.steps(look.paidOn)
	-- (passSteady, issue 3762) the row is built again only when what it shows changes: built on every draw, its
	-- pictures came in again on every frame of the window's open
	local grow, held = growth(steps, look)
	local keyParts = {
		tostring(look.height),
		tostring(look.text),
		tostring(look.gap),
		string.format("%.3f", grow), -- the player's text size, or the strip's width, changed with the window open
		tostring(held),
		tostring(look.bright),
	}
	for _, step in steps do
		table.insert(keyParts, `{step.icon}:{step.words}:{step.paid}`)
	end
	local key = table.concat(keyParts, "|")
	local keep = LiveFlags.isOn(CatPassKeepRules.STEADY_FLAG) and parts.drawn == key
	parts.drawn = key
	if not keep then
		for _, child in parts.row:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		parts.row.Size = UDim2.new(1, 0, 0, look.height)
		parts.list.Padding = UDim.new(0, look.gap)
		local order = 0
		for _, step in steps do
			order += 1
			drawStep(step, parts.row, order, look, grow, held)
			if step.arrow then
				order += 1
				arrow(
					parts.row,
					order,
					look.height,
					if look.bright then Kit.WHITE else Kit.INK_SOFT
				)
			end
		end
	end
	local line = parts.line
	line.Visible = look.lineText > 0
	local size = math.max(look.lineText, 14)
	local text = CatPassInfoViewRules.line(look.levels, look.paidOn)
	line.TextSize = size
	line.Text = text
	local width = look.width
	if width and width > 2 * SIDE_PAD then
		local room = (width - 2 * SIDE_PAD) / MEASURE_SLACK
		local high =
			TextService:GetTextSize(text, size, Enum.Font.Nunito, Vector2.new(room, 10000)).Y
		line.AutomaticSize = Enum.AutomaticSize.None
		line.Size = UDim2.new(1, 0, 0, math.ceil(high) + 2)
	else
		line.AutomaticSize = Enum.AutomaticSize.Y
		line.Size = UDim2.fromScale(1, 0)
	end
end

return CatPassInfo
