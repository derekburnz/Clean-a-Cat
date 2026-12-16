--!strict
-- BoardReadView: the readable What's new board (BoardReadViewRules, switch boardRead, issue 3315), drawn for
-- UI/BoardView while the switch is on.
--   face  the board's screen in the world: the title, three rows at most (picture and date at the left, a big
--         headline and one sentence beside them, an event's small square pictures under its sentence) and one foot
--         line. Laid out by hand on a FACE_W by FACE_H design sheet (the screen is 5.4 by 5 studs at 90 px a stud,
--         less BoardController's padding) and scaled to the room given, so the headline stands 0.38 studs tall
--         where the old caption stood 0.15.
--   list  the Look window's rows, added to a parent that has a column layout: a card an update with its longer
--         words and bigger pictures, then "Small fixes" as plain rows. Heights are measured, never grown by
--         AutomaticSize (a wrapped label in a window that scales to fit can flip between two scales).
-- The board is not under the PlayerGui, so WarmTheme never reaches it: the ink here is the warm berry brown itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardReadViewRules = require(Shared:WaitForChild("BoardReadViewRules"))
local BoardRules = require(Shared:WaitForChild("BoardRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local BoardReadView = {}

BoardReadView.FACE_W = 486
BoardReadView.FACE_H = 434

local INK = Color3.fromHex("662E37")
local INK_SOFT = Color3.fromHex("8A545E")
local PAPER = Color3.fromHex("FFF6D6")
local TILE = Color3.fromHex("FFFFFF")
local NEW_RED = Color3.fromHex("E83A3A")
local BODY = Enum.Font.Nunito -- the measure's font; the labels draw Kit.BODY_FACE (Nunito bold)
local SLACK = 1.2 -- a device draws words a little wider than the measure

local SIDE = 12
local TITLE_H = 40
local FOOT_H = 28
local ROW_H = 100
local EVENT_H = 150
local ROW_GAP = 6
local ICON = 60
local TEXT_X = 84
local HEAD_LEAST = 26

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number, text: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = INK
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Text = text
	label.Parent = parent
	return label
end

local function body(name: string, parent: Instance, size: number, text: string): TextLabel
	local label = words(name, parent, size, text)
	label.FontFace = Kit.BODY_FACE
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	return label
end

-- The largest size from `size` down to `least` at which `text` keeps to one line of `room` px.
local function oneLine(
	text: string,
	font: Enum.Font,
	size: number,
	least: number,
	room: number
): number
	local wide = TextService:GetTextSize(text, size, font, Vector2.new(10000, 1000)).X * SLACK
	if wide <= room or wide <= 0 then
		return size
	end
	return math.max(least, math.floor(size * room / wide))
end

-- The largest size from `size` down to `least` at which wrapped `text` keeps to `room` px across and `high` down.
local function wrapped(
	text: string,
	size: number,
	least: number,
	room: number,
	high: number
): number
	local at = size
	while at > least do
		if TextService:GetTextSize(text, at, BODY, Vector2.new(room / SLACK, 10000)).Y <= high then
			break
		end
		at -= 1
	end
	return at
end

local function tall(text: string, size: number, room: number): number
	return math.ceil(TextService:GetTextSize(text, size, BODY, Vector2.new(room / SLACK, 10000)).Y)
		+ 2
end

local function picture(
	name: string,
	parent: Instance,
	icon: string,
	size: number,
	fill: Color3
): Frame
	local pic = frame(name, parent)
	pic.Size = UDim2.fromOffset(size, size)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = fill
	Kit.corner(pic, UDim.new(0, math.floor(size * 0.18)))
	local inner = frame("Icon", pic)
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.86, 0.86)
	Icons.draw(icon, inner)
	return pic
end

local function newTag(pic: Frame, size: number)
	local tag = frame("New", pic)
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, 6, 0, -6)
	tag.Size = UDim2.fromOffset(size * 3, size + 6)
	tag.BackgroundTransparency = 0
	tag.BackgroundColor3 = NEW_RED
	tag.ZIndex = 3
	Kit.corner(tag, UDim.new(0, 8))
	local text = words("Text", tag, size, BoardRules.NEW_TAG)
	text.Size = UDim2.fromScale(1, 1)
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.TextColor3 = Kit.WHITE
	text.ZIndex = 3
end

-- An event's small square pictures in a row, `size` px each, at `x`, `y` of `parent`.
local function squares(parent: Instance, pics: { string }, size: number, x: number, y: number)
	for index, pic in pics do
		local square = picture(`Pic{index}`, parent, pic, size, TILE)
		square.Position = UDim2.fromOffset(x + (index - 1) * (size + 6), y)
	end
end

-- Draws the board's face into `parent`, whose GuiObject children the caller has cleared.
function BoardReadView.face(parent: GuiObject, face: BoardReadViewRules.Face)
	local sheet = frame("Face", parent)
	sheet.AnchorPoint = Vector2.new(0.5, 0)
	sheet.Position = UDim2.fromScale(0.5, 0)
	sheet.Size = UDim2.fromOffset(BoardReadView.FACE_W, BoardReadView.FACE_H)
	local room = parent.AbsoluteSize
	local pad = parent:FindFirstChildOfClass("UIPadding") :: UIPadding?
	local high = room.Y - (if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0)
	if room.X > 0 and high > 0 then
		local scale = Instance.new("UIScale")
		scale.Scale = math.min(room.X / BoardReadView.FACE_W, high / BoardReadView.FACE_H)
		scale.Parent = sheet
	end
	local wide = BoardReadView.FACE_W - 2 * SIDE
	local title = words("NewsTitle", sheet, 32, BoardRules.NEWS_TITLE)
	title.Position = UDim2.fromOffset(SIDE, 0)
	title.Size = UDim2.fromOffset(wide, TITLE_H)
	title.TextXAlignment = Enum.TextXAlignment.Center
	if #face.rows == 0 then
		local star = picture("Empty", sheet, "Star", 140, PAPER)
		star.AnchorPoint = Vector2.new(0.5, 0)
		star.Position = UDim2.new(0.5, 0, 0, TITLE_H + 60)
	end
	-- one headline size for the rows, the size the longest headline needs to keep to its line but never under
	-- HEAD_LEAST; only a headline too long for that is drawn smaller than the others
	local textWide = wide - TEXT_X - 10
	local headSize = 34
	for _, entry in face.rows do
		headSize = math.min(headSize, oneLine(entry.name, Kit.FONT, 34, HEAD_LEAST, textWide))
	end
	local y = TITLE_H + 4
	for index, entry in face.rows do
		local event = entry.event and #entry.pics > 0
		local height = if event then EVENT_H else ROW_H
		local row = frame(`Row{index}`, sheet)
		row.Position = UDim2.fromOffset(SIDE, y)
		row.Size = UDim2.fromOffset(wide, height)
		row.BackgroundTransparency = 0
		row.BackgroundColor3 = PAPER
		Kit.corner(row, UDim.new(0, 14))
		local pic = picture("Pic", row, entry.icon, ICON, TILE)
		pic.Position = UDim2.fromOffset(10, 8)
		if entry.fresh then
			newTag(pic, 16)
		end
		local when = words("Date", row, 20, entry.date)
		when.Position = UDim2.fromOffset(0, 8 + ICON + 2)
		when.Size = UDim2.fromOffset(TEXT_X - 4, 24)
		when.TextXAlignment = Enum.TextXAlignment.Center
		when.TextColor3 = INK_SOFT
		local head =
			words("Name", row, oneLine(entry.name, Kit.FONT, headSize, 16, textWide), entry.name)
		head.Position = UDim2.fromOffset(TEXT_X, 6)
		head.Size = UDim2.fromOffset(textWide, 38)
		local line = entry.line
		if line then
			-- two lines at most beside the picture
			local say = body("Line", row, wrapped(line, 22, 16, textWide, 50), line)
			say.Position = UDim2.fromOffset(TEXT_X, 46)
			say.Size = UDim2.fromOffset(textWide, 50)
		end
		if event then
			squares(row, entry.pics, 44, TEXT_X, if line then 98 else 54)
		end
		y += height + ROW_GAP
	end
	local foot = face.foot
	if foot then
		local say = words("Foot", sheet, oneLine(foot, BODY, 21, 15, wide), foot)
		say.FontFace = Kit.BODY_FACE
		say.TextColor3 = INK_SOFT
		say.TextXAlignment = Enum.TextXAlignment.Center
		say.Position = UDim2.fromOffset(SIDE, BoardReadView.FACE_H - FOOT_H)
		say.Size = UDim2.fromOffset(wide, FOOT_H)
	end
end

-- Adds the Look window's rows to `parent` (a column layout by LayoutOrder, `width` design px across), from
-- LayoutOrder `order` on. Returns the next free LayoutOrder.
function BoardReadView.list(
	parent: GuiObject,
	window: BoardReadViewRules.Window,
	width: number,
	order: number,
	short: boolean
): number
	-- a short screen draws the window at a smaller scale, so its words are set larger to stay readable
	local headSize = if short then 28 else 26
	local bodySize = if short then 21 else 19
	local icon = if short then 60 else 64
	local square = if short then 50 else 56
	local textX = icon + 22
	local dateWide = 92
	if #window.main + #window.small == 0 then
		local empty = picture("Empty", parent, "Star", icon * 2, PAPER)
		empty.LayoutOrder = order
		return order + 1
	end
	local top = frame("Top", parent) -- a little air under the window's band
	top.LayoutOrder = order
	top.Size = UDim2.fromOffset(width, 2)
	order += 1
	for index, entry in window.main do
		local textWide = width - textX - 12
		local say = entry.more
		local sayHigh = if say then tall(say, bodySize, textWide) else 0
		local picsHigh = if #entry.pics > 0 then square + 8 else 0
		local card = frame(`Card{index}`, parent)
		card.LayoutOrder = order
		order += 1
		card.Size = UDim2.fromOffset(
			width,
			math.max(icon + 20, 10 + headSize + 8 + sayHigh + picsHigh + 10)
		)
		card.BackgroundTransparency = 0
		card.BackgroundColor3 = PAPER
		Kit.corner(card, UDim.new(0, 14))
		local pic = picture("Pic", card, entry.icon, icon, TILE)
		pic.Position = UDim2.fromOffset(10, 10)
		if entry.fresh then
			newTag(pic, 14)
		end
		local headWide = textWide - dateWide - 6
		local head =
			words("Name", card, oneLine(entry.name, Kit.FONT, headSize, 16, headWide), entry.name)
		head.Position = UDim2.fromOffset(textX, 8)
		head.Size = UDim2.fromOffset(headWide, headSize + 6)
		local when = words("Date", card, bodySize, entry.date)
		when.FontFace = Kit.BODY_FACE
		when.TextColor3 = INK_SOFT
		when.TextXAlignment = Enum.TextXAlignment.Right
		when.Position = UDim2.fromOffset(width - 12 - dateWide, 8)
		when.Size = UDim2.fromOffset(dateWide, headSize + 6)
		if say then
			local more = body("More", card, bodySize, say)
			more.Position = UDim2.fromOffset(textX, 10 + headSize + 8)
			more.Size = UDim2.fromOffset(textWide, sayHigh)
		end
		if #entry.pics > 0 then
			squares(card, entry.pics, square, textX, 10 + headSize + 8 + sayHigh + 4)
		end
	end
	if #window.small > 0 then
		local title = words("SmallTitle", parent, headSize, BoardReadViewRules.SMALL_TITLE)
		title.LayoutOrder = order
		order += 1
		title.Size = UDim2.fromOffset(width, headSize + 12)
		title.TextXAlignment = Enum.TextXAlignment.Center
	end
	local smallIcon = if short then 32 else 38
	for index, entry in window.small do
		local textWide = width - smallIcon - 22 - 12
		local say = entry.more
		local sayHigh = if say then tall(say, bodySize, textWide) else 0
		local row = frame(`Small{index}`, parent)
		row.LayoutOrder = order
		order += 1
		row.Size = UDim2.fromOffset(width, math.max(smallIcon + 8, 4 + bodySize + 8 + sayHigh + 4))
		local pic = picture("Pic", row, entry.icon, smallIcon, PAPER)
		pic.Position = UDim2.fromOffset(10, 4)
		local headWide = textWide - dateWide - 6
		local head = words(
			"Name",
			row,
			oneLine(entry.name, Kit.FONT, bodySize + 2, 15, headWide),
			entry.name
		)
		head.Position = UDim2.fromOffset(smallIcon + 22, 2)
		head.Size = UDim2.fromOffset(headWide, bodySize + 8)
		local when = words("Date", row, bodySize, entry.date)
		when.FontFace = Kit.BODY_FACE
		when.TextColor3 = INK_SOFT
		when.TextXAlignment = Enum.TextXAlignment.Right
		when.Position = UDim2.fromOffset(width - 12 - dateWide, 2)
		when.Size = UDim2.fromOffset(dateWide, bodySize + 8)
		if say then
			local more = body("More", row, bodySize, say)
			more.Position = UDim2.fromOffset(smallIcon + 22, 4 + bodySize + 8)
			more.Size = UDim2.fromOffset(textWide, sayHigh)
		end
	end
	return order
end

return BoardReadView
