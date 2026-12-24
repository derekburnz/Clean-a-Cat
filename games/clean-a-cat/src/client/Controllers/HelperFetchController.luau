--!strict
-- HelperFetchController: walks each helper to the counter for their cat and back on this device (HelperFetchRules,
-- switch helperFetch, issue 884). The server marks the helper's staff model in their stand (FetchFrom, FetchTo,
-- FetchAt, FetchCat, FetchWay); this moves the model along that walk by server time, faces the way it goes, and shows
-- the cat in their arms while they carry it. Motion-FX's CustomerMotion swings a CleanACat_NPC_Staff_ model's legs
-- and arms from that movement. At the end the helper is put back exactly where the server drew them. Client only and
-- cosmetic: the server never moves the helper, so nothing replicates per frame, and every player sees the same walk.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local HelperFetchRules = require(Shared:WaitForChild("HelperFetchRules"))
local HelperReachRules = require(Shared:WaitForChild("HelperReachRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CustomerMotion =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CustomerMotion"))
local StaffCarry = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("StaffCarry"))

local STAFF_PREFIX = "CleanACat_NPC_Staff_"

local HelperFetchController = {}

-- (Sync's effects sweep on 56601b4) the walk turned 90 degrees at a corner, and 180 at the counter, in one frame, the
-- carried cat swinging 1.4 to 1.7 studs; and at the end the helper jumped 0.3 to 0.8 back onto the server's spot.
-- Now the facing turns at most TURN_SPEED, and the end eases onto the spot over about SETTLE_RATE's time.
HelperFetchController.TURN_SPEED = math.rad(540) -- radians a second: a half turn in a third of a second
local WASH_SETTLE_FLAG = "washSettle"
HelperFetchController.SETTLE_RATE = 10 -- per second, how fast the end eases onto the server's spot
HelperFetchController.STEP_MOST = 1.5 -- walking speeds: the most one frame moves them
HelperFetchController.LEAD_MAX = 3 -- studs: a bigger gap at the start is a new spot, not a step to ease
HelperFetchController.SETTLE_TURN = math.cos(math.rad(2)) -- the settle ends within 2 degrees of home's turn
-- (switch fetchWalkHome, issue 1309) Sync on 0c5f766: the walk home ends about 2.6 studs short of the stand (the
-- server's walk ends at its FetchFrom, the stand's front, and home is the model's rest frame), and the ease covered
-- it in 0.3 s with no step. Now a gap over WALK_GAP is walked at WALK_HOME_SPEED, facing the way they go, and only the
-- last bit eases on.
local WALK_HOME_FLAG = "fetchWalkHome"
HelperFetchController.WALK_GAP = 0.3 -- studs: a smaller gap eases on
HelperFetchController.WALK_HOME_SPEED = 4.5 -- studs a second: a calm walk (CustomerPose swings fully from 2.5)

-- One frame of the walk onto home from `here`: where they stand next and the way they face, flat. Nil once within
-- WALK_GAP, for the ease to finish. Pure.
function HelperFetchController.walkHome(here: Vector3, home: Vector3, dt: number): Vector3?
	local gap = Vector3.new(home.X - here.X, 0, home.Z - here.Z)
	local far = gap.Magnitude
	if far <= HelperFetchController.WALK_GAP then
		return nil
	end
	local stepBy = math.min(
		HelperFetchController.WALK_HOME_SPEED * dt,
		far - HelperFetchController.WALK_GAP * 0.5
	)
	return Vector3.new(here.X, home.Y, here.Z) + gap.Unit * stepBy
end

-- (fetchWalkHome, #1309: Sync on dev after PR 1340) the walk home now ends on the stand, so walkHome had no gap
-- left, and the last 2.6 studs went at the walk's own speed (HelperFetchRules.SPEED, about 9.5 studs a second).
-- The leg back into the stand is read so its last TAIL studs go at WALK_HOME_SPEED and the rest of it a little
-- faster (never past TAIL_MOST times its own speed), arriving at the same server moment, so the server's timing (the
-- cat set in the stand) is unchanged.
HelperFetchController.TAIL = 2.6 -- studs
HelperFetchController.TAIL_MOST = 1.5

-- The length of the walk from `from` to `to` by way of `via`.
local function pathLength(from: Vector3, to: Vector3, via: { Vector3 }?): number
	local total, last = 0, from
	local corners: { Vector3 } = via or {}
	for _, point in corners do
		total += (point - last).Magnitude
		last = point
	end
	return total + (to - last).Magnitude
end

-- The time to read the walk at, `elapsed` seconds after setting off, for a walk of `walk` seconds each way and
-- `total` studs with a `pick` stop between: unchanged except on the leg back into the stand. Pure.
function HelperFetchController.tailTime(
	elapsed: number,
	walk: number,
	pick: number,
	total: number
): number
	local start = walk + pick
	if
		total <= 0
		or walk <= 0
		or elapsed ~= elapsed
		or elapsed <= start
		or elapsed >= start + walk
	then
		return elapsed
	end
	local tail = math.min(HelperFetchController.TAIL, total / 2)
	local tailSeconds = tail / HelperFetchController.WALK_HOME_SPEED
	-- the rest of the leg at no more than TAIL_MOST times the leg's own speed
	local restLeast = (total - tail) / (total / walk) / HelperFetchController.TAIL_MOST
	tailSeconds = math.min(tailSeconds, walk - restLeast)
	if tailSeconds <= 0 or tailSeconds * HelperFetchController.WALK_HOME_SPEED < tail * 0.5 then
		return elapsed -- too short a leg to slow down: as it was
	end
	local restSeconds = walk - tailSeconds
	local e = elapsed - start
	local travelled = if e < restSeconds
		then (total - tail) * e / restSeconds
		else (total - tail) + tail * (e - restSeconds) / tailSeconds
	return start + walk * travelled / total
end

-- `from` turned toward `to` (both flat and unit) by at most `most` radians, about the up axis. A half turn goes left.
function HelperFetchController.turnToward(from: Vector3, to: Vector3, most: number): Vector3
	local dot = math.clamp(from:Dot(to), -1, 1)
	local angle = math.acos(dot)
	if angle <= most then
		return to
	end
	local side = from:Cross(to).Y
	local sign = if side < 0 then -1 else 1
	-- a turn of `sign * most` about +Y, as CFrame.Angles(0, a, 0) turns a vector
	local a = sign * most
	local c, n = math.cos(a), math.sin(a)
	return Vector3.new(from.X * c + from.Z * n, 0, -from.X * n + from.Z * c).Unit
end

type Walk = {
	staff: Model,
	home: CFrame, -- where the server drew the helper
	height: number,
	way: string,
	from: Vector3,
	to: Vector3,
	via: { Vector3 },
	at: number,
	catName: string,
	dirt: number?, -- (switch heldDirt) the fetched cat's dirt level, nil to show the coat as built
	held: Model?,
	facing: Vector3?, -- the way they face now, turning toward the walk's (TURN_SPEED)
	settling: boolean, -- the walk is over and they ease back onto home
	lead: Vector3?, -- from the walk's start to where they stood as it began, fading (nil until the first frame)
	shown: Vector3?, -- where the last frame put them
	walked: Vector3?, -- (fetchWalkHome) where the walk home put them last frame, without CustomerMotion's lean
}

local walks: { [Model]: Walk } = {}
local watched: { [Model]: boolean } = {}
local step: RBXScriptConnection? = nil

-- A client-only copy of the cat they carry: anchored, never colliding, catching a ray or touching anything.
local function heldCopy(name: string, dirt: number?): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(name) else nil
	if not (asset and asset:IsA("Model")) then
		return nil
	end
	local copy = (asset :: Model):Clone() :: Model
	if dirt and LiveFlags.isOn(CarryRules.DIRT_FLAG) then
		DirtRules.trim(copy, dirt) -- its own dirt level, not the full coat (issue 1153)
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
	-- (switch carrySize, issue 1266) the counter cat's own size, so it does not grow in the helper's arms
	copy:ScaleTo(
		if LiveFlags.isOn(CarryRules.SIZE_FLAG)
			then CounterRules.CAT_SCALE
			else HelperFetchRules.HELD_SCALE
	)
	copy.Name = "CleanACat_FetchHeld"
	return copy
end

-- The way `frame` faces, flat and unit; nil when it looks straight up or down.
local function flatLook(frame: CFrame): Vector3?
	local look = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
	return if look.Magnitude > 1e-3 then look.Unit else nil
end

local function stop(walk: Walk)
	walks[walk.staff] = nil
	local held = walk.held
	walk.held = nil
	if held then
		held:Destroy()
	end
	if walk.staff.Parent then
		walk.staff:PivotTo(walk.home)
	end
end

local function advance(dt: number)
	local now = Workspace:GetServerTimeNow()
	for staff, walk in walks do
		if staff.Parent == nil or not LiveFlags.isOn(HelperFetchRules.FLAG) then
			stop(walk)
			continue
		end
		local elapsed = now - walk.at
		if LiveFlags.isOn(WALK_HOME_FLAG) then
			elapsed = HelperFetchController.tailTime(
				elapsed,
				HelperFetchRules.walkSeconds(walk.from, walk.to, walk.via),
				HelperFetchRules.PICK_SECONDS,
				pathLength(walk.from, walk.to, walk.via)
			)
		end
		local pose = HelperFetchRules.pose(walk.way, walk.from, walk.to, elapsed, walk.via)
		if pose.done or walk.settling then
			if walk.held then
				(walk.held :: Model):Destroy()
				walk.held = nil
			end
			walk.settling = true
			-- (switch washSettle) a helper already washing is put home at once, so the ease never fights the wash
			-- pose over their root (Model-Agent and Motion-FX on PR 1270: the back and forth at the tub)
			if LiveFlags.isOn(WASH_SETTLE_FLAG) and staff:GetAttribute("Washing") == true then
				stop(walk)
				continue
			end
			local was = staff:GetPivot()
			if LiveFlags.isOn(WALK_HOME_FLAG) then
				-- (Sync on dev, #1309 reopened: the last 2.64 studs took 0.28 s, about 9.3 studs a second) the pivot
				-- read back includes CustomerMotion's walking lean, so stepping on from it added the lean every frame;
				-- each step now goes on from where the last one put them
				local here = walk.walked or walk.shown or was.Position
				local onward =
					HelperFetchController.walkHome(here :: Vector3, walk.home.Position, dt)
				if onward then
					-- walked, not glided: face the way they go (at TURN_SPEED), legs swing from the movement
					local way = Vector3.new(onward.X - here.X, 0, onward.Z - here.Z)
					local facing = walk.facing or flatLook(was) or way.Unit
					if way.Magnitude > 1e-4 then
						facing = HelperFetchController.turnToward(
							facing :: Vector3,
							way.Unit,
							HelperFetchController.TURN_SPEED * dt
						)
					end
					walk.facing = facing
					walk.walked = onward
					staff:PivotTo(CFrame.lookAt(onward, onward + (facing :: Vector3)))
					continue
				end
			end
			local next = was:Lerp(walk.home, 1 - math.exp(-HelperFetchController.SETTLE_RATE * dt))
			-- done only once both the spot and the turn are there: a walk that ends on the spot still turns home
			-- (Sync on a77e3e6: a 90 degree snap at home with no cat, 4 to 6 per helper)
			if
				(next.Position - walk.home.Position).Magnitude < 0.02
				and next.LookVector:Dot(walk.home.LookVector)
					> HelperFetchController.SETTLE_TURN
			then
				stop(walk)
			else
				staff:PivotTo(next)
			end
			continue
		end
		-- the walk keeps the height the server drew them at; it turns them to face the way they go, at TURN_SPEED
		local at = Vector3.new(pose.position.X, walk.home.Position.Y, pose.position.Z)
		-- the walk sets off from where the helper stands, not from the walk's own start (Sync's trace on a77e3e6: the
		-- first frame jumped 0.43 to 0.85 from home): the gap fades at SETTLE_RATE as they walk
		local lead = walk.lead
		if lead == nil then
			local here = staff:GetPivot().Position
			local gap = Vector3.new(here.X - at.X, 0, here.Z - at.Z)
			lead = if gap.Magnitude < HelperFetchController.LEAD_MAX then gap else Vector3.zero
		else
			lead *= math.exp(-HelperFetchController.SETTLE_RATE * dt)
		end
		-- a step along the walk is never more than STEP_MOST walking speeds in one frame: anything past it (Sync on
		-- 86d41a3: 0.31 to 0.39 in a frame on the walk home) goes into the lead and fades the same way
		local shown = walk.shown
		if shown then
			local move = (at + lead :: Vector3) - shown
			local most = HelperFetchRules.SPEED * HelperFetchController.STEP_MOST * dt
			if move.Magnitude > most and move.Magnitude < HelperFetchController.LEAD_MAX then
				lead = shown + move.Unit * most - at
			end
		end
		walk.lead = lead
		at += lead :: Vector3
		walk.shown = at
		local facing = if walk.facing
			then HelperFetchController.turnToward(
				walk.facing :: Vector3,
				pose.facing,
				HelperFetchController.TURN_SPEED * dt
			)
			else pose.facing
		walk.facing = facing
		local frame = CFrame.lookAt(at, at + facing)
		staff:PivotTo(frame)
		-- (switch helperReach, issues 4194 and 4195) the cat they came for can be gone when they get there: the server
		-- then clears FetchCat, and they walk back with nothing in their arms
		local carried = HelperReachRules.carried(
			walk.catName,
			staff:GetAttribute(HelperFetchRules.CAT_ATTRIBUTE),
			LiveFlags.isOn(HelperReachRules.FLAG)
		)
		if pose.holding and carried then
			local held = walk.held
			if held == nil then
				held = heldCopy(carried, walk.dirt)
				walk.held = held
				if held then
					held.Parent = Workspace
				end
			end
			-- (switch loafCarry, issue 1138) the cat lies on the helper's forearms (Motion-FX's StaffCarry: a loaf across
			-- them, a sit on them); with no rig with hands to read (staff motion off) it stays at the old spot in front
			if
				held
				and not (
					LiveFlags.isOn(CarryRules.LOAF_FLAG)
					and StaffCarry.place(staff, held, CarryRules.isLoaf(carried))
				)
			then
				StaffCarry.release(held) -- shown again if place hid it on a pick-up frame (staffClear)
				held:PivotTo(
					frame
						* CFrame.new(
							0,
							walk.height * HelperFetchRules.HELD_UP,
							-HelperFetchRules.HELD_AHEAD
						)
				)
			end
		elseif walk.held then
			local held = walk.held :: Model
			walk.held = nil
			held:Destroy()
		end
	end
	if next(walks) == nil and step then
		(step :: RBXScriptConnection):Disconnect()
		step = nil
	end
end

local function begin(staff: Model)
	local from = staff:GetAttribute(HelperFetchRules.FROM_ATTRIBUTE)
	local to = staff:GetAttribute(HelperFetchRules.TO_ATTRIBUTE)
	local at = staff:GetAttribute(HelperFetchRules.AT_ATTRIBUTE)
	local catName = staff:GetAttribute(HelperFetchRules.CAT_ATTRIBUTE)
	local way = staff:GetAttribute(HelperFetchRules.WAY_ATTRIBUTE)
	if
		typeof(from) ~= "Vector3"
		or typeof(to) ~= "Vector3"
		or type(at) ~= "number"
		or type(catName) ~= "string"
		or type(way) ~= "string"
		or not LiveFlags.isOn(HelperFetchRules.FLAG)
	then
		return
	end
	local was = walks[staff]
	local oldHeld = if was then was.held else nil
	if oldHeld then
		oldHeld:Destroy()
	end
	-- the server's own spot, taken before this ever moves the model (a walk already under way keeps its home)
	-- the rest frame, never a wash step or lean baked into the walk home (Review-QA on 1143)
	local home = if was then was.home else CustomerMotion.restPivot(staff)
	local _, size = staff:GetBoundingBox()
	walks[staff] = {
		staff = staff,
		home = home,
		height = size.Y,
		way = way,
		from = from :: Vector3,
		to = to :: Vector3,
		via = HelperFetchRules.viaOf(staff),
		at = at :: number,
		catName = catName :: string,
		dirt = DirtRules.levelOf(staff:GetAttribute(HelperFetchRules.DIRT_ATTRIBUTE)),
		held = nil,
		-- (fetchWalkHome, #1309) a helper still easing home has turned toward home since their last walking facing:
		-- the next walk turns from the way they face now, not from that, so it never snaps 70 degrees in a frame
		facing = if was
			then (if was.settling and LiveFlags.isOn(WALK_HOME_FLAG)
				then flatLook(staff:GetPivot())
				else was.facing)
			else flatLook(home),
		settling = false,
		lead = nil,
		shown = nil,
		walked = nil,
	}
	if step == nil then
		step = RunService.RenderStepped:Connect(advance)
	end
end

local function watch(item: Instance)
	if not item:IsA("Model") or string.sub(item.Name, 1, #STAFF_PREFIX) ~= STAFF_PREFIX then
		return
	end
	local staff = item :: Model
	if watched[staff] then
		return
	end
	watched[staff] = true
	staff:GetAttributeChangedSignal(HelperFetchRules.AT_ATTRIBUTE):Connect(function()
		begin(staff)
	end)
	staff.Destroying:Once(function()
		watched[staff] = nil
		local walk = walks[staff]
		if walk then
			stop(walk)
		end
	end)
	-- a helper already on a walk when this device saw them (a join mid-walk)
	if staff:GetAttribute(HelperFetchRules.AT_ATTRIBUTE) ~= nil then
		begin(staff)
	end
end

function HelperFetchController.Init(_controllers: { [string]: any }) end

function HelperFetchController.Start()
	Workspace.DescendantAdded:Connect(watch)
	for _, item in Workspace:GetDescendants() do
		watch(item)
	end
end

return HelperFetchController
