--!strict
-- WaitIdle: seated waiting owners each pass the time their own way (switch waitIdles, issue 3494; Derek 2026-12-17:
-- "the customers sitting waiting all sync up with their animations make it more changing between like checking phone
-- or dozing off then waking up or some put on headphones and listen to music while waiting etc").
--
-- Why they were in step: Spa/OwnerPickup adopts every waiting owner's copy with no seed, so every figure had seed 0
-- and CustomerPose.idle turned every head the same way on the same clock. With the switch on each such figure gets a
-- seed of its own, and once seated (ownerSit) it plays a changing mix of acts, picked by its seed, never one twice in a
-- row, each a different length:
--   look     the plain look round (CustomerPose.idle), out of step with the others now
--   phone    a phone in the left hand held up in front, head down, thumb scrolling, now and then a small laugh
--   doze     the head nods off (a catch half way), sleeps with a slow breath, then wakes with a start and a double take
--   music    hands up to the ears and headphones go on, a nod and a sway to a beat of their own, a foot tapping
--            (the townsfolk who wears headphones already just listens); they come off again at the end. Never for a
--            customer in a hat: the band would cut through it and flicker (issue 4697)
--   stretch  both arms up over the head, a look up, back down (not while the right hand holds a carrier)
-- Every act eases in and out, and all of it scales with the sit, so standing up to fetch the clean cat (or a switch
-- flip) blends straight back to today's pose. Reduced Motion: no acts.
--
-- The props are a few parts in the townsfolk's own flat box style (the headphones copy Juno's from
-- assets/clean-a-cat/blender/townsfolk.py), sized from the figure's own hand and head, in a child Model named
-- PROP that CustomerFigure leaves alone (APART) until it is attached to the hand or the head; hidden with the figure.
-- Client only and cosmetic: nothing here fires a remote or moves a part the server moves.
--
--   WaitIdle.roll(seed, n) -> number                   pure: a repeatable number in [0, 1) for a seed and a count
--   WaitIdle.pick(seed, n, last, carrying, hat) -> string   pure: the n-th act of a figure (never `last` again)
--   WaitIdle.wearsHat(headTop, tops) -> boolean        pure: whether a flat piece on the head reaches the band's top
--   WaitIdle.length(act, seed, n) -> number            pure: how long that act runs, in seconds
--   WaitIdle.shape(act, t, length, seed, ownPhones, carrying) -> Shape
--                                                      pure: the act's pose t seconds in (absolute angles to blend
--                                                      toward, nil to leave alone), its weight and whether its prop shows
--   WaitIdle.start(isOn)                               binds once: hands CustomerFigure the per-frame hook
local OwnerSit = require(script.Parent:WaitForChild("OwnerSit"))

local WaitIdle = {}

WaitIdle.FLAG = "waitIdles"
WaitIdle.PROP = "WaitProp" -- the child Model a prop lives in (CustomerFigure.APART)
WaitIdle.ACTS = table.freeze({ "look", "phone", "doze", "music", "stretch" })
WaitIdle.WEIGHT =
	table.freeze({ look = 3, phone = 3, doze = 2, music = 2, stretch = 1 } :: { [string]: number })
-- seconds, shortest and longest
WaitIdle.LENGTH = table.freeze({
	look = { 5, 10 },
	phone = { 9, 16 },
	doze = { 10, 16 },
	music = { 12, 20 },
	stretch = { 3.6, 3.6 },
} :: { [string]: { number } })
WaitIdle.FIRST = table.freeze({ 0.5, 5 }) -- seconds of plain look round after sitting down, before the first act
WaitIdle.SIT_FROM = 0.95 -- the sit amount an act may start at
WaitIdle.SIT_END = 0.5 -- under this (standing up) an act ends and its prop goes
WaitIdle.EASE = 0.6 -- seconds an act eases in and out over
-- the townsfolk who wear headphones in their model already (townsfolk.py `phones`): no prop, no hands to the ears
WaitIdle.OWN_PHONES = table.freeze({ Juno = true } :: { [string]: boolean })
WaitIdle.BAND_UP = 0.17 -- studs: the middle of the headphone band over the top of the head block
WaitIdle.BAND_THICK = 0.14
WaitIdle.HAT_SLACK = 0.015 -- a piece this little under the band's top still flickers through it

