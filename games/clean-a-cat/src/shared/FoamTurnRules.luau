--!strict
-- FoamTurnRules (switch foamTurn, issue 3736; Derek on dev, 2026-12-21: "during foam up step should turn cat so you
-- foam the sides not just teleport the foam onto back/sides of cat from front"). Before, the Foam up coat grew round
-- the rub and then in the wrap's own order over the whole cat, so foam appeared on his back and far side while the
-- player only rubbed his front, and washSides turned him once, a quarter, half way. With the switch on he turns a
-- quarter TURNS times over the bar (at a quarter, a half and three quarters), so each side comes round to be foamed,
-- and the coat grows on the side facing the camera first: past the clumps round the rub, the rest go in order of how
-- much they face the camera, so nothing pops in on a side the player cannot see. Pure; ScrubController and
-- Effects/FoamCoat use it; a spec covers it.
local FoamTurnRules = {}

FoamTurnRules.FLAG = "foamTurn"
FoamTurnRules.TURNS = 3 -- quarter turns over the lather's bar: front, side, back, other side

-- How many times the lather turns him: TURNS with the switch `on`, else `base` (washSides' own count).
function FoamTurnRules.turns(on: boolean, base: number): number
	return if on then FoamTurnRules.TURNS else base
end

-- How much a clump `offset` from the cat's middle faces the camera along `toCamera` (any length): 1 straight at it,
-- -1 straight away, 0 on a bad or zero offset. Flat: the height does not count.
function FoamTurnRules.facing(offset: Vector3, toCamera: Vector3): number
	local a = Vector3.new(offset.X, 0, offset.Z)
	local b = Vector3.new(toCamera.X, 0, toCamera.Z)
	local la, lb = a.Magnitude, b.Magnitude
	if la < 1e-4 or lb < 1e-4 or la ~= la or lb ~= lb then
		return 0
	end
	return (a.X * b.X + a.Z * b.Z) / (la * lb)
end

return table.freeze(FoamTurnRules)
