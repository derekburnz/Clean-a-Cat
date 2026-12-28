--!strict
-- RewardBurst: the motion of the lively reward pop-up (issue 2568, switch rewardBurst). UI/RewardPop builds the card
-- and hands its pieces here; the timings are RewardBurstRules (pure, with specs). Client only and cosmetic: it never
-- fires a remote or changes a reward.
--
--   card     scales 0.4 up to 1.1, dips to 0.97 and rests at 1 by 0.32 s
--   rays     pink and white, grow from nothing with a quick sweep that slows into the slow turn
--   glow     two soft pink rings behind the item flash brighter once as it lands
--   item     hidden, pops to 1.3 with a wobble, dips and settles at 1 by 0.5 s
--   burst    at 0.22 s: SPARKLES Sparkle and Star icons fly out and fade, CONFETTI pink, white and gold bits fly up and
--            fall behind the card; all gone by 1.1 s
--   count    reward numbers count up from 0 over 0.5 s
--   sound    the soft giftClaim cue (none for the check-in, which plays its own)
--   comfort  Reduced Motion: nothing moves, the pop just fades in with its final words. Less sparkle: four sparkles
--            and no confetti.
--   steady   (popSteady, issue 4757) `parts.steady`: PopSteadyRules' one smooth grow for the card and the item, no tilt,
--            no counting (the words are final from the first frame), and a tap that closes it early never jumps it to
--            its rest first
--
--   local stop = RewardBurst.play(parts)   start; stop() ends it at once (the pop closes on a tap)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local PopSteadyRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PopSteadyRules"))
local R = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RewardBurstRules"))

local RewardBurst = {}

RewardBurst.FLAG = R.FLAG
RewardBurst.SETTLED = R.SETTLED
RewardBurst.raysTurn = R.raysTurn

-- white and pink (Derek, 2026-12-09: no pure purple); text stays dark berry on white for kids to read
RewardBurst.CARD = Color3.fromHex("FFFFFF")
RewardBurst.RIM = Color3.fromHex("FF8DB8")
RewardBurst.PINK_SOFT = Color3.fromHex("FFD3E4")
RewardBurst.RASPBERRY = Color3.fromHex("E0457B")
RewardBurst.BERRY = Color3.fromHex("6B2A45")
RewardBurst.BERRY_SOFT = Color3.fromHex("8C4A66")
local GOLD = Color3.fromHex("FFC94D")
local CONFETTI_COLOURS =
	{ RewardBurst.RIM, RewardBurst.CARD, GOLD, RewardBurst.RASPBERRY, RewardBurst.PINK_SOFT }

export type Parts = {
	back: GuiObject, -- the full-screen dim the sparkles and confetti fly over
	cardScale: UIScale,
	item: GuiObject, -- the picture's holder
	itemScale: UIScale,
	rays: GuiObject,
	glow: { GuiObject },
	title: TextLabel,
	titleText: string,
	sub: TextLabel?,
	subText: string,
	hint: TextLabel?,
	sound: string?,
	steady: boolean?, -- (popSteady)
}

type Bit = { gui: GuiObject, angle: number, speed: number, spin: number, size: number, life: number }

local function easeOut(k: number): number
	local c = math.clamp(k, 0, 1)
	return 1 - (1 - c) * (1 - c)
end

local function hintSeen(hint: TextLabel?, seen: number)
	if hint == nil then
		return
	end
	hint.TextTransparency = 1 - seen * 0.85
	local line = hint:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if line then
		line.Transparency = 1 - seen
	end
end

local function settle(parts: Parts)
	parts.cardScale.Scale = 1
	parts.itemScale.Scale = 1
	parts.item.Rotation = 0
	local raysScale = parts.rays:FindFirstChildOfClass("UIScale") :: UIScale?
	if raysScale then
		raysScale.Scale = 1
	end
	if not parts.steady then
		parts.title.Text = parts.titleText
		local sub = parts.sub
		if sub then
			sub.Text = parts.subText
		end
	end
	hintSeen(parts.hint, 1)
end

-- the burst's bits, made once at BURST_AT round the item's centre on the dim
local function burst(parts: Parts, less: boolean): { Bit }
	local back = parts.back
	local centre = parts.item.AbsolutePosition + parts.item.AbsoluteSize / 2 - back.AbsolutePosition
	local side = math.max(parts.item.AbsoluteSize.X, 40)
	local random = Random.new()
	local bits: { Bit } = {}
	local sparkles = if less then R.SPARKLES_LESS else R.SPARKLES
	for i = 1, sparkles do
		local star = Instance.new("ImageLabel")
		star.Name = "BurstSparkle"
		star.BackgroundTransparency = 1
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromOffset(centre.X, centre.Y)
		star.Size = UDim2.fromOffset(0, 0)
		star.ScaleType = Enum.ScaleType.Fit
		star.Image = if i % 2 == 0 then Icons.IMAGES.Star else Icons.IMAGES.Sparkle
		star.ZIndex = 54 -- over the card: they leave from the item
		star.Parent = back
		table.insert(bits, {
			gui = star :: GuiObject,
			angle = (i - 1) / sparkles * math.pi * 2 + random:NextNumber(-0.25, 0.25),
			speed = side * random:NextNumber(0.9, 1.25),
			spin = random:NextNumber(-90, 90),
			size = side * random:NextNumber(0.22, 0.3),
			life = R.SPARKLE_LIFE,
		})
	end
	if not less then
		for i = 1, R.CONFETTI do
			local bit = Instance.new("Frame")
			bit.Name = "BurstConfetti"
			bit.AnchorPoint = Vector2.new(0.5, 0.5)
			bit.Position = UDim2.fromOffset(centre.X, centre.Y)
			local w = math.max(6, math.floor(side * random:NextNumber(0.06, 0.09)))
			bit.Size = UDim2.fromOffset(w, math.floor(w * 1.6))
			bit.BackgroundColor3 = CONFETTI_COLOURS[(i - 1) % #CONFETTI_COLOURS + 1]
			bit.BorderSizePixel = 0
			bit.ZIndex = 50 -- under the card: they burst out round its edges
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 2)
			corner.Parent = bit
			bit.Parent = back
			-- mostly upwards, so they rise past the card's top and fall back
			table.insert(bits, {
				gui = bit :: GuiObject,
				angle = -math.pi / 2 + random:NextNumber(-1.25, 1.25),
				speed = side * random:NextNumber(2.6, 3.8),
				spin = random:NextNumber(-540, 540),
				size = 0,
				life = R.CONFETTI_LIFE,
			})
		end
	end
	return bits
