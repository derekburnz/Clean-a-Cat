--!strict
-- HelperViewRules: what the Helpers window (UI/HelpersWindow, issue 526 item 3) shows, from WorkerRules and the
-- server's Player attributes WorkerLevel_<id> and WorkerMode_<id> (WorkerService sets them; a missing level means
-- not hired). One row per helper in WorkerRules.IDS order. A hired helper shows their level, the coins for the next
-- one (none at the top level) and the line they wash first. Jo and Sam not hired yet show their price, paid at their
-- pad; Lou not hired says he comes with his game pass. Nothing is sold here, and nothing says "hurry". With menuOnly
-- on (MenuRules.helpers, issue 1033) there are no pads: Jo and Sam not hired get a Hire button on their row
-- (`hire`, its words hireText), which sends RequestHireWorker(id); the server checks the coins as at the pad. Pure, so
-- tests/specs/HelperViewRules.spec.luau covers it.
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local WorkerRules = require(script.Parent:WaitForChild("WorkerRules"))

local HelperViewRules = {}

HelperViewRules.WINDOW = "Helpers"
HelperViewRules.FLAG = "helpersWindow"
HelperViewRules.PETS_FLAG = "helperPets" -- a pet box on each hired row; pets are given only from the menu (issue 929)
HelperViewRules.LEVEL_PREFIX = "WorkerLevel_"
HelperViewRules.MODE_PREFIX = "WorkerMode_"
-- (switch helperStats, issue 1248) Derek: "show level up what it does / helper stats better": each hired row says
-- what its level gives in plain words and what the next level adds; the level up notice says the same
HelperViewRules.STATS_FLAG = "helperStats"

export type Row = {
	id: string,
	name: string, -- the shown name: the filtered StaffName_<id>, or the default
	hired: boolean,
	level: number?, -- hired only
	nextCost: number?, -- coins for the next level; nil when not hired or at the top
	mode: string?, -- hired only, one of WorkerRules.MODES
	modeName: string?,
	price: number?, -- coins at their pad, for one not hired; nil for a pass helper
	pass: boolean, -- comes with a game pass (Lou)
	hire: boolean, -- menuOnly: not hired and hired for coins, so the row has a Hire button
	short: number?, -- (helperShort) coins still missing for the row's Hire or Level up; nil when it can be paid
}

-- (switch helperShort, issue 3003) Hire and Level up show the Build window's grey "can't afford" look while the
-- player has fewer coins than the price, and a tap says how many coins are missing instead of asking the server
HelperViewRules.SHORT_FLAG = "helperShort"

-- (switch levelSnappy, issue 4012; Derek 2026-12-22: "minor lag when clicking levelup on a helper") A Level up the
-- player can pay shows on its row at the tap, before the server's answer, and the window draws only what changed. It is
-- pending until the server's level gets there, or until PENDING_SECONDS after the last tap (the server said no), when
-- the row goes back. The server still decides and takes the coins; this only changes what the row shows meanwhile.
HelperViewRules.SNAPPY_FLAG = "levelSnappy"
HelperViewRules.PENDING_SECONDS = 3

