--!strict
-- DayBanner: the day events line and its card (issue 1576; Design's tuning section 18, event.line and event.drop),
-- behind the switch dayEvents (DayRules.FLAG), off by default. Derek, 2026-12-03: "add random day events that show
-- the ongoing one with a timer small ish text in top middle of screen ... and then if they click on it, it has a drop
-- down that explains".
--
-- A small cream pill at the top middle: the event's picture, its name and the time left ("Lucky Day 1h 20m left");
-- every few seconds it shows the next one instead ("Next: Bow Day in 2h 14m"), and in a gap "Next event in 41m".
-- A tap opens a card under it: the picture, the name, one plain line of what it does, "Ends at 4:00 PM" in the
-- player's own time and the next event; a tap anywhere closes it. It never opens by itself. Calm words only.
-- It reads Gameplay's ReplicatedStorage attributes (DayRules) and the server clock, and hides while a window is open
-- or the wash meter shows (the wash meter has the top middle then).
--
-- With the switch dayTheme as well (issue 1736; Derek 2026-12-04: "the drop down sucks and the banner doesn't relaly
-- fit the theme also move it a little bit more upward and don't have it flash between days"):
--   the line wears the HUD buttons' look (the Shop button's warm gold, a thick ink edge, ink words, the picture on a
--   white round badge) and sits in the middle of Roblox's top bar row, above everything else on the HUD;
--   it never swaps to the next event, and in a gap says "Next event in 4m" with a present and no name;
--   the card has a gold head (picture and name), the one plain line sized to its words and the time left;
--   when an event starts while the player is in the game, a small "Bow Day started!" note shows under the bar for a
--   few seconds (never tappable, never on a join, never during a wash). It still hides during a wash.
--
-- With the switch eventIcons as well (issue 2336; Derek 2026-12-08: "15 minutes left is just a long banner taking up
-- a lot of space ... no need to put bubbles outside of every single UI ... just like a symbol and go like Speedy Day,
-- and then if someone clicks into it, have explain more"): the line is the picture and a short name ("Speedy Day")
-- floating in white words with an ink outline, no gold pill, no badge and no time; the card (dayTheme's) keeps the
-- full name, the plain line and the time left, and opens only on a tap. It takes dayTheme's place and card.
--
-- With the switch eventTimeLeft as well (issue 2572; Derek 2026-12-09: "make sure the things like the "big tips" is
-- clear that its a day/event going on its hard to tell maybe add a small timer/time left on it"): the bare line
-- stacks a small live countdown in soft gold under the short name ("Big Tips" over "2h 14m left"; "Soon" over
-- "in 4m" in a gap), and the card says "Today's event" over the name and "Ends at 4:00 PM" under the time left.
-- Honest timers: the server's end time, calm colours, no pulse.
--
-- With the switch dayStart as well (issue 3948; Derek 2026-12-22: "a little quick banner middle top of screen when new
-- event starts becaues i ddin't really notice it"): a real banner (UI/DayStart) in place of the small "started!" note.
-- One that comes during a wash, a window or a reward card waits for it to end, DayViewRules.START_WAIT_SECONDS at most
-- (the note was lost then); while the banner stands in the top bar row the line gives it the place.
--
--   DayBanner.build(root, hidden, held)  makes it once; it hides while hidden() is true, and a "started!" note
--                                   that comes while held() is true (a reward card is up) waits until it is not
--   DayBanner.setOpen(on)           opens or closes the card (the UI gate's scene; a tap does it in play)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayRules = require(Shared:WaitForChild("DayRules"))
local DayViewRules = require(Shared:WaitForChild("DayViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local DayStart = require(script.Parent:WaitForChild("DayStart"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local DayBanner = {}

local TEXT = 19 -- design px, the screens' floor
local PIC = 26 -- design px, the line's picture
local HEIGHT = 34 -- design px, the line
local HIT = 60 -- design px tall, the line's tap area: 45 real px at the smallest scale
local ROOM = 1.2 -- the words' box against TextService's width: the phone's font draws a little wider
local PAD = 10 -- design px inside the line
local DAY_DROP = 8 -- design px the pill moves down with the switch dayLower
local GAP = 8 -- real px from the root's top: the coin pill's line
local CARD_W = 320 -- design px
local CARD_PIC = 48 -- design px
local CARD_PAD = 12 -- design px
local SAYS_LINES = 3
local REDRAW_SECONDS = 1
-- Top middle pieces that take the spot while they show. "WashSteps" is the wash's step line ("Step 3 of 4 · Dry
-- the cat"): Sync-Agent's new-save run at desktop size saw the Bow Day pill lie on its middle during every wash.
local TOP_NAMES = { "WashMeter", "WashSteps" }
-- Pieces that open over part of the top middle on a small phone: the line steps aside only while one of them shows
-- and reaches the line's tap area. Sync-Agent's run on dev 3bdf1688 at 667 x 375: the Bow Day pill lay over the top
-- of the More tray's Quests, Gifts and Pets tiles, so a tap on Pets opened the Bow Day card.
local OVER_NAMES = { "MoreTray" }
local OVER_GAP = 4 -- real px kept clear between the line's tap area and such a piece

-- (dayTheme) design px unless said
local T_HEIGHT = 36 -- the gold pill
local T_BADGE = 30 -- the white round badge in it, holding the picture
local T_PIC = 24
local T_LEFT = 4 -- the badge's room from the pill's left end
local T_RIGHT = 14 -- the words' room from the pill's right end
local T_BAR_MIN = 44 -- real px: a top bar shorter than this (or none) puts the line under it, as before
local T_EDGE = 8 -- real px kept clear of Roblox's own buttons at the bar's left
local T_BELOW = 6 -- real px from the bar's bottom to the card and the note
-- Switch hudDeclutter (issue 2713, Derek on dev 2026-12-10: "some ui bubbles going over eachother and event day etc"):
-- in Roblox's bar the line keeps ROW_CLEAR from the round icon row (HUD/SideButtons' TopPills); on a screen too narrow
-- for both it sits just under the bar in the middle instead.
local DECLUTTER_FLAG = "hudDeclutter"
local ROW_CLEAR = 10 -- real px between the line's tap area and the first round icon
local T_CARD_W = 300
local T_BAND = 60 -- the card's gold head
local T_CARD_BADGE = 46
local T_CARD_PIC = 38
local T_NOTE_SECONDS = 4
local B_PIC = 32 -- (eventIcons) design px, the bare line's picture
local B_INK = 3 -- (eventIcons) the bare words' ink outline
local C_ROW = 21 -- (eventTimeLeft) design px, each of the bare line's two stacked rows
local C_KICK = 22 -- (eventTimeLeft) design px, the card head's "Today's event" row
local SURPRISE_NAME = "Surprise event"
local SURPRISE_SAYS = "A new event starts soon."

local setOpenNow: ((boolean) -> ())? = nil

local function state(): DayViewRules.State
	local function number(name: string): number?
		local value = ReplicatedStorage:GetAttribute(name)
		return if type(value) == "number" then value else nil
	end
	return {
		event = DayRules.clean(ReplicatedStorage:GetAttribute(DayRules.ATTRIBUTE)),
		ends = number(DayRules.ENDS_ATTRIBUTE),
		next = DayRules.clean(ReplicatedStorage:GetAttribute(DayRules.NEXT_ATTRIBUTE)),
		nextAt = number(DayRules.NEXT_AT_ATTRIBUTE),
	}
end

local function measure(text: string, size: number): number
	return math.ceil(TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X)
end

local function label(name: string, parent: Instance, size: number): TextLabel
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Font = Kit.FONT
	made.TextSize = size
	made.TextColor3 = Kit.INK
	made.TextXAlignment = Enum.TextXAlignment.Left
	made.Parent = parent
	return made
end

-- "4:00 PM" for a time in Unix seconds, on the player's own clock.
local function endsAt(at: number): string
	local parts = os.date("*t", math.floor(at)) :: any
	return DayViewRules.clock(parts.hour, parts.min)
end

function DayBanner.build(root: Frame, hidden: () -> boolean, held: (() -> boolean)?)
	-- a tap anywhere while the card is open closes it
	local catcher = Instance.new("TextButton")
	catcher.Name = "DayCardCatcher"
	catcher.BackgroundTransparency = 1
	catcher.Text = ""
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = 8
	catcher.Visible = false
	catcher.Parent = root

	local line = Instance.new("TextButton")
	line.Name = "DayLine"
	line.Text = ""
	line.AutoButtonColor = false
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.Position = UDim2.new(0.5, 0, 0, GAP)
	line.BackgroundTransparency = 1
	line.Visible = false
	line.ZIndex = 4
	line:SetAttribute("Says", "Today's event")
	local lineScale = Instance.new("UIScale")
	lineScale.Parent = line
	-- the pill drawn at the top of the taller tap area
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.BackgroundColor3 = Kit.CREAM
	pill.Size = UDim2.new(1, 0, 0, HEIGHT)
	pill.ZIndex = 4
	pill.Parent = line
	Kit.corner(pill, UDim.new(0.5, 0))
	local edge = Kit.stroke(pill, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.GOLD
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromOffset(PIC, PIC)
	pic.Position = UDim2.fromOffset(PAD, (HEIGHT - PIC) / 2)
	pic.ZIndex = 5
	pic.Parent = line
	local words = label("Words", line, TEXT)
	words.TextXAlignment = Enum.TextXAlignment.Center
	words.ZIndex = 5
	words.Position = UDim2.fromOffset(PAD + PIC + 6, 0)
	-- (dayTheme) the gold's light top, and the white badge behind the picture
	local gloss = Instance.new("UIGradient")
	gloss.Rotation = 90
	gloss.Color = ColorSequence.new(Kit.GOLD_TEXT, Kit.GOLD)
	gloss.Enabled = false
	gloss.Parent = pill
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.BackgroundColor3 = Kit.WHITE
	badge.Size = UDim2.fromOffset(T_BADGE, T_BADGE)
	badge.Visible = false
	badge.ZIndex = 5
	badge.Parent = line
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pic.ZIndex = 6
	words.ZIndex = 6
	-- (eventIcons) the bare line's words wear an ink outline instead of sitting on the pill
	local wordsInk = Kit.stroke(words, B_INK)
	wordsInk.LineJoinMode = Enum.LineJoinMode.Round
	wordsInk.Enabled = false
	-- (eventTimeLeft) the small countdown under the short name: soft gold words with the same ink outline
	local clock = label("TimeLeft", line, TEXT)
	clock.TextColor3 = Kit.GOLD_TEXT
	clock.ZIndex = 6
	clock.Visible = false
	Kit.stroke(clock, B_INK).LineJoinMode = Enum.LineJoinMode.Round
	line.Parent = root

	local card = Instance.new("Frame")
	card.Name = "DayCard"
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.BackgroundColor3 = Kit.CREAM
	card.Visible = false
	card.ZIndex = 9
	Kit.corner(card, UDim.new(0, 18))
	local cardEdge = Kit.stroke(card, 3)
	cardEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cardEdge.Color = Kit.GOLD
	local cardScale = Instance.new("UIScale")
	cardScale.Parent = card
	local cardPic = Instance.new("Frame")
	cardPic.Name = "Pic"
	cardPic.BackgroundTransparency = 1
	cardPic.Size = UDim2.fromOffset(CARD_PIC, CARD_PIC)
	cardPic.Position = UDim2.fromOffset(CARD_PAD, CARD_PAD)
	cardPic.ZIndex = 10
	cardPic.Parent = card
	local textX = CARD_PAD + CARD_PIC + 10
	local textW = CARD_W - textX - CARD_PAD
	local name = label("Name", card, 24)
	name.ZIndex = 10
	name.Position = UDim2.fromOffset(textX, CARD_PAD)
	name.Size = UDim2.fromOffset(textW, 28)
	local says = label("Says", card, TEXT)
	says.ZIndex = 10
	says.Position = UDim2.fromOffset(textX, CARD_PAD + 30)
	says.Size = UDim2.fromOffset(textW, SAYS_LINES * (TEXT + 4))
	says.TextWrapped = true
	says.TextYAlignment = Enum.TextYAlignment.Top
	says.FontFace = Kit.BODY_FACE
	local belowSays = CARD_PAD + 30 + SAYS_LINES * (TEXT + 4) + 6
	local ends = label("Ends", card, TEXT)
	ends.ZIndex = 10
	ends.Position = UDim2.fromOffset(CARD_PAD, belowSays)
	ends.Size = UDim2.fromOffset(CARD_W - 2 * CARD_PAD, TEXT + 4)
	local after = label("Next", card, TEXT)
	after.ZIndex = 10
	after.TextColor3 = Kit.INK_SOFT
	after.Position = UDim2.fromOffset(CARD_PAD, belowSays + TEXT + 8)
	after.Size = UDim2.fromOffset(CARD_W - 2 * CARD_PAD, TEXT + 4)
	local cardH = belowSays + 2 * (TEXT + 8) + CARD_PAD
	card.Size = UDim2.fromOffset(CARD_W, cardH)
	card.Parent = root

	-- (dayTheme) the card: a gold head with the picture on a white badge and the name, the plain line sized to its
	-- words (no empty gap) and the time left
	local tCard = Instance.new("Frame")
	tCard.Name = "DayCardTheme"
	tCard.AnchorPoint = Vector2.new(0.5, 0)
	tCard.BackgroundColor3 = Kit.CREAM
	tCard.Visible = false
	tCard.ZIndex = 9
	Kit.corner(tCard, UDim.new(0, 18))
	Kit.stroke(tCard, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local tCardScale = Instance.new("UIScale")
	tCardScale.Parent = tCard
	local band = Instance.new("Frame")
	band.Name = "Head"
	band.BackgroundColor3 = Kit.GOLD
	band.Size = UDim2.new(1, 0, 0, T_BAND)
	band.ZIndex = 9
	band.Parent = tCard
	Kit.corner(band, UDim.new(0, 18))
	local bandFoot = Instance.new("Frame") -- squares the head's lower corners
	bandFoot.Name = "Foot"
	bandFoot.BackgroundColor3 = Kit.GOLD
	bandFoot.BorderSizePixel = 0
	bandFoot.Position = UDim2.fromOffset(0, T_BAND - 18)
	bandFoot.Size = UDim2.new(1, 0, 0, 18)
	bandFoot.ZIndex = 9
	bandFoot.Parent = tCard
	local bandLine = Instance.new("Frame") -- the ink line under the head
	bandLine.Name = "HeadLine"
	bandLine.BackgroundColor3 = Kit.INK
	bandLine.BorderSizePixel = 0
	bandLine.Position = UDim2.fromOffset(0, T_BAND)
	bandLine.Size = UDim2.new(1, 0, 0, 2)
	bandLine.ZIndex = 10
	bandLine.Parent = tCard
	local tBadge = Instance.new("Frame")
	tBadge.Name = "Badge"
	tBadge.BackgroundColor3 = Kit.WHITE
	tBadge.Size = UDim2.fromOffset(T_CARD_BADGE, T_CARD_BADGE)
	tBadge.Position = UDim2.fromOffset(CARD_PAD, (T_BAND - T_CARD_BADGE) / 2)
	tBadge.ZIndex = 10
	tBadge.Parent = tCard
	Kit.corner(tBadge, UDim.new(0.5, 0))
	Kit.stroke(tBadge, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local tPic = Instance.new("Frame")
	tPic.Name = "Pic"
	tPic.BackgroundTransparency = 1
	tPic.Size = UDim2.fromOffset(T_CARD_PIC, T_CARD_PIC)
	tPic.Position =
		UDim2.fromOffset((T_CARD_BADGE - T_CARD_PIC) / 2, (T_CARD_BADGE - T_CARD_PIC) / 2)
	tPic.ZIndex = 11
	tPic.Parent = tBadge
	local tTextX = CARD_PAD + T_CARD_BADGE + 10
	local tName = label("Name", tCard, 24)
	tName.ZIndex = 11
	tName.Position = UDim2.fromOffset(tTextX, 0)
	tName.Size = UDim2.fromOffset(T_CARD_W - tTextX - CARD_PAD, T_BAND)
	local tSaysW = T_CARD_W - 2 * CARD_PAD
	local tSays = label("Says", tCard, TEXT)
	tSays.ZIndex = 10
	tSays.Position = UDim2.fromOffset(CARD_PAD, T_BAND + 10)
	tSays.TextWrapped = true
	tSays.TextYAlignment = Enum.TextYAlignment.Top
	tSays.FontFace = Kit.BODY_FACE
	local tLeft = label("Left", tCard, TEXT)
	tLeft.ZIndex = 10
	tLeft.TextColor3 = Kit.INK_SOFT
	tLeft.Size = UDim2.fromOffset(tSaysW, TEXT + 4)
	-- (eventTimeLeft) "Today's event" over the name in the gold head, and "Ends at 4:00 PM" under the time left
	local tKick = label("Kicker", tCard, TEXT)
	tKick.ZIndex = 11
	tKick.Position = UDim2.fromOffset(tTextX, 6)
	tKick.Size = UDim2.fromOffset(T_CARD_W - tTextX - CARD_PAD, C_KICK)
	tKick.FontFace = Kit.BODY_FACE
	tKick.Visible = false
	local tEnds = label("EndsAt", tCard, TEXT)
	tEnds.ZIndex = 10
	tEnds.TextColor3 = Kit.INK_SOFT
	tEnds.Size = UDim2.fromOffset(tSaysW, TEXT + 4)
	tEnds.Visible = false
	tCard.Parent = root

	-- (dayTheme) the "Bow Day started!" note: the line's look, under the bar for a few seconds, not tappable
	local note = Instance.new("Frame")
	note.Name = "DayNote"
	note.AnchorPoint = Vector2.new(0.5, 0)
	note.BackgroundTransparency = 1
	note.Visible = false
	note.ZIndex = 7
	local noteScale = Instance.new("UIScale")
	noteScale.Parent = note
	local noteBody = Instance.new("Frame")
	noteBody.Name = "Body"
	noteBody.AnchorPoint = Vector2.new(0.5, 0.5)
	noteBody.Position = UDim2.fromScale(0.5, 0.5)
	noteBody.Size = UDim2.fromScale(1, 1)
	noteBody.BackgroundColor3 = Kit.WHITE -- the gradient draws the gold (a gradient multiplies the fill)
	noteBody.ZIndex = 7
	noteBody.Parent = note
	Kit.corner(noteBody, UDim.new(0.5, 0))
	Kit.stroke(noteBody, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local noteGloss = Instance.new("UIGradient")
	noteGloss.Rotation = 90
	noteGloss.Color = ColorSequence.new(Kit.GOLD_TEXT, Kit.GOLD)
	noteGloss.Parent = noteBody
	local notePop = Instance.new("UIScale")
	notePop.Name = "Pop"
	notePop.Parent = noteBody
	local noteBadge = Instance.new("Frame")
	noteBadge.Name = "Badge"
	noteBadge.BackgroundColor3 = Kit.WHITE
	noteBadge.Size = UDim2.fromOffset(T_BADGE, T_BADGE)
	noteBadge.Position = UDim2.fromOffset(T_LEFT, (T_HEIGHT - T_BADGE) / 2)
	noteBadge.ZIndex = 8
	noteBadge.Parent = noteBody
	Kit.corner(noteBadge, UDim.new(0.5, 0))
	Kit.stroke(noteBadge, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local notePic = Instance.new("Frame")
	notePic.Name = "Pic"
	notePic.BackgroundTransparency = 1
	notePic.Size = UDim2.fromOffset(T_PIC, T_PIC)
	notePic.Position = UDim2.fromOffset((T_BADGE - T_PIC) / 2, (T_BADGE - T_PIC) / 2)
	notePic.ZIndex = 9
	notePic.Parent = noteBadge
	local noteWords = label("Words", noteBody, TEXT)
	noteWords.TextXAlignment = Enum.TextXAlignment.Center
	noteWords.ZIndex = 8
	noteWords.Position = UDim2.fromOffset(T_LEFT + T_BADGE + 6, 0)
	note.Parent = root
	-- (eventIcons) the note goes bare like the line: no gold pill or badge, white words with an ink outline
	local noteEdge = noteBody:FindFirstChildOfClass("UIStroke") :: UIStroke?
	local noteBadgeEdge = noteBadge:FindFirstChildOfClass("UIStroke") :: UIStroke?
	local noteInk = Kit.stroke(noteWords, B_INK)
	noteInk.LineJoinMode = Enum.LineJoinMode.Round
	noteInk.Enabled = false
	local function noteLook(on: boolean)
		noteBody.BackgroundTransparency = if on then 1 else 0
		noteGloss.Enabled = not on
		noteBadge.BackgroundTransparency = if on then 1 else 0
		if noteEdge then
			noteEdge.Enabled = not on
		end
		if noteBadgeEdge then
			noteBadgeEdge.Enabled = not on
		end
		noteWords.TextColor3 = if on then Kit.WHITE else Kit.INK
		noteInk.Enabled = on
	end

	local open = false
	local shownPic: string? = nil
	local shownCardPic: string? = nil
	local shownTPic: string? = nil
	local styled: boolean? = nil -- the look drawn now: true for dayTheme's
	local bared: boolean? = nil -- (eventIcons) the line drawn bare now
	local lineHigh = HIT -- design px, the line's tap area as drawn now
	local pillTop = 0 -- design px, the pill's top in the tap area
	local wasEvent: string? = nil
	local seenFirst = false
	local noteUntil = 0
	local noteShown = false
	-- the event whose note waits for a reward card to close (Review-QA on PR 1804: a day began while the pet card
	-- was up, and the note drew under the dimmed card for its 4 s)
	local pendingNote: string? = nil
	local pendingAt = 0 -- (dayStart) os.clock() when that event started

	-- (eventIcons) the bare short line; it brings dayTheme's place and card with it
	local function bare(): boolean
		return LiveFlags.isOn(DayViewRules.SHORT_FLAG)
	end
	-- (eventTimeLeft) the countdown under the bare line's name and the card's extra lines
	local function timed(): boolean
		return bare() and LiveFlags.isOn(DayViewRules.TIME_FLAG)
	end
	local function themed(): boolean
		return LiveFlags.isOn(DayViewRules.THEME_FLAG) or bare()
	end

	-- (eventIcons) the pill, its edge and the badge go; the words turn white with an ink outline
	local function bareLook(on: boolean)
		if bared == on then
			return
		end
		bared = on
		pill.Visible = not on
		badge.Visible = styled == true and not on
		words.TextColor3 = if on then Kit.WHITE else Kit.INK
		wordsInk.Enabled = on
	end

	-- Roblox's top bar row in real px, or nil when it is too short to hold the line (then it sits under it, as before)
	local function bar(): number?
		local high = GuiService:GetGuiInset().Y
		return if high >= T_BAR_MIN then high else nil
	end

	local function restyle(on: boolean)
		if styled == on then
			return
		end
		styled = on
		pill.BackgroundColor3 = if on then Kit.WHITE else Kit.CREAM -- on: the gradient draws the gold
		edge.Color = if on then Kit.INK else Kit.GOLD
		gloss.Enabled = on
		badge.Visible = on and bared ~= true
		local picSize = if on then T_PIC else PIC
		pic.Size = UDim2.fromOffset(picSize, picSize)
		if not on then
			lineHigh, pillTop = HIT, 0
			pill.Position = UDim2.fromOffset(0, 0)
			pill.Size = UDim2.new(1, 0, 0, HEIGHT)
			pic.Position = UDim2.fromOffset(PAD, (HEIGHT - PIC) / 2)
			words.Position = UDim2.fromOffset(PAD + PIC + 6, 0)
		end
		if on then
			card.Visible = false
		else
			tCard.Visible = false
			note.Visible = false
			noteShown = false
		end
	end

	-- (dayTheme) the card's words and its height from the words
	local function fillThemedCard(current: DayViewRules.State, now: number)
		local running = DayRules.get(current.event)
		local cardPicture: string?, title: string, says: string, left: string, at: number
		if running and current.ends then
			cardPicture, title, says = DayViewRules.picture(running.id), running.name, running.says
			left = `{DayViewRules.soon(current.ends - now)} left`
			at = current.ends
		elseif current.nextAt then
			cardPicture, title, says = DayViewRules.SURPRISE_PICTURE, SURPRISE_NAME, SURPRISE_SAYS
			left = `Starts in {DayViewRules.soon(current.nextAt - now)}`
			at = current.nextAt
		else
			return
		end
		local timer = timed()
		local kick = if timer then DayViewRules.kicker(current) else nil
		tKick.Visible = kick ~= nil
		tKick.Text = kick or ""
		if kick then
			tName.Position = UDim2.fromOffset(tTextX, 6 + C_KICK - 2)
			tName.Size = UDim2.fromOffset(T_CARD_W - tTextX - CARD_PAD, T_BAND - C_KICK - 8)
		else
			tName.Position = UDim2.fromOffset(tTextX, 0)
			tName.Size = UDim2.fromOffset(T_CARD_W - tTextX - CARD_PAD, T_BAND)
		end
		tEnds.Visible = timer
		tEnds.Text = if running then `Ends at {endsAt(at)}` else `Starts at {endsAt(at)}`
		tName.Text = title
		tSays.Text = says
		tLeft.Text = left
		if cardPicture ~= shownTPic then
			shownTPic = cardPicture
			if cardPicture then
				Icons.draw(cardPicture, tPic)
			end
		end
		local lineH = TEXT + 4
		local high = TextService:GetTextSize(
			says,
			TEXT,
			Enum.Font.Nunito,
			Vector2.new(tSaysW / ROOM, 1000)
		).Y
		local lines = math.max(1, math.ceil(high / TEXT - 0.01))
		local saysH = lines * lineH
		tSays.Size = UDim2.fromOffset(tSaysW, saysH)
		tLeft.Position = UDim2.fromOffset(CARD_PAD, T_BAND + 10 + saysH + 6)
		local extra = if timer then lineH else 0
		tEnds.Position = UDim2.fromOffset(CARD_PAD, T_BAND + 10 + saysH + 6 + lineH)
		tCard.Size = UDim2.fromOffset(T_CARD_W, T_BAND + 10 + saysH + 6 + lineH + extra + CARD_PAD)
	end

	local function showNote(id: string)
		local entry = DayRules.get(id)
		local picture = DayViewRules.picture(id)
		if entry == nil then
			return
		end
		local called = if bare() then DayViewRules.SHORT[entry.id] or entry.name else entry.name
		noteLook(bare())
		noteWords.Text = `{called} started!`
		if picture then
			Icons.draw(picture, notePic)
		end
		local wide = math.ceil(measure(noteWords.Text, TEXT) * ROOM)
		noteWords.Size = UDim2.fromOffset(wide + 4, T_HEIGHT)
		Kit.shrinkToFit(noteWords, TEXT)
		note.Size = UDim2.fromOffset(T_LEFT + T_BADGE + 6 + wide + 4 + T_RIGHT, T_HEIGHT)
		noteUntil = os.clock() + T_NOTE_SECONDS
		noteShown = true
		if Comfort.reducedMotion() then
			notePop.Scale = 1
		else
			notePop.Scale = 0.6
			TweenService:Create(
				notePop,
				TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
		end
	end

	local function fill(now: number)
		local current = state()
		local theme = themed()
		local short = bare()
		restyle(theme)
		bareLook(short)
		-- an event that starts while the player is here gets the note; one already running on a join does not
		if seenFirst and theme then
			local started = DayViewRules.started(wasEvent, current.event)
			if started and LiveFlags.isOn(DayRules.FLAG) then
				pendingAt = os.clock()
				pendingNote = started -- shown by place() once nothing holds it
			end
		end
		seenFirst = true
		wasEvent = current.event
		local text: string?, picture: string?
		if short then
			text, picture = DayViewRules.short(current)
		elseif theme then
			text, picture = DayViewRules.steady(current, now)
		else
			text, picture = DayViewRules.line(current, now)
		end
		if text and words.Text ~= text then
			words.Text = text
		end
		if picture ~= shownPic then
			shownPic = picture
			if picture then
				Icons.draw(picture, pic)
			end
		end
		local wide = math.ceil(measure(words.Text, TEXT) * ROOM)
		local size
		if theme then
			-- the tap area is the whole top bar row (or HIT under it), the pill centred in it
			local high = bar()
			local s = Kit.screenScale()
			lineHigh = if high then high / s else HIT
			pillTop = if high then (lineHigh - T_HEIGHT) / 2 else 0
			-- (dayLower, issue 1866, Derek 2026-12-06: "move the day's /events bubble down slightly it's just a little
			-- too high") the pill sits a little under the row's middle, and the tap area grows to keep it inside
			if LiveFlags.isOn("dayLower") then
				pillTop += DAY_DROP
				lineHigh += DAY_DROP
			end
			pill.Position = UDim2.fromOffset(0, pillTop)
			pill.Size = UDim2.new(1, 0, 0, T_HEIGHT)
			badge.Position = UDim2.fromOffset(T_LEFT, pillTop + (T_HEIGHT - T_BADGE) / 2)
			pic.Position =
				UDim2.fromOffset(T_LEFT + (T_BADGE - T_PIC) / 2, pillTop + (T_HEIGHT - T_PIC) / 2)
			words.Position = UDim2.fromOffset(T_LEFT + T_BADGE + 6, pillTop)
			words.Size = UDim2.fromOffset(wide + 4, T_HEIGHT)
			size = UDim2.fromOffset(T_LEFT + T_BADGE + 6 + wide + 4 + T_RIGHT, lineHigh)
			pic.Size = UDim2.fromOffset(T_PIC, T_PIC)
			local countdown = if short and timed() then DayViewRules.timeLeft(current, now) else nil
			if short and countdown then
				-- (eventTimeLeft) the name and the countdown stacked beside the picture, centred in the row
				if clock.Text ~= countdown then
					clock.Text = countdown
				end
				local clockWide = math.ceil(measure(countdown, TEXT) * ROOM)
				local top = math.max(0, (lineHigh - 2 * C_ROW) / 2)
				local textX = B_INK + B_PIC + 6
				pillTop = top + 2 * C_ROW - T_HEIGHT -- the card and the note sit under the stack's foot
				pic.Size = UDim2.fromOffset(B_PIC, B_PIC)
				pic.Position = UDim2.fromOffset(B_INK, top + (2 * C_ROW - B_PIC) / 2)
				words.Position = UDim2.fromOffset(textX, top)
				words.Size = UDim2.fromOffset(wide + 4, C_ROW)
				words.TextXAlignment = Enum.TextXAlignment.Left
				clock.Position = UDim2.fromOffset(textX, top + C_ROW)
				clock.Size = UDim2.fromOffset(clockWide + 4, C_ROW)
				Kit.shrinkToFit(clock, TEXT)
				clock.Visible = true
				size = UDim2.fromOffset(textX + math.max(wide, clockWide) + 4 + B_INK * 2, lineHigh)
			elseif short then
				-- (eventIcons) a bigger picture where the badge was, the words beside it, the outline's room each side
				pic.Size = UDim2.fromOffset(B_PIC, B_PIC)
				pic.Position = UDim2.fromOffset(B_INK, pillTop + (T_HEIGHT - B_PIC) / 2)
				words.Position = UDim2.fromOffset(B_INK + B_PIC + 6, pillTop)
				size = UDim2.fromOffset(B_INK + B_PIC + 6 + wide + 4 + B_INK * 2, lineHigh)
			end
			if not countdown then
				clock.Visible = false
				words.TextXAlignment = Enum.TextXAlignment.Center
			end
		else
			clock.Visible = false
			words.TextXAlignment = Enum.TextXAlignment.Center
			words.Size = UDim2.fromOffset(wide + 4, HEIGHT)
			size = UDim2.fromOffset(PAD + PIC + 6 + wide + 4 + PAD, HIT)
		end
		Kit.shrinkToFit(words, TEXT)
		if line.Size ~= size then
			line.Size = size
		end
		if theme then
			fillThemedCard(current, now)
			return text ~= nil
		end
		-- the card: the running event, or in a gap the next one
		local running = DayRules.get(current.event)
		local coming = DayRules.get(current.next)
		local shown = running or coming
		if shown then
			name.Text = shown.name
			says.Text = shown.says
			local cardPicture = DayViewRules.picture(shown.id)
			if cardPicture ~= shownCardPic then
				shownCardPic = cardPicture
				if cardPicture then
					Icons.draw(cardPicture, cardPic)
				end
			end
			if running and current.ends then
				ends.Text = `Ends at {endsAt(current.ends)}`
				after.Text = if coming then `Next: {coming.name}` else ""
			elseif current.nextAt then
				ends.Text = `Starts at {endsAt(current.nextAt)}`
				after.Text = ""
			end
		end
		return text ~= nil
	end

	local has = false
	-- the top middle pieces, found once and again only after one leaves the HUD (Review-QA on 1634: no deep search
	-- every frame)
	local tops: { [string]: GuiObject } = {}
	local looked: { [string]: number } = {}
	local function topPiece(top: string): GuiObject?
		local known = tops[top]
		if known and known:IsDescendantOf(root) then
			return known
		end
		tops[top] = nil
		if os.clock() - (looked[top] or -math.huge) < REDRAW_SECONDS then
			return nil -- not there a moment ago: look again at most once a second
		end
		looked[top] = os.clock()
		local found = root:FindFirstChild(top, true)
		if found and found:IsA("GuiObject") then
			tops[top] = found :: GuiObject
			return found :: GuiObject
		end
		return nil
	end
	-- (hudDeclutter) the round icon row in Roblox's bar while it shows (HUD/SideButtons: PlayerGui.TopPills.Pills)
	local function iconRow(): GuiObject?
		local gui = root:FindFirstAncestorOfClass("PlayerGui")
		local pills = gui and gui:FindFirstChild("TopPills")
		local found = pills and pills:FindFirstChild("Pills")
		if found == nil or not found:IsA("GuiObject") then
			return nil
		end
		local row = found :: GuiObject
		return if row.Visible and row.AbsoluteSize.X > 0 then row else nil
	end
	-- (dayStart) puts the start banner in the top bar row between Roblox's buttons and the round icon row, or under it
	-- where there is no room; true when it stands in the row
	local function placeStart(scale: number): boolean
		local inset = GuiService:GetGuiInset()
		local row = iconRow()
		return DayStart.place({
			scale = scale,
			bar = bar(),
			left = math.max(
				root.AbsolutePosition.X,
				GuiService.TopbarInset.Min.X + T_EDGE - inset.X
			),
			right = if row
				then row.AbsolutePosition.X - inset.X - ROW_CLEAR
				else root.AbsolutePosition.X + root.AbsoluteSize.X - T_EDGE,
			below = if bar() then T_BELOW else GAP,
		})
	end
	local function place()
		local busy = false
		for _, top in TOP_NAMES do
			local piece = topPiece(top)
			if piece and piece.Visible then
				busy = true
			end
		end
		-- the line's tap area as it is or would be drawn (worked out, so it is the same while the line is hidden)
		local scale = Kit.screenScale()
		local theme = styled == true
		local high = if theme then bar() else nil
		local halfWide = line.Size.X.Offset * scale / 2
		local middle = root.AbsolutePosition.X + root.AbsoluteSize.X / 2
		local shift = 0
		if high then
			-- (dayTheme) in the top bar row: centred, but clear of Roblox's own buttons at the bar's left
			local inset = GuiService:GetGuiInset()
			local leftmost = GuiService.TopbarInset.Min.X + T_EDGE - inset.X
			shift = math.max(0, leftmost - (middle - halfWide))
			middle += shift
			-- (hudDeclutter, issue 2713) clear of the round icon row at the bar's right too: moved left as far as
			-- Roblox's buttons allow, else just under the bar in the middle, where nothing else sits
			local row = if LiveFlags.isOn(DECLUTTER_FLAG) then iconRow() else nil
			if row then
				local rowLeft = row.AbsolutePosition.X - inset.X - ROW_CLEAR
				local over = middle + halfWide - rowLeft
				if over > 0 then
					if middle - over - halfWide >= leftmost then
						shift -= over
						middle -= over
					else
						high = nil
						middle -= shift
						shift = 0
					end
				end
			end
		end
		local lineY = if high then -high else GAP
		local top = root.AbsolutePosition.Y + lineY
		local overOpen = false -- (dayTheme) the note stays away while such a piece is open, wherever it is
		for _, name in OVER_NAMES do
			local piece = topPiece(name)
			if piece and piece.Visible then
				overOpen = true
				local at, size = piece.AbsolutePosition, piece.AbsoluteSize
				if
					at.X < middle + halfWide + OVER_GAP
					and at.X + size.X > middle - halfWide - OVER_GAP
					and at.Y < top + lineHigh * scale + OVER_GAP
					and at.Y + size.Y > top - OVER_GAP
				then
					busy = true
				end
			end
		end
		local show = has and LiveFlags.isOn(DayRules.FLAG) and not hidden() and not busy
		-- (dayStart) the start banner: it begins once nothing is in its way, and a window opened over it puts it away
		local starts = theme and LiveFlags.isOn(DayViewRules.START_FLAG)
		local startInBar = false
		if starts or DayStart.showing() then
			local clear = starts and show and not open and not overOpen
			local coming = pendingNote
			if coming and starts then
				if
					os.clock() - pendingAt > DayViewRules.START_WAIT_SECONDS
					or DayRules.clean(state().event) ~= coming
				then
					pendingNote = nil
				elseif clear and not (held ~= nil and held()) then
					pendingNote = nil
					DayStart.play(root, coming)
				end
			end
			if DayStart.showing() then
				if clear then
					startInBar = placeStart(scale)
				else
					DayStart.stop()
				end
			end
		end
		local lineOn = show and not startInBar
		if line.Visible ~= lineOn then
			line.Visible = lineOn
		end
		if not show and open then
			open = false
		end
		local shownCard = if theme then tCard else card
		if shownCard.Visible ~= open then
			shownCard.Visible = open
		end
		-- (cameraThruDay) no catcher button: it sank the right mouse drag that turns the camera
		local sinkOn = open and not LiveFlags.isOn(DayViewRules.CAMERA_FLAG)
		if catcher.Visible ~= sinkOn then
			catcher.Visible = sinkOn
		end
		-- a note waits while a reward card is up, and is dropped if its event ended in the wait
		local waiting = pendingNote
		if waiting and not starts and not (held ~= nil and held()) then
			pendingNote = nil
			if DayRules.clean(state().event) == waiting then
				showNote(waiting)
			end
		end
		-- (dayTheme) the note shows for its few seconds while the line could show and the card is shut
		if noteShown and os.clock() >= noteUntil then
			noteShown = false
		end
		local noteOn = theme and noteShown and show and not open and not overOpen
		if noteOn and LiveFlags.isOn(DECLUTTER_FLAG) then
			-- (hudDeclutter) the few seconds' note never lies over the Starter ad on a small phone
			local ad = topPiece("StarterAd")
			if ad == nil or not ad.Visible then
				ad = topPiece("StarterStack") -- (starterStack) the pile in its place
			end
			if ad and ad.Visible and note.AbsoluteSize.X > 0 then
				local a, as = ad.AbsolutePosition, ad.AbsoluteSize
				local n, ns = note.AbsolutePosition, note.AbsoluteSize
				if
					a.X < n.X + ns.X
					and a.X + as.X > n.X
					and a.Y < n.Y + ns.Y
					and a.Y + as.Y > n.Y
				then
					noteOn = false
				end
			end
		end
		if note.Visible ~= noteOn then
			note.Visible = noteOn
		end
		if not show then
			return
		end
		local s = scale
		if lineScale.Scale ~= s then
			lineScale.Scale = s
			cardScale.Scale = s
			tCardScale.Scale = s
			noteScale.Scale = s
		end
		local at = UDim2.new(0.5, shift, 0, lineY)
		if line.Position ~= at then
			line.Position = at
		end
		local below
		if high then
			below = UDim2.new(0.5, 0, 0, T_BELOW)
		elseif theme then
			below = UDim2.new(0.5, 0, 0, math.floor(GAP + (pillTop + T_HEIGHT + 8) * s + 0.5))
		else
			below = UDim2.new(0.5, 0, 0, math.floor(GAP + (HEIGHT + 8) * s + 0.5))
		end
		if shownCard.Position ~= below then
			shownCard.Position = below
		end
		if note.Position ~= below then
			note.Position = below
		end
	end

	local function setOpen(on: boolean)
		open = on and line.Visible
		place()
	end
	setOpenNow = setOpen
	line.Activated:Connect(function()
		setOpen(not open)
	end)
	catcher.Activated:Connect(function()
		setOpen(false)
	end)
	-- (cameraThruDay) with the switch on, the open card closes on a left click, a touch or the gamepad's B outside
	-- the line and the card; a right drag passes through to the camera
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if not open or not LiveFlags.isOn(DayViewRules.CAMERA_FLAG) then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonB then
			setOpen(false)
		elseif kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			local player = Players.LocalPlayer
			local gui = player and player:FindFirstChildOfClass("PlayerGui")
			if gui then
				for _, hit in gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) do
					if
						hit:IsDescendantOf(line)
						or hit:IsDescendantOf(card)
						or hit:IsDescendantOf(tCard)
					then
						return
					end
				end
			end
			setOpen(false)
		end
	end)

	local last = -math.huge
	local function redraw()
		last = os.clock()
		has = fill(Workspace:GetServerTimeNow())
		place()
	end
	RunService.RenderStepped:Connect(function()
		if os.clock() - last >= REDRAW_SECONDS then
			redraw()
		else
			place()
		end
	end)
	for _, attribute in
		{
			DayRules.ATTRIBUTE,
			DayRules.ENDS_ATTRIBUTE,
			DayRules.NEXT_ATTRIBUTE,
			DayRules.NEXT_AT_ATTRIBUTE,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(attribute):Connect(redraw)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DayRules.FLAG)
		:Connect(redraw)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DayViewRules.TIME_FLAG)
		:Connect(redraw)
	redraw()
end

function DayBanner.setOpen(on: boolean)
	local now = setOpenNow
	if now then
		now(on)
	end
end

return DayBanner
