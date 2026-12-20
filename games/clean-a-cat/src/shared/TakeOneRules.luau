--!strict
-- TakeOneRules: the take guide and the Take button name one cat (switch takeOne, issue 3629). Sync-Agent's Studio
-- check of 2026-12-20 (main 5e0db1ca9): three cats on the counter, the player about 5 studs from the middle one,
-- and the "Take the cat" finger pointed at the front cat while the Take button sat under the middle cat.
--
-- What made it: CarryController's takeSpot, which the finger (UI/HUD/ShowHow via FirstTaskController) and the
-- pickup pointer aim at, always gave counter place 1. The Take button (and the one enabled prompt key) is for the
-- cat takeSteady picked (TakeSteadyRules.pick: the nearest offered cat, kept until another is clearly nearer), and
-- with a served customer every counter place is offered. So once the player stood nearer another cat, the two named
-- different cats. With the switch on the guide aims at the picked cat; with none picked, at the front as before.
-- Pure, so tests/specs covers it.
local TakeOneRules = {}

TakeOneRules.FLAG = "takeOne"
TakeOneRules.NEEDS = "takeSteady"

-- The cat the take guide aims at: `picked` (the cat the Take button takes) when `on` (this switch and NEEDS) and
-- one is picked; else `front` (the cat at counter place 1, nil with none drawn).
function TakeOneRules.aim<K>(on: boolean, picked: K?, front: K?): K?
	if on and picked ~= nil then
		return picked
	end
	return front
end

return TakeOneRules
