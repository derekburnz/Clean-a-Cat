--!strict
-- BoardScreen: one town leaderboard's face (issue 2322, switch townBoards; LeaderboardRules.screen). Derek,
-- 2026-12-08: "the leaderboards are not clear at all as to what they're for". Drawn the Catch a Cat Cafe way on the
-- board's 7 x 8.6 stud Screen (350 x 430 px at 50 px a stud):
--   header  the board's own picture (the one its crest shows), a big title in words ("Top Washers") and one short
--           line a child can read for the tab shown ("Most cats washed this week")
--   tabs    two pills, a star and "All time", a calendar and "This week"; the one shown is gold
--   rows    rank (a crown for the top 3), face, name, the number and the board's small unit picture
--   foot    the player's own face, "You: 48th" and their number, always there
-- LeaderboardController puts it in each board's SurfaceGui; the UI gate draws it in a plain frame. Display only:
-- a tab tap only changes what this device shows.
--
--   BoardScreen.SIZE                       the screen in px
--   BoardScreen.draw(paper, screen, opts)  fills `paper` (any Frame of SIZE); opts.faceOf(name) gives an avatar
--                                          picture for a name (nil: a paw), opts.pickTab(period) hears a tab tap
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local BoardScreen = {}

BoardScreen.SIZE = Vector2.new(350, 430)

local PAPER = Color3.fromHex("FFFDF5")
local GOLD = Color3.fromHex("F5C542")
local TAB_ON = Color3.fromHex("FFE7A3")
local TAB_OFF = Color3.fromHex("F3EDE0")
local TAB_RING = Color3.fromHex("D9D2C3")
local STRIPE = Color3.fromHex("EDE4D3")
local MEDALS = { Color3.fromHex("F5C542"), Color3.fromHex("C9D1DB"), Color3.fromHex("E2B07F") }
local FACE_FILL = Color3.fromHex("E8F7FF")

local PAD = 12
local PICTURE = 64
local TITLE = 30
local LINE = 19
local TAB_Y = 82
local TAB_H = 44
local LIST_Y = 132
local FOOT = 48
local ROW = 25
local ROW_TEXT = 21
local FACE = 22
local UNIT = 20

