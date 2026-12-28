--!strict
-- CrateReveal: the pet reveal card opens a crate (switch petReveal, issue 1889; Derek on 2026-12-06: "the purple
-- doesn't really fit the popup and kinda sucks for an animation pop up look into catch a cat cafe repo game/library
-- to see how they do it"). RewardPop's reveal card (switch petCard) calls CrateReveal.play when it shows: the pet's
-- picture starts hidden and the crate sits in its place, shaking harder and harder (longer and harder for a rarer
-- pet), then a burst in the rarity's colour (bigger for a rarer pet) blows it open, the crate flies up and fades, the
-- pet pops in with an overshoot and the rarity word slams in from SLAM times its size with a small shake. Like the
-- reference game's big pull card, in our own art: our crate icon, our colours.
-- Reduced Motion: no shake and no slam, the crate fades to the pet over FADE seconds.
-- Client only and cosmetic; it opens nothing, sells nothing and waits for nothing (rules 9 and 10): the card's "Nice!"
-- and its tap to close work from the first frame.
--
--   CrateReveal.FLAG
--   CrateReveal.tier(rarity) -> number              pure: 1 (Common) to 5 (Mythic)
--   CrateReveal.shakeSeconds(tier) -> number        pure: how long the crate shakes
--   CrateReveal.shake(t, seconds, tier) -> number   pure: the crate's tilt in degrees at t seconds: growing, then 0
--   CrateReveal.burstSize(tier) -> number           pure: the burst's widest, as a share of the picture's side
--   CrateReveal.slam(u) -> number                   pure: the word's scale at u (0 to 1) of the slam: SLAM to 1
--   CrateReveal.jolt(t) -> number                   pure: the word's wobble in degrees t seconds after it lands
--   CrateReveal.play(holder, word, rarity, colour, reduced, draw)   plays it; `draw` puts the crate picture in a frame
--   CrateReveal.wordOnly(word, reduced)            (crateFlow, issue 3741) after a pet roll the pet already showed on
--                                                  the roll: only the rarity word slams in; no crate, no burst
--   both take `steady` last (popSteady, issue 4757): the word lands from a little over its size with no wobble
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PopSteadyRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PopSteadyRules"))

local CrateReveal = {}

CrateReveal.FLAG = "petReveal"
CrateReveal.SHAKE_BASE = 0.55 -- seconds a Common's crate shakes
CrateReveal.SHAKE_STEP = 0.12 -- more seconds for each tier up
CrateReveal.TILT = 7 -- degrees at the start of the shake
CrateReveal.TILT_GROW = 2.2 -- times as much by its end
CrateReveal.SHAKE_HZ = 9
CrateReveal.BURST = 0.35 -- seconds the burst takes to grow and fade
CrateReveal.POP = 0.3 -- seconds the pet takes to pop in
CrateReveal.SLAM = 1.6 -- the word starts this many times its size
CrateReveal.SLAM_SECONDS = 0.22
CrateReveal.FADE = 0.3 -- Reduced Motion's crossfade
CrateReveal.WORD_WAIT = 0.12 -- (crateFlow) seconds after the card comes up that the word slams in
local ORDER = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 5 }

function CrateReveal.tier(rarity: string?): number
	return (if rarity then ORDER[rarity] else nil) or 1
end

function CrateReveal.shakeSeconds(tier: number): number
	return CrateReveal.SHAKE_BASE + CrateReveal.SHAKE_STEP * (math.clamp(tier, 1, 5) - 1)
end

function CrateReveal.shake(t: number, seconds: number, tier: number): number
	if t <= 0 or t >= seconds or seconds <= 0 then
		return 0
	end
	local k = t / seconds
	local amp = CrateReveal.TILT
		* (1 + (CrateReveal.TILT_GROW - 1) * k)
		* (0.8 + 0.1 * math.clamp(tier, 1, 5))
	return amp * math.sin(2 * math.pi * CrateReveal.SHAKE_HZ * t)
end

