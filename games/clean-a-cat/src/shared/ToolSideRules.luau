--!strict
-- ToolSideRules (switch toolSides, issue 3736; Derek on dev, 2026-12-21: "also make blow dryer move to not just right
-- side but left also", "same with perfume", "and make sure they angle correctly"). The hand Blow Dryer and the
-- perfume bottle were always held on the screen's right of the spot they work on, so a press on the cat's left half
-- had the tool reach across him from the right. With the switch on each picks its side from where the press is: on
-- the cat's left half it comes from the left, on his right half from the right, and its nozzle still points at the
-- spot (the callers aim it there). A dead band in his middle keeps the side it had, so a press moving across the
-- middle does not make the tool flip back and forth. Pure; Spa/HandDryer and Spa/ToolOnCat use it; a spec covers it.
local ToolSideRules = {}

ToolSideRules.FLAG = "toolSides"
ToolSideRules.BAND = 0.15 -- of the cat's half size, each side of his middle, where the side does not change

-- The side for a press `offset` studs to the screen's right of the cat's middle (negative: to his left), with `half`
-- his half size and `was` the side it had (1 right, -1 left). Always 1 or -1; any bad number keeps `was`.
function ToolSideRules.side(offset: number, half: number, was: number): number
	local keep = if was < 0 then -1 else 1
	if offset ~= offset or half ~= half or math.abs(offset) == math.huge then
		return keep
	end
	local band = math.max(half, 0) * ToolSideRules.BAND
	if offset > band then
		return 1
	elseif offset < -band then
		return -1
	end
	return keep
end

-- The screen's right as the tool is held: `right` as it is on the right side, turned round on the left.
function ToolSideRules.right(right: Vector3, side: number): Vector3
	return if side < 0 then -right else right
end

return table.freeze(ToolSideRules)
