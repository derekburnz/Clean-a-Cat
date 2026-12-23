--!strict
-- SteadyView: the wash camera stays where it rests (switch viewSteady, issue 4011). Derek on dev, 2026-12-22:
-- "sometimes camera slightly moved to side when clicked". Nothing in a wash moves the camera on a click; what he
-- saw is the camera's resting shot being taken again a moment after the click that started a step. From the code:
--   * The claw step. The shake that ends the step before turns the cat back to the front over 0.5 s (ScrubController's
--     TURN_TWEEN), and with shakeQuick the claws open 0.2 s into that turn. The close-up was framed on claws a third
--     of the way round, and about half a second later washFinal's retake saw him stand somewhere new and slid the
--     camera over, under the player's first clicks. Only on a cat who was turned (washSides, foamTurn, turnClean) and
--     who gets the claw step (dirtSteps), so: sometimes.
--   * The way in. The camera glides to the tub's shot before the cat is there, and the shot that fits the cat stands
--     1.5 to 3.5 studs further back and, on a screen narrower than 16:9, up to 1.5 studs to the right (toolTableRight's
--     pan), so the camera moved once more when he sat down, often after it had come to rest.
--   * The wide shot was measured again from the cat as he stood each time it was asked for (foam on him, half turned),
--     so the way back from the claw close-up could rest a little off where the step before left it.
--
-- With the switch on:
--   * The step's first claw close-up waits while he turns, and is taken once he has stood for QUIET looks (frames),
--     WAIT_MOST seconds at most: one ease, to the right shot (waits).
--   * The wide shot of a cat on a spot is measured once and kept for his whole wash, on the same screen size.
--   * With no cat on the spot the view keeps the last cat's shot: the next way in glides to it, and the end of a
--     wash no longer steers to the empty tub's shot before the glide out. The first wash of a session is as before.
--   * A shot taken again that is the same view as the one the camera holds (same) does not move the camera: MOVE
--     studs, TURN degrees.
-- Pure (no CFrame, so tests/specs/SteadyView.spec.luau covers it); read by Spa/WashView and ScrubController's
-- clawFrame and clawFollow.
--
--   SteadyView.same(fromAt, fromLook, toAt, toLook) -> boolean   is the second shot the same view as the first?
--   SteadyView.waits(turning, quiet, waited) -> boolean          does the first claw close-up still wait?
--   SteadyView.newWait() -> Wait                                 the claw step's wait, not waiting
--   SteadyView.look(wait, cat, turning, counted, now) -> boolean one ask for the first close-up: true while it waits
local SteadyView = {}

-- The claw step's wait for its first close-up: the cat it is for (any value that names him), the looks in a row that
-- saw no turn, the clock when it began and the clock of its last ask.
export type Wait = { waiting: boolean, cat: any, quiet: number, since: number, last: number }

SteadyView.FLAG = "viewSteady"

SteadyView.MOVE = 0.15 -- studs between two camera places that still count as one view (StepsFinishRules.REFRAME)
SteadyView.TURN = 0.5 -- degrees between two looks that still count as one view: 1% of the screen's height at fov 50
SteadyView.QUIET = 3 -- looks in a row with no turn running: a turn that waited for another starts a frame after it
SteadyView.WAIT_MOST = 1.5 -- seconds the close-up waits at most: two turns back to back and a little
SteadyView.STALE = 0.5 -- seconds with no ask after which a wait counts as left behind (it is asked every frame)

local function finite(value: Vector3): boolean
	local size = value.Magnitude
	return size == size and size < math.huge
end

-- Two shots, each the camera's place and the way it looks. True when the second is no more than MOVE studs from the
-- first and looks no more than TURN degrees another way. A shot that is not a number is never the same.
function SteadyView.same(
	fromAt: Vector3,
	fromLook: Vector3,
	toAt: Vector3,
	toLook: Vector3
): boolean
	if not (finite(fromAt) and finite(fromLook) and finite(toAt) and finite(toLook)) then
		return false
	end
	if fromLook.Magnitude < 1e-6 or toLook.Magnitude < 1e-6 then
		return false
	end
	if (toAt - fromAt).Magnitude > SteadyView.MOVE then
		return false
	end
	local turn = math.deg(math.acos(math.clamp(fromLook.Unit:Dot(toLook.Unit), -1, 1)))
	return turn <= SteadyView.TURN
end

-- The claw step's first close-up: `turning` is whether the cat turns now, `quiet` how many looks in a row have seen
-- no turn since the last one, and `waited` the seconds since the step asked for the close-up. True while it waits.
function SteadyView.waits(turning: boolean, quiet: number, waited: number): boolean
	if waited ~= waited or waited >= SteadyView.WAIT_MOST then
		return false
	end
	return turning or quiet < SteadyView.QUIET
end

function SteadyView.newWait(): Wait
	return { waiting = false, cat = nil, quiet = 0, since = 0, last = 0 }
end

-- One ask for the claw step's first close-up of `cat` at clock `now`. A wait begins only when he turns at the first
-- ask (a cat who stands is framed at once, as before); while it runs, each `counted` ask (the follow's, one a frame)
-- that sees no turn adds to the quiet looks and any ask that sees one starts them over. A wait left over from
-- another cat, or one not asked about for STALE seconds (its step was dropped), is started afresh. True while the
-- close-up waits; false when it may be taken now.
function SteadyView.look(
	wait: Wait,
	cat: any,
	turning: boolean,
	counted: boolean,
	now: number
): boolean
	local stale = now - wait.last
	if not wait.waiting or wait.cat ~= cat or stale ~= stale or stale > SteadyView.STALE then
		wait.waiting, wait.cat, wait.quiet, wait.since = turning, cat, 0, now
	elseif turning then
		wait.quiet = 0
	elseif counted then
		wait.quiet += 1
	end
	wait.last = now
	if wait.waiting and not SteadyView.waits(turning, wait.quiet, now - wait.since) then
		wait.waiting = false
	end
	return wait.waiting
end

return SteadyView
