--!strict
-- SprayFirstRules (switch sprayFirst, issue 3905). Derek, 2026-12-22: "the spray step should come before the bow and
-- its also not obvious its started". With the switch on, a cat that gets the perfume (LaterStepRules.perfumed,
-- DirtStepRules.perfumes) gets it once he is brushed and dry, then the bow, then the photo. The bottle comes in beside
-- him as the step starts, bobs and puffs mist by itself until the first press, so the step shows it has begun even
-- with Hints off. The perfume is only a look on the player's device, so the server's order (bow, photo), its checks and
-- its pay do not change. Pure, so tests/specs/SprayFirstRules.spec.luau covers it; ScrubController runs the step,
-- Spa/ToolOnCat holds the bottle and UI/HUD draws the order.
local SprayFirstRules = {}

SprayFirstRules.FLAG = "sprayFirst"
SprayFirstRules.PLAN = "sprayFirst" -- in a wash's plan (ScrubController.plan) while the perfume comes before the bow
SprayFirstRules.PUFF_EVERY = 1.2 -- seconds between the waiting bottle's puffs; the first comes as the step starts
SprayFirstRules.BOB = 0.1 -- studs the waiting bottle bobs each way
SprayFirstRules.BOB_SECONDS = 1.4
SprayFirstRules.SIDE = 0.3 -- of the cat's width: how far to the screen's right of his middle it aims, off his face

-- The step bar's order: `order` (places in `stages`, LaterStepRules.barOrder's answer) with the perfume moved to just
-- before the bow when `first`; else, or with either one missing, as it is.
function SprayFirstRules.order(order: { number }, stages: { string }, first: boolean): { number }
	local out = table.clone(order)
	local perfume = table.find(stages, "perfume")
	local bow = table.find(stages, "fluffed")
	if not first or perfume == nil or bow == nil then
		return out
	end
	local from = table.find(out, perfume)
	local to = table.find(out, bow)
	if from == nil or to == nil or from < to then
		return out
	end
	table.remove(out, from)
	table.insert(out, to, perfume)
	return out
end

-- Is a puff due `t` seconds into the wait, with `puffs` given so far?
function SprayFirstRules.puffDue(t: number, puffs: number): boolean
	return t == t and t >= puffs * SprayFirstRules.PUFF_EVERY
end

-- How far up the waiting bottle is, in studs, `t` seconds in; `still` (Reduced Motion) holds it.
function SprayFirstRules.bob(t: number, still: boolean): number
	if still or t ~= t or math.abs(t) == math.huge then
		return 0
	end
	return SprayFirstRules.BOB * math.sin(t / SprayFirstRules.BOB_SECONDS * 2 * math.pi)
end

-- The spot on the cat the waiting bottle aims at: from the middle of his box, out to his side that faces the camera
-- and a little to the screen's right. `size` is his box's size, `look` where the camera looks and `right` its right.
function SprayFirstRules.spot(
	middle: Vector3,
	size: Vector3,
	look: Vector3,
	right: Vector3
): Vector3
	local flat = Vector3.new(-look.X, 0, -look.Z)
	local front = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zero
	return middle
		+ front * (math.min(size.X, size.Z) / 2)
		+ right * (math.min(size.X, size.Z) * SprayFirstRules.SIDE)
end

return table.freeze(SprayFirstRules)
