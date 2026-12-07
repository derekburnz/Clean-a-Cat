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
JarBar.OVER = 0.9 -- studs over the top of the jar
JarBar.SPOT_OVER = 2.6 -- studs over the jar's spot, when its model is not there
JarBar.FAR = 60 -- studs: not drawn past this
JarBar.EASE = 0.35 -- seconds the fill takes to reach a new value
local FULL = Color3.fromHex("FFD93B") -- brighter than Kit.GOLD: a full jar

local anchor: BasePart? = nil
local fill: Frame? = nil
local shown = 0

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
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.fromScale(1, 0.5)
	-- it starts under the coin's middle, so the coin sits on the bar's end
	track.Size = UDim2.fromScale(1 - JarBar.HEIGHT / JarBar.WIDTH / 2, JarBar.BAR_SHARE)
	track.BackgroundColor3 = Kit.WHITE
	track.BackgroundTransparency = 0.1
	track.BorderSizePixel = 0
	round(track)
	local edge = Instance.new("UIStroke")
	edge.Color = Kit.INK
	edge.Thickness = 2
	edge.Parent = track
	local made = Instance.new("Frame")
	made.Name = "Fill"
	made.BackgroundColor3 = Kit.GOLD
	made.BorderSizePixel = 0
	made.Size = UDim2.fromScale(0, 1)
	round(made)
	made.Parent = track
	track.Parent = gui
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
	local size = UDim2.fromScale(to, 1)
	if Comfort.reducedMotion() then
		bar.Size = size
	else
		TweenService:Create(
			bar,
			TweenInfo.new(JarBar.EASE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = size }
		):Play()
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
