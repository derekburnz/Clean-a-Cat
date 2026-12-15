--!strict
-- BarsNeverStickRules: the Brush and Foam bars never sit still while the player works on the cat (switch
-- barsNeverStick, issue 3179). Sync's round 4 timing run (PR 3178, docs/playtests/2026-12-15-wash-loop-timing-r4.md)
-- with stepsFinish on: the brush bar stopped at 67% or 83% for up to 5 steady strokes in three washes of five, and
-- the foam bar sat at 93% (13 of 14 puffs) until one more drag in two.
--
-- Why the brush stalled (replayed in tests/specs/BarsNeverStickRules.spec.luau): brushParts keeps the brushing in
-- separate pots, one for each part still to do and one for brushing on parts already done, and a stroke counts only
-- when one pot alone holds a stroke's worth. A stroke across the middle of the cat, once the Body is done, puts most
-- of its studs in the "done" pot (which with stepsFinish takes two strokes' worth while a part left is in view) and
-- a few in the Head's or the Paws' as it crosses them, so several strokes pass with no pot full. The studs past a
-- stroke's worth that came in while the gap between strokes ran were dropped too.
--
-- With the switch on:
--   * Brush: all brushing on the cat goes in one pot. Every stroke's worth of it is one stroke, for the part under
--     the brush if that is still to do, else the nearest part still to do. What is over after a stroke is kept (up
--     to CARRY strokes' worth), and so is what a lifted finger left. The bar also shows the pot between strokes, so
--     it moves with every drag. The strokes the step takes, the gap between two and the report to the server for
--     each are unchanged, so the server's checks see the same strokes no faster than before.
--   * Foam: the bar follows the rubbing itself, not the puff count, and is full at FOAM_FULL_AT of the step's
--     rubbing (the owner's rule for every bar, WashMeter: "make bar hit full around 90% done so people don't have to
--     get it perfect"). The puffs still to come pop in with the last one, so a drag that ends a puff short finishes.
--
-- Pure. ScrubController reads the foam half, Spa/BrushParts the brush half.
local BrushPartsRules = require(script.Parent:WaitForChild("BrushPartsRules"))

local BarsNeverStickRules = {}

BarsNeverStickRules.FLAG = "barsNeverStick"
BarsNeverStickRules.FOAM_FULL_AT = 0.9 -- share of the foam step's rubbing at which the bar is full
BarsNeverStickRules.CARRY = 1 -- strokes' worth of brushing kept over after a stroke, at most
BarsNeverStickRules.PARTIAL_MOST = 0.9 -- of one stroke: the most the bar shows of a stroke not yet counted

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

-- The foam

-- Puffs the cat should wear after `swirl` studs of rubbing, when the step takes `full` studs and `count` puffs: one
-- for each share, and all of them from FOAM_FULL_AT of the rubbing.
function BarsNeverStickRules.foamWant(swirl: number, full: number, count: number): number
	local all = math.max(math.floor(count), 0)
	if not finite(swirl) or swirl <= 0 or all == 0 then
		return 0
	end
	local need = math.max(full, 1e-3)
	if swirl >= need * BarsNeverStickRules.FOAM_FULL_AT - 1e-9 then
		return all
	end
	return math.clamp(math.floor(swirl / need * all), 0, all)
end

-- How full the foam bar is, 0 to 1, after `swirl` studs of a step that takes `full`.
function BarsNeverStickRules.foamFill(swirl: number, full: number): number
	if not finite(swirl) or swirl <= 0 then
		return 0
	end
	return math.clamp(swirl / (math.max(full, 1e-3) * BarsNeverStickRules.FOAM_FULL_AT), 0, 1)
end

-- The brush

-- The brush moved `travel` studs on the cat, where `strokeTravel` studs make a stroke. True when a stroke is ready
-- (it stays ready until `stroke`). Bad travel adds nothing; nothing is ready once the step is finished.
function BarsNeverStickRules.brush(
	state: BrushPartsRules.State,
	travel: number,
	strokeTravel: number
): boolean
	if BrushPartsRules.finished(state) then
		return false
	end
	if finite(travel) and travel > 0 then
		-- kept in strokes, and never more than the one that is ready plus what may be carried over
		state.pool = math.min(
			state.pool + travel / math.max(strokeTravel, 1e-3),
			1 + BarsNeverStickRules.CARRY
		)
	end
	return state.pool >= 1
end

-- The part a ready stroke is for: `under` (the part under the brush) when it is still to do, else the first of
-- `near` (this cat's parts, nearest the brush first) that is, else the first part still to do. Nil when the step is
-- finished.
function BarsNeverStickRules.pick(
	state: BrushPartsRules.State,
	under: string?,
	near: { string }?
): string?
	local left = BrushPartsRules.left(state)
	if under ~= nil and table.find(left, under) ~= nil then
		return under
	end
	if near ~= nil then
		for _, name in near do
			if table.find(left, name) ~= nil then
				return name
			end
		end
	end
	return left[1]
end

-- The ready stroke was counted for `part`. Returns true when that makes the part done (BrushPartsRules.stroke). One
-- stroke's worth leaves the pot; the rest stays for the next.
function BarsNeverStickRules.stroke(state: BrushPartsRules.State, part: string): boolean
	if state.strokes[part] == nil or BrushPartsRules.finished(state) then
		return false
	end
	local done = BrushPartsRules.stroke(state, part)
	state.pool = math.clamp(state.pool - 1, 0, BarsNeverStickRules.CARRY)
	return done
end

-- How full the brush bar is, 0 to 1: the strokes counted plus the share of the next one in the pot (PARTIAL_MOST of
-- a stroke at most, so only a counted stroke fills the bar).
function BarsNeverStickRules.brushFill(state: BrushPartsRules.State): number
	if BrushPartsRules.finished(state) then
		return 1
	end
	local part = math.clamp(state.pool, 0, BarsNeverStickRules.PARTIAL_MOST)
	return math.clamp((state.count + part) / state.total, 0, 1)
end

return table.freeze(BarsNeverStickRules)
