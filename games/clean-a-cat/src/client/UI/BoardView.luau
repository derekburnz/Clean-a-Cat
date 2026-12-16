--!strict
-- BoardView: the street board's two halves (BoardRules, switch streetBoard, issue 1767), drawn the same on the board's
-- screen in the world (BoardController) and in its window (BoardWindow), so a child knows them as one thing.
--   top     "What's new": each update is one picture, its short name and its date in digits; the newest has a "New"
--           tag while it is fresh. With no updates, the star and the title alone.
--   middle  (boardNext) a calendar picture, "New on Sat" and a small peek picture; no countdown.
--   bottom  "Thank you for your ideas!": each shipped idea is one picture and its short name. Hidden with none.
-- Pictures are our own icon names; one the device does not know is skipped.
-- (issue 3315, switch boardRead) While that switch is on the updates are drawn by UI/BoardReadView in place of the
-- tiles: on the board three big text rows with dates and a foot line, in the window (`list` given) a card an update
-- with its longer words; the next line and the ideas stay as they are in the window.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardReadViewRules = require(Shared:WaitForChild("BoardReadViewRules"))
local BoardRules = require(Shared:WaitForChild("BoardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BoardReadView = require(script.Parent:WaitForChild("BoardReadView"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local BoardView = {}

local NEW_RED = Color3.fromHex("E83A3A")
local PAPER = Color3.fromHex("FFF6D6")

local function known(icon: string): boolean
	return (Icons.IMAGES :: any)[icon] ~= nil
end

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
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.TextWrapped = true
	label.Text = text
	label.Parent = parent
	return label
end

local function row(parent: Instance, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

-- One tile: the picture on a paper square, the name under it, then the date when given.
local function tile(
	parent: Instance,
	order: number,
	size: number,
	icon: string,
	name: string,
	date: string?,
	fresh: boolean
)
	local t = frame(`Tile{order}`, parent)
	t.LayoutOrder = order
	local text = math.max(14, math.floor(size * 0.2))
	t.Size = UDim2.fromOffset(math.floor(size * 1.3), size + text * (if date then 3 else 2) + 8)
	local pic = frame("Pic", t)
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.fromScale(0.5, 0)
	pic.Size = UDim2.fromOffset(size, size)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = PAPER
	Kit.corner(pic, UDim.new(0, math.floor(size * 0.18)))
	Kit.stroke(pic, 3)
	local inner = frame("Icon", pic)
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.86, 0.86)
	Icons.draw(icon, inner)
	local label = words("Name", t, text, name)
	label.Position = UDim2.fromOffset(0, size + 4)
	label.Size = UDim2.new(1, 0, 0, text * 2)
	if date then
		local when = words("Date", t, text, BoardRules.dateText(date))
		when.TextColor3 = Kit.INK_SOFT
		when.Position = UDim2.fromOffset(0, size + 4 + text * 2)
		when.Size = UDim2.new(1, 0, 0, text)
	end
	if fresh then
		local tag = frame("New", pic)
		tag.AnchorPoint = Vector2.new(1, 0)
		tag.Position = UDim2.new(1, 8, 0, -8)
		tag.Size = UDim2.fromOffset(text * 3, text + 8)
		tag.BackgroundTransparency = 0
		tag.BackgroundColor3 = NEW_RED
		tag.ZIndex = 3
		Kit.corner(tag, UDim.new(0, 8))
		local tagText = Kit.outlined("Text", tag)
		tagText.Size = UDim2.fromScale(1, 1)
		tagText.TextSize = text
		tagText.ZIndex = 3
		tagText.Text = BoardRules.NEW_TAG
	end
end

-- Draws `board` into `parent` (any size): `news` and `ideas` are how many to show at most, `pic` a tile's picture
-- size, `now` Unix seconds. `list` (the window only): the design px its rows have across and whether the screen
-- is short.
function BoardView.draw(
	parent: GuiObject,
	board: BoardRules.Board,
	news: number,
	ideas: number,
	pic: number,
	now: number,
	list: { width: number, short: boolean }?
)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") or child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	local read = LiveFlags.isOn(BoardReadViewRules.FLAG)
	local nextLine = if LiveFlags.isOn(BoardRules.NEXT_FLAG)
		then BoardRules.nextLine(board.next, now)
		else nil
	if read and list == nil then
		BoardReadView.face(parent, BoardReadViewRules.face(board, now, known, nextLine))
		return
	end
	local column = Instance.new("UIListLayout")
	column.SortOrder = Enum.SortOrder.LayoutOrder
	column.HorizontalAlignment = Enum.HorizontalAlignment.Center
	column.Padding = UDim.new(0, math.floor(pic * 0.12))
	column.Parent = parent
	local title = math.max(18, math.floor(pic * 0.3))
	local after = 20 -- the LayoutOrder after the news
	if read and list then
		-- the window's band already says "What's new"
		after = BoardReadView.list(
			parent,
			BoardReadViewRules.window(board, now, known),
			list.width,
			1,
			list.short
		)
	end
	local shownNews = BoardRules.shown(board.news, news, known)
	local perNews = math.min(news, 4)
	local newsLines = if read then 0 else math.max(1, math.ceil(#shownNews / perNews))
	if not read then
		local top = words("NewsTitle", parent, title, BoardRules.NEWS_TITLE)
		top.LayoutOrder = 1
		top.Size = UDim2.new(1, 0, 0, title + 6)
	end
	for line = 1, newsLines do
		local newsRow = frame(`News{line}`, parent)
		newsRow.LayoutOrder = 1 + line
		newsRow.Size = UDim2.new(1, 0, 0, pic + math.max(14, math.floor(pic * 0.2)) * 3 + 12)
		row(newsRow, math.floor(pic * 0.25))
		if #shownNews == 0 then
			tile(newsRow, 1, pic, "Star", "Clean a Cat", nil, false)
		end
		for index = (line - 1) * perNews + 1, math.min(line * perNews, #shownNews) do
			local entry = shownNews[index]
			tile(
				newsRow,
				index,
				pic,
				entry.icon,
				entry.name,
				entry.date,
				index == 1 and BoardRules.isNew(entry.date, now)
			)
		end
	end
	local peek = board.next
	if nextLine and peek and known(peek.icon) then
		local line = frame("Next", parent)
		line.LayoutOrder = after
		line.Size = UDim2.new(1, 0, 0, title + 12)
		row(line, 8)
		local calendar = frame("Calendar", line)
		calendar.LayoutOrder = 1
		calendar.Size = UDim2.fromOffset(title + 8, title + 8)
		Icons.draw("Calendar", calendar)
		local say = words("Says", line, title, nextLine)
		say.LayoutOrder = 2
		say.AutomaticSize = Enum.AutomaticSize.X
		say.Size = UDim2.fromOffset(0, title + 8)
		say.TextWrapped = false
		local sneak = frame("Peek", line)
		sneak.LayoutOrder = 3
		sneak.Size = UDim2.fromOffset(title + 8, title + 8)
		Icons.draw(peek.icon, sneak)
	end
	local shownIdeas = BoardRules.shown(board.ideas, ideas, known)
	if #shownIdeas > 0 then
		local thanks = words("IdeasTitle", parent, title, BoardRules.IDEAS_TITLE)
		thanks.LayoutOrder = after + 1
		thanks.Size = UDim2.new(1, 0, 0, title + 6)
		local small = math.floor(pic * 0.75)
		local perLine = math.min(ideas, if ideas > 6 then 4 else 3)
		for line = 1, math.ceil(#shownIdeas / perLine) do
			local ideasRow = frame(`Ideas{line}`, parent)
			ideasRow.LayoutOrder = after + 1 + line
			ideasRow.Size =
				UDim2.new(1, 0, 0, small + math.max(14, math.floor(small * 0.2)) * 2 + 10)
			row(ideasRow, math.floor(small * 0.2))
			for index = (line - 1) * perLine + 1, math.min(line * perLine, #shownIdeas) do
				local entry = shownIdeas[index]
				tile(ideasRow, index, small, entry.icon, entry.name, nil, false)
			end
		end
	end
end

-- The board from the attribute's JSON, or an empty one.
function BoardView.decode(raw: unknown, decode: (text: string) -> unknown): BoardRules.Board
	if type(raw) ~= "string" then
		return BoardRules.clean(nil)
	end
	local ok, value = pcall(decode, raw)
	return BoardRules.clean(if ok then value else nil)
end

return BoardView
