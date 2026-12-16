--!strict
-- ClipStayRules (switch clipStay, issue 3325; Derek on dev, 2026-12-16: "the clipping tool model for the nails is a
-- little wonky in which direction its facing and only showing briefly when clicked"). What was wrong: the clipper was
-- only put on a claw at the tap, the next pointer move took it away or laid it at the pointer, and with clipSide it
-- lay sideways along the row of claws, over the claw's neighbours. With the switch on it stays for the whole step:
-- flat to the screen, its grip toward the bottom of the screen (the player's thumb), its jaw REST studs under the
-- next claw so the claw stays in sight; a tap moves it onto the claw for BITE seconds while its jaws close, then it
-- moves to the next claw. Pure: Spa/ToolOnCat builds the frame, ScrubController times it; a spec covers it.
local ClipStayRules = {}

ClipStayRules.FLAG = "clipStay"
ClipStayRules.REST = 0.12 -- studs down the screen from the claw to the resting jaw
ClipStayRules.BITE = 0.26 -- seconds the clipper stays on a snipped claw before it moves on
ClipStayRules.JAW = 0.2 -- seconds its jaws stay closed (0.12 without the switch)

export type Pose = { at: Vector3, x: Vector3, y: Vector3, z: Vector3 }

-- a × b, spelled out: the spec runner's Vector3 has no Cross
local function cross(a: Vector3, b: Vector3): Vector3
	return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end

local function unit(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-4 and v.Magnitude == v.Magnitude then v.Unit else fallback
end

-- The clipper's Tip frame for a claw at `claw`, seen by a camera looking along `look` with `up` its up: +Y at the
-- camera (the flat of the jaws faces the player), +Z (the grip) down the screen, the Tip on the claw while `biting`
-- and REST under it otherwise. Always a right-handed, unit frame, whatever the camera gives.
function ClipStayRules.pose(claw: Vector3, look: Vector3, up: Vector3, biting: boolean): Pose
	local y = -unit(look, -Vector3.zAxis)
	local flatUp = up - y * up:Dot(y)
	local screenUp = unit(flatUp, unit(Vector3.yAxis - y * y.Y, Vector3.xAxis))
	local z = -screenUp
	local x = cross(y, z)
	return {
		at = if biting then claw else claw + z * ClipStayRules.REST,
		x = x,
		y = y,
		z = z,
	}
end

-- The first claw still long, as ScrubController orders them: `paws` lists each paw's claws, true while long, and
-- `done[paw]` a paw already clipped. (paw, claw) or nil.
function ClipStayRules.nextClaw(paws: { { boolean } }, done: { boolean }?): (number?, number?)
	for pawIndex, claws in paws do
		if done and done[pawIndex] then
			continue
		end
		for clawIndex, long in claws do
			if long then
				return pawIndex, clawIndex
			end
		end
	end
	return nil, nil
end

return table.freeze(ClipStayRules)
