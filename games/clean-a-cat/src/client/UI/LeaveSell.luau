--!strict
-- LeaveSell: the big hooks on the leave screen (issue 3299, switch leaveSell, off by default). Drawn over
-- UI/PauseSummary's backdrop while Roblox's own menu is open: the next daily reward ("DAY 2 REWARD" with its picture)
-- on a pink card at the left and "EARNS OFFLINE +61 an hour" on a gold card at the right, white chunky words with a
-- dark berry outline. Where Roblox's menu leaves no room beside it (a phone: the menu fills the screen under the top
-- bar and nothing of ours can draw over it) the same two hooks go in a banner in the top bar strip, right of
-- Roblox's own buttons. LeaveSellRules says what the hooks are and where each piece goes. Nothing here is pressable,
-- and it never opens anything by itself.
-- (leaveHalves, issue 4580) With that switch on, two very bright halves fill the whole screen behind Roblox's menu and
-- its dim instead: pink with the reward at the left, green with the coins at the right, the same words and pictures
-- with no box, where the menu leaves them in view (LeaveSellRules.halves).
--
-- Every word is sized here from its measured width (LeaveSellRules.fitSize), never with TextScaled: on a device a
-- TextScaled label with TextWrapped off drew at a few px (Derek's computer picture, 2026-12-16: "+1,382" and
-- "Tomorrow" tiny on the pauseSummary cards).
--
--   LeaveSell.build(playerGui)   makes its ScreenGui once, hidden
--   LeaveSell.set(hooks)         LeaveSellRules.hooks: the reward first, then what is earned away
--   LeaveSell.setShown(on)       shows it at once, hides it at once
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LeaveSellRules = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LeaveSellRules")
)
local LiveFlags =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags"))

local LeaveSell = {}

local BERRY = Color3.fromHex("662E37") -- the warm theme's ink: every outline here
-- each card's face, lighter at the top: raspberry pink for the gift, gold for coins
local FACES: { [string]: { Color3 } } = {
	reward = { Color3.fromHex("FF9CC2"), Color3.fromHex("EE4F8B") },
	earn = { Color3.fromHex("FFE27A"), Color3.fromHex("FFAE2B") },
}
-- (leaveHalves) plain full colours: Roblox's dim takes half the light away, and gold came out as mud under it
local BRIGHT: { [string]: Color3 } = {
	reward = Color3.fromHex("FF55A6"),
	earn = Color3.fromHex("3DEB66"),
}
local LINE_PX = 8 -- the white line between the halves
local MIN_TEXT = 14
local HALF_MIN_TEXT = 12 -- (leaveHalves) the longest gift on the smallest phone
local MEASURE_AT = 100
local TALLEST = 3 -- a card's words and picture take at most this many times its inside width, top to bottom

type Words = { label: TextLabel, edge: UIStroke }

type CardParts = {
	frame: Frame,
	face: UIGradient,
	heading: Words,
	plate: Frame,
	pic: Frame,
	big: Words,
	small: Words,
	note: Words,
}

type HalfParts = {
	frame: Frame,
	face: UIGradient,
	pic: Frame,
	heading: Words,
	line: Words,
}

type HalvesParts = {
	safe: ScreenGui, -- empty; its size says what a notch keeps out
	back: Frame,
	left: Frame,
	right: Frame, -- under the strip at the top; `rightTop` and `lineTop` are the same two pieces in it
	line: Frame,
	rightTop: Frame,
	lineTop: Frame,
	stacks: { CardParts }, -- beside the menu
	strips: { HalfParts }, -- over it
	pics: { Frame },
}

type Parts = {
	gui: ScreenGui,
	cards: { CardParts },
	banner: Frame,
	halves: { HalfParts },
}

local parts: Parts? = nil
local halvesParts: HalvesParts? = nil -- built the first time the halves show
local shown = false
local hooks: { LeaveSellRules.Hook } = {}

