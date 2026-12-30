--!strict
-- FuseCheerRules (issue 3886, switch fuseCheer; the bug run of 2026-12-22: "Three pets vanish and the new one lands at
-- the bottom of the list, off screen. Nothing was seen"): the numbers of the short moment the Pets window shows when a
-- fuse lands (UI/FuseCheer): the new pet's picture pops in over the lists with a gold burst, its new star lands on its
-- row of stars, and the moment fades by itself; then the list stands at the new pet's tile, which wears a gold ring
-- for a while. Fuse all gets ONE moment with the best pets it made side by side, never one per pet. Pure, so
-- tests/specs/FuseCheerRules.spec.luau covers it.
local FuseCheerRules = {}

FuseCheerRules.FLAG = "fuseCheer"
-- (issue 5339, Derek 2026-12-30: "Don't make pet menu go to the nearest fuse if there's one that has to be fused. Leave
-- it at the top, and also don't extend boxes for fuse.") A fuse does not move the pets list, which opens at its top,
-- and Fuse is a small button in a tile's corner.
FuseCheerRules.CALM_FLAG = "fuseCalm"
FuseCheerRules.MOST = 4 -- pets in one moment (the server sends the best four of a Fuse all: PetService MAX_STAR_UPS)
FuseCheerRules.GATHER = 0.12 -- seconds the window waits for the other PetFused of one Fuse all
FuseCheerRules.POP = 0.26 -- seconds a card takes to pop in
FuseCheerRules.POP_OVER = 1.12 -- the size it swings to before it settles at 1
FuseCheerRules.STAGGER = 0.08 -- seconds between one card's start and the next
FuseCheerRules.STAR_AT = 0.3 -- seconds after its card starts that the new star lands
FuseCheerRules.STAR = 0.34 -- seconds the star takes to land
FuseCheerRules.STAR_OVER = 1.6 -- the size the star lands from
FuseCheerRules.HOLD = 1.15 -- seconds the last card stands, from its start, before the moment fades
FuseCheerRules.OUT = 0.2 -- seconds of the fade
FuseCheerRules.MARK = 2.6 -- seconds the new pet's tile keeps its gold ring after the moment
FuseCheerRules.MARK_BEATS = 2 -- times the ring beats (its gold deepens) in that time
FuseCheerRules.SCROLL = 0.25 -- seconds the list takes to reach the new pet's tile

export type Pet = { id: number, kind: string, star: number }

-- The pets one moment shows, from the PetFused the window gathered: each pet once at its highest star, the highest
-- star first (then the first told), at most MOST.
function FuseCheerRules.pick(told: { Pet }): { Pet }
	local best: { [number]: Pet } = {}
	local order: { number } = {}
	for _, pet in told do
		local had = best[pet.id]
		if had == nil then
			table.insert(order, pet.id)
			best[pet.id] = pet
		elseif pet.star > had.star then
			best[pet.id] = pet
		end
	end
	local place: { [number]: number } = {}
	local out: { Pet } = {}
	for index, id in order do
		place[id] = index
		table.insert(out, best[id])
	end
	table.sort(out, function(a: Pet, b: Pet): boolean
		if a.star ~= b.star then
			return a.star > b.star
		end
		return place[a.id] < place[b.id]
	end)
	for index = #out, FuseCheerRules.MOST + 1, -1 do
		out[index] = nil
	end
	return out
end

-- Card `index` (from 1) at `t` seconds of the moment: its size (0 before its start, swinging past 1 to POP_OVER and
-- settling at 1) and whether it shows yet.
function FuseCheerRules.cardAt(t: number, index: number): (number, boolean)
	local u = (t - (index - 1) * FuseCheerRules.STAGGER) / FuseCheerRules.POP
	if u < 0 then
		return 0, false
	end
	if u >= 1 then
		return 1, true
	end
	if u < 0.6 then
		local k = u / 0.6
		return 0.6 + (FuseCheerRules.POP_OVER - 0.6) * (1 - (1 - k) * (1 - k)), true
	end
	local k = (u - 0.6) / 0.4
	return FuseCheerRules.POP_OVER + (1 - FuseCheerRules.POP_OVER) * k, true
end

-- The new star of card `index` at `t` seconds: its size (from STAR_OVER down to 1) and whether it shows yet.
function FuseCheerRules.starAt(t: number, index: number): (number, boolean)
	local began = (index - 1) * FuseCheerRules.STAGGER + FuseCheerRules.STAR_AT
	local u = (t - began) / FuseCheerRules.STAR
	if u < 0 then
		return FuseCheerRules.STAR_OVER, false
	end
	if u >= 1 then
		return 1, true
	end
	local k = 1 - (1 - u) * (1 - u)
	return FuseCheerRules.STAR_OVER + (1 - FuseCheerRules.STAR_OVER) * k, true
end

-- When the moment for `count` cards starts to fade, and when it is over, in seconds.
function FuseCheerRules.fadeAt(count: number): number
	return (math.max(count, 1) - 1) * FuseCheerRules.STAGGER + FuseCheerRules.HOLD
end

function FuseCheerRules.total(count: number): number
	return FuseCheerRules.fadeAt(count) + FuseCheerRules.OUT
end

-- How much of the moment is seen at `t` seconds (1 until the fade, 0 once it is over).
function FuseCheerRules.seenAt(t: number, count: number): number
	local from = FuseCheerRules.fadeAt(count)
	if t <= from then
		return 1
	end
	if t >= FuseCheerRules.total(count) then
		return 0
	end
	return math.clamp(1 - (t - from) / FuseCheerRules.OUT, 0, 1)
end

-- The gold ring on the new pet's tile `t` seconds after it was put on: how much of it is seen (0 to 1) and how deep
-- its gold is drawn (0 at rest to 1 at the top of a beat). It beats MARK_BEATS times, then fades over the last
-- fifth of MARK. `still` (Reduced Motion): no beat, only the fade.
function FuseCheerRules.ringAt(t: number, still: boolean?): (number, number)
	if t < 0 or t >= FuseCheerRules.MARK then
		return 0, 0
	end
	local fadeFrom = FuseCheerRules.MARK * 0.8
	local seen = if t <= fadeFrom then 1 else 1 - (t - fadeFrom) / (FuseCheerRules.MARK - fadeFrom)
	if still then
		return seen, 0
	end
	local beat = FuseCheerRules.MARK * 0.8 / FuseCheerRules.MARK_BEATS
	local swell = if t < fadeFrom then math.sin(math.pi * ((t % beat) / beat)) else 0
	return seen, swell
end

-- Where a list stands so a tile is in its view: the canvas place (same unit as the arguments) for a tile from `top`
-- to `top + height` in a canvas `canvas` tall seen through a view `view` tall, now at `at`. A tile already whole in
-- view keeps the list where it is; else the tile comes to the middle of the view, as far as the canvas allows. A
-- tile taller than the view (a short phone) stands with its top at the view's top, so its picture and name show.
function FuseCheerRules.scrollFor(
	top: number,
	height: number,
	view: number,
	canvas: number,
	at: number
): number
	local most = math.max(0, canvas - view)
	if height >= view then
		return math.clamp(top, 0, most)
	end
	if top >= at - 0.5 and top + height <= at + view + 0.5 then
		return math.clamp(at, 0, most)
	end
	return math.clamp(top - (view - height) / 2, 0, most)
end

-- The side of each pet's picture, design px, for `count` cards in a room `roomW` by `roomH` design px: `base` where
-- that fits (each card is its picture and `gap` wide, with `under` px of stars and name under the picture), smaller
-- where the room is, never under `least`.
function FuseCheerRules.picSize(
	count: number,
	roomW: number,
	roomH: number,
	base: number,
	gap: number,
	under: number,
	least: number
): number
	local n = math.max(count, 1)
	local wide = roomW / n - gap
	local high = roomH - under
	return math.max(least, math.floor(math.min(base, wide, high)))
end

return FuseCheerRules
