--!strict
-- TurnSureRules: in the scrub the cat surely turns once the player sees no mud on the side in view (switch turnSure,
-- issue 4019; Derek 2026-12-22: "sometimes zero dirt left on front but is on back but doesnt turn"; the same call
-- as 2026-12-21, issue 3788). turnClean looks four times a second already, so the turn was asked for; replays of the
-- scrub on every cat's mud layout found three cases where the old rules (ScrubRules.sideClean and turnToShow) still
-- left him facing fur that looks clean:
--   1. A turn of nothing. turnToShow turns to the middle of the hidden mud. Mud left on both hind paws sits at about
--      70 degrees either side of the front, outside the facing cone, and its middle points straight at the camera:
--      he "turned" by zero degrees every second.
--   2. Mud that counts as in view yet is hard to see: the paw and leg mud at the water line, under the blue water.
--      It held him at the front while plain mud was left on his back.
--   3. A patch rubbed until it is nearly see-through and then left (scrubWear fades it to 80%) still held him.
-- The rules here, read by ScrubController.cleanTurnTick with the switch on:
--   * A patch faces the camera as before (within ScrubRules.FACING_ANGLE of the camera's side or on top, and not
--     out of the sponge's reach). A facing patch holds him, but one that is hard to see (low, or faded) lets him go
--     when plain mud that he has not shown yet is left on another side. A patch rubbed in the last LEFT seconds
--     always holds: he never turns under the sponge.
--   * The turn goes to a patch outside the cone, so it is never a small one: the turn that brings the most mud
--     within SHOW of the camera, plain mud first.
--   * Mud he showed and the player did not rub is "passed": it no longer pulls him off the low mud in front, so he
--     cannot swing between two sides.
--   * Mud left alone stops holding him: IDLE seconds with no mud rubbed, after the first patch came off, and he
--     turns to show the mud on another side, IDLE_TURNS times at most. With no mud on another side he stays: he
--     never turns by himself against the player (Derek 2026-11-23).
--   * POP_AFTER turns in a row for a clean side with no mud rubbed between them mean the mud left cannot be got at
--     from any side: the rest comes off (as ScrubRules.stall does for rubbing that reaches nothing).
-- Pure: ScrubController reads the world and turns the cat; tests/specs/TurnSureRules.spec.luau covers this.
local ScrubRules = require(script.Parent:WaitForChild("ScrubRules"))

local TurnSureRules = {}

TurnSureRules.FLAG = "turnSure"
TurnSureRules.SHOW = math.rad(40) -- a patch this near the camera's side after the turn is one the turn shows
TurnSureRules.LEFT = 1.5 -- seconds after its last rub that a patch still holds him, whatever it looks like
TurnSureRules.WORN = 0.6 -- a patch at least this see-through is hard to see (scrubWear: 0.3 touched, 0.8 nearly off)
TurnSureRules.IDLE = 4 -- seconds with no mud rubbed before he shows the mud on another side
TurnSureRules.IDLE_TURNS = 4 -- such turns in a row at most: once round
TurnSureRules.POP_AFTER = 4 -- turns for a clean side in a row, no mud rubbed: the rest comes off

-- One mud patch still on him, as the controller reads it.
export type Patch = {
	offset: Vector3, -- its position from his pivot
	blocked: boolean, -- (mudSight) a press from the camera cannot reach it
	low: boolean, -- (scrubReach) at the water line: ScrubRules.isLow
	look: number, -- how see-through it is now, 0 to 1
	rubbed: number, -- seconds since the sponge last rubbed it; math.huge when never
	passed: boolean, -- he showed it and turned away with it not rubbed
}

-- What one look sees: for each patch whether it is on the camera's side (`cone`), faces the camera (`facing`: on
-- that side and not blocked), is plain mud on another side not shown yet (`prime`), and holds him; and whether the
-- side in view is clean (mud is left and none of it holds him).
export type View = {
	cone: { boolean },
	facing: { boolean },
	prime: { boolean },
	holds: { boolean },
	anyPrime: boolean,
	clean: boolean,
}

-- The counts ScrubController keeps for one scrub; a rub on mud sets both back to 0 (TurnSureRules.rubbed).
export type State = { misses: number, idles: number }

function TurnSureRules.newState(): State
	return { misses = 0, idles = 0 }
end

