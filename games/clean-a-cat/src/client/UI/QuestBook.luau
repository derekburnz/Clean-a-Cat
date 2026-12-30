--!strict
-- QuestBook: the quest book (issue 516), from Design-Agent's quests.html. Behind the live switch quests, off by
-- default, the same switch as QuestService on the server.
--
--   QuestBook.build(root)                        makes the window once and returns its layer (UI registers "Quests")
--   QuestBook.set(entries, crateTaken, chances, dayEnds)  draws the quests (QuestViewRules.clean), the weekly crate
--                                                taken or not, `chances` true when the crate window can show its
--                                                list, and `dayEnds` (os.time()) when the daily quests reset
--   QuestBook.onChances(fn)                      fn(kind) when the weekly crate's chance button is pressed
--
-- Two columns: Today (the daily quests, and the weekly crate under them, where there is room) and This week (the
-- weekly quests). Each quest: what to do in plain words, a bar with the count, and the coins it pays, or a tick once
-- paid. A quest pays itself the moment it is done (the server's notice says so), so there is no Claim button. The
-- resets are said in plain words, never a clock. Only the X closes it.
--
-- (questCards, issue 4750; Derek 2026-12-27: "make our quest system format like this", with a picture) Daily and Weekly
-- side by side again, each with the time to its reset, and every quest one coloured card (redrawCards; the pieces are
-- UI/QuestCards). It replaces what is said above, and the tabs of questTabs where two columns fit.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local QuestCardViewRules = require(Shared:WaitForChild("QuestCardViewRules"))
local QuestRoomRules = require(Shared:WaitForChild("QuestRoomRules"))
local QuestRules = require(Shared:WaitForChild("QuestRules"))
local QuestTabsViewRules = require(Shared:WaitForChild("QuestTabsViewRules"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local ClaimAllButton = require(script.Parent:WaitForChild("ClaimAllButton"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MenuFrame = require(script.Parent:WaitForChild("MenuFrame"))
local OddsBadge = require(script.Parent:WaitForChild("OddsBadge"))
local QuestCards = require(script.Parent:WaitForChild("QuestCards"))
local QuestTabs = require(script.Parent:WaitForChild("QuestTabs"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local QuestBook = {}

local BIG_TOP, BIG_EDGE = Color3.fromHex("FFF6D6"), Color3.fromHex("F0CF6B")
local DONE_FILL, DONE_EDGE = Color3.fromHex("F1FBF4"), Color3.fromHex("9ED9B2")
-- (questTabs, issue 1519) each tab's accent: Today sky blue, This week lilac; a soft tint of it behind each picture
local TODAY_ACCENT, WEEK_ACCENT = Color3.fromHex("3E9BE0"), Color3.fromHex("8E63C9")
local TABS_WIDTH = { full = 680, short = 580 } -- design px: one column, so the window is narrower
local CARDS_WIDTH = { full = 900, short = 880 } -- (questCards) design px: two columns
local TAB_H = 44 -- design px; a tab is at least MIN_TAP real px
local TOPBAR = 58 -- real px of Roblox's top bar
local CLEAR = 40 -- design px kept clear above and below the window
local PIC_SHARE = 0.78 -- (questTabs) a quest's picture inside its soft tile
local BAR_FILL = Color3.fromHex("4FCF93")
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8 -- design px below the middle on a short screen (Window's default is 33)
local MIN_TAP = 44 -- real px
local CHIP_TEXT = 19 -- (menuTidy) Kit's text floor: a reward chip's number is never drawn smaller
-- (questRoom, issue 5340) design px: the window's sides beside Roblox's buttons, the air over and under the tabs in the
-- band, under the band, under the lists, the X's place at the band's end (64, 6 from the edge, and a gap), the gap
-- between tabs, and how far a tab's red count sits under its top, so the top of the screen never cuts it
local ROOM = { pad = 6, bandAir = 3, top = 2, foot = 8, close = 76, gap = 8, dot = 9 }
local NOTE_LEAST = 190 -- (smallFit) design px: the reset line's least room in the tab row

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 1060,
		band = 72,
		title = 38,
		badge = 96,
		pad = 20,
		colGap = 18,
		rowGap = 10,
		head = 26,
		headNote = 16,
		rowH = 92,
		icon = 52,
		say = 19,
		bar = 18,
		count = 18,
		pays = 22,
		paysW = 92,
		crateH = 104,
		crateIcon = 66,
		crateTitle = 22,
		crateLine = 16,
		pip = 22,
		chances = 52,
	},
	short = {
		width = 880,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		colGap = 12,
		rowGap = 6,
		head = 22,
		headNote = 0, -- no note beside the heads on a short screen
		rowH = 68,
		icon = 36,
		say = 16,
		bar = 14,
		count = 16,
		pays = 19,
		paysW = 80,
		crateH = 72,
		crateIcon = 42,
		crateTitle = 19,
		crateLine = 0,
		pip = 18,
		chances = 52,
	},
}
type Sizes = typeof(SIZES.full)

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	columns: UIListLayout,
	today: Frame,
	week: Frame,
}

local parts: Parts? = nil
local entries: { QuestViewRules.Entry } = {}
local crateTaken = false
local canSeeChances = false
local justOpened = false -- (questCards) the next drawing is an opening: its lists start at the top
local dayEnds: number? = nil -- (questCards) when the daily quests reset, from the server
local chanceListeners: { (kind: string) -> () } = {}
type Tab = QuestTabsViewRules.Tab
local tab: Tab = "today" -- (questTabs) the tab shown; (questPassAwards, issue 2215) also "awards" and "pass"
-- Switch questRows (issue 3557, Derek 2026-12-18: menus laid out like his reference pictures, layout not theme): a
-- quest row reads like the reference's achievement rows: the picture on a rounded square tile with a rim, what to do
-- in the bold title font, a thicker bar with its count inside it (so the bar runs the row's width), and the coins it
-- pays in a framed reward chip at the right. Quests still pay by themselves: no Claim button is added.
local ROWS_FLAG = "questRows"
local CHIP_FILL, CHIP_EDGE = Color3.fromHex("FFF1C4"), Color3.fromHex("F2B630")
-- Switch questTint (issue 3591, Derek 2026-12-19: "the white for quests on a very light pink background doesn't mesh
-- to well"): colours only. A quest row is a soft blush card (pale at the top, a deeper blush at the bottom) in place
-- of plain white, so it sits with the pink window and still stands off its panel by the ink edge; the picture sits on
-- a white tile with a rose rim, so it reads clearly on the blush. Sizes and layout are untouched. A done row keeps its
-- green.
local TINT_FLAG = "questTint"
local TINT_TOP, TINT_BOTTOM = Color3.fromHex("FFF6F9"), Color3.fromHex("FBDCE7")
local TINT_RIM = Color3.fromHex("E58FAE")

local CRATE_TOP_FLAG = "dailyThree" -- Gameplay's switch for issue 1580 (QuestRules.THREE_FLAG): one switch, both halves
-- (issue 1738, Derek 2026-12-04: "move weekly crate progress to banner to the right of this week not directly at top
-- its too annoying") with questTabs, the weekly crate is a small banner in the tab row, right of "This week": its
-- picture with the chances badge, a bar and "2/5". The quest list starts at the top on both tabs.
local CRATE_BANNER_FLAG = "crateBanner"
local BANNER_BAR = 110 -- design px, the banner's bar
-- (switch crateRow, issue 1985, Derek 2026-12-07: "the ui for the week 0/3 crate just seems off and poorly placed
-- rework it") the weekly crate leaves the tab row and the top of the window: it is one full card on the "This week"
-- tab only, first in that tab's list, so it is seen on a phone without scrolling. Today's tab has no crate at all.
local CRATE_ROW_FLAG = "crateRow"
-- (switch weekCrateCard, Derek 2026-12-09: the weekly crate "image is glitched out ... I can't even tell what's inside
-- it because the bar is overlapping") the chances badge leaves the crate picture's corner, where it sat half under the
-- bar: the card has three clean slots, the crate picture, the words and bar, and the chances button at the right,
-- which opens the crate's list of what is inside.
local WEEK_CARD_FLAG = "weekCrateCard"
-- (questTight, issue 3780) Derek 2026-12-21: "too much space between today's quests"; "put it closer together not
-- so spaced"; "awards section of quest menu is a good example of what looks good". Today and This week rows stack
-- from the top with the row gap, as the Awards tab does, in place of RoomFill spreading them over the list.
local TIGHT_FLAG = "questTight"
local TAB_SLACK = 8 -- design px: room in a fixed tab pill for the chosen pill's outlined words (crateWeek)
local redrawNow: () -> () = function() end -- set to redraw below (a tab tap redraws)
local barWatched = false -- (questRoom)

-- (questRoom) Before a redraw: the tabs go from the title band, and it holds new ones (`on`) or its title again, with
-- the window back in its usual place.
local function holdTabs(p: Parts, on: boolean)
	local band = p.window.band
	local held = band:GetAttribute(MenuFrame.TABS_ATTR) == true
	local old = if held then band:FindFirstChild("Tabs") else nil
	if old then
		old:Destroy()
	end
	if not on then
		Window.leaveRoom(p.window)
	end
	if held ~= on then
		band:SetAttribute(MenuFrame.TABS_ATTR, if on then true else nil)
		p.window.title.Visible = not on
	end
end

-- (questRoom) Once, when the switch is first seen on: Roblox's buttons at the top left changed their width, and the
-- window stands beside them.
local function watchBar(p: Parts)
	if barWatched then
		return
	end
	barWatched = true
	game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(function()
		if p.window.layer.Visible and LiveFlags.isOn(QuestRoomRules.FLAG) then
			redrawNow()
		end
	end)
end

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

local function screenHeight(scale: number): number
	local camera = Workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else 720
	return height / scale
end

local function clear(holder: Frame)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function card(
	name: string,
	parent: Instance,
	order: number,
	height: number
): (Frame, UIStroke)
	local c = frame(name, parent)
	c.LayoutOrder = order
	c.Size = UDim2.new(1, 0, 0, height)
	c.BackgroundTransparency = 0
	c.BackgroundColor3 = Kit.WHITE
	Kit.corner(c, UDim.new(0, 16))
	local edge = Kit.stroke(c, 3)
	edge.Color = Kit.line()
	return c, edge
end

-- A column's head: "Today" with its note on the right.
local function head(parent: Frame, title: string, note: string, s: Sizes)
	local h = frame("Head", parent)
	h.LayoutOrder = 0
	h.Size = UDim2.new(1, 0, 0, s.head + 6)
	local t = words("Title", h, s.head)
	t.Size = UDim2.fromScale(1, 1)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = title
	if s.headNote > 0 then
		local n = words("Note", h, s.headNote)
		n.FontFace = Kit.BODY_FACE
		n.TextColor3 = Kit.INK_SOFT
		n.Size = UDim2.fromScale(1, 1)
		n.TextXAlignment = Enum.TextXAlignment.Right
		n.Text = note
	end
end

-- (questPictures, issue 1718) Whether Icons can draw picture `name`: it has an upload and has not failed to load.
local function pictureReady(name: string): boolean
	local image: string? = Icons.IMAGES[name]
	return image ~= nil and image ~= "" and not Icons.hasFailed(image)
end

-- The Icons name a quest's row draws: its own picture with questPictures, else the icon it always drew.
local function questIcon(id: string): string
	return QuestViewRules.picture(id, LiveFlags.isOn(QuestViewRules.PICTURES_FLAG), pictureReady)
end

local function drawQuest(
	entry: QuestViewRules.Entry,
	parent: Frame,
	order: number,
	s: Sizes,
	accent: Color3?
)
	local row, edge = card(`Quest{order}`, parent, order, s.rowH)
	if accent then
		-- (questTabs) a white card with an ink edge, on the window's panel
		edge.Color = Kit.INK
		edge.Thickness = 2
	end
	local tint = accent ~= nil and LiveFlags.isOn(TINT_FLAG)
	if entry.done then
		row.BackgroundColor3 = DONE_FILL
		edge.Color = if accent then Kit.INK else DONE_EDGE
	elseif tint then
		-- (questTint) the blush card: a white fill under a top to bottom blush gradient
		local blush = Instance.new("UIGradient")
		blush.Name = "Tint"
		blush.Rotation = 90
		blush.Color = ColorSequence.new(TINT_TOP, TINT_BOTTOM)
		blush.Parent = row
	end
	local inset = 10
	local rows = LiveFlags.isOn(ROWS_FLAG)
	local pic = frame("Pic", row)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, inset, 0.5, 0)
	pic.Size = UDim2.fromOffset(s.icon, s.icon)
	if accent then
		-- (questTabs) a calmer picture: smaller, on a soft round tile of the tab's colour
		pic.BackgroundTransparency = 0
		pic.BackgroundColor3 = if tint then Kit.WHITE else accent:Lerp(Kit.WHITE, 0.8)
		Kit.corner(pic, UDim.new(if rows then 0.22 else 0.5, 0))
		if rows or tint then
			-- (questRows) a framed tile, as the reference's badge frames; (questTint) a rose rim on the white tile
			local rim = Kit.stroke(pic, if rows then 3 else 2)
			rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			rim.Color = if tint then TINT_RIM else accent
		end
		local inner = frame("Icon", pic)
		inner.AnchorPoint = Vector2.new(0.5, 0.5)
		inner.Position = UDim2.fromScale(0.5, 0.5)
		inner.Size = UDim2.fromScale(PIC_SHARE, PIC_SHARE)
		Icons.draw(questIcon(entry.id), inner)
	else
		Icons.draw(questIcon(entry.id), pic)
	end

	-- the coins it pays, or the tick once paid
	local pays = frame("Pays", row)
	pays.AnchorPoint = Vector2.new(1, 0.5)
	pays.Position = UDim2.new(1, -inset, 0.5, 0)
	pays.Size = UDim2.fromOffset(s.paysW, s.rowH - 12)
	local paysList = list(pays, true, 4)
	paysList.HorizontalAlignment = Enum.HorizontalAlignment.Right
	paysList.VerticalAlignment = Enum.VerticalAlignment.Center
	if entry.done then
		local tick = frame("Tick", pays)
		tick.Size = UDim2.fromOffset(s.icon, s.icon)
		Icons.draw("Check", tick)
	elseif rows then
		-- (questRows) the coins in a framed chip, as the reference's reward boxes
		local side = s.rowH - 2 * inset - 4
		local chip = frame("Chip", pays)
		chip.Size = UDim2.fromOffset(math.min(s.paysW, side + 18), side)
		chip.BackgroundTransparency = 0
		chip.BackgroundColor3 = CHIP_FILL
		Kit.corner(chip, UDim.new(0, 10))
		local rim = Kit.stroke(chip, 3)
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Color = CHIP_EDGE
		local coin = frame("Coin", chip)
		coin.AnchorPoint = Vector2.new(0.5, 0)
		coin.Position = UDim2.new(0.5, 0, 0, 3)
		coin.Size = UDim2.fromOffset(s.pays + 2, s.pays + 2)
		Icons.draw("Coins", coin)
		local amount = words("Amount", chip, s.pays - 2)
		amount.AnchorPoint = Vector2.new(0.5, 1)
		amount.Position = UDim2.new(0.5, 0, 1, -2)
		amount.Size = UDim2.new(1, -4, 0, s.pays)
		amount.TextXAlignment = Enum.TextXAlignment.Center
		amount.TextColor3 = Kit.GOLD_INK
		amount.Text = tostring(entry.coins)
		if LiveFlags.isOn("menuTidy") and side < 2 * math.max(s.pays, CHIP_TEXT) + 8 then
			-- (menuTidy, issue 4372) a low row (This week on a phone): the coin beside the number, not under it
			local coinW = s.pays + 2
			chip.Size = UDim2.fromOffset(s.paysW, side)
			coin.AnchorPoint = Vector2.new(0, 0.5)
			coin.Position = UDim2.new(0, 6, 0.5, 0)
			amount.AnchorPoint = Vector2.new(0, 0.5)
			amount.Position = UDim2.new(0, coinW + 8, 0.5, 0)
			amount.Size = UDim2.new(1, -(coinW + 14), 0, math.max(s.pays, CHIP_TEXT) + 4)
		end
		Kit.shrinkToFit(amount, s.pays - 2)
	else
		local coin = frame("Coin", pays)
		coin.LayoutOrder = 1
		coin.Size = UDim2.fromOffset(s.pays + 2, s.pays + 2)
		Icons.draw("Coins", coin)
		local amount = words("Amount", pays, s.pays)
		amount.LayoutOrder = 2
		amount.TextColor3 = Kit.GOLD_INK
		amount.AutomaticSize = Enum.AutomaticSize.X
		amount.Size = UDim2.fromOffset(0, s.pays + 4)
		amount.Text = tostring(entry.coins)
	end

	-- what to do, and the bar with the count under it
	local left = inset + s.icon + 10
	local mid = frame("Middle", row)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + s.paysW + inset + 8), 1, 0)
	local midList = list(mid, false, if s.headNote > 0 then 6 else 2)
	midList.VerticalAlignment = Enum.VerticalAlignment.Center
	local say = words("Say", mid, s.say)
	say.LayoutOrder = 1
	say.FontFace = if rows then Font.fromEnum(Kit.FONT) else Kit.BODY_FACE
	say.TextXAlignment = Enum.TextXAlignment.Left
	say.Size = UDim2.new(1, 0, 0, s.say + 4)
	Kit.shrinkToFit(say, s.say)
	say.Text = entry.text
	if entry.done then
		say.TextColor3 = Kit.INK_SOFT
	end
	local prog = frame("Progress", mid)
	prog.LayoutOrder = 2
	prog.Size = UDim2.new(1, 0, 0, math.max(s.bar, s.count + 2))
	if rows then
		-- (questRows) a thicker bar across the row with its count inside, in white words with an ink outline
		local high = s.count + 6
		prog.Size = UDim2.new(1, 0, 0, high)
		local bar = frame("Bar", prog)
		bar.Size = UDim2.fromScale(1, 1)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = Kit.WHITE
		Kit.corner(bar, UDim.new(0.5, 0))
		Kit.stroke(bar, 2)
		local fill = frame("Fill", bar)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = accent or BAR_FILL
		RoundFill.set(fill, QuestViewRules.fill(entry)) -- (barRound) inside the round ends
		Kit.corner(fill, UDim.new(0.5, 0))
		local count = Kit.outlined("Count", bar)
		count.AnchorPoint = Vector2.new(0.5, 0.5)
		count.Position = UDim2.fromScale(0.5, 0.5)
		count.TextSize = s.count
		count.ZIndex = 2
		count.Text = QuestViewRules.progressText(entry)
		return
	end
	local n = words("Count", prog, s.count)
	n.AnchorPoint = Vector2.new(1, 0.5)
	n.Position = UDim2.fromScale(1, 0.5)
	n.AutomaticSize = Enum.AutomaticSize.X
	n.Size = UDim2.fromOffset(0, s.count + 2)
	n.TextColor3 = Kit.INK_SOFT
	n.Text = QuestViewRules.progressText(entry)
	if accent then
		n.TextColor3 = Kit.INK
	end
	local track = frame("Bar", prog)
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.fromScale(0, 0.5)
	track.Size = UDim2.new(1, -(s.count * 4 + 10), 0, s.bar) -- room for "20 / 20"
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = Kit.WHITE
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2)
	local fill = frame("Fill", track)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = accent or BAR_FILL
	RoundFill.set(fill, QuestViewRules.fill(entry)) -- (barRound) inside the round ends
	Kit.corner(fill, UDim.new(0.5, 0))
end

-- (cratePics, issue 1937) The weekly crate's picture: its crate type's own, or the gift box while there is none.
local function weekCratePic(): string
	local pic = CrateRules.icon(QuestRules.weekCrate(LiveFlags.isOn))
	return if pic == CrateRules.PLAIN_ICON then "Gift" else pic
end

local function drawCrate(parent: Frame, order: number, s: Sizes, weekly: { QuestViewRules.Entry })
	local box, edge = card("Crate", parent, order, s.crateH)
	box.BackgroundColor3 = Kit.WHITE
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Color = ColorSequence.new(BIG_TOP, Kit.WHITE)
	tint.Parent = box
	edge.Color = BIG_EDGE
	local inset = 10
	local gift = frame("Pic", box)
	gift.AnchorPoint = Vector2.new(0, 0.5)
	gift.Position = UDim2.new(0, inset, 0.5, 0)
	gift.Size = UDim2.fromOffset(s.crateIcon, s.crateIcon)
	Icons.draw(weekCratePic(), gift, crateTaken)

	local buttonW = 0
	if crateTaken then
		-- this week's crate is taken: a tick where the chance button was
		buttonW = s.crateIcon + inset
		local tick = frame("Tick", box)
		tick.AnchorPoint = Vector2.new(1, 0.5)
		tick.Position = UDim2.new(1, -inset, 0.5, 0)
		tick.Size = UDim2.fromOffset(s.crateIcon, s.crateIcon)
		Icons.draw("Check", tick)
	elseif
		canSeeChances
		and LiveFlags.isOn(OddsBadge.FLAG)
		and not LiveFlags.isOn(WEEK_CARD_FLAG)
	then
		-- (oddsCorner, issue 1501) a small badge in the crate picture's corner, not a big square beside the row
		local chances = OddsBadge.attach(gift, s.crateIcon, "See the chances in the crate")
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, QuestRules.weekCrate(LiveFlags.isOn))
			end
		end)
	elseif canSeeChances then
		local size = Kit.tapSize(s.chances)
		buttonW = size + inset
		local chances = Instance.new("TextButton")
		chances.Name = "Chances"
		chances.AnchorPoint = Vector2.new(1, 0.5)
		chances.Position = UDim2.new(1, -inset, 0.5, 0)
		chances.Size = UDim2.fromOffset(size, size)
		chances.BackgroundColor3 = Kit.WHITE
		chances.AutoButtonColor = true
		chances.Text = ""
		Kit.corner(chances, UDim.new(0, 14))
		local ring = Kit.stroke(chances, 3)
		ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		chances:SetAttribute("Hint", "See the chances in the crate")
		chances.Parent = box
		local dice = frame("Pic", chances)
		dice.AnchorPoint = Vector2.new(0.5, 0.5)
		dice.Position = UDim2.fromScale(0.5, 0.5)
		dice.Size = UDim2.fromScale(0.7, 0.7)
		Icons.draw(Icons.oddsIcon(), dice)
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, QuestRules.weekCrate(LiveFlags.isOn))
			end
		end)
	end

	local left = inset + s.crateIcon + 12
	local mid = frame("Middle", box)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(1, -(left + buttonW + inset), 1, 0)
	local midList = list(mid, false, 4)
	midList.VerticalAlignment = Enum.VerticalAlignment.Center
	local title = words("Title", mid, s.crateTitle)
	title.LayoutOrder = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Size = UDim2.new(1, 0, 0, s.crateTitle + 4)
	title.Text = QuestViewRules.CRATE_TITLE
	if s.crateLine > 0 then
		local line = words("Line", mid, s.crateLine)
		line.LayoutOrder = 2
		line.FontFace = Kit.BODY_FACE
		line.TextColor3 = Kit.INK_SOFT
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.Size = UDim2.new(1, 0, 0, s.crateLine + 4)
		Kit.shrinkToFit(line, s.crateLine)
		local kind = QuestRules.weekCrate(LiveFlags.isOn)
		line.Text = QuestViewRules.crateLine(
			crateTaken,
			if kind == QuestRules.WEEK_CRATE then nil else CrateRules.nameOf(kind)
		)
	end
	if LiveFlags.isOn(QuestViewRules.TABS_FLAG) then
		-- (questTabs) one clear bar with the count in words, in place of the pips
		local done, total, say = QuestViewRules.crateCount(weekly, crateTaken)
		local bar = frame("Bar", mid)
		bar.LayoutOrder = 3
		bar.Size = UDim2.new(1, 0, 0, s.bar)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = Kit.WHITE
		Kit.corner(bar, UDim.new(0.5, 0))
		Kit.stroke(bar, 2)
		local fill = frame("Fill", bar)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = WEEK_ACCENT
		RoundFill.set(fill, if total > 0 then done / total else 0) -- (barRound) inside the round ends
		Kit.corner(fill, UDim.new(0.5, 0))
		local count = words("Count", mid, s.count)
		count.LayoutOrder = 4
		count.FontFace = Kit.BODY_FACE
		count.TextXAlignment = Enum.TextXAlignment.Left
		count.Size = UDim2.new(1, 0, 0, s.count + 4)
		Kit.shrinkToFit(count, s.count)
		count.Text = say
		return
	end
	-- one pip per weekly quest, green once done
	local pips = frame("Pips", mid)
	pips.LayoutOrder = 3
	pips.Size = UDim2.new(1, 0, 0, s.pip)
	list(pips, true, 6)
	for index, entry in weekly do
		local pip = frame(`Pip{index}`, pips)
		pip.LayoutOrder = index
		pip.Size = UDim2.fromOffset(s.pip, s.pip)
		pip.BackgroundTransparency = 0
		pip.BackgroundColor3 = if entry.done or crateTaken then BAR_FILL else Kit.WHITE
		Kit.corner(pip, UDim.new(0.5, 0))
		Kit.stroke(pip, 3)
	end
end

-- (crateBanner) a tab pill's words' width at its text size (the pill sizes itself to them)
local function measureTab(text: string): number
	return math.ceil(
		game:GetService("TextService"):GetTextSize(text, 20, Kit.FONT, Vector2.new(1000, 100)).X
	)
end

-- (crateBanner) the weekly crate as a small banner at the right end of the tab row.
local function drawCrateBanner(
	tabs: Frame,
	s: Sizes,
	high: number,
	weekly: { QuestViewRules.Entry }
)
	local done, total = QuestViewRules.crateCount(weekly, crateTaken)
	local push = frame("BannerPush", tabs) -- sized by the caller, so the banner sits at the row's right end
	push.LayoutOrder = 4
	push.Size = UDim2.fromOffset(0, 1)
	local banner = frame("CrateBanner", tabs)
	banner.LayoutOrder = 5
	banner.BackgroundTransparency = 0
	banner.BackgroundColor3 = Kit.WHITE
	Kit.corner(banner, UDim.new(0, 14))
	local edge = Kit.stroke(banner, 2)
	-- (crateWeek) the banner wears the "This week" tab's lilac, so it reads as that tab's crate
	edge.Color = if LiveFlags.isOn("crateWeek") then WEEK_ACCENT else BIG_EDGE
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	banner:SetAttribute("Says", `Weekly crate: {done} of {total} weekly quests done`)
	local pic = high - 8
	local gift = frame("Pic", banner)
	gift.AnchorPoint = Vector2.new(0, 0.5)
	gift.Position = UDim2.new(0, 6, 0.5, 0)
	gift.Size = UDim2.fromOffset(pic, pic)
	Icons.draw(weekCratePic(), gift, crateTaken)
	if not crateTaken and canSeeChances and LiveFlags.isOn(OddsBadge.FLAG) then
		-- the chances stay one tap away, before anything is won (rule 9)
		local chances = OddsBadge.attach(gift, pic, "See the chances in the crate")
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, QuestRules.weekCrate(LiveFlags.isOn))
			end
		end)
	end
	local left = 6 + pic + 10
	local mid = frame("Middle", banner)
	mid.Position = UDim2.fromOffset(left, 0)
	mid.Size = UDim2.new(0, BANNER_BAR, 1, 0)
	local midList = list(mid, false, 3)
	midList.VerticalAlignment = Enum.VerticalAlignment.Center
	local bar = frame("Bar", mid)
	bar.LayoutOrder = 1
	bar.Size = UDim2.new(1, 0, 0, s.bar)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = Kit.WHITE
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2)
	local fill = frame("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = if crateTaken then BAR_FILL else WEEK_ACCENT
	RoundFill.set(fill, if total > 0 then done / total else 0) -- (barRound) inside the round ends
	Kit.corner(fill, UDim.new(0.5, 0))
	local count = words("Count", mid, s.count)
	count.LayoutOrder = 2
	count.FontFace = Kit.BODY_FACE
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.Size = UDim2.new(1, 0, 0, s.count + 4)
	-- (crateWeek, issue 1891, Derek 2026-12-06: "the crate shows in both weekly / daily its not obvious which its
	-- for") the banner says whose crate it is: "Week 1/3"
	count.Text = if crateTaken
		then "Got it!"
		elseif LiveFlags.isOn("crateWeek") then `Week {done}/{total}`
		else `{done}/{total}`
	Kit.shrinkToFit(count, s.count)
	local wide = left + BANNER_BAR + 10
	banner.Size = UDim2.fromOffset(wide, high)
	return push, wide
end

-- (questTabs) one tab pill: filled with its accent when chosen, else white with an ink edge.
local function tabPill(
	parent: Frame,
	key: Tab,
	label: string,
	accent: Color3,
	order: number,
	scale: number
): TextButton
	local chosen = tab == key
	local pill = Instance.new("TextButton")
	pill.Name = if key == "today"
		then "TabToday"
		elseif key == "week" then "TabWeek"
		elseif key == "awards" then "TabAwards"
		elseif key == "titles" then "TabTitles"
		else "TabPass"
	pill.LayoutOrder = order
	pill.AutoButtonColor = true
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, math.max(TAB_H, math.ceil(MIN_TAP / scale)))
	pill.BackgroundColor3 = if chosen then accent else Kit.WHITE
	pill.Font = Kit.FONT
	pill.TextSize = 20
	pill.TextColor3 = if chosen then Kit.WHITE else Kit.INK
	pill.Text = label
	Kit.minText(pill)
	Kit.corner(pill, UDim.new(0.5, 0))
	local edge = Kit.stroke(pill, 3)
	edge.Color = Kit.INK
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
	pad.Parent = pill
	-- (crateWeek, issue 1891, Derek 2026-12-06: the crate "moves depending on which tab your in") the chosen pill's
	-- outlined words made it a little wider than the plain one, which pushed the banner: both pills keep one fixed
	-- width, whichever is chosen
	if LiveFlags.isOn("crateWeek") and LiveFlags.isOn(CRATE_BANNER_FLAG) then
		pill.AutomaticSize = Enum.AutomaticSize.None
		pill.Size = UDim2.fromOffset(
			measureTab(label) + 36 + TAB_SLACK,
			math.max(TAB_H, math.ceil(MIN_TAP / scale))
		)
	end
	pill.Parent = parent
	pill.Activated:Connect(function()
		if tab ~= key then
			tab = key
			redrawNow()
		end
	end)
	return pill
end

-- A pill's picture: a fixed width pill with no padding, the picture at its left, the word beside it.
local function pillPic(pill: TextButton, picture: string, scale: number)
	local high = math.max(TAB_H, math.ceil(MIN_TAP / scale))
	local pic = high - 14
	local label = pill.Text
	local textW = measureTab(label)
	local pad = pill:FindFirstChildOfClass("UIPadding")
	if pad then
		pad:Destroy()
	end
	pill.AutomaticSize = Enum.AutomaticSize.None
	pill.Size = UDim2.fromOffset(14 + pic + 6 + textW + 18 + TAB_SLACK, high)
	pill.Text = ""
	local icon = frame("Pic", pill)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 14, 0.5, 0)
	icon.Size = UDim2.fromOffset(pic, pic)
	Icons.draw(picture, icon)
	local word = words("Label", pill, 20)
	word.Position = UDim2.fromOffset(14 + pic + 6, 0)
	word.Size = UDim2.new(0, textW + TAB_SLACK, 1, 0)
	word.TextXAlignment = Enum.TextXAlignment.Left
	word.TextColor3 = pill.TextColor3
	word.Text = label
	if select(2, Kit.screenScale()) then
		Kit.keepSmall(word, 20) -- (bigTextTrue, issue 4512) as wide as the pill was measured for
	end
