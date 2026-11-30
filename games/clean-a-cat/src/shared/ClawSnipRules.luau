--!strict
-- ClawSnipRules: the claw step as taps (switch clawSnip, issue 1262). Derek, 2026-11-29: "the trimming claws minigame
-- needs fixing also it makes no sense". Design-Agent's spec on the issue: the camera moves in on the front paws, each
-- claw tip shows a pulsing yellow dot, a tap on a claw snips it at once (no holds), the meter fills one claw at a time,
-- the camera eases to the second paw, a miss wobbles the nearest dot, and the right trigger snips the claw nearest the
-- middle of the screen. Pure: ScrubController and Spa/WashView use it; specs cover it.
local ClawSnipRules = {}

ClawSnipRules.FLAG = "clawSnip"
ClawSnipRules.TAP_RADIUS = 60 -- pixels from a paw's dot that still snip its next claw (Design: a generous 44 px target)
ClawSnipRules.HINT_AFTER = 4 -- seconds with no snip before the show-how hand taps the next claw
-- Sync on #1319: at 4.5 studs both front paws sat in one shot and the claws 7 to 8 px apart; about 2 frames one paw
-- Sync on #1319 (build 1710714): at 2.2 studs and aimed at the claw tips the close-up framed the tub water with the
-- legs cut off at the top, so it now stands a little further back and aims a little above the tips: the paw and the
-- lower leg fill the shot, not the water.
-- Sync's live tune on #1319 then found the claws under the water in every pair tried, so the water turns see-through
-- for the close-up (ScrubController) and the camera comes in close: Review-QA's pick, 1.6 and 0.6.
ClawSnipRules.CLOSE_DISTANCE = 1.6 -- studs from the paw to the camera in the close-up
ClawSnipRules.CLOSE_LIFT = 0.6 -- studs the close-up sits above the paw, so it looks down past the tub's rim
ClawSnipRules.CLOSE_AIM_UP = 0.4 -- studs above the claw tips the close-up looks at
ClawSnipRules.GLIDE = true -- the close-up eases in, between paws and out, even when the wash screen cuts its other moves

-- The index in `points` (screen points of the claws still long) nearest `at`, and how far it is; nil for none.
-- With `radius`, only a point within it counts.
function ClawSnipRules.nearest(points: { Vector2 }, at: Vector2, radius: number?): (number?, number)
	local best: number? = nil
	local bestDistance = math.huge
	for index, point in points do
		local distance = (point - at).Magnitude
		if distance < bestDistance and (radius == nil or distance <= radius) then
			best = index
			bestDistance = distance
		end
	end
	return best, bestDistance
end

-- Where the close-up camera stands for a paw at `target`, seen from the side the wide shot stands on (`from`, the
-- wide shot's position): CLOSE_DISTANCE along the floor toward `from` and CLOSE_LIFT above the paw. A `from` straight
-- above the paw looks from +Z.
function ClawSnipRules.closeEye(target: Vector3, from: Vector3): Vector3
	local flat = Vector3.new(from.X - target.X, 0, from.Z - target.Z)
	local dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
	return target + dir * ClawSnipRules.CLOSE_DISTANCE + Vector3.yAxis * ClawSnipRules.CLOSE_LIFT
end

-- The point the close-up looks at for a paw whose claw tips centre on `target`: CLOSE_AIM_UP above them.
function ClawSnipRules.closeAim(target: Vector3): Vector3
	return target + Vector3.yAxis * ClawSnipRules.CLOSE_AIM_UP
end

-- Is the show-how hand due: the claw step has waited `idle` seconds since its start or the last snip?
function ClawSnipRules.hintDue(idle: number): boolean
	return idle == idle and idle >= ClawSnipRules.HINT_AFTER
end

return table.freeze(ClawSnipRules)
