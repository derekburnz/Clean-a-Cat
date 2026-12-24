--!strict
-- GoCatRules: which waiting cat a wash goal's Go points at (switch goRealCat, issue 4292; Derek 2026-12-24, on the goal
-- "Wash 2 muddy cats": "it just points blanky to no cat"). Go's arrow was put on the counter's first mat whatever sat
-- there, so with that mat empty and cats on the others it pointed at nothing. With the switch on the arrow is only ever
-- on a cat that sits on the counter and can be taken: the front one, or the muddy one a goal asks for. With none there
-- is no arrow until one sits down. GuideController draws it from CarryController.goCats. Pure, so
-- tests/specs/GoCatRules.spec.luau covers it.
local GoCatRules = {}

GoCatRules.FLAG = "goRealCat"
GoCatRules.MOVED = 0.5 -- studs: the arrow moves when its cat's seat is this far from where it points

export type Cat = {
	place: number, -- its counter place, 1 the front
	at: Vector3, -- where it sits
	ready: boolean, -- the player can take it now
}

-- Where the arrow goes: the cat at place `wanted` when it can be taken, else the one nearest the front that can, or
-- nil with none.
function GoCatRules.pick(cats: { Cat }, wanted: number?): Vector3?
	local best: Cat? = nil
	for _, cat in cats do
		if cat.ready then
			if cat.place == wanted then
				return cat.at
			end
			if best == nil or cat.place < best.place then
				best = cat
			end
		end
	end
	return if best then best.at else nil
end

-- Whether an arrow at `shown` (nil: none) has to be drawn again for a pick at `now`.
function GoCatRules.moved(shown: Vector3?, now: Vector3): boolean
	return shown == nil or (now - shown).Magnitude > GoCatRules.MOVED
end

return table.freeze(GoCatRules)
