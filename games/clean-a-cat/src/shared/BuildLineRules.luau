--!strict
-- BuildLineRules: the builds as a few short lines (switch buildLines, issue 1864; Design-Agent's spec
-- docs/design/clean-a-cat/features/spa-lines.md). Derek on dev, 2026-12-06: "the build and upgrades menu has a lot to
-- choose from that overwhelming have them mostly be locked at the start until things are met like previous
-- upgrades/builds to give a feeling of progression (show darkened or grayed out with a lock until its ready to be
-- made), also make beginning builds really quick like 30seconds to 1min or max 5" and "basically like linear upgrades
-- as in you start with 3 front desk spots and can upgrade to 4 then 5 etc".
--
-- With the switch on:
--   * every build is a step on one line (LINES), one row a line in the Build window, showing only its next step;
--   * a step needs the step before it, and a line's first step can need a step of another line (`opens`): the row
--     is dark with a lock and that step's picture until then;
--   * a step never builds longer than STEP_SECONDS for its place on its line (a first step a minute at most), so
--     the first builds are quick. Prices do not change;
--   * the rooms stay single builds behind a tub (ROOMS);
--   * five loose builds are parked: gone from the menu, kept (model and bonus) by a save that built one (PARKED).
-- No id is removed or renamed: a line reads the ids a save owns to find its step.
-- No requires, so BuildRules can read it (as CatalogueRules); pure, so tests/specs/BuildLineRules.spec.luau covers it.
local BuildLineRules = {}

BuildLineRules.FLAG = "buildLines"

export type Line = {
	key: string,
	name: string, -- the row's name once its first step is built ("Counter upgrade")
	ids: { string }, -- BuildRules ids, first step first
	opens: string?, -- the build that opens the row: its first step needs it
	own: boolean?, -- each step is a thing of its own (the decor): the row keeps the step's own name
	tiers: { number }?, -- (spaTiers) the spa tier each step opens at, where the line has its own (SpaTierRules.opensAt)
}

-- In the Build window's order: the rows open at the start first.
BuildLineRules.LINES = table.freeze({
	table.freeze({
		key = "Tubs",
		name = "Tub upgrade",
		ids = table.freeze({ "SecondTub", "ThirdTub", "FourthTub" }),
	}),
	table.freeze({
		key = "Counter",
		name = "Counter upgrade",
		ids = table.freeze({ "Counter1", "Counter2", "Counter3", "Counter4" }),
	}),
	-- the seats outside (switch waitSeats); until that switch is on the line has no row and opens nothing
	table.freeze({
		key = "Seats",
		name = "Waiting seats upgrade",
		ids = table.freeze({ "WaitSeats1", "WaitSeats2", "WaitSeats3" }),
	}),
	table.freeze({
		key = "Rinser",
		name = "Rinser upgrade",
		ids = table.freeze({ "Rinser1", "Rinser2", "Rinser3", "Rinser4" }),
		opens = "SecondTub",
	}),
	table.freeze({
		key = "Stations",
		name = "Stations",
		ids = table.freeze({ "BrushTable", "Dryer" }),
		opens = "SecondTub",
		own = true,
	}),
	-- the tub look (switch tubLook): every tub's material, which pays more for each wash; it opens at the Third Tub,
	-- so a player works the tubs and the counter first
	table.freeze({
		key = "TubLook",
		name = "Tub look upgrade",
		ids = table.freeze({ "TubLook1", "TubLook2", "TubLook3", "TubLook4" }),
		opens = "ThirdTub",
		-- Design-Agent, 2026-12-07: Wood (800) and Porcelain (4,000) at tier 2, Marble (12,000) and Gold (40,000)
		-- at tier 3. By the general rule the whole row would wait for tier 3, behind a 20,000 coin tier up.
		tiers = table.freeze({ 2, 2, 3, 3 }),
	}),
	table.freeze({
		key = "Sign",
		name = "Spa Sign upgrade",
		ids = table.freeze({ "SpaSign1", "SpaSign2", "SpaSign3" }),
		opens = "Counter1",
	}),
	table.freeze({
		key = "Decor",
		name = "Decor",
		ids = table.freeze({
			"PottedPlants",
			"RugSet",
			"BubbleWallpaper",
			"FishTank",
			"Chandelier",
		}),
		opens = "WaitSeats1",
		own = true,
	}),
}) :: { Line }

-- The rooms: single builds, each behind a tub.
BuildLineRules.ROOMS = table.freeze({
	CatHotel = "ThirdTub",
	Garden = "FourthTub",
}) :: { [string]: string }

-- Switch hotelEarly (issue 4000; Derek 2026-12-22: "make cat hotel unlock able to be done at tier 2"): with spaTiers on
-- these rooms open with their spa tier alone, not behind a tub. The Cat Hotel is the first goal after Spa Level 2
-- (goalPace), so it can be started the moment that level is built. The Garden keeps its tub.
BuildLineRules.EARLY_FLAG = "hotelEarly"
BuildLineRules.EARLY_ROOMS = table.freeze({
	CatHotel = true,
}) :: { [string]: boolean }

-- Parked until after launch: not in the menu and not started. A save that built one keeps it.
BuildLineRules.PARKED = table.freeze({
	FrontGarden = true,
	TowelRack = true,
	GroomingRoom = true,
	CafeCorner = true,
}) :: { [string]: boolean }

