--!strict
-- StaffCarry: a helper carries a customer's cat lying in their arms, the way the player carries Suds (issue 1138,
-- Derek 2026-11-27: "make sure helpers have the proper holding animation with customers cats loafing the and not
-- hovering in between hands"). Client only and cosmetic, like every Effect.
--
-- Gameplay's HelperFetchController walks the helper and makes the held copy (a CleanACat_Cat_<Kind>_Dirty_Loaf on the
-- fetch, _Loaf on the walk back, under the switch loafCarry; a sitting body when a kind has no loaf). Each frame it
-- calls StaffCarry.place, which lays the cat across the forearms as CustomerMotion holds them (StaffPose.carry), on
-- the arms' top surface where the cat lies, so nothing floats and nothing sinks into the arms. A loaf lies across the
-- arms with its back to the chest and its head end at the helper's left, as Carry's loaf does for the player (R6 too,
-- the staff arms are straight blocks like R6's); a sitting cat sits on them facing out.
--
-- API
--   StaffCarry.place(staff, cat, loaf) -> boolean   puts `cat` in `staff`'s arms; false (nothing moved) when the staff
--                                                    has no rig with hands here, so the caller keeps its own spot
--   StaffCarry.spot(arms, chestDepth, catSize, loaf) -> Vector3   where the middle of the cat's base goes, in the
--                                                    Body part's upright frame (pure, for the specs)
--   StaffCarry.release(cat)   shows a copy place hid, for a caller that stops placing it
--   StaffCarry.clear(at, arms, catSize, loaf, head) -> (Vector3, boolean)   (switch staffClear) `at` moved out along
--                                                    the arms until the cat is clear of the head box `head`, and
--                                                    whether it is (false: none clear, place hides it) (pure)
--
-- (switch staffClear, issue 1322) Sync's sweep: a fetched loaf rode inside Jo's head and hair on 43% of carry frames,
-- its back pressed to the chest right under the chin. With the switch on the loaf goes out along the arms (and so
-- lower, the arms slope down) until its back is HEAD_GAP in front of the head's front, or its top is under the chin;
-- at most CLEAR_PAST past the hands. The head box is the staff's Head Model with its hair, measured each frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CustomerMotion = require(script.Parent:WaitForChild("CustomerMotion"))

local StaffCarry = {}

local function clearOn(): boolean
	local ok, on = pcall(function()
		local LiveFlags =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
		return LiveFlags.isOn(StaffCarry.CLEAR_FLAG)
	end)
	return ok and on == true
end

StaffCarry.ARM_HALF = 0.22 -- studs from an arm's middle line to its top surface (the staff's 0.42 to 0.47 arm blocks)
StaffCarry.GAP = 0.02 -- the cat's base this far over the arms' top: resting on them
StaffCarry.OUT = 0.3 -- a loaf this far out past the hug, where the straight arms are lower (Carry's loafOut6, R6)
StaffCarry.SIDE = -0.2 -- a loaf a touch left, its head past the left arm (Carry's loafSide)
StaffCarry.TURN = 90 -- degrees: a loaf lies across the arms (Carry's loafTurn)
StaffCarry.ROLL = 5 -- degrees: the head end rolled up a little (Carry's loafRoll)
StaffCarry.SIT_BACK = 0.3 -- a sitting cat this far back from the hands toward the chest (Carry's forward)
StaffCarry.CLEAR_FLAG = "staffClear"
-- studs kept between the cat and the head or hair: room for the head's nod in the frame after the cat is placed (Sync's
-- re-run on 2baa792: 0.8% of frames still touched at 0.06)
StaffCarry.HEAD_GAP = 0.15
StaffCarry.CLEAR_PAST = 0.25 -- the most a loaf may sit out past the hand ends (on the fingers' line, still held)
StaffCarry.CLEAR_STEP = 0.05 -- studs per step out along the arms
StaffCarry.DROP_MOST = 0.3 -- studs a carried loaf may sit below the arms, under the chin, when no step out clears

export type HeadBox = { front: number, back: number, bottom: number, left: number, right: number }

-- The top of the arm from `shoulder` to `hand` over depth `z` (-Z is in front), clamped to the arm's length.
local function armTop(shoulder: Vector3, hand: Vector3, z: number): number
	local dz = hand.Z - shoulder.Z
	local t = if math.abs(dz) < 1e-6 then 1 else math.clamp((z - shoulder.Z) / dz, 0, 1)
	return shoulder.Y + (hand.Y - shoulder.Y) * t + StaffCarry.ARM_HALF
end

function StaffCarry.spot(
	arms: { Vector3 },
	chestDepth: number,
	catSize: Vector3,
	loaf: boolean
): Vector3
	local shoulderL, handL, shoulderR, handR = arms[1], arms[2], arms[3], arms[4]
	local x = (handL.X + handR.X) / 2 + (if loaf then StaffCarry.SIDE else 0)
	local z: number
	if loaf then
		-- its back pressed to the chest (its width faces the chest after the turn), then out where the arms are lower
		z = -(chestDepth / 2 + catSize.X / 2 + 0.05) - StaffCarry.OUT
	else
		z = math.min(
			(handL.Z + handR.Z) / 2 + StaffCarry.SIT_BACK,
			-(chestDepth / 2 + catSize.Z / 2 + 0.05)
		)
	end
	-- never past the hands: the cat stays on the arms
	z = math.max(z, math.min(handL.Z, handR.Z))
	local y = math.max(armTop(shoulderL, handL, z), armTop(shoulderR, handR, z)) + StaffCarry.GAP
	return Vector3.new(x, y, z)
end

-- The cat's extent in the Body frame around its base middle `at`: a loaf lies turned across the arms, so its depth
-- is its own width (X) and its width its length (Z).
local function extent(catSize: Vector3, loaf: boolean): (number, number)
	if loaf then
		return catSize.X / 2, catSize.Z / 2
	end
	return catSize.Z / 2, catSize.X / 2
end

-- How much higher a loaf's raised end reaches than its box: it lies rolled ROLL degrees, head end up.
local function rise(catSize: Vector3, loaf: boolean): number
	return if loaf then catSize.Z / 2 * math.sin(math.rad(StaffCarry.ROLL)) else 0
end

local function hits(
	at: Vector3,
	catSize: Vector3,
	loaf: boolean,
	head: HeadBox,
	gap: number
): boolean
	local halfDepth, halfWidth = extent(catSize, loaf)
	return at.Z + halfDepth > head.front - gap
		and at.Z - halfDepth < head.back + gap
		and at.Y + catSize.Y + rise(catSize, loaf) > head.bottom - gap
		and at.X + halfWidth > head.left - gap
		and at.X - halfWidth < head.right + gap
end

function StaffCarry.clear(
	at: Vector3,
	arms: { Vector3 },
	catSize: Vector3,
	loaf: boolean,
	head: HeadBox,
	settled: boolean?
): (Vector3, boolean, number)
	if not hits(at, catSize, loaf, head, StaffCarry.HEAD_GAP) then
		return at, true, 0
	end
	local shoulderL, handL, shoulderR, handR = arms[1], arms[2], arms[3], arms[4]
	local hands = math.min(handL.Z, handR.Z)
	local limit = hands - StaffCarry.CLEAR_PAST
	local z = at.Z
	local out = at
	while z > limit do
		z = math.max(z - StaffCarry.CLEAR_STEP, limit)
		-- past the hands the arms end: the cat stays at the hands' height
		local onArm = math.max(z, hands)
		local y = math.max(armTop(shoulderL, handL, onArm), armTop(shoulderR, handR, onArm))
			+ StaffCarry.GAP
		out = Vector3.new(at.X, y, z)
		if not hits(out, catSize, loaf, head, StaffCarry.HEAD_GAP) then
			return out, true, 0
		end
	end
	-- (Sync on 1341 and 1345) while the carry pose blends in at pick-up no step out along the arms keeps HEAD_GAP
	-- from the head for about 0.3 s, though the loaf truly touches it for only about 0.14 s: it is hidden only while
	-- it truly touches (no gap), so it shows as soon as it is out of the head and never dips below the arms
	-- (Sync on 1358: Jo's loaf rides at the CLEAR_PAST limit the whole carry, and on 4 of 14 carries his head's nod
	-- brought it into the head mid-carry) once the copy has shown (`settled`), a loaf that no step clears sits just
	-- under the chin instead, at most DROP_MOST below the arms. Not at pick-up, where the arms are still rising (a dip
	-- there read badly on 1345): there the hide covers it.
	if settled then
		local under = head.bottom - StaffCarry.HEAD_GAP - catSize.Y - rise(catSize, loaf) - 1e-3
		if under < out.Y and under >= out.Y - StaffCarry.DROP_MOST then
			local dropped = Vector3.new(out.X, under, out.Z)
			if not hits(dropped, catSize, loaf, head, StaffCarry.HEAD_GAP) then
				return dropped, true, out.Y - under
			end
		end
	end
	return out, not hits(out, catSize, loaf, head, 0), 0
end

-- (Review-QA on 1366) the drop under the chin sticks for the rest of the carry: `shown` (studs below the arms now)
-- eases toward `target` (the deepest drop asked for so far) at DROP_RATE, and never comes back up, so the head's nod
-- never makes the loaf jump down and back.
StaffCarry.DROP_RATE = 3 -- studs a second: the deepest drop (0.3) settles in about 0.1 s
function StaffCarry.settleDrop(shown: number, target: number, dt: number): number
	return math.max(shown, math.min(target, shown + StaffCarry.DROP_RATE * dt))
end

-- (issue 1322, Sync on 94c29f4) while the carry pose blends in at pick-up the arms are still low and short, so for
-- about 0.14 s no spot out to CLEAR_PAST is clear of the head: the copy stays hidden on those frames and shows on the
-- first frame it is clear. LocalTransparencyModifier is this client's own and leaves the copy's Transparency alone.
-- A copy is hidden HIDE_MOST seconds at most in all (Review-QA on 1341: a big head or cat that never clears would
-- otherwise ride invisible the whole fetch); after that it shows wherever clear put it.
StaffCarry.HIDE_MOST = 0.3
-- (Sync on 1349) a stand pick-up truly touches the head for the whole cap, so the copy fades in over FADE_IN seconds
-- when it shows after a hide: it reads as lifted into the arms rather than blinking on
StaffCarry.FADE_IN = 0.1
local modifiers: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local hiddenFor: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local lastSeen: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local shownAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local shownOnce: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local dropTarget: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local dropShown: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local dropAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- How see-through a copy is `since` seconds after it shows from a hide: 1 to 0 over FADE_IN, eased out.
function StaffCarry.fadeIn(since: number): number
	local u = math.clamp(since / StaffCarry.FADE_IN, 0, 1)
	return (1 - u) * (1 - u)
end

-- Sets the copy's LocalTransparencyModifier (0 shown, 1 hidden) on its parts and decals, only when it changes.
local function setModifier(cat: Model, modifier: number)
	if (modifiers[cat] or 0) == modifier then
		return
	end
	modifiers[cat] = modifier
	for _, d in cat:GetDescendants() do
		if d:IsA("BasePart") then
			(d :: BasePart).LocalTransparencyModifier = modifier
		elseif d:IsA("Decal") then
			(d :: Decal).LocalTransparencyModifier = modifier
		end
	end
end

local function isHidden(cat: Model): boolean
	return (modifiers[cat] or 0) >= 1 and shownAt[cat] == nil
end

-- Hides `cat` when `clear` is false, until it has been hidden HIDE_MOST seconds in all; shows it otherwise, fading
-- in when it was hidden.
local function showWhenClear(cat: Model, clear: boolean)
	local now = os.clock()
	local last = lastSeen[cat]
	lastSeen[cat] = now
	-- (Sync on 1354: 4 of 7 carries hid again mid-fade, a flicker) a copy hides only at its pick-up, before it has
	-- ever shown: once it shows, or starts to fade in, it stays shown for the carry
	if not clear and not shownOnce[cat] then
		local spent = (hiddenFor[cat] or 0) + (if last and isHidden(cat) then now - last else 0)
		hiddenFor[cat] = spent
		if spent < StaffCarry.HIDE_MOST then
			shownAt[cat] = nil
			setModifier(cat, 1)
			return
		end
	end
	shownOnce[cat] = true
	if (modifiers[cat] or 0) > 0 then
		local from = shownAt[cat]
		if from == nil then
			from = now
			shownAt[cat] = from
		end
		setModifier(cat, StaffCarry.fadeIn(now - from :: number))
	end
end

-- Shows `cat` again at once if place hid it: for a caller that stops placing a copy it keeps (place's false, a
-- switch off).
function StaffCarry.release(cat: Model)
	shownAt[cat] = nil
	setModifier(cat, 0)
end

-- The head Model with its hair, as a box in the Body frame `base`.
local function headBox(staff: Model, base: CFrame): HeadBox?
	local head: Model? = nil
	for _, child in staff:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, -5) == "_Head" then
			head = child :: Model
			break
		end
	end
	if head == nil then
		return nil
	end
	local box, size = head:GetBoundingBox()
	local low = Vector3.one * math.huge
	local high = -low
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				local corner = base:PointToObjectSpace(
					box * Vector3.new(size.X * sx, size.Y * sy, size.Z * sz)
				)
				low = low:Min(corner)
				high = high:Max(corner)
			end
		end
	end
	return { front = low.Z, back = high.Z, bottom = low.Y, left = low.X, right = high.X }
end

-- The cat's pivot from the middle of its base, measured once per copy (a copy keeps its scale while held).
local offsets: { [Model]: { offset: CFrame, size: Vector3 } } = setmetatable({}, { __mode = "k" }) :: any

local function measure(cat: Model): { offset: CFrame, size: Vector3 }
	local found = offsets[cat]
	if found == nil then
		local box, size = cat:GetBoundingBox()
		local base = box * CFrame.new(0, -size.Y / 2, 0)
		local made = { offset = base:ToObjectSpace(cat:GetPivot()), size = size }
		offsets[cat] = made
		return made
	end
	return found
end

function StaffCarry.place(staff: Model, cat: Model, loaf: boolean): boolean
	local base, arms = CustomerMotion.carryArms(staff)
	if base == nil or arms == nil then
		StaffCarry.release(cat)
		return false
	end
	local body = staff.PrimaryPart
	local chestDepth = if body then body.Size.Z else 0.8
	local m = measure(cat)
	-- the box was measured as built, before any turn, so its size is the cat's own
	local at = StaffCarry.spot(arms, chestDepth, m.size, loaf)
	if clearOn() then
		local visible = true
		local head = headBox(staff, base :: CFrame)
		if head then
			local settled = shownOnce[cat] == true
			local drop = 0
			at, visible, drop = StaffCarry.clear(at, arms, m.size, loaf, head, settled)
			if settled then
				-- back on the arms, then down by the drop kept for this carry, eased in
				local onArms = at.Y + drop
				local target = math.max(dropTarget[cat] or 0, drop)
				dropTarget[cat] = target
				local now = os.clock()
				local dt = math.clamp(now - (dropAt[cat] or now), 0, 0.1)
				dropAt[cat] = now
				local shown = StaffCarry.settleDrop(dropShown[cat] or 0, target, dt)
				dropShown[cat] = shown
				at = Vector3.new(at.X, onArms - shown, at.Z)
			end
		end
		showWhenClear(cat, visible)
	else
		StaffCarry.release(cat) -- the switch off (even mid-hide): shown at once, no fade (Sync on 1354)
	end
	local frame = (base :: CFrame) * CFrame.new(at)
	if loaf then
		frame = frame
			* CFrame.Angles(0, math.rad(StaffCarry.TURN), 0)
			* CFrame.Angles(math.rad(StaffCarry.ROLL), 0, 0)
	end
	cat:PivotTo(frame * m.offset)
	return true
end

return StaffCarry