local rad = math.rad
WaitIdle.PHONE_ARM = rad(75) -- the left arm up in front: the phone at chest height
WaitIdle.PHONE_HEAD = rad(28) -- head down to the screen
WaitIdle.SCROLL = rad(1.6) -- the thumb's flick, at the shoulder
WaitIdle.LAUGH = rad(5)
WaitIdle.DOZE_HEAD = rad(34)
WaitIdle.DOZE_DRIFT = 2.6 -- seconds to nod off
WaitIdle.DOZE_WAKE = 1.5 -- seconds of the wake at the end
WaitIdle.DOZE_ARM = rad(12) -- hands slip a little off the lap
WaitIdle.EAR_ARM = rad(150) -- hands up to the ears
WaitIdle.EAR_SECONDS = 0.9 -- one put on (or take off)
WaitIdle.BEAT = table.freeze({ 88, 122 }) -- beats a minute, slowest and fastest
WaitIdle.NOD = rad(7)
WaitIdle.SWAY = rad(9)
WaitIdle.TAP = rad(7) -- the foot up on the beat, at the hip
WaitIdle.STRETCH_ARM = rad(165)
WaitIdle.STRETCH_HEAD = rad(-14) -- looking up

export type Shape = {
	w: number, -- 0 to 1: how far toward the pose
	armL: number?,
	armR: number?,
	headPitch: number?,
	headYaw: number?,
	legL: number?,
	legR: number?,
	prop: boolean,
}

local function frac(x: number): number
	return x - math.floor(x)
end

function WaitIdle.roll(seed: number, n: number): number
	return frac(math.sin(seed * 12.9898 + n * 78.233 + 1.7) * 43758.5453)
end

local function smooth(u: number): number
	local v = math.clamp(u, 0, 1)
	return v * v * (3 - 2 * v)
end