function CrateReveal.burstSize(tier: number): number
	return 1.3 + 0.35 * (math.clamp(tier, 1, 5) - 1)
end

function CrateReveal.slam(u: number): number
	local k = math.clamp(u, 0, 1)
	local e = 1 - (1 - k) * (1 - k) * (1 - k)
	return CrateReveal.SLAM + (1 - CrateReveal.SLAM) * e
end

-- The word's turn in degrees `t` seconds after it lands: a quick wobble that dies away over JOLT seconds, else 0.
CrateReveal.JOLT = 0.18
function CrateReveal.jolt(t: number): number
	if t <= 0 or t >= CrateReveal.JOLT then
		return 0
	end
	return 4 * math.sin(t * 70) * (1 - t / CrateReveal.JOLT)
end

-- The pet's pop: 0 to 1 with a small overshoot (about 1.12 at its top).
local function popScale(u: number): number
	local k = math.clamp(u, 0, 1)
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (k - 1) ^ 3 + c1 * (k - 1) ^ 2
end

-- The word's outline fades with its text.
local function fadeStroke(label: TextLabel, transparency: number)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		(stroke :: UIStroke).Transparency = transparency
	end
end

-- Plays the reveal in the card's picture `holder` (its children are the pet's picture; Rays and Glow stay), with the
-- rarity `word` label slamming in. `draw(parent)` draws the crate picture in a frame.
function CrateReveal.play(
	holder: Frame,
	word: TextLabel?,
	rarity: string?,
	colour: Color3,
	reduced: boolean,
	draw: (parent: GuiObject) -> (),
	steady: boolean?
)
	local tier = CrateReveal.tier(rarity)
	local shakeFor = if reduced then 0 else CrateReveal.shakeSeconds(tier)
	-- the pet's picture waits hidden under a scale (a plain frame, not a group: a group would clip the portrait's rim)
	local pet = Instance.new("Frame")
	pet.Name = "RevealPet"
	pet.BackgroundTransparency = 1
	pet.Size = UDim2.fromScale(1, 1)
	pet.AnchorPoint = Vector2.new(0.5, 0.5)
	pet.Position = UDim2.fromScale(0.5, 0.5)
	pet.ZIndex = 3
	pet.Visible = reduced
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") and child.Name ~= "Rays" and child.Name ~= "Glow" then
			child.Parent = pet
		end
	end
	local petScale = Instance.new("UIScale")
	petScale.Scale = if reduced then 1 else 0.2
	petScale.Parent = pet
	pet.Parent = holder

	local crate = Instance.new("CanvasGroup")
	crate.Name = "RevealCrate"
	crate.BackgroundTransparency = 1
	crate.AnchorPoint = Vector2.new(0.5, 0.5)
	crate.Position = UDim2.fromScale(0.5, 0.5)
	crate.Size = UDim2.fromScale(0.9, 0.9)
	crate.ZIndex = 4
	crate.Parent = holder
	local crateScale = Instance.new("UIScale")
	crateScale.Parent = crate
	draw(crate)

	local burst = Instance.new("Frame")
	burst.Name = "RevealBurst"
	burst.AnchorPoint = Vector2.new(0.5, 0.5)
	burst.Position = UDim2.fromScale(0.5, 0.5)
	burst.Size = UDim2.fromScale(0, 0)
	burst.BackgroundColor3 = colour:Lerp(Color3.new(1, 1, 1), 0.35)
	burst.BackgroundTransparency = 1
	burst.BorderSizePixel = 0
	burst.ZIndex = 5
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = burst
	burst.Parent = holder

	local wordScale: UIScale? = nil
	if word then
		word.TextTransparency = 1
		fadeStroke(word, 1)
		local s = Instance.new("UIScale")
		s.Parent = word
		wordScale = s
	end

	local began = os.clock()
	local open = shakeFor
	local finish = open + math.max(CrateReveal.BURST, CrateReveal.POP, CrateReveal.SLAM_SECONDS)
	local step: RBXScriptConnection? = nil
	step = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if holder.Parent == nil then
			if step then
				step:Disconnect()
			end
			return
		end
		if reduced then
			local k = math.clamp(t / CrateReveal.FADE, 0, 1)
			crate.GroupTransparency = k
			if word then
				word.TextTransparency = 1 - k
				fadeStroke(word, 1 - k)
			end
		elseif t < open then
			crate.Rotation = CrateReveal.shake(t, shakeFor, tier)
			crateScale.Scale = 1 + 0.06 * (t / open)
		else
			local u = t - open
			crate.Rotation = 0
			crateScale.Scale = 1.06 + 0.5 * math.clamp(u / CrateReveal.BURST, 0, 1)
			crate.GroupTransparency = math.clamp(u / (CrateReveal.BURST * 0.6), 0, 1)
			crate.Position =
				UDim2.fromScale(0.5, 0.5 - 0.25 * math.clamp(u / CrateReveal.BURST, 0, 1))
			local b = math.clamp(u / CrateReveal.BURST, 0, 1)
			local size = CrateReveal.burstSize(tier) * (1 - (1 - b) * (1 - b))
			burst.Size = UDim2.fromScale(size, size)
			burst.BackgroundTransparency = 0.15 + 0.85 * b
			pet.Visible = true
			petScale.Scale = popScale(u / CrateReveal.POP)
			if word and wordScale then
				local w = math.clamp(u / CrateReveal.SLAM_SECONDS, 0, 1)
				wordScale.Scale = if steady
					then PopSteadyRules.wordScale(w)
					else CrateReveal.slam(w)
				word.TextTransparency = 1 - math.clamp(u / 0.06, 0, 1)
				fadeStroke(word, word.TextTransparency)
				-- a small shake as it lands (a turn: the card's list sets its place)
				if not steady then
					word.Rotation = CrateReveal.jolt(u - CrateReveal.SLAM_SECONDS)
				end
			end
		end
		if t >= (if reduced then CrateReveal.FADE else finish) then
			crate:Destroy()
			burst:Destroy()
			pet.Visible = true
			petScale.Scale = 1
			if word and wordScale then
				wordScale.Scale = 1
				word.Rotation = 0
				word.TextTransparency = 0
				fadeStroke(word, 0)
			end
			if step then
				step:Disconnect()
			end
		end
	end)
