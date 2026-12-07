--!strict
-- JarBar: the little fill bar over the player's tip jar, and the jar's own coin fill (switch jarFill, issue 1870,
-- Derek 2026-12-06: "a little bar above it"). A coin and a rounded bar, no words: gold as it fills, and all bright
-- once it is full. The shake and sparkle of a full jar are Motion-FX's (they read the Player attribute JarFill).
--
--   JarBar.place(top)      where the bar floats: the world point just over the jar; makes the bar the first time
--   JarBar.set(share)      how full, 0 to 1; eases there (jumps with Reduced Motion)
--   JarBar.clear()         takes the bar away
--   JarBar.fillJar(share)  the jar model's Fill part (Model-Agent's): its bottom stays at the jar's FillBottom and it
--                          grows to FillHeight. Only on the plot. Also used by the window's cats with the switch off.
--                          The coin jar (CleanACat_Prop_TipJarCoins, issue 1867) has layers of coins instead: child
--                          models Coins1 to Coins<CoinLevels>; the first ceil(CoinLevels * share) of them show
--   JarBar.top()           the world point just over the jar, from its model or its spot
--
-- Client only. Phone budget: one BillboardGui of four Frames and a coin picture; no loop.
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JarRules = require(Shared:WaitForChild("JarRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Kit"))

local JarBar = {}

JarBar.NAME = "CleanACat_JarBar"
JarBar.WIDTH = 3 -- studs: the coin and the bar
JarBar.HEIGHT = 0.8 -- studs: the coin's size; the bar is BAR_SHARE of it
JarBar.BAR_SHARE = 0.5
-- (issue 1921) The track's ink edge is a share of the bar's height, not px: the bar is sized in studs, and a 2 px
-- line round a bar a few px tall from across the spa was most of the bar.
JarBar.EDGE = 0.14 -- of the bar's height, each side
JarBar.OVER = 0.9 -- studs over the top of the jar
JarBar.SPOT_OVER = 2.6 -- studs over the jar's spot, when its model is not there
JarBar.FAR = 60 -- studs: not drawn past this
JarBar.EASE = 0.35 -- seconds the fill takes to reach a new value
local FULL = Color3.fromHex("FFD93B") -- brighter than Kit.GOLD: a full jar

local anchor: BasePart? = nil
local fill: Frame? = nil
local shown = 0
local sliding: Tween? = nil -- the fill's slide to a new width, while it runs

function JarBar.top(): Vector3
	local spot = SpaLayout.spot("SpotTipJar").Position
	local jar = SpaLayout.prop("TipJar")
	if jar then
		-- over the jar's spot, not its model: the model may be a frame behind its spot (switch waitLeft moves it) or
		-- tilted by a full jar's wobble
		local frame, size = jar:GetBoundingBox()
		return Vector3.new(spot.X, frame.Position.Y + size.Y / 2 + JarBar.OVER, spot.Z)
	end
	return spot + Vector3.new(0, JarBar.SPOT_OVER, 0)
end

-- The edge bar's width as a share of the whole billboard: from under the coin's middle to the right end.
function JarBar.edgeWide(): number
	return 1 - JarBar.HEIGHT / JarBar.WIDTH / 2
end

-- The white track's share of the edge bar, across and up: EDGE of the bar's height off every side.
function JarBar.trackShare(): (number, number)
	local wide = JarBar.edgeWide() * JarBar.WIDTH -- studs
	local tall = JarBar.HEIGHT * JarBar.BAR_SHARE
	local line = tall * JarBar.EDGE
	return (wide - 2 * line) / wide, (tall - 2 * line) / tall
end

-- The least share of the track a fill can be and still be round inside it: the track's height over its width.
function JarBar.least(): number
	local inX, inY = JarBar.trackShare()
	local wide = JarBar.edgeWide() * JarBar.WIDTH * inX
	local tall = JarBar.HEIGHT * JarBar.BAR_SHARE * inY
	return tall / wide
end