local function lerp(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- `headTop` is the top of the head block, `tops` the top of every other piece on the head that is not a ball. Flat
-- hair stays under the band and balls (curls, a bun, a pom-pom) only nestle against it; a hat, a crown or a beret
-- comes up level with the band or over it, so the two would run through each other. Measured rather than listed by
-- name, so a hat added later counts by itself.
function WaitIdle.wearsHat(headTop: number, tops: { number }): boolean
	local bandTop = headTop + WaitIdle.BAND_UP + WaitIdle.BAND_THICK / 2
	for _, top in tops do
		if top >= bandTop - WaitIdle.HAT_SLACK then
			return true
		end
	end
	return false
end

function WaitIdle.pick(
	seed: number,
	n: number,
	last: string?,
	carrying: boolean?,
	hat: boolean?
): string
	local function allowed(act: string): boolean
		return act ~= last and not (carrying and act == "stretch") and not (hat and act == "music")
	end
	local total = 0
	for _, act in WaitIdle.ACTS do
		if allowed(act) then
			total += WaitIdle.WEIGHT[act]
		end
	end
	local at = WaitIdle.roll(seed, n) * total
	local chosen = "look"
	for _, act in WaitIdle.ACTS do
		if allowed(act) then
			chosen = act
			at -= WaitIdle.WEIGHT[act]
			if at < 0 then
				break
			end
		end
	end
	return chosen
end

function WaitIdle.length(act: string, seed: number, n: number): number
	local span = WaitIdle.LENGTH[act] or WaitIdle.LENGTH.look
	return lerp(span[1], span[2], WaitIdle.roll(seed + 0.37, n))
end

-- 0 at both ends of the act, 1 in the middle, eased over EASE (or less in a short act).
local function envelope(t: number, length: number, ease: number): number
	local e = math.min(ease, length / 2)
	return smooth(t / e) * smooth((length - t) / e)
end

local shaped: Shape = { w = 0, prop = false }

local function clear(): Shape
	shaped.w = 0
	shaped.armL = nil
	shaped.armR = nil
	shaped.headPitch = nil
	shaped.headYaw = nil
	shaped.legL = nil
	shaped.legR = nil
	shaped.prop = false
	return shaped
end

-- A raise of the hands to the ears that peaks half way through EAR_SECONDS from `from`: 0 to 1 and back.
local function toEars(t: number, from: number): number
	local u = (t - from) / WaitIdle.EAR_SECONDS
	if u <= 0 or u >= 1 then
		return 0
	end
	return math.sin(math.pi * u)
end

-- The returned table is reused: read it before the next call.
function WaitIdle.shape(
	act: string,
	t: number,
	length: number,
	seed: number,
	ownPhones: boolean?,
	carrying: boolean?
): Shape
	local s = clear()
	if t < 0 or t > length then
		return s
	end
	if act == "phone" then
		s.w = envelope(t, length, WaitIdle.EASE)
		local burst = if math.sin(t * 1.3 + seed * 7) > 0.2 then 1 else 0
		s.armL = WaitIdle.PHONE_ARM + WaitIdle.SCROLL * burst * math.sin(t * 17)
		local laugh = math.max(0, math.sin(t * 0.9 + seed * 5)) ^ 10
		s.headPitch = WaitIdle.PHONE_HEAD - WaitIdle.LAUGH * laugh * math.abs(math.sin(t * 14))
		s.headYaw = rad(4) * math.sin(t * 0.3 + seed * 4)
		s.prop = t > 0.25 and t < length - 0.25
	elseif act == "doze" then
		s.w = envelope(t, length, 0.4)
		local wakeAt = length - WaitIdle.DOZE_WAKE
		if t < wakeAt then
			local u = t / WaitIdle.DOZE_DRIFT
			-- nods off, catches the head once half way, then drops
			local catch = if u > 0.4 and u < 0.7 then math.sin(math.pi * (u - 0.4) / 0.3) else 0
			local breath = if u >= 1 then rad(2) * math.sin((t - WaitIdle.DOZE_DRIFT) * 1.6) else 0
			s.headPitch = WaitIdle.DOZE_HEAD * smooth(u) - rad(12) * catch + breath
			s.headYaw = 0
			s.armL = lerp(OwnerSit.ARM, WaitIdle.DOZE_ARM, smooth(u))
			s.armR = s.armL
		else
			local v = t - wakeAt
			-- a start: the head snaps up past level in a fifth of a second, then a quick look both ways, then settles
			local up = smooth(v / 0.2)
			s.headPitch = lerp(WaitIdle.DOZE_HEAD, rad(-8), up) * (1 - smooth((v - 0.6) / 0.8))
			local shake = math.clamp((v - 0.2) / 0.9, 0, 1)
			s.headYaw = rad(15) * math.sin(2 * math.pi * shake * 1.5) * (1 - shake)
			s.armL = lerp(WaitIdle.DOZE_ARM, OwnerSit.ARM, up)
			s.armR = s.armL
		end
	elseif act == "music" then
		s.w = envelope(t, length, 0.3)
		local bpm = lerp(WaitIdle.BEAT[1], WaitIdle.BEAT[2], WaitIdle.roll(seed + 0.71, 1))
		local beat = t * bpm / 60
		local on = 0.15 + WaitIdle.EAR_SECONDS / 2 -- the headphones go on with the hands at the ears
		local off = length - 0.15 - WaitIdle.EAR_SECONDS / 2
		local groove = smooth((t - on) / 0.5) * smooth((off - t) / 0.5)
		s.headPitch = WaitIdle.NOD * (0.5 - 0.5 * math.cos(2 * math.pi * beat)) * groove
		s.headYaw = WaitIdle.SWAY * math.sin(math.pi * beat / 2) * groove
		s.legL = OwnerSit.LEG
			+ WaitIdle.TAP * math.max(0, math.sin(2 * math.pi * beat)) ^ 4 * groove
		if not ownPhones then
			local lift = math.max(toEars(t, 0.15), toEars(t, length - 0.15 - WaitIdle.EAR_SECONDS))
			if lift > 0 then
				s.armL = lerp(OwnerSit.ARM, WaitIdle.EAR_ARM, lift)
				if not carrying then
					s.armR = s.armL
				end
			end
			s.prop = t >= on and t < off
		end
	elseif act == "stretch" then
		s.w = envelope(t, length, 0.3)
		local up = smooth(t / 1.2) * smooth((length - 0.2 - t) / 1.0)
		local wiggle = rad(3) * math.sin(t * 9) * up
		s.armL = lerp(OwnerSit.ARM, WaitIdle.STRETCH_ARM, up) + wiggle
		s.armR = lerp(OwnerSit.ARM, WaitIdle.STRETCH_ARM, up) - wiggle
		s.headPitch = WaitIdle.STRETCH_HEAD * up
		s.headYaw = 0
	end
	return s
end

-- ---- the props and the per-frame hook (not used by the specs) --------------------------------------------------

local JOINT_ARM_L = 3 -- CustomerPose.JOINTS: Body, Head, ArmL, ArmR, LegL, LegR
local JOINT_HEAD = 2

-- headphone cup colours from the townsfolk palette (assets/clean-a-cat/blender/palette.py): mint, sky, bubblegum, butter, peach
-- (RGB triples: the specs load this file without Color3)
local CASES = {
	{ 168, 230, 207 },
	{ 167, 211, 240 },
	{ 246, 170, 199 },
	{ 250, 224, 150 },
	{ 242, 184, 138 },
}
local INK = { 54, 60, 76 } -- Juno's headphone band, and the phone's case
local SCREEN = { 214, 238, 255 }
local SCREEN_LINE = { 150, 196, 232 }

type Box = { centre: Vector3, size: Vector3 }

-- The biggest part of `piece` (the head block, the hand) and the lowest part of it, in the model's pivot frame.
local function measure(figure: any, piece: number): (Box?, Box?)
	local biggest: Box? = nil
	local lowest: Box? = nil
	local most, low = -1, math.huge
	for i, part in figure.parts do
		if figure.piece[i] ~= piece or figure.owner[i] ~= figure.model then
			continue
		end
		local rest: CFrame = figure.rest[i]
		local size = (part :: BasePart).Size
		local volume = size.X * size.Y * size.Z
		if volume > most then
			most = volume
			biggest = { centre = rest.Position, size = size }
		end
		local bottom = rest.Position.Y - size.Y / 2
		if bottom < low then
			low = bottom
			lowest = { centre = rest.Position, size = size }
		end
	end
	return biggest, lowest
end

-- Whether the figure's own head pieces leave no room for the headphone band (wearsHat).
local function hatted(figure: any): boolean
	local head = measure(figure, JOINT_HEAD)
	if head == nil then
		return false
	end
	local tops: { number } = {}
	for i, item in figure.parts do
		if figure.piece[i] ~= JOINT_HEAD or figure.owner[i] ~= figure.model then
			continue
		end
		local part = item :: BasePart
		if part:IsA("Part") and (part :: Part).Shape == Enum.PartType.Ball then
			continue
		end
		local rest: CFrame = figure.rest[i]
		local size = part.Size
		local half = math.abs(rest.RightVector.Y) * size.X
			+ math.abs(rest.UpVector.Y) * size.Y
			+ math.abs(rest.LookVector.Y) * size.Z
		table.insert(tops, rest.Position.Y + half / 2)
	end
	return WaitIdle.wearsHat(head.centre.Y + head.size.Y / 2, tops)
end

local function block(parent: Instance, size: Vector3, place: CFrame, rgb: { number }): Part
	local part = Instance.new("Part")
	part.Name = "WaitPropPart"
	part.Size = size
	part.CFrame = place
	part.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.Parent = parent
	return part
end

-- A phone in the left hand, built in the hand's frame as it hangs (the model's pivot frame), tilted so it stands up
-- in front of the chest with its screen to the eyes once the arm is up at PHONE_ARM (the case's back shows from the
-- front, the way the camera sees a seated owner).
local function phone(figure: any): Model?
	local _, hand = measure(figure, JOINT_ARM_L)
	if hand == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = WaitIdle.PROP
	local tilt = CFrame.Angles(rad(75), 0, 0)
	local inward = if hand.centre.X < 0 then 0.22 else -0.22 -- toward the chest, so the front sees it
	-- on the palm side, toward the face once raised, its lower end in the fingers
	local face = Vector3.new(0, math.sin(rad(75)), -math.cos(rad(75)))
	local at = hand.centre + Vector3.new(inward, -0.08, 0) + face * (hand.size.Z / 2 + 0.05)
	local place = figure.at[JOINT_ARM_L] * CFrame.new(at) * tilt -- at: the arm's frame as last drawn
	local size = Vector3.new(0.4, 0.66, 0.08)
	block(model, size, place, INK) -- a dark case reads as a phone on any shirt
	-- the screen on the face that looks at the eyes, with two lines of a feed on it
	block(model, Vector3.new(0.32, 0.54, 0.02), place * CFrame.new(0, 0.02, -0.045), SCREEN)
	block(model, Vector3.new(0.22, 0.06, 0.02), place * CFrame.new(-0.03, 0.15, -0.05), SCREEN_LINE)
	block(model, Vector3.new(0.22, 0.06, 0.02), place * CFrame.new(-0.03, 0.02, -0.05), SCREEN_LINE)
	return model
