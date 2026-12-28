--!strict
-- CheckinCard: the seven day check in card (issue 517), from Design-Agent's checkin.html. Behind the live switch
-- checkinCard, off by default, the same switch as CheckinService on the server.
--
--   CheckinCard.build(root)          makes the window once and returns its layer (UI registers "Checkin")
--   CheckinCard.set(ready, days, chances)   draws the card: `ready` the day waiting (1 to 7) or nil, `days` days
--                                    taken, `chances` true when the crate window can show the good crate's list
--   CheckinCard.onClaim(fn)          fn() when Claim is pressed
--   CheckinCard.onChances(fn)        fn(kind) when a crate day's chance button is pressed
--
-- Seven tiles, one per day PLAYED: no streak, no flame, nothing lost by missing a day. Today's tile glows, the days
-- taken have a tick, and day 2 (the good crate) is drawn bigger with a button for its chance list. Claim takes today's
-- gift and closes the card, so the player sees the server's notice; with nothing waiting the button hides and the
-- line says when the next gift comes. Only the X or Claim closes it. UI never fires remotes: CheckinController sends
-- the claim and decides when the card opens by itself (between washes only).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BodyTextRules = require(Shared:WaitForChild("BodyTextRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))

local DailyCards = require(script.Parent:WaitForChild("DailyCards"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MenuIcons = require(script.Parent:WaitForChild("MenuIcons"))
local OddsBadge = require(script.Parent:WaitForChild("OddsBadge"))
local Window = require(script.Parent:WaitForChild("Window"))

local CheckinCard = {}

local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BIG_TOP, BIG_EDGE = Color3.fromHex("FFF6D6"), Color3.fromHex("F0CF6B")
local GOT_FILL, GOT_EDGE = Color3.fromHex("F1FBF4"), Color3.fromHex("9ED9B2")
local TODAY_EDGE = Color3.fromHex("4FCF93")
-- (switch checkinToday, issue 1937, Derek 2026-12-06: "make it more obvious what day your on / what is your next day
-- reward the ui coloring kinda blends together too much") today's tile is yellow with a thick gold edge and a gold
-- "Today" tag in place of "Day N"; the day after it has a lilac edge and a "Next" tag; taken days are dimmed.
local TODAY_FLAG = "checkinToday"
local NOW_FILL, NOW_EDGE = Color3.fromHex("FFE98F"), Color3.fromHex("E8A21A")
local NEXT_EDGE, NEXT_FILL = Color3.fromHex("9B6BE0"), Color3.fromHex("EADDFB")
local DONE_FILL = Color3.fromHex("E9E4DC")
local SCREEN_MARGIN = 64 -- design px kept clear beside the window
local SHORT_SHIFT = 8 -- design px below the middle on a short screen (Window's default is 33)
local MIN_TAP = 44 -- real px

-- Sizes in design pixels: full, then compact for a short screen (a phone held sideways).
local SIZES = {
	full = {
		width = 1040,
		band = 72,
		title = 38,
		badge = 96,
		pad = 20,
		lead = 19,
		gap = 10,
		tileH = 204,
		n = 20,
		icon = 54,
		bigIcon = 64,
		what = 20,
		chances = 46,
		foot = 60,
		note = 17,
		claimW = 300,
		claimText = 26,
	},
	short = {
		width = 900,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		lead = 0, -- no lead line on a short screen
		gap = 8,
		tileH = 186, -- day 2 holds its chance button too: 59 design px for a 44 px tap at the phone's 0.75
		n = 17,
		icon = 38,
		bigIcon = 38,
		what = 17,
		chances = 46,
		foot = 60,
		note = 15,
		claimW = 280,
		claimText = 24,
	},
}
type Sizes = typeof(SIZES.full)
-- (checkinShow, issue 1737) the picture's size over the tile's own, the last day's, and the corner tick in design px
local SHOW_PIC, SHOW_LAST, SHOW_TICK = 1.3, 1.6, 26
-- (switch checkinBig, issue 3287, Derek 2026-12-16: "i don't like how the claim button has its own row ... make the
-- reward take up more of the box not be such a small icon inside it and look much better to sell the fact coming
-- back next day is good") No foot row: the Today card is the Claim button, all of it, with a green Claim pill at
-- its bottom, and the row's height goes to the cards. Each card's picture is sized from the card itself (nearly its
-- width) on a round glow, with a count on its corner ("x2") where the gift has one; with today's gift taken the
-- next card's tag says "Tomorrow". Needs checkinShow and checkinToday; client only.
local BIG_TILE_H = { full = 268, short = 240 } -- design px: the old tile and most of the foot row
local BIG_SIDE = 5 -- design px kept clear each side of the picture
local BIG_GAP = 3 -- between the tag, the picture, the lines and Claim
local BIG_CLAIM = 42 -- the Claim pill's height in design px; the tap is the whole card
local BIG_SHORT_SCREEN = 338 -- real px: the shortest phone (a Galaxy A06), where the short card just fits
local BIG_SHORT_MORE = 30 -- design px a short card may grow on a taller phone, all of it picture
local NEXT_GLOW = Color3.fromHex("F6D8E4") -- the Next card's soft pink glow (no purple: issue 2543)
local NEXT_PINK = Color3.fromHex("E58BB0") -- its edge, and NEXT_GLOW its tag: pink, not checkinToday's lilac

-- (switch dailyCards, issue 4749) two rows of bright cards (UI/DailyCards) under a "Daily Rewards" line with a
-- calendar, which a phone leaves out: its tab says Daily with the same calendar.
local CARDS = {
	full = { high = 408, name = 26, line = 19, foot = 22, footTall = 38, head = 44, title = 32 },
	short = { high = 240, name = 21, line = 17, foot = 19, footTall = 32, head = 0, title = 0 },
}
local CARDS_LAST = 1.35 -- day 7's name is this much larger
local CLAIMED_FOR = 0.6 -- seconds the card shows Claimed before it closes for the prize's pop-up

type Parts = {
	window: Window.Window,
	pad: UIPadding,
	stack: UIListLayout,
	lead: TextLabel,
	days: Frame,
	daysLayout: UIListLayout,
	foot: Frame,
	note: TextLabel,
	claim: TextButton,
	head: Frame?, -- (dailyCards) the calendar and title line, made when first needed
}

local parts: Parts? = nil
local ready: number? = nil
local taken = 0
local canSeeChances = false
local claimListeners: { () -> () } = {}
local chanceListeners: { (kind: string) -> () } = {}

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

-- Kit's text floor in design px: a shrunk line never draws smaller, and past it ends with "..."
local LINE_FLOOR = 19

-- (tinyPhone, issue 4438) a day's one plain line, in fewer words on a card `width` design px wide that cannot hold it
local function doesLine(short: string, size: number, width: number): string
	if
		LiveFlags.isOn(CheckinViewRules.TINY_FLAG)
		and not BodyTextRules.fits(short, math.max(Kit.drawnSize(size), LINE_FLOOR), width - 8)
	then
		return CheckinViewRules.doesTiny(short)
	end
	return short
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

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	return width / scale
end

-- A button stays at least MIN_TAP real px at the current scale.
local function tapSize(size: number): number
	local scale = Kit.screenScale()
	return math.max(size, math.ceil(MIN_TAP / scale))
end

local function drawTile(
	tile: CheckinViewRules.Tile,
	parent: Frame,
	s: Sizes,
	width: number,
	nextDay: number?
)
	local show = LiveFlags.isOn(CheckinViewRules.SHOW_FLAG)
	local clear = LiveFlags.isOn(TODAY_FLAG)
	local isNext = clear and tile.day == nextDay
	local card = frame(`Day{tile.day}`, parent)
	card.LayoutOrder = tile.day
	card.Size = UDim2.fromOffset(width, s.tileH)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = if tile.got then GOT_FILL else Kit.WHITE
	Kit.corner(card, UDim.new(0, 16))
	local edge = Kit.stroke(card, if tile.today then 5 else 3)
	edge.Color = if tile.today
		then TODAY_EDGE
		elseif tile.got then GOT_EDGE
		elseif tile.big then BIG_EDGE
		else Kit.line()
	if show and tile.last then
		-- the big prize: a gold card with the thicker gold edge
		if not tile.today then
			edge.Color = BIG_EDGE
			edge.Thickness = 4
		end
		card.BackgroundColor3 = Kit.WHITE
		local tint = Instance.new("UIGradient")
		tint.Rotation = 90
		tint.Color = ColorSequence.new(Kit.GOLD_TEXT, Kit.WHITE)
		tint.Parent = card
	elseif tile.big and not tile.got and not (clear and tile.today) then
		local tint = Instance.new("UIGradient")
		tint.Rotation = 90
		tint.Color = ColorSequence.new(BIG_TOP, Kit.WHITE)
		tint.Parent = card
	end
	if clear then
		-- (checkinToday) three looks that cannot be mixed up: today, next, taken
		local tint = card:FindFirstChildOfClass("UIGradient")
		if tile.today then
			if tint then
				tint:Destroy()
			end
			card.BackgroundColor3 = NOW_FILL
			edge.Color = NOW_EDGE
			edge.Thickness = 6
		elseif tile.got then
			if tint then
				tint:Destroy()
			end
			card.BackgroundColor3 = DONE_FILL
			edge.Color = Kit.line()
			edge.Thickness = 2
		elseif isNext then
			edge.Color = NEXT_EDGE
			edge.Thickness = 4
		end
	end

	-- the words and the icon in a column of their own, so the tick can sit over them
	local column = frame("Stack", card)
	column.Size = UDim2.fromScale(1, 1)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom =
		UDim.new(0, if show then 8 else 12), UDim.new(0, if show then 6 else 10)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
	pad.Parent = column
	local layout = list(column, false, if show then 4 else 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Top -- every tile's "Day N" on one line

	local n = words("Day", column, s.n)
	n.LayoutOrder = 1
	n.TextColor3 = Kit.INK_SOFT
	n.Size = UDim2.new(1, 0, 0, s.n + 4)
	n.Text = `Day {tile.day}`
	if clear and (tile.today or isNext) then
		-- (checkinToday) the tag: a filled pill with ink words where "Day N" was
		n.Text = if tile.today then "Today" else "Next"
		n.TextColor3 = Kit.INK
		n.BackgroundTransparency = 0
		n.BackgroundColor3 = if tile.today then NOW_EDGE else NEXT_FILL
		n.Size = UDim2.new(0.86, 0, 0, s.n + 6)
		if Kit.textGrow(s.n) > 0 then
			-- (textSizeFit, issue 3056) bigger player text: the pill takes the tile's whole width and its words
			-- grow only as far as its round ends hold them ("Today" ran past them at Largest on a small phone)
			n.Size = UDim2.new(1, 0, 0, s.n + 6)
			n.TextSize = Kit.fitWide("Today", s.n, width - 8 - (s.n + 6) - 4) -- one size for both tags
		end
		Kit.corner(n, UDim.new(0.5, 0))
	elseif clear and tile.got then
		n.TextTransparency = 0.45
	end

	local iconSize = if tile.big then s.bigIcon else s.icon
	if show then
		-- bigger pictures, and the last day's bigger still
		iconSize = math.floor(s.icon * (if tile.last then SHOW_LAST else SHOW_PIC))
	end
	local icon = frame("Pic", column)
	icon.LayoutOrder = 2
	icon.Size = UDim2.fromOffset(iconSize, iconSize)
	if show then
		-- a soft round glow behind the prize; it never moves
		local glow = frame("Glow", icon)
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromScale(1.12, 1.12)
		glow.BackgroundTransparency = if tile.last then 0.1 else 0.45
		glow.BackgroundColor3 = if tile.last then Kit.GOLD else Kit.GOLD_TEXT
		glow.ZIndex = 0
		Kit.corner(glow, UDim.new(0.5, 0))
	end
	Icons.draw(tile.icon, icon, tile.got and (clear or not show))

	local what = words("What", column, s.what)
	what.LayoutOrder = 3
	what.TextWrapped = true
	-- room for two lines at the font's real line height (about 1.2 times its size): at twice the size the second line
	-- did not fit, and Roblox leaves out a wrapped line that does not fit, so "Lucky Hour" read "Lucky" (issue 1365)
	what.Size = UDim2.new(1, 0, 0, math.ceil(s.what * 2.5))
	what.TextYAlignment = Enum.TextYAlignment.Top
	what.TextTransparency = if tile.got and (clear or not show) then 0.45 else 0
	what.Text = tile.what
	if show then
		-- the gift's name on one line, then one plain line on what it does
		what.TextWrapped = false
		what.Size = UDim2.new(1, 0, 0, s.what + 4)
		what.TextYAlignment = Enum.TextYAlignment.Center
		what.Text = tile.name
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 1), UDim.new(0, 1)
		Kit.shrinkToFit(what, s.what)
		local does = words("Does", column, s.note)
		does.LayoutOrder = 4
		does.FontFace = Kit.BODY_FACE
		does.TextColor3 = Kit.INK_SOFT
		-- issue 2736: one short line at every size, shrunk to fit, never wrapped or cut with "..."
		does.TextWrapped = false
		does.TextYAlignment = Enum.TextYAlignment.Top
		does.Size = UDim2.new(1, 0, 0, s.note + 6)
		does.Text = doesLine(tile.doesShort, s.note, width)
		Kit.shrinkToFit(does, s.note)
	end

	local kind = tile.crate
	if kind and canSeeChances and show then
		-- (checkinShow) every crate day carries the small chances badge on its picture
		local chances = OddsBadge.attach(icon, iconSize, "See the chances in the crate")
		if LiveFlags.isOn(OddsBadge.SOFT_FLAG) then
			OddsBadge.soften(chances) -- (oddsSoft, issue 3505)
		end
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, kind)
			end
		end)
	elseif tile.big and kind and canSeeChances and LiveFlags.isOn(OddsBadge.FLAG) then
		-- (oddsCorner, issue 1501) a small badge in the crate picture's corner, not a big square under the words
		local chances = OddsBadge.attach(
			icon,
			iconSize,
			`See the chances in the {string.lower(CrateRules.goodName())}`
		)
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, kind)
			end
		end)
	elseif tile.big and kind and canSeeChances then
		-- the chance list for the good crate, before it is ever taken
		local size = tapSize(s.chances)
		-- one line here, so the words shrink to fit it rather than wrap out of sight ("Good crate", Sync's B5)
		what.Size = UDim2.new(1, 0, 0, s.what + 4)
		Kit.shrinkToFit(what, s.what)
		-- the column's side padding comes off here, so "Good crate" fits at the smallest size on a small phone (issue 838)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 0), UDim.new(0, 0)
		local chances = Instance.new("TextButton")
		chances.Name = "Chances"
		chances.LayoutOrder = 4
		chances.Size = UDim2.fromOffset(size, size)
		chances.BackgroundColor3 = Kit.WHITE
		chances.AutoButtonColor = true
		chances.Text = ""
		Kit.corner(chances, UDim.new(0, 12))
		local ring = Kit.stroke(chances, 3)
		ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		chances:SetAttribute("Hint", `See the chances in the {string.lower(CrateRules.goodName())}`)
		chances.Parent = column
		local dice = frame("Pic", chances)
		dice.AnchorPoint = Vector2.new(0.5, 0.5)
		dice.Position = UDim2.fromScale(0.5, 0.5)
		dice.Size = UDim2.fromScale(0.7, 0.7)
		Icons.draw(Icons.oddsIcon(), dice)
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, kind)
			end
		end)
	end

	if tile.got and show then
		-- the picture stays: a small tick in the card's top left corner says the day is taken (the right corner of
		-- a crate's picture holds its chances badge)
		local tick = frame("Tick", card)
		tick.Position = UDim2.fromOffset(5, 5)
		tick.Size = UDim2.fromOffset(SHOW_TICK, SHOW_TICK)
		tick.ZIndex = 3
		Icons.draw("Check", tick)
	elseif tile.got then
		-- the tick over the faded gift (inside the picture's box, so it sits wherever the column puts it)
		local tick = frame("Tick", icon)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.fromScale(0.5, 0.5)
		tick.Size = UDim2.fromScale(1, 1)
		tick.ZIndex = 3
		Icons.draw("Check", tick)
	end
end

-- (checkinBig) One day's card, `width` by `tall` design px: the tag on top, the gift's two lines at the bottom (over
-- the Claim pill on today's card) and the picture filling all the room between them. Today's whole card is the
-- button: `onClaim` runs on a tap anywhere on it but the chances badge.
local function drawBigTile(
	tile: CheckinViewRules.Tile,
	parent: Frame,
	s: Sizes,
	width: number,
	tall: number,
	nextDay: number?,
	onClaim: (() -> ())?
)
	local isNext = tile.day == nextDay
	local card = frame(`Day{tile.day}`, parent)
	card.LayoutOrder = tile.day
	card.Size = UDim2.fromOffset(width, tall)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 16))
	local edge = Kit.stroke(card, 3)
	edge.Color = Kit.line()
	if tile.today then
		card.BackgroundColor3 = NOW_FILL
		edge.Color = NOW_EDGE
		edge.Thickness = 6
	elseif tile.got then
		card.BackgroundColor3 = DONE_FILL
		edge.Thickness = 2
	elseif tile.last then
		-- the big prize: a gold card
		edge.Color = BIG_EDGE
		edge.Thickness = 4
		local tint = Instance.new("UIGradient")
		tint.Rotation = 90
		tint.Color = ColorSequence.new(Kit.GOLD_TEXT, Kit.WHITE)
		tint.Parent = card
	elseif isNext then
		edge.Color = NEXT_PINK
		edge.Thickness = 4
	end

	-- the tag: "Day N", or a filled pill for today and the day after
	local top = 7
	local tagH = s.n + 6
	local n = words("Day", card, s.n)
	n.AnchorPoint = Vector2.new(0.5, 0)
	n.Position = UDim2.new(0.5, 0, 0, top)
	n.Size = UDim2.new(1, -8, 0, tagH)
	n.TextColor3 = Kit.INK_SOFT
	n.Text = `Day {tile.day}`
	if tile.today or isNext then
		n.Text = CheckinViewRules.tag(tile.today, ready ~= nil)
		n.TextColor3 = Kit.INK
		n.BackgroundTransparency = 0
		n.BackgroundColor3 = if tile.today then NOW_EDGE else NEXT_GLOW
		-- a tag with square shoulders, not a pill: "Tomorrow" at the phone's text floor is wider than a pill's
		-- flat middle on a small phone
		n.Size = UDim2.new(1, -8, 0, tagH)
		n.TextSize = Kit.fitWide("Tomorrow", s.n, width - 8 - 10) -- one size for the three tags
		local _, small = Kit.screenScale()
		if small then
			Kit.keepSmall(n, math.max(s.n, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) at the text floor "Tomorrow" ran past its tag
		end
		Kit.corner(n, UDim.new(0, 8))
	elseif tile.got then
		n.TextTransparency = 0.45
	end

	-- the two lines at the bottom, over Claim on today's card
	local bottom = 6
	if tile.today and onClaim then
		-- the tap: all of today's card, under its words and picture (which take no taps) and under the chances
		-- badge, which keeps its own
		local tap = Instance.new("TextButton")
		tap.Name = "Claim"
		tap.BackgroundTransparency = 1
		tap.AutoButtonColor = false
		tap.Text = ""
		tap.Size = UDim2.fromScale(1, 1)
		tap.ZIndex = 0
		tap:SetAttribute("Says", "Claim today's gift")
		tap.Parent = card
		tap.Activated:Connect(function()
			onClaim()
		end)
		-- the green pill that says so: drawn, not a second button
		local pill = frame("ClaimPill", card)
		pill.AnchorPoint = Vector2.new(0.5, 1)
		pill.Position = UDim2.new(0.5, 0, 1, -(bottom + 2))
		pill.Size = UDim2.new(1, -14, 0, BIG_CLAIM)
		pill.BackgroundTransparency = 0
		pill.BackgroundColor3 = Kit.WHITE
		Kit.corner(pill, UDim.new(0, 14))
		local rim = Kit.stroke(pill, 3)
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Color = Kit.INK
		local green = Instance.new("UIGradient")
		green.Rotation = 90
		green.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
		green.Parent = pill
		local say = Kit.outlined("Words", pill)
		say.AnchorPoint = Vector2.new(0.5, 0.5)
		say.Position = UDim2.fromScale(0.5, 0.5)
		say.Text = CheckinViewRules.BIG_CLAIM
		say.TextSize = Kit.fitWide(say.Text, s.claimText, width - 14 - 22)
		bottom += BIG_CLAIM + 2 + BIG_GAP + 2
	end
	local doesH = s.note + 6
	local does = words("Does", card, s.note)
	does.FontFace = Kit.BODY_FACE
	does.TextColor3 = Kit.INK_SOFT
	does.AnchorPoint = Vector2.new(0.5, 1)
	does.Position = UDim2.new(0.5, 0, 1, -bottom)
	does.Size = UDim2.new(1, 0, 0, doesH)
	does.Text = doesLine(tile.doesShort, s.note, width)
	does.TextTransparency = if tile.got then 0.45 else 0
	Kit.shrinkToFit(does, s.note)
	bottom += doesH
	local whatH = s.what + 4
	local what = words("What", card, s.what)
	what.AnchorPoint = Vector2.new(0.5, 1)
	what.Position = UDim2.new(0.5, 0, 1, -bottom)
	what.Size = UDim2.new(1, 0, 0, whatH)
	what.Text = tile.name
	what.TextTransparency = if tile.got then 0.45 else 0
	Kit.shrinkToFit(what, s.what)
	bottom += whatH + BIG_GAP

	-- the picture: as big as the room between the tag and the lines, on its glow
	local roomTop = top + tagH + BIG_GAP
	local room = tall - roomTop - bottom
	local side = math.max(24, math.floor(math.min(width - 2 * BIG_SIDE, room)))
	local icon = frame("Pic", card)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(0.5, 0, 0, roomTop + math.floor(room / 2))
	icon.Size = UDim2.fromOffset(side, side)
	local glow = frame("Glow", icon)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(1, 1)
	glow.BackgroundTransparency = if tile.got then 0.6 elseif tile.last then 0.05 else 0.25
	glow.BackgroundColor3 = if tile.last
		then Kit.GOLD
		elseif tile.today then Kit.WHITE
		elseif isNext then NEXT_GLOW
		else Kit.GOLD_TEXT
	glow.ZIndex = 0
	Kit.corner(glow, UDim.new(0.5, 0))
	local art = frame("Art", icon)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.94, 0.94)
	Icons.draw(tile.icon, art, tile.got)

	if tile.count then
		-- how many, inside the picture's bottom right corner: white with an ink edge, as the HUD's numbers
		local count = Kit.outlined("Count", icon)
		count.AnchorPoint = Vector2.new(1, 1)
		count.Position = UDim2.new(1, -4, 1, 0)
		count.Text = tile.count
		-- small enough to hide little of the picture, also at the largest player text size
		count.TextSize = Kit.keepText(math.max(19, math.floor(side * 0.18)))
		count.TextTransparency = if tile.got then 0.45 else 0
		count.ZIndex = 4
	end

	local kind = tile.crate
	if kind and canSeeChances then
		-- every crate day keeps its chances badge, tucked inside the picture's top right corner
		local share = math.max(0.24, math.min(OddsBadge.SHARE, 30 / side))
		local chances =
			OddsBadge.attach(icon, side * share / OddsBadge.SHARE, "See the chances in the crate")
		local badge = chances:FindFirstChild("Badge")
		local size = if badge and badge:IsA("GuiObject") then badge.Size.X.Offset else 30
		if LiveFlags.isOn(OddsBadge.SOFT_FLAG) then
			-- (oddsSoft, issue 3505) smaller and white with a pink rim, so the reward picture leads
			size = OddsBadge.soften(chances)
		end
		chances.Position = UDim2.new(1, -math.floor(size / 2), 0, math.floor(size / 2))
		chances.Activated:Connect(function()
			for _, listener in chanceListeners do
				task.spawn(listener, kind)
			end
		end)
	end

	if tile.got then
		local tick = frame("Tick", card)
		tick.Position = UDim2.fromOffset(5, 5)
		tick.Size = UDim2.fromOffset(SHOW_TICK, SHOW_TICK)
		tick.ZIndex = 3
		Icons.draw("Check", tick)
	end
end

local function clearDays(days: Frame)
	for _, child in days:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- (dailyCards) The words with the time left on the next day's card, and when that day begins in server time.
local clock: DailyCards.Clock? = nil
local drawn: string? = nil -- what the cards standing now were drawn from; nil when none stand
local opens = 0 -- counts the openings, so an old opening's loop or late close never touches a newer one

local function secondsLeft(): number?
	local at = Players.LocalPlayer:GetAttribute(CheckinRules.NEXT_ATTRIBUTE)
	return if type(at) == "number" then at - Workspace:GetServerTimeNow() else nil
end

-- Keeps the time left true while the page is open: only its words change.
local function runClock()
	opens += 1
	local mine = opens
	if not LiveFlags.isOn(CheckinViewRules.CARDS_FLAG) then
		return
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local p = parts
			if p == nil or opens ~= mine or not p.window.layer.Visible then
				return
			end
			local shown = clock
			if shown then
				DailyCards.say(shown, secondsLeft())
			end
		end
	end)
end

local redraw: () -> ()

-- Claim was pressed: the card closes, so the player sees the server's notice, and the listeners send the ask.
local function claimNow()
	local p = parts
	if ready == nil or p == nil then
		return
	end
	if LiveFlags.isOn(CheckinViewRules.CARDS_FLAG) then
		-- the day says Claimed in the same frame; CheckinController puts the server's state back if it said no
		ready, taken = nil, ready :: number
		redraw()
		local mine = opens
		task.delay(CLAIMED_FOR, function()
			if opens == mine then
				p.window.layer.Visible = false
			end
		end)
	else
		p.window.layer.Visible = false
	end
	for _, listener in claimListeners do
		task.spawn(listener)
	end
end

-- (dailyCards) The line over the cards: the calendar, "Daily Rewards" and, at its right, that no day is ever lost.
local function drawHead(p: Parts, high: number, title: number)
	local head = p.head
	if head == nil then
		local made = frame("Head", p.window.body)
		made.LayoutOrder = 1
		local pic = frame("Pic", made)
		pic.Size = UDim2.fromOffset(high, high)
		Icons.draw("Calendar", pic)
		local say = Kit.outlined("Title", made)
		say.AnchorPoint = Vector2.new(0, 0.5)
		say.Position = UDim2.new(0, high + 10, 0.5, 0)
		say.Text = CheckinViewRules.CARDS_TITLE
		local note = words("Note", made, 19)
		note.AnchorPoint = Vector2.new(1, 0.5)
		note.Position = UDim2.fromScale(1, 0.5)
		note.Size = UDim2.fromScale(0.6, 1)
		note.FontFace = Kit.BODY_FACE
		note.TextColor3 = Kit.INK_SOFT
		note.TextXAlignment = Enum.TextXAlignment.Right
		p.head, head = made, made
	end
	local shown = head :: Frame
	shown.Visible = true
	shown.Size = UDim2.new(1, 0, 0, high)
	local say = shown:FindFirstChild("Title") :: TextLabel
	say.TextSize = Kit.fitWide(say.Text, title, 330)
	local note = shown:FindFirstChild("Note") :: TextLabel
	note.Text = if ready == nil and taken >= CheckinRules.DAYS
		then CheckinViewRules.note(ready, taken)
		else CheckinViewRules.CARDS_LEAD
	Kit.shrinkToFit(note, 19)
end

-- (dailyCards) The seven cards in two rows, `inner` design px wide, as tall as `spare` more px than the least allow.
local function drawCards(
	p: Parts,
	tiles: { CheckinViewRules.Tile },
	short: boolean,
	inner: number,
	gap: number,
	spare: number,
	nextDay: number?
)
	local c = if short then CARDS.short else CARDS.full
	p.lead.Visible = false
	if c.head > 0 then
		drawHead(p, c.head, c.title)
	elseif p.head then
		p.head.Visible = false
	end
	local fill = Window.fillSpare(p.window)
	local high = c.high + spare + fill
	p.days.Size = UDim2.new(1, 0, 0, high + 8)
	Window.filled(p.window, fill)
	p.foot.Visible = false
	-- opened again with nothing changed, the cards stand as they were: only the time left moved on
	local from = {
		`{tostring(ready)} {taken} {tostring(nextDay)} {tostring(canSeeChances)} {tostring(short)}`,
		`{inner} {high} {gap} {(Kit.screenScale())}`,
		`{Kit.drawnSize(c.name)} {Kit.floorSize()} {LiveFlags.isOn(OddsBadge.SOFT_FLAG)}`,
	}
	for _, tile in tiles do
		table.insert(
			from,
			`{tile.full} {tile.doesShort} {tile.icon} {tile.coinsToo} {tile.cosmeticToo}`
		)
	end
	local now = table.concat(from, "|")
	if drawn == now then
		if clock then
			DailyCards.say(clock, secondsLeft())
		end
		return
	end
	clearDays(p.days)
	drawn = now
	p.daysLayout.FillDirection = Enum.FillDirection.Vertical
	local rows: { Frame } = {}
	for line = 1, 2 do
		local row = frame(`Row{line}`, p.days)
		row.LayoutOrder = line
		local layout = list(row, true, gap)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rows[line] = row
	end
	clock = nil
	local left = secondsLeft()
	for _, tile in tiles do
		local width, tall = CheckinViewRules.cardSize(tile.day, inner, high, gap)
		local row = rows[if tile.day > CheckinViewRules.CARDS_TOP then 2 else 1]
		row.Size = UDim2.new(1, 0, 0, tall)
		local made = DailyCards.draw(tile, row, {
			width = width,
			tall = tall,
			name = if tile.last then math.floor(c.name * CARDS_LAST) else c.name,
			line = c.line,
			foot = c.foot,
			footTall = c.footTall,
			nextDay = nextDay,
			left = left,
			onClaim = claimNow,
			onChances = if canSeeChances
				then function(kind: string)
					for _, listener in chanceListeners do
						task.spawn(listener, kind)
					end
				end
				else nil,
		})
		clock = made or clock
	end
end

function redraw()
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	local width = math.min(Window.wide(s.width, p.window), screenWidth(scale) - SCREEN_MARGIN)
	MenuIcons.dress(p.window, "Checkin", "Check in", "Gift") -- (menuIcons, issue 2601) its word and picture
	Window.fit(p.window, width, s.band, s.title, s.badge, if short then SHORT_SHIFT else nil)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, UDim.new(0, s.pad - 4), pad
	p.stack.Padding = UDim.new(0, if short then 8 else 12)

	p.lead.Visible = s.lead > 0
	p.lead.TextSize = math.max(s.lead, 14)
	p.lead.Size = UDim2.new(1, 0, 0, s.lead + 6)
	p.lead.Text = PlainWordsRules.now(CheckinViewRules.LEAD)

	local inner = width - 2 * s.pad
	local tileW = math.floor((inner - (CheckinRules.DAYS - 1) * s.gap) / CheckinRules.DAYS)
	p.daysLayout.Padding = UDim.new(0, s.gap)
	-- (checkinPlus) the rewards the server gives now, at this card's week count
	local best = LiveFlags.isOn(CheckinRules.BEST_FLAG) -- (checkinBest) the newest list, as the server gives it
	local plus = CheckinRules.plusOn(LiveFlags.isOn)
	local week =
		CheckinViewRules.week(Players.LocalPlayer:GetAttribute(CheckinRules.WEEK_ATTRIBUTE))
	-- (checkinToday) the day after today's, or the day that waits for the next day played
	local after = if ready then ready + 1 else taken + 1
	local nextDay: number? = if after <= CheckinRules.DAYS then after else nil
	local claimText = CheckinViewRules.claimText(ready, plus, week, best)
	-- a phone taller than the shortest one gives the cards the height it has to spare
	local camera = Workspace.CurrentCamera
	local screenY = if camera then camera.ViewportSize.Y else BIG_SHORT_SCREEN
	local spare = if short
		then math.clamp(math.floor((screenY - BIG_SHORT_SCREEN) / scale), 0, BIG_SHORT_MORE)
		else 0
	if LiveFlags.isOn(CheckinViewRules.CARDS_FLAG) then
		local tiles = CheckinViewRules.tiles(ready, taken, plus, week, best)
		drawCards(p, tiles, short, inner, s.gap, spare, nextDay)
		return
	end
	clearDays(p.days)
	clock, drawn = nil, nil
	if p.head then
		p.head.Visible = false
	end
	local big = LiveFlags.isOn(CheckinViewRules.BIG_FLAG)
	if big then
		-- (checkinBig) no foot row: today's card is the Claim button
		local tall = (if short then BIG_TILE_H.short else BIG_TILE_H.full) + spare
		-- (tabFill, issue 3595) the cards take the room the Rewards window's frame leaves under them (a taller tab,
		-- Play gifts, sets the frame), so no blank band shows under the row; where that room is enough for
		-- bigger pictures in two rows (four over three, each card wider), they take two
		local fill = Window.fillSpare(p.window)
		tall += fill
		local rows, cardW, cardH = 1, tileW, tall
		if fill > 0 then
			local chrome = 7 + (s.n + 6) + BIG_GAP + 6 + (s.note + 6) + (s.what + 4) + BIG_GAP
			rows, cardW, cardH = CheckinViewRules.fillRows(inner, tall, s.gap, chrome, BIG_SIDE)
		end
		p.daysLayout.FillDirection = if rows > 1
			then Enum.FillDirection.Vertical
			else Enum.FillDirection.Horizontal
		local lines: { Frame } = {}
		for line = 1, rows do
			local row = if rows > 1 then frame(`Row{line}`, p.days) else p.days
			if rows > 1 then
				row.LayoutOrder = line
				row.Size = UDim2.new(1, 0, 0, cardH)
				local layout = list(row, true, s.gap)
				layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
				layout.VerticalAlignment = Enum.VerticalAlignment.Center
			end
			lines[line] = row
		end
		for _, tile in CheckinViewRules.tiles(ready, taken, plus, week, best) do
			local row = lines[if rows > 1 and tile.day > 4 then 2 else 1]
			drawBigTile(tile, row, s, cardW, cardH, nextDay, if claimText then claimNow else nil)
		end
		p.days.Size = UDim2.new(1, 0, 0, tall + 8)
		Window.filled(p.window, fill)
		p.foot.Visible = false
		return
	end
	Window.filled(p.window, 0)
	p.daysLayout.FillDirection = Enum.FillDirection.Horizontal
	for _, tile in CheckinViewRules.tiles(ready, taken, plus, week, best) do
		drawTile(tile, p.days, s, tileW, nextDay)
	end
	p.days.Size = UDim2.new(1, 0, 0, s.tileH + 6) -- the glow's 5 px outside the tile

	local claimH = tapSize(s.foot)
	p.foot.Visible = true
	p.foot.Size = UDim2.new(1, 0, 0, claimH)
	p.claim.Visible = claimText ~= nil
	p.claim.Text = claimText or ""
	-- (textSizeFit, issue 3056) the words stay inside the button with bigger player text
	p.claim.TextSize = Kit.fitWide(p.claim.Text, s.claimText, s.claimW - 24)
	p.claim.Size = UDim2.fromOffset(s.claimW, claimH)
	p.note.TextSize = s.note
	p.note.Size = UDim2.new(1, if claimText then -(s.claimW + 16) else 0, 1, 0)
	p.note.Text = CheckinViewRules.note(ready, taken)