local function words(name: string, parent: Instance): Words
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.TextColor3 = Kit.WHITE
	l.TextSize = MIN_TEXT
	l.TextWrapped = false
	l.Text = ""
	local edge = Instance.new("UIStroke")
	edge.Color = BERRY
	edge.Thickness = 2
	edge.LineJoinMode = Enum.LineJoinMode.Round
	edge.Parent = l
	l.Parent = parent
	return { label = l, edge = edge }
end

local function wide(text: string): number
	return TextService:GetTextSize(text, MEASURE_AT, Kit.FONT, Vector2.new(100000, 1000)).X
end

-- (leaveFit, issue 4445) Roblox draws words bigger than their TextSize at a larger text setting, and `wide` measures
-- them as drawn: the sizes here come down by as much, so words stay in their box. 1 with the switch off.
local function grown(): number
	return if LiveFlags.isOn(LeaveSellRules.FIT_FLAG)
			or LiveFlags.isOn(LeaveSellRules.HALVES_FLAG)
		then math.max(1, Comfort.textScale())
		else 1
end

-- (bigTextTrue, issue 4512) the screen px Roblox adds to words here (this screen has no UIScale), 0 with the switch off:
-- then a size is worked out as drawn and the TextSize is that less what Roblox adds, as `wide` does not count it.
local function added(): number
	return if LiveFlags.isOn(LeaveSellRules.FIT_FLAG) then Comfort.textAdded(1) else 0
end

-- Draws `text` in the box (x, y, w, h) of `w.label`'s parent as large as fits, up to `most` px: on one line, or on
-- two (split between words where the longer line is shortest) when that comes out larger and `two` allows it.
local function fit(
	target: Words,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	most: number,
	two: boolean,
	least: number?
)
	local floor = least or MIN_TEXT
	local label = target.label
	label.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
	label.Size = UDim2.fromOffset(math.max(math.floor(w), 1), math.max(math.floor(h), 1))
	local shownText = text
	local plus = added()
	local by = if plus > 0 then 1 else grown()
	-- the outline takes room too: keep it inside the box
	local size = LeaveSellRules.fitSize(
		wide(text),
		MEASURE_AT,
		w - 8,
		math.min(most, h * 0.82) / by,
		floor / by
	)
	if two then
		local list = string.split(text, " ")
		for cut = 1, #list - 1 do
			local a = table.concat(list, " ", 1, cut)
			local b = table.concat(list, " ", cut + 1)
			local longest = math.max(wide(a), wide(b))
			local twoSize = LeaveSellRules.fitSize(
				longest,
				MEASURE_AT,
				w - 8,
				math.min(most, h * 0.44) / by,
				floor / by
			)
			if twoSize > size then
				size = twoSize
				shownText = `{a}\n{b}`
			end
		end
	end
	label.Text = shownText
	label.TextSize = if plus > 0 then Kit.sized(size, 1) else size
	if LiveFlags.isOn(LeaveSellRules.FIT_FLAG) then
		-- (bigTextTrue, issue 4673) words smaller than what Roblox adds cannot be held by their TextSize alone
		Kit.keepSmall(label, math.floor(size), 1)
	end
	target.edge.Thickness = math.clamp(math.floor(size * 0.09 + 0.5), 2, 6)
end