end

-- Headphones like Juno's: a band over the head block, a strap down each side, a cup over each ear.
local function headphones(figure: any, colour: { number }): Model?
	local head = measure(figure, JOINT_HEAD)
	if head == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = WaitIdle.PROP
	local c, size = head.centre, head.size
	local base: CFrame = figure.at[JOINT_HEAD] -- the head's frame as last drawn
	local top = c.Y + size.Y / 2 + WaitIdle.BAND_UP
	local cupY = c.Y - 0.125
	local half = size.X / 2
	block(
		model,
		Vector3.new(size.X + 0.36, WaitIdle.BAND_THICK, 0.22),
		base * CFrame.new(c.X, top, c.Z),
		INK
	)
	for _, side in { -1, 1 } do
		local strapTop = top
		local strapBottom = cupY + 0.25
		block(
			model,
			Vector3.new(0.16, strapTop - strapBottom, 0.22),
			base * CFrame.new(c.X + side * (half + 0.1), (strapTop + strapBottom) / 2, c.Z),
			INK
		)
		block(
			model,
			Vector3.new(0.24, 0.5, 0.5),
			base * CFrame.new(c.X + side * (half + 0.17), cupY, c.Z),
			colour
		)
	end
	return model
end

type State = {
	seed: number,
	n: number,
	act: string?,
	began: number,
	length: number,
	nextAt: number?,
	prop: Model?,
	ownPhones: boolean,
	hat: boolean, -- no room for headphones: never plays music
	colour: { number },
}

