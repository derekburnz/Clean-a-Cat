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
--   DayBanner.build(root, hidden)   makes it once; it hides while hidden() is true
--   DayBanner.setOpen(on)           opens or closes the card (the UI gate's scene; a tap does it in play)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DayRules = require(Shared:WaitForChild("DayRules"))
local DayViewRules = require(Shared:WaitForChild("DayViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local DayBanner = {}

local TEXT = 19 -- design px, the screens' floor
local PIC = 26 -- design px, the line's picture
local HEIGHT = 34 -- design px, the line
local HIT = 60 -- design px tall, the line's tap area: 45 real px at the smallest scale
local ROOM = 1.2 -- the words' box against TextService's width: the phone's font draws a little wider
local PAD = 10 -- design px inside the line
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

function DayBanner.build(root: Frame, hidden: () -> boolean)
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

	local open = false
	local shownPic: string? = nil
	local shownCardPic: string? = nil

	local function fill(now: number)
		local current = state()
		local text, picture = DayViewRules.line(current, now)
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
		words.Size = UDim2.fromOffset(wide + 4, HEIGHT)
		Kit.shrinkToFit(words, TEXT)
		local size = UDim2.fromOffset(PAD + PIC + 6 + wide + 4 + PAD, HIT)
		if line.Size ~= size then
			line.Size = size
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
		local halfWide = line.Size.X.Offset * scale / 2
		local middle = root.AbsolutePosition.X + root.AbsoluteSize.X / 2
		local top = root.AbsolutePosition.Y + GAP
		for _, name in OVER_NAMES do
			local piece = topPiece(name)
			if piece and piece.Visible then
				local at, size = piece.AbsolutePosition, piece.AbsoluteSize
				if
					at.X < middle + halfWide + OVER_GAP
					and at.X + size.X > middle - halfWide - OVER_GAP
					and at.Y < top + HIT * scale + OVER_GAP
					and at.Y + size.Y > top - OVER_GAP
				then
					busy = true
				end
			end
		end
		local show = has and LiveFlags.isOn(DayRules.FLAG) and not hidden() and not busy
		if line.Visible ~= show then
			line.Visible = show
		end
		if not show and open then
			open = false
		end
		if card.Visible ~= open then
			card.Visible = open
			catcher.Visible = open
		end
		if not show then
			return
		end
		local s = scale
		if lineScale.Scale ~= s then
			lineScale.Scale = s
			cardScale.Scale = s
		end
		local below = UDim2.new(0.5, 0, 0, math.floor(GAP + (HEIGHT + 8) * s + 0.5))
		if card.Position ~= below then
			card.Position = below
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
	redraw()
end

function DayBanner.setOpen(on: boolean)
	local now = setOpenNow
	if now then
		now(on)
	end
end

return DayBanner