local function round(parent: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = parent
end

local function make(at: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = JarBar.NAME
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Position = at
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bar"
	gui.Size = UDim2.fromScale(JarBar.WIDTH, JarBar.HEIGHT)
	gui.MaxDistance = JarBar.FAR
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = part
	local coin = Instance.new("Frame")
	coin.Name = "Coin"
	coin.BackgroundTransparency = 1
	coin.Size = UDim2.fromScale(JarBar.HEIGHT / JarBar.WIDTH, 1)
	coin.ZIndex = 2
	Icons.draw("Coins", coin)
	coin.Parent = gui
	-- the ink edge: a round ended bar the track sits inside, so the edge scales with the bar (issue 1921)
	local edge = Instance.new("Frame")
	edge.Name = "Edge"
	edge.AnchorPoint = Vector2.new(1, 0.5)
	edge.Position = UDim2.fromScale(1, 0.5)
	-- it starts under the coin's middle, so the coin sits on the bar's end
	edge.Size = UDim2.fromScale(JarBar.edgeWide(), JarBar.BAR_SHARE)
	edge.BackgroundColor3 = Kit.INK
	edge.BorderSizePixel = 0
	round(edge)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.5)
	local inX, inY = JarBar.trackShare()
	track.Size = UDim2.fromScale(inX, inY)
	track.BackgroundColor3 = Kit.WHITE
	track.BorderSizePixel = 0
	round(track)
	track.Parent = edge
	local made = Instance.new("Frame")
	made.Name = "Fill"
	made.BackgroundColor3 = Kit.GOLD
	made.BorderSizePixel = 0
	made.Size = UDim2.fromScale(0, 1)
	made.Visible = false
	round(made)
	made.Parent = track
	edge.Parent = gui
	gui.Parent = part
	part.Parent = Workspace
	fill = made
	return part
end

function JarBar.place(top: Vector3)
	local part = anchor
	if part == nil then
		anchor = make(top)
		JarBar.set(shown)
	else
		part.Position = top
	end
end

function JarBar.set(share: number)
	local to = if share == share then math.clamp(share, 0, 1) else 0
	shown = to
	local bar = fill
	if bar == nil then
		return
	end
	bar.BackgroundColor3 = if to >= 1 then FULL else Kit.GOLD
	-- (issue 1921) never narrower than the track is tall, so it stays round inside the track; none for an empty jar
	local wide = JarRules.barShare(to, JarBar.least())
	bar.Visible = wide > 0
	local size = UDim2.fromScale(wide, 1)
	-- from or to nothing there is no slide: the widths between cannot be round
	local was = sliding
	if was then
		was:Cancel() -- a slide still going would write its own width over this one
		sliding = nil
	end
	if wide <= 0 or bar.Size.X.Scale <= 0 or Comfort.reducedMotion() then
		bar.Size = size
	else
		local slide = TweenService:Create(
			bar,
			TweenInfo.new(JarBar.EASE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = size }
		)
		sliding = slide
		slide:Play()
	end
end

function JarBar.clear()
	local part = anchor
	if part then
		part:Destroy()
	end
	anchor = nil
	fill = nil
end

function JarBar.fillJar(share: number)
	local jar = SpaLayout.prop("TipJar")
	local levels = if jar then jar:GetAttribute("CoinLevels") else nil
	if jar and type(levels) == "number" and levels >= 1 then
		local seen = math.ceil(levels * (if share == share then math.clamp(share, 0, 1) else 0))
		for level = 1, math.floor(levels) do
			local layer = jar:FindFirstChild(`Coins{level}`)
			if layer then
				for _, d in layer:GetDescendants() do
					if d:IsA("BasePart") then
						(d :: BasePart).Transparency = if level <= seen then 0 else 1
					end
				end
			end
		end
		return
	end
	local inside = if jar then jar:FindFirstChild("Fill", true) else nil
	if jar == nil or inside == nil or not inside:IsA("BasePart") then
		return
	end
	local part = inside :: BasePart
	local bottom = jar:GetAttribute("FillBottom")
	local full = jar:GetAttribute("FillHeight")
	if type(bottom) ~= "number" or type(full) ~= "number" then
		return
	end
	local height = full * (if share == share then math.clamp(share, 0, 1) else 0)
	part.Transparency = if height <= 0 then 1 else 0
	part.Size = Vector3.new(part.Size.X, math.max(height, 0.05), part.Size.Z)
	part.CFrame = jar:GetPivot() * CFrame.new(0, bottom + part.Size.Y / 2, 0)
end

return JarBar
