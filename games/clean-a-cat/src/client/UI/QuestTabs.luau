--!strict
-- QuestTabs: the Quests window's Awards and Pass tabs (issue 2215, switch questPassAwards, off by default; the words
-- and numbers come from QuestTabsViewRules). QuestBook adds their tab pills and calls draw for the one shown.
--
--   QuestTabs.setPass(state)      the CatPass state (nil between seasons or with catPass off), from UI.setCatPass
--   QuestTabs.setAwards(raw)      the achievement tracks and titles (QuestTabsViewRules.clean), or nil for none
--   QuestTabs.onOpenPass(fn)      fn() on the Pass tab's Open button (UI opens the CatPass window)
--   QuestTabs.onClaim(fn)         fn(trackId) on a track's Claim (the server checks the star is won)
--   QuestTabs.onWear(fn)          fn(titleId) on a title's Wear (the server checks it is owned)
--   QuestTabs.onClaimAll(fn)      (claimAll, issue 2549) fn() on the Awards tab's Claim all, shown over the tracks
--                                 while two or more stars wait; the server pays each that is won
--   QuestTabs.rowClaimAll()       (questClaimRow, issue 3780) the stars waiting while the Claim all sits in QuestBook's
--                                 tab row (two or more, switches on), else nil; the Awards tab then draws no row
--   QuestTabs.setRowFits(fits)   (questClaimRow) false when the tab row has no room for it: the Awards row comes back
--   QuestTabs.claimAll()          the Claim all press, sent to the onClaimAll listeners
--   QuestTabs.hasTitles()         (titlesTab) the titles have their own tab, drawn by UI/TitleCards
--   QuestTabs.height(tab, s)      the tab's content height in design px, for QuestBook's scroller
--   QuestTabs.draw(tab, holder, s) draws the tab's cards into `holder` (a vertical list)
--
-- Pictures first, for young players: every track has its picture and its stars, a title its track's picture with a
-- crown, and the pass its paw, level badge and the next level's two reward pictures. Claims and wears are reported,
-- never decided here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local CatPassViewRules = require(Shared:WaitForChild("CatPassViewRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local QuestTabsViewRules = require(Shared:WaitForChild("QuestTabsViewRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local AchievementCards = require(script.Parent:WaitForChild("AchievementCards"))
local ClaimAllButton = require(script.Parent:WaitForChild("ClaimAllButton"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local TitleCards = require(script.Parent:WaitForChild("TitleCards"))

local QuestTabs = {}

QuestTabs.AWARDS_ACCENT = Color3.fromHex("E39A1E") -- warm gold, like the stars
-- (achieveLook, issue 5174) a deep blue: the gold trophy and white word read on it, as they did not on gold
local LOOK_ACCENT = Color3.fromHex("2F74C8")
QuestTabs.TITLES_ACCENT = Color3.fromHex("C93D74") -- (titlesTab) raspberry, the worn title's card
QuestTabs.PASS_ACCENT = Color3.fromHex("4FAF4A") -- the CatPass button's green
local BUTTON_W = 112 -- design px, Claim and Wear
local GO_FILL = Color3.fromHex("4FCF93")
local DOT_FILL = Color3.fromHex("E5484D")
local MIN_TAP = 44 -- real px

-- The sizes QuestTabs reads from QuestBook's own (design px).
export type Sizes = {
	rowH: number,
	rowGap: number,
	icon: number,
	say: number,
	bar: number,
	count: number,
	head: number,
	pays: number,
}

local passState: CatPassRules.State? = nil
local awards: QuestTabsViewRules.Awards = { tracks = {}, titles = {} }
local openPassListeners: { () -> () } = {}
local claimListeners: { (id: string) -> () } = {}
local wearListeners: { (id: string) -> () } = {}
local claimAllListeners: { () -> () } = {}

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

local function card(name: string, parent: Instance, order: number, height: number): Frame
	local c = frame(name, parent)
	c.LayoutOrder = order
	c.Size = UDim2.new(1, 0, 0, height)
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = Kit.WHITE
	Kit.corner(c, UDim.new(0, 16))
	local edge = Kit.stroke(c, 2)
	edge.Color = Kit.INK
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return c
end

-- A picture on a soft round tile of the tab's colour.
local function tile(
	parent: Instance,
	name: string,
	size: number,
	accent: Color3,
	faded: boolean?
): Frame
	local pic = frame("Pic", parent)
	pic.Size = UDim2.fromOffset(size, size)
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = accent:Lerp(Kit.WHITE, 0.8)
	Kit.corner(pic, UDim.new(0.5, 0))
	local inner = frame("Icon", pic)
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.78, 0.78)
	Icons.draw(name, inner, faded)
	return pic
end

local function bar(
	parent: Instance,
	order: number,
	height: number,
	fill: number,
	colour: Color3
): Frame
	local track = frame("Bar", parent)
	track.LayoutOrder = order
	track.Size = UDim2.new(1, 0, 0, height)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = Kit.WHITE
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2)
	local inside = frame("Fill", track)
	inside.BackgroundTransparency = 0
	inside.BackgroundColor3 = colour
	RoundFill.set(inside, math.clamp(fill, 0, 1)) -- (barRound) inside the round ends
	inside.Visible = fill > 0
	Kit.corner(inside, UDim.new(0.5, 0))
	return track
end

-- A red dot with a count in a picture's corner.
local function dot(parent: GuiObject, n: number, size: number)
	if n <= 0 then
		return
	end
	local d = frame("Dot", parent)
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	d.Position = UDim2.new(1, -4, 0, 4)
	d.Size = UDim2.fromOffset(size, size)
	d.BackgroundTransparency = 0
	d.BackgroundColor3 = DOT_FILL
	d.ZIndex = 5
	Kit.corner(d, UDim.new(0.5, 0))
	Kit.stroke(d, 2).Color = Kit.WHITE
	local label = words("Count", d, math.floor(size * 0.6))
	Kit.keepSmall(label, math.floor(size * 0.6)) -- (bigTextTrue, issue 4512)
	label.Size = UDim2.fromScale(1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextColor3 = Kit.WHITE
	label.ZIndex = 6
	label.Text = QuestTabsViewRules.dotText(n)
end

-- A button with a picture and a word; fires `fn` on a tap.
local function button(
	name: string,
	parent: Instance,
	width: number,
	height: number,
	fill: Color3,
	icon: string?,
	label: string,
	textSize: number,
	fn: () -> ()
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = true
	b.Size = UDim2.fromOffset(width, height)
	b.BackgroundColor3 = fill
	b.Text = ""
	Kit.corner(b, UDim.new(0, 14))
	local edge = Kit.stroke(b, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = parent
	local row = frame("Row", b)
	row.Size = UDim2.fromScale(1, 1)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = row
	if icon then
		local pic = frame("Pic", row)
		pic.LayoutOrder = 1
		pic.Size = UDim2.fromOffset(math.floor(height * 0.62), math.floor(height * 0.62))
		Icons.draw(icon, pic)
	end
	local text = Kit.outlined("Label", row)
	text.LayoutOrder = 2
	text.TextSize = textSize
	text.Text = label
	b.Activated:Connect(function()
		fn()
	end)
	return b
end

local function newLook(): boolean
	return LiveFlags.isOn(QuestTabsViewRules.LOOK_FLAG)
end

-- The tab's colour, picture and word.
function QuestTabs.awardsPill(): (Color3, string, string)
	if newLook() then
		return LOOK_ACCENT, "Trophy", QuestTabsViewRules.ACHIEVEMENTS
	end
	return QuestTabs.AWARDS_ACCENT, "Star", QuestTabsViewRules.AWARDS
end

local function trackH(s: Sizes): number
	if newLook() then
		return AchievementCards.height()
	end
	return s.rowH + 8
end

local function titleH(s: Sizes): number
	return math.max(s.rowH - 16, Kit.tapSize(MIN_TAP) + 8)
end

local function claimButton(track: QuestTabsViewRules.Track, row: Frame, inset: number, s: Sizes)
	local claim = button(
		"Claim",
		row,
		BUTTON_W,
		Kit.tapSize(MIN_TAP),
		GO_FILL,
		"Gift",
		QuestTabsViewRules.CLAIM,
		s.say,
		function()
			for _, fn in claimListeners do
				task.spawn(fn, track.id)
			end
		end
	)
	claim.AnchorPoint = Vector2.new(1, 0.5)
	claim.Position = UDim2.new(1, -inset, 0.5, 0)
end

-- One achievement track: picture, name and stars, the bar with its count, and what the next star gives; a green
-- Claim while a star waits.
local function drawTrack(track: QuestTabsViewRules.Track, parent: Instance, order: number, s: Sizes)
	if newLook() then
		local row =
			AchievementCards.track(track, parent, order, if track.ready then BUTTON_W else 0)
		if track.ready then
			claimButton(track, row, 10, s)
		end
		return
	end
	local row = card(`Track{order}`, parent, order, trackH(s))
	row:SetAttribute("Says", `{track.name}: {track.stars} of {track.tiers} stars`)
	local inset = 10
	local pic = tile(row, track.icon, s.icon + 6, QuestTabs.AWARDS_ACCENT)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, inset, 0.5, 0)

	local claimW = 0
	if track.ready then
		claimW = BUTTON_W + inset
		claimButton(track, row, inset, s)
	end

	local left = inset + s.icon + 6 + 12
	local mid = frame("Middle", row)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + claimW + inset), 1, 0)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 3)
	layout.Parent = mid

	-- the name on the left, the stars on the right
	local top = frame("Top", mid)
	top.LayoutOrder = 1
	top.Size = UDim2.new(1, 0, 0, s.say + 4)
	local starSize = math.min(s.say + 2, 20)
	local starsW = track.tiers * (starSize + 2)
	local name = words("Name", top, s.say)
	name.Size = UDim2.new(1, -(starsW + 8), 1, 0)
	name.Text = track.name
	Kit.shrinkToFit(name, s.say)
	local stars = frame("Stars", top)
	stars.AnchorPoint = Vector2.new(1, 0.5)
	stars.Position = UDim2.fromScale(1, 0.5)
	stars.Size = UDim2.fromOffset(starsW, starSize)
	local starList = Instance.new("UIListLayout")
	starList.FillDirection = Enum.FillDirection.Horizontal
	starList.HorizontalAlignment = Enum.HorizontalAlignment.Right
	starList.SortOrder = Enum.SortOrder.LayoutOrder
	starList.Padding = UDim.new(0, 2)
	starList.Parent = stars
	for index = 1, track.tiers do
		local star = frame(`Star{index}`, stars)
		star.LayoutOrder = index
		star.Size = UDim2.fromOffset(starSize, starSize)
		Icons.draw("Star", star, index > track.stars)
	end

	-- the bar with the count on it
	local progress =
		bar(mid, 2, math.max(s.bar, s.count + 2), QuestTabsViewRules.fill(track), GO_FILL)
	local n = words("Count", progress, s.count)
	n.Size = UDim2.fromScale(1, 1)
	n.TextXAlignment = Enum.TextXAlignment.Center
	n.ZIndex = 3
	n.Text = QuestTabsViewRules.countText(track)

	local line = words("Next", mid, math.max(s.count - 2, 14))
	line.LayoutOrder = 3
	line.FontFace = Kit.BODY_FACE
	line.TextColor3 = Kit.INK_SOFT
	line.Size = UDim2.new(1, 0, 0, s.count + 2)
	Kit.shrinkToFit(line, math.max(s.count - 2, 14))
	line.Text = QuestTabsViewRules.nextLine(track)
end

local function wearButton(title: QuestTabsViewRules.Title, parent: Instance, s: Sizes): TextButton
	return button(
		"Wear",
		parent,
		BUTTON_W,
		Kit.tapSize(MIN_TAP),
		Kit.GOLD,
		"Crown",
		QuestTabsViewRules.WEAR,
		s.say,
		function()
			for _, fn in wearListeners do
				task.spawn(fn, title.id)
			end
		end
	)
end

-- One title: its track's picture with a crown, its name and bonus, and Wear, On (worn) or a lock.
local function drawTitle(title: QuestTabsViewRules.Title, parent: Instance, order: number, s: Sizes)
	local high = titleH(s)
	if newLook() then
		local made = AchievementCards.title(title, parent, order, high, BUTTON_W)
		if title.owned and not title.worn then
			local wear = wearButton(title, made, s)
			wear.AnchorPoint = Vector2.new(1, 0.5)
			wear.Position = UDim2.new(1, -10, 0.5, 0)
		end
		return
	end
	local row = card(`Title{order}`, parent, order, high)
	if title.worn then
		row.BackgroundColor3 = Kit.GOLD:Lerp(Kit.WHITE, 0.75)
	end
	local inset = 10
	local picSize = high - 16
	local pic = tile(row, title.icon, picSize, QuestTabs.AWARDS_ACCENT, not title.owned)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, inset, 0.5, 0)
	local crown = frame("Crown", pic)
	crown.AnchorPoint = Vector2.new(0.5, 0.5)
	crown.Position = UDim2.new(1, -4, 0, 4)
	crown.Size = UDim2.fromOffset(math.floor(picSize * 0.45), math.floor(picSize * 0.45))
	crown.ZIndex = 4
	Icons.draw(if title.owned then "Crown" else "Lock", crown)

	local rightW = BUTTON_W
	local right = frame("Right", row)
	right.AnchorPoint = Vector2.new(1, 0.5)
	right.Position = UDim2.new(1, -inset, 0.5, 0)
	right.Size = UDim2.fromOffset(rightW, Kit.tapSize(MIN_TAP))
	if title.worn then
		local tick = frame("Tick", right)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.fromScale(0.5, 0.5)
		tick.Size = UDim2.fromOffset(picSize - 8, picSize - 8)
		Icons.draw("Check", tick)
	elseif title.owned then
		wearButton(title, right, s)
	end

	local left = inset + picSize + 12
	local mid = frame("Middle", row)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + rightW + inset * 2), 1, 0)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 2)
	layout.Parent = mid
	local name = words("Name", mid, s.say)
	name.LayoutOrder = 1
	name.Size = UDim2.new(1, 0, 0, s.say + 4)
	name.Text = title.name
	name.TextColor3 = if title.owned then Kit.INK else Kit.INK_SOFT
	Kit.shrinkToFit(name, s.say)
	local say = QuestTabsViewRules.titleLine(title)
	if say ~= "" then
		local line = words("Line", mid, math.max(s.count - 2, 14))
		line.LayoutOrder = 2
		line.FontFace = Kit.BODY_FACE
		line.TextColor3 = Kit.INK_SOFT
		line.Size = UDim2.new(1, 0, 0, s.count + 2)
		Kit.shrinkToFit(line, math.max(s.count - 2, 14))
		line.Text = say
	end