end

function CheckinCard.set(newReady: number?, days: number, chances: boolean)
	ready, taken, canSeeChances = newReady, days, chances
	local p = parts
	if p and p.window.layer.Visible then
		redraw()
	end
end

function CheckinCard.onClaim(fn: () -> ())
	table.insert(claimListeners, fn)
end

function CheckinCard.onChances(fn: (kind: string) -> ())
	table.insert(chanceListeners, fn)
end

function CheckinCard.build(root: Instance): Frame
	local window = Window.new("Checkin", "Check in", "Gift", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible then
			redraw()
			runClock()
		end
	end)
	Window.onFill(window, function()
		if window.layer.Visible then
			redraw()
		end
	end)

	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = list(window.body, false, 12)

	local lead = words("Lead", window.body, 19)
	lead.LayoutOrder = 1
	lead.FontFace = Kit.BODY_FACE
	lead.TextColor3 = Kit.INK_SOFT
	lead.TextXAlignment = Enum.TextXAlignment.Left
	lead.TextWrapped = true

	local days = frame("Days", window.body)
	days.LayoutOrder = 2
	local daysLayout = list(days, true, 10)
	daysLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	daysLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local foot = frame("Foot", window.body)
	foot.LayoutOrder = 3
	local note = words("Note", foot, 17)
	note.FontFace = Kit.BODY_FACE
	note.TextColor3 = Kit.INK_SOFT
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.TextWrapped = true
	local claim = Window.button("Claim", "Claim", foot, GREEN_TOP, GREEN_BOTTOM)
	claim.AnchorPoint = Vector2.new(1, 0)
	claim.Position = UDim2.fromScale(1, 0)
	claim.Activated:Connect(function()
		claimNow()
	end)

	parts = {
		window = window,
		pad = pad,
		stack = stack,
		lead = lead,
		days = days,
		daysLayout = daysLayout,
		foot = foot,
		note = note,
		claim = claim,
		head = nil,
	}
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CheckinRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(CheckinRules.FLAG) then
				window.layer.Visible = false
			end
		end)
	-- (checkinPlus) the switch or the week count changing redraws the tiles and the button
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CheckinRules.PLUS_FLAG)
		:Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TODAY_FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CheckinRules.BEST_FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CheckinViewRules.SHOW_FLAG)
		:Connect(redraw)
	for _, key in
		{
			CheckinViewRules.BIG_FLAG,
			CheckinRules.NO_SKIP_FLAG,
			CheckinRules.NO_SKIPS_FLAG,
			CheckinRules.RICH_FLAG,
			"cosmeticCrates", -- (issue 4743) days 6 and 7 give a Cosmetic Crate too
			CheckinViewRules.CARDS_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. key)
			:Connect(redraw)
	end
	Players.LocalPlayer:GetAttributeChangedSignal(CheckinRules.WEEK_ATTRIBUTE):Connect(redraw)
	Players.LocalPlayer:GetAttributeChangedSignal(CheckinRules.NEXT_ATTRIBUTE):Connect(function()
		local shown = clock
		if shown then
			DailyCards.say(shown, secondsLeft())
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
	return window.layer
end

return CheckinCard