function TurnSureRules.rubbed(state: State)
	state.misses, state.idles = 0, 0
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function wrap(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

-- A patch that is hard to see: at the water line, or faded.
function TurnSureRules.hard(patch: Patch): boolean
	return patch.low or patch.look >= TurnSureRules.WORN
end

function TurnSureRules.read(patches: { Patch }, toCamera: Vector3): View
	local view: View =
		{ cone = {}, facing = {}, prime = {}, holds = {}, anyPrime = false, clean = false }
	local camera = flat(toCamera)
	if camera.Magnitude < 1e-6 then
		for index in patches do
			view.cone[index], view.facing[index] = true, true
			view.prime[index], view.holds[index] = false, true
		end
		return view
	end
	local look = camera.Unit
	local edge = math.cos(ScrubRules.FACING_ANGLE)
	for index, patch in patches do
		local offset = flat(patch.offset)
		local size = offset.Magnitude
		local cone = size <= ScrubRules.ON_TOP or offset:Dot(look) >= edge * size
		view.cone[index] = cone
		view.facing[index] = cone and not patch.blocked
		view.prime[index] = not cone and not patch.passed and not TurnSureRules.hard(patch)
		view.anyPrime = view.anyPrime or view.prime[index]
	end
	local held = false
	for index, patch in patches do
		local holds = view.facing[index]
			and (
				patch.rubbed < TurnSureRules.LEFT
				or not TurnSureRules.hard(patch)
				or not view.anyPrime
			)
		view.holds[index] = holds
		held = held or holds
	end
	view.clean = #patches > 0 and not held
	return view
end

-- The turn (radians about the up axis, as CFrame.Angles(0, yaw, 0) turns) that shows the most mud not on the
-- camera's side: to one of those patches, the one whose turn brings the most of them within SHOW of the camera,
-- plain mud not shown yet (`view.prime`) before any other, then the smaller turn. Nil when no mud is left on another
-- side. Never less than a turn out of the facing cone, so it always shows another side.
function TurnSureRules.turnFor(patches: { Patch }, toCamera: Vector3, view: View): number?
	local camera = flat(toCamera)
	if camera.Magnitude < 1e-6 then
		return nil
	end
	local cameraAngle = math.atan2(camera.Z, camera.X)
	local weight = #patches + 1
	local best: number? = nil
	local bestScore = -1
	for index, patch in patches do
		if not view.cone[index] and (view.prime[index] or not view.anyPrime) then
			-- CFrame.Angles(0, yaw, 0) moves a direction at angle atan2(z, x) to that angle minus yaw.
			local yaw = wrap(math.atan2(patch.offset.Z, patch.offset.X) - cameraAngle)
			local score = 0
			for other, patchOther in patches do
				if not view.cone[other] then
					local at = math.atan2(patchOther.offset.Z, patchOther.offset.X) - yaw
					if math.abs(wrap(at - cameraAngle)) <= TurnSureRules.SHOW + 1e-6 then
						score += if view.prime[other] then weight else 1
					end
				end
			end
			if
				score > bestScore
				or (score == bestScore and best ~= nil and math.abs(yaw) < math.abs(best) - 1e-6)
			then
				best, bestScore = yaw, score
			end
		end
	end
	return best
end

-- One look, ScrubRules.CLEAN_EVERY apart and CLEAN_GAP after his last turn: what he does now. "turn" with the yaw,
-- "pop" (the rest of the mud comes off), or nil to stay. `sinceWork` is the seconds since mud was last rubbed or he
-- last turned, whichever is later; `started` is true once a patch has come off in this scrub (a first time player
-- reading the tip is never turned away from). Counts the turn in `state`. A clean side with all the mud left on
-- the camera's side out of reach turns a quarter, for another view.
function TurnSureRules.look(
	patches: { Patch },
	toCamera: Vector3,
	state: State,
	sinceWork: number,
	started: boolean
): (string?, number?, View)
	local view = TurnSureRules.read(patches, toCamera)
	if #patches == 0 then
		return nil, nil, view
	end
	if view.clean then
		if state.misses >= TurnSureRules.POP_AFTER then
			state.misses = 0
			return "pop", nil, view
		end
		state.misses += 1
		return "turn",
			TurnSureRules.turnFor(patches, toCamera, view) or ScrubRules.QUARTER_TURN,
			view
	end
	if
		started
		and sinceWork == sinceWork
		and sinceWork >= TurnSureRules.IDLE
		and state.idles < TurnSureRules.IDLE_TURNS
	then
		local yaw = TurnSureRules.turnFor(patches, toCamera, view)
		if yaw ~= nil then
			state.idles += 1
			return "turn", yaw, view
		end
	end
	return nil, nil, view
end

-- Whether a patch on the camera's side (`cone`) is passed when he turns away now: it was not rubbed in this view
-- (`rubbed` seconds since its last rub, `sinceTurn` since he last turned).
function TurnSureRules.passes(cone: boolean, rubbed: number, sinceTurn: number): boolean
	return cone and rubbed >= sinceTurn
end

return table.freeze(TurnSureRules)