end

local function titlesHead(parent: Instance, order: number, s: Sizes)
	if newLook() then
		AchievementCards.head(parent, order, s.head + 8)
		return
	end
	local h = frame("TitlesHead", parent)
	h.LayoutOrder = order
	h.Size = UDim2.new(1, 0, 0, s.head + 8)
	local pic = frame("Pic", h)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.fromScale(0, 0.5)
	pic.Size = UDim2.fromOffset(s.head + 6, s.head + 6)
	Icons.draw("Crown", pic)
	local t = words("Title", h, s.head)
	t.Position = UDim2.fromOffset(s.head + 14, 0)
	t.Size = UDim2.new(1, -(s.head + 14), 1, 0)
	t.Text = QuestTabsViewRules.TITLES
end

local function passCardH(s: Sizes): number
	return s.rowH + 28
end

local function nextH(s: Sizes): number
	return s.icon + s.count + 26
end

-- One reward picture of the next level, with a crown (paid row) or lock (paid row not bought) in its corner.
local function rewardTile(
	parent: Instance,
	order: number,
	cell: CatPassViewRules.Cell,
	size: number,
	paid: boolean
)
	local box = frame(if paid then "Paid" else "Free", parent)
	box.LayoutOrder = order
	box.Size = UDim2.fromOffset(size, size)
	box:SetAttribute("Says", cell.says)
	local pic = tile(box, cell.icon, size, if paid then Kit.GOLD else QuestTabs.PASS_ACCENT)
	pic.Size = UDim2.fromScale(1, 1)
	if paid then
		local mark = frame("Mark", pic)
		mark.AnchorPoint = Vector2.new(0.5, 0.5)
		mark.Position = UDim2.new(1, -4, 0, 4)
		mark.Size = UDim2.fromOffset(math.floor(size * 0.42), math.floor(size * 0.42))
		mark.ZIndex = 4
		Icons.draw(if cell.state == CatPassViewRules.SHUT then "Lock" else "Crown", mark)
	end
