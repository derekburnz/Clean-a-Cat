--!strict
-- ExpeditionViewRules: what the Expedition window shows (issue 3417, switch hotelExpeditions), worked out from the
-- server's state and the player's pets so the window itself only draws. Pure; tests/specs/ExpeditionViewRules.spec.luau.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local ExpeditionRules = require(script.Parent:WaitForChild("ExpeditionRules"))

local ExpeditionViewRules = {}

ExpeditionViewRules.WINDOW = "Expeditions"
ExpeditionViewRules.TITLE = "Expeditions"
ExpeditionViewRules.PROMPT = "Expeditions"
ExpeditionViewRules.ALL_OUT = "Expeditions full" -- the start button while every expedition is out

-- The reward pictures: names of the approved HUD icons (HUD/Icons IMAGES), no new upload needed. "none" has no picture.
ExpeditionViewRules.REWARD_ICONS = table.freeze({
	none = "Paw",
	supply = "SupplyShampoo",
	crate = "Crate",
	bow = "Bow",
	goodCrate = "CrateRoyal",
	coins = "Coins",
}) :: { [string]: string }
ExpeditionViewRules.REWARD_SHORT = table.freeze({
	none = "No extra",
	supply = "Supplies",
	crate = "Crate",
	bow = "Bow",
	goodCrate = "Royal crate",
}) :: { [string]: string }
ExpeditionViewRules.THEME_GLYPHS = table.freeze({
	easy = "🌿",
	medium = "🐟",
	hard = "🌙",
	extreme = "☁️",
}) :: { [string]: string }

export type View = {
	open: boolean,
	wins: { [string]: number },
	crews: { [string]: ExpeditionRules.Crew },
	now: number,
	nextBow: string?, -- (issue 3572) the bow a "new bow" roll gives; nil: a Bubble Crate instead
}
ExpeditionViewRules.EMPTY = { open = false, wins = {}, crews = {}, now = 0, nextBow = nil } :: View

-- The server's event, safe whatever arrives.
function ExpeditionViewRules.clean(raw: unknown): View
	if type(raw) ~= "table" then
		return ExpeditionViewRules.EMPTY
	end
	local data = raw :: any
	local state = ExpeditionRules.clean({ wins = data.wins, crews = data.crews })
	return {
		open = data.open == true,
		wins = state.wins,
		crews = state.crews,
		now = if type(data.now) == "number" then data.now else 0,
		nextBow = if type(data.nextBow) == "string" and #data.nextBow <= 16
			then data.nextBow
			else nil,
	}
end