export type Options = {
	faceOf: ((name: string) -> string?)?,
	pickTab: ((period: string) -> ())?,
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function label(name: string, parent: Instance, size: number, body: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	if body then
		l.FontFace = Kit.BODY_FACE
		l.TextColor3 = Kit.INK_SOFT
	else
		l.Font = Kit.FONT
		l.TextColor3 = Kit.INK
	end
	l.TextSize = size
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

-- A one-line label that shrinks to fit its box, down to MIN_TEXT, then ends with "...". Kit.shrinkToFit takes the
-- screen's scale, which a world screen does not have, so the board keeps its own sizes.
local MIN_TEXT = 14
local function shrink(l: TextLabel, size: number)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = MIN_TEXT
	limit.MaxTextSize = size
	limit.Parent = l
	l.TextSize = size
	l.TextScaled = true
	l.TextWrapped = false
	l.TextTruncate = Enum.TextTruncate.AtEnd
end

local function picture(
	name: string,
	parent: Instance,
	icon: string,
	size: number,
	x: number,
	y: number
): Frame
	local holder = frame(name, parent)
	holder.Size = UDim2.fromOffset(size, size)
	holder.Position = UDim2.fromOffset(x, y)
	Icons.draw(icon, holder)
	return holder
end

-- A round face: the avatar picture when there is one, else a paw on a pale round.
local function face(parent: Instance, image: string?, size: number, x: number, y: number)
	local round = frame("Face", parent)
	round.BackgroundTransparency = 0
	round.BackgroundColor3 = FACE_FILL
	round.Size = UDim2.fromOffset(size, size)
	round.Position = UDim2.fromOffset(x, y)
	Kit.corner(round, UDim.new(0.5, 0))
	if image then
		local pic = Instance.new("ImageLabel")
		pic.Name = "Icon"
		pic.BackgroundTransparency = 1
		pic.Size = UDim2.fromScale(1, 1)
		pic.Image = image
		pic.Parent = round
		Kit.corner(pic, UDim.new(0.5, 0))
	else
		local inner = frame("Paw", round)
		inner.AnchorPoint = Vector2.new(0.5, 0.5)
		inner.Position = UDim2.fromScale(0.5, 0.5)
		inner.Size = UDim2.fromScale(0.72, 0.72)
		Icons.draw("Paw", inner)
	end
end

local function header(paper: Frame, screen: LeaderboardRules.Screen)
	local width = BoardScreen.SIZE.X
	picture("Picture", paper, screen.picture, PICTURE, PAD, 8)
	local textX = PAD + PICTURE + 10
	local title = label("Title", paper, TITLE)
	title.Position = UDim2.fromOffset(textX, 8)
	title.Size = UDim2.fromOffset(width - textX - PAD, TITLE + 6)
	title.Text = screen.title
	shrink(title, TITLE)
	local line = label("Line", paper, LINE, true)
	line.Position = UDim2.fromOffset(textX, 8 + TITLE + 8)
	line.Size = UDim2.fromOffset(width - textX - PAD, LINE + 8)
	line.Text = screen.line
	shrink(line, LINE)
end

local function tabs(paper: Frame, screen: LeaderboardRules.Screen, opts: Options)
	local count = #screen.tabs
	local gap = 10
	local tabW = math.floor((BoardScreen.SIZE.X - 2 * PAD - (count - 1) * gap) / math.max(count, 1))
	for i, tab in screen.tabs do
		local button = Instance.new("TextButton")
		button.Name = `Tab_{tab.period}`
		button.Text = ""
		button.AutoButtonColor = true
		button.BackgroundColor3 = if tab.on then TAB_ON else TAB_OFF
		button.Size = UDim2.fromOffset(tabW, TAB_H)
		button.Position = UDim2.fromOffset(PAD + (i - 1) * (tabW + gap), TAB_Y)
		button:SetAttribute("Says", tab.word)
		button.Parent = paper
		Kit.corner(button, UDim.new(0.5, 0))
		local ring = Kit.stroke(button, if tab.on then 4 else 2)
		ring.Name = "Ring"
		ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ring.Color = if tab.on then GOLD else TAB_RING
		local icon = picture("Pic", button, tab.icon, TAB_H - 12, 10, 6)
		icon.Active = false
		local word = label("Word", button, 19)
		word.Position = UDim2.fromOffset(TAB_H + 4, 0)
		word.Size = UDim2.new(1, -(TAB_H + 10), 1, 0)
		word.Text = tab.word
		shrink(word, 19)
		local pick = opts.pickTab
		local period = tab.period
		button.Activated:Connect(function()
			if pick then
				pick(period)
			end
		end)
	end
end

local function rows(paper: Frame, screen: LeaderboardRules.Screen, opts: Options)
	local width = BoardScreen.SIZE.X
	local list = frame("List", paper)
	list.Position = UDim2.fromOffset(0, LIST_Y)
	list.Size = UDim2.fromOffset(width, BoardScreen.SIZE.Y - LIST_Y - FOOT)
	if screen.empty then
		local empty = label("Empty", list, ROW_TEXT + 2)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		empty.Size = UDim2.fromScale(1, 1)
		empty.Text = LeaderboardRules.EMPTY_WORDS
		return
	end
	local faceOf = opts.faceOf
	for i, row in screen.rows do
		local line = frame(`Row{i}`, list)
		line.BackgroundTransparency = if MEDALS[i] then 0.45 elseif i % 2 == 0 then 1 else 0.6
		line.BackgroundColor3 = MEDALS[i] or STRIPE
		line.Size = UDim2.fromOffset(width - 2 * 6, ROW - 1)
		line.Position = UDim2.fromOffset(6, (i - 1) * ROW)
		Kit.corner(line, UDim.new(0, 8))
		if row.crown then
			picture("Crown", line, "Crown", ROW - 3, 8, 1)
		else
			local place = label("Place", line, ROW_TEXT)
			place.TextXAlignment = Enum.TextXAlignment.Center
			place.Position = UDim2.fromOffset(4, 0)
			place.Size = UDim2.fromOffset(30, ROW - 1)
			place.Text = tostring(row.place)
		end
		face(
			line,
			if faceOf then faceOf(row.name) else nil,
			FACE,
			38,
			math.floor((ROW - 1 - FACE) / 2)
		)
		local name = label("Name", line, ROW_TEXT)
		name.Position = UDim2.fromOffset(38 + FACE + 6, 0)
		name.Size = UDim2.new(1, -(38 + FACE + 6 + 104), 1, 0)
		name.Text = row.name
		shrink(name, ROW_TEXT)
		local score = label("Score", line, ROW_TEXT)
		score.TextXAlignment = Enum.TextXAlignment.Right
		score.AnchorPoint = Vector2.new(1, 0)
		score.Position = UDim2.new(1, -(UNIT + 10), 0, 0)
		score.Size = UDim2.fromOffset(80, ROW - 1)
		score.Text = row.score
		local unit = picture("Unit", line, screen.unit, UNIT, 0, math.floor((ROW - 1 - UNIT) / 2))
		unit.AnchorPoint = Vector2.new(1, 0)
		unit.Position = UDim2.new(1, -6, 0, math.floor((ROW - 1 - UNIT) / 2))
	end
end

local function foot(paper: Frame, screen: LeaderboardRules.Screen)
	local bar = frame("Foot", paper)
	bar.BackgroundTransparency = 0.35
	bar.BackgroundColor3 = GOLD
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.fromScale(0, 1)
	bar.Size = UDim2.new(1, 0, 0, FOOT)
	local own = frame("Own", bar)
	own.BackgroundTransparency = 0
	own.BackgroundColor3 = FACE_FILL
	own.Size = UDim2.fromOffset(FOOT - 12, FOOT - 12)
	own.Position = UDim2.fromOffset(PAD, 6)
	Kit.corner(own, UDim.new(0.5, 0))
	Icons.draw("Profile", own) -- this player's own face
	for _, piece in own:GetDescendants() do
		if piece:IsA("ImageLabel") then
			Kit.corner(piece, UDim.new(0.5, 0))
		end
	end
	local place = label("Place", bar, 22)
	place.Position = UDim2.fromOffset(PAD + FOOT - 4, 0)
	place.Size = UDim2.new(0.6, -(PAD + FOOT - 4), 1, 0)
	place.Text = screen.foot
	local score = label("Score", bar, 22)
	score.TextXAlignment = Enum.TextXAlignment.Right
	score.AnchorPoint = Vector2.new(1, 0)
	score.Position = UDim2.new(1, -(UNIT + 10), 0, 0)
	score.Size = UDim2.new(0.4, -(UNIT + 10), 1, 0)
	score.Text = screen.footScore
	if screen.footScore ~= "" then
		local unit = picture("Unit", bar, screen.unit, UNIT, 0, math.floor((FOOT - UNIT) / 2))
		unit.AnchorPoint = Vector2.new(1, 0)
		unit.Position = UDim2.new(1, -6, 0, math.floor((FOOT - UNIT) / 2))
	end
end

function BoardScreen.draw(paper: Frame, screen: LeaderboardRules.Screen, opts: Options)
	for _, child in paper:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	paper.BackgroundColor3 = PAPER
	paper.BackgroundTransparency = 0
	header(paper, screen)
	tabs(paper, screen, opts)
	rows(paper, screen, opts)
	foot(paper, screen)
end

return BoardScreen