end

local function drawPass(holder: Instance, s: Sizes)
	local state = passState
	if state == nil then
		return
	end
	local view = QuestTabsViewRules.passCard(state, LiveFlags.isOn)
	local inset = 12

	-- the level card: paw with the level, the bar to the next level, and the days left
	local top = card("PassLevel", holder, 1, passCardH(s))
	top:SetAttribute("Says", `CatPass {view.level}, {view.points}, {view.days} left`)
	local picSize = passCardH(s) - 24
	local pic = tile(top, PawLess.icon("passPoint"), picSize, QuestTabs.PASS_ACCENT)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, inset, 0.5, 0)
	local left = inset + picSize + 14
	local mid = frame("Middle", top)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + inset), 1, 0)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.Parent = mid
	local level = words("Level", mid, s.head)
	level.LayoutOrder = 1
	level.Size = UDim2.new(1, 0, 0, s.head + 4)
	level.Text = view.level
	local progress = bar(mid, 2, math.max(s.bar, s.count + 2), view.fill, QuestTabs.PASS_ACCENT)
	local n = words("Count", progress, s.count)
	n.Size = UDim2.fromScale(1, 1)
	n.TextXAlignment = Enum.TextXAlignment.Center
	n.ZIndex = 3
	n.Text = view.points
	local days = frame("Days", mid)
	days.LayoutOrder = 3
	days.Size = UDim2.new(1, 0, 0, s.count + 6)
	local cal = frame("Pic", days)
	cal.Size = UDim2.fromOffset(s.count + 6, s.count + 6)
	Icons.draw("Calendar", cal)
	local dayWords = words("Words", days, s.count)
	dayWords.FontFace = Kit.BODY_FACE
	dayWords.Position = UDim2.fromOffset(s.count + 12, 0)
	dayWords.Size = UDim2.new(1, -(s.count + 12), 1, 0)
	dayWords.Text = view.days

	-- the next level's two rewards, free then paid
	local free, paid = view.free, view.paid
	if view.next and free and paid then
		local row = card("PassNext", holder, 2, nextH(s))
		local tileSize = s.icon + 4
		local label = words("Next", row, s.count)
		label.Position = UDim2.fromOffset(inset, 0)
		label.Size = UDim2.new(0.4, -inset, 1, 0)
		label.Text = `Level {view.next}`
		Kit.shrinkToFit(label, s.say)
		local tiles = frame("Tiles", row)
		tiles.AnchorPoint = Vector2.new(1, 0.5)
		tiles.Position = UDim2.new(1, -inset, 0.5, 0)
		tiles.Size = UDim2.fromOffset(tileSize * 2 + 16, tileSize)
		local tileList = Instance.new("UIListLayout")
		tileList.FillDirection = Enum.FillDirection.Horizontal
		tileList.HorizontalAlignment = Enum.HorizontalAlignment.Right
		tileList.SortOrder = Enum.SortOrder.LayoutOrder
		tileList.Padding = UDim.new(0, 16)
		tileList.Parent = tiles
		rewardTile(tiles, 1, free, tileSize, false)
		rewardTile(tiles, 2, paid, tileSize, true)
	end

	-- the big Open button, with a red dot while rewards wait in the pass
	local go = frame("OpenRow", holder)
	go.LayoutOrder = 3
	local high = Kit.tapSize(MIN_TAP + 12)
	go.Size = UDim2.new(1, 0, 0, high + 6)
	local open = button(
		"OpenPass",
		go,
		220,
		high,
		GO_FILL,
		PawLess.icon("pass"),
		QuestTabsViewRules.OPEN_PASS,
		s.say + 2,
		function()
			for _, fn in openPassListeners do
				task.spawn(fn)
			end
		end
	)
	open.AnchorPoint = Vector2.new(0.5, 0)
	open.Position = UDim2.new(0.5, 0, 0, 3)
	open:SetAttribute("Hint", "Open the CatPass")
	dot(open, view.waiting, 26)
