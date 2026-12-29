--!strict
-- ScrubRules: the pure rules of scrubbing mud off a cat (which pieces are mud, how much rubbing clears one, when
-- the rest pops off). No Roblox calls, so specs cover it; ScrubController does the world and input on top.
-- Numbers are draft tuning from the first session plan: first scrub about 8 seconds on a phone.

local ScrubRules = {}

-- Tuning (draft). Change here only; the specs read these too.
ScrubRules.MAX_PATCHES = 20 -- the design's range is 12 to 20; cheap phones cap at 20 (blobs past it are removed)
ScrubRules.SPONGE_RADIUS = 0.9 -- studs around the touch point that the sponge reaches
ScrubRules.RUB_TO_CLEAR = 1.2 -- studs of sponge travel over a patch to clear it
-- With the scrubFeel switch on: a patch takes about two passes of the sponge, so a first scrub is a few strokes
-- back and forth rather than one swipe (one short drag cleared 14 of 20 patches at RUB_TO_CLEAR, issue #149).
ScrubRules.RUB_TO_CLEAR_PACED = 3.6
ScrubRules.REVEAL_FRACTION = 0.8 -- at this share cleared, the rest pops off
-- (switch scrubGrit, issue 2600; Derek 2026-12-09: "don't make the dirt instantly clear so easily it kinda ruins the
-- part of clearing it off being the game") Mud takes real scrubbing: each patch needs GRIT_RUB times the rubbing it
-- needed (2 studs becomes 3.5, the starter's 2.6 becomes 4.55: about three passes a patch, each pass fading it), and
-- the rest pops off only at GRIT_REVEAL cleared (19 of 20 patches, not 16). A scrub goes from about 4.5 s to about
-- 8 s, well inside the 3 star time (HeartRules.GRADE_STEP_SECONDS).
ScrubRules.GRIT_FLAG = "scrubGrit"
ScrubRules.GRIT_RUB = 1.75
ScrubRules.GRIT_REVEAL = 0.95
ScrubRules.MAX_RUB_PER_STEP = 1.5 -- studs counted from one input step at most, so a teleporting pointer is not a free clear

-- (switch scrubReach, issue 1606; Sync-Agent's run on dev, 2026-12-03: "the last 40 percent of the scrub is mud on
-- the back paws at the water line. It is hard to see and takes many passes") The mud on a sitting cat's paws sits
-- about a quarter stud from his base, and the tub's water comes that high, so the sponge on the leg just over the
-- water was out of the patch's reach; a level 1 cat has four of its five patches there. With the switch on a patch
-- lower than LOW_BAND over the cat's base is also reached from LOW_BAND over it (reachPoint), the water goes
-- see-through while such a patch is left, the next step's bar opens empty when a held press goes on into it, and in
-- the close-up a press that starts beside the cat scrubs once it slides onto him.
ScrubRules.REACH_FLAG = "scrubReach"
ScrubRules.LOW_BAND = 0.75 -- studs over the cat's base (his pivot); the water stands about 0.27 over it
-- (scrubReach) The most the step that slides the sponge onto the cat counts, in studs: the sponge's own plain reach,
-- so a pointer that jumps onto him from far away is not a free clear (a patch takes two or more).
ScrubRules.ENTRY_RUB = 0.9

export type State = {
	rub: { number },
	cleared: { boolean },
	clearedCount: number,
	total: number,
	revealed: boolean,
	reveal: number?, -- (scrubGrit) the share cleared at which the rest pops off; REVEAL_FRACTION when nil
}

-- The number at the end of a dirt piece's name: `pieceNumber("CleanACat_Cat_Smudge_Dirty_Mud07", "Mud")` is 7. Nil for
-- any other name, so a part that only contains the word (such as "MuddyPaw") is never taken for a piece.
function ScrubRules.pieceNumber(name: string, kind: string): number?
	local digits = string.match(name, "_" .. kind .. "(%d+)$")
	return if digits then tonumber(digits) else nil
end

-- `reveal` (scrubGrit) is the share cleared at which the rest pops off, REVEAL_FRACTION when nil.
function ScrubRules.newState(total: number, reveal: number?): State
	local n = math.clamp(math.floor(total), 1, ScrubRules.MAX_PATCHES)
	local rub = table.create(n, 0)
	local cleared = table.create(n, false)
	local share = if type(reveal) == "number" and reveal == reveal
		then math.clamp(reveal, 0.5, 1)
		else nil
	return {
		rub = rub,
		cleared = cleared,
		clearedCount = 0,
		total = n,
		revealed = false,
		reveal = share,
	}
end

-- The patches to clear before the rest pops off.
local function revealAt(state: State): number
	return math.ceil(state.total * (state.reveal or ScrubRules.REVEAL_FRACTION))
end

-- (scrubGrit) The rubbing a patch needs: `toClear` times GRIT_RUB with the switch on.
function ScrubRules.grit(toClear: number, on: boolean): number
	return if on then toClear * ScrubRules.GRIT_RUB else toClear
end

-- Rub patch `index` by `amount` studs of sponge travel. Returns true only on the step that clears it.
-- `toClear` is the travel a patch needs (RUB_TO_CLEAR when nil). Ignores bad input (unknown index, NaN,
-- negative) and does nothing once the cat is revealed.
function ScrubRules.rub(state: State, index: number, amount: number, toClear: number?): boolean
	if state.revealed or state.cleared[index] == nil or state.cleared[index] then
		return false
	end
	if amount ~= amount or amount <= 0 then
		return false
	end
	local step = math.min(amount, ScrubRules.MAX_RUB_PER_STEP)
	state.rub[index] += step
	if state.rub[index] >= (toClear or ScrubRules.RUB_TO_CLEAR) then
		state.cleared[index] = true
		state.clearedCount += 1
		return true
	end
	return false
end

-- (washThorough, issue 5160) Patch `index` comes off by itself. True when it was still on.
function ScrubRules.clear(state: State, index: number): boolean
	if state.revealed or state.cleared[index] ~= false then
		return false
	end
	state.cleared[index] = true
	state.clearedCount += 1
	return true
end

-- True once enough patches are cleared for the rest to pop off.
function ScrubRules.shouldReveal(state: State): boolean
	return not state.revealed and state.clearedCount >= revealAt(state)
end

-- Marks the cat revealed and returns the indexes of the patches still left, which pop off together.
function ScrubRules.reveal(state: State): { number }
	local rest = {}
	for index, done in state.cleared do
		if not done then
			table.insert(rest, index)
			state.cleared[index] = true
		end
	end
	state.clearedCount = state.total
	state.revealed = true
	return rest
end

-- (scrubReach) True for a patch whose middle is lower than LOW_BAND over the cat's base at height `baseY`.
function ScrubRules.isLow(position: Vector3, baseY: number): boolean
	return position.Y < baseY + ScrubRules.LOW_BAND
end

-- (scrubReach) Where the sponge also reaches a patch from: a low patch straight up at LOW_BAND over the base, any
-- other patch where it is.
function ScrubRules.reachPoint(position: Vector3, baseY: number): Vector3
	return if ScrubRules.isLow(position, baseY)
		then Vector3.new(position.X, baseY + ScrubRules.LOW_BAND, position.Z)
		else position
end

-- (scrubReach) Whether the sponge at `point` with reach `radius` gets to a patch at `position`: within reach of the
-- patch itself, or of its reachPoint.
function ScrubRules.reaches(
	position: Vector3,
	point: Vector3,
	radius: number,
	baseY: number
): boolean
	return (position - point).Magnitude <= radius
		or (ScrubRules.reachPoint(position, baseY) - point).Magnitude <= radius
end

-- (scrubReach) The rub counted for the step that brings the sponge onto the cat, having come `distance` studs across
-- the screen at his depth: that distance, at most ENTRY_RUB, and nothing for a bad number.
function ScrubRules.entryRub(distance: number): number
	if distance ~= distance or distance <= 0 then
		return 0
	end
	return math.min(distance, ScrubRules.ENTRY_RUB)
end

function ScrubRules.patchesLeft(state: State): number
	return state.total - state.clearedCount
end

-- Patches still to clear before the rest pops off.
function ScrubRules.patchesNeeded(state: State): number
	if state.revealed then
		return 0
	end
	return math.max(0, revealAt(state) - state.clearedCount)
end

-- How far to turn the cat (radians about the up axis, as CFrame.Angles(0, yaw, 0) turns) so the middle of the mud
-- still on it faces the camera, or nil when enough of it faces the camera already. `offsets` are the remaining
-- patches' positions minus the cat's centre; `toCamera` points from the cat's centre to the camera. Heights are
-- ignored. A patch faces the camera when it sits within FACING_ANGLE of the camera's side, or on top of the cat
-- (within ON_TOP of its middle, seen from the camera above). The turn brings round the middle of the patches that do
-- not face it, so each turn shows mud that was hidden; a cat whose mud sits on both flanks turns to one, then the
-- other. Sync-Agent's run on 4ae0e33: with "the camera's half" as facing, Suds's flank patches counted as facing, so
-- he never turned, yet the close-up's fixed camera could only reach them through his head and body.
ScrubRules.FACING_ANGLE = math.rad(55)
ScrubRules.ON_TOP = 0.2 -- studs from the middle, seen from above

-- (mudSight, issue 1828) `blocked[i]` true: patch i cannot be reached from the camera whatever its angle (the
-- cat's own head or body is in the way), so it never counts as facing. When blocked mud would leave him as he is
-- (it sits over his middle, or already on the camera's side) he turns half way or a quarter, to give another view.
function ScrubRules.turnToShow(
	offsets: { Vector3 },
	toCamera: Vector3,
	needed: number,
	blocked: { boolean }?
): number?
	local camera = Vector3.new(toCamera.X, 0, toCamera.Z)
	if needed <= 0 or #offsets == 0 or camera.Magnitude < 1e-6 then
		return nil
	end
	local look = camera.Unit
	local cone = math.cos(ScrubRules.FACING_ANGLE)
	local facing = 0
	local sum = Vector3.zero
	local anyBlocked = false
	for index, offset in offsets do
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local size = flat.Magnitude
		local hidden = blocked ~= nil and blocked[index] == true
		if not hidden and (size <= ScrubRules.ON_TOP or flat:Dot(look) >= cone * size) then
			facing += 1
		else
			sum += flat
			anyBlocked = anyBlocked or hidden
		end
	end
	if facing >= math.min(needed, #offsets) then
		return nil
	end
	if sum.Magnitude < 1e-6 then
		return if anyBlocked then math.pi else nil
	end
	-- CFrame.Angles(0, yaw, 0) moves a direction at angle atan2(z, x) to that angle minus yaw.
	local yaw = math.atan2(sum.Z, sum.X) - math.atan2(camera.Z, camera.X)
	yaw = (yaw + math.pi) % (2 * math.pi) - math.pi
	if anyBlocked and math.abs(yaw) < ScrubRules.SIGHT_MIN_TURN then
		return ScrubRules.QUARTER_TURN
	end
	return yaw
end

-- (mudTurnNow, issue 1265) Whether the side the player sees is fully clean while mud is left round the back: some
-- of `offsets` (the mud patches still on him, as positions from his pivot) remain and none of them faces `toCamera`
-- (from his pivot to the camera) by turnToShow's own facing test. A patch on top counts as seen from every side.
-- (mudSight) `blocked[i]` true: patch i cannot be reached from the camera, so it is not on the side the player sees.
function ScrubRules.sideClean(
	offsets: { Vector3 },
	toCamera: Vector3,
	blocked: { boolean }?
): boolean
	local camera = Vector3.new(toCamera.X, 0, toCamera.Z)
	if #offsets == 0 or camera.Magnitude < 1e-6 then
		return false
	end
	local look = camera.Unit
	local cone = math.cos(ScrubRules.FACING_ANGLE)
	for index, offset in offsets do
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local size = flat.Magnitude
		local hidden = blocked ~= nil and blocked[index] == true
		if not hidden and (size <= ScrubRules.ON_TOP or flat:Dot(look) >= cone * size) then
			return false
		end
	end
	return true
end

-- (switch scrubWear, issue 1691; Sync-Agent's run on dev 577d805b: "a patch never shrinks part way. It stays full
-- until enough rubbing builds up, then clears all at once. To a player, the first two slides look like failures")
-- A patch takes about two passes of the sponge. With the switch on it fades as it is rubbed, so every pass shows.
-- (Sync-Agent's run on dev 448b0bc: after one slide a patch stood at 0.18 see-through, and "on dark fur the patch is
-- only a little lighter, so a player may not notice it") The first touch now takes a patch to WEAR_FIRST at once, it
-- fades on to WEAR_SEE_THROUGH, and it shrinks to WEAR_SMALL of its size on the way, which shows on any fur.
ScrubRules.WEAR_FLAG = "scrubWear"
ScrubRules.WEAR_FIRST = 0.3 -- a patch the sponge has only just touched is this see-through
ScrubRules.WEAR_SEE_THROUGH = 0.8 -- a patch one rub from clear is this see-through; cleared, it fades out fully
ScrubRules.WEAR_SMALL = 0.7 -- and this share of its full size
ScrubRules.WEAR_SIZE_ATTRIBUTE = "ScrubWearSize" -- a rubbed mud part keeps its full Size here (a Vector3)

-- The share of its rubbing patch `index` has had, over 0 up to 1, or nil for a patch that is untouched, cleared or
-- unknown, or when the travel it needs is not a good number.
local function wearShare(state: State, index: number, toClear: number?): number?
	local rubbed = state.rub[index]
	if rubbed == nil or state.cleared[index] or rubbed ~= rubbed or rubbed <= 0 then
		return nil
	end
	local need = toClear or ScrubRules.RUB_TO_CLEAR
	if need ~= need or need <= 0 then
		return nil
	end
	return math.clamp(rubbed / need, 0, 1)
end

-- How see-through patch `index` looks for the rubbing it has had: 0 untouched, WEAR_FIRST at the first touch, up to
-- WEAR_SEE_THROUGH just before it clears. `toClear` is the travel a patch needs (RUB_TO_CLEAR when nil). 0 for an
-- unknown or cleared patch.
function ScrubRules.wear(state: State, index: number, toClear: number?): number
	local share = wearShare(state, index, toClear)
	if share == nil then
		return 0
	end
	return ScrubRules.WEAR_FIRST + share * (ScrubRules.WEAR_SEE_THROUGH - ScrubRules.WEAR_FIRST)
end

-- How big patch `index` looks for the rubbing it has had, as a share of its full size: 1 untouched, down to
-- WEAR_SMALL just before it clears. 1 for an unknown or cleared patch.
function ScrubRules.wearSize(state: State, index: number, toClear: number?): number
	local share = wearShare(state, index, toClear)
	if share == nil then
		return 1
	end
	return 1 - share * (1 - ScrubRules.WEAR_SMALL)
end

-- (switch turnWait, issue 1691; the same run: "the cat swung round 180 degrees after slides 1 and 2", taking the
-- patches being rubbed round the back) Whether the player is part way through mud they can see: some patch that
-- faces the camera (turnToShow's own test) has been rubbed and is not clear. `offsets` are the remaining patches'
-- positions from the cat's centre and `started[i]` says whether patch i has been rubbed at all. While this is true
-- the cat does not turn when the finger lifts. He still turns the moment the side in view is clean (mudTurnNow), and
-- on a lift when nothing in view has been started, so mud that cannot be reached from here never holds him.
ScrubRules.TURN_WAIT_FLAG = "turnWait"

-- (mudSight) `blocked[i]` true: patch i cannot be reached from the camera, so it is not mud the player can see.
function ScrubRules.workingOn(
	offsets: { Vector3 },
	started: { boolean },
	toCamera: Vector3,
	blocked: { boolean }?
): boolean
	local camera = Vector3.new(toCamera.X, 0, toCamera.Z)
	if camera.Magnitude < 1e-6 then
		return false
	end
	local look = camera.Unit
	local cone = math.cos(ScrubRules.FACING_ANGLE)
	for index, offset in offsets do
		if started[index] == true and not (blocked ~= nil and blocked[index] == true) then
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local size = flat.Magnitude
			if size <= ScrubRules.ON_TOP or flat:Dot(look) >= cone * size then
				return true
			end
		end
	end
	return false
end

-- (switch mudSight, issue 1828; Sync-Agent's runs on dev 2ff5cce: three washes stopped at 77 to 85 percent with
-- "the last mud on the far side, out of reach", the cat not turning "for over 20 s") Whether mud faces the camera
-- was a matter of its angle round the cat's pivot alone, and a patch over his middle counted as seen from every
-- side. A patch on the back of a sitting cat's head is such a patch, yet his head hides it; once touched through
-- the sponge's reach it held him still for good (workingOn), and with washMeter the scrub ends only at 100 percent.
-- With the switch on:
-- 1. ScrubController casts a ray from the camera to each patch left. The patch is in sight when the ray hits the
--    patch itself, or the cat within SIGHT_SHARE of the sponge's reach of it (canSee); a patch out of sight is
--    `blocked` in turnToShow, sideClean and workingOn above. Two turns made for mud are SIGHT_GAP apart at least.
-- 2. A backstop that cannot stick (stall): rubbing on the cat that reaches no mud adds up, and every STALL_STUDS of
--    it with no patch cleared he turns a quarter, when no mud is in sight; after STALL_POPS of those the rest of the
--    mud comes off by itself. Clearing a patch starts the count again.
ScrubRules.SIGHT_FLAG = "mudSight"
ScrubRules.SIGHT_SHARE = 0.85 -- of the sponge's reach: a patch only just in reach is not one to wait on
ScrubRules.SIGHT_EVERY = 0.25 -- seconds between two looks (a ray for each patch left)
ScrubRules.SIGHT_GAP = 2 -- seconds between two turns made for mud
ScrubRules.SIGHT_MIN_TURN = math.rad(30) -- a smaller turn for blocked mud shows nothing new
ScrubRules.QUARTER_TURN = math.pi / 2
ScrubRules.STALL_STUDS = 4 -- studs of rubbing that reaches no mud, about half a scrub's worth
ScrubRules.STALL_POPS = 3 -- that many stalls in a row and the rest comes off

-- (switch turnClean, issue 3788; Derek 2026-12-21: "cat not always turning even tho done all dirt on front side") The
-- turn for a clean side (mudTurnNow) was tried only on a pointer move, and both it and the lift's turn were refused
-- within SIGHT_GAP of the last turn and never tried again. A front cleared fast after a turn, then a lift or a still
-- finger, left him facing clean fur. With the switch on ScrubController looks every CLEAN_EVERY, finger down or not,
-- and turns once the side in view is clean (sideClean), CLEAN_GAP after his last turn.
-- (switch turnSure, issue 4019) The look itself still missed cases (a turn of nothing, mud at the water line or
-- faded holding him at the front): with that switch on the look's rules are TurnSureRules.
ScrubRules.CLEAN_FLAG = "turnClean"
ScrubRules.CLEAN_EVERY = 0.25 -- seconds between two looks
ScrubRules.CLEAN_GAP = 1 -- seconds after his last turn (the turn itself takes 0.5)

-- Whether the clean side look may run at `now`: CLEAN_EVERY since the last look (`lookedAt`) and CLEAN_GAP since his
-- last turn (`turnAt`). Pure.
function ScrubRules.cleanTurnDue(now: number, lookedAt: number, turnAt: number): boolean
	return now - lookedAt >= ScrubRules.CLEAN_EVERY and now - turnAt >= ScrubRules.CLEAN_GAP
end

-- Whether a press on the patch at `position` could rub it: the ray from the camera to it hit the patch itself
-- (`onPatch`), or hit the cat at `hit` within SIGHT_SHARE of `radius` of it (scrubReach's low band counts when
-- `baseY` is given). A ray that hit nothing is no proof either way, so the patch stays in sight.
function ScrubRules.canSee(
	position: Vector3,
	hit: Vector3?,
	onPatch: boolean,
	radius: number,
	baseY: number?
): boolean
	if onPatch or hit == nil then
		return true
	end
	local reach = radius * ScrubRules.SIGHT_SHARE
	if baseY ~= nil then
		return ScrubRules.reaches(position, hit, reach, baseY)
	end
	return (position - hit).Magnitude <= reach
end

export type Stall = { studs: number, count: number }

function ScrubRules.newStall(): Stall
	return { studs = 0, count = 0 }
end

-- One pointer step on the cat for the backstop: `travel` studs, `reached` any mud, `cleared` a patch. Returns
-- "turn" when he should turn a quarter (only acted on when no mud is in sight), "pop" when the rest of the mud
-- should come off, else nil.
function ScrubRules.stall(state: Stall, travel: number, reached: boolean, cleared: boolean): string?
	if cleared then
		state.studs, state.count = 0, 0
		return nil
	end
	if reached or travel ~= travel or travel <= 0 then
		return nil
	end
	state.studs += math.min(travel, ScrubRules.MAX_RUB_PER_STEP)
	if state.studs < ScrubRules.STALL_STUDS then
		return nil
	end
	state.studs = 0
	state.count += 1
	if state.count >= ScrubRules.STALL_POPS then
		state.count = 0
		return "pop"
	end
	return "turn"
end

return table.freeze(ScrubRules)
