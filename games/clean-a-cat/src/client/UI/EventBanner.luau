--!strict
-- EventBanner: the live events banner (switch liveEvents, issue 1399; Design's tuning section 17): a small cream
-- pill under the coin pill, one line per running effect ("2x coins for 1h 20m"). Calm words only: no red countdown
-- and no "last chance". It reads the ReplicatedStorage attributes EventService keeps and the server clock, and shows
-- only while the switch is on, an event runs and the coin pill shows.
--
-- With the switch eventIcons as well (issue 2336; Derek 2026-12-08: "no need to put bubbles outside of every single
-- UI ... just like a symbol ... and then if someone clicks into it, have explain more"): no cream pill; each running
-- effect is a picture and a few white letters with an ink outline ("2x" beside the coin, EventViewRules.short). A tap
-- shows the full lines in the pill for a few seconds; another tap, or the time, folds them back.
--
--   EventBanner.build(root, above, hidden)   makes it once: it sits under the lowest piece of above() (the coin pill
--                                            and friend tag) and hides while hidden() is true
--   EventBanner.setOpen(on)                  (eventIcons) shows or folds the full lines (the UI gate's scene)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventRules = require(Shared:WaitForChild("EventRules"))
local EventViewRules = require(Shared:WaitForChild("EventViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local EventBanner = {}

local setOpenNow: ((boolean) -> ())? = nil

local TEXT = 19 -- design px, the screens' floor
local PAD = Vector2.new(14, 4) -- design px inside the pill
local GAP = 6 -- real px under the piece above
local EDGE = 16 -- real px from the right edge when nothing is above
local REDRAW_SECONDS = 1
local WIDTH = 330 -- design px: the longest line ("1.5x special visitors for 71h 59m") fits at TEXT
local LINE = TEXT + 6 -- design px a line
-- (eventIcons) design px unless said
local S_TEXT = 24 -- the short words
local S_PIC = 32 -- a row's picture
local S_ROW = 36 -- a row
local S_WORDS = 52 -- the short words' box: "1.5x" and "Free" fit at S_TEXT
local S_INK = 3 -- the short words' ink outline
local S_HIT = 60 -- the tap area's least height: 45 real px at the smallest scale

export type Row = { name: string, line: string, short: string, picture: string? }

-- The banner's rows now, from the attributes and the server clock: each running effect's full line, short words and
-- picture.
local function lines(now: number): { Row }
	local out: { Row } = {}
	if not LiveFlags.isOn(EventRules.FLAG) then
		return out
	end
	for _, cap in EventRules.EFFECTS do
		local name = EventRules.ATTRIBUTE_PREFIX .. cap.name
		local value = ReplicatedStorage:GetAttribute(name)
		local ends = ReplicatedStorage:GetAttribute(name .. EventRules.ENDS_SUFFIX)
		if type(value) == "number" and type(ends) == "number" then
			local line = EventRules.line(cap.name, value, ends - now)
			if line then
				local short, picture = EventViewRules.short(cap.name, value, ends - now)
				table.insert(
					out,
					{ name = cap.name, line = line, short = short or line, picture = picture }
				)
			end
		end
	end
	return out
end

function EventBanner.build(root: Frame, above: () -> { GuiObject }, hidden: () -> boolean)
	local pill = Instance.new("Frame")
	pill.Name = "EventBanner"
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.BackgroundColor3 = Kit.CREAM
	pill.Visible = false
	pill.ZIndex = 4
	Kit.corner(pill, UDim.new(0, 14))
	local edge = Kit.stroke(pill, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.GOLD
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, PAD.X), UDim.new(0, PAD.X)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, PAD.Y), UDim.new(0, PAD.Y)
	pad.Parent = pill
	local scale = Instance.new("UIScale")
	scale.Parent = pill
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Right
	stack.Parent = pill
	pill.Parent = root

	-- (eventIcons) a tap shows the full lines for a few seconds; the tap area is at least S_HIT tall
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.AnchorPoint = Vector2.new(1, 0)
	tap.Visible = false
	tap.ZIndex = 6
	tap:SetAttribute("Says", "Events")
	tap.Parent = root -- not in the pill, whose list would lay it out as a row
	local openUntil = 0
	local tapOn = false

	-- each row is a picture (eventIcons only) and its words
	type Drawn = { label: TextLabel, pic: Frame, ink: UIStroke, picture: string? }
	local rows: { Drawn } = {}
	local text = ""
	local short: boolean? = nil -- the look drawn now: true for the bare short rows
	local function words()
		local now = lines(Workspace:GetServerTimeNow())
		local bare = LiveFlags.isOn(EventViewRules.FLAG)
		local full = not bare or os.clock() < openUntil
		local wordsW = if full then WIDTH else S_WORDS
		local rowH = if full then LINE else S_ROW
		local picW = if full then 0 else S_PIC + 6
		local keys = {}
		for _, row in now do
			table.insert(keys, row.line)
		end
		text = table.concat(keys, "|")
		for index = 1, math.max(#now, #rows) do
			local row = now[index]
			local drawn: Drawn? = rows[index]
			if row and drawn == nil then
				local made = Instance.new("TextLabel")
				made.Name = `Line{index}`
				made.LayoutOrder = index
				made.BackgroundTransparency = 1
				made.Font = Kit.FONT
				made.TextColor3 = Kit.INK
				made.TextXAlignment = Enum.TextXAlignment.Right
				made.Parent = pill
				local ink = Kit.stroke(made, S_INK)
				ink.LineJoinMode = Enum.LineJoinMode.Round
				ink.Enabled = false
				local pic = Instance.new("Frame")
				pic.Name = "Pic"
				pic.BackgroundTransparency = 1
				pic.AnchorPoint = Vector2.new(1, 0.5)
				pic.Position = UDim2.new(0, -6, 0.5, 0) -- left of the words, inside the pill's room
				pic.Size = UDim2.fromOffset(S_PIC, S_PIC)
				pic.Visible = false
				pic.Parent = made
				local fresh: Drawn = { label = made, pic = pic, ink = ink, picture = nil }
				rows[index] = fresh
				drawn = fresh
			end
			if drawn then
				local label = drawn.label
				label.Visible = row ~= nil
				if row then
					local says = if full then row.line else row.short
					if label.Text ~= says then
						label.Text = says
					end
					if not full and row.picture and drawn.picture ~= row.picture then
						drawn.picture = row.picture
						Icons.draw(row.picture, drawn.pic)
					end
				end
				-- the picture is the words' child, hung left of them in the pill's room (picW)
				label.Size = UDim2.fromOffset(wordsW, rowH)
				label.TextColor3 = if full then Kit.INK else Kit.WHITE
				-- short words sit right by their picture; the full lines keep their right edge
				label.TextXAlignment = if full
					then Enum.TextXAlignment.Right
					else Enum.TextXAlignment.Left
				drawn.ink.Enabled = not full
				drawn.pic.Visible = not full and row ~= nil and row.picture ~= nil
				Kit.shrinkToFit(label, if full then TEXT else S_TEXT)
			end
		end
		if short ~= not full then
			short = not full
			pill.BackgroundTransparency = if full then 0 else 1
			edge.Enabled = full
		end
		tapOn = bare
		local high = math.max(1, #now) * rowH + 2 * PAD.Y
		local size = UDim2.fromOffset(picW + wordsW + 2 * PAD.X, high)
		if pill.Size ~= size then
			pill.Size = size
		end
	end
	local function draw()
		local pieces = above()
		local show = text ~= "" and #pieces > 0 and not hidden()
		if pill.Visible ~= show then
			pill.Visible = show
		end
		local tapShow = show and tapOn
		if tap.Visible ~= tapShow then
			tap.Visible = tapShow
		end
		if not show then
			openUntil = 0
			return
		end
		local s = Kit.screenScale()
		if scale.Scale ~= s then
			scale.Scale = s
		end
		-- (eventIcons) the tap area: the pill's own box in real px, never under S_HIT design px tall
		local tapSize = UDim2.fromOffset(
			math.ceil(pill.Size.X.Offset * s),
			math.ceil(math.max(pill.Size.Y.Offset, S_HIT) * s)
		)
		if tap.Size ~= tapSize then
			tap.Size = tapSize
		end
		local right, bottom = -math.huge, -math.huge
		for _, piece in pieces do
			right = math.max(right, piece.AbsolutePosition.X + piece.AbsoluteSize.X)
			bottom = math.max(bottom, piece.AbsolutePosition.Y + piece.AbsoluteSize.Y)
		end
		local x = if right > -math.huge
			then right - root.AbsolutePosition.X
			else root.AbsoluteSize.X - EDGE
		local y = bottom - root.AbsolutePosition.Y + GAP
		local at = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
		if pill.Position ~= at then
			pill.Position = at
		end
		if tap.Position ~= at then
			tap.Position = at
		end
	end
	local last = -math.huge
	RunService.RenderStepped:Connect(function()
		-- the words change by the minute; the place follows the coin pill each frame (it only writes on a change)
		if os.clock() - last >= REDRAW_SECONDS then
			last = os.clock()
			words()
		end
		draw()
	end)
	local function now()
		words()
		draw()
	end
	local function setOpen(on: boolean)
		openUntil = if on then os.clock() + EventViewRules.OPEN_SECONDS else 0
		now()
	end
	setOpenNow = setOpen
	tap.Activated:Connect(function()
		setOpen(os.clock() >= openUntil)
	end)
	for _, cap in EventRules.EFFECTS do
		ReplicatedStorage:GetAttributeChangedSignal(EventRules.ATTRIBUTE_PREFIX .. cap.name)
			:Connect(now)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. EventRules.FLAG)
		:Connect(now)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. EventViewRules.FLAG)
		:Connect(now)
	now()
end

function EventBanner.setOpen(on: boolean)
	local now = setOpenNow
	if now then
		now(on)
	end
end

return EventBanner
