--!strict
-- TakeFaceRules: the Take button goes to the counter cat the player stands in front of and faces (switch takeFace,
-- issue 3732). Derek 2026-12-21: "the take button feels too sticky to last cat I am clearly infront of the one on the
-- right but its still hovering the left".
--
-- What made it: TakeSteadyRules.pick moves the pick only when another cat is MARGIN (2) studs nearer, and
-- CarryController measured straight-line distance from the player's root to each cat's tap box. The box sits above
-- the root, so that height shrinks the gap between two neighbouring cats: standing right in front of one, 3 studs
-- flat from it and 5 from its neighbour, with the box a stud up the gap is under 2, and the last cat kept the button.
-- With the switch on CarryController measures `score` (flat distance plus a small cost for a cat off to the side of
-- where the character faces) and moves the pick at MARGIN. Pure, so tests/specs covers it.
local TakeFaceRules = {}

TakeFaceRules.FLAG = "takeFace"
TakeFaceRules.NEEDS = "takeSteady"
-- studs: the button moves to another cat once that one scores this much less than the cat that has it; small, so a
-- step over moves it, but not nothing, so it does not flick back and forth when the player stands between two cats
TakeFaceRules.MARGIN = 0.6
-- studs added for a cat right behind the player; half of it for one straight to the side, none for one ahead
TakeFaceRules.FACE = 1.5

-- The score of a cat whose tap box is at `at`, for a player standing at `from` facing `facing` (the character's look
-- direction): the distance along the floor plus up to FACE for a cat not ahead. Lower is better.
function TakeFaceRules.score(at: Vector3, from: Vector3, facing: Vector3?): number
	local flat = Vector3.new(at.X - from.X, 0, at.Z - from.Z)
	local away = flat.Magnitude
	if facing == nil or away < 1e-3 then
		return away
	end
	local look = Vector3.new(facing.X, 0, facing.Z)
	if look.Magnitude < 1e-3 then
		return away
	end
	local ahead = look.Unit:Dot(flat.Unit) -- 1 ahead, 0 to the side, -1 behind
	return away + TakeFaceRules.FACE * (1 - ahead) / 2
end

return TakeFaceRules
