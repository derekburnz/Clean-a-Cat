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
-- (issue 2883, switch boardLook: opts.clean) The clean look, Catch a Cat Cafe's board (Derek, 2026-12-11: "make the
-- leader board look clean like this", "highlight your name if on it"): a dark board, cream row pills, a round rank
-- badge (gold, silver and bronze for 1 to 3, dark below) with a white outlined number, a round avatar face on every
-- row (by the row's user id), the player's own row pale sky with a thick sky ring, and a sky "You: #48" bar at the
-- foot with their own face. The medal badges carry the top 3, so the rows wear no crown in this look.
--
-- (issue 3306, switch boardTidy, needs boardLook) Derek, 2026-12-16, of his own row at the top of Top Collectors:
-- the blue highlight "shows a little bit of overlap into the tab menus" and the numbers "have a little color peaking
-- through side". The own row's 3 px ring was an outline drawn outside a 23 px pill in a 25 px row, so it ran over
-- the tabs' rim above row 1 and over the next row. The badge and the face took their rims from outlines too, which
-- made them 24 and 25 px in that 23 px pill, off the middle of its round end, with the fill showing past the rim.
-- With the switch on a row draws nothing outside its pill: the ring is the pill itself in sky with the pale fill
-- inside it, and a badge or a face is a dark round with the coloured round inside, in the middle of the pill's end.
--
--   BoardScreen.SIZE                       the screen in px
--   BoardScreen.draw(paper, screen, opts)  fills `paper` (any Frame of SIZE); opts.faceOf(name) gives an avatar
--                                          picture for a name (nil: a paw), opts.pickTab(period) hears a tab tap,
--                                          opts.clean picks the clean look, opts.faceOfId(id) a face for a user id
--                                          and opts.myFace the player's own face (clean look only)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))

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
local SCORE = 80 -- a row's number box
-- (issue 3319) A time, "99h 59m", is wider than a count: 71 px at the clean look's 18 px text, 85 with the room a
-- real phone needs. The name then ends where the time's box starts, and a 20 letter name still fits at 14 px.
local SCORE_TIME = 86

export type Options = {
	faceOf: ((name: string) -> string?)?,
	pickTab: ((period: string) -> ())?,
	clean: boolean?,
	faceOfId: ((id: number) -> string)?,
	myFace: string?,
}

-- The clean look's colours and sizes (issue 2883).
local CLEAN = {
	board = Color3.fromHex("2F4B45"), -- a deep green slate, like a chalk board
	boardSoft = Color3.fromHex("3E625A"), -- the tab that is not shown
	cream = Color3.fromHex("F6EFE2"), -- the row pills and the words on the board
	ink = Color3.fromHex("4A2A2F"), -- words on a pill, the face and badge rims
	edge = Color3.fromHex("1E322E"), -- the outline of white words on the board
	plainBadge = Color3.fromHex("5A4740"),
	medals = { Color3.fromHex("F5C542"), Color3.fromHex("C9D1DB"), Color3.fromHex("E2A66F") },
	mineFill = Color3.fromHex("DDF1FF"),
	sky = Color3.fromHex("2F9BEA"),
	foot = Color3.fromHex("3D9BE0"),
	tabOn = Color3.fromHex("FFC94D"),
}
BoardScreen.CLEAN = CLEAN -- shared with the Top Supporters board (issue 2885)
BoardScreen.CLEAN_LIST_Y = 128 -- where the rows start under a header and tabs
BoardScreen.CLEAN_FOOT = 42
BoardScreen.CLEAN_FOOT_GAP = 8
local C_TAB_Y = 78
local C_TAB_H = 44 -- the 44 px tap floor
local C_LIST_Y = 128
local C_ROW = 25
local C_PILL = 23
local C_TEXT = 18
local C_BADGE = 21
local C_FOOT = 42
local C_FOOT_GAP = 8
-- (issue 3306) The tidy rows: everything inside the 23 px pill.
BoardScreen.TIDY_FLAG = "boardTidy" -- LiveFlagSwitches/boardTidy.luau
local T_RING = 2 -- the own row's sky ring, inside the pill
local T_ROUND = C_PILL - 2 * T_RING -- a badge or a face with its rim: it meets the ring and never crosses it
local T_RIM = 1.5 -- the dark rim of a badge or a face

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

-- A one-line label that shrinks to fit its box, down to MIN_TEXT. TextWrapped stays on, or Roblox does not shrink it
-- (issue 4861). Kit.shrinkToFit takes the screen's scale, which a world screen does not have, so the board keeps its
-- own sizes.
local MIN_TEXT = 14
local function shrink(l: TextLabel, size: number)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = MIN_TEXT
	limit.MaxTextSize = size
	limit.Parent = l
	l.TextSize = size
	l.TextScaled = true
	l.TextWrapped = true
	l.TextTruncate = Enum.TextTruncate.None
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
	Icons.draw(PawLess.swap(icon, "cat"), holder) -- (pawLess) an update or idea drawn with the paw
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
		Icons.draw(PawLess.icon("face"), inner)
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
		-- (issue 3319) a time keeps the number's box and steps its text down to fit; the name ends at that box
		local nameRight = if screen.time then SCORE + UNIT + 10 else 104
		name.Size = UDim2.new(1, -(38 + FACE + 6 + nameRight), 1, 0)
		name.Text = row.name
		shrink(name, ROW_TEXT)
		local score = label("Score", line, ROW_TEXT)
		score.TextXAlignment = Enum.TextXAlignment.Right
		score.AnchorPoint = Vector2.new(1, 0)
		score.Position = UDim2.new(1, -(UNIT + 10), 0, 0)
		score.Size = UDim2.fromOffset(SCORE, ROW - 1)
		score.Text = row.score
		if screen.time then
			shrink(score, ROW_TEXT)
			score.TextTruncate = Enum.TextTruncate.None
		end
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

-- White words with a dark outline, for the dark board and the sky bar (clean look).
local function outlined(l: TextLabel, thickness: number)
	BoardScreen.outlined(l, thickness)
end

function BoardScreen.outlined(l: TextLabel, thickness: number)
	l.TextColor3 = CLEAN.cream
	local edge = Instance.new("UIStroke")
	edge.Name = "Edge"
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	edge.Color = CLEAN.edge
	edge.Thickness = thickness
	edge.Parent = l
end

local function rim(parent: Instance, color: Color3, thickness: number): UIStroke
	local ring = Instance.new("UIStroke")
	ring.Name = "Ring"
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ring.Color = color
	ring.Thickness = thickness
	ring.Parent = parent
	return ring
end

-- A round face with an ink rim: the picture when there is one, else a paw.
local function cleanFace(parent: Instance, image: string?, size: number, x: number, y: number)
	face(parent, image, size, x, y)
	local round = parent:FindFirstChild("Face")
	if round then
		rim(round, CLEAN.ink, 2)
	end
end

export type CleanRow = {
	place: number,
	name: string,
	mine: boolean,
	image: string?,
	score: string?,
	unit: string?,
	sign: string?, -- (issue 4712) a letter in the unit picture's place: Roblox's Robux sign (SupporterRules.SIGN)
	scoreWide: number?, -- (issue 3319) the number box's width when the score is a time; nil: SCORE
}

-- (issue 3306) A round with a dark rim that no outline draws: a dark round `size` across with the `fill` round
-- inside it. Returns the inside round, which holds the number or the face.
local function rimmed(
	name: string,
	parent: Instance,
	size: number,
	x: number,
	y: number,
	fill: Color3
): Frame
	local outer = frame(name, parent)
	outer.BackgroundTransparency = 0
	outer.BackgroundColor3 = CLEAN.ink
	outer.Size = UDim2.fromOffset(size, size)
	outer.Position = UDim2.fromOffset(x, y)
	Kit.corner(outer, UDim.new(0.5, 0))
	local inner = frame("Fill", outer)
	inner.BackgroundTransparency = 0
	inner.BackgroundColor3 = fill
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromOffset(size - 2 * T_RIM, size - 2 * T_RIM)
	Kit.corner(inner, UDim.new(0.5, 0))
	return inner
end

-- (issue 3306) One tidy row's pieces: the pill's own ring, the badge and the face, all inside the pill. Returns
-- where the name starts.
local function tidyPieces(pill: Frame, row: CleanRow): number
	if row.mine then
		pill.BackgroundColor3 = CLEAN.sky
		local fill = frame("Fill", pill)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = CLEAN.mineFill
		fill.Position = UDim2.fromOffset(T_RING, T_RING)
		fill.Size = UDim2.new(1, -2 * T_RING, 1, -2 * T_RING)
		Kit.corner(fill, UDim.new(0.5, 0))
	end
	local medal = CLEAN.medals[row.place]
	local badge = rimmed("Badge", pill, T_ROUND, T_RING, T_RING, medal or CLEAN.plainBadge)
	local twoDigits = row.place >= 10
	-- two digits ("10", always a plain dark badge) are wider than the inside round, so they sit on the whole badge:
	-- its rim is as dark as its fill
	local place = label(
		"Place",
		if twoDigits then badge.Parent :: Frame else badge,
		if twoDigits then 11 else 14
	)
	place.TextXAlignment = Enum.TextXAlignment.Center
	place.TextTruncate = Enum.TextTruncate.None
	place.Size = UDim2.fromScale(1, 1)
	place.Text = tostring(row.place)
	if medal then
		place.TextColor3 = CLEAN.ink -- a dark number on a bright medal (issue 2944)
	else
		place.TextColor3 = CLEAN.cream -- the dark rim stands in for an outline, which would leave the round
	end
	local faceX = T_RING + T_ROUND + 3
	local round = rimmed("Face", pill, T_ROUND, faceX, T_RING, FACE_FILL)
	if row.image then
		local pic = Instance.new("ImageLabel")
		pic.Name = "Icon"
		pic.BackgroundTransparency = 1
		pic.Size = UDim2.fromScale(1, 1)
		pic.Image = row.image
		pic.Parent = round
		Kit.corner(pic, UDim.new(0.5, 0))
	else
		local paw = frame("Paw", round)
		paw.AnchorPoint = Vector2.new(0.5, 0.5)
		paw.Position = UDim2.fromScale(0.5, 0.5)
		paw.Size = UDim2.fromScale(0.72, 0.72)
		Icons.draw(PawLess.icon("face"), paw)
	end
	return faceX + T_ROUND + 6
end

local function cleanHeader(paper: Frame, screen: LeaderboardRules.Screen)
	local width = BoardScreen.SIZE.X
	local size = 56
	picture("Picture", paper, screen.picture, size, PAD, 10)
	local textX = PAD + size + 10
	local title = label("Title", paper, 28)
	title.Position = UDim2.fromOffset(textX, 8)
	title.Size = UDim2.fromOffset(width - textX - PAD, 34)
	title.Text = screen.title
	shrink(title, 28)
	outlined(title, 2)
	local line = label("Line", paper, 17, true)
	line.Position = UDim2.fromOffset(textX, 42)
	line.Size = UDim2.fromOffset(width - textX - PAD, 24)
	line.Text = screen.line
	line.TextColor3 = CLEAN.cream
	shrink(line, 17)
end

local function cleanTabs(paper: Frame, screen: LeaderboardRules.Screen, opts: Options)
	local count = #screen.tabs
	local gap = 10
	local tabW = math.floor((BoardScreen.SIZE.X - 2 * PAD - (count - 1) * gap) / math.max(count, 1))
	for i, tab in screen.tabs do
		local button = Instance.new("TextButton")
		button.Name = `Tab_{tab.period}`
		button.Text = ""
		button.AutoButtonColor = true
		button.BackgroundColor3 = if tab.on then CLEAN.tabOn else CLEAN.boardSoft
		button.Size = UDim2.fromOffset(tabW, C_TAB_H)
		button.Position = UDim2.fromOffset(PAD + (i - 1) * (tabW + gap), C_TAB_Y)
		button:SetAttribute("Says", tab.word)
		button.Parent = paper
		Kit.corner(button, UDim.new(0.5, 0))
		rim(button, if tab.on then CLEAN.cream else CLEAN.edge, if tab.on then 3 else 2)
		local icon = picture("Pic", button, tab.icon, C_TAB_H - 12, 10, 6)
		icon.Active = false
		local word = label("Word", button, 18)
		word.Position = UDim2.fromOffset(C_TAB_H + 4, 0)
		word.Size = UDim2.new(1, -(C_TAB_H + 10), 1, 0)
		word.Text = tab.word
		shrink(word, 18)
		if tab.on then
			word.TextColor3 = CLEAN.ink
		else
			outlined(word, 1.5)
		end
		local pick = opts.pickTab
		local period = tab.period
		button.Activated:Connect(function()
			if pick then
				pick(period)
			end
		end)
	end
end

local function cleanRows(paper: Frame, screen: LeaderboardRules.Screen, opts: Options)
	local width = BoardScreen.SIZE.X
	local list = frame("List", paper)
	list.Position = UDim2.fromOffset(0, C_LIST_Y)
	list.Size = UDim2.fromOffset(width, BoardScreen.SIZE.Y - C_LIST_Y - C_FOOT - C_FOOT_GAP)
	if screen.empty then
		local empty = label("Empty", list, 22)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		empty.Size = UDim2.fromScale(1, 1)
		empty.Text = LeaderboardRules.EMPTY_WORDS
		outlined(empty, 2)
		return
	end
	local faceOf = opts.faceOf
	local faceOfId = opts.faceOfId
	for i, row in screen.rows do
		local image: string? = nil
		if row.id ~= nil and faceOfId then
			image = faceOfId(row.id)
		elseif faceOf then
			image = faceOf(row.name)
		end
		BoardScreen.cleanRow(list, i, {
			place = row.place,
			name = row.name,
			mine = row.mine,
			image = image,
			score = row.score,
			unit = screen.unit,
			scoreWide = if screen.time then SCORE_TIME else nil,
		})
	end
end

-- (issue 4712) Roblox's Robux sign after a number, in a box `size` across. Roblox draws it from its emoji font whatever
-- the label's font is; it has a label of its own, so the number beside it shows even where a device lacks the sign.
function BoardScreen.sign(parent: Instance, sign: string, size: number): TextLabel
	local l = label("Sign", parent, size)
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextTruncate = Enum.TextTruncate.None
	l.Size = UDim2.fromOffset(size, size)
	l.Text = sign
	return l
end

-- One clean row (issue 2883), shared with the Top Supporters board (issue 2885): a cream pill (pale sky with a sky
-- ring when it is the player's own), the round rank badge, the round face and the name; the score and its unit
-- picture on the right when given. Row `i` of `list`, C_ROW px apart.
function BoardScreen.cleanRow(list: Instance, i: number, row: CleanRow): Frame
	local width = BoardScreen.SIZE.X
	local inset = PAD - 2
	local pill = frame(`Row{i}`, list)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = if row.mine then CLEAN.mineFill else CLEAN.cream
	pill.Size = UDim2.fromOffset(width - 2 * inset, C_PILL)
	pill.Position = UDim2.fromOffset(inset, (i - 1) * C_ROW + 1)
	pill:SetAttribute("Mine", row.mine)
	Kit.corner(pill, UDim.new(0.5, 0))
	local nameX: number
	if LiveFlags.isOn(BoardScreen.TIDY_FLAG) then
		nameX = tidyPieces(pill, row)
	else
		if row.mine then
			rim(pill, CLEAN.sky, 3)
		end
		local top = math.floor((C_PILL - C_BADGE) / 2)
		local badge = frame("Badge", pill)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = CLEAN.medals[row.place] or CLEAN.plainBadge
		badge.Size = UDim2.fromOffset(C_BADGE, C_BADGE)
		badge.Position = UDim2.fromOffset(2, top)
		Kit.corner(badge, UDim.new(0.5, 0))
		rim(badge, CLEAN.ink, 1.5)
		-- two digits ("10") take a smaller number and outline to stay inside the round
		local twoDigits = row.place >= 10
		local place = label("Place", badge, if twoDigits then 12 else 15)
		place.TextXAlignment = Enum.TextXAlignment.Center
		place.TextTruncate = Enum.TextTruncate.None
		place.Size = UDim2.fromScale(1, 1)
		place.Text = tostring(row.place)
		if CLEAN.medals[row.place] then
			-- a dark number on a bright medal (issue 2944): cream words on gold or silver got TextInk's 0.2 outline for
			-- words on a box as pale as they are, and 3 px of it ran past the 21 px round at the height of the digits
			place.TextColor3 = CLEAN.ink
		else
			outlined(place, if twoDigits then 1 else 1.5)
		end
		local faceX = 2 + C_BADGE + 4
		cleanFace(pill, row.image, C_BADGE, faceX, top)
		nameX = faceX + C_BADGE + 6
	end
	local scoreWide = row.scoreWide or SCORE
	-- a count keeps its old room (100); a time's name ends where the time's box starts
	local right = if not row.score then 10 elseif row.scoreWide then scoreWide + UNIT + 10 else 100
	local name = label("Name", pill, C_TEXT)
	name.Position = UDim2.fromOffset(nameX, 0)
	name.Size = UDim2.new(1, -(nameX + right), 1, 0)
	name.Text = row.name
	name.TextColor3 = CLEAN.ink
	shrink(name, C_TEXT)
	if row.score then
		local score = label("Score", pill, C_TEXT)
		score.TextXAlignment = Enum.TextXAlignment.Right
		score.AnchorPoint = Vector2.new(1, 0)
		score.Position = UDim2.new(1, -(UNIT + 10), 0, 0)
		score.Size = UDim2.fromOffset(scoreWide, C_PILL)
		score.Text = row.score
		score.TextColor3 = CLEAN.ink
	end
	if row.unit then
		local unitTop = math.floor((C_PILL - 18) / 2)
		local unit = picture("Unit", pill, row.unit, 18, 0, unitTop)
		unit.AnchorPoint = Vector2.new(1, 0)
		unit.Position = UDim2.new(1, -8, 0, unitTop)
	elseif row.sign then
		local sign = BoardScreen.sign(pill, row.sign, 18)
		sign.TextColor3 = CLEAN.ink
		sign.AnchorPoint = Vector2.new(1, 0.5)
		sign.Position = UDim2.new(1, -8, 0.5, 0)
	end
	return pill
end

local function cleanFoot(paper: Frame, screen: LeaderboardRules.Screen, opts: Options)
	local bar = frame("Foot", paper)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = CLEAN.foot
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.new(0, PAD - 2, 1, -C_FOOT_GAP)
	bar.Size = UDim2.new(1, -2 * (PAD - 2), 0, C_FOOT)
	Kit.corner(bar, UDim.new(0, 12))
	rim(bar, CLEAN.edge, 2)
	local size = C_FOOT - 10
	if opts.myFace then
		cleanFace(bar, opts.myFace, size, 6, 5)
	else
		local own = frame("Own", bar)
		own.BackgroundTransparency = 0
		own.BackgroundColor3 = FACE_FILL
		own.Size = UDim2.fromOffset(size, size)
		own.Position = UDim2.fromOffset(6, 5)
		Kit.corner(own, UDim.new(0.5, 0))
		rim(own, CLEAN.ink, 2)
		Icons.draw("Profile", own)
	end
	local place = label("Place", bar, 22)
	place.Position = UDim2.fromOffset(size + 14, 0)
	place.Size = UDim2.new(0.6, -(size + 14), 1, 0)
	place.Text = screen.footShort
	outlined(place, 2)
	local score = label("Score", bar, 20)
	score.TextXAlignment = Enum.TextXAlignment.Right
	score.AnchorPoint = Vector2.new(1, 0)
	score.Position = UDim2.new(1, -(UNIT + 12), 0, 0)
	score.Size = UDim2.new(0.4, -(UNIT + 12), 1, 0)
	score.Text = screen.footScore
	outlined(score, 2)
	if screen.footScore ~= "" then
		local unit = picture("Unit", bar, screen.unit, UNIT, 0, math.floor((C_FOOT - UNIT) / 2))
		unit.AnchorPoint = Vector2.new(1, 0)
		unit.Position = UDim2.new(1, -8, 0, math.floor((C_FOOT - UNIT) / 2))
	end
end

function BoardScreen.draw(paper: Frame, screen: LeaderboardRules.Screen, opts: Options)
	for _, child in paper:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	paper.BackgroundTransparency = 0
	if opts.clean then
		paper.BackgroundColor3 = CLEAN.board
		cleanHeader(paper, screen)
		cleanTabs(paper, screen, opts)
		cleanRows(paper, screen, opts)
		cleanFoot(paper, screen, opts)
		return
	end
	paper.BackgroundColor3 = PAPER
	header(paper, screen)
	tabs(paper, screen, opts)
	rows(paper, screen, opts)
	foot(paper, screen)
end

return BoardScreen
