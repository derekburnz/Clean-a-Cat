--!strict
-- PerfumeNearRules (switch perfumeNear, issue 3328; Derek on dev, 2026-12-16: "the perfume step doesn't even have it
-- pointed properly or follow mouse properly and make it so you need to click relatively close to the cat at least").
-- What was wrong: perfumeAim built the bottle's frame with the nozzle's X as the bottle's "down", but the model's
-- nozzle has +Y along the spray, +Z up the bottle and +X to its side (assets/clean-a-cat/blender/tools.py), so the
-- bottle lay on its side; on the cat it stood 2.2 studs off the touch and beside him it took the shower's pose, so it
-- jumped between two holds as the pointer crossed his edge; and a press sprayed within 0.8 of his biggest size from
-- his middle, most of a phone's screen. With the switch on: one pose everywhere (upright, BACK studs toward the camera
-- and SIDE to the screen's right of the pointer's spot, the nozzle at that spot), and a press sprays on the cat or
-- within NEAR of his biggest size from his middle. Pure; Spa/ToolOnCat and ScrubController use it; a spec covers it.
local PerfumeNearRules = {}

PerfumeNearRules.FLAG = "perfumeNear"
PerfumeNearRules.NEAR = 0.6 -- of the cat's biggest size, from his middle: 0.5 is his box's edge
PerfumeNearRules.BACK = 1.1 -- studs toward the camera from the pointer's spot
PerfumeNearRules.SIDE = 0.45 -- studs to the screen's right, so the bottle is beside the finger, not under it
PerfumeNearRules.RISE = 0.2 -- studs up, so it sprays a little down at him

export type Pose = { at: Vector3, x: Vector3, y: Vector3, z: Vector3 }

-- a × b, spelled out: the spec runner's Vector3 has no Cross
local function cross(a: Vector3, b: Vector3): Vector3
	return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end

local function unit(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-4 and v.Magnitude == v.Magnitude then v.Unit else fallback
end

-- Does a press spray: it is on the cat (`onCat`), or its ray passes `miss` studs from his middle and he is `biggest`
-- studs on his longest side.
function PerfumeNearRules.sprays(onCat: boolean, miss: number, biggest: number): boolean
	if onCat then
		return true
	end
	if miss ~= miss or biggest ~= biggest or biggest <= 0 then
		return false
	end
	return miss <= biggest * PerfumeNearRules.NEAR
end

-- The nozzle's frame for the pointer's spot `spot`, with the camera looking along `look` and `right` its right: +Y
-- (the spray) at the spot, +Z (the bottle's up) as near world up as the aim allows, +X to the bottle's side.
function PerfumeNearRules.pose(spot: Vector3, look: Vector3, right: Vector3): Pose
	local back = unit(Vector3.new(-look.X, 0, -look.Z), Vector3.zAxis)
	local side = unit(Vector3.new(right.X, 0, right.Z), Vector3.xAxis)
	local from = spot
		+ back * PerfumeNearRules.BACK
		+ side * PerfumeNearRules.SIDE
		+ Vector3.yAxis * PerfumeNearRules.RISE
	local y = unit(spot - from, -back)
	local z = unit(Vector3.yAxis - y * y.Y, back)
	return { at = from, x = cross(y, z), y = y, z = z }
end

return table.freeze(PerfumeNearRules)
