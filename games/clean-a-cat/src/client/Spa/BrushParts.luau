--!strict
-- BrushParts: the brush step's set parts on the cat in the tub (switch brushParts, issue 1731; the rules and their
-- reasons are in Shared.BrushPartsRules). It finds the cat's parts (Head, Body, Tail, Paws) from the model's own
-- groups, keeps the count for the one cat being brushed, and tells Effects/BrushShine which parts still glimmer and
-- which are done. Client only and only a look plus which drags count: ScrubController still counts the strokes and
-- reports each one to the server as before.
--
--   BrushParts.begin(cat, coat, strokes, total)   the brush step is on: the parts still to do glimmer
--   BrushParts.brush(cat, coat, hit, travel, strokes, total, strokeTravel, at) -> boolean?
--                                                 the brush moved `travel` studs over `hit` (to the point `at`):
--                                                 true when a stroke is ready, false when not yet, nil when the
--                                                 switch is off (the caller counts the old way)
--   BrushParts.fill(cat) -> number?               (barsNeverStick) how full the brush bar is, the stroke under way
--                                                 counted in; nil when that switch or this one is off
--   BrushParts.lift(cat) -> boolean               (washTrim, with barsNeverStick) a swipe on `cat` ended: true when
--                                                 what it brushed now makes a stroke ready
--   BrushParts.stroke(cat)                        that stroke was counted: its part shines when it is done
--   BrushParts.stop()                             the brush step is over or gone: nothing glimmers
--   BrushParts.partOf(cat, instance) -> string?   the part of `cat` that `instance` belongs to
--
-- `coat` is the cat's coat as ScrubController keeps it (each coat part and its dry colour), `strokes` the strokes
-- counted so far and `total` the strokes the step takes. The count here follows those two: when they differ from
-- what it has (the server put the step back, the switch came on part way) the plan is made again from them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BarsNeverStickRules = require(Shared:WaitForChild("BarsNeverStickRules"))
local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StepsFinishRules = require(Shared:WaitForChild("StepsFinishRules"))
local WashFinalRules = require(Shared:WaitForChild("WashFinalRules"))
local WashTrimRules = require(Shared:WaitForChild("WashTrimRules"))

local BrushShine = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("BrushShine"))

local BrushParts = {}

type Coat = { [BasePart]: Color3 }

