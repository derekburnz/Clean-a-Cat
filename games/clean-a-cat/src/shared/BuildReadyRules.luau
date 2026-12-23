--!strict
-- BuildReadyRules: a build whose time is up waits for the player's tap (switch buildTrack, issue 1511; Derek,
-- 2026-12-02: "when its completed just highlight it green to be ready to complete and have the person click it to
-- finish building"). The server half of the build tracker; the pills on the left are HUD/BuildTracker.
--
-- With the switch on, BuildService no longer finishes a build by itself when its time runs out. The build leaves its
-- slot at once, so the builder is free and waiting to tap never slows the player, and waits in save.readyBuilds
-- (item id = the time it was ready). The player's tap (RequestCollectBuild, checked on the server: the build is in
-- that list, which only the server's own clock ever fills) builds it, with the usual celebration. Builds that ran out
-- while the player was away wait here on join. With the switch off again, every waiting build is built by itself, so
-- turning it off never strands one.
--
-- The save: readyBuilds is a field old saves lack (read as nil), so there is no version bump (SaveSchema, rule 3);
-- an older server leaves the field alone. Pure, so tests/specs/BuildReadyRules.spec.luau covers it.

local BuildRules = require(script.Parent:WaitForChild("BuildRules"))

local BuildReadyRules = {}

BuildReadyRules.FLAG = "buildTrack"
BuildReadyRules.REMOTE = "RequestCollectBuild"

export type Ready = { [string]: number } -- item id = os.time() its build time ran out

local function realTime(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value :: number) < math.huge
end

-- The save's waiting builds that are well formed: a known item and a real time. A damaged save can hold anything.
function BuildReadyRules.clean(raw: unknown): Ready
	local out: Ready = {}
	if type(raw) ~= "table" then
		return out
	end
	for id, at in raw :: { [unknown]: unknown } do
		if type(id) == "string" and BuildRules.ITEMS[id] ~= nil and realTime(at) then
			out[id] = at :: number
		end
	end
	return out
end

-- (switch saveKeep) Is `at`, found in the save's waiting builds under `id`, a well formed entry of an item this
-- server does not know (a newer server's build)? clean leaves it out; BuildService keeps it in the save.
function BuildReadyRules.isStranger(id: string, at: unknown): boolean
	return BuildRules.ITEMS[id] == nil and realTime(at)
end

-- Moves every build whose end time has passed at `now` out of its slot and into `ready`. Returns their ids. A build
-- whose item is already built (it cannot be, but a save is a save) just leaves its slot.
function BuildReadyRules.hold(state: BuildRules.State, ready: Ready, now: number): { string }
	local held: { string } = {}
	for _, slot in BuildRules.SLOTS do
		local build = state.builds[slot]
		if build and now >= build.endsAt then
			state.builds[slot] = nil
			if not state.stations[build.item] then
				ready[build.item] = build.endsAt
				table.insert(held, build.item)
			end
		end
	end
	return held
end

-- The waiting builds for the client, the one that was ready first at the front (ties by board order).
function BuildReadyRules.list(ready: Ready): { string }
	local out: { string } = {}
	for _, id in BuildRules.IDS do
		if ready[id] ~= nil then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a: string, b: string): boolean
		if ready[a] ~= ready[b] then
			return ready[a] < ready[b]
		end
		return (table.find(BuildRules.IDS, a) or 0) < (table.find(BuildRules.IDS, b) or 0)
	end)
	return out
end

-- Which waiting build a tap means: `what` is an item id that waits, or a slot name (BuildRules.SLOTS), which means
-- the build of that slot that was ready first. Nil for anything else: a tap can only name what the server holds.
function BuildReadyRules.pick(ready: Ready, what: unknown): string?
	if type(what) ~= "string" then
		return nil
	end
	if ready[what] ~= nil and BuildRules.ITEMS[what] ~= nil then
		return what
	end
	if table.find(BuildRules.SLOTS, what) == nil then
		return nil
	end
	for _, id in BuildReadyRules.list(ready) do
		-- (anyTwoBuilds) the Second Builder's slot held a build of any kind
		if what == BuildRules.EXTRA or BuildRules.ITEMS[id].slot == what then
			return id
		end
	end
	return nil
end

-- The player's tap on a waiting build: it is built and leaves the list. Returns its id, or nil when nothing that
-- `what` names waits (a second tap, or a made up name), so one build is never collected twice.
function BuildReadyRules.collect(state: BuildRules.State, ready: Ready, what: unknown): string?
	local id = BuildReadyRules.pick(ready, what)
	if id == nil then
		return nil
	end
	ready[id] = nil
	state.stations[id] = true
	return id
end

-- Builds every waiting build that `keep` does not hold back (all of them with no `keep`): the switch went off, or
-- an item left the game while it waited. Returns their ids in list order.
function BuildReadyRules.drain(
	state: BuildRules.State,
	ready: Ready,
	keep: ((id: string) -> boolean)?
): { string }
	local done: { string } = {}
	for _, id in BuildReadyRules.list(ready) do
		if keep == nil or not keep(id) then
			ready[id] = nil
			state.stations[id] = true
			table.insert(done, id)
		end
	end
	return done
end

-- Why `id` cannot be started while builds wait for a tap, in words the player can read, or nil when the waiting
-- builds do not stand in its way: it waits itself, or the build it needs first does.
function BuildReadyRules.blocks(ready: Ready, id: string): string?
	local item = BuildRules.ITEMS[id]
	if item == nil then
		return nil
	end
	if ready[id] ~= nil then
		return `{item.name} is ready. Tap it to finish`
	end
	local before = item.requires
	if before and ready[before] ~= nil then
		local first = BuildRules.ITEMS[before]
		return `Tap the {if first then first.name else before} to finish it first`
	end
	return nil
end

-- The quick notice when a build starts (Derek: "just make it a quick pop up like started building").
function BuildReadyRules.startText(name: string): string
	return `Started building: {name}`
end

return table.freeze(BuildReadyRules)
