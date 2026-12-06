--!strict
-- BrushParts: the brush step's set parts on the cat in the tub (switch brushParts, issue 1731; the rules and their
-- reasons are in Shared.BrushPartsRules). It finds the cat's parts (Head, Body, Tail, Paws) from the model's own
-- groups, keeps the count for the one cat being brushed, and tells Effects/BrushShine which parts still glimmer and
-- which are done. Client only and only a look plus which drags count: ScrubController still counts the strokes and
-- reports each one to the server as before.
--
--   BrushParts.begin(cat, coat, strokes, total)   the brush step is on: the parts still to do glimmer
--   BrushParts.brush(cat, coat, hit, travel, strokes, total, strokeTravel) -> boolean?
--                                                 the brush moved `travel` studs over `hit`: true when a stroke is
--                                                 ready, false when not yet, nil when the switch is off (the caller
--                                                 counts the old way)
--   BrushParts.stroke(cat)                        that stroke was counted: its part shines when it is done
--   BrushParts.stop()                             the brush step is over or gone: nothing glimmers
--   BrushParts.partOf(cat, instance) -> string?   the part of `cat` that `instance` belongs to
--
-- `coat` is the cat's coat as ScrubController keeps it (each coat part and its dry colour), `strokes` the strokes
-- counted so far and `total` the strokes the step takes. The count here follows those two: when they differ from
-- what it has (the server put the step back, the switch came on part way) the plan is made again from them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BrushShine = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("BrushShine"))

local BrushParts = {}

type Coat = { [BasePart]: Color3 }

-- The one cat being brushed (a player washes one cat at a time).
type Active = {
	cat: Model,
	state: BrushPartsRules.State,
	parts: { [string]: { BasePart } }, -- the coat parts of each part of the cat
	ready: string?, -- the part whose stroke is ready
}

local active: Active? = nil

function BrushParts.partOf(cat: Model, instance: Instance): string?
	local top: Instance? = instance
	while top ~= nil and top.Parent ~= cat do
		top = top.Parent
	end
	return if top ~= nil then BrushPartsRules.partOf(top.Name) else nil
end

function BrushParts.stop()
	local now = active
	if now == nil then
		return
	end
	active = nil
	BrushShine.clearCue(now.cat)
end

-- The plan for `cat` at `strokes` of `total`, made again when the cat or either number changed. Nil with the switch
-- off, with nothing left to brush, or for a cat with no coat.
local function sync(cat: Model, coat: Coat, strokes: number, total: number): Active?
	if not LiveFlags.isOn(BrushPartsRules.FLAG) then
		BrushParts.stop()
		return nil
	end
	local now = active
	if
		now ~= nil
		and now.cat == cat
		and now.state.total == total
		and now.state.count == strokes
	then
		return now
	end
	BrushParts.stop()
	if strokes >= total then
		return nil
	end
	local parts: { [string]: { BasePart } } = {}
	for part in coat do
		local name = BrushParts.partOf(cat, part)
		if name ~= nil then
			local found: { BasePart }? = parts[name]
			local list: { BasePart } = found or {}
			parts[name] = list
			table.insert(list, part)
		end
	end
	local names: { string } = {}
	for _, name in BrushPartsRules.PARTS do
		if parts[name] ~= nil then
			table.insert(names, name)
		end
	end
	if #names == 0 then
		return nil
	end
	local made: Active = {
		cat = cat,
		state = BrushPartsRules.new(names, total, strokes),
		parts = parts,
		ready = nil,
	}
	active = made
	-- a cat taken out of the tub mid-brush is let go of, so the last cat is never kept alive from here
	cat.Destroying:Once(function()
		if active == made then
			active = nil
		end
	end)
	local glimmer: { BasePart } = {}
	for _, name in names do
		local list: { BasePart } = parts[name]
		if BrushPartsRules.isDone(made.state, name) then
			BrushShine.partDone(cat, list)
		else
			table.move(list, 1, #list, #glimmer + 1, glimmer)
		end
	end
	BrushShine.cue(cat, glimmer)
	return made
end

function BrushParts.begin(cat: Model, coat: Coat, strokes: number, total: number)
	sync(cat, coat, strokes, total)
end

function BrushParts.brush(
	cat: Model,
	coat: Coat,
	hit: Instance,
	travel: number,
	strokes: number,
	total: number,
	strokeTravel: number
): boolean?
	local now = sync(cat, coat, strokes, total)
	if now == nil then
		return nil
	end
	now.ready = BrushPartsRules.brush(now.state, BrushParts.partOf(cat, hit), travel, strokeTravel)
	return now.ready ~= nil
end

function BrushParts.stroke(cat: Model)
	local now = active
	local name = if now ~= nil and now.cat == cat then now.ready else nil
	if now == nil or name == nil then
		return
	end
	now.ready = nil
	local list: { BasePart }? = now.parts[name]
	if BrushPartsRules.stroke(now.state, name) and list ~= nil then
		BrushShine.partDone(cat, list)
	end
	if BrushPartsRules.finished(now.state) then
		BrushShine.clearCue(cat)
	end
end

return BrushParts