end

function CrateReveal.wordOnly(word: TextLabel?, reduced: boolean, steady: boolean?)
	if word == nil then
		return
	end
	local label = word :: TextLabel
	label.TextTransparency = 1
	fadeStroke(label, 1)
	local wordScale = Instance.new("UIScale")
	wordScale.Parent = label
	local began = os.clock()
	local step: RBXScriptConnection? = nil
	step = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		local ended = label.Parent == nil
		if reduced then
			local k = math.clamp(t / CrateReveal.FADE, 0, 1)
			label.TextTransparency = 1 - k
			fadeStroke(label, 1 - k)
			ended = ended or k >= 1
		else
			-- a beat after the card comes up, so the word lands on a still card
			local u = t - CrateReveal.WORD_WAIT
			if u > 0 then
				local w = math.clamp(u / CrateReveal.SLAM_SECONDS, 0, 1)
				wordScale.Scale = if steady
					then PopSteadyRules.wordScale(w)
					else CrateReveal.slam(w)
				label.TextTransparency = 1 - math.clamp(u / 0.06, 0, 1)
				fadeStroke(label, label.TextTransparency)
				if not steady then
					label.Rotation = CrateReveal.jolt(u - CrateReveal.SLAM_SECONDS)
				end
			end
			ended = ended or u >= CrateReveal.SLAM_SECONDS + CrateReveal.JOLT
		end
		if ended then
			wordScale.Scale = 1
			label.Rotation = 0
			label.TextTransparency = 0
			fadeStroke(label, 0)
			if step then
				step:Disconnect()
			end
		end
	end)
end

return CrateReveal
