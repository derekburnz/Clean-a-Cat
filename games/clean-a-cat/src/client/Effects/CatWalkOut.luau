--!strict
-- CatWalkOut: a customer's washed cat goes home on its own paws (Sync's issue 773 run: the cat was just removed from
-- the tub about 6 s after Next cat, and Moments.CatReturned had no listener). On CatReturned the cat in the tub is
-- hidden on this device and a local copy plays:
--
--   hop     a happy hop out of the tub onto the floor, HOP_OUT studs towards the way out, with a soft puff on landing
--   walk    a trot to the front of the line (SpaLayout's SpotQueue1, the entrance side on both plots; Gameplay:
--           the owner has left the counter by then), facing the way it goes, with a small bob in each step
--   fade    it fades away over the last FADE seconds of the walk, as if out of the door
--   comfort Reduced Motion: no hop or walk; the cat fades where it is
--   ground  (Sync-Agent's sweep on 56601b4) the trot follows the floor under it, within FOLLOW of the line. The hop
--           keeps its own arc and lands at the way out's height: the tub is one box to a ray, so rays under the hop
--           (#1208) raised it to 4.7 studs and landed it on the box's top, 0.7 over the tiles (Sync on a77e3e6)
--   stand   (switch catWalkStand, Derek 2026-11-26: "cat should switch to the walking animation/model ... not bouncing
--           while sitting animation") the copy is the cat's standing model (Assets.CleanACat_Cat_<Cat>, the model's Cat
--           attribute) with its worn bow moved to the standing head's BowSlot, and its legs step in a trot: the
--           diagonal pairs (front 1 with back 2) swing LEG_SWING either way, tucked still during the hop. A cat whose
--           standing model is missing walks as before.
--
-- Client only and cosmetic. The real cat stays hidden (by each part's own Transparency) for the rest of its life:
-- ScrubController keeps the done tub cat until the next cat is seated or picked up, which can be minutes later with
-- the recap card open, so it never shows again (Review-QA on #792). Its saved values clear on Destroying.
--
-- API
--   CatWalkOut.play(cat, to, arrive?)            plays it towards the CFrame `to` (its position; the floor height).
--                                                With `arrive` (WindowWalk) the copy does not fade: it walks all
--                                                the way, then goes and `arrive` runs (with Reduced Motion, after the
--                                                copy has faded where it was)
--   CatWalkOut.at(t, walkSeconds) -> (hop, walk, fade)   pure: each step's share (0 to 1) at `t` seconds
--   CatWalkOut.walkSeconds(distance) -> number   pure: the trot's length for `distance` studs
--   CatWalkOut.left() -> number                  seconds until every walk-out playing now has faded (0 when none);
--                                                the recap card waits for it with recapAfterWalk (issue 1175)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CatMotion = require(script.Parent:WaitForChild("CatMotion"))
local Effects = require(script.Parent)

local CatWalkOut = {}

local CUSTOMER_TAG = "CleanACatCustomer" -- WalkRules.TAG: every townsfolk customer the server draws

CatWalkOut.HOP_SECONDS = 0.5
CatWalkOut.HOP_HEIGHT = 1.1
CatWalkOut.HOP_OUT = 2.4 -- studs from the tub towards the way out
CatWalkOut.FOLLOW = 0.6 -- the trot takes the floor under it only this far from the straight line (not a counter top)
CatWalkOut.FLOOR_HZ = 15 -- floor rays a second on the trot
CatWalkOut.FLOOR_RATE = 18 -- how fast the trot eases to the floor found
CatWalkOut.SPEED = 4.5 -- studs a second
CatWalkOut.MIN_WALK = 1.2
CatWalkOut.MAX_WALK = 4
CatWalkOut.FADE = 0.7
CatWalkOut.BOB = 0.12
CatWalkOut.STEP_HZ = 3.2
CatWalkOut.STAND_FLAG = "catWalkStand"
CatWalkOut.POOF_FLAG = "catPoof"
CatWalkOut.POOF_FADE = 0.35 -- (catPoof) seconds the cat takes to vanish from the tub
CatWalkOut.POOF = "revealSparkle"
CatWalkOut.LEG_SWING = math.rad(26)
CatWalkOut.STAND_BOB = 0.06 -- a trot on legs bobs less than the old sitting glide
CatWalkOut.BOW_NAME = "WornBow" -- Spa/BowFit's worn bow
CatWalkOut.LEG_PHASE =
	{ LegF1 = 0, LegB2 = 0, LegF2 = math.pi, LegB1 = math.pi } :: { [string]: number }

-- A leg's swing (radians) at `walked` seconds into the trot: the diagonal pairs move opposite, one stride per two
-- body bobs.
function CatWalkOut.legAngle(walked: number, phase: number): number
	return CatWalkOut.LEG_SWING * math.sin(math.pi * CatWalkOut.STEP_HZ * walked + phase)
end

function CatWalkOut.walkSeconds(distance: number): number
	return math.clamp(distance / CatWalkOut.SPEED, CatWalkOut.MIN_WALK, CatWalkOut.MAX_WALK)
end

function CatWalkOut.at(t: number, walkSeconds: number): (number, number, number)
	local hop = math.clamp(t / CatWalkOut.HOP_SECONDS, 0, 1)
	local walkT = t - CatWalkOut.HOP_SECONDS
	local walk = if walkSeconds > 0 then math.clamp(walkT / walkSeconds, 0, 1) else 1
	local fadeFrom = math.max(walkSeconds - CatWalkOut.FADE, 0)
	local fade = math.clamp((walkT - fadeFrom) / CatWalkOut.FADE, 0, 1)
	return hop, walk, fade
end

local function smooth(u: number): number
	return u * u * (3 - 2 * u)
end

local saved: { [Instance]: number } = {}

local function hide(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			if saved[d] == nil then
				saved[d] = (d :: any).Transparency
			end
			(d :: any).Transparency = 1
		end
	end
end

local function release(root: Instance)
	for _, d in root:GetDescendants() do
		saved[d] = nil
	end
end

local function forget()
	for d in saved do
		if not d:IsDescendantOf(game) then
			saved[d] = nil
		end
	end
end

-- The copy's parts and decals, collected once when it is made (issue 821: no per frame model walks).
local function fadeParts(root: Instance): { Instance }
	local list: { Instance } = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			table.insert(list, d)
		end
	end
	return list
end

local function fade(list: { Instance }, seen: number)
	for _, d in list do
		(d :: any).LocalTransparencyModifier = seen
	end
end

local FOLDER_NAME = "CleanACat_Fx_CatWalkOut"
local function folder(): Folder
	local found = Workspace:FindFirstChild(FOLDER_NAME)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER_NAME
	made.Parent = Workspace
	return made
end

local playing: { [Model]: boolean } = {}

-- (switch catPoof, Derek 2026-12-04, issue 1733: "maybe make it so it just disspears after finishing for now") the
-- done cat vanishes from the tub in a sparkle instead of hopping out and walking; an owner or window waiting for it
-- still gets it (arrive runs once it has gone).
local function poofOn(): boolean
	local ok, on = pcall(function()
		local LiveFlags =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
		return LiveFlags.isOn(CatWalkOut.POOF_FLAG)
	end)
	return ok and on == true
end

local function standOn(): boolean
	local ok, on = pcall(function()
		local LiveFlags =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
		return LiveFlags.isOn(CatWalkOut.STAND_FLAG)
	end)
	return ok and on == true
end

-- (switch tubSplash, issue 1296; Design: "the reverse, taking a washed cat out, shrinks back the same way") the size
-- the cat shrinks to over the hop out of the tub: CounterRules.CAT_SCALE, as it waited; nil with the switch off.
CatWalkOut.SHRINK_FLAG = "tubSplash"
local function shrinkTo(): number?
	local ok, size = pcall(function()
		local Shared = ReplicatedStorage:WaitForChild("Shared")
		local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
		if not LiveFlags.isOn(CatWalkOut.SHRINK_FLAG) then
			return nil
		end
		return (require(Shared:WaitForChild("CounterRules")) :: any).CAT_SCALE
	end)
	return if ok and type(size) == "number" and size > 0 then size else nil
end

-- The copy's scale `hop` (0 to 1) along the hop out: from its tub size to `to`, on the hop's own ease.
function CatWalkOut.hopScale(from: number, to: number, hop: number): number
	local u = math.clamp(hop, 0, 1)
	return from + (to - from) * u * u * (3 - 2 * u)
end

local function findSlot(root: Instance): Attachment?
	for _, d in root:GetDescendants() do
		if d:IsA("Attachment") and d.Name == "BowSlot" then
			return d :: Attachment
		end
	end
	return nil
end

-- The cat's standing model in place of the sitting copy: same spot, same way, its feet where the sitting cat's were,
-- wearing the sitting copy's bow. Nil when the model is missing (the sitting copy walks, as before).
local function standingCopy(sitting: Model): Model?
	local name = sitting:GetAttribute("Cat")
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if type(name) == "string" and assets
		then assets:FindFirstChild("CleanACat_Cat_" .. name)
		else nil
	if asset == nil or not asset:IsA("Model") then
		return nil
	end
	local stand = (asset :: Model):Clone() :: Model
	stand:ScaleTo(sitting:GetScale())
	local pivot = sitting:GetPivot()
	stand:PivotTo(pivot)
	local sitBox, sitSize = sitting:GetBoundingBox()
	local standBox, standSize = stand:GetBoundingBox()
	local drop = (standBox.Position.Y - standSize.Y / 2) - (sitBox.Position.Y - sitSize.Y / 2)
	stand:PivotTo(pivot - Vector3.new(0, drop, 0))
	local bow = sitting:FindFirstChild(CatWalkOut.BOW_NAME, true)
	local from = findSlot(sitting)
	local to = findSlot(stand)
	if bow and bow:IsA("Model") and from and to then
		local worn = bow :: Model
		local offset = from.WorldCFrame:ToObjectSpace(worn:GetPivot())
		local head = to.Parent and to.Parent.Parent
		worn:PivotTo(to.WorldCFrame * offset)
		worn.Parent = if head and head:IsA("Model") then head else stand
	end
	return stand
end

export type Leg = { model: Model, rest: CFrame, hip: Vector3, phase: number }

-- The standing copy's four legs: where each rests and its hip (the top middle of the leg), in the copy's own space.
local function legsOf(copy: Model): { Leg }
	local legs: { Leg } = {}
	local base = copy:GetPivot()
	for _, d in copy:GetDescendants() do
		if d:IsA("Model") then
			local key = string.match(d.Name, "_(Leg%u%d)$")
			local phase = if key then CatWalkOut.LEG_PHASE[key] else nil
			if phase then
				local leg = d :: Model
				local box, size = leg:GetBoundingBox()
				table.insert(legs, {
					model = leg,
					rest = base:ToObjectSpace(leg:GetPivot()),
					hip = base:PointToObjectSpace(box.Position + Vector3.new(0, size.Y / 2, 0)),
					phase = phase,
				})
			end
		end
	end
	return legs
end

-- For Effects/CounterCrate's walk out of the crate (switch crateTrot, issue 1522): the same legs.
CatWalkOut.legs = legsOf

-- Writes `legs` under the copy's frame `cf`, `walked` seconds into a trot. `size` is the copy's scale now over its
-- scale when the legs were measured; `amount` (0 to 1) scales the swing, 0 standing square.
function CatWalkOut.swingLegs(
	legs: { Leg },
	cf: CFrame,
	walked: number,
	size: number,
	amount: number
)
	for _, leg in legs do
		local hip = leg.hip * size
		local swing = CatWalkOut.legAngle(walked, leg.phase) * amount
		leg.model:PivotTo(
			cf
				* CFrame.new(hip)
				* CFrame.Angles(swing, 0, 0)
				* CFrame.new(-hip)
				* (leg.rest.Rotation + leg.rest.Position * size)
		)
	end
end

local doneAt = 0 -- os.clock() when the last walk-out playing now ends

function CatWalkOut.left(): number
	return math.max(0, doneAt - os.clock())
end

function CatWalkOut.play(cat: Model, to: CFrame, arrive: (() -> ())?)
	if playing[cat] or cat.Parent == nil then
		if arrive then
			arrive()
		end
		return
	end
	-- nil when the model is not Archivable; (switch catRest, issue 1516) copied at rest, or a cat copied mid blink
	-- or mid pose kept squashed eyes or tucked legs as its rest for the whole walk
	local cloned: any = nil
	CatMotion.atRest(cat, function()
		cloned = (cat :: Instance):Clone()
	end)
	if cloned == nil then
		if arrive then
			arrive()
		end
		return -- not Archivable: leave the cat as it is
	end
	local copy: Model = cloned
	local legs: { Leg } = {}
	if standOn() and not poofOn() then
		local stand = standingCopy(copy)
		if stand then
			copy:Destroy()
			copy = stand
			legs = legsOf(copy)
		end
	end
	playing[cat] = true
	cat.Destroying:Once(function()
		release(cat)
		playing[cat] = nil
		forget()
	end)
	local calm = Effects.reducedMotion()
	local poof = poofOn()
	local still = calm or poof
	local fadeFor = if poof then CatWalkOut.POOF_FADE else CatWalkOut.FADE
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		elseif
			d:IsA("ProximityPrompt")
			or d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("BillboardGui")
			or d:IsA("ParticleEmitter")
		then
			d:Destroy()
		end
	end
	local parts = fadeParts(copy)
	local lastSeen = 0
	fade(parts, 0)
	copy.Name = "CleanACat_Fx_CatGoingHome"
	copy.Parent = folder()
	hide(cat)

	local start = copy:GetPivot()
	local box, size = copy:GetBoundingBox()
	local lift = start.Position.Y - (box.Position.Y - size.Y / 2) -- pivot over the cat's feet
	-- (tubSplash) a tub-sized cat shrinks back to its waiting size over the hop; everything measured from its
	-- tub size (the pivot's height over its feet, its legs) is scaled to the landed size
	local fromScale = copy:GetScale()
	local toScale = if still then nil else shrinkTo()
	local shrink = if toScale and toScale < fromScale - 1e-3 then toScale / fromScale else 1
	lift *= shrink
	local floorY = to.Position.Y + lift
	local flat = Vector3.new(to.Position.X - start.Position.X, 0, to.Position.Z - start.Position.Z)
	local away = if flat.Magnitude > 0.01 then flat.Unit else start.LookVector
	local landAt = Vector3.new(start.Position.X, floorY, start.Position.Z)
		+ away * math.min(CatWalkOut.HOP_OUT, flat.Magnitude)
	local endAt = Vector3.new(to.Position.X, floorY, to.Position.Z)
	local facing = CFrame.lookAt(Vector3.zero, Vector3.new(away.X, 0, away.Z)).Rotation
	-- the floor: rays down past this copy, the hidden cat and everyone's characters
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { copy, cat }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	-- and the customers, so one queued at the counter never lifts the trot (Review-QA on #1208)
	for _, customer in CollectionService:GetTagged(CUSTOMER_TAG) do
		table.insert(skip, customer)
	end
	params.FilterDescendantsInstances = skip
	local function surface(at: Vector3, from: number): number?
		local hit = Workspace:Raycast(Vector3.new(at.X, from, at.Z), Vector3.new(0, -8, 0), params)
		return if hit then hit.Position.Y else nil
	end
	local ground = landAt.Y -- the floor under the trot (plus lift), from the last ray
	local level: number? = nil -- the trot's eased height
	local lastFrame: number? = nil
	local rayAt = 0
	local walkSeconds = CatWalkOut.walkSeconds((endAt - landAt).Magnitude)
	local began = os.clock()
	local landed = false
	doneAt = math.max(
		doneAt,
		began + (if still then fadeFor else CatWalkOut.HOP_SECONDS + walkSeconds)
	)
	if poof and not calm then
		Effects.burst(CatWalkOut.POOF, box.Position)
	end

	local connection: RBXScriptConnection? = nil
	local function finish()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		copy:Destroy()
		forget()
		if arrive then
			arrive()
		end
	end
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - began
		if still then
			local u = math.clamp(t / fadeFor, 0, 1)
			if u ~= lastSeen then
				lastSeen = u
				fade(parts, u)
			end
			if u >= 1 then
				finish()
			end
			return
		end
		local hop, walk, seen = CatWalkOut.at(t, walkSeconds)
		if arrive then
			seen = if walk >= 1 then 1 else 0 -- walks in whole, then goes as the window cat shows
		end
		local cf: CFrame
		if hop < 1 then
			local u = smooth(hop)
			local turn = start.Rotation:Lerp(facing, u)
			local at = start.Position:Lerp(landAt, u)
				+ Vector3.new(0, CatWalkOut.HOP_HEIGHT * 4 * hop * (1 - hop), 0)
			cf = CFrame.new(at) * turn
			if shrink ~= 1 then
				copy:ScaleTo(CatWalkOut.hopScale(fromScale, fromScale * shrink, hop))
			end
		else
			if not landed then
				landed = true
				if shrink ~= 1 then
					copy:ScaleTo(fromScale * shrink)
					for _, leg in legs do
						leg.hip *= shrink
						leg.rest = leg.rest.Rotation + leg.rest.Position * shrink
					end
				end
				Effects.burst("roadDust", landAt - Vector3.new(0, lift - 0.1, 0))
			end
			local walked = t - CatWalkOut.HOP_SECONDS
			local bob = (if #legs > 0 then CatWalkOut.STAND_BOB else CatWalkOut.BOB)
				* math.abs(math.sin(math.pi * CatWalkOut.STEP_HZ * walked))
			local line = landAt:Lerp(endAt, walk)
			local now = os.clock()
			if now - rayAt >= 1 / CatWalkOut.FLOOR_HZ then
				rayAt = now
				local under = surface(line, line.Y - lift + 1.5)
				local want = if under
						and math.abs(under + lift - line.Y) <= CatWalkOut.FOLLOW
					then under + lift
					else line.Y
				ground = want
			end
			local dt = now - (lastFrame or now)
			lastFrame = now
			local was = level
			local y = if was
				then was + (ground - was) * (1 - math.exp(-CatWalkOut.FLOOR_RATE * dt))
				else ground
			level = y
			cf = CFrame.new(Vector3.new(line.X, y + bob, line.Z)) * facing
		end
		copy:PivotTo(cf)
		if #legs > 0 and hop >= 1 and walk < 1 then
			local walked = t - CatWalkOut.HOP_SECONDS
			for _, leg in legs do
				local swing = CatWalkOut.legAngle(walked, leg.phase)
				leg.model:PivotTo(
					cf
						* CFrame.new(leg.hip)
						* CFrame.Angles(swing, 0, 0)
						* CFrame.new(-leg.hip)
						* leg.rest
				)
			end
		end
		if seen ~= lastSeen then -- the hop and most of the walk stay at 0: nothing to write
			lastSeen = seen
			fade(parts, seen)
		end
		if walk >= 1 and seen >= 1 then
			finish()
		end
	end)
end

return CatWalkOut