end

-- (questPassAwards, issue 2215) the Awards and Pass pills: a picture before the word, so they read from the picture
-- alone, and a red dot with the count while stars or pass rewards wait.
local function extraPill(parent: Frame, key: Tab, order: number, scale: number, inBand: boolean)
	local accent, picture, label = QuestTabs.awardsPill()
	if key == "titles" then
		accent, picture, label = QuestTabs.TITLES_ACCENT, "Crown", QuestTabsViewRules.TITLES
	elseif key == "pass" then
		accent, picture, label =
			QuestTabs.PASS_ACCENT, PawLess.icon("quests"), QuestTabsViewRules.PASS
	end
	local pill = tabPill(parent, key, label, accent, order, scale)
	pillPic(pill, picture, scale)
	local waiting = QuestTabs.waiting(key)
	if waiting > 0 then
		local d = frame("Dot", pill)
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.new(1, -4, 0, if inBand then ROOM.dot else 2)
		local dotText = QuestTabsViewRules.dotText(waiting)
		-- a round dot for one digit, a pill for "9+" (the UI gate's pillfit at 667 x 375, issue 2533)
		d.Size = UDim2.fromOffset(22 + (#dotText - 1) * 12, 22)
		d.BackgroundTransparency = 0
		d.BackgroundColor3 = Color3.fromHex("E5484D")
		d.ZIndex = 5
		Kit.corner(d, UDim.new(0.5, 0))
		Kit.stroke(d, 2).Color = Kit.WHITE
		-- (issue 3623) the count keeps its size at a larger Roblox text size: it must stay inside the round dot
		local n = words("Count", d, Kit.keepText(14))
		Kit.keepSmall(n, 14) -- (bigTextTrue, issue 4512)
		n.Size = UDim2.fromScale(1, 1)
		n.TextColor3 = Kit.WHITE
		n.ZIndex = 6
		n.Text = dotText
	end
end

-- (questTabs, questCards) The tab row at the top of column `p.today`: the pills `drawPills` puts in it, then Awards and
-- Pass where `shownTabs` has them, and the Claim all at its right end. (questRoom) With `band` the row stands in the title
-- band, before the X. Returns the row, the award stars its Claim all
-- claims (nil without one) and the width it may fill.
local function tabRow(
	p: Parts,
	shownTabs: { Tab },
	colW: number,
	scale: number,
	drawPills: (tabs: Frame) -> (),
	band: number?
): (Frame, number?, number)
	local tabs = frame("Tabs", if band then p.window.band else p.today)
	tabs.LayoutOrder = -2
	tabs.Size = UDim2.new(1, 0, 0, math.max(TAB_H, math.ceil(MIN_TAP / scale)))
	list(tabs, true, if band then ROOM.gap else 10).VerticalAlignment =
		Enum.VerticalAlignment.Center
	if band then
		tabs.Position = UDim2.fromOffset(band, ROOM.bandAir)
		tabs.Size = UDim2.new(1, -band, 0, tabs.Size.Y.Offset)
	end
	drawPills(tabs)
	for index, key in shownTabs do
		if key ~= "today" and key ~= "week" then
			extraPill(tabs, key :: Tab, 2 + index, scale, band ~= nil)
		end
	end
	-- (questClaimRow, issue 3780) the Claim all at the right end of the tab row, on every tab, while two or more
	-- award stars wait (one is enough with questClaimOne, issue 3910): a spacer pushes it right; where the row is too short for its words it is the gift and count
	local rowAll = QuestTabs.rowClaimAll()
	local rowW = colW - (if band then ROOM.close - band else SmallFit.closeRoom())
	if rowAll then
		local tabH = math.max(TAB_H, math.ceil(MIN_TAP / scale))
		local used = 0
		local pills = 0
		for _, child in tabs:GetChildren() do
			if child:IsA("TextButton") then
				pills += 1
				used += if child.AutomaticSize == Enum.AutomaticSize.X
					then measureTab(child.Text) + 36
					else child.Size.X.Offset
			end
		end
		-- the list's gaps (the spacer adds one), the pills' outlines and room for words drawn wider than measured
		-- (questRoom) the band's pills all have a set width, so theirs needs no room for wider words
		local gaps = if band then pills * ROOM.gap + 6 else pills * 10 + 6 + 12
		-- (questRoom) the 10 the button needs beside it below counts here too, or it was too wide by a hair and went
		local bare = rowW - used - gaps - (if band then 10 else 0) < ClaimAllButton.topWidth(tabH)
		local claimW = if bare
			then ClaimAllButton.bareWidth(tabH)
			else ClaimAllButton.topWidth(tabH)
		local fits = rowW - used - gaps - claimW - 10 >= 0
		QuestTabs.setRowFits(fits)
		if fits then
			local push = frame("Push", tabs)
			push.LayoutOrder = 90
			push.Size = UDim2.fromOffset(rowW - used - gaps - claimW - 10, 1)
			-- the holder 6 px taller than the row, so the button is the full tap height (its outline draws outside)
			ClaimAllButton.drawTop(tabs, 91, tabH, tabH + 6, rowAll, QuestTabs.claimAll, bare)
		end
	else
		QuestTabs.setRowFits(true)
	end
	return tabs, rowAll, rowW
end

-- (questTabs) The window as two tabs in one column: the tab row, the tab's reset line, then its cards.
local function redrawTabs(p: Parts, s: Sizes, scale: number, short: boolean)
	local width = math.min(
		Window.wide(if short then TABS_WIDTH.short else TABS_WIDTH.full, p.window),
		Kit.screenWidth(scale) - SCREEN_MARGIN
	)
	-- (roomFill) what the card holds is taken away to be drawn again: its room is not read until Window.filled
	Window.fillPause(p.window)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad
	local colW = width - 2 * s.pad
	local daily, weekly = QuestViewRules.split(entries)
	-- (questPassAwards) Awards while the server sent tracks, Pass while a season runs
	local extra = LiveFlags.isOn(QuestTabsViewRules.FLAG)
	local shownTabs = QuestTabsViewRules.tabs(
		extra,
		#weekly > 0,
		QuestTabs.hasAwards(),
		QuestTabs.hasPass(),
		LiveFlags.isOn(QuestTabsViewRules.PASS_BUTTON), -- (passButton) the pass has its own button instead
		QuestTabs.hasTitles()
	)
	tab = QuestTabsViewRules.pick(shownTabs, tab)
	local other = tab ~= "today" and tab ~= "week"
	clear(p.today)
	clear(p.week)
	p.week.Visible = false
	p.today.Size = UDim2.fromOffset(colW, 0)
	-- (leakQuests, issue 4031) the same pile-up as in the two column window (issue 3433), which this tabbed one
	-- replaced before that fix went live: clear leaves the layout, so every redraw added one more to the column
	local kept = if LiveFlags.isOn("leakQuests") then p.today:FindFirstChild("List") else nil
	if kept and kept:IsA("UIListLayout") then
		(kept :: UIListLayout).Padding = UDim.new(0, s.rowGap)
	else
		list(p.today, false, s.rowGap).Name = "List"
	end

	local tabs, rowAll, rowW = tabRow(p, shownTabs, colW, scale, function(row)
		-- (questTabPics, issue 4268, off by default) a sun on Today and a calendar on This week, as Awards and Pass
		-- have their pictures: every tab reads from its picture alone
		local tabPics = LiveFlags.isOn("questTabPics")
		local todayPill = tabPill(row, "today", QuestViewRules.TODAY, TODAY_ACCENT, 1, scale)
		if tabPics then
			pillPic(todayPill, "Sun", scale)
		end
		if #weekly > 0 then
			local weekPill = tabPill(row, "week", QuestViewRules.WEEK, WEEK_ACCENT, 2, scale)
			if tabPics then
				pillPic(weekPill, "Calendar", scale)
			end
		end
	end)
	-- (crateBanner) the weekly crate in the tab row's right end; the reset line then has a line of its own.
	-- (questPassAwards) with four tabs the row has no room for it: the crate is the This week card (crateRow).
	local crateRow = LiveFlags.isOn(CRATE_ROW_FLAG) or extra
	local banner = #weekly > 0 and LiveFlags.isOn(CRATE_BANNER_FLAG) and not crateRow
	if banner then
		local push, wide =
			drawCrateBanner(tabs, s, math.max(TAB_H, math.ceil(MIN_TAP / scale)), weekly)
		local used = wide + 3 * 10 + 6 -- the gaps and the banner's edge
		local slack = if LiveFlags.isOn("crateWeek") then TAB_SLACK else 0
		for _, child in tabs:GetChildren() do
			if child:IsA("TextButton") then
				used += measureTab(child.Text) + 36 + slack
			end
		end
		push.Size = UDim2.fromOffset(math.max(0, colW - 10 - used), 1)
	end
	local cardRoom = SmallFit.cardRoom()
	-- (smallFit, issue 3888) and on a small phone with the award tabs too, while no Claim all needs the row's end
	local pillsW = 0
	for _, child in tabs:GetChildren() do
		if child:IsA("TextButton") then
			pillsW += 10 + (if child.AutomaticSize == Enum.AutomaticSize.X
				then measureTab(child.Text) + 36 + TAB_SLACK
				else child.Size.X.Offset)
		end
	end
	local noteFits = cardRoom ~= nil and rowAll == nil and rowW - pillsW >= NOTE_LEAST
	local noteInRow = short and not banner and (not extra or noteFits)

	-- on a short screen the reset line sits in the tab row, so the cards keep the room
	local note = words("Resets", if noteInRow then tabs else p.today, s.count)
	note.LayoutOrder = if noteInRow then 3 else -1
	note.FontFace = Kit.BODY_FACE
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Size = if noteInRow
		then UDim2.fromOffset(if noteFits then rowW - pillsW else colW - 300, s.count + 6)
		else UDim2.new(1, 0, 0, s.count + 6)
	if noteInRow then
		note.TextXAlignment = Enum.TextXAlignment.Right
		Kit.shrinkToFit(note, s.count)
	end
	note.Text = if tab == "today"
		then QuestViewRules.TODAY_NOTE
		elseif tab == "awards" then QuestTabsViewRules.AWARDS_NOTE
		elseif tab == "pass" or tab == "titles" then ""
		else QuestViewRules.weekLeft(os.time())
	note.TextColor3 = if tab == "today"
		then TODAY_ACCENT:Lerp(Kit.INK, 0.5)
		elseif tab == "awards" then (QuestTabs.awardsPill()):Lerp(Kit.INK, 0.5)
		elseif tab == "pass" then QuestTabs.PASS_ACCENT:Lerp(Kit.INK, 0.5)
		else WEEK_ACCENT:Lerp(Kit.INK, 0.5)
	-- issue 2735: the line keeps its place on every tab (the Pass tab's is empty), so the window never changes height
	note.Visible = true

	-- the cards scroll inside the window when they outgrow a short screen (the tab row and reset line stay put)
	local camera = Workspace.CurrentCamera
	local screenH = (if camera then camera.ViewportSize.Y else 720) / scale
	local tabsH = math.max(TAB_H, math.ceil(MIN_TAP / scale))
	local room = math.floor(
		screenH
			- TOPBAR / scale
			- CLEAR * 2
			- s.band
			- s.pad * 2
			- tabsH
			- (if noteInRow or not note.Visible then 0 else s.count + 6)
			- 2 * s.rowGap
	)
	if cardRoom then
		-- (smallFit) the whole height under the top bar, the X tucked into the corner, as the Rewards window does
		room = math.max(
			room,
			cardRoom
				- p.window.band.Size.Y.Offset
				- (s.pad * 2 - 4)
				- tabsH
				- (if noteInRow then 0 else s.count + 6 + s.rowGap)
				- s.rowGap
		)
	end
	-- (dailyThree, issue 1580, Derek 2026-12-03: the weekly crate at the top of the menu) the crate card sits over the
	-- cards on both tabs and never scrolls away, so the week's prize is the first thing in the window
	local crateTop = #weekly > 0 and LiveFlags.isOn(CRATE_TOP_FLAG) and not banner and not crateRow
	local topCrate: Sizes = s
	if short then
		topCrate = table.clone(s)
		topCrate.crateH = s.crateH - 6
	end
	if crateTop then
		local box = frame("CrateTop", p.today)
		box.LayoutOrder = 0
		box.Size = UDim2.new(1, 0, 0, topCrate.crateH + 6)
		local boxPad = Instance.new("UIPadding")
		boxPad.PaddingLeft, boxPad.PaddingRight = UDim.new(0, 3), UDim.new(0, 10)
		boxPad.PaddingTop = UDim.new(0, 3)
		boxPad.Parent = box
		list(box, false, 0)
		drawCrate(box, 0, topCrate, weekly)
		room -= topCrate.crateH + 6 + s.rowGap
	end
	local cards = Instance.new("ScrollingFrame")
	cards.Name = "Cards"
	cards.LayoutOrder = 1
	cards.BackgroundTransparency = 1
	cards.BorderSizePixel = 0
	cards.ScrollBarThickness = 8
	cards.ScrollBarImageColor3 = Kit.INK_SOFT
	cards.ScrollingDirection = Enum.ScrollingDirection.Y
	cards.Parent = p.today
	local cardsPad = Instance.new("UIPadding") -- room for the cards' outlines inside the list's edge
	cardsPad.PaddingLeft, cardsPad.PaddingRight = UDim.new(0, 3), UDim.new(0, 10)
	cardsPad.PaddingTop, cardsPad.PaddingBottom = UDim.new(0, 3), UDim.new(0, 3)
	cardsPad.Parent = cards
	list(cards, false, s.rowGap)
	local function contentOf(key: Tab): number
		if key ~= "today" and key ~= "week" then
			return QuestTabs.height(key, s)
		end
		local shown = if key == "today" then #daily else #weekly
		local rowH = if key == "week" and short then s.rowH - 12 else s.rowH
		return shown * rowH
			+ (if key == "week"
					and not crateTop
					and not banner
				then (if short then s.crateH - 6 else s.crateH) + s.rowGap
				else 0)
			+ math.max(shown - 1, 0) * s.rowGap
			+ 6
	end
	local contentH = contentOf(tab)
	-- issue 2735: the list is as tall as the tallest tab's (up to the room), so the window keeps one height and the
	-- tab row stays under the finger from tab to tab
	local tallest = contentH
	-- (questTight) the Today and This week lists set the height, close rows with no band under them; the Awards and
	-- Pass tabs scroll inside that height
	local tight = LiveFlags.isOn(TIGHT_FLAG)
	if tight then
		tallest = 0
	end
	for _, key in shownTabs do
		if not tight or key == "today" or key == "week" then
			tallest = math.max(tallest, contentOf(key :: Tab))
		end
	end
	local rowH = if tab == "week" and short then s.rowH - 12 else s.rowH
	cards.Size = UDim2.new(1, 0, 0, math.max(rowH + 6, math.min(tallest, room)))
	cards.CanvasSize = UDim2.fromOffset(0, contentH)
	-- (tabRowStill, issue 2763) windowBig grows the list for the tallest tab on every tab, so the height stays
	cards:SetAttribute(Window.TALLEST_ATTR, tallest)
	cards.ScrollingEnabled = contentH > room
	local holder: Frame = cards :: any
	-- (roomFill, issue 3646) the list grows into the room its tab group's frame leaves under it, and its rows spread
	-- over a list taller than they are (the tallest tab's, the frame's), so no blank band shows under the last row
	-- (questTight) no growing into the frame's room either: the rows would sit over a blank band
	local fill = if tight then 0 else RoomFill.spare(p.window)
	if fill > 0 then
		cards.Size = UDim2.new(1, 0, 0, cards.Size.Y.Offset + fill)
	end
	Window.filled(p.window, fill)
	if tight then
		cards.ScrollingEnabled = contentH > cards.Size.Y.Offset
	else
		RoomFill.spread(cards)
	end
	if other then
		QuestTabs.draw(tab, holder, s)
	elseif tab == "today" then
		for index, entry in daily do
			drawQuest(entry, holder, index, s, TODAY_ACCENT)
		end
		if #daily == 0 and RoomFill.on() then
			-- (roomFill) no quests yet (they come with the next day): a picture and its words, not a blank list
			RoomFill.note(
				holder,
				"Quests",
				"No quests right now",
				colW - 13,
				cards.Size.Y.Offset - 6,
				s.count + 2
			)
		end
	else
		-- on a short screen the week's rows are a little lower, so the crate card and every row fit
		local rows: Sizes = s
		if short then
			rows = table.clone(s)
			rows.rowH = s.rowH - 12
			rows.crateH = s.crateH - 6
		end
		if not crateTop and not banner then
			drawCrate(holder, 0, rows, weekly)
		end
		for index, entry in weekly do
			drawQuest(entry, holder, index, rows, WEEK_ACCENT)
		end
	end
end

-- (questCards) The window like Derek's picture: the tab row, then Daily and Weekly side by side, or with no room for
-- two columns (a small phone, large text) the one list its Daily or Weekly tab shows. The area under the tab row has one
-- height on every tab, so the window never changes size.
local function redrawCards(p: Parts, scale: number, short: boolean)
	local s: Sizes = if short then SIZES.short else SIZES.full
	local c = QuestCards.sizes(short)
	-- (questRoom, issue 5340) on a phone: the box the window fills, beside Roblox's buttons where two columns fit there
	local roomW: number?, roomH, beside = nil, 0, false
	if LiveFlags.isOn(QuestRoomRules.FLAG) then
		watchBar(p)
		local slim = QuestCards.sizes(short, true)
		roomW, roomH, beside =
			Window.takeRoom(p.window, 2 * (QuestCards.least(slim) + slim.colGap + ROOM.pad) + 4)
		if beside then
			c = slim
			s = table.clone(s)
			s.pad = ROOM.pad
		end
	end
	local daily, weekly = QuestViewRules.split(entries)
	if LiveFlags.isOn(QuestCardViewRules.RARITY_FLAG) then
		daily = QuestCardViewRules.byRarity(daily)
		weekly = QuestCardViewRules.byRarity(weekly)
	end
	local between = 2 * c.colGap + 4 -- the line between the columns and its gaps
	local width, room2 = QuestCardViewRules.width(
		Window.wide(if short then CARDS_WIDTH.short else CARDS_WIDTH.full, p.window),
		QuestCards.least(c),
		2 * s.pad + between,
		if roomW then roomW else Kit.screenWidth(scale) - SCREEN_MARGIN
	)
	local bandTabs: number? = nil
	local band = p.window.band
	if roomW then
		width = roomW
		bandTabs = s.pad + 2
		s = table.clone(s)
		s.band = math.max(TAB_H, math.ceil(MIN_TAP / scale)) + 2 * ROOM.bandAir
	end
	holdTabs(p, roomW ~= nil)
	local two = room2 and #weekly > 0
	Window.fillPause(p.window)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad,
		pad,
		UDim.new(0, if roomW then ROOM.top else s.pad - 4),
		if roomW then UDim.new(0, ROOM.foot) else pad
	local colW = width - 2 * s.pad
	local halfW = math.floor((colW - between) / 2)
	local shownTabs = QuestTabsViewRules.tabs(
		LiveFlags.isOn(QuestTabsViewRules.FLAG),
		#weekly > 0 and not two,
		QuestTabs.hasAwards(),
		QuestTabs.hasPass(),
		LiveFlags.isOn(QuestTabsViewRules.PASS_BUTTON),
		QuestTabs.hasTitles()
	)
	tab = QuestTabsViewRules.pick(shownTabs, tab)
	local columns = two and tab == "today"
	-- the columns stay from one drawing to the next while the window, the screen and the number of quests are the same:
	-- only the cards that say something new are made again
	local look =
		`{colW}|{scale}|{short}|{beside}|{screenHeight(scale)}|{Comfort.textAdded()}|{#daily}|{#weekly}`
	local keep = columns and QuestCards.look(p.today) == look
	QuestCards.fresh(dayEnds, keep)
	-- (titlesTab) a title worn far down the list is drawn again in the same place, not from the top
	local was = p.today:FindFirstChild("Cards")
	local stay = if was
			and was:IsA("ScrollingFrame")
			and was:GetAttribute("Tab") == "titles"
			and not justOpened
		then was.CanvasPosition
		else nil
	for _, child in p.today:GetChildren() do
		if child:IsA("GuiObject") and not (keep and child.Name == "Columns") then
			child:Destroy()
		end
	end
	clear(p.week)
	p.week.Visible = false
	p.today.Size = UDim2.fromOffset(colW, 0)
	local kept = p.today:FindFirstChild("List")
	if kept and kept:IsA("UIListLayout") then
		(kept :: UIListLayout).Padding = UDim.new(0, s.rowGap)
	else
		list(p.today, false, s.rowGap).Name = "List"
	end

	local tabs, rowAll, rowW = tabRow(p, shownTabs, colW, scale, function(row)
		if two then
			local pill = tabPill(row, "today", QuestCardViewRules.QUESTS, TODAY_ACCENT, 1, scale)
			pillPic(pill, "Quests", scale)
			return
		end
		pillPic(
			tabPill(row, "today", QuestCardViewRules.DAILY, TODAY_ACCENT, 1, scale),
			"Sun",
			scale
		)
		if #weekly > 0 then
			pillPic(
				tabPill(row, "week", QuestCardViewRules.WEEKLY, WEEK_ACCENT, 2, scale),
				"Calendar",
				scale
			)
		end
	end, bandTabs)
	local tabsH = tabs.Size.Y.Offset

	-- the line under the tabs: the time to the reset, or what the Awards are. The two columns have the times in their
	-- heads. On a short screen it sits in the tab row where there is room
	local pillsW = 0
	for _, child in tabs:GetChildren() do
		if child:IsA("TextButton") then
			pillsW += 10 + child.Size.X.Offset
		end
	end
	local noteInRow = short and rowAll == nil and rowW - pillsW >= NOTE_LEAST
	local noteH = if noteInRow then 0 else s.count + 6 + s.rowGap
	local noted = not columns and tab ~= "titles" -- (titlesTab) its top card says it, so its list takes the room
	if noted then
		local note = words("Resets", if noteInRow then tabs else p.today, s.count)
		note.LayoutOrder = if noteInRow then 80 else -1
		note.FontFace = Kit.BODY_FACE
		note.TextXAlignment = if noteInRow
			then Enum.TextXAlignment.Right
			else Enum.TextXAlignment.Left
		note.Size = if noteInRow
			then UDim2.fromOffset(rowW - pillsW, s.count + 6)
			else UDim2.new(1, 0, 0, s.count + 6)
		Kit.shrinkToFit(note, s.count)
		local accent = if tab == "week"
			then WEEK_ACCENT
			elseif tab == "awards" then (QuestTabs.awardsPill())
			elseif tab == "pass" then QuestTabs.PASS_ACCENT
			else TODAY_ACCENT
		note.TextColor3 = accent:Lerp(Kit.INK, 0.5)
		if tab == "today" then
			QuestCards.time(note, "day", QuestCardViewRules.DAILY_NEXT)
		elseif tab == "week" then
			QuestCards.time(note, "week", QuestCardViewRules.WEEKLY_NEXT)
		else
			note.Text = if tab == "awards" then QuestTabsViewRules.AWARDS_NOTE else ""
		end
	end

	-- the area under the tab row: as tall as the longer quest list, up to the room of the screen
	local room = screenHeight(scale)
		- TOPBAR / scale
		- CLEAR * 2
		- s.band
		- s.pad * 2
		- tabsH
		- s.rowGap
	local cardRoom = SmallFit.cardRoom()
	if roomW then
		room = roomH - band.Size.Y.Offset - ROOM.top - ROOM.foot
	elseif cardRoom then
		room = math.max(
			room,
			cardRoom - p.window.band.Size.Y.Offset - (s.pad * 2 - 4) - tabsH - s.rowGap
		)
	end
	local crateNeed = QuestRules.dailyCrateAt(#daily, CosmeticCrateRules.DAILY_AT)
	local crateDone = math.min(QuestViewRules.doneCount(daily), crateNeed)
	-- (dailyCrateClear, issue 5197) once it is earned its card goes and the quests move up, until the next day's
	local dailyCrate = CosmeticCrateRules.on()
		and #daily > 0
		and not (crateDone >= crateNeed and LiveFlags.isOn("dailyCrateClear"))
	local longest = math.max(
		QuestCards.height(#daily + (if dailyCrate then 1 else 0), c),
		if #weekly > 0 then QuestCards.height(#weekly + 1, c) else 0
	)
	local most = longest + (if two then QuestCards.headHeight(c) else noteH)
	local over = if columns then QuestCards.headHeight(c) elseif noted then noteH else 0
	local high = math.max(c.card + 6, math.floor(math.min(most, room)) - over)
	local weekList: ScrollingFrame? = nil
	local scroll: ScrollingFrame
	if columns then
		local left: ScrollingFrame, right: ScrollingFrame
		if keep then
			left, right = QuestCards.kept(p.today, high)
		else
			left, right = QuestCards.columns(p.today, look, halfW, high, c)
			right:SetAttribute(Window.FOLLOWS_ATTR, true) -- it takes the Daily list's height by itself
		end
		if justOpened then
			left.CanvasPosition, right.CanvasPosition = Vector2.zero, Vector2.zero
		end
		scroll, weekList = left, right
	else
		scroll = QuestCards.list("Cards", p.today, high, c)
		if tab == "week" then
			weekList = scroll
		end
	end
	scroll:SetAttribute(Window.TALLEST_ATTR, most - over)
	Window.filled(p.window, 0)

	if tab == "today" then
		local cards = {}
		if dailyCrate then
			-- (cosmeticCrates, issue 4743) the day's Cosmetic Crate, as the week's crate stands over its quests
			table.insert(
				cards,
				QuestCards.crate({
					picture = CosmeticCrateRules.ICON,
					done = crateDone,
					total = crateNeed,
					taken = crateDone >= crateNeed,
					daily = true,
				}, c)
			)
		end
		for index, entry in daily do
			table.insert(cards, QuestCards.quest(index, entry, c))
		end
		QuestCards.fill(scroll, cards)
		if #daily == 0 then
			-- no quests yet (they come with the next day): a picture and its words, not a blank list
			RoomFill.note(
				scroll,
				"Quests",
				"No quests right now",
				(if columns then halfW else colW) - 15,
				high - 6,
				s.count + 2
			)
		end
	elseif tab ~= "week" then
		QuestTabs.draw(tab, scroll, s)
		scroll:SetAttribute("Tab", tab)
		if stay and tab == "titles" then
			scroll.CanvasPosition = stay
		end
	end
	if weekList then
		local done, total = QuestViewRules.crateCount(weekly, crateTaken)
		local crate = QuestCards.crate({
			picture = weekCratePic(),
			done = done,
			total = total,
			taken = crateTaken,
			chances = if canSeeChances
				then function()
					for _, listener in chanceListeners do
						task.spawn(listener, QuestRules.weekCrate(LiveFlags.isOn))
					end
				end
				else nil,
			extra = if CosmeticCrateRules.on()
				then {
					picture = CosmeticCrateRules.ICON,
					amount = `x{CosmeticCrateRules.WEEKLY}`,
				}
				else nil,
		}, c)
		local cards = { crate }
		for index, entry in weekly do
			table.insert(cards, QuestCards.quest(index, entry, c))
		end
		QuestCards.fill(weekList, cards)
	end
	justOpened = false
	QuestCards.run(p.window.layer)
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	if LiveFlags.isOn(QuestViewRules.TABS_FLAG) and QuestCards.on() then
		redrawCards(p, scale, short)
		return
	end
	holdTabs(p, false)
	if LiveFlags.isOn(QuestViewRules.TABS_FLAG) then
		redrawTabs(p, s, scale, short)
		return
	end
	p.week.Visible = true
	local width = math.min(Window.wide(s.width, p.window), Kit.screenWidth(scale) - SCREEN_MARGIN)
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad
	p.columns.Padding = UDim.new(0, s.colGap)
	local colW = math.floor((width - 2 * s.pad - s.colGap) / 2)

	local daily, weekly = QuestViewRules.split(entries)
	for _, col in { p.today, p.week } do
		clear(col)
		col.Size = UDim2.fromOffset(colW, 0)
		-- (leakQuests, issue 3433) clear leaves the layout, so a new one per redraw piled up in the column
		local kept = if LiveFlags.isOn("leakQuests") then col:FindFirstChild("List") else nil
		local layout: UIListLayout = if kept and kept:IsA("UIListLayout")
			then kept :: UIListLayout
			else list(col, false, s.rowGap)
		layout.Name = "List"
		layout.Padding = UDim.new(0, s.rowGap)
	end
	head(p.today, QuestViewRules.TODAY, QuestViewRules.TODAY_NOTE, s)
	for index, entry in daily do
		drawQuest(entry, p.today, index, s)
	end
	head(p.week, QuestViewRules.WEEK, QuestViewRules.weekNote(weekly), s)
	for index, entry in weekly do
		drawQuest(entry, p.week, index, s)
	end
	p.week.Visible = #weekly > 0
	if #weekly > 0 then
		drawCrate(p.today, #daily + 1, s, weekly)
	end
end

redrawNow = redraw

function QuestBook.set(
	newEntries: { QuestViewRules.Entry },
	taken: boolean,
	chances: boolean,
	ends: number?
)
	entries, crateTaken, canSeeChances, dayEnds = newEntries, taken, chances, ends
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

-- (questTabs) Shows tab `key` ("today" or "week"; with questPassAwards also "awards" or "pass"), as a tap on it does.
function QuestBook.pickTab(key: Tab)
	tab = key
	redraw()
end

-- (questPassAwards, issue 2215) The Pass tab's CatPass state (nil between seasons) and the Awards tab's tracks and
-- titles (QuestTabsViewRules.clean reads them); each redraws an open window.
local function redrawIfOpen()
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function QuestBook.setPass(state: any)
	QuestTabs.setPass(state)
	redrawIfOpen()
end

function QuestBook.setAwards(raw: unknown)
	QuestTabs.setAwards(raw)
	redrawIfOpen()
end

-- (questPassAwards) fn() on the Pass tab's Open; fn(trackId) on a track's Claim; fn(titleId) on a title's Wear.
QuestBook.onOpenPass = QuestTabs.onOpenPass
QuestBook.onAwardClaim = QuestTabs.onClaim
QuestBook.onTitleWear = QuestTabs.onWear

function QuestBook.onChances(fn: (kind: string) -> ())
	table.insert(chanceListeners, fn)
end

function QuestBook.build(root: Instance): Frame
	local window = Window.new(QuestViewRules.WINDOW, "Quests", "Quests", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			justOpened = true
			redraw()
		end
	end)
	-- (roomFill) the room its tab group's frame leaves changed: the list takes it
	RoomFill.onFill(window, function()
		if window.layer.Visible and RoomFill.on() then
			redraw()
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local row = frame("Columns", window.body)
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	local columns = list(row, true, 18)
	columns.VerticalAlignment = Enum.VerticalAlignment.Top
	local today = frame("Today", row)
	today.LayoutOrder = 1
	today.AutomaticSize = Enum.AutomaticSize.Y
	local week = frame("Week", row)
	week.LayoutOrder = 2
	week.AutomaticSize = Enum.AutomaticSize.Y

	parts = { window = window, pad = pad, columns = columns, today = today, week = week }
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. QuestRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(QuestRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	Window.onTextSize(window.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return QuestBook