-- The one cat being brushed (a player washes one cat at a time).
type Active = {
	cat: Model,
	state: BrushPartsRules.State,
	parts: { [string]: { BasePart } }, -- the coat parts of each part of the cat
	ready: string?, -- the part whose stroke is ready
	reach: { [string]: boolean }, -- (stepsFinish) the parts the camera can reach, at the last look
	reachAt: number, -- os.clock() of that look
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
		reach = {},
		reachAt = -math.huge,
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

-- (stepsFinish) The parts of `cat` the camera can reach now: one of their coat parts is on the screen and a ray from
-- the camera to its middle meets that part of the cat first. Looked at again every StepsFinishRules.REACH_EVERY.
local LOOKS = 6 -- coat parts tried for each part of the cat, at most
local function reachable(now: Active, cat: Model): { [string]: boolean }
	local clock = os.clock()
	if clock - now.reachAt < StepsFinishRules.REACH_EVERY then
		return now.reach
	end
	now.reachAt = clock
	local seen: { [string]: boolean } = {}
	now.reach = seen
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return seen
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { cat }
	local from = camera.CFrame.Position
	for name, list in now.parts do
		for index, part in list do
			if index > LOOKS then
				break
			end
			local _, onScreen = camera:WorldToViewportPoint(part.Position)
			if onScreen then
				local result = Workspace:Raycast(from, (part.Position - from) * 1.02, params)
				if result and BrushParts.partOf(cat, result.Instance) == name then
					seen[name] = true
					break
				end
			end
		end
	end
	return seen
end

-- (barsNeverStick, issue 3179) This cat's parts, the one nearest `at` first: by the nearest coat part of each.
local function nearest(now: Active, at: Vector3?): { string }?
	if at == nil then
		return nil
	end
	local dist: { [string]: number } = {}
	local names: { string } = {}
	for name, list in now.parts do
		local best = math.huge
		for _, part in list do
			best = math.min(best, (part.Position - at).Magnitude)
		end
		dist[name] = best
		table.insert(names, name)
	end
	table.sort(names, function(a: string, b: string): boolean
		if dist[a] ~= dist[b] then
			return dist[a] < dist[b]
		end
		return a < b
	end)
	return names
end

-- (barsNeverStick) How full the brush bar of `cat` is with the stroke under way counted in, or nil when the switch
-- is off or no plan stands for this cat (the caller shows the counted strokes).
function BrushParts.fill(cat: Model): number?
	local now = active
	if now == nil or now.cat ~= cat or not LiveFlags.isOn(BarsNeverStickRules.FLAG) then
		return nil
	end
	return BarsNeverStickRules.brushFill(now.state)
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
	strokeTravel: number,
	at: Vector3?
): boolean?
	local now = sync(cat, coat, strokes, total)
	if now == nil then
		return nil
	end
	if LiveFlags.isOn(BarsNeverStickRules.FLAG) then
		-- (barsNeverStick, issue 3179) every stroke's worth of brushing on the cat counts: for the part under the
		-- brush, else the nearest part still to do
		if not BarsNeverStickRules.brush(now.state, travel, strokeTravel) then
			now.ready = nil
			return false
		end
		local under = BrushParts.partOf(cat, hit)
		local onLeft = under ~= nil
			and now.state.strokes[under] ~= nil
			and not BrushPartsRules.isDone(now.state, under)
		now.ready =
			BarsNeverStickRules.pick(now.state, under, if onLeft then nil else nearest(now, at))
		return now.ready ~= nil
	end
	local help: number? = nil
	local reach: { [string]: boolean }? = nil
	if LiveFlags.isOn(StepsFinishRules.FLAG) then
		-- (stepsFinish, issue 3163) brushing on a part already done helps the parts left, faster when the camera
		-- cannot reach any of them (the paws under the tub's rim, the tail behind the cat)
		local seen = reachable(now, cat)
		local any = false
		for _, name in BrushPartsRules.left(now.state) do
			if seen[name] then
				any = true
			end
		end
		help = StepsFinishRules.help(any)
		reach = seen
	end
	now.ready = BrushPartsRules.brush(
		now.state,
		BrushParts.partOf(cat, hit),
		travel,
		strokeTravel,
		help,
		reach
	)
	return now.ready ~= nil
end

-- (switch washTrim, issue 3192) A swipe on `cat` ended (the finger lifted or slid off him): a swipe of
-- WashTrimRules.LIFT_SHARE of a stroke or more counts as the stroke. True when a stroke is ready; the caller counts
-- it as it counts any other (BrushParts.brush with no travel, then BrushParts.stroke).
function BrushParts.lift(cat: Model): boolean
	local now = active
	if
		now == nil
		or now.cat ~= cat
		or not LiveFlags.isOn(BarsNeverStickRules.FLAG)
		or not LiveFlags.isOn(WashTrimRules.FLAG)
		or BrushPartsRules.finished(now.state)
	then
		return false
	end
	now.state.pool = WashTrimRules.liftPool(true, now.state.pool)
	return now.state.pool >= 1
end

function BrushParts.stroke(cat: Model)
	local now = active
	local name = if now ~= nil and now.cat == cat then now.ready else nil
	if now == nil or name == nil then
		return
	end
	now.ready = nil
	local list: { BasePart }? = now.parts[name]
	local done = if LiveFlags.isOn(BarsNeverStickRules.FLAG)
		then BarsNeverStickRules.stroke(now.state, name)
		else BrushPartsRules.stroke(now.state, name)
	-- (switch washFinal, issue 3214) little is carried over a counted stroke, so one swipe is one stroke
	now.state.pool = WashFinalRules.keep(LiveFlags.isOn(WashFinalRules.FLAG), now.state.pool)
	if done and list ~= nil then
		BrushShine.partDone(cat, list)
	end
	if BrushPartsRules.finished(now.state) then
		BrushShine.clearCue(cat)
	end
end

return BrushParts
