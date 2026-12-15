--!strict
-- BrushPartsRules: the brush step works on set parts of the cat (switch brushParts, issue 1731). Derek, 2026-12-04:
-- "maybe for the brushing cat game don't make it so they can always brush anywhere and make it so the certain parts
-- they brush do that shine and are done until they do enough of them".
--
-- With the switch off a drag anywhere on the cat counts as brushing. With it on:
--   * The coat is split into the parts a little kid can name: Head, Body, Tail and Paws (the cat model's own groups).
--   * Each part takes `per` brush strokes. A stroke counts only on a part still to do. A part that has had its
--     strokes shines and is done, and the parts still to do glimmer (Effects/BrushShine, Motion-FX's half).
--   * The step still takes the strokes the server counts for this cat (8 with washPace, fewer with the Pro Brush).
--     The server's count and checks are unchanged: this only decides, on the player's device, which drags count, so
--     it can make the step harder to finish and never easier. `per` is set so that all but SPARE of the parts are
--     enough, so one part the camera hides (the tail of a sitting cat) never holds the step up. The part under the
--     brush at the last stroke is done with it.
--   * A backstop, so the step can never stick: brushing that counts nothing (on a part already done) adds up, and
--     every HELP_STROKES strokes' worth of it gives one stroke to the first part still to do.
--
-- No design spec yet (noted on the issue): these numbers are the simplest reading, for Design-Agent to tune.
-- Pure, so tests/specs/BrushPartsRules.spec.luau covers it. Spa/BrushParts (client) finds the parts on the cat and
-- calls BrushShine; ScrubController counts the strokes and reports them as before.
local BrushPartsRules = {}

BrushPartsRules.FLAG = "brushParts"
-- The parts, in the order they are helped along and shown.
BrushPartsRules.PARTS = table.freeze({ "Head", "Body", "Tail", "Paws" }) :: { string }
BrushPartsRules.SPARE = 1 -- parts the player may leave out
BrushPartsRules.HELP_STROKES = 4 -- strokes' worth of brushing that counts nothing, for one stroke of help

-- The cat models' groups (the end of a direct child's name, digits left off) that are a part of their own. Anything
-- else on the cat (the body's own pieces, a prop, a wing) is the Body.
local GROUPS: { [string]: string } = {
	Head = "Head",
	Tail = "Tail",
	LegF = "Paws",
	LegB = "Paws",
	Paws = "Paws",
}

export type State = {
	parts: { string }, -- this cat's parts, in PARTS order
	per: number, -- strokes one part takes
	total: number, -- strokes the whole step takes (the server's count for this cat)
	count: number, -- strokes counted so far, over all parts
	strokes: { [string]: number }, -- strokes counted on each part
	travel: { [string]: number }, -- studs brushed on each part since its last stroke
	wasted: number, -- studs brushed where nothing is left to do, since the last stroke
	pool: number, -- (barsNeverStick, issue 3179) strokes' worth brushed anywhere on the cat and not yet counted
}

-- The part a direct child of the cat model named `name` belongs to: "CleanACat_Cat_Suds_Dirty_Sit_LegF2" is Paws.
function BrushPartsRules.partOf(name: string?): string
	local group = if name ~= nil then string.match(name, "_(%a+)%d*$") else nil
	local part: string? = if group ~= nil then GROUPS[group] else nil
	return part or "Body"
end

-- Strokes one part takes when the cat has `parts` parts and the step `total` strokes: all but SPARE of the parts
-- make up the step, with the last part cut short when the strokes do not divide evenly.
function BrushPartsRules.per(parts: number, total: number): number
	local needed = math.max(math.floor(parts) - BrushPartsRules.SPARE, 1)
	return math.max(1, math.ceil(math.max(math.floor(total), 1) / needed))
end

-- A cat with `parts` to brush in a step of `total` strokes, `done` of them counted already (a step picked up part
-- way: those go to the parts in order).
function BrushPartsRules.new(parts: { string }, total: number, done: number?): State
	local all = math.max(math.floor(total), 1)
	local per = BrushPartsRules.per(#parts, all)
	local given = if done ~= nil and done == done then math.clamp(math.floor(done), 0, all) else 0
	local state: State = {
		parts = table.clone(parts),
		per = per,
		total = all,
		count = 0,
		strokes = {},
		travel = {},
		wasted = 0,
		pool = 0,
	}
	for _, name in state.parts do
		local share = math.min(per, given - state.count)
		state.strokes[name] = share
		state.travel[name] = 0
		state.count += share
	end
	return state
end

-- Whether `part` has had its strokes. False for a part this cat does not have.
function BrushPartsRules.isDone(state: State, part: string): boolean
	local strokes: number? = state.strokes[part]
	return strokes ~= nil and strokes >= state.per
end

-- True once the step's strokes are all counted.
function BrushPartsRules.finished(state: State): boolean
	return state.count >= state.total
end

-- The parts still to do, in order. None once the step is finished.
function BrushPartsRules.left(state: State): { string }
	local out: { string } = {}
	if BrushPartsRules.finished(state) then
		return out
	end
	for _, name in state.parts do
		if not BrushPartsRules.isDone(state, name) then
			table.insert(out, name)
		end
	end
	return out
end

-- The brush moved `travel` studs on `part` (nil: on nothing this cat has). Returns the part a stroke is ready for,
-- or nil: the part under the brush once it has had `strokeTravel` studs, else a part that earned one while the
-- caller's gap between strokes ran, else (the backstop) the first part still to do. The caller counts the stroke
-- when its own gap allows and then calls `stroke`; until then the same answer comes back. Bad travel adds nothing.
-- (stepsFinish, issue 3163) `help` replaces HELP_STROKES, and the backstop's stroke goes to the first part left that
-- is not in `reachable` (the parts the camera can reach), so the part the player can still brush keeps glimmering.
function BrushPartsRules.brush(
	state: State,
	part: string?,
	travel: number,
	strokeTravel: number,
	help: number?,
	reachable: { [string]: boolean }?
): string?
	if BrushPartsRules.finished(state) then
		return nil
	end
	local under: string? = nil
	if part ~= nil and state.strokes[part] ~= nil and not BrushPartsRules.isDone(state, part) then
		under = part
	end
	if travel == travel and travel > 0 and travel < math.huge then
		if under ~= nil then
			state.travel[under] += travel
		else
			state.wasted += travel
		end
	end
	local need = math.max(strokeTravel, 1e-3)
	if under ~= nil and state.travel[under] >= need then
		return under
	end
	local left = BrushPartsRules.left(state)
	for _, name in left do
		if state.travel[name] >= need then
			return name
		end
	end
	local helpStrokes = if help ~= nil
			and help == help
			and help > 0
		then help
		else BrushPartsRules.HELP_STROKES
	if state.wasted >= need * helpStrokes then
		if reachable ~= nil then
			for _, name in left do
				if not reachable[name] then
					return name
				end
			end
		end
		return left[1]
	end
	return nil
end

-- The stroke `brush` said was ready for `part` has been counted. Returns true when that makes the part done: it
-- has had its strokes, or this was the step's last stroke.
function BrushPartsRules.stroke(state: State, part: string): boolean
	if state.strokes[part] == nil or BrushPartsRules.finished(state) then
		return false
	end
	state.strokes[part] += 1
	state.count += 1
	state.travel[part] = 0
	state.wasted = 0
	return BrushPartsRules.isDone(state, part) or BrushPartsRules.finished(state)
end

return table.freeze(BrushPartsRules)