local function square(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Parent = parent
	return f
end

local function face(frame: Frame): UIGradient
	frame.BackgroundColor3 = Kit.WHITE
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Parent = frame
	return g
end

local function undress(frame: Frame)
	frame.BackgroundTransparency = 1
	local edge = frame:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if edge then
		edge.Enabled = false
	end
end

-- `bare` (leaveHalves): the words and the picture alone, with no box behind them
local function card(name: string, parent: Instance, bare: boolean?): CardParts
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Visible = false
	Kit.corner(frame, UDim.new(0, 24))
	Kit.stroke(frame, 4).Color = BERRY
	local gradient = face(frame)
	if bare then
		undress(frame)
	end
	local heading = words("Heading", frame)
	-- the picture sits on a soft white round plate, so it reads on either face
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.BackgroundColor3 = Kit.WHITE
	plate.BackgroundTransparency = if bare then 1 else 0.25
	plate.BorderSizePixel = 0
	Kit.corner(plate, UDim.new(0.5, 0))
	plate.Parent = frame
	local pic = square("Pic", plate)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(0.82, 0.82)
	frame.Parent = parent
	return {
		frame = frame,
		face = gradient,
		heading = heading,
		plate = plate,
		pic = pic,
		big = words("Big", frame),
		small = words("Small", frame),
		note = words("Note", frame),
	}
end

local function half(name: string, parent: Instance, bare: boolean?): HalfParts
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Visible = false
	Kit.corner(frame, UDim.new(0, 16))
	Kit.stroke(frame, 3).Color = BERRY
	local gradient = face(frame)
	if bare then
		undress(frame)
	end
	local pic = square("Pic", frame)
	frame.Parent = parent
	return {
		frame = frame,
		face = gradient,
		pic = pic,
		heading = words("Heading", frame),
		line = words("Line", frame),
	}
end

local function drawPic(pic: Frame, icon: string)
	if pic:GetAttribute("Drawn") ~= icon then
		Icons.draw(icon, pic)
		pic:SetAttribute("Drawn", icon)
	end
end

local function paint(gradient: UIGradient, key: string)
	local colours = FACES[key] or FACES.reward
	gradient.Color = ColorSequence.new(colours[1], colours[2])
end

local function drawCard(c: CardParts, hook: LeaveSellRules.Hook?, rect: LeaveSellRules.Rect?)
	c.frame.Visible = hook ~= nil and rect ~= nil
	if hook == nil or rect == nil then
		return
	end
	c.frame.Position = UDim2.fromOffset(rect.x, rect.y)
	c.frame.Size = UDim2.fromOffset(rect.w, rect.h)
	paint(c.face, hook.key)
	local pad = math.clamp(math.floor(rect.w * 0.06), 8, 24)
	-- the words and the picture stay one group in the card's middle: a tall narrow card (a tablet's strip) would
	-- otherwise spread them far apart
	local w = rect.w - 2 * pad
	local h = math.min(rect.h - 2 * pad, w * TALLEST)
	local top = math.floor((rect.h - h) / 2)
	fit(c.heading, hook.heading, pad, top, w, h * 0.2, 76, true)
	local side = math.floor(math.min(w * 0.86, h * 0.36))
	c.plate.Size = UDim2.fromOffset(side, side)
	c.plate.Position =
		UDim2.fromOffset(pad + math.floor((w - side) / 2), top + math.floor(h * 0.22))
	drawPic(c.pic, hook.icon)
	fit(c.big, hook.big, pad, top + h * 0.6, w, h * 0.18, 110, true)
	fit(c.small, hook.small, pad, top + h * 0.79, w, h * 0.1, 48, false)
	local note = hook.note
	c.note.label.Visible = note ~= nil
	if note ~= nil then
		fit(c.note, note, pad, top + h * 0.89, w, h * 0.11, 30, true)
	end
end

local function drawHalf(
	p: HalfParts,
	hook: LeaveSellRules.Hook?,
	x: number,
	w: number,
	h: number,
	bright: boolean? -- (leaveHalves) the strip's own two lines
)
	p.frame.Visible = hook ~= nil
	if hook == nil then
		return
	end
	p.frame.Position = UDim2.fromOffset(x, 0)
	p.frame.Size = UDim2.fromOffset(w, h)
	paint(p.face, hook.key)
	local side = h - 8
	p.pic.Position = UDim2.fromOffset(6, 4)
	p.pic.Size = UDim2.fromOffset(side, side)
	drawPic(p.pic, hook.icon)
	local left = side + 10
	local room = w - left - 6
	local heading, line = hook.heading, hook.line
	if bright then
		heading, line = LeaveSellRules.halfWords(hook)
	elseif LiveFlags.isOn(LeaveSellRules.FIT_FLAG) then
		-- (issue 4445) on the smallest phone "Star Crate +2500, ready now!" ran past the pill at the smallest text
		local needs = wide(line) * MIN_TEXT / (if added() > 0 then 1 else grown()) / MEASURE_AT
		heading, line = LeaveSellRules.bannerWords(hook, needs, room - 8)
	end
	local least = if bright then HALF_MIN_TEXT else MIN_TEXT
	fit(p.heading, heading, left, 2, room, h * 0.44, 22, false, least)
	fit(p.line, line, left, h * 0.42, room, h * 0.56, 30, false, least)