end

local function moveBits(bits: { Bit }, origin: Vector2, u0: number, side: number)
	for _, bit in bits do
		local u = math.clamp(u0 / bit.life, 0, 1)
		local gui = bit.gui
		if bit.size > 0 then
			-- a sparkle: out fast, grow then shrink, fade at the end
			local reach = 0.5 * side + bit.speed * easeOut(u)
			local at = origin + Vector2.new(math.cos(bit.angle), math.sin(bit.angle)) * reach
			gui.Position = UDim2.fromOffset(at.X, at.Y)
			local grow = if u < 0.3 then u / 0.3 * 1.2 else 1.2 - 0.7 * (u - 0.3) / 0.7
			local px = math.floor(bit.size * grow + 0.5)
			gui.Size = UDim2.fromOffset(px, px)
			gui.Rotation = bit.spin * u
			local label = gui :: ImageLabel
			label.ImageTransparency = if u < 0.6 then 0 else (u - 0.6) / 0.4
		else
			-- confetti: thrown, slowed by the air, pulled down, spinning
			local t = u * bit.life
			local drag = (1 - math.exp(-3 * t)) / 3
			local fall = side * 5 * t * t
			local at = origin
				+ Vector2.new(math.cos(bit.angle), math.sin(bit.angle)) * bit.speed * drag
				+ Vector2.new(0, fall)
			gui.Position = UDim2.fromOffset(at.X, at.Y)
			gui.Rotation = bit.spin * t
			gui.BackgroundTransparency = if u < 0.6 then 0 else (u - 0.6) / 0.4
		end
		gui.Visible = u < 1
	end
end

function RewardBurst.play(parts: Parts): () -> ()
	local reduced = Comfort.reducedMotion()
	local less = Comfort.lessSparkle()
	local steady = parts.steady == true
	local sound = parts.sound
	if sound then
		Audio.play(sound)
	end
	if reduced then
		settle(parts)
		return function() end
	end
	local raysScale = parts.rays:FindFirstChildOfClass("UIScale") :: UIScale?
	if raysScale == nil then
		local made = Instance.new("UIScale")
		made.Parent = parts.rays
		raysScale = made
	end
	local glowBase: { number } = {}
	for i, ring in parts.glow do
		glowBase[i] = ring.BackgroundTransparency
	end

	local bits: { Bit }? = nil
	local origin = Vector2.zero
	local side = 0
	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	local function stop(ended: boolean?)
		local running = connection
		if running then
			running:Disconnect()
			connection = nil
		end
		local made: { Bit } = bits or {}
		for _, bit in made do
			bit.gui:Destroy()
		end
		bits = nil
		for i, ring in parts.glow do
			ring.BackgroundTransparency = glowBase[i]
		end
		if steady and not ended then
			return -- (popSteady) closed while it still grew: it fades from the size it has
		end
		settle(parts)
	end
	local function step()
		local t = os.clock() - began
		if t >= R.SETTLED or parts.back.Parent == nil then
			stop(true)
			return
		end
		local scale = raysScale :: UIScale
		if steady then
			parts.cardScale.Scale = PopSteadyRules.cardScale(t)
			parts.itemScale.Scale = PopSteadyRules.itemScale(t)
			scale.Scale = PopSteadyRules.raysScale(t)
			parts.rays.Rotation = PopSteadyRules.raysTurn(t)
		else
			parts.cardScale.Scale = R.cardScale(t)
			parts.itemScale.Scale = R.itemScale(t)
			parts.item.Rotation = R.itemTurn(t)
			scale.Scale = R.raysScale(t)
			parts.rays.Rotation = R.raysTurn(t)
		end
		-- the glow flashes brighter as the item lands, then eases back
		local flash = math.max(0, 1 - math.abs(t - R.ITEM_PEAK_AT) / 0.25)
		for i, ring in parts.glow do
			ring.BackgroundTransparency = glowBase[i] - (glowBase[i] - 0.05) * flash
		end
		if not steady then
			local k = R.countK(t)
			parts.title.Text = R.countUp(parts.titleText, k)
			local sub = parts.sub
			if sub then
				sub.Text = R.countUp(parts.subText, k)
			end
		end
		hintSeen(parts.hint, math.clamp((t - R.HINT_AT) / 0.2, 0, 1))
		if bits == nil and t >= R.BURST_AT then
			bits = burst(parts, less)
			origin = parts.item.AbsolutePosition
				+ parts.item.AbsoluteSize / 2
				- parts.back.AbsolutePosition
			side = math.max(parts.item.AbsoluteSize.X, 40)
		end
		local made = bits
		if made then
			moveBits(made, origin, t - R.BURST_AT, side)
		end
	end
	step()
	connection = RunService.RenderStepped:Connect(step)
	return function()
		stop()
	end
end

return RewardBurst
