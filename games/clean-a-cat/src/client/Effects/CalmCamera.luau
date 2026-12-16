--!strict
-- CalmCamera: the wash camera stays calm (switch calmCamera, issue 3181). Derek, 2026-12-15: "the fun part of the
-- game is meant to be the most polished frictionless experience". Sync's round 4 timing run
-- (docs/playtests/2026-12-15-wash-loop-timing-r4.md) on an iPhone 14 size saw the first wash of a new save whip the
-- view about 137 degrees in 0.38 s with a 7 degree snap at the end ("a quick whip for a brand new child. About 0.7 s
-- would feel calm"), and the claw step's close-up look down into the water with the claws at the top of the screen
-- under the progress bar.
--
-- With the switch on:
--   * A glide into or out of the wash view takes as long as its turn asks: secondsFor(degrees), SPEED degrees a
--     second on average, never under SECONDS_MIN (a small turn keeps the glide's 0.35 s) nor over SECONDS_MAX. The
--     first wash's 137 degrees takes about 0.69 s, 150 degrees 0.75 s. A swing round the cat (washGlideAll) is timed
--     on how far its view really turns along the way (travel), which can be more than the angle between its two ends.
--     The ease is the camera's own soft start and stop (Effects/WashCamera.ease).
--   * No snap at the end. The snap was the shot being framed again on the cat once he sat in the tub: the glide heads
--     for the tub's shot before he is there, and the shot that fits his own size and facing stands a little way off,
--     so the camera cut to it in one frame (the wash screen's moves between shots are cuts). Now a shot framed again
--     on the same spot is steered to: the glide's end eases over to the new shot (STEER_SECONDS) while the camera
--     keeps moving, or eases there from rest when it had arrived. Only when the two shots are near each other
--     (steers); a move to another station is as before.
--   * The claw close-up (stepsFinish's shot, Shared.StepsFinishRules.clawShot) is taken from a little higher, PITCH
--     degrees down in place of 32, and looks straight at the claws, so they sit in the middle of the screen (RAISE 0
--     in place of 0.15 above it, which on a phone was just under the progress bar): closeUp. Without stepsFinish the
--     old one-paw close-up is unchanged.
-- Reduced Motion still cuts every move. Pure (no CFrame, so tests/specs/CalmCamera.spec.luau covers it); read by
-- Spa/WashView and Effects/WashCamera. Needs washGlide for the timing (and washGlideAll for the swing).
--
--   CalmCamera.secondsFor(degrees) -> number          how long a move that turns the view `degrees` takes
--   CalmCamera.travel(look, steps?) -> number         degrees the view turns along a path: look(k) is the way the
--                                                     camera looks `k` (0 to 1) of the way
--   CalmCamera.steers(at, look, toAt, toLook) -> boolean   is a shot at `toAt` looking `toLook` near enough to the
--                                                     one at `at` looking `look` to steer to
--   CalmCamera.closeUp(eye, forward, up, clawHeight) -> (Vector3?, Vector3?)   the calm claw close-up for
--                                                     stepsFinish's (camera at `eye`, looking `forward`, its top
--                                                     `up`), with the claws `clawHeight` up in the world: where the
--                                                     camera stands and the point it looks at; nil when the shot is
--                                                     not one it can read (the caller keeps the shot it has)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StepsFinishRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StepsFinishRules"))

local CalmCamera = {}

CalmCamera.FLAG = "calmCamera"
CalmCamera.SPEED = 200 -- degrees a second, a turn's average (Sync: 137 degrees in about 0.7 s would feel calm)
CalmCamera.SECONDS_MIN = 0.35 -- the glide's own length (WashGlide.SECONDS): a small turn is not slowed
CalmCamera.SECONDS_MAX = 0.9 -- a half turn
CalmCamera.TRAVEL_STEPS = 24 -- samples of a path when adding up how far the view turns

CalmCamera.STEER_SECONDS = 0.35 -- the ease of a glide's end over to a shot framed again
CalmCamera.STEER_TURN = 45 -- degrees between the two shots' views, at most
CalmCamera.STEER_REACH = 6 -- studs between the two shots, at most (they stand in one wash room)

CalmCamera.PITCH = 40 -- degrees the claw close-up looks down (stepsFinish: 32, into the water)
CalmCamera.RAISE = 0 -- share of the half height the claws sit above the middle (stepsFinish: 0.15)
CalmCamera.MIN_DISTANCE = 1 -- studs: a close-up read as nearer or further than this is left as it is
CalmCamera.MAX_DISTANCE = 8

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

local function between(a: Vector3, b: Vector3): number
	local la, lb = a.Magnitude, b.Magnitude
	if not (finite(la) and finite(lb)) or la < 1e-6 or lb < 1e-6 then
		return 0
	end
	local cos = math.clamp(a:Dot(b) / (la * lb), -1, 1)
	return if cos == cos then math.deg(math.acos(cos)) else 0
end

function CalmCamera.secondsFor(degrees: number): number
	local turn = if finite(degrees) then math.abs(degrees) else 0
	return math.clamp(turn / CalmCamera.SPEED, CalmCamera.SECONDS_MIN, CalmCamera.SECONDS_MAX)
end

function CalmCamera.travel(look: (k: number) -> Vector3, steps: number?): number
	local n = math.max(1, math.floor(steps or CalmCamera.TRAVEL_STEPS))
	local total = 0
	local last = look(0)
	for i = 1, n do
		local now = look(i / n)
		total += between(last, now)
		last = now
	end
	return total
end

function CalmCamera.steers(at: Vector3, look: Vector3, toAt: Vector3, toLook: Vector3): boolean
	local reach = (toAt - at).Magnitude
	if not finite(reach) or reach > CalmCamera.STEER_REACH then
		return false
	end
	if look.Magnitude < 1e-6 or toLook.Magnitude < 1e-6 then
		return false
	end
	return between(look, toLook) <= CalmCamera.STEER_TURN
end

function CalmCamera.closeUp(
	eye: Vector3,
	forward: Vector3,
	up: Vector3,
	clawHeight: number
): (Vector3?, Vector3?)
	if forward.Magnitude < 1e-6 or up.Magnitude < 1e-6 or not finite(clawHeight) then
		return nil, nil
	end
	local half = math.tan(math.rad(StepsFinishRules.FOV) / 2)
	-- stepsFinish looks a little under the claws, so the way to them is its view tipped up by that much
	local tip = math.atan(half * StepsFinishRules.RAISE)
	local toClaws = (forward.Unit * math.cos(tip) + up.Unit * math.sin(tip)).Unit
	if not finite(toClaws.Y) or toClaws.Y > -0.1 then
		return nil, nil -- not looking down on them: not a shot this can read
	end
	-- the claws of a cat in the tub are all about one height, so that height says how far along the view they are
	local distance = (eye.Y - clawHeight) / -toClaws.Y
	if
		not finite(distance)
		or distance < CalmCamera.MIN_DISTANCE
		or distance > CalmCamera.MAX_DISTANCE
	then
		return nil, nil
	end
	local claws = eye + toClaws * distance
	local flat = Vector3.new(eye.X - claws.X, 0, eye.Z - claws.Z)
	if flat.Magnitude < 1e-3 then
		return nil, nil
	end
	-- the same side and the same distance, from a little higher
	local pitch = math.rad(CalmCamera.PITCH)
	local stand = claws
		+ flat.Unit * (distance * math.cos(pitch))
		+ Vector3.new(0, distance * math.sin(pitch), 0)
	-- the camera's top there: straight up, tipped back along the way it looks down
	local top = flat.Unit * -math.sin(pitch) + Vector3.new(0, math.cos(pitch), 0)
	return stand, claws - top * (distance * half * CalmCamera.RAISE)
end

return CalmCamera
