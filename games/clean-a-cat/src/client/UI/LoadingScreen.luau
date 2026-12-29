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
-- it holds a moment and fades; Skip takes it away at once. (skipNow, issue 4178) Skip also lets the HUD's buttons show
-- at once: the screen was the cover for their wait for pictures, and without it the game looked empty.
-- (switch joinFast, issue 3997; Derek, 2026-12-22: "gotta make the loading screen faster somehow it takes forever")
-- With the switch on the percent waits only for the save, the HUD's own pictures and the game, then goes to 100 about
-- a second later (LoadingScreenRules.fastPercent), not for Roblox's whole download queue.
-- (switch loadWhole, issue 4555; Derek, 2026-12-25: "sometimes loading screen finishes without skipping before
-- everything (mostly ui is needed) is actually loaded") With it on the screen leaves by itself only once the server's
-- first state, every HUD picture and the menu buttons are in too (LoadWholeRules, UI/JoinReady).
-- (switch introWait, issue 5062) A first join's screen stays until the game has loaded, when the opening's truck can
-- drive, and shows also when the save was in before this started. LoadWholeRules.FIRST_MOST seconds at most.
-- Skip itself (switch skipClean, issue 3285; Derek, 2026-12-16: "the skip button in the loading screen looks bad"):
-- a small white pill with a pink rim and lip, the word in berry ink and a pink disc with two white arrows, on a tap
-- pad taller than the pill. While a gamepad is the input in use it shows the controller's own B picture and B or A
-- skips. Off: the first button, a big pink pill with outlined words.
-- Under Skip (switch loadingTips, issue 3313; Derek, 2026-12-16: "rotating tips / images of updates on the loading
-- screen ... make sure they don't take time to load tho but are instantly there"): one line with a small picture and
-- a short tip or one of the newest updates (LoadingTipRules), a different one each join and every few seconds. The
-- words and a drawn bubble are there on the first frame; the HUD's own picture goes over the bubble when Roblox has
-- it. Nothing is preloaded and nothing waits. No box and no press: only Skip looks like a button.
--
--   LoadingScreen.start(playerGui)       once at UI.init: shows it on a later join with the switch on
--   LoadingScreen.show(playerGui, pct)   draws it frozen at pct (the UI gate's scene); nil pct takes it away
--   LoadingScreen.again(playerGui)       the join's screen once more (the UI gate's scene)
--   LoadingScreen.up()                   whether the join's screen is on screen or may still come (UI/JoinTimes)
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LoadWholeRules = require(Shared:WaitForChild("LoadWholeRules"))
local LoadingScreenRules = require(Shared:WaitForChild("LoadingScreenRules"))
local LoadingTipRules = require(Shared:WaitForChild("LoadingTipRules"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local JoinReady = require(script.Parent:WaitForChild("JoinReady"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))
local PictureReady = require(script.Parent:WaitForChild("HUD"):WaitForChild("PictureReady"))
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
-- (skipClean) the small Skip, in design px
local SKIP_PILL = 48 -- the white pill's height
local SKIP_LIP = 4 -- the pink lip showing under it; a press sinks the pill into it
local SKIP_WORD = 28
local SKIP_DISC = 34 -- the pink disc with the arrows, and the controller button's picture
local SKIP_PRESSED = Color3.fromHex("FFE3EC") -- the pill under a pointer or a press
-- (loadingTips) the line under Skip, in design px
local TIP_HEIGHT = 44
local TIP_WORD = 24
local TIP_PICTURE = 36
local TIP_ROOM = 500 -- the words' room across: the column less the picture
local UPDATES_FOLDER = "BoardUpdates" -- BoardRules.UPDATES_FOLDER: the What's new files, beside the shared modules
local PAD_INK = Color3.fromHex("2E2A33") -- the dark disc under a controller button's picture, as a pad's own buttons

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
	hooks: { RBXScriptConnection },
	tip: ((elapsed: number, slow: boolean?) -> ())?,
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

-- (skipClean) The controller button that skips: Roblox's own picture for the pad in the player's hands (B on an
-- Xbox pad, the circle on a PlayStation pad), over a dark disc with its letter that shows until the picture has
-- loaded and wherever Roblox has none. Draws as UI/PadKey does (issue 3262); it takes no press.
local function padKey(parent: Instance): Frame
	local key = Enum.KeyCode.ButtonB -- LoadingScreenRules.PAD_HINT, the button padSkips answers to
	local holder = Instance.new("Frame")
	holder.Name = "PadKey"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(SKIP_DISC, SKIP_DISC)
	holder.LayoutOrder = 0
	holder.Active = false
	local okName, name = pcall(function(): string
		return UserInputService:GetStringForKeyCode(key)
	end)
	local disc = Instance.new("TextLabel")
	disc.Name = "Disc"
	disc.Size = UDim2.new(1, -4, 1, -4)
	disc.Position = UDim2.fromOffset(2, 2)
	disc.BackgroundColor3 = PAD_INK
	disc.Font = Kit.FONT
	disc.Text = LoadingScreenRules.padLetter(if okName then name else nil)
	disc.TextColor3 = Kit.WHITE
	disc.TextSize = Kit.keepText(math.floor(SKIP_DISC * 0.6))
	Kit.keepSmall(disc, math.floor(SKIP_DISC * 0.6)) -- (bigTextTrue, issue 4512)
	disc.Active = false
	round(disc)
	local edge = inkStroke(disc, 2, Kit.WHITE)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	disc.Parent = holder
	local image = PadKey.image(key)
	if image then
		local picture = Instance.new("ImageLabel")
		picture.Name = "Picture"
		picture.BackgroundTransparency = 1
		picture.Size = UDim2.fromScale(1, 1)
		picture.ScaleType = Enum.ScaleType.Fit
		picture.Image = image
		picture.Active = false
		picture.Parent = holder
		PadKey.clear(disc, picture)
	end
	holder.Parent = parent
	return holder
end

-- (skipClean) The pink disc with two white arrows: "on to the game" from the picture alone.
local function skipDisc(parent: Instance)
	local disc = frame("Arrows", parent, PINK_BOTTOM)
	disc.Size = UDim2.fromOffset(SKIP_DISC, SKIP_DISC)
	disc.LayoutOrder = 2
	round(disc)
	for _, x in { -4, 5 } do
		for i, angle in { 45, -45 } do
			local bar = frame("Bar", disc, Kit.WHITE)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.new(0.5, x, 0.5, if i == 1 then -3 else 3)
			bar.Size = UDim2.fromOffset(10, 4)
			bar.Rotation = angle
			round(bar)
		end
	end
end

-- (skipClean, issue 3285) The small Skip: a see-through tap pad TAP_HEIGHT tall around a white pill on a pink lip.
-- Returns what it listens to, for remove().
local function cleanSkip(column: Instance, onSkip: () -> ()): { RBXScriptConnection }
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Text = ""
	skip.AutoButtonColor = false
	skip.BackgroundTransparency = 1
	skip.Size = UDim2.fromOffset(0, TAP_HEIGHT)
	skip.AutomaticSize = Enum.AutomaticSize.X
	skip.LayoutOrder = 5
	skip.Parent = column
	-- (textSizeFit) room for a bigger word, held (issue 3623) so the pill and its lip stay smaller than the tap pad
	-- at the largest text sizes: Kit.pillText below fits the word to the held height
	local pillHeight = math.min(SKIP_PILL + 2 * Kit.textGrow(SKIP_WORD), TAP_HEIGHT - SKIP_LIP - 4)
	local lip = frame("Lip", skip, PINK_BOTTOM)
	lip.AnchorPoint = Vector2.new(0, 0.5)
	lip.Position = UDim2.fromScale(0, 0.5)
	lip.Size = UDim2.fromOffset(0, pillHeight + SKIP_LIP)
	lip.AutomaticSize = Enum.AutomaticSize.X
	lip.Active = false
	-- the pill's own radius, so the pill's top corners lie on the lip's and only the lip's foot shows under it
	Kit.corner(lip, UDim.new(0, pillHeight / 2))
	local rim = inkStroke(lip, 2, PINK_BOTTOM)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pill = frame("Pill", lip, Kit.WHITE)
	pill.Size = UDim2.fromOffset(0, pillHeight)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Active = false
	Kit.corner(pill, UDim.new(0, pillHeight / 2))
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = pill
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 8)
	row.Parent = pill
	local key = padKey(pill)
	local word = Instance.new("TextLabel")
	word.Name = "Word"
	word.BackgroundTransparency = 1
	word.Font = Kit.FONT
	word.Text = "Skip"
	word.TextSize = Kit.pillText(SKIP_WORD, pillHeight, 0)
	word.TextColor3 = INK
	word.Size = UDim2.fromScale(0, 1)
	word.AutomaticSize = Enum.AutomaticSize.X
	word.LayoutOrder = 1
	word.Active = false
	word.Parent = pill
	skipDisc(pill)
	-- the controller's button shows only while a gamepad is the input in use
	local function hint(input: Enum.PreferredInput)
		local on = LoadingScreenRules.padHint(input.Name)
		key.Visible = on
		pad.PaddingLeft = UDim.new(0, if on then 8 else 18)
	end
	hint(Comfort.input())
	-- a press sinks the pill into its lip; a pointer over it warms it
	local function look(down: boolean, over: boolean)
		pill.Position = UDim2.fromOffset(0, if down then SKIP_LIP - 1 else 0)
		pill.BackgroundColor3 = if down or over then SKIP_PRESSED else Kit.WHITE
	end
	local hooks: { RBXScriptConnection } = {
		Comfort.onInputChanged(hint),
		skip.MouseEnter:Connect(function()
			look(false, true)
		end),
		skip.MouseLeave:Connect(function()
			look(false, false)
		end),
		skip.MouseButton1Down:Connect(function()
			look(true, true)
		end),
		skip.MouseButton1Up:Connect(function()
			look(false, false)
		end),
		skip.Activated:Connect(function()
			onSkip()
		end),
		UserInputService.InputBegan:Connect(function(input: InputObject)
			if LoadingScreenRules.padSkips(input.KeyCode.Name) then
				onSkip()
			end
		end),
	}
	return hooks
end

-- (loadingTips) The What's new tables, read from the modules already on the device (no fetch, no wait).
local function readUpdates(): { unknown }
	local updates: { unknown } = {}
	local folder = Shared:FindFirstChild(UPDATES_FOLDER)
	if folder == nil then
		return updates
	end
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			local ok, value = pcall(function(): unknown
				return (require :: any)(child)
			end)
			if ok then
				table.insert(updates, value)
			end
		end
	end
	return updates
end

local function knownIcon(icon: string): boolean
	return (Icons.IMAGES :: any)[icon] ~= nil
end

-- (loadingTips, issue 3313) The line under Skip: a picture and a short tip or update. The words and a drawn bubble
-- show at once; the HUD's picture covers the bubble when it has loaded. Returns the function that turns the line to
-- the item for `elapsed` seconds on screen, or (saveSlow, issue 4461) to the line that says the save is `slow`.
local function tipLine(column: Instance): (elapsed: number, slow: boolean?) -> ()
	local items =
		LoadingTipRules.items(readUpdates(), LiveFlags.isOn, knownIcon, CatPassRules.now())
	local player = Players.LocalPlayer
	local visits = if player then player:GetAttribute(StarterRules.VISITS_ATTRIBUTE) else nil
	local row = Instance.new("Frame")
	row.Name = "Tip"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, TIP_HEIGHT)
	row.LayoutOrder = 6
	row.Parent = column
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = row
	local picture = Instance.new("Frame")
	picture.Name = "Picture"
	picture.BackgroundTransparency = 1
	picture.Size = UDim2.fromOffset(TIP_PICTURE, TIP_PICTURE)
	picture.LayoutOrder = 1
	picture.Parent = row
	-- the stand-in: a pink soap bubble, drawn in code so it is there on the first frame
	local bubble = frame("StandIn", picture, PINK_TOP)
	bubble.Size = UDim2.fromScale(1, 1)
	round(bubble)
	local shine = frame("Shine", bubble, Kit.WHITE)
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(0.34, 0.32)
	shine.Size = UDim2.fromScale(0.26, 0.26)
	round(shine)
	local line = words("Line", row, "", TIP_WORD, 2)
	line.Size = UDim2.fromOffset(0, TIP_HEIGHT)
	line.AutomaticSize = Enum.AutomaticSize.X
	local shown = 0
	local drawn: ImageLabel? = nil -- the picture shown now, when it is one that loads
	local fast = LiveFlags.isOn(LoadingScreenRules.FAST_FLAG)
	local function show(index: number)
		if index == shown then
			return
		end
		shown = index
		local item = items[index] or LoadingTipRules.SLOW
		line.Text = item.say
		line.TextSize = Kit.fitWide(item.say, TIP_WORD, TIP_ROOM)
		bubble.Visible = true
		local icon = Icons.draw(PawLess.swap(item.icon, "cat"), picture) -- (pawLess)
		drawn = nil
		if icon:IsA("ImageLabel") then
			local image = icon :: ImageLabel
			local function loaded()
				if shown == index then
					bubble.Visible = not image.IsLoaded
				end
			end
			image:GetPropertyChangedSignal("IsLoaded"):Connect(loaded) -- goes with the icon at the next draw
			loaded()
			drawn = image
		else
			bubble.Visible = false -- the HUD's own drawn stand-in
		end
	end
	local function turn(elapsed: number, slow: boolean?)
		show(if slow then #items + 1 else LoadingTipRules.index(#items, visits, elapsed))
		-- (joinFast, issue 3997) Roblox sets IsLoaded with no changed signal, so the stand-in stayed behind a picture
		-- that had landed: look each time the line turns (every frame while the screen runs)
		local image = drawn
		if image and bubble.Visible and fast and image.IsLoaded then
			bubble.Visible = false
		end
	end
	turn(0)
	return turn
end

-- The name, percent, bar and Skip: inside the safe area.
local function buildFront(
	playerGui: Instance,
	onSkip: () -> ()
): (
	ScreenGui,
	CanvasGroup,
	TextLabel,
	Frame,
	UIScale,
	{ RBXScriptConnection },
	((elapsed: number, slow: boolean?) -> ())?
)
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
	-- (loadingTips) with the line under Skip the column is taller: it sits in the middle and drops its gap, so the
	-- name stays under the top bar's row and the line over the bottom on the shortest phone
	local tips = LiveFlags.isOn(LoadingTipRules.FLAG)
	column.Position = UDim2.fromScale(0.5, if tips then 0.5 else 0.46)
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
	local tip: ((elapsed: number, slow: boolean?) -> ())? = nil
	if tips then
		tip = tipLine(column)
	else
		local gap = Instance.new("Frame")
		gap.Name = "Gap"
		gap.BackgroundTransparency = 1
		gap.Size = UDim2.fromOffset(1, 8)
		gap.LayoutOrder = 4
		gap.Parent = column
	end
	if LiveFlags.isOn(LoadingScreenRules.SKIP_FLAG) then
		local hooks = cleanSkip(column, onSkip)
		gui.Parent = playerGui
		return gui, group, percent, fill, scale, hooks, tip
	end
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
	return gui, group, percent, fill, scale, {}, tip
end

local function setPercent(parts: Parts, pct: number)
	parts.percent.Text = `{pct}%`
	RoundFill.set(parts.fill, pct / 100) -- (barRound) inside the round ends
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
	for _, hook in parts.hooks do
		hook:Disconnect()
	end
	parts.back:Destroy()
	parts.front:Destroy()
end

-- The player's Skip. (skipNow, issue 4178) What the screen was covering stops waiting too: the HUD's buttons show now.
local function skip()
	if LiveFlags.isOn(LoadingScreenRules.NOW_FLAG) then
		PictureReady.skip()
	end
	remove()
end

local function build(playerGui: Instance): Parts
	remove()
	local back, backGroup, movers = buildBack(playerGui)
	local front, frontGroup, percent, fill, scale, hooks, tip = buildFront(playerGui, skip)
	local parts: Parts = {
		back = back,
		front = front,
		backGroup = backGroup,
		frontGroup = frontGroup,
		percent = percent,
		fill = fill,
		scale = scale,
		movers = movers,
		hooks = hooks,
		tip = tip,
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

-- Runs the percent from the content queue and time, then fades. (saveWait) `waitSave`: built before the save was
-- known, so the percent holds under 100 until the Visits attribute is set, and a first join then ends at once.
-- (saveCreep) `creep`: while it holds for the save the percent keeps creeping, and a slow save is noted in the output.
local function run(parts: Parts, waitSave: boolean?, creep: boolean?)
	local player = Players.LocalPlayer
	local started = os.clock()
	local savedAt: number? = nil
	local peak = ContentProvider.RequestQueueSize
	local shown = 0
	local doneAt: number? = nil
	-- (joinFast, issue 3997) the screen waits only for the save, the game and the HUD's pictures, then leaves
	local fast = LiveFlags.isOn(LoadingScreenRules.FAST_FLAG)
	local slow = LiveFlags.isOn(LoadingScreenRules.SLOW_FLAG)
	local inAt: number? = nil -- when the save and the game were first both in (loadWhole: when everything was)
	local whole = LiveFlags.isOn(LoadWholeRules.FLAG)
	local firstWaits = LiveFlags.isOn(LoadWholeRules.FIRST_FLAG)
	local heldAt: number? = nil -- (introWait) when a first join was first held for the game alone
	local waited = 0 -- (loadWhole) seconds waited since the save came in
	parts.stepped = RunService.RenderStepped:Connect(function(dt: number)
		if parts.gone then
			return
		end
		local now = os.clock()
		drift(parts, dt, now)
		if parts.tip then
			local waiting = waitSave == true
				and player:GetAttribute(StarterRules.VISITS_ATTRIBUTE) == nil
			parts.tip(now - started, LoadingScreenRules.saysSlow(slow, not waiting, now - started))
		end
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
		local saved: boolean? = nil
		if waitSave then
			local visits = player:GetAttribute(StarterRules.VISITS_ATTRIBUTE)
			saved = visits ~= nil
			if saved and creep and savedAt == nil then
				savedAt = now
				local took = now - started
				if took > LoadingScreenRules.SLOW_SAVE_SECONDS then
					print(string.format("LoadingScreen: save took %.1f s", took))
				end
			end
			if saved and not whole and LoadingScreenRules.doneNow(visits) then
				shown = 100 -- a first join: the save is in, so the tutorial starts now
			end
		end
		if whole then
			local first = waitSave == true
				and LoadingScreenRules.doneNow(player:GetAttribute(StarterRules.VISITS_ATTRIBUTE))
			local missing =
				LoadWholeRules.missing(JoinReady.look(first, saved ~= false), firstWaits)
			if first and missing == "game" and heldAt == nil then
				heldAt = now
			end
			if missing then
				inAt = nil -- something went again (a button stepped aside): wait for it to be back
			elseif inAt == nil then
				inAt = now
			end
			if saved ~= false then
				waited = LoadWholeRules.waited(waited, dt)
			end
			local over = LoadWholeRules.over(waited)
				or LoadWholeRules.firstOver(if heldAt then now - heldAt else nil)
				or (saved == false and now - started >= LoadingScreenRules.saveMax(slow, saved))
			if over and missing and shown < 100 then
				print(`LoadingScreen: left without the {missing}`)
			end
			shown = LoadingScreenRules.climb(
				shown,
				if first and missing == nil
					then 100 -- a first join: the tutorial starts now
					else LoadingScreenRules.wholePercent(
						now - started,
						if inAt then now - inAt else nil,
						over
					)
			)
		elseif fast then
			if inAt == nil and LoadingScreenRules.fastIn(now - started, saved, game:IsLoaded()) then
				inAt = now
			end
			shown = LoadingScreenRules.climb(
				shown,
				LoadingScreenRules.fastPercent(
					now - started,
					if inAt then now - inAt else nil,
					PictureReady.held(), -- (hudReady) the HUD's buttons are not whole yet
					queue,
					creep,
					LoadingScreenRules.saveMax(slow, saved)
				)
			)
		else
			shown = LoadingScreenRules.climb(
				shown,
				LoadingScreenRules.holdHud(
					LoadingScreenRules.percent(
						now - started,
						peak,
						queue,
						game:IsLoaded(),
						saved,
						creep,
						LoadingScreenRules.saveMax(slow, saved)
					),
					PictureReady.held() -- (hudReady) the HUD's buttons are not whole yet
				)
			)
		end
		setPercent(parts, shown)
		-- (adHold, issue 3470) it stays up at 100 while Roblox's pre-roll ad still plays, so it never fades unseen
		if shown >= 100 and not AdHold.waiting(Players.LocalPlayer) then
			doneAt = now
		end
	end)
end

local startedOnce = false
local decided = false -- (joinFast) start has decided whether this join gets the screen

-- Shows the screen on a join after the first, with the switch on. Waits for the save's join count (the Visits
-- attribute) for at most SHOW_BY seconds; a first join, or a save known later, shows nothing. (saveWait, issue 3547)
-- With saveWait on and the save not known yet, the screen shows at once and covers the wait for the save.
function LoadingScreen.start(playerGui: Instance)
	if startedOnce then
		return
	end
	startedOnce = true
	local player = Players.LocalPlayer
	local began = os.clock()
	local function decide()
		LiveFlags.waitForRead()
		if not LiveFlags.isOn(LoadingScreenRules.FLAG) then
			return
		end
		local visits = player:GetAttribute(StarterRules.VISITS_ATTRIBUTE)
		local saveWait = LiveFlags.isOn(LoadingScreenRules.SAVE_FLAG)
		-- (introWait) a first join whose save beat this client: the truck still waits for the game
		local introHeld = LiveFlags.isOn(LoadWholeRules.FIRST_FLAG)
			and LiveFlags.isOn(LoadWholeRules.FLAG)
			and visits ~= nil
			and LoadingScreenRules.doneNow(visits)
			and not game:IsLoaded()
		if introHeld or LoadingScreenRules.waitsForSave(saveWait, visits) then
			run(build(playerGui), true, LiveFlags.isOn(LoadingScreenRules.CREEP_FLAG))
			return
		end
		while visits == nil and os.clock() - began <= LoadingScreenRules.SHOW_BY do
			task.wait(0.05)
			visits = player:GetAttribute(StarterRules.VISITS_ATTRIBUTE)
		end
		if not LoadingScreenRules.shows(true, visits, os.clock() - began) then
			return
		end
		run(build(playerGui))
	end
	task.spawn(function()
		decide()
		decided = true
	end)
end

-- The UI gate's scene (loadWhole, issue 4555): plays the join's screen once more, as start does.
function LoadingScreen.again(playerGui: Instance)
	remove()
	startedOnce = false
	decided = false
	LoadingScreen.start(playerGui)
end

-- (joinFast, issue 3997) Whether the join's screen is up now or may still come: true from start until it has gone,
-- or until start has decided this join gets none (UI/JoinTimes reads it for the join's step times).
function LoadingScreen.up(): boolean
	return current ~= nil or (startedOnce and not decided)
end

-- Draws the screen frozen at `pct` (the UI gate's scene, at every screen size); nil takes it away. `slow`: with
-- the line that says the save is slow (saveSlow).
function LoadingScreen.show(playerGui: Instance, pct: number?, slow: boolean?)
	if pct == nil then
		remove()
		return
	end
	local parts = build(playerGui)
	setPercent(parts, math.clamp(math.floor(pct), 0, 100))
	if slow and parts.tip then
		parts.tip(0, true)
	end
end

return LoadingScreen
