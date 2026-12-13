--!strict
-- LoadingScreen (switch loadingScreen, issue 2719): a quick loading screen on every join after the first, never on
-- the first join's tutorial. Derek, 2026-12-09: "maybe put a quick loading screen with a skip button, especially since
-- the quick loading screen is only going to take a second ... It just gets rid of the screen is all it does. Also make
-- sure there's no black bars on the top or bottom on phone during it."
--
-- Two layers:
--   Back   a soft pink winter sky, white snow hills, falling snow and a few soap bubbles, with Suds on the hill. It
--          ignores the top bar and every safe inset (ScreenInsets None), so it fills the whole phone screen with no
--          bars at the top, bottom or sides. A blank button over it keeps taps off the HUD underneath.
--   Front  the game's name, the percent, a bar and Skip, inside the safe area (CoreUISafeInsets), so nothing sits
--          under a notch or Roblox's own buttons. Sized on Kit's 1280 x 720 design canvas.
-- The percent comes from LoadingScreenRules (the content queue, game:IsLoaded() and about a second of time). At 100
-- it holds a moment and fades; Skip takes it away at once and does nothing else.
--
--   LoadingScreen.start(playerGui)       once at UI.init: shows it on a later join with the switch on
--   LoadingScreen.show(playerGui, pct)   draws it frozen at pct (the UI gate's scene); nil pct takes it away
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LoadingScreenRules = require(Shared:WaitForChild("LoadingScreenRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local LoadingScreen = {}

-- White and soft pink, warm berry ink (the warmTheme look, issue 2543); no purple.
local INK = Color3.fromHex("662E37")
local SKY_TOP = Color3.fromHex("FFC6D9")
local SKY_BOTTOM = Color3.fromHex("FFF6F9")
local HILL_BACK = Color3.fromHex("FBDCE7")
local HILL_MID = Color3.fromHex("FFEEF4")
local HILL_FRONT = Color3.fromHex("FFFFFF")
local PINE = Color3.fromHex("8FCFB2") -- a soft mint pine, gentle beside the pinks
local PINK_TOP = Color3.fromHex("FF8FB4")
local PINK_BOTTOM = Color3.fromHex("EC5F8D")

local ORDER = 1100 -- over every ScreenGui of ours (PauseSummary is 1000)
local FLAKES = 26
local BUBBLES = 6
local COLUMN = Vector2.new(560, 330) -- design px of the front column
local TAP_HEIGHT = 64 -- design px: 48 real px at the smallest scale (0.75), over the 44 px floor

type Mover = { gui: Frame, x: number, speed: number, sway: number, phase: number, y: number }

type Parts = {
	back: ScreenGui,
	front: ScreenGui,
	backGroup: CanvasGroup,
	frontGroup: CanvasGroup,
	percent: TextLabel,
	fill: Frame,
	scale: UIScale,
	movers: { Mover },
	stepped: RBXScriptConnection?,
	resized: RBXScriptConnection?,
	gone: boolean,
}

local current: Parts? = nil

local function frame(name: string, parent: Instance, colour: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = colour
	f.Parent = parent
	return f
end

local function round(parent: Instance)
	Kit.corner(parent, UDim.new(0.5, 0))
end

local function inkStroke(parent: Instance, thickness: number, colour: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = colour or INK
	s.Thickness = thickness
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

local function words(
	name: string,
	parent: Instance,
	text: string,
	size: number,
	order: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.Text = text
	label.TextSize = size
	label.TextColor3 = Kit.WHITE
	label.Size = UDim2.new(1, 0, 0, size + 8)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.LayoutOrder = order
	label.Parent = parent
	inkStroke(label, math.max(3, math.floor(size / 16)))
	return label
end

-- A hill: a big circle whose top shows above the bottom of the screen (`top` is its top edge, `width` its
-- diameter, both shares of the screen).
local function hill(
	parent: Instance,
	name: string,
	colour: Color3,
	x: number,
	top: number,
	width: number,
	z: number
)
	local h = frame(name, parent, colour)
	h.AnchorPoint = Vector2.new(0.5, 0)
	h.Position = UDim2.fromScale(x, top)
	h.Size = UDim2.fromScale(width, width)
	h.ZIndex = z
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.DominantAxis = Enum.DominantAxis.Width
	ratio.Parent = h
	round(h)
end

-- A snowy pine: three turned squares stacked into a pine's zigzag outline, with a white cap on the tip; its
-- foot stands behind a nearer hill. `height` is a share of the screen's height.
local function pine(parent: Instance, x: number, foot: number, height: number, z: number)
	local holder = Instance.new("Frame")
	holder.Name = "Pine"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.fromScale(x, foot)
	holder.Size = UDim2.fromScale(0, height)
	holder.ZIndex = z
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 0.6
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.Parent = holder
	holder.Parent = parent
	for i, tier in { { 0.5, 0.24 }, { 0.7, 0.537 }, { 0.9, 0.918 } } do
		local leaf = frame("Tier", holder, PINE)
		leaf.AnchorPoint = Vector2.new(0.5, 0.5)
		leaf.Position = UDim2.fromScale(0.5, tier[2])
		leaf.Size = UDim2.fromScale(tier[1], tier[1] * 0.6)
		leaf.Rotation = 45
		leaf.ZIndex = z + 4 - i -- the top tier over the one below it
		Kit.corner(leaf, UDim.new(0.12, 0))
	end
	-- a snow cap on the tip: a small turned square whose top corner is the top tier's
	local cap = frame("Cap", holder, Kit.WHITE)
	cap.AnchorPoint = Vector2.new(0.5, 0.5)
	cap.Position = UDim2.fromScale(0.5, 0.112)
	cap.Size = UDim2.fromScale(0.2, 0.12)
	cap.Rotation = 45
	cap.ZIndex = z + 4
	Kit.corner(cap, UDim.new(0.2, 0))
end

-- The sky, hills, snow, bubbles and Suds: the whole screen, under the notch and the top bar too.
local function buildBack(playerGui: Instance): (ScreenGui, CanvasGroup, { Mover })
	local gui = Instance.new("ScreenGui")
	gui.Name = "LoadingScreenBack"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true -- over the top bar strip: no bar at the top
	gui.ScreenInsets = Enum.ScreenInsets.None -- and none at a notch phone's sides or bottom
	gui.DisplayOrder = ORDER
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local group = Instance.new("CanvasGroup")
	group.Name = "Scene"
	group.Size = UDim2.fromScale(1, 1)
	group.BorderSizePixel = 0
	group.BackgroundColor3 = Kit.WHITE
	group.Parent = gui
	local sky = Instance.new("UIGradient")
	sky.Rotation = 90
	sky.Color = ColorSequence.new(SKY_TOP, SKY_BOTTOM)
	sky.Parent = group
	-- a soft winter sun with a glow ring
	local glow = frame("Glow", group, Kit.WHITE)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.2, 0.2)
	glow.Size = UDim2.fromScale(0.3, 0.3)
	glow.BackgroundTransparency = 0.7
	glow.ZIndex = 1
	local glowRatio = Instance.new("UIAspectRatioConstraint")
	glowRatio.DominantAxis = Enum.DominantAxis.Height
	glowRatio.Parent = glow
	round(glow)
	local sun = frame("Sun", glow, Kit.WHITE)
	sun.AnchorPoint = Vector2.new(0.5, 0.5)
	sun.Position = UDim2.fromScale(0.5, 0.5)
	sun.Size = UDim2.fromScale(0.56, 0.56)
	sun.ZIndex = 2
	round(sun)
	-- the hills, back to front, with pines between the far hills and the near ones
	hill(group, "HillBack", HILL_BACK, 0.2, 0.5, 1.0, 3)
	hill(group, "HillBackRight", HILL_BACK, 0.85, 0.46, 0.9, 3)
	pine(group, 0.3, 0.8, 0.3, 4)
	pine(group, 0.08, 0.76, 0.22, 4)
	pine(group, 0.74, 0.76, 0.3, 4)
	pine(group, 0.9, 0.72, 0.24, 4)
	hill(group, "HillMid", HILL_MID, 0.7, 0.64, 1.3, 8)
	hill(group, "HillFront", HILL_FRONT, 0.25, 0.74, 1.4, 9)
	-- Suds on the front hill, waving the player back in
	local suds = Instance.new("Frame")
	suds.Name = "Suds"
	suds.BackgroundTransparency = 1
	suds.AnchorPoint = Vector2.new(0.5, 1)
	suds.Position = UDim2.fromScale(0.15, 0.93)
	suds.Size = UDim2.fromScale(0.3, 0.3)
	suds.ZIndex = 10
	local sudsRatio = Instance.new("UIAspectRatioConstraint")
	sudsRatio.DominantAxis = Enum.DominantAxis.Height
	sudsRatio.Parent = suds
	suds.Parent = group
	local tile = Portraits.draw("Suds", "Common", suds, true)
	tile.BackgroundColor3 = Kit.WHITE
	inkStroke(tile, 4, PINK_BOTTOM)
	-- falling snow and a few rising soap bubbles
	local movers: { Mover } = {}
	local rng = Random.new()
	for i = 1, FLAKES do
		local px = rng:NextInteger(4, 9)
		local flake = frame("Flake", group, Kit.WHITE)
		flake.AnchorPoint = Vector2.new(0.5, 0.5)
		flake.Size = UDim2.fromOffset(px, px)
		flake.BackgroundTransparency = rng:NextNumber(0, 0.25)
		flake.ZIndex = 11
		round(flake)
		local fallStroke = inkStroke(flake, 1, HILL_BACK) -- a faint rim so a flake shows against the white hills
		fallStroke.Transparency = 0.3
		table.insert(movers, {
			gui = flake,
			x = rng:NextNumber(0, 1),
			speed = rng:NextNumber(0.08, 0.16),
			sway = rng:NextNumber(0.004, 0.012),
			phase = rng:NextNumber(0, math.pi * 2),
			y = (i / FLAKES) * 1.1 - 0.05,
		})
	end
	for i = 1, BUBBLES do
		local px = rng:NextInteger(18, 34)
		local bubble = frame("Bubble", group, Kit.WHITE)
		bubble.AnchorPoint = Vector2.new(0.5, 0.5)
		bubble.Size = UDim2.fromOffset(px, px)
		bubble.BackgroundTransparency = 0.8
		bubble.ZIndex = 11
		round(bubble)
		local rim = inkStroke(bubble, 2, Kit.WHITE)
		rim.Transparency = 0.1
		table.insert(movers, {
			gui = bubble,
			x = rng:NextNumber(0.55, 0.95),
			speed = -rng:NextNumber(0.05, 0.09), -- up
			sway = rng:NextNumber(0.01, 0.02),
			phase = rng:NextNumber(0, math.pi * 2),
			y = 0.3 + (i / BUBBLES) * 0.7,
		})
	end
	for _, m in movers do
		m.gui.Position = UDim2.fromScale(m.x, m.y)
	end
	-- a blank button over the scene so a tap never reaches the HUD underneath (an Active frame does not block buttons)
	local sink = Instance.new("TextButton")
	sink.Name = "Sink"
	sink.Text = ""
	sink.AutoButtonColor = false
	sink.BackgroundTransparency = 1
	sink.Size = UDim2.fromScale(1, 1)
	sink.ZIndex = 12
	sink.Selectable = false
	sink.Parent = group
	gui.Parent = playerGui
	return gui, group, movers
end

-- The chevron after Skip: two short rounded bars, white with an ink rim.
local function chevron(parent: Instance)
	local holder = Instance.new("Frame")
	holder.Name = "Arrow"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(20, 28)
	holder.LayoutOrder = 2
	holder.Parent = parent
	for i, angle in { 45, -45 } do
		local bar = frame("Bar", holder, Kit.WHITE)
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.new(0.5, 0, 0.5, if i == 1 then -6 else 6)
		bar.Size = UDim2.fromOffset(18, 7)
		bar.Rotation = angle
		round(bar)
		inkStroke(bar, 2)
	end
end

-- The name, percent, bar and Skip: inside the safe area.
local function buildFront(
	playerGui: Instance,
	onSkip: () -> ()
): (ScreenGui, CanvasGroup, TextLabel, Frame, UIScale)
	local gui = Instance.new("ScreenGui")
	gui.Name = "LoadingScreenFront"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false -- under Roblox's top bar buttons, never behind them
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- clear of a notch
	gui.DisplayOrder = ORDER + 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local group = Instance.new("CanvasGroup")
	group.Name = "Content"
	group.BackgroundTransparency = 1
	group.Size = UDim2.fromScale(1, 1)
	group.Parent = gui
	local column = Instance.new("Frame")
	column.Name = "Column"
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(0.5, 0.5)
	column.Position = UDim2.fromScale(0.5, 0.46)
	column.Size = UDim2.fromOffset(COLUMN.X, COLUMN.Y)
	column.Parent = group
	local scale = Instance.new("UIScale")
	scale.Parent = column
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 12)
	list.Parent = column
	words("Title", column, "Clean a Cat", 80, 1)
	local percent = words("Percent", column, "0%", 60, 2)
	-- the bar
	local track = frame("Bar", column, Kit.WHITE)
	track.Size = UDim2.fromOffset(340, 24)
	track.LayoutOrder = 3
	round(track)
	inkStroke(track, 3)
	local fill = frame("Fill", track, Kit.WHITE)
	fill.Size = UDim2.fromScale(0, 1)
	round(fill)
	local fillShade = Instance.new("UIGradient")
	fillShade.Rotation = 90
	fillShade.Color = ColorSequence.new(PINK_TOP, PINK_BOTTOM)
	fillShade.Parent = fill
	-- a gap, then Skip
	local gap = Instance.new("Frame")
	gap.Name = "Gap"
	gap.BackgroundTransparency = 1
	gap.Size = UDim2.fromOffset(1, 8)
	gap.LayoutOrder = 4
	gap.Parent = column
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Text = ""
	skip.AutoButtonColor = true
	skip.BorderSizePixel = 0
	skip.BackgroundColor3 = Kit.WHITE
	skip.Size = UDim2.fromOffset(200 + 2 * Kit.textGrow(36), TAP_HEIGHT) -- (textSizeFit) room for a bigger word
	skip.LayoutOrder = 5
	skip.Parent = column
	round(skip)
	inkStroke(skip, 3)
	local skipShade = Instance.new("UIGradient")
	skipShade.Rotation = 90
	skipShade.Color = ColorSequence.new(PINK_TOP, PINK_BOTTOM)
	skipShade.Parent = skip
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = skip
	local rowList = Instance.new("UIListLayout")
	rowList.FillDirection = Enum.FillDirection.Horizontal
	rowList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowList.VerticalAlignment = Enum.VerticalAlignment.Center
	rowList.SortOrder = Enum.SortOrder.LayoutOrder
	rowList.Padding = UDim.new(0, 10)
	rowList.Parent = row
	-- the word on its own label: a UIGradient on the button would tint text drawn by the button itself
	-- (textSizeFit, issue 2982) as big as the player's text size asks, inside the button's round ends
	local skipWord = words("Word", row, "Skip", Kit.pillText(36, TAP_HEIGHT), 1)
	skipWord.Size = UDim2.fromOffset(0, 44)
	skipWord.AutomaticSize = Enum.AutomaticSize.X
	chevron(row)
	skip.Activated:Connect(function()
		onSkip()
	end)
	gui.Parent = playerGui
	return gui, group, percent, fill, scale
end

local function setPercent(parts: Parts, pct: number)
	parts.percent.Text = `{pct}%`
	parts.fill.Size = UDim2.fromScale(pct / 100, 1)
end

local function fit(parts: Parts)
	parts.scale.Scale = (Kit.screenScale())
end

-- Takes the screen away at once (Skip, or a gate scene closing).
local function remove()
	local parts = current
	if parts == nil then
		return
	end
	current = nil
	parts.gone = true
	if parts.stepped then
		parts.stepped:Disconnect()
	end
	if parts.resized then
		parts.resized:Disconnect()
	end
	parts.back:Destroy()
	parts.front:Destroy()
end

local function build(playerGui: Instance): Parts
	remove()
	local back, backGroup, movers = buildBack(playerGui)
	local front, frontGroup, percent, fill, scale = buildFront(playerGui, remove)
	local parts: Parts = {
		back = back,
		front = front,
		backGroup = backGroup,
		frontGroup = frontGroup,
		percent = percent,
		fill = fill,
		scale = scale,
		movers = movers,
		stepped = nil,
		resized = nil,
		gone = false,
	}
	fit(parts)
	parts.resized = front:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fit(parts)
	end)
	current = parts
	return parts
end

local function drift(parts: Parts, dt: number, clock: number)
	if Comfort.reducedMotion() then
		return
	end
	for _, m in parts.movers do
		m.y += m.speed * dt
		if m.y > 1.06 then
			m.y = -0.05
		elseif m.y < -0.08 then
			m.y = 1.05
		end
		m.gui.Position = UDim2.fromScale(m.x + math.sin(clock * 1.3 + m.phase) * m.sway, m.y)
	end
end

local function fadeAndGo(parts: Parts)
	local info = TweenInfo.new(
		LoadingScreenRules.FADE_SECONDS,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out
	)
	TweenService:Create(parts.backGroup, info, { GroupTransparency = 1 }):Play()
	local last = TweenService:Create(parts.frontGroup, info, { GroupTransparency = 1 })
	last.Completed:Connect(function()
		if current == parts then
			remove()
		end
	end)
	last:Play()
end

-- Runs the percent from the content queue and time, then fades.
local function run(parts: Parts)
	local started = os.clock()
	local peak = ContentProvider.RequestQueueSize
	local shown = 0
	local doneAt: number? = nil
	parts.stepped = RunService.RenderStepped:Connect(function(dt: number)
		if parts.gone then
			return
		end
		local now = os.clock()
		drift(parts, dt, now)
		if doneAt ~= nil then
			if now - doneAt >= LoadingScreenRules.HOLD_SECONDS then
				local stepped = parts.stepped
				parts.stepped = nil
				if stepped then
					stepped:Disconnect()
				end
				fadeAndGo(parts)
			end
			return
		end
		local queue = ContentProvider.RequestQueueSize
		peak = math.max(peak, queue)
		shown = LoadingScreenRules.climb(
			shown,
			LoadingScreenRules.percent(now - started, peak, queue, game:IsLoaded())
		)
		setPercent(parts, shown)
		if shown >= 100 then
			doneAt = now
		end
	end)
end

local startedOnce = false

-- Shows the screen on a join after the first, with the switch on. Waits for the save's join count (the Visits
-- attribute) for at most SHOW_BY seconds; a first join, or a save known later, shows nothing.
function LoadingScreen.start(playerGui: Instance)
	if startedOnce then
		return
	end
	startedOnce = true
	local player = Players.LocalPlayer
	local began = os.clock()
	task.spawn(function()
		LiveFlags.waitForRead()
		if not LiveFlags.isOn(LoadingScreenRules.FLAG) then
			return
		end
		local visits = player:GetAttribute(StarterRules.VISITS_ATTRIBUTE)
		while visits == nil and os.clock() - began <= LoadingScreenRules.SHOW_BY do
			task.wait(0.05)
			visits = player:GetAttribute(StarterRules.VISITS_ATTRIBUTE)
		end
		if not LoadingScreenRules.shows(true, visits, os.clock() - began) then
			return
		end
		run(build(playerGui))
	end)
end

-- Draws the screen frozen at `pct` (the UI gate's scene, at every screen size); nil takes it away.
function LoadingScreen.show(playerGui: Instance, pct: number?)
	if pct == nil then
		remove()
		return
	end
	setPercent(build(playerGui), math.clamp(math.floor(pct), 0, 100))
end

return LoadingScreen
