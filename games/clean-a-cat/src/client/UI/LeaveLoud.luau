--!strict
-- LeaveLoud: the loud leaving screen (issue 4740, switch leaveLoud, off by default). While Roblox's own menu is open two
-- sunbursts fill the screen behind it: tomorrow's gift at the left on pink, a reason to stay at the right on blue (the
-- coins earned offline on green), each picture as large as its side allows with a slow pulse. LeaveLoudRules says what
-- they promise and where every piece goes. Nothing here is pressable, and it never opens by itself.
--
-- Roblox lays its dim over all of this and takes half the light away. Colours picked under that dim (the mockup
-- assets/clean-a-cat/ui/screens/leave-loud.html draws it): yellow and gold come out as mud, white as grey, so each side
-- is one full colour with lighter rays of the same. The rays are plain frames, so nothing has to load for them.
--
-- Built the first time it shows, so with the switch off nothing is made and nothing runs.
--
--   LeaveLoud.show(hooks)   LeaveLoudRules.hooks, tomorrow's first; nil (or none) hides it at once
--   LeaveLoud.warm(icons)   fetches these Icons pictures ahead of the first show
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local LeaveLoudRules = require(Shared:WaitForChild("LeaveLoudRules"))
local LeaveSellRules = require(Shared:WaitForChild("LeaveSellRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TextInkViewRules = require(Shared:WaitForChild("TextInkViewRules"))

local LeaveLoud = {}

local INK = Color3.fromHex("3B0A1E") -- darker than the theme's ink: the dim greys the words, the edge keeps them apart
local FACES: { [string]: { Color3 } } = { -- a side's colour and its rays
	tomorrow = { Color3.fromHex("FF1F8F"), Color3.fromHex("FF78C4") },
	stay = { Color3.fromHex("0096FF"), Color3.fromHex("5FDDFF") },
	earn = { Color3.fromHex("0BCB43"), Color3.fromHex("93FF5E") },
}
local PULSE_SCALE, PULSE_SECONDS = 1.07, 0.8
local MEASURE_AT = 100
local LEAST = 12

type Words = { label: TextLabel, edge: UIStroke }
type SideParts = {
	face: Frame,
	rays: Frame,
	bars: { Frame },
	pic: Frame,
	pulse: UIScale,
	heading: Words,
	big: Words,
	small: Words,
	note: Words,
}
type Parts = {
	gui: ScreenGui,
	safe: ScreenGui, -- empty; its size says what a notch keeps out
	line: Frame,
	sides: { SideParts },
	extras: { Frame },
}

local parts: Parts? = nil
local hooks: { LeaveLoudRules.Hook } = {}
local drawn = "" -- what is on the screen now, so a second's look that changes nothing draws nothing
local beating: { Tween } = {}

local function plain(name: string, parent: Instance, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function clear(name: string, parent: Instance, z: number): Frame
	local f = plain(name, parent, z)
	f.BackgroundTransparency = 1
	return f
end

local function words(name: string, parent: Instance): Words
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.WHITE
	label.Text = ""
	label.ZIndex = 6
	local edge = Instance.new("UIStroke")
	edge.Color = INK
	edge.LineJoinMode = Enum.LineJoinMode.Round
	edge.Parent = label
	label.Parent = parent
	return { label = label, edge = edge }
end

local function wide(text: string): number
	return TextService:GetTextSize(text, MEASURE_AT, Kit.FONT, Vector2.new(100000, 1000)).X
end

-- `text` in `rect` as large as fits, up to `most` px, on as many of `lines` lines as makes it largest. The player's
-- larger text setting is taken off the size first, so words stay in their place (as UI/LeaveSell does, issue 4512).
local function fit(
	target: Words,
	text: string?,
	rect: LeaveLoudRules.Rect?,
	most: number,
	lines: number
)
	local label = target.label
	label.Visible = text ~= nil and rect ~= nil
	if text == nil or rect == nil then
		return
	end
	label.Position = UDim2.fromOffset(rect.x, rect.y)
	label.Size = UDim2.fromOffset(rect.w, rect.h)
	local plus = Comfort.textAdded(1)
	local by = if plus > 0 then 1 else math.max(1, Comfort.textScale())
	local size, shownText = 0, text
	for _, list in LeaveLoudRules.breaks(text, lines) do
		local longest = 0
		for i, one in list do
			list[i] = LeaveLoudRules.plain(one)
			longest = math.max(longest, wide(list[i]))
		end
		local share = (if #list > 1 then 0.9 else 0.84) / #list
		local at = LeaveSellRules.fitSize(
			longest,
			MEASURE_AT,
			rect.w - 8,
			math.min(most, rect.h * share) / by,
			LEAST / by
		)
		if at > size then
			size, shownText = at, table.concat(list, "\n")
		end
	end
	label.Text = shownText
	label.TextSize = if plus > 0 then Kit.sized(size, 1) else size
	Kit.keepSmall(label, size, 1)
	-- the one outline every word has (switch textInk), for the size the words are drawn at
	target.edge.Thickness = if LiveFlags.isOn(TextInkViewRules.FLAG)
		then TextInkViewRules.thickness(size)
		else math.clamp(math.floor(size * 0.1 + 0.5), 2, 7)
end

local function drawPic(pic: Frame, icon: string)
	if pic:GetAttribute("Drawn") ~= icon then
		Icons.draw(icon, pic)
		pic:SetAttribute("Drawn", icon)
	end
end

local function place(piece: GuiObject, rect: LeaveLoudRules.Rect)
	piece.AnchorPoint = Vector2.new(0.5, 0.5)
	piece.Position = UDim2.fromOffset(rect.x + rect.w / 2, rect.y + rect.h / 2)
	piece.Size = UDim2.fromOffset(rect.w, rect.h)
end

local function rest()
	for _, tween in beating do
		tween:Cancel()
	end
	table.clear(beating)
end

-- The one thing that moves: each picture grows and shrinks a little, slowly. Still with Reduced Motion.
local function beat(p: Parts)
	rest()
	for _, side in p.sides do
		side.pulse.Scale = 1
		if side.pic.Visible and not Comfort.reducedMotion() then
			local tween = TweenService:Create(
				side.pulse,
				TweenInfo.new(
					PULSE_SECONDS,
					Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut,
					-1,
					true
				),
				{ Scale = PULSE_SCALE }
			)
			table.insert(beating, tween)
			tween:Play()
		end
	end
end

local function drawRays(side: SideParts, bars: { LeaveLoudRules.Bar }, colour: Color3)
	for i, bar in bars do
		local piece = side.bars[i] or plain("Ray", side.rays, 1)
		side.bars[i] = piece
		piece.Visible = true
		piece.BackgroundColor3 = colour
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromOffset(bar.x, bar.y)
		piece.Size = UDim2.fromOffset(bar.w, bar.h)
		piece.Rotation = bar.turn
	end
	for i = #bars + 1, #side.bars do
		side.bars[i].Visible = false
	end
end

local function drawSide(
	side: SideParts,
	hook: LeaveLoudRules.Hook?,
	at: LeaveLoudRules.Side?,
	beside: boolean
)
	local on = hook ~= nil and at ~= nil
	side.pic.Visible = on
	if hook == nil or at == nil then
		for _, w in { side.heading, side.big, side.small, side.note } do
			w.label.Visible = false
		end
		return
	end
	place(side.pic, at.pic)
	drawPic(side.pic, hook.icon)
	fit(
		side.heading,
		if beside then hook.heading else hook.top,
		at.heading,
		if beside then 100 else 22,
		if beside then 2 else 1
	)
	fit(
		side.big,
		if beside then hook.big else hook.line,
		at.big,
		if beside then 130 else 34,
		if beside then 3 else 1
	)
	fit(side.small, hook.small, at.small, 44, 2)
	fit(side.note, hook.note, at.note, 30, 2)
end

local function draw(p: Parts)
	local size = p.gui.AbsoluteSize
	local inLeft = math.max(p.safe.AbsolutePosition.X - p.gui.AbsolutePosition.X, 0)
	local inRight = math.max(size.X - p.safe.AbsoluteSize.X - inLeft, 0)
	local layout = LeaveLoudRules.layout(
		size.X,
		size.Y,
		GuiService:GetGuiInset().Y,
		inLeft,
		inRight,
		GuiService.TopbarInset.Min.X
	)
	if layout == nil then
		return
	end
	local both = #hooks > 1
	-- one hook alone fills the screen in its colour: at both sides of the menu, or once along the strip
	local first, second = hooks[1], hooks[2] or hooks[1]
	local left: LeaveLoudRules.Side = if both then layout.left else layout.whole or layout.left
	local right: LeaveLoudRules.Side? = if both or layout.beside then layout.right else nil
	local split = if right then layout.split else size.X
	local places: { LeaveLoudRules.Side? } = { left, right }
	for i, hook in { first, second } do
		local side = p.sides[i]
		local at = places[i]
		local face = FACES[hook.key] or FACES.stay
		side.face.Visible = at ~= nil
		side.rays.Visible = at ~= nil
		drawSide(side, hook, at, layout.beside)
		if at then
			local from = if i == 1 then 0 else split
			side.face.BackgroundColor3 = face[1]
			side.face.Position = UDim2.fromOffset(from, 0)
			side.face.Size = UDim2.fromOffset(size.X - from, size.Y)
			local x, y = at.pic.x + at.pic.w / 2, at.pic.y + at.pic.h / 2
			drawRays(
				side,
				LeaveLoudRules.rays(x, y, size.X, size.Y, if i == 1 then nil else split),
				face[2]
			)
		end
	end
	p.line.Visible = both
	p.line.Position = UDim2.fromOffset(math.floor(layout.split - LeaveLoudRules.LINE_PX / 2), 0)
	p.line.Size = UDim2.fromOffset(LeaveLoudRules.LINE_PX, size.Y)
	for i, pic in p.extras do
		local at = layout.extras[i]
		pic.Visible = at ~= nil
		if at then
			place(pic, at)
			drawPic(pic, (if i > 2 then second else first).icon)
		end
	end
end

local function build(): Parts?
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "LeaveLoud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None -- to every edge; the words keep clear of a notch (LeaveLoudRules)
	gui.DisplayOrder = 1002 -- over PauseSummary's backdrop
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	local safe = Instance.new("ScreenGui")
	safe.Name = "LeaveLoudSafe"
	safe.ResetOnSpawn = false
	safe.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	safe.Parent = playerGui
	local sides: { SideParts } = {}
	for i, name in { "Left", "Right" } do
		-- the left's rays run on under the right's face, so the right stands a layer over them
		local face = plain(`{name}Face`, gui, i * 2 - 1)
		local rays = clear(`{name}Rays`, gui, i * 2)
		rays.Size = UDim2.fromScale(1, 1)
		local pic = clear(`{name}Pic`, gui, 5)
		local pulse = Instance.new("UIScale")
		pulse.Parent = pic
		sides[i] = {
			face = face,
			rays = rays,
			bars = {},
			pic = pic,
			pulse = pulse,
			heading = words(`{name}Heading`, gui),
			big = words(`{name}Big`, gui),
			small = words(`{name}Small`, gui),
			note = words(`{name}Note`, gui),
		}
	end
	local line = plain("Line", gui, 5)
	line.BackgroundColor3 = Kit.WHITE
	local extras: { Frame } = {}
	for i = 1, 4 do
		extras[i] = clear(`ExtraPic{i}`, gui, 5)
	end
	local p: Parts = { gui = gui, safe = safe, line = line, sides = sides, extras = extras }
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if gui.Enabled then
			draw(p)
			beat(p)
		end
	end)
	gui.Parent = playerGui
	return p
end

local function signature(): string
	local out: { string } = {}
	for _, h in hooks do
		table.insert(
			out,
			table.concat({ h.key, h.icon, h.heading, h.big, h.small, h.note or "" }, "|")
		)
	end
	return table.concat(out, "#")
end

function LeaveLoud.show(newHooks: { LeaveLoudRules.Hook }?)
	if newHooks == nil or #newHooks == 0 then
		local p = parts
		if p and p.gui.Enabled then
			p.gui.Enabled = false
			rest()
		end
		drawn = ""
		return
	end
	hooks = newHooks
	local now = signature()
	if now == drawn then
		return
	end
	local p = parts or build()
	parts = p
	if p == nil then
		return
	end
	local was = p.gui.Enabled
	p.gui.Enabled = true
	draw(p)
	drawn = now
	if not was then
		beat(p)
	end
end

function LeaveLoud.warm(icons: { string })
	local holder = Instance.new("Frame")
	local labels: { Instance } = {}
	for _, name in icons do
		local spot = Instance.new("Frame")
		spot.Parent = holder
		table.insert(labels, Icons.draw(name, spot))
	end
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, labels)
		holder:Destroy()
	end)
end

return LeaveLoud
