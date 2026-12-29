--!strict
-- CrewPlayRules: pets out on an expedition play in the Cat Hotel's playroom (issue 3907, switch crewPlay, off by
-- default). Derek, 2026-12-22: "also pets in expiditions should appear inside the cat hotel doing activities until
-- their run is done".
--
-- Each pet of a crew is one more playroom guest: HotelService draws it from a stay-shaped row (HotelRules.Stay) with
-- the room guests, so it takes a play spot of its own (HotelPlayRules, HotelLifeRules), walks between spots and does
-- each spot's activity. Once its run's time is up it leaves the room (switch crewNoLine, issue 5190; Derek, 2026-12-29:
-- "remove the random line of cats at the back in hotel"); with that switch off it waits on the lobby's check-out spots
-- until the player collects the crew at the Expedition Desk. Looks only: these rows are never saved, booked, paid or sent as stays.
-- Pure, so tests/specs/CrewPlayRules.spec.luau covers it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local ExpeditionRules = require(script.Parent:WaitForChild("ExpeditionRules"))
local HotelRules = require(script.Parent:WaitForChild("HotelRules"))

local CrewPlayRules = {}

CrewPlayRules.FLAG = "crewPlay"
CrewPlayRules.NO_LINE_FLAG = "crewNoLine"
CrewPlayRules.CREW_ATTRIBUTE = "HotelCrew" -- on a crew pet's model: true (awake, so no hotelPetZ over it)
CrewPlayRules.KEY_BASE = 100 -- a crew pet's guest number is this plus its id: past every room (HotelRules.MAX_ROOMS)
-- studs: the check-out spots were made for cushions that have left the playroom (issue 3721), so a waiting pet sits
-- this much lower, on the floor
CrewPlayRules.WAIT_DROP = 0.15

function CrewPlayRules.on(isOn: (flag: string) -> boolean): boolean
	return isOn(CrewPlayRules.FLAG) and ExpeditionRules.on(isOn)
end

-- The guest key of pet `id`: a whole number as a string, as the room guests' keys are.
function CrewPlayRules.key(id: number): string
	return tostring(CrewPlayRules.KEY_BASE + id)
end

-- One row per crew pet the player still has, by guest key. `endsAt` is its crew's. With `now` (crewNoLine), a crew
-- whose run is over by then has no rows.
function CrewPlayRules.guests(
	state: ExpeditionRules.State,
	pets: { CrateRules.Pet },
	now: number?
): { [string]: HotelRules.Stay }
	local endsAt: { [number]: number } = {}
	for _, crew in state.crews do
		if now and now >= crew.endsAt then
			continue
		end
		for _, id in crew.pets do
			endsAt[id] = crew.endsAt
		end
	end
	local out: { [string]: HotelRules.Stay } = {}
	for _, pet in pets do
		local ends = endsAt[pet.id]
		local rarity = CrateRules.rarityOf(pet.kind)
		if ends and rarity then
			out[CrewPlayRules.key(pet.id)] = {
				kind = pet.kind,
				rarity = rarity,
				hours = 0,
				endsAt = ends,
				pet = pet.id,
				star = pet.star,
			}
		end
	end
	return out
end

-- What the crews look like at `now`: it changes when a crew leaves, its time is up or it is collected, and only
-- then does the hotel need its guests drawn again.
function CrewPlayRules.mark(state: ExpeditionRules.State, now: number): string
	local parts: { string } = {}
	for slot = 1, ExpeditionRules.SLOTS do
		local crew = state.crews[tostring(slot)]
		if crew then
			local where = if now >= crew.endsAt then "back" else "out"
			table.insert(parts, `{slot}:{crew.startAt}:{crew.endsAt}:{where}`)
		end
	end
	return table.concat(parts, ",")
end

return CrewPlayRules