end

local function plain(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function buildHalves(gui: ScreenGui): HalvesParts
	local safe = Instance.new("ScreenGui")
	safe.Name = "LeaveSellSafe"
	safe.ResetOnSpawn = false
	safe.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	safe.Parent = gui.Parent
	local back = plain("Halves", gui)
	back.Size = UDim2.fromScale(1, 1)
	local left = plain("Left", back)
	left.Size = UDim2.fromScale(1, 1)
	local right = plain("Right", back)
	right.AnchorPoint = Vector2.new(0.5, 0.5)
	local line = plain("Line", back)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BackgroundColor3 = Kit.WHITE
	local rightTop = plain("RightTop", back)
	local lineTop = plain("LineTop", back)
	lineTop.BackgroundColor3 = Kit.WHITE
	-- a soft light from the top over both
	local light = plain("Light", back)
	light.Size = UDim2.fromScale(1, 1)
	light.BackgroundColor3 = Kit.WHITE
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new(0.8, 1)
	fade.Parent = light
	local pics: { Frame } = {}
	for i = 1, 4 do
		pics[i] = square(`Pic{i}`, back)
	end
	return {
		safe = safe,
		back = back,
		left = left,
		right = right,
		line = line,
		rightTop = rightTop,
		lineTop = lineTop,
		stacks = { card("Reward", back, true), card("Earn", back, true) },
		strips = { half("RewardStrip", back, true), half("EarnStrip", back, true) },
		pics = pics,
	}
end

-- (leaveHalves) The two bright halves over the whole screen, `size` px; one hook alone takes all of it.
local function drawHalves(p: HalvesParts, gui: ScreenGui, size: Vector2)
	local inLeft = math.max(p.safe.AbsolutePosition.X - gui.AbsolutePosition.X, 0)
	local inRight = math.max(size.X - p.safe.AbsoluteSize.X - inLeft, 0)
	local layout = LeaveSellRules.halves(
		size.X,
		size.Y,
		GuiService:GetGuiInset().Y,
		inLeft,
		inRight,
		GuiService.TopbarInset.Min.X
	)
	p.back.Visible = layout ~= nil
	if layout == nil then
		return
	end
	local both = #hooks > 1
	p.left.BackgroundColor3 = BRIGHT[hooks[1].key] or BRIGHT.reward
	for _, piece in { p.right, p.line, p.rightTop, p.lineTop } do
		piece.Visible = both
	end
	if both then
		local colour = BRIGHT[hooks[2].key] or BRIGHT.earn
		p.right.BackgroundColor3 = colour
		p.rightTop.BackgroundColor3 = colour
		-- the line stands straight in the strip at the top, then leans to end as far left at the bottom, so each colour
		-- has half the screen: a sheet larger than the screen, turned so its left edge is the line
		local strip = LeaveSellRules.MENU_TOP_PX
		local turn = math.atan2(2 * layout.split - size.X, size.Y - strip)
		local far = size.X + size.Y
		local x, y = size.X / 2, (strip + size.Y) / 2
		p.right.Size = UDim2.fromOffset(far, far)
		p.right.Rotation = math.deg(turn)
		p.right.Position =
			UDim2.fromOffset(x + math.cos(turn) * far / 2, y + math.sin(turn) * far / 2)
		p.line.Size = UDim2.fromOffset(LINE_PX, far)
		p.line.Rotation = math.deg(turn)
		p.line.Position = UDim2.fromOffset(x, y)
		p.rightTop.Position = UDim2.fromOffset(layout.split, 0)
		p.rightTop.Size = UDim2.fromOffset(size.X - layout.split, strip)
		p.lineTop.Position = UDim2.fromOffset(layout.split - LINE_PX / 2, 0)
		p.lineTop.Size = UDim2.fromOffset(LINE_PX, strip)
	end
	for i, key in { "reward", "earn" } do
		local hook: LeaveSellRules.Hook? = nil
		for _, candidate in hooks do
			if candidate.key == key then
				hook = candidate
			end
		end
		local rect = if i == 1 then layout.left else layout.right
		drawCard(p.stacks[i], hook, if layout.beside then rect else nil)
		local strip = p.strips[i]
		if hook == nil or layout.beside then
			strip.frame.Visible = false
		else
			local at = if both then rect else layout.whole
			drawHalf(strip, hook, at.x, at.w, at.h, true)
		end
	end
	for i, pic in p.pics do
		local at = layout.pics[i]
		pic.Visible = at ~= nil
		if at ~= nil then
			pic.Position = UDim2.fromOffset(at.x, at.y)
			pic.Size = UDim2.fromOffset(at.w, at.h)
			drawPic(pic, (if both and i > 2 then hooks[2] else hooks[1]).icon)
		end
	end
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	p.gui.Enabled = shown and #hooks > 0
	if not p.gui.Enabled then
		return
	end
	local size = p.gui.AbsoluteSize
	local bright = LiveFlags.isOn(LeaveSellRules.HALVES_FLAG)
	if halvesParts then
		halvesParts.back.Visible = bright
	end
	if bright then
		local h = halvesParts or buildHalves(p.gui)
		halvesParts = h
		for _, c in p.cards do
			c.frame.Visible = false
		end
		p.banner.Visible = false
		drawHalves(h, p.gui, size)
		return
	end
	local layout = LeaveSellRules.layout(
		size.X,
		size.Y,
		GuiService:GetGuiInset().Y,
		LiveFlags.isOn(LeaveSellRules.ONCE_FLAG) -- (leaveOnce, issue 3706) the cards or the banner, never both
	)
	local cards = layout.cards
	-- the reward takes the left side and what is earned the right; one hook alone keeps its own side
	for i, c in p.cards do
		local key = if i == 1 then "reward" else "earn"
		local hook: LeaveSellRules.Hook? = nil
		for _, candidate in hooks do
			if candidate.key == key then
				hook = candidate
			end
		end
		drawCard(c, hook, if cards then (if i == 1 then cards.left else cards.right) else nil)
	end
	local banner = layout.banner
	p.banner.Visible = banner ~= nil
	if banner ~= nil then
		p.banner.Position = UDim2.fromOffset(banner.x, banner.y)
		p.banner.Size = UDim2.fromOffset(banner.w, banner.h)
		local gap = LeaveSellRules.BANNER_GAP_PX
		local each = math.floor((banner.w - gap) / 2)
		local start = if #hooks == 1 then math.floor((banner.w - each) / 2) else 0
		for i, h in p.halves do
			drawHalf(h, hooks[i], start + (i - 1) * (each + gap), each, banner.h)
		end
	end
end

function LeaveSell.set(newHooks: { LeaveSellRules.Hook })
	hooks = newHooks
	redraw()
end

function LeaveSell.setShown(on: boolean)
	if on == shown then
		return
	end
	shown = on
	redraw()
end

function LeaveSell.build(playerGui: Instance)
	local gui = Instance.new("ScreenGui")
	gui.Name = "LeaveSell"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true -- the banner sits in the top bar strip
	gui.ScreenInsets = Enum.ScreenInsets.None -- placed in screen px; LeaveSellRules keeps clear of a notch
	gui.DisplayOrder = 1001 -- over PauseSummary's backdrop
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	local cards = { card("Reward", gui), card("Earn", gui) }
	local banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.BackgroundTransparency = 1
	banner.Visible = false
	banner.Parent = gui
	local halves = { half("Half1", banner), half("Half2", banner) }
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
	gui.Parent = playerGui
	parts = { gui = gui, cards = cards, banner = banner, halves = halves }
	redraw()
end

return LeaveSell