-- Time as a child reads it: "10 min", "2 hours", "45 sec".
function ExpeditionViewRules.timeText(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	if seconds < 60 then
		return `{seconds} sec`
	elseif seconds < 3600 then
		return `{math.ceil(seconds / 60)} min`
	end
	local hours = math.ceil(seconds / 360) / 10 -- tenths of an hour, rounded up
	local whole = if hours % 1 == 0
		then tostring(math.floor(hours))
		else string.format("%.1f", hours)
	return `{whole} {if hours == 1 then "hour" else "hours"}`
end

export type Tab = {
	key: string,
	name: string,
	time: string,
	locked: boolean,
	lockText: string?,
	glyph: string,
}

-- The four expedition tabs, in order, with what a locked one needs.
function ExpeditionViewRules.tabs(view: View): { Tab }
	local state: ExpeditionRules.State = { wins = view.wins, crews = view.crews }
	local out: { Tab } = {}
	for i, entry in ExpeditionRules.LIST do
		local locked = not ExpeditionRules.unlocked(state, entry.key)
		local lockText: string? = nil
		if locked then
			local before = ExpeditionRules.LIST[i - 1]
			local have = math.min(view.wins[before.key] or 0, ExpeditionRules.WINS_TO_UNLOCK)
			lockText =
				`Win {before.name} {ExpeditionRules.WINS_TO_UNLOCK} times ({have}/{ExpeditionRules.WINS_TO_UNLOCK})`
		end
		table.insert(out, {
			key = entry.key,
			name = entry.name,
			time = ExpeditionViewRules.timeText(entry.minutes * 60),
			locked = locked,
			lockText = lockText,
			glyph = ExpeditionViewRules.THEME_GLYPHS[entry.key] or "",
		})
	end
	return out
end

export type Slot = { petId: number?, kind: string?, rarity: string? }

-- The crew's four slots: the picked pets in the order picked, then empty ones.
function ExpeditionViewRules.slots(picked: { number }, pets: { CrateRules.Pet }): { Slot }
	local byId: { [number]: CrateRules.Pet } = {}
	for _, pet in pets do
		byId[pet.id] = pet
	end
	local out: { Slot } = {}
	for index = 1, ExpeditionRules.MAX_CREW do
		local pet = if picked[index] then byId[picked[index]] else nil
		table.insert(out, {
			petId = if pet then pet.id else nil,
			kind = if pet then pet.kind else nil,
			rarity = if pet then CrateRules.rarityOf(pet.kind) else nil,
		})
	end
	return out
end

-- The picks that are still spare pets, in order, at most the crew size (a pet sent or equipped elsewhere falls out).
function ExpeditionViewRules.keepPicks(picked: { number }, spare: { CrateRules.Pet }): { number }
	local ok: { [number]: boolean } = {}
	for _, pet in spare do
		ok[pet.id] = true
	end
	local out: { number } = {}
	for _, id in picked do
		if ok[id] and #out < ExpeditionRules.MAX_CREW and not table.find(out, id) then
			table.insert(out, id)
		end
	end
	return out
end

-- Taps a picker pet: in the crew it leaves, else it joins when there is room.
function ExpeditionViewRules.toggle(picked: { number }, id: number): { number }
	local out = table.clone(picked)
	local at = table.find(out, id)
	if at then
		table.remove(out, at)
	elseif #out < ExpeditionRules.MAX_CREW then
		table.insert(out, id)
	end
	return out
end

export type Summary = {
	chance: number,
	power: number,
	need: number,
	requirement: string?, -- "Needs a Rare pet or better", while the crew has none
	canStart: boolean,
	startText: string,
}

-- The crew's chance and whether Start is on, with the words under it when it is not.
function ExpeditionViewRules.summary(
	view: View,
	expedition: ExpeditionRules.Expedition,
	picked: { number },
	pets: { CrateRules.Pet },
	sure: boolean? -- (firstSure, issue 4234) ExpeditionRules.sureNext: this crew cannot miss
): Summary
	local byId: { [number]: CrateRules.Pet } = {}
	for _, pet in pets do
		byId[pet.id] = pet
	end
	local crew: { CrateRules.Pet } = {}
	for _, id in picked do
		if byId[id] then
			table.insert(crew, byId[id])
		end
	end
	local state: ExpeditionRules.State = { wins = view.wins, crews = view.crews }
	local power = ExpeditionRules.power(crew)
	local requirement: string? = nil
	if #crew > 0 and not ExpeditionRules.meetsRequirement(expedition, crew) then
		requirement = `Needs a {expedition.requires} pet or better`
	end
	local startText = "Start"
	local can = #crew > 0 and requirement == nil
	if not ExpeditionRules.unlocked(state, expedition.key) then
		can, startText = false, "Locked"
	elseif ExpeditionRules.freeSlot(state) == nil then
		can, startText = false, ExpeditionViewRules.ALL_OUT
	elseif #crew == 0 then
		startText = "Pick pets"
	elseif requirement then
		startText = "Need " .. (expedition.requires or "")
	end
	return {
		chance = ExpeditionRules.chanceFor(expedition, crew, sure),
		power = power,
		need = expedition.need,
		requirement = requirement,
		canStart = can,
		startText = startText,
	}
end

export type CrewCard = {
	slot: string,
	name: string,
	glyph: string,
	line: string,
	ready: boolean,
	count: number,
}

-- The crews away, one card each: the time left, or ready to collect.
function ExpeditionViewRules.crewCards(view: View, now: number): { CrewCard }
	local out: { CrewCard } = {}
	for slot = 1, ExpeditionRules.SLOTS do
		local crew = view.crews[tostring(slot)]
		local expedition = if crew then ExpeditionRules.get(crew.key) else nil
		if crew and expedition then
			local left = crew.endsAt - now
			table.insert(out, {
				slot = tostring(slot),
				name = expedition.name,
				glyph = ExpeditionViewRules.THEME_GLYPHS[expedition.key] or "",
				line = if left <= 0
					then "Back! Tap to collect"
					else `{ExpeditionViewRules.timeText(left)} left`,
				ready = left <= 0,
				count = #crew.pets,
			})
		end
	end
	return out
end

return ExpeditionViewRules