-- The rows in WorkerRules.IDS order. `attribute(name)` reads a Player attribute; `names[id]` is a shown name.
function HelperViewRules.rows(
	attribute: (name: string) -> unknown,
	names: { [string]: string },
	isOn: ((flag: string) -> boolean)?
): { Row }
	local out: { Row } = {}
	-- (switch bigSteps) read from `isOn` when given, as every other switch here; else WorkerRules reads it
	local big: boolean? = if isOn then isOn(WorkerRules.BIG_FLAG) else nil
	local ten: boolean? = if isOn then isOn(WorkerRules.TEN_FLAG) else nil -- (switch helperTen) the same way
	for _, id in WorkerRules.IDS do
		local info = WorkerRules.WORKERS[id]
		local rawLevel = attribute(HelperViewRules.LEVEL_PREFIX .. id)
		local hired = rawLevel ~= nil
		-- (switch bigSteps) the level they work at: a saved level 5 is the top level 4 with the switch on
		local level = if hired then WorkerRules.levelNow(rawLevel, big, ten) else nil
		local mode = if hired
			then WorkerRules.cleanMode(attribute(HelperViewRules.MODE_PREFIX .. id))
				or WorkerRules.DEFAULT_MODE
			else nil
		local shown = names[id]
		table.insert(out, {
			id = id,
			name = if type(shown) == "string" and shown ~= "" then shown else info.name,
			hired = hired,
			level = level,
			nextCost = if level then WorkerRules.levelCost({ level = level }, big, ten) else nil,
			mode = mode,
			modeName = if mode then WorkerRules.MODE_NAMES[mode] else nil,
			price = if hired then nil else WorkerRules.priceOf(id, isOn),
			pass = info.pass,
			hire = not hired and not info.pass and isOn ~= nil and MenuRules.helpers(isOn),
		})
	end
	return out
end

-- (levelSnappy) Shows each level still on its way to the server: `pending[id]` is the level the taps on helper `id` asked
-- for. A row below it takes that level and its next price; one the server has caught up with is dropped from `pending`.
-- Returns the coins those levels cost, which the server has not taken yet.
function HelperViewRules.applyPending(
	rows: { Row },
	pending: { [string]: number },
	isOn: ((flag: string) -> boolean)?
): number
	local big: boolean? = if isOn then isOn(WorkerRules.BIG_FLAG) else nil
	local ten: boolean? = if isOn then isOn(WorkerRules.TEN_FLAG) else nil
	local spent = 0
	for _, row in rows do
		local target, level = pending[row.id], row.level
		if target ~= nil and (level == nil or level >= target) then
			pending[row.id] = nil
		elseif target ~= nil and level ~= nil then
			while level < target do
				local cost = WorkerRules.levelCost({ level = level }, big, ten)
				if cost == nil then
					break -- the top level
				end
				spent += cost
				level += 1
			end
			row.level = level
			row.nextCost = WorkerRules.levelCost({ level = level }, big, ten)
		end
	end
	return spent
end

-- (helperShort) Marks each row whose Hire or Level up costs more than `coins` with the coins still missing (short).
function HelperViewRules.markShort(rows: { Row }, coins: number): { Row }
	for _, row in rows do
		local price: number? = if row.hired then row.nextCost elseif row.hire then row.price else nil
		row.short = if price ~= nil and coins < price then price - math.max(coins, 0) else nil
	end
	return rows
end

-- (helperShort) The words a tap on a short row's button says: the same as the server's refusal.
function HelperViewRules.shortText(row: Row): string?
	local short = row.short
	if short == nil then
		return nil
	end
	return if row.hired then `{short} more coins` else `{short} more coins to hire {row.name}`
end

-- True once any helper is hired: the HUD's Helpers button waits for it.
function HelperViewRules.anyHired(attribute: (name: string) -> unknown): boolean
	for _, id in WorkerRules.IDS do
		if attribute(HelperViewRules.LEVEL_PREFIX .. id) ~= nil then
			return true
		end
	end
	return false
end

-- The small line under a helper's name.
function HelperViewRules.say(row: Row, big: boolean?, ten: boolean?): string
	if row.hired then
		return if row.level == WorkerRules.maxLevel(big, ten)
			then `Level {row.level}, the top`
			else `Level {row.level}`
	elseif row.pass then
		return "Comes with the Extra Worker pass"
	end
	if row.hire then
		return "Washes cats for you"
	end
	return `Hire at their pad · {row.price} coins`
end

-- The Hire button's words (menuOnly), or nil when the row has none.
function HelperViewRules.hireText(row: Row): string?
	return if row.hire then `Hire · {row.price or 0}` else nil
end

-- The mode button's words: which waiting cat they take first (the same words as their stand's prompt).
function HelperViewRules.modeText(row: Row): string
	return `Takes: {row.modeName or WorkerRules.MODE_NAMES[WorkerRules.DEFAULT_MODE]}`
