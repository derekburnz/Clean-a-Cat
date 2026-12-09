--!strict
-- PetFollow: a helper's pet follows its helper around (switch helperPetFollow, issue 1861; Derek on 2026-12-06: "make
-- helpers pets also follow them around not just stay stagnant at the station"). Client only and cosmetic, like every
-- Effect. PetController asks PetFollow.target for a worker slot's pet each frame: while the helper is away from their
-- stand (HelperFetchController walking them to the counter and back) the pet trails a step behind and to the side of
-- them, on the floor, and walks there in PetGait's gait; once the helper is back at the stand it goes back to its spot
-- beside the stand and stands there breathing, as before.
--
-- API
--   PetFollow.FLAG
--   PetFollow.target(owner, id, second, home) -> CFrame?   where the pet should stand now, or nil to keep `home`
--   PetFollow.behind(pos, look, floorY, second) -> (Vector3, Vector3)   a step behind the helper on the floor, and the
--                                                        way to face (pure)
--   PetFollow.away(staff, rest) -> boolean                 whether the helper is off their stand (pure)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local PetFollow = {}

PetFollow.FLAG = "helperPetFollow"
PetFollow.AWAY = 2.5 -- studs, flat: a helper further than this from their stand spot is walking somewhere
PetFollow.BACK = 2.4 -- studs behind the helper
PetFollow.SIDE = 1.4 -- studs to the side (right for the first pet, left for a second)
PetFollow.SCALE = 1.25 -- issue 2352: the walking pet is drawn this much bigger than its PetScale, so it is easy to see
local STAFF_PREFIX = "CleanACat_NPC_Staff_"

-- Where a pet stands a step behind and to the side of a helper at `pos` facing `look`, on the floor at `floorY`, and
-- the flat way it faces (pure: no CFrame, so the specs can run it).
function PetFollow.behind(
	pos: Vector3,
	look: Vector3,
	floorY: number,
	second: boolean
): (Vector3, Vector3)
	local flat = Vector3.new(look.X, 0, look.Z)
	local ahead = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-ahead.Z, 0, ahead.X)
	local side = if second then -PetFollow.SIDE else PetFollow.SIDE
	local at = Vector3.new(pos.X, floorY, pos.Z) - ahead * PetFollow.BACK + right * side
	return at, ahead
end

-- Whether a helper at `staff` is off their stand, whose spot is `rest` (flat distance over AWAY).
function PetFollow.away(staff: Vector3, rest: Vector3): boolean
	return Vector3.new(staff.X - rest.X, 0, staff.Z - rest.Z).Magnitude > PetFollow.AWAY
end

-- The helper `id`'s staff model in `owner`'s plot, and the stand spot it rests at, or nil.
local function staffOf(owner: Player, id: string): (Model?, Vector3?)
	local slot = SpaLayout.slotOf(owner)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(WorkerRules.FOLDER) else nil
	local station = if folder then folder:FindFirstChild(id) else nil
	if station == nil or not station:IsA("Model") then
		return nil, nil
	end
	local staff = station:FindFirstChild(STAFF_PREFIX .. id)
	if staff == nil or not staff:IsA("Model") then
		return nil, nil
	end
	local spot = station:FindFirstChild("WorkerSpot", true)
	local rest: Vector3? = if spot and spot:IsA("Attachment")
		then (spot :: Attachment).WorldPosition
		else (station :: Model):GetPivot().Position
	return staff :: Model, rest
end

-- Where the pet in worker `id`'s slot (`second` for its second slot) should stand now: a step behind the helper while
-- they are away from their stand, else nil, and the caller keeps `home`, its spot beside the stand.
function PetFollow.target(owner: Player, id: string, second: boolean, home: CFrame): CFrame?
	local staff, rest = staffOf(owner, id)
	if staff == nil or rest == nil then
		return nil
	end
	local at = staff:GetPivot()
	if not PetFollow.away(at.Position, rest) then
		return nil
	end
	local spot, ahead = PetFollow.behind(at.Position, at.LookVector, home.Position.Y, second)
	return CFrame.lookAt(spot, spot + ahead)
end

return PetFollow
