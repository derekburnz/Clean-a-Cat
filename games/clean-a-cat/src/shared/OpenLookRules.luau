--!strict
-- OpenLookRules: after the kitten's wash the camera comes back facing the spa's front, the counter and the door
-- (switch openLook, issue 4483, docs/playtests/2026-12-25-minutes-one-to-three.md).
--
-- What made it: the player walks in from the street toward the tub, so their camera looks at the back wall, and after
-- the wash it went back to that same look. The first customer waits at the counter behind it by then, so the first
-- thing a player saw of their open spa was an empty room and an arrow at the screen's edge. The camera already glides
-- from the wash back to the player on "Open the spa!"; with the switch on that glide ends facing the other way. It
-- never turns while the player has the controls (Derek, 2026-11-23: no camera turning by itself), and only this once.
-- Pure, so tests/specs/OpenLookRules.spec.luau covers it; OpeningController asks for it, Spa/WashView glides there.
local OpenLookRules = {}

OpenLookRules.FLAG = "openLook"
OpenLookRules.HEAD = 1.5 -- studs over the root part: what Roblox's own camera looks at
OpenLookRules.NEAR = 4 -- studs: the least the camera stands off, however close the wall behind is
OpenLookRules.WALL = 1 -- studs kept to that wall
-- degrees down: the player's own tilt, kept between these so the counter is in the picture
OpenLookRules.TILT = table.freeze({ least = 10, most = 25 })

local function flat(v: Vector3): Vector3?
	local on = Vector3.new(v.X, 0, v.Z)
	return if on.Magnitude > 0.05 then on.Unit else nil
end

-- The way to look from `head` to have every one of `spots` in the picture: the middle of the way to each. Nil when
-- there is none (no spot, or they lie on opposite sides).
function OpenLookRules.toward(head: Vector3, spots: { Vector3 }): Vector3?
	local sum = Vector3.zero
	for _, spot in spots do
		local way = flat(spot - head)
		if way then
			sum += way
		end
	end
	return flat(sum)
end

-- The look (a unit vector) along `way` with the tilt of the player's own look `was`.
function OpenLookRules.look(way: Vector3, was: Vector3): Vector3
	local down = math.deg(math.asin(math.clamp(-was.Unit.Y, -1, 1)))
	local tilt = math.rad(math.clamp(down, OpenLookRules.TILT.least, OpenLookRules.TILT.most))
	return (way * math.cos(tilt) - Vector3.yAxis * math.sin(tilt)).Unit
end

-- Studs the camera stands behind `head`: as far as it did (`was`), or up to the wall `wall` studs behind.
function OpenLookRules.distance(was: number, wall: number?): number
	local far = if wall then math.min(was, wall - OpenLookRules.WALL) else was
	return math.max(far, OpenLookRules.NEAR)
end

return table.freeze(OpenLookRules)
