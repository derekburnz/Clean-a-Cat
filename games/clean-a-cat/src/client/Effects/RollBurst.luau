--!strict
-- RollBurst: a gold burst and a soft glow behind the won card when the pet roll stops (switch rollBurst, issue 1246,
-- Design's ask). Moments.PetRollLanded fires with the won card, a Frame in the roll's row; the roll holds it about
-- 0.9 s, then destroys its ScreenGui, and everything here goes with it.
--
-- The roll's ScreenGui draws each frame over its parent (Sibling), so nothing can sit behind a card as its child: the
-- burst is a sibling of the cards in the row, drawn just under the won card (its ZIndex minus one) and over the rest.
-- The band clips it, so the rays stay inside the band. Three small sparkles pop over the band's edge round the card.
--
--   glow      three soft rounded gold rings round the card, fading in over GLOW_IN
--   rays      RAYS thin gold rays from the card's middle grow out over GROW, turn slowly, and fade after FADE_AT
--   sparkles  three stars pop once, one after the other (as ClaimFx)
--   comfort   Reduced Motion: the glow only, still. Less sparkle: the glow only
--
--   RollBurst.at(t) -> (glow, reach, rays, degrees)   pure: at t seconds, the glow's and the rays' seen (0 to 1), the
--                                                     rays' length (0 to 1) and their turn in degrees
-- (crateFlow, issue 3741) when the won card carries BurstTier (1 Common to 5 Legendary) and BurstColour, set by
-- UI/PetRoll with that switch on, the burst takes the pet's colour and grows with its tier (CrateFlowRules.burst):
-- more rays, longer, a wider glow and more sparkles round the card. Without them it is the gold burst as before.
--
--   RollBurst.spots(n) -> { Vector2 }               pure: where n sparkles pop round the card (SPOTS for 3 or fewer)
--   RollBurst.play(card, isOn?)                       plays it on `card` (does nothing if it is not in a row); when
--                                                     isOn() turns false mid-roll the burst goes at once
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local CrateFlowRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CrateFlowRules"))
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local RollBurst = {}

RollBurst.FLAG = "rollBurst"
RollBurst.GOLD = Color3.fromHex("FFC94D") -- Kit.GOLD
RollBurst.RAYS = 12
RollBurst.RAY_WIDTH = 10 -- design px (the row is scaled to the screen)
RollBurst.RAY_LENGTH = 170 -- design px from the card's middle
RollBurst.GLOW_IN = 0.15
RollBurst.GROW = 0.3
RollBurst.FADE_AT = 0.6
RollBurst.FADE = 0.3
RollBurst.TURN = 25 -- degrees a second
RollBurst.SECONDS = RollBurst.FADE_AT + RollBurst.FADE
RollBurst.RINGS = { { 18, 0.55 }, { 36, 0.72 }, { 56, 0.86 } } :: { { number } } -- design px out, transparency
RollBurst.SPARKLE_SIZE = 30 -- px at full size
RollBurst.SPARKLE_GAP = 0.1
RollBurst.SPARKLE_SECONDS = 0.45
RollBurst.SPOTS =
	{ Vector2.new(-0.55, -0.6), Vector2.new(0.6, -0.45), Vector2.new(0.5, 0.62) } :: { Vector2 }

function RollBurst.at(t: number): (number, number, number, number)
	if t < 0 then
		return 0, 0, 0, 0
	end
	local glow = math.clamp(t / RollBurst.GLOW_IN, 0, 1)
	local u = math.clamp(t / RollBurst.GROW, 0, 1)
	local reach = 1 - (1 - u) * (1 - u)
	local rays = math.clamp(t / RollBurst.GLOW_IN, 0, 1)
	if t > RollBurst.FADE_AT then
		local k = math.clamp((t - RollBurst.FADE_AT) / RollBurst.FADE, 0, 1)
		rays *= 1 - k
	end
	return glow, reach, rays, RollBurst.TURN * t
end

-- Star i (1 to 3) at t seconds: (scale, seen), as ClaimFx's pop.
function RollBurst.sparkle(t: number, i: number): (number, number)
	local u = (t - (i - 1) * RollBurst.SPARKLE_GAP) / RollBurst.SPARKLE_SECONDS
	if u <= 0 or u >= 1 then
		return 0, 0
	end
	if u < 0.4 then
		local k = u / 0.4
		return 0.3 + 0.8 * k, k
	end
	local k = (u - 0.4) / 0.6
	return 1.1 - 0.5 * k, 1 - k
end

function RollBurst.spots(n: number): { Vector2 }
	if n <= #RollBurst.SPOTS then
		return table.move(RollBurst.SPOTS, 1, math.max(n, 0), 1, {})
	end
	local out: { Vector2 } = {}
	for i = 1, n do
		-- round the card, starting top left as SPOTS does, a little past its edges
		local a = math.rad(-130 + (i - 1) * 360 / n)
		table.insert(out, Vector2.new(0.62 * math.cos(a), 0.62 * math.sin(a)))
	end
	return out
end

local function corner(frame: GuiObject, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = frame
end

function RollBurst.play(card: GuiObject, isOn: (() -> boolean)?)
	local row = card.Parent
	if row == nil or not row:IsA("GuiObject") then
		return
	end
	local screen = card:FindFirstAncestorOfClass("ScreenGui")
	local still = Comfort.reducedMotion()
	local quiet = still or Comfort.lessSparkle()
	-- (crateFlow) the pet's colour and tier, when PetRoll set them
	local tierValue = card:GetAttribute("BurstTier")
	local colourValue = card:GetAttribute("BurstColour")
	local tiered = type(tierValue) == "number" and typeof(colourValue) == "Color3"
	local colour = if tiered
		then (colourValue :: Color3):Lerp(Color3.new(1, 1, 1), 0.15)
		else RollBurst.GOLD
	local burstOf: CrateFlowRules.Burst? = if tiered
		then CrateFlowRules.burstAt(tierValue :: number)
		else nil
	local rayCount = if burstOf then burstOf.rays else RollBurst.RAYS
	local rayLength = if burstOf then RollBurst.RAY_LENGTH * burstOf.reach else RollBurst.RAY_LENGTH
	local glowReach = if burstOf then burstOf.glow else 1
	local spots = RollBurst.spots(if burstOf then burstOf.sparkles else #RollBurst.SPOTS)
	local size = card.Size
	local w, h = size.X.Offset, size.Y.Offset
	-- the card's middle whatever its anchor (PetRoll centres the won card's anchor so it grows in place, issue 2275)
	local anchor = card.AnchorPoint
	local middle = UDim2.fromOffset(
		card.Position.X.Offset + w * (0.5 - anchor.X),
		card.Position.Y.Offset + h * (0.5 - anchor.Y)
	)

	local burst = Instance.new("Frame")
	burst.Name = "CleanACat_Fx_RollBurst"
	burst.BackgroundTransparency = 1
	burst.AnchorPoint = Vector2.new(0.5, 0.5)
	burst.Position = middle
	burst.Size = UDim2.fromOffset(0, 0)
	burst.ZIndex = card.ZIndex - 1
	burst.Parent = row

	-- the glow: rounded gold rings, the widest first so the nearer ones draw over it
	local rings: { { frame: Frame, see: number } } = {}
	for i = #RollBurst.RINGS, 1, -1 do
		local out, see = RollBurst.RINGS[i][1], RollBurst.RINGS[i][2]
		local ring = Instance.new("Frame")
		ring.Name = "Glow" .. i
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.Size = UDim2.fromOffset(w + out * glowReach * 2, h + out * glowReach * 2)
		ring.BackgroundColor3 = colour
		ring.BackgroundTransparency = 1
		ring.BorderSizePixel = 0
		ring.ZIndex = #RollBurst.RINGS - i + 2
		corner(ring, UDim.new(0, 16 + out * glowReach))
		ring.Parent = burst
		table.insert(rings, { frame = ring, see = see })
	end

	-- the rays: each a holder twice the ray long, turned about its middle (the card's middle), the ray its top half
	local spin: Frame? = nil
	local rays: { Frame } = {}
	if not quiet then
		local turn = Instance.new("Frame")
		turn.Name = "Rays"
		turn.BackgroundTransparency = 1
		turn.AnchorPoint = Vector2.new(0.5, 0.5)
		turn.Position = UDim2.fromScale(0.5, 0.5)
		turn.Size = UDim2.fromOffset(0, 0)
		turn.ZIndex = 1
		turn.Parent = burst
		spin = turn
		for i = 1, rayCount do
			local holder = Instance.new("Frame")
			holder.Name = "Ray" .. i
			holder.BackgroundTransparency = 1
			holder.AnchorPoint = Vector2.new(0.5, 0.5)
			holder.Position = UDim2.fromScale(0.5, 0.5)
			holder.Size = UDim2.fromOffset(RollBurst.RAY_WIDTH, 0)
			holder.Rotation = (i - 1) * 360 / rayCount
			holder.ZIndex = 1
			holder.Parent = turn
			local ray = Instance.new("Frame")
			ray.Name = "Beam"
			ray.BackgroundColor3 = colour
			ray.BackgroundTransparency = 1
			ray.BorderSizePixel = 0
			ray.Size = UDim2.fromScale(1, 0.5)
			ray.ZIndex = 1
			corner(ray, UDim.new(0.5, 0))
			local fade = Instance.new("UIGradient")
			fade.Rotation = 90 -- top to bottom: clear at the tip, solid at the card
			fade.Transparency = NumberSequence.new(1, 0.2)
			fade.Parent = ray
			ray.Parent = holder
			table.insert(rays, holder)
		end
	end

	-- the sparkles: over the band's edge, in the roll's top frame, round the card on screen
	local stars: { ImageLabel } = {}
	local top = if screen then screen:FindFirstChildWhichIsA("GuiObject") else nil
	if not quiet and top then
		local at = card.AbsolutePosition + card.AbsoluteSize / 2 - top.AbsolutePosition
		for i, spot in spots do
			local star = Instance.new("ImageLabel")
			star.Name = "CleanACat_Fx_RollSparkle" .. i
			star.BackgroundTransparency = 1
			star.AnchorPoint = Vector2.new(0.5, 0.5)
			star.Position = UDim2.fromOffset(
				at.X + spot.X * card.AbsoluteSize.X,
				at.Y + spot.Y * card.AbsoluteSize.Y
			)
			star.Size = UDim2.fromOffset(0, 0)
			star.ScaleType = Enum.ScaleType.Fit
			star.Image = Icons.IMAGES.Sparkle
			star.ImageTransparency = 1
			star.ZIndex = 60
			star.Parent = top
			stars[i] = star
		end
	end

	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	local function step()
		local t = if still then RollBurst.GLOW_IN else os.clock() - began
		local glow, reach, seen, degrees = RollBurst.at(t)
		for _, ring in rings do
			ring.frame.BackgroundTransparency = 1 - (1 - ring.see) * glow
		end
		if spin then
			spin.Rotation = degrees
		end
		local length = math.floor(rayLength * reach * 2 + 0.5)
		for _, holder in rays do
			holder.Size = UDim2.fromOffset(RollBurst.RAY_WIDTH, length)
			local beam = holder:FindFirstChild("Beam") :: Frame?
			if beam then
				beam.BackgroundTransparency = 1 - 0.75 * seen
			end
		end
		for i, star in stars do
			local scale, starSeen = RollBurst.sparkle(t, i)
			local px = math.floor(RollBurst.SPARKLE_SIZE * scale + 0.5)
			star.Size = UDim2.fromOffset(px, px)
			star.ImageTransparency = 1 - starSeen
		end
		return t
	end
	step()
	local done = still -- Reduced Motion: the glow stands still from the start
	connection = RunService.RenderStepped:Connect(function()
		-- (Sync on 1363) the switch turned off mid-roll: the burst goes at once
		if burst.Parent ~= nil and isOn ~= nil and not (isOn :: () -> boolean)() then
			burst:Destroy()
		end
		if burst.Parent == nil then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			for _, star in stars do
				star:Destroy()
			end
			return
		end
		if done then
			return -- the glow holds until the roll's gui goes (or the switch goes off)
		end
		local t = step()
		if
			t
			>= math.max(
				RollBurst.SECONDS,
				RollBurst.SPARKLE_SECONDS + (#stars - 1) * RollBurst.SPARKLE_GAP
			)
		then
			-- the rays and stars are done
			done = true
			if spin then
				spin:Destroy()
			end
			for _, star in stars do
				star:Destroy()
			end
		end
	end)
end

return RollBurst
