--!strict
-- DryPatchRules (switch dryPatches, issue 5186; Derek, 2026-12-29: "make the blow dryer one more interactive so that
-- you have to dry off parts of cat that are wet to increase progress bar faster (if they just shoot same spot make it
-- slow), and then make the fur slightly damp showing and makes so they know where to shoot that still needs dryer (and
-- make the cat turn when doing it)"). Before, a press held anywhere on him filled the bar in a set time.
--
-- With the switch on damp patches lie on his fur (Spa/DryPatches), each on one of his four sides. The dryer dries the
-- patches near where it blows quickly, and the rest of the side in view only slowly, so moving over the wet fur is
-- quick and staying on one spot is slow. Once the side in view is dry he turns to the wettest side left.
--
-- He can always be finished (Derek: "we don't run into bugs like cat still needing some progress but not turned to the
-- side that needs it"):
--   * every patch belongs to a side, and the bar is full exactly when all four sides are dry;
--   * any press that blows dries every patch of the side in view a little, also one the air cannot reach;
--   * a side as good as dry (LEFT) is dry, so no last speck holds him;
--   * the turn is worked out from how he really stands, so a cat left at an angle is put right too (turnTo).
-- A new save's first cats (WashThoroughRules.SHORT_CATS; the server says) keep the dry they had.
-- Pure numbers and points; tests/specs/DryPatchRules.spec.luau covers them.
local DryPatchRules = {}

DryPatchRules.FLAG = "dryPatches"

DryPatchRules.SIDES = 4 -- 1 his front, 2 his right, 3 his back, 4 his left
DryPatchRules.REACH = 1.05 -- studs round the press that the air dries quickly
DryPatchRules.SPOT_SECONDS = 0.28 -- a patch right under the air is dry in this
DryPatchRules.EDGE = 0.35 -- the air's strength at the edge of its reach, as a share of its middle
DryPatchRules.LINGER_SECONDS = 4 -- a patch of the side in view that the air does not reach
DryPatchRules.LEFT = 0.12 -- a side with this share of its damp left is dry

-- The patches: squares of CELL studs or less, side by side over each coat block's faces, a hair off the fur. With gaps
-- between them, or much darker, they read as tiles on him and not as wet fur (look sheet:
-- library/areas/motion-fx/tools/damp_sheet.py, same numbers). Water drops on some of them say "wet" on any coat.
DryPatchRules.CELL = 0.52
DryPatchRules.SMALLEST = 0.24 -- studs: a face narrower than this gets no patch
DryPatchRules.THICK = 0.02
DryPatchRules.MOST = 96 -- on one cat, the biggest blocks first
DryPatchRules.CLEAR = 0.25 -- how see-through a fully damp patch is

DryPatchRules.DROP = 0.1 -- studs across
DryPatchRules.DROP_COLOR = Color3.fromRGB(176, 222, 255)
DryPatchRules.DROP_EVERY = 2 -- one patch in so many has a drop; on weak devices one in twice as many
DryPatchRules.DROP_GONE = 0.5 -- the drop is blown off once its patch is this dry

export type Patch = { side: number, wet: number }

-- The side of him a direction points to, given in his own frame (front -Z, right +X).
function DryPatchRules.sideOf(own: Vector3): number
	if math.abs(own.X) > math.abs(own.Z) then
		return if own.X > 0 then 2 else 4
	end
	return if own.Z > 0 then 3 else 1
end

-- The way `side` faces, in his own frame.
function DryPatchRules.facing(side: number): Vector3
	if side == 2 then
		return Vector3.new(1, 0, 0)
	elseif side == 3 then
		return Vector3.new(0, 0, 1)
	elseif side == 4 then
		return Vector3.new(-1, 0, 0)
	end
	return Vector3.new(0, 0, -1)
end

-- How damp `side` still is, 0 to 1 (0 with no patch on it).
function DryPatchRules.left(patches: { Patch }, side: number): number
	local sum, count = 0, 0
	for _, patch in patches do
		if patch.side == side then
			sum += patch.wet
			count += 1
		end
	end
	return if count > 0 then sum / count else 0
end

-- How much of the bar is full: the share of all the damp that is gone.
function DryPatchRules.fill(patches: { Patch }): number
	if #patches == 0 then
		return 1
	end
	local sum = 0
	for _, patch in patches do
		sum += patch.wet
	end
	return math.clamp(1 - sum / #patches, 0, 1)
end

-- `dt` seconds of air. `gaps[i]` is how far patch i is from the press (math.huge when it faces away from the camera),
-- `side` the side in view. True when that side became dry now.
function DryPatchRules.blow(patches: { Patch }, gaps: { number }, side: number, dt: number): boolean
	if dt ~= dt or dt <= 0 then
		return false
	end
	local before = DryPatchRules.left(patches, side)
	for index, patch in patches do
		local rate = if patch.side == side then 1 / DryPatchRules.LINGER_SECONDS else 0
		local gap = gaps[index]
		if gap and gap < DryPatchRules.REACH then
			local strength = 1 - (1 - DryPatchRules.EDGE) * gap / DryPatchRules.REACH
			rate = math.max(rate, strength / DryPatchRules.SPOT_SECONDS)
		end
		patch.wet = math.max(patch.wet - rate * dt, 0)
	end
	if before <= 0 then
		return false
	end
	if DryPatchRules.left(patches, side) > DryPatchRules.LEFT then
		return false
	end
	for _, patch in patches do
		if patch.side == side then
			patch.wet = 0
		end
	end
	return true
end

-- The side he should show: the one in view while it is damp, else the dampest one left (the nearer turn first), or nil
-- when he is dry all over.
function DryPatchRules.next(patches: { Patch }, inView: number): number?
	if DryPatchRules.left(patches, inView) > 0 then
		return inView
	end
	local best: number? = nil
	local most = 0
	for _, step in { 1, 3, 2 } do -- a quarter either way before the half turn
		local side = (inView - 1 + step) % DryPatchRules.SIDES + 1
		local left = DryPatchRules.left(patches, side)
		if left > most + 0.05 or (best == nil and left > 0) then
			best, most = side, left
		end
	end
	return best
end

-- The color of damp fur: darker and a little cool. Fur too dark to darken gets a wet sheen instead, so it shows on a
-- black cat too.
DryPatchRules.COOL = Color3.fromRGB(92, 122, 158)
DryPatchRules.BLUE = Color3.fromRGB(120, 178, 225) -- on pale fur: only darkened, it looked like grey markings (Studio look)
function DryPatchRules.damp(fur: Color3): Color3
	local light = 0.299 * fur.R + 0.587 * fur.G + 0.114 * fur.B
	if light < 0.3 then
		return fur:Lerp(DryPatchRules.COOL, 0.3)
	end
	local wet = Color3.new(fur.R * 0.74, fur.G * 0.74, fur.B * 0.74):Lerp(DryPatchRules.COOL, 0.14)
	return wet:Lerp(DryPatchRules.BLUE, 0.35 * math.clamp((light - 0.6) / 0.3, 0, 1))
end

return DryPatchRules