local bound = false

function WaitIdle.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local CustomerFigure = require(script.Parent:WaitForChild("CustomerFigure")) :: any
	local states: { [any]: State } = setmetatable({}, { __mode = "k" }) :: any
	local random = Random.new()

	local function dropProp(figure: any, state: State)
		local prop = state.prop
		if prop then
			state.prop = nil
			CustomerFigure.detach(figure, prop)
			prop:Destroy()
		end
	end

	local function stop(figure: any, state: State)
		dropProp(figure, state)
		state.act = nil
		state.nextAt = nil
	end

	local function stateOf(figure: any): State
		local state = states[figure]
		if state == nil then
			-- the root cause: waiting owners were all built with seed 0, so they moved as one
			if figure.seed == 0 then
				figure.seed = random:NextNumber()
			end
			local look = figure.model:GetAttribute("Look")
			local seed: number = figure.seed
			local ownPhones = type(look) == "string" and WaitIdle.OWN_PHONES[look] == true
			local made: State = {
				seed = seed,
				n = 0,
				act = nil,
				began = 0,
				length = 0,
				nextAt = nil,
				prop = nil,
				ownPhones = ownPhones,
				hat = not ownPhones and hatted(figure),
				colour = CASES[1 + math.floor(WaitIdle.roll(seed + 0.13, 0) * #CASES)],
			}
			states[figure] = made
			return made
		end
		return state :: State
	end

	local function wantProp(figure: any, state: State, act: string)
		if state.prop then
			return
		end
		local prop = if act == "phone" then phone(figure) else headphones(figure, state.colour)
		if prop == nil then
			return
		end
		prop.Parent = figure.model
		CustomerFigure.attach(figure, prop, if act == "phone" then "ArmL" else "Head")
		state.prop = prop
	end

	CustomerFigure.acting = function(figure: any, now: number, reduced: boolean)
		local state = states[figure]
		-- only seated owners act; a figure that never sits (the line, the town) costs one look up
		if state == nil and figure.sit <= 0 then
			return
		end
		if not isOn() then
			if state and state.act then
				stop(figure, state)
			end
			return
		end
		if figure.gone then
			return
		end
		state = stateOf(figure)
		if reduced or figure.sit < WaitIdle.SIT_END then
			if state.act or state.nextAt then
				stop(figure, state)
			end
			return
		end
		local carrying = figure.armOut > 1e-3
		if state.act == nil then
			if figure.sit < WaitIdle.SIT_FROM then
				return
			end
			if state.nextAt == nil then
				local first = WaitIdle.FIRST
				state.nextAt = now
					+ lerp(first[1], first[2], WaitIdle.roll(state.seed + 0.53, state.n))
			end
			if now < (state.nextAt :: number) then
				return
			end
			state.n += 1
			local act = WaitIdle.pick(state.seed, state.n, nil, carrying, state.hat)
			state.act = act
			state.began = now
			state.length = WaitIdle.length(act, state.seed, state.n)
		end
		local act = state.act :: string
		local t = now - state.began
		if t >= state.length then
			dropProp(figure, state)
			state.n += 1
			local nextAct = WaitIdle.pick(state.seed, state.n, act, carrying, state.hat)
			state.act = nextAct
			state.began = now
			state.length = WaitIdle.length(nextAct, state.seed, state.n)
			act = nextAct
			t = 0
		end
		local s = WaitIdle.shape(act, t, state.length, state.seed, state.ownPhones, carrying)
		if s.prop then
			wantProp(figure, state, act)
		elseif state.prop then
			dropProp(figure, state)
		end
		local k = s.w * figure.sit
		if k <= 0 then
			return
		end
		local pose = figure.pose
		if s.armL then
			pose.armL += (s.armL - pose.armL) * k
		end
		if s.armR then
			pose.armR += (s.armR - pose.armR) * k
		end
		if s.headPitch then
			pose.headPitch += (s.headPitch - pose.headPitch) * k
		end
		if s.headYaw then
			pose.headYaw += (s.headYaw - pose.headYaw) * k
		end
		if s.legL then
			pose.legL += (s.legL - pose.legL) * k
		end
		if s.legR then
			pose.legR += (s.legR - pose.legR) * k
		end
	end
end

return WaitIdle
