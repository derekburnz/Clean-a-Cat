--!strict
-- PetBesideRules: where a helper's pet stands while the helper washes at their stand (switch petBeside, issue 3412;
-- Derek on 2026-12-16: "make the helpers pets stand at their sides when washing not sides of the tub"). The helper
-- faces the tub, so a pet at the helper's side and a little behind stays clear of the tub. Pure: no CFrame and no
-- Instance, so the specs can run it. PetController reads it.
--
-- API
--   PetBesideRules.FLAG
--   PetBesideRules.beside(pos, look, floorY, second) -> (Vector3, Vector3)   the spot on the floor at the helper's
--                                                    side (right for the first pet, left for a second) and the way
--                                                    to face (the helper's own way)
local PetBesideRules = {}

PetBesideRules.FLAG = "petBeside"
PetBesideRules.SIDE = 2.2 -- studs to the helper's side
PetBesideRules.BACK = 0.6 -- studs behind the helper, away from the tub they face

function PetBesideRules.beside(
	pos: Vector3,
	look: Vector3,
	floorY: number,
	second: boolean
): (Vector3, Vector3)
	local flat = Vector3.new(look.X, 0, look.Z)
	local ahead = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-ahead.Z, 0, ahead.X)
	local side = if second then -PetBesideRules.SIDE else PetBesideRules.SIDE
	local at = Vector3.new(pos.X, floorY, pos.Z) - ahead * PetBesideRules.BACK + right * side
	return at, ahead
end

return PetBesideRules
