--!strict
-- StepsFinishRules: Clip and Brush always finish (switch stepsFinish, issue 3163). Sync's round 3 timing run (PR 3162,
-- docs/playtests/2026-12-15-wash-loop-timing-r3.md) on an iPhone 14 size: the claw close-up stood 1.3 to 1.6 studs
-- from the paw on the wide shot's side, so with the cat turned during the scrub the camera was inside the fur and the
-- claws were below the screen or in the thumbstick corner, where touches are eaten; taps and R2 snipped nothing. And
-- brush strokes stopped counting at 50 to 83%: a stroke counts only on a part still to do, and the parts left (the
-- paws under the tub's rim, the tail behind the cat) could not be reached from the camera, so only the slow backstop
-- (four strokes' worth of brushing for one) moved the bar.
--
-- With the switch on:
--   * The claw close-up frames the claws of every paw still to do at once, from outside the cat (the side its paws
--     reach out to, leaning to the wide shot's side when that is in front), far enough back that they fill at most
--     BAND of the screen's half height and a little above the middle: clear of the thumbstick and the jump button.
--   * A tap within tapRadius of a long claw snips it, and R2 snips the glowing claw (the next one) wherever it is.
--   * Brushing that counts nothing (on a part already done) helps the parts left: one stroke's worth for a stroke
--     when none of them can be reached from the camera, two when one can (the glimmering part still asks for the
--     brush). The server's stroke count and checks are unchanged.
-- Pure, so tests/specs/StepsFinishRules.spec.luau covers it.
local StepsFinishRules = {}

StepsFinishRules.FLAG = "stepsFinish"

-- The claw close-up
StepsFinishRules.FOV = 50 -- vertical degrees the close-up is framed for: the wash scene's; a wider view shows more
StepsFinishRules.BAND = 0.45 -- the claws reach at most this share of the screen's half height (or half width)
StepsFinishRules.MIN_DISTANCE = 1.9 -- studs from the claws to the camera, at least (round 3: 1.3 to 1.6 was in fur)
StepsFinishRules.MAX_DISTANCE = 4.5 -- and at most, so a big cat's claws are still big enough to tap
StepsFinishRules.PITCH = 32 -- degrees the camera looks down on the claws, past the tub's rim
StepsFinishRules.RAISE = 0.15 -- share of the half height the claws sit above the middle, away from the thumbstick
StepsFinishRules.REFRAME = 0.15 -- studs the claws must move (a turn or a shake ending) before the camera follows

-- Taps
StepsFinishRules.TAP_RADIUS = 60 -- pixels, at least (ClawSnipRules.TAP_RADIUS)
StepsFinishRules.TAP_SHARE = 0.16 -- of the screen's short side, when that is more: about 62 px on an iPhone 14

-- The brush
StepsFinishRules.HELP_IN_VIEW = 2 -- strokes' worth of brushing for one, while a part left can be reached
StepsFinishRules.HELP_OUT_OF_VIEW = 1 -- and when none can: every honest stroke counts
StepsFinishRules.REACH_EVERY = 0.4 -- seconds between checks of which parts the camera can reach

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

local function cross(a: Vector3, b: Vector3): Vector3
	return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end

-- The close-up for claw tips at `tips` (world points of the claws still long, on every paw still to do) on a cat whose
-- middle is `body`, with the wide shot's camera at `wide`, on a screen `size` pixels across: where the camera
-- stands and the point it looks at (the caller makes CFrame.lookAt of them). Nil with no tips.
function StepsFinishRules.clawShot(
	tips: { Vector3 },
	body: Vector3,
	wide: Vector3,
	size: Vector2
): (Vector3?, Vector3?)
	if #tips == 0 then
		return nil, nil
	end
	local sum = Vector3.zero
	for _, tip in tips do
		sum += tip
	end
	local mid = sum / #tips
	if not (finite(mid.X) and finite(mid.Y) and finite(mid.Z)) then
		return nil, nil
	end
	local spread = 0
	for _, tip in tips do
		spread = math.max(spread, (tip - mid).Magnitude)
	end
	-- out of the cat: the way its paws reach from its middle, leaning to the wide shot's side when that is in front
	local out = Vector3.new(mid.X - body.X, 0, mid.Z - body.Z)
	local toward = Vector3.new(wide.X - mid.X, 0, wide.Z - mid.Z)
	local dir: Vector3
	if out.Magnitude > 1e-3 then
		dir = out.Unit
		if toward.Magnitude > 1e-3 and dir:Dot(toward.Unit) > 0 then
			dir = (dir + toward.Unit).Unit
		end
	elseif toward.Magnitude > 1e-3 then
		dir = toward.Unit
	else
		dir = Vector3.zAxis
	end
	local aspect = if size.Y > 0 and finite(size.X / size.Y) then size.X / size.Y else 1
	local half = math.tan(math.rad(StepsFinishRules.FOV) / 2) * math.min(1, aspect)
	local distance = math.clamp(
		spread / (StepsFinishRules.BAND * half),
		StepsFinishRules.MIN_DISTANCE,
		StepsFinishRules.MAX_DISTANCE
	)
	local pitch = math.rad(StepsFinishRules.PITCH)
	local eye = mid
		+ dir * (distance * math.cos(pitch))
		+ Vector3.yAxis * (distance * math.sin(pitch))
	-- look a little under the claws, so they sit RAISE above the middle of the screen
	local forward = (mid - eye).Unit
	local up = cross(cross(forward, Vector3.yAxis), forward).Unit
	local look = mid
		- up
			* (distance * math.tan(math.rad(StepsFinishRules.FOV) / 2) * StepsFinishRules.RAISE)
	return eye, look
end

-- Has the close-up's camera moved enough from `was` to `now` to follow it?
function StepsFinishRules.reframe(was: Vector3?, now: Vector3?): boolean
	if was == nil or now == nil then
		return was ~= now
	end
	return (was - now).Magnitude > StepsFinishRules.REFRAME
end

-- Pixels from a long claw that a tap still snips it, on a screen `size` across.
function StepsFinishRules.tapRadius(size: Vector2): number
	local short = math.min(size.X, size.Y)
	if not finite(short) or short <= 0 then
		return StepsFinishRules.TAP_RADIUS
	end
	return math.max(StepsFinishRules.TAP_RADIUS, short * StepsFinishRules.TAP_SHARE)
end

-- Is screen point `at` in the middle band of a screen `size` across: off the edges, out of the bottom-left thumbstick
-- corner and the bottom-right jump corner (each a third of the width and the bottom 40% of the height)?
function StepsFinishRules.inBand(at: Vector2, size: Vector2): boolean
	if size.X <= 0 or size.Y <= 0 then
		return false
	end
	local x, y = at.X / size.X, at.Y / size.Y
	if not (finite(x) and finite(y)) or x < 0.05 or x > 0.95 or y < 0.08 or y > 0.92 then
		return false
	end
	local corner = y > 0.6 and (x < 1 / 3 or x > 2 / 3)
	return not corner
end

-- Strokes' worth of brushing on parts already done for one stroke of help: `reachable` says whether any part left
-- can be reached from the camera.
function StepsFinishRules.help(reachable: boolean): number
	return if reachable then StepsFinishRules.HELP_IN_VIEW else StepsFinishRules.HELP_OUT_OF_VIEW
end

return table.freeze(StepsFinishRules)