end

-- (claimAll) the Awards tab's Claim all: how many stars wait, when it shows (two or more, or from
-- one with questClaimOne), and its height
local function awardsAll(): number?
	local waiting = QuestTabsViewRules.waiting(awards)
	return if ClaimAllRules.questOffer(waiting, LiveFlags.isOn) then waiting else nil
end

local function allH(): number
	if ClaimAllButton.isOn() then -- (claimAllMiddle, issue 3512) room above for the red count
		return ClaimAllButton.height(Kit.tapSize(MIN_TAP + 12))
	end
	return Kit.tapSize(MIN_TAP + 12)
end

local function claimAll()
	for _, fn in claimAllListeners do
		task.spawn(fn)
	end
end

-- (questClaimRow, issue 3780) Derek 2026-12-21: "move claim all for quests menu to be in line with the
-- today/thisweek/awards just on the right of it not its own claim all row"
QuestTabs.ROW_FLAG = "questClaimRow"
local function inTabRow(): boolean
	return LiveFlags.isOn(QuestTabs.ROW_FLAG) and ClaimAllButton.isOn()
end
-- false while QuestBook's tab row has no room even for the bare button (big text on a small phone): the Awards tab
-- then keeps its own Claim all row
local rowFits = true

function QuestTabs.rowClaimAll(): number?
	return if inTabRow() then awardsAll() else nil