end

-- The Level up button's words, or nil at the top level (no button then).
function HelperViewRules.levelText(row: Row): string?
	local cost = row.nextCost
	return if cost then `Level up · {cost}` else nil
end

-- What a helper at `level` gives: how much faster than level 1 they wash (percent) and their share of a cat's coins
-- (percent), from WorkerRules.washSeconds and WorkerRules.pay.
function HelperViewRules.stats(level: number, big: boolean?, ten: boolean?): (number, number)
	local at = WorkerRules.cleanLevel(level)
	local faster = math.floor(WorkerRules.faster(at, big, ten) * 100 + 0.5)
	local share = math.floor(WorkerRules.share(at, big, ten) * 100 + 0.5)
	return faster, share
end

-- `fit` 1 says both stats, 2 the speed only (the coins when there is no speed yet), 3 the bare number: a narrow row
-- (a phone with bigger text) takes the first that fits.
local function statWords(level: number, fit: number?, big: boolean?, ten: boolean?): string
	local faster, share = HelperViewRules.stats(level, big, ten)
	local step = fit or 1
	if step >= 3 then
		return if faster > 0 then `+{faster}%` else `{share}%`
	elseif step == 2 then
		return if faster > 0 then `+{faster}% speed` else `{share}% coins`
	end
	return if faster > 0 then `+{faster}% speed, {share}% coins` else `{share}% coins`
end

-- (helperStats) The line under a hired helper's name: their level and what it gives. `big` is the bigSteps switch as
-- the rows were made with (HelperViewRules.rows); nil lets WorkerRules read it. `ten` is helperTen the same way.
function HelperViewRules.statText(row: Row, fit: number?, big: boolean?, ten: boolean?): string?
	local level = row.level
	if not row.hired or level == nil then
		return nil
	end
	local top = if level >= WorkerRules.maxLevel(big, ten) then " (top)" else ""
	if (fit or 1) >= 3 then
		return `Lv {level}{top}`
	end
	return `Lv {level}{top} · {statWords(level, fit, big, ten)}`
end

-- (helperStats) What the next level adds, shown in green under the stats, or nil at the top level.
function HelperViewRules.nextText(row: Row, fit: number?, big: boolean?, ten: boolean?): string?
	local level = row.level
	if not row.hired or level == nil or level >= WorkerRules.maxLevel(big, ten) then
		return nil
	end
	return `Next: {statWords(level + 1, fit, big, ten)}`
end

-- (helperStats) The notice when `name` reaches `level`.
function HelperViewRules.levelNotice(name: string, level: number): string
	return `{name} is level {level}! Now {statWords(level)}`
end

-- The pet beside helper `id` (in their first slot, else their second), or nil: the pet box on their row.
export type Pet = { id: number, kind: string, star: number, slot: string? } -- the shape of CrateRules.Pet
function HelperViewRules.petOf(id: string, pets: { Pet }): Pet?
	local second: Pet? = nil
	for _, pet in pets do
		if pet.slot == `{id}1` then
			return pet
		elseif pet.slot == `{id}2` then
			second = pet
		end
	end
	return second
end

-- (switch helperPetTwo, issue 3928; Derek 2026-12-22: "show a 2nd box with pet beside the other box (only if they have
-- the pass and 2 pets equipped per helper)") The pet in helper `id`'s second slot when their row shows a second pet
-- box: with the Second pet slot pass (`pass`) and a pet in both of their slots. Else nil, and the row has one box.
HelperViewRules.PET_TWO_FLAG = "helperPetTwo"

function HelperViewRules.secondPetOf(id: string, pets: { Pet }, pass: boolean): Pet?
	if not pass then
		return nil
	end
	local first: Pet?, second: Pet? = nil, nil
	for _, pet in pets do
		if pet.slot == `{id}1` then
			first = pet
		elseif pet.slot == `{id}2` then
			second = pet
		end
	end
	return if first then second else nil
end

return HelperViewRules
