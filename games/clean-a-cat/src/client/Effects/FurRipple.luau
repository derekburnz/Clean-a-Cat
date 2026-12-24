--!strict
-- FurRipple (switch furRipple, issue 4176; Derek, 2026-12-23: "make the blow dry show very gentle ripple in fur when
-- blowing"): while the dryer blows, a slow soft wave of light and shade spreads over the coat pieces near the air
-- stream, outward from the stream's line, and fades when the dryer stops. The cats are built of plain boxes, so the
-- ripple is drawn in the coat's colours alone: no piece moves or changes size (nothing can z-fight, gap or shake the
-- wash camera, which frames the cat's box), and the after-brush fur puffs stay hidden (Derek, 2026-11-24). Each
-- piece's shade is a smooth curve of its distance from the air and the time, one wave about every SECONDS, a few
-- per cent each way, so it never flickers.
--
-- Effects/BrushShine is the only writer of the coat's colours and draws the ripple on top of the wet look; this
-- module holds the rules (pure, tests/specs/FurRipple.spec.luau) and follows the nozzle. Client only and cosmetic;
-- EffectsController starts and stops it on Moments.DryStart and DryStop. Reduced Motion: no ripple at all. Phones
-- (the low tier) write the colours LOW_RATE times a second.
--
--   FurRipple.start(cat, nozzle)                  the ripple follows `nozzle` (the dryer's Air attachment, +Y the air)
--   FurRipple.stop()                              the dryer stopped: the ripple fades out
--   FurRipple.away(point, origin, along) -> number  how far `point` is from the air stream (pure)
--   FurRipple.wave(distance, half, t) -> number   the ripple on a piece, -1 (shade) to 1 (light) (pure)
--   FurRipple.ease(level, target, dt) -> number   the ripple's strength fading in or out (pure)
--   FurRipple.shade(colour, amount) -> Color3     a piece's colour with the ripple on it (pure)
local RunService = game:GetService("RunService")

local FurRipple = {}

FurRipple.FLAG = "furRipple"
-- Sizes are shares of half the cat's longest side, so a kitten and a big cat ripple alike.
FurRipple.REACH = 1.1 -- pieces further than this from the air stream's line stay as they are
FurRipple.WAVE = 0.7 -- from one crest to the next
FurRipple.SECONDS = 1.2 -- a crest passes a piece once in this: slow, well under three changes a second
FurRipple.LIFT = 0.09 -- at a crest's top a piece goes this far toward the warm white
FurRipple.DIP = 0.05 -- in a trough it darkens by this share
FurRipple.COLOR = Color3.fromRGB(255, 252, 240) -- BrushShine's warm white
FurRipple.FADE_IN = 0.35 -- seconds to full strength when the dryer starts
FurRipple.FADE_OUT = 0.4 -- and to nothing when it stops
FurRipple.LOW_RATE = 30 -- colour writes a second on the low tier (phones)

local function number(n: number, fallback: number): number
	return if n == n and math.abs(n) ~= math.huge then n else fallback
end

-- How far `point` is from the air stream: from the line the air runs along (`origin` the nozzle's mouth, `along`
-- the air's way, unit), or from the mouth itself for a point behind it.
function FurRipple.away(point: Vector3, origin: Vector3, along: Vector3): number
	local to = point - origin
	local ahead = to:Dot(along)
	if ahead <= 0 then
		return to.Magnitude
	end
	return (to - along * ahead).Magnitude
end

-- The ripple on a piece `distance` studs from the air stream of a cat `half` studs in half size, `t` seconds on:
-- crests run outward from the air, strongest beside it and gone at REACH.
function FurRipple.wave(distance: number, half: number, t: number): number
	local size = number(half, 0)
	if size <= 0 then
		return 0
	end
	local d = math.max(number(distance, math.huge), 0) / size
	if d >= FurRipple.REACH then
		return 0
	end
	local near = 1 - d / FurRipple.REACH
	local soft = near * near * (3 - 2 * near)
	local turn = number(t, 0) / FurRipple.SECONDS - d / FurRipple.WAVE
	return math.sin(turn * 2 * math.pi) * soft
end

-- The ripple's strength `dt` seconds on, moving from `level` toward `target` (1 while the dryer blows, 0 after).
function FurRipple.ease(level: number, target: number, dt: number): number
	local had = math.clamp(number(level, 0), 0, 1)
	local to = math.clamp(number(target, 0), 0, 1)
	if dt ~= dt or dt <= 0 then
		return had
	end
	local step = math.min(dt, 0.1)
	if to > had then
		return math.min(had + step / FurRipple.FADE_IN, to)
	end
	return math.max(had - step / FurRipple.FADE_OUT, to)
end

-- A piece's colour with the ripple at `amount` (-1 to 1) on it; 0 gives the colour back as it is.
function FurRipple.shade(colour: Color3, amount: number): Color3
	local a = math.clamp(number(amount, 0), -1, 1)
	if a > 0 then
		return colour:Lerp(FurRipple.COLOR, a * FurRipple.LIFT)
	elseif a < 0 then
		local keep = 1 + a * FurRipple.DIP
		return Color3.new(colour.R * keep, colour.G * keep, colour.B * keep)
	end
	return colour
end

local following: RBXScriptConnection? = nil
local rippled: Model? = nil

function FurRipple.stop()
	if following then
		following:Disconnect()
		following = nil
	end
	local cat = rippled
	rippled = nil
	if cat then
		local BrushShine = require(script.Parent:WaitForChild("BrushShine")) :: any
		BrushShine.rippleStop(cat)
	end
end

function FurRipple.start(cat: Model, nozzle: Attachment)
	FurRipple.stop()
	local Effects = require(script.Parent) :: any
	if Effects.reducedMotion() or not cat:IsDescendantOf(workspace) then
		return
	end
	local BrushShine = require(script.Parent:WaitForChild("BrushShine")) :: any
	-- measured once: he shakes his fur out while he dries, and the wave must not breathe with his box
	local _, size = cat:GetBoundingBox()
	local half = math.max(size.X, size.Y, size.Z) / 2
	rippled = cat
	local function follow()
		if nozzle.Parent == nil or cat.Parent == nil then
			FurRipple.stop()
			return
		end
		local air = nozzle.WorldCFrame
		BrushShine.ripple(cat, air.Position, air.UpVector, half)
	end
	follow()
	if rippled == cat then
		following = RunService.Heartbeat:Connect(follow)
	end
end

return FurRipple