end

function QuestTabs.setRowFits(fits: boolean)
	rowFits = fits
end

function QuestTabs.claimAll()
	claimAll()
end

-- the Awards tab's own Claim all row: its stars waiting, nil with none or while it sits in the tab row
local function rowAll(): number?
	return if inTabRow() and rowFits then nil else awardsAll()
end

-- (titlesTab, issue 5220) The titles while they have their own tab, else nil: they stay under the tracks.
local function titleList(): QuestTabsViewRules.TitleList?
	if not LiveFlags.isOn(QuestTabsViewRules.TITLES_FLAG) then
		return nil
	end
	local list = QuestTabsViewRules.titleList(awards)
	return if list.total > 0 then list else nil
end

function QuestTabs.hasTitles(): boolean
	return titleList() ~= nil
end

local function wear(id: string)
	for _, fn in wearListeners do
		task.spawn(fn, id)
	end
end

local function drawAwards(holder: Instance, s: Sizes)
	local order = 0
	local waiting = rowAll()
	if waiting and ClaimAllButton.isOn() then
		-- (claimAllMiddle, issue 3512) centred, its red count inside the row
		order += 1
		ClaimAllButton.draw(holder, order, Kit.tapSize(MIN_TAP + 12), waiting, claimAll)
	elseif waiting then
		order += 1
		local h = allH()
		local row = frame("ClaimAllRow", holder)
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, h)
		local all =
			button("ClaimAll", row, 260, h, GO_FILL, "Gift", ClaimAllRules.LABEL, 24, claimAll)
		all.AnchorPoint = Vector2.new(1, 0)
		all.Position = UDim2.new(1, -4, 0, 0)
		all:SetAttribute("Says", `Claim all {waiting} stars`)
		dot(all, waiting, 26)
	end
	for _, track in QuestTabsViewRules.readyFirst(awards.tracks) do -- issue 2735: a Claim is on screen at once
		order += 1
		drawTrack(track, holder, order, s)
	end
	if #awards.titles > 0 and not QuestTabs.hasTitles() then
		order += 1
		titlesHead(holder, order, s)
		for _, title in awards.titles do
			order += 1
			drawTitle(title, holder, order, s)
		end
	end
