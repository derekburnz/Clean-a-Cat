--!strict
-- CodesPage (issue 2569, switch codesTidy): the Shop's Codes tab drawn tidy, picture first. One row with the code box
-- and Redeem, one line under it (where new codes are, or the answer to the last try), then the codes the player has
-- used as reward picture tiles in a grid that fills the page's width. A view only: ShopWindow keeps what is typed,
-- the answer and the used list, and reports Redeem to its listeners; the server decides every code.
local CodesPage = {}

local ButtonPic = require(script.Parent:WaitForChild("ButtonPic"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LiveFlags =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local Window = require(script.Parent:WaitForChild("Window"))

CodesPage.FLAG = "codesTidy"
CodesPage.WHY_FLAG = "codeWhy"
-- (redeemPic, issue 4263, off by default) the codes ticket (the town's Codes pin) on the Redeem button, so the button
-- says what it does without its word
CodesPage.PIC_FLAG = "redeemPic"
CodesPage.PIC = "TownPinCodes"
-- Derek, 2026-12-09 (issue 2722): point to the game description for codes; no "free gifts" talk in game.
CodesPage.HINT = "Codes in description"
CodesPage.EMPTY = "Used codes show here"
CodesPage.BAD = "Not a code"
-- (codeWhy, issue 2772) Derek, 2026-12-10: "put like code invalid or code expired or code already used and show used
-- codes in the menu so they can remember". Why a code paid nothing, as the server said: short words a child reads and a
-- picture that says it alone (a closed lock, the calendar, the tick on the used tiles).
type Why = { words: string, icon: string }
local WHY: { [string]: Why } = {
	bad = { words = "Wrong code", icon = "Lock" },
	ended = { words = "Code expired", icon = "Calendar" },
	used = { words = "Already used", icon = "Check" },
	wait = { words = "Try again soon", icon = "Lock" },
}
CodesPage.WHY = table.freeze(WHY)
CodesPage.MINE = "My codes"

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
-- a reward tile: a solid pink that stands apart from the window's cream (about 1.4 to 1) with ink on it above 8 to 1
local TILE_FILL = Color3.fromHex("FFC4DC")
local GOOD = Color3.fromHex("1E7A45")
local BAD = Color3.fromHex("C8323C")

-- got, amount and name (codeRewards, issue 4617): what the code gave, as the server said: "3 Bubble Crates", then "x3"
-- and "Bubble Crate" on its used card; nil with the switch off or for a code that is gone from the list
export type Answer = { ok: boolean, icon: string?, why: string?, got: string? }
export type Used = { code: string, icon: string, amount: string?, name: string? }
export type Opts = {
	width: number, -- the page's inner width (design px)
	short: boolean, -- a phone held sideways
	name: number, -- the store's name text size
	tap: number, -- the row's height, already at least a tap
	text: string,
	answer: Answer?,
	used: { Used },
	onText: (string) -> (),
	onRedeem: () -> (),
	section: boolean?, -- (shopPage, issue 4752) the last section of the Shop's one page: its rows keep their own gaps
}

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

local function row(parent: Instance, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

-- The words for a false answer: its reason's words when the server named a known one, else the old "Not a code".
function CodesPage.badWords(why: string?): string
	local known: Why? = if why then WHY[why] else nil
	return if known then known.words else CodesPage.BAD
end

-- The words for a code that paid: exactly what it gave, nil when the server did not say.
function CodesPage.goodWords(got: string?): string?
	return if got then `You got {got}!` else nil
end

-- How many tiles a row holds and how wide each is, so a row fills the width with no blank strip at the right.
function CodesPage.tiles(width: number, short: boolean, gap: number): (number, number)
	local want = if short then 124 else 140
	local perRow = math.max(3, math.floor((width + gap) / (want + gap)))
	return perRow, math.floor((width - (perRow - 1) * gap) / perRow)
end

-- The box and Redeem side by side. Returns the box, for the shake.
local function bar(parent: Instance, o: Opts, width: number, gap: number): TextBox
	local line = frame("Bar", parent)
	line.LayoutOrder = 1
	line.Size = UDim2.fromOffset(width, o.tap)
	row(line, gap)
	local redeemW = math.clamp(math.floor(width * 0.34), 128, 200)
	-- (redeemPic, issue 4263) Redeem carries the codes ticket on its left; the button is never narrower than both need
	local pic = LiveFlags.isOn(CodesPage.PIC_FLAG)
	local picSide = o.tap - 18
	if pic then
		redeemW = math.max(redeemW, ButtonPic.width("Redeem", o.name + 2, picSide))
	end
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.LayoutOrder = 1
	box.ClearTextOnFocus = false
	box.PlaceholderText = "Type a code"
	box.Text = o.text
	box.Font = Kit.FONT
	box.TextSize = o.name + 2
	box.TextColor3 = Kit.INK
	box.PlaceholderColor3 = Kit.INK_SOFT
	box.BackgroundColor3 = Kit.WHITE
	box.Size = UDim2.fromOffset(width - redeemW - gap, o.tap)
	Kit.corner(box, UDim.new(0, 14))
	local edge = Kit.stroke(box, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	box.Parent = line
	box:GetPropertyChangedSignal("Text"):Connect(function()
		o.onText(string.sub(box.Text, 1, 40))
	end)
	local redeem = Window.button("Redeem", "Redeem", line, GREEN_TOP, GREEN_BOTTOM)
	redeem.LayoutOrder = 2
	redeem.TextSize = o.name + 2
	redeem.Size = UDim2.fromOffset(redeemW, o.tap)
	if pic then
		ButtonPic.set(redeem, CodesPage.PIC, picSide)
	end
	redeem:SetAttribute("Says", "Redeem the code")
	redeem.Activated:Connect(function()
		o.onRedeem()
	end)
	return box
end

-- One line under the bar: the answer to the last try when there is one, else where new codes are posted.
local function note(parent: Instance, o: Opts, width: number)
	local line = frame("Note", parent)
	line.LayoutOrder = 2
	local answer = o.answer
	local got = if answer and answer.ok then CodesPage.goodWords(answer.got) else nil
	local pic = o.name + (if got then 26 else 14) -- (codeRewards) what a code gave is the big news of the page
	line.Size = UDim2.fromOffset(width, pic)
	row(line, 8)
	local icon = frame("Pic", line)
	icon.LayoutOrder = 1
	icon.Size = UDim2.fromOffset(pic, pic)
	local say = words("Says", line, o.name)
	say.LayoutOrder = 2
	say.Size = UDim2.fromOffset(width - pic - 8, pic)
	if answer then
		if answer.ok then
			Icons.draw(answer.icon or "Gift", icon)
			say.Text = got or "Yours!"
			if got then
				Kit.shrinkToFit(say, o.name + 4) -- a long name keeps to the line
			end
			say.TextColor3 = GOOD
		else
			local why = answer.why
			local known: Why? = if why then WHY[why] else nil
			Icons.draw(if known then known.icon else "Lock", icon, true)
			say.Text = CodesPage.badWords(why)
			say.TextColor3 = BAD
		end
	else
		Icons.draw("TownPinCodes", icon)
		say.Text = CodesPage.HINT
		say.FontFace = Kit.BODY_FACE
		say.TextColor3 = Kit.INK_SOFT
	end
end

-- One used code: its reward's picture on a pink tile with a tick in the corner, the code under it.
local function tile(
	parent: Instance,
	used: Used,
	index: number,
	w: number,
	short: boolean,
	name: number
)
	local cell = frame(`Used{index}`, parent)
	cell.LayoutOrder = index
	local face = frame("Face", cell)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = TILE_FILL
	local faceH = w - (if short then 22 else 26)
	face.Size = UDim2.fromOffset(w, faceH)
	Kit.corner(face, UDim.new(0, 14))
	local pic = frame("Pic", face)
	local picSize = math.floor(faceH * 0.72)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromOffset(picSize, picSize)
	Icons.draw(used.icon, pic)
	local tick = frame("Tick", face)
	local tickSize = if short then 22 else 26
	tick.AnchorPoint = Vector2.new(1, 0)
	tick.Position = UDim2.new(1, -3, 0, 3)
	tick.Size = UDim2.fromOffset(tickSize, tickSize)
	Icons.draw("Check", tick)
	local code = words("Code", cell, name - 2)
	code.TextXAlignment = Enum.TextXAlignment.Center
	code.Position = UDim2.fromOffset(0, faceH + 2)
	code.Size = UDim2.fromOffset(w, (if short then 22 else 26) - 2)
	code.Text = used.code
	Kit.shrinkToFit(code, name - 2)
end

-- (codeRewards, issue 4617) One used code as a wide card: its reward's own picture, how many of what it gave in big
-- words ("x3 Bubble Crate"), the code under them and a tick. A code gone from the list shows its code alone.
local function card(parent: Instance, used: Used, index: number, w: number, h: number, name: number)
	local face = frame(`Used{index}`, parent)
	face.LayoutOrder = index
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = TILE_FILL
	Kit.corner(face, UDim.new(0, 14))
	-- the smallest phones: a smaller picture, so the longest name and code still show whole
	local tight = w < 380
	local side = if tight then 48 else h - 12
	local pic = frame("Pic", face)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, 8, 0.5, 0)
	pic.Size = UDim2.fromOffset(side, side)
	Icons.draw(used.icon, pic)
	local tick = frame("Tick", face)
	tick.AnchorPoint = Vector2.new(1, 0)
	tick.Position = UDim2.new(1, -5, 0, 5)
	tick.Size = UDim2.fromOffset(26, 26)
	Icons.draw("Check", tick)
	local left = side + (if tight then 14 else 18)
	local room = w - left - (if tight then 6 else 8) -- the code may run under the tick, the reward's words stop before it
	local top, bottom = name + 10, name + 4
	local what = used.name
	local y = math.floor((h - (if what then top + bottom else bottom)) / 2)
	if what then
		local said = words("Reward", face, name + 2)
		said.Position = UDim2.fromOffset(left, y)
		said.Size = UDim2.fromOffset(room - 28, top)
		said.Text = if used.amount then `{used.amount} {what}` else what
		Kit.shrinkToFit(said, name + 2)
		y += top
	end
	local code = words("Code", face, name - 2)
	code.Position = UDim2.fromOffset(left, y)
	code.Size = UDim2.fromOffset(room, bottom)
	code.Text = used.code
	Kit.shrinkToFit(code, name - 2)
end

-- No code used yet: one calm picture and a line, so the page is not an empty field.
local function none(parent: Instance, o: Opts, width: number)
	local block = frame("None", parent)
	block.LayoutOrder = 3
	local pic = if o.short then 64 else 88
	block.Size = UDim2.fromOffset(width, pic)
	local layout = row(block, 12)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local face = frame("Face", block)
	face.LayoutOrder = 1
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = TILE_FILL
	face.Size = UDim2.fromOffset(pic, pic)
	Kit.corner(face, UDim.new(0, 14))
	local gift = frame("Pic", face)
	gift.AnchorPoint = Vector2.new(0.5, 0.5)
	gift.Position = UDim2.fromScale(0.5, 0.5)
	gift.Size = UDim2.fromOffset(math.floor(pic * 0.72), math.floor(pic * 0.72))
	Icons.draw("Gift", gift)
	local say = words("Says", block, o.name)
	say.LayoutOrder = 2
	say.AutomaticSize = Enum.AutomaticSize.X
	say.Size = UDim2.fromOffset(0, pic)
	say.Text = CodesPage.EMPTY
end

local function shake(box: TextBox)
	if Comfort.reducedMotion() then
		return
	end
	task.spawn(function()
		local start = box.Position
		for _, dx in { 8, -8, 6, -6, 0 } do
			box.Position = start + UDim2.fromOffset(dx, 0)
			task.wait(0.04)
		end
		box.Position = start
	end)
end

-- (shopPage, issue 4752) How tall the page's rows stand, for the section they are in: the same rows as `draw` below.
function CodesPage.height(o: Opts): number
	local gap = if o.short then 8 else 12
	local answer = o.answer
	local got = answer ~= nil and answer.ok and CodesPage.goodWords(answer.got) ~= nil
	local high = o.tap + gap + o.name + (if got then 26 else 14) + gap
	if #o.used == 0 then
		return high + (if o.short then 64 else 88)
	end
	if LiveFlags.isOn(CodesPage.WHY_FLAG) then
		high += o.name + 8 + gap
	end
	local perRow, rowH = CodesPage.tiles(o.width, o.short, gap)
	for _, used in o.used do
		if used.name ~= nil then
			perRow, rowH = 2, if o.short then 72 else 92
			break
		end
	end
	local rows = math.ceil(#o.used / perRow)
	return high + rows * rowH + (rows - 1) * gap
end

-- Draws the page into `page` (the Shop's scrolling page, which already lists its children top to bottom).
function CodesPage.draw(page: GuiObject, o: Opts)
	local gap = if o.short then 8 else 12
	local width = o.width
	local holder = frame("CodesPage", page)
	holder.LayoutOrder = 1
	holder.Size = UDim2.fromOffset(width, 0)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, gap)
	stack.Parent = holder
	local box = bar(holder, o, width, gap)
	note(holder, o, width)
	local answer = o.answer
	if answer and not answer.ok then
		shake(box)
	end
	if #o.used == 0 then
		none(holder, o, width)
		if not o.section then
			RoomFill.spread(page, holder) -- (roomFill, issue 3646) the rows spread over the page, no blank band under them
		end
		return
	end
	if LiveFlags.isOn(CodesPage.WHY_FLAG) then
		-- (codeWhy) a heading over the used tiles, so a child knows these are the codes they already used
		local head = frame("Mine", holder)
		head.LayoutOrder = 3
		local pic = o.name + 8
		head.Size = UDim2.fromOffset(width, pic)
		row(head, 8)
		local tick = frame("Pic", head)
		tick.LayoutOrder = 1
		tick.Size = UDim2.fromOffset(pic, pic)
		Icons.draw("Check", tick)
		local say = words("Says", head, o.name)
		say.LayoutOrder = 2
		say.Size = UDim2.fromOffset(width - pic - 8, pic)
		say.Text = CodesPage.MINE
	end
	local shelf = frame("Used", holder)
	shelf.LayoutOrder = 4
	shelf.Size = UDim2.fromOffset(width, 0)
	shelf.AutomaticSize = Enum.AutomaticSize.Y
	local perRow, w = CodesPage.tiles(width, o.short, gap)
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	local named = false -- (codeRewards) the server says what the codes gave: wide cards with the words beside the picture
	for _, used in o.used do
		named = named or used.name ~= nil
	end
	local cardH = if o.short then 72 else 92
	if named then
		perRow = 2
		w = math.floor((width - gap) / 2)
	end
	-- a tile: the face (w less the code line) and the code line under it
	grid.CellSize = UDim2.fromOffset(w, if named then cardH else w)
	grid.CellPadding = UDim2.fromOffset(gap, gap)
	grid.FillDirectionMaxCells = perRow
	grid.Parent = shelf
	for index, used in o.used do
		if named then
			card(shelf, used, index, w, cardH, o.name)
		else
			tile(shelf, used, index, w, o.short, o.name)
		end
	end
	if not o.section then
		RoomFill.spread(page, holder)
	end
end

return CodesPage