-- The longest a step builds, by its place on its line: a minute, 5 minutes, 1 hour, 6 hours, 12 hours.
BuildLineRules.STEP_SECONDS = table.freeze({ 60, 5 * 60, 3600, 6 * 3600, 12 * 3600 }) :: { number }

local lineOf: { [string]: Line } = {}
local stepOf: { [string]: number } = {}
for _, line in BuildLineRules.LINES do
	for index, id in line.ids do
		lineOf[id] = line
		stepOf[id] = index
	end
end

-- The line build `id` is a step of and which step (1 first), or nil for a build on no line (a room, a parked one).
function BuildLineRules.lineOf(id: string): (Line?, number?)
	return lineOf[id], stepOf[id]
end

-- The step to build now on the way to build `id`: the first of its line's steps up to it that is not in `built`, or
-- `id` itself when only it is left, when it stands, or when it is on no line.
function BuildLineRules.nextStep(id: string, built: { [string]: boolean }): string
	local line, step = lineOf[id], stepOf[id]
	if line and step and not built[id] then
		for index = 1, step - 1 do
			if not built[line.ids[index]] then
				return line.ids[index]
			end
		end
	end
	return id
end

function BuildLineRules.parked(id: string): boolean
	return BuildLineRules.PARKED[id] == true
end

-- Switch buildPark (issue 1939; Derek on dev, 2026-12-06: "lots of old builds are now just floating / in wrong spot
-- after spa/cat hotel reworks"; Design-Agent's list at the end of spa-lines.md). With it on the parked builds also
-- leave the world: their models are not placed, in any save, and they are not in the menu whether buildLines is on or
-- not. A save that built one keeps it in the save and keeps its bonus, which the Build window says in one line
-- (BuildViewRules.oldBuilds), so nothing bought is lost and it can come back later.
BuildLineRules.PARK_FLAG = "buildPark"

-- Whether build `id` is out of the world: a parked one with buildPark `on`.
function BuildLineRules.hidden(id: string, on: boolean): boolean
	return on and BuildLineRules.parked(id)
end

-- (switch buildProgress, issue 2609; Derek 2026-12-09: "lower them to be quick for the beginning tutorial steps like
-- 15 seconds max but around 5-10 with bar progressing so people wait around") a line's first step builds this long at
-- most, so the tutorial's first builds are a short wait with the bar filling.
BuildLineRules.QUICK_FLAG = "buildProgress"
BuildLineRules.QUICK_FIRST = 10

-- How long build `id` takes: `base` (its own time), held to the most its place on its line allows (`quick`: the
-- switch buildProgress is on, so a first step is at most QUICK_FIRST). A build on no line keeps its time.
function BuildLineRules.seconds(id: string, base: number, quick: boolean?): number
	local step = stepOf[id]
	if step == nil then
		return base
	end
	local most = BuildLineRules.STEP_SECONDS[math.min(step, #BuildLineRules.STEP_SECONDS)]
	if quick and step == 1 then
		most = math.min(most, BuildLineRules.QUICK_FIRST)
	end
	return math.min(base, most)
end

-- What build `id` needs built first: the step before it on its line; for a line's first step the build that opens
-- the row; for a room its tub; else `base` (what it needed before). `inGame(id)` says whether a build is in the game
-- now (BuildRules.shown): a need that is not in the game is skipped, back along the line, so a row is never locked
-- behind something nobody can build. `tiers` true (switch spaTiers, SpaTierRules): a row opens with the spa's tier,
-- so a line's first step needs no build of another line. `early` true (switch hotelEarly): a room of EARLY_ROOMS opens
-- with its tier too, and needs only what it needed before (`base`).
function BuildLineRules.requires(
	id: string,
	base: string?,
	inGame: (id: string) -> boolean,
	tiers: boolean?,
	early: boolean?
): string?
	local line, step = lineOf[id], stepOf[id]
	if line and step then
		for index = step - 1, 1, -1 do
			local before = line.ids[index]
			if inGame(before) then
				return before
			end
		end
		local opens = line.opens
		return if opens and not tiers and inGame(opens) then opens else nil
	end
	local tub = BuildLineRules.ROOMS[id]
	if tub and tiers and early and BuildLineRules.EARLY_ROOMS[id] then
		return base
	end
	if tub then
		return if inGame(tub) then tub else base
	end
	return base
end

-- Whether a line's row is still locked behind another line: its opener is in the game and not built, and nothing on
-- the line is built yet (a save that owns a step already keeps its row open).
function BuildLineRules.rowLocked(
	line: Line,
	built: { [string]: boolean },
	inGame: (id: string) -> boolean
): boolean
	local opens = line.opens
	if opens == nil or not inGame(opens) or built[opens] then
		return false
	end
	for _, id in line.ids do
		if built[id] then
			return false
		end
	end
	return true
end

-- The line's pips: how many of its steps that are in the game are built, and how many there are.
function BuildLineRules.pips(
	line: Line,
	built: { [string]: boolean },
	inGame: (id: string) -> boolean
): (number, number)
	local have, of = 0, 0
	for _, id in line.ids do
		if inGame(id) then
			of += 1
			if built[id] then
				have += 1
			end
		end
	end
	return have, of
end

return table.freeze(BuildLineRules)