end

function QuestTabs.setPass(state: CatPassRules.State?)
	passState = state
end

function QuestTabs.setAwards(raw: unknown)
	awards = QuestTabsViewRules.clean(raw)
end

function QuestTabs.hasPass(): boolean
	return passState ~= nil
end

function QuestTabs.hasAwards(): boolean
	return #awards.tracks > 0
end

-- The red dot counts for the tab pills: stars waiting, rewards waiting in the pass.
function QuestTabs.waiting(tab: QuestTabsViewRules.Tab): number
	if tab == "awards" then
		return QuestTabsViewRules.waiting(awards)
	end
	local state = passState
	if tab == "pass" and state then
		return QuestTabsViewRules.passCard(state, LiveFlags.isOn).waiting
	end
	return 0
end

function QuestTabs.onOpenPass(fn: () -> ())
	table.insert(openPassListeners, fn)
end

function QuestTabs.onClaim(fn: (id: string) -> ())
	table.insert(claimListeners, fn)
end

function QuestTabs.onClaimAll(fn: () -> ())
	table.insert(claimAllListeners, fn)
end

function QuestTabs.onWear(fn: (id: string) -> ())
	table.insert(wearListeners, fn)
end

function QuestTabs.height(tab: QuestTabsViewRules.Tab, s: Sizes): number
	if tab == "titles" then
		local list = titleList()
		return if list then TitleCards.height(list) else 0
	end
	if tab == "pass" then
		local state = passState
		if state == nil then
			return 0
		end
		local hasNext = state.level < CatPassRules.LEVELS
		local rows = { passCardH(s), Kit.tapSize(MIN_TAP + 12) + 6 }
		if hasNext then
			table.insert(rows, nextH(s))
		end
		local total = 0
		for _, h in rows do
			total += h
		end
		return total + (#rows - 1) * s.rowGap + 6
	end
	local rows = #awards.tracks
	local total = rows * trackH(s)
	if rowAll() then
		total += allH()
		rows += 1
	end
	if #awards.titles > 0 and not QuestTabs.hasTitles() then
		total += s.head + 8 + #awards.titles * titleH(s)
		rows += 1 + #awards.titles
	end
	return total + math.max(rows - 1, 0) * s.rowGap + 6
end

function QuestTabs.draw(tab: QuestTabsViewRules.Tab, holder: Instance, s: Sizes)
	if tab == "pass" then
		drawPass(holder, s)
	elseif tab == "awards" then
		drawAwards(holder, s)
	elseif tab == "titles" then
		local list = titleList()
		if list then
			TitleCards.draw(list, holder, wear)
		end
	end
end

return QuestTabs
