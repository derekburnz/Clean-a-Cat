--!strict
-- FuseBurst: the gold burst behind the new pet's round picture in the Pets window's fuse moment (switch fuseCheer,
-- issue 3886; UI/FuseCheer builds the moment and calls this). It is Effects/RollBurst's burst, on that one's own
-- timings (RollBurst.at, RollBurst.sparkle, RollBurst.spots), drawn ROUND for a round picture and inside a window:
-- every piece is a child of the card it is played in and placed in that card's own px, so it scales with the window
-- and is cut at the window's edge with the rest of the moment. Client only and cosmetic.
--
--   glow      three soft round gold rings round the picture, fading in over RollBurst.GLOW_IN; they stay
--   rays      thin gold rays from the picture's middle grow out, turn slowly and fade
--   sparkles  three stars pop once round the picture, one after the other, over it
--   comfort   Reduced Motion and Less sparkle: the glow only, still
--
--   FuseBurst.play(card, middle, side, isOn?)   plays it in `card` (a frame with no layout) round a picture `side`
--                                               px across whose middle is at `middle`, both in the card's own px.
--                                               The pieces go when the card is destroyed; when isOn() turns false
--                                               they go at once
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local RollBurst = require(script.Parent:WaitForChild("RollBurst"))

local FuseBurst = {}

FuseBurst.UNDER = 1 -- ZIndex of the glow and rays in the card: the picture's own holder stands over it
FuseBurst.OVER = 6 -- ZIndex of the sparkles in the card
FuseBurst.BASE = 104 -- px: the picture size the roll burst's own px (ray length, glow width, sparkle size) are for

local function holder(name: string, card: GuiObject, middle: Vector2, zIndex: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(middle.X, middle.Y)
	f.Size = UDim2.fromOffset(0, 0)
	f.ZIndex = zIndex
	f.Parent = card
	return f
end

function FuseBurst.play(card: GuiObject, middle: Vector2, side: number, isOn: (() -> boolean)?)
	local still = Comfort.reducedMotion()
	local quiet = still or Comfort.lessSparkle()
	local k = side / FuseBurst.BASE -- a small picture gets a small burst
	local under = holder("CleanACat_Fx_FuseBurst", card, middle, FuseBurst.UNDER)

	-- the glow: round gold rings, the widest first so the nearer ones draw over it
	local rings: { { frame: Frame, see: number } } = {}
	for i = #RollBurst.RINGS, 1, -1 do
		local out, see = RollBurst.RINGS[i][1] * k, RollBurst.RINGS[i][2]
		local ring = Instance.new("Frame")
		ring.Name = "Glow" .. i
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromOffset(side + out * 2, side + out * 2)
		ring.BackgroundColor3 = RollBurst.GOLD
		ring.BackgroundTransparency = 1
		ring.BorderSizePixel = 0
		ring.ZIndex = #RollBurst.RINGS - i + 2
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = ring
		ring.Parent = under
		table.insert(rings, { frame = ring, see = see })
	end

	-- the rays: each a holder twice the ray long, turned about its middle (the picture's), the ray its top half
	local spin: Frame? = nil
	local rays: { Frame } = {}
	local width = math.max(4, math.floor(RollBurst.RAY_WIDTH * k + 0.5))
	if not quiet then
		local turn = Instance.new("Frame")
		turn.Name = "Rays"
		turn.BackgroundTransparency = 1
		turn.AnchorPoint = Vector2.new(0.5, 0.5)
		turn.Position = UDim2.fromScale(0.5, 0.5)
		turn.Size = UDim2.fromOffset(0, 0)
		turn.ZIndex = 1
		turn.Parent = under
		spin = turn
		for i = 1, RollBurst.RAYS do
			local one = Instance.new("Frame")
			one.Name = "Ray" .. i
			one.BackgroundTransparency = 1
			one.AnchorPoint = Vector2.new(0.5, 0.5)
			one.Position = UDim2.fromScale(0.5, 0.5)
			one.Size = UDim2.fromOffset(width, 0)
			one.Rotation = (i - 1) * 360 / RollBurst.RAYS
			one.ZIndex = 1
			one.Parent = turn
			local beam = Instance.new("Frame")
			beam.Name = "Beam"
			beam.BackgroundColor3 = RollBurst.GOLD
			beam.BackgroundTransparency = 1
			beam.BorderSizePixel = 0
			beam.Size = UDim2.fromScale(1, 0.5)
			beam.ZIndex = 1
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = beam
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90 -- top to bottom: clear at the tip, solid at the picture
			fade.Transparency = NumberSequence.new(1, 0.2)
			fade.Parent = beam
			beam.Parent = one
			table.insert(rays, one)
		end
	end

	-- the sparkles: over the picture, round it
	local over: Frame? = nil
	local stars: { ImageLabel } = {}
	if not quiet then
		local top = holder("CleanACat_Fx_FuseSparkles", card, middle, FuseBurst.OVER)
		over = top
		for i, spot in RollBurst.spots(#RollBurst.SPOTS) do
			local star = Instance.new("ImageLabel")
			star.Name = "Sparkle" .. i
			star.BackgroundTransparency = 1
			star.AnchorPoint = Vector2.new(0.5, 0.5)
			star.Position = UDim2.fromOffset(spot.X * side, spot.Y * side)
			star.Size = UDim2.fromOffset(0, 0)
			star.ScaleType = Enum.ScaleType.Fit
			star.Image = Icons.IMAGES.Sparkle
			star.ImageTransparency = 1
			star.Parent = top
			stars[i] = star
		end
	end

	local began = os.clock()
	local function step(): number
		local t = if still then RollBurst.GLOW_IN else os.clock() - began
		local glow, reach, seen, degrees = RollBurst.at(t)
		for _, ring in rings do
			ring.frame.BackgroundTransparency = 1 - (1 - ring.see) * glow
		end
		if spin then
			spin.Rotation = degrees
		end
		local length = math.floor(RollBurst.RAY_LENGTH * k * reach * 2 + 0.5)
		for _, one in rays do
			one.Size = UDim2.fromOffset(width, length)
			local beam = one:FindFirstChild("Beam") :: Frame?
			if beam then
				beam.BackgroundTransparency = 1 - 0.75 * seen
			end
		end
		for i, star in stars do
			local scale, starSeen = RollBurst.sparkle(t, i)
			local px = math.floor(RollBurst.SPARKLE_SIZE * k * scale + 0.5)
			star.Size = UDim2.fromOffset(px, px)
			star.ImageTransparency = 1 - starSeen
		end
		return t
	end
	step()
	if quiet then
		return -- the glow stands still: nothing to step
	end
	-- the rays have faded and the last sparkle has popped by then; the glow stays with its card
	local over_at = math.max(
		RollBurst.SECONDS,
		(#stars - 1) * RollBurst.SPARKLE_GAP + RollBurst.SPARKLE_SECONDS
	)
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local gone = under.Parent == nil
		if not gone and isOn ~= nil and not isOn() then
			under:Destroy() -- the switch turned off mid-moment: the burst goes at once
			gone = true
		end
		if gone or step() >= over_at then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			if over then
				over:Destroy() -- (the sparkles are clear by now)
			end
			if not gone and spin then
				spin:Destroy() -- (and so are the rays)
			end
		end
	end)
end

return FuseBurst
