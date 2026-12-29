--!strict
-- WashShowRules: what other players see of a wash (switch washShow, issue 5237; Derek, 2026-12-29: "show the players
-- cat that they are washing in tub while they are working on it so that they don't just look idly standing to other
-- people (maybe add a progress bar above also)"). Most of a wash lives only on the washer's own device, so that device
-- tells the server how far it is in three small whole numbers, only when one changes (REMOTE). The server adds the cat
-- it knows is in that tub and writes one short text on the Player (ATTRIBUTE), which every device draws near that spa
-- (WashShowController). Only a look: nothing is paid or decided by it.
-- Pure, so tests/specs/WashShowRules.spec.luau covers it.
local LaterStepRules = require(script.Parent:WaitForChild("LaterStepRules"))
local SprayFirstRules = require(script.Parent:WaitForChild("SprayFirstRules"))
local SudsRules = require(script.Parent:WaitForChild("SudsRules"))

local WashShowRules = {}

WashShowRules.FLAG = "washShow"
WashShowRules.REMOTE = "ReportWashShow"
WashShowRules.ATTRIBUTE = "WashShow" -- on the washing Player; nil while no cat is in their tub
WashShowRules.EVERY = 0.5 -- seconds between two looks, on the washer's device, the server and everyone else's
WashShowRules.DONE = 20 -- the bar's steps over a whole wash
WashShowRules.PARTS = 4 -- the steps the mud goes in, and the foam comes and goes in
WashShowRules.ARMS_REACH = 12 -- studs from the tub: further off the washer has stepped out, and the arms rest

export type Show = {
	id: number, -- the server's number of this cat
	asset: string, -- the cat's model in ReplicatedStorage.Assets
	dirt: number, -- the dirt level it came in at, 0 for a cat with none (Suds)
	done: number, -- 0 to DONE: the whole wash
	clean: number, -- 0 to PARTS: how much of the mud is off
	foam: number, -- 0 to PARTS: how much foam is on
}

-- The steps as ScrubController.stage names them, in the order of the HUD's list.
local STAGES = { "dirty", "clean", "bath", "claws", "fluffed", "perfume", "styled" }
local LATER = { bath = true, claws = true, perfume = true } :: { [string]: boolean }

-- This wash's steps in order, for its `plan` (ScrubController.plan).
function WashShowRules.steps(plan: { string }): { string }
	local order = SprayFirstRules.order(
		LaterStepRules.barOrder(STAGES, table.find(plan, LaterStepRules.BRUSH_LAST) ~= nil),
		STAGES,
		table.find(plan, SprayFirstRules.PLAN) ~= nil
	)
	local noBows = table.find(plan, SudsRules.NO_BOWS) ~= nil
	local out: { string } = {}
	for _, index in order do
		local stage = STAGES[index]
		if
			not (stage == "fluffed" and noBows)
			and (not LATER[stage] or table.find(plan, stage) ~= nil)
		then
			table.insert(out, stage)
		end
	end
	return out
end

-- What the washer's device reports: done, clean and foam, for the step it is at and that step's bar. The foam is nil
-- when the bar does not tell (a tool still waits on the table): it stays as it was.
function WashShowRules.report(
	stage: string,
	plan: { string },
	bar: string?,
	fill: number
): (number, number, number?)
	local part = if bar and fill == fill then math.clamp(fill, 0, 1) else 0
	if stage == "done" then
		return WashShowRules.DONE, WashShowRules.PARTS, 0
	end
	local clean = if stage == "dirty"
		then math.floor(part * WashShowRules.PARTS)
		else WashShowRules.PARTS
	local foam: number? = 0
	if stage == "bath" then
		-- foam on, then rinsed off: each is half of the step
		if bar == "lather" then
			foam = math.ceil(part * WashShowRules.PARTS)
			part /= 2
		elseif bar == "rinse" then
			foam = WashShowRules.PARTS - math.floor(part * WashShowRules.PARTS)
			part = 0.5 + part / 2
		else
			foam = nil
		end
	end
	local steps = WashShowRules.steps(plan)
	local at = table.find(steps, stage) or 1
	return math.floor((at - 1 + part) / #steps * WashShowRules.DONE), clean, foam
end

-- The mud level left on the cat. Suds has no level: he counts as 1, so his mud goes with the last of the scrub.
function WashShowRules.level(show: Show): number
	return math.ceil(math.max(show.dirt, 1) * (1 - show.clean / WashShowRules.PARTS))
end

function WashShowRules.pack(show: Show): string
	return `{show.id}|{show.asset}|{show.dirt}|{show.done}|{show.clean}|{show.foam}`
end

function WashShowRules.read(raw: unknown): Show?
	if type(raw) ~= "string" then
		return nil
	end
	local id, asset, dirt, done, clean, foam =
		string.match(raw, "^(%d+)|([%w_]+)|(%d)|(%d+)|(%d)|(%d)$")
	if id == nil then
		return nil
	end
	return {
		id = tonumber(id) :: number,
		asset = asset :: string,
		dirt = tonumber(dirt) :: number,
		done = tonumber(done) :: number,
		clean = tonumber(clean) :: number,
		foam = tonumber(foam) :: number,
	}
end

return table.freeze(WashShowRules)
