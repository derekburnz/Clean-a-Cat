--!strict
-- MetRules: which wash steps and spa tasks a save has met (switch firstPointer, issue 1583). Derek, 2026-12-03: "all
-- first steps of each new task (spa washing minigame) point/show with a pointer animation what they need to do until
-- they start doing it". The pointer (UI/HUD/ShowHow, Motion-FX) shows on the first meeting of each step ever, so the
-- save remembers the steps the player has started: save.met, a set of step ids.
--
-- The client names the step (RequestStepMet) and reads the set back from the Player attribute ATTRIBUTE, the ids
-- joined by commas in order ("bow,brush,scrub"); "" is a save that has met none, and nil means the switch is off or
-- the save is not loaded. It is only a memory: nothing is paid or unlocked by it, so the server checks no more than
-- the id's shape and the set's size. Pure, so tests/specs/MetRules.spec.luau covers it.
local MetRules = {}

MetRules.FLAG = "firstPointer"
MetRules.ATTRIBUTE = "MetSteps"
MetRules.MAX = 40 -- ids one save keeps: every step and task there is, with room for new ones
MetRules.MIN_LENGTH = 2
MetRules.MAX_LENGTH = 24

-- A step id from the network: letters only, starting lower case, MIN_LENGTH to MAX_LENGTH long; nil for anything else.
function MetRules.clean(raw: unknown): string?
	if type(raw) ~= "string" or #raw < MetRules.MIN_LENGTH or #raw > MetRules.MAX_LENGTH then
		return nil
	end
	if string.match(raw, "^%l%a*$") == nil then
		return nil
	end
	return raw
end

-- The set as kept: only well formed ids set to true (a save edited or written by a later build may hold others).
local function ids(met: unknown): { string }
	local list: { string } = {}
	if type(met) == "table" then
		for id, value in met :: { [any]: any } do
			if value == true and MetRules.clean(id) ~= nil then
				table.insert(list, id)
			end
		end
	end
	table.sort(list)
	return list
end

-- How many steps the save has met.
function MetRules.count(met: unknown): number
	return #ids(met)
end

-- Marks step `raw` as met in `met`. True when the set changed: a well formed id, not met yet, with room left.
function MetRules.add(met: { [string]: boolean }, raw: unknown): boolean
	local id = MetRules.clean(raw)
	if id == nil or met[id] == true or MetRules.count(met) >= MetRules.MAX then
		return false
	end
	met[id] = true
	return true
end

-- The attribute's text for a set: its ids in order, joined by commas.
function MetRules.text(met: unknown): string
	return table.concat(ids(met), ",")
end

-- Whether the attribute's `text` says step `id` was met. False for a text that is not there (the switch off).
function MetRules.has(text: unknown, id: string): boolean
	if type(text) ~= "string" or MetRules.clean(id) == nil then
		return false
	end
	return string.find("," .. text .. ",", "," .. id .. ",", 1, true) ~= nil
end

return MetRules
