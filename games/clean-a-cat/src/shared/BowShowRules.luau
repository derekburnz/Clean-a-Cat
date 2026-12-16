--!strict
-- BowShowRules (switch bowShow, issue 3326; Derek on dev, 2026-12-16: "the bow should be highlighted outline so it
-- knows where to grab it from and when picked up where to drag"). The bow step already had two yellow outlines, both
-- on at once and both thin: the bow's own edge on the table (bowTableSeen) and a see-through copy on the cat's head
-- (bowGuide). With the switch on only one of them is bold at a time, so the eye is led: first the bow to grab (solid
-- outline, soft yellow fill, an arrow bobbing over it), then, while it is held, the spot on the cat (solid outline,
-- brighter fill, a pulsing ring round it, brightest with the bow over it). Pure numbers; Spa/BowGuide and Spa/BowTable
-- draw them, and a spec covers them.
local BowShowRules = {}

BowShowRules.FLAG = "bowShow"
BowShowRules.PERIOD = 1 -- seconds a pulse takes: one a second, far under three flashes a second
BowShowRules.ARROW_PX = 34 -- the arrow's size on the screen
BowShowRules.ARROW_BOB = 0.18 -- studs the arrow bobs
BowShowRules.RING_PX = 6 -- the ring's line on the screen

export type Look = {
	fill: number, -- the Highlight's FillTransparency
	edge: number, -- its OutlineTransparency
	ghost: number?, -- the see-through bow's own Transparency (the spot on the cat only)
	mark: boolean, -- the arrow (the bow) or the ring (the spot) shows
}

-- The pulse `t` seconds in, 0 to 1; 0.5 held for Reduced Motion (`still`). Never NaN.
function BowShowRules.wave(t: number, still: boolean): number
	if still or t ~= t or math.abs(t) == math.huge then
		return 0.5
	end
	return 0.5 - 0.5 * math.cos(t / BowShowRules.PERIOD * 2 * math.pi)
end

-- The bow on the table: bold until it is picked up (`held`), nothing while it is in the hand.
function BowShowRules.bow(held: boolean, wave: number): Look
	if held then
		return { fill = 1, edge = 1, mark = false }
	end
	return { fill = 0.45 + 0.25 * wave, edge = 0, mark = true }
end

-- The spot on the cat: faint until the bow is picked up, bold while it is held, brightest with the bow `over` it.
function BowShowRules.spot(held: boolean, over: boolean, wave: number): Look
	if not held then
		return { fill = 0.9, edge = 0.55, ghost = 0.8, mark = false }
	end
	if over then
		return { fill = 0.2, edge = 0, ghost = 0.35, mark = true }
	end
	return { fill = 0.35 + 0.25 * wave, edge = 0, ghost = 0.5, mark = true }
end

return table.freeze(BowShowRules)
