--!strict
-- FuseAllRules: the Pets window's Fuse all (switch fuseAll, issue 3519, Derek 2026-12-17: "make the fusing in the
-- pet menu better", "easier to find/navigate the fusing", "maybe add a fuse all"). Pure, so the confirm the player
-- sees and the fuses the server makes come from the same plan.
--
--   FuseAllRules.plan(pets, away)    every fuse Fuse all makes, in order: three of one pet at one star become one a
--                                    star higher, star by star, so nine one star pets end as one three star pet.
--                                    Pets asleep in the Cat Hotel or away on an expedition (`away`) are left out; a
--                                    pet in a slot is the one kept, so it stays in its slot. At most MAX_FUSES fuses.
--   FuseAllRules.fuseFirst(items, keyOf, can)   the Pets window's tiles with every pet that can fuse first (all
--                                    tiles of its kind and star together), the rest in their old order
--
-- The plan's `sig` names every fuse by its pets' ids. The client sends the sig of the plan it showed; the server works
-- the plan out again from the save and fuses only when the two match, so the player never gets a fuse they did not see.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))

local FuseAllRules = {}

FuseAllRules.FLAG = "fuseAll"
FuseAllRules.MAX_FUSES = 100 -- the most fuses one Fuse all makes; the sig stays under MAX_SIG at the largest ids
FuseAllRules.MAX_SIG = 4096 -- the longest sig the server reads

export type Row = {
	kind: string,
	rarity: string,
	star: number, -- the star the pets have before; they come out a star higher
	times: number, -- how many fuses: 3 * times pets go in, `times` pets come out
}

export type Plan = {
	steps: { { number } }, -- each fuse's three ids, the kept pet first, in the order the server makes them
	rows: { Row }, -- what the confirm shows: rarest first, then by name, then the lower star first
	sig: string, -- "" when there is nothing to fuse
	fuses: number,
}

local RARITY_ORDER: { [string]: number } =
	{ Legendary = 1, Epic = 2, Rare = 3, Uncommon = 4, Common = 5 }

type Entry = { id: number, slotted: boolean }

local function byId(a: Entry, b: Entry): boolean
	return a.id < b.id
end

function FuseAllRules.plan(pets: { CrateRules.Pet }, away: { [number]: boolean }?): Plan
	-- the free pets of each kind, by star
	local kinds: { [string]: { [number]: { Entry } } } = {}
	local names: { string } = {}
	for _, pet in pets do
		local rarity = CrateRules.rarityOf(pet.kind)
		local star = pet.star
		if
			rarity == nil
			or (away and away[pet.id])
			or type(star) ~= "number"
			or star % 1 ~= 0
			or star < 1
			or star >= CrateRules.MAX_STAR
		then
			continue
		end
		local byStar = kinds[pet.kind]
		if byStar == nil then
			byStar = {}
			kinds[pet.kind] = byStar
			table.insert(names, pet.kind)
		end
		local list = byStar[star]
		if list == nil then
			list = {}
			byStar[star] = list
		end
		table.insert(list, { id = pet.id, slotted = pet.slot ~= nil })
	end
	table.sort(names, function(a: string, b: string): boolean
		local ra = RARITY_ORDER[CrateRules.rarityOf(a) or ""] or 9
		local rb = RARITY_ORDER[CrateRules.rarityOf(b) or ""] or 9
		if ra ~= rb then
			return ra < rb
		end
		return a < b
	end)

	local steps: { { number } } = {}
	local rows: { Row } = {}
	local full = false
	for _, kind in names do
		local byStar = kinds[kind]
		for star = 1, CrateRules.MAX_STAR - 1 do
			local list: { Entry } = byStar[star] or {}
			local slotted: { Entry } = {}
			local free: { Entry } = {}
			for _, entry in list do
				table.insert(if entry.slotted then slotted else free, entry)
			end
			table.sort(slotted, byId)
			table.sort(free, byId)
			local times = math.floor(#list / CrateRules.FUSE_COUNT)
			times = math.min(times, FuseAllRules.MAX_FUSES - #steps)
			if times <= 0 then
				full = full or #steps >= FuseAllRules.MAX_FUSES
				continue
			end
			-- the kept pets: slotted ones first, so a pet in a slot stays in it; the two used up with each come from the
			-- free pets first, so a second slotted pet is used only when nothing else is left
			local order: { Entry } = table.clone(slotted)
			for _, entry in free do
				table.insert(order, entry)
			end
			local keep: { Entry } = {}
			local rest: { Entry } = {}
			for index, entry in order do
				if index <= times then
					table.insert(keep, entry)
				elseif not entry.slotted then
					table.insert(rest, entry)
				end
			end
			for index, entry in order do
				if index > times and entry.slotted then
					table.insert(rest, entry)
				end
			end
			local up = byStar[star + 1]
			if up == nil then
				up = {}
				byStar[star + 1] = up
			end
			for index, kept in keep do
				table.insert(steps, { kept.id, rest[2 * index - 1].id, rest[2 * index].id })
				table.insert(up, kept)
			end
			table.insert(rows, {
				kind = kind,
				rarity = CrateRules.rarityOf(kind) or "Common",
				star = star,
				times = times,
			})
		end
		if full then
			break
		end
	end

	local parts: { string } = {}
	for _, step in steps do
		table.insert(parts, table.concat(step, ","))
	end
	return { steps = steps, rows = rows, sig = table.concat(parts, ";"), fuses = #steps }
end

-- The pets that go in and come out of a plan, for the confirm's line: (in, out).
function FuseAllRules.counts(plan: Plan): (number, number)
	local made: { [number]: boolean } = {}
	local used = 0
	for _, step in plan.steps do
		for _, id in step do
			if not made[id] then
				used += 1 -- a pet a fuse before made is already counted
			end
		end
		made[step[1]] = true
	end
	return used, used - 2 * #plan.steps
end

function FuseAllRules.fuseFirst<T>(items: { T }, keyOf: (T) -> string, can: (T) -> boolean): { T }
	local ready: { [string]: boolean } = {}
	for _, item in items do
		if can(item) then
			ready[keyOf(item)] = true
		end
	end
	local first: { T } = {}
	local later: { T } = {}
	for _, item in items do
		table.insert(if ready[keyOf(item)] then first else later, item)
	end
	for _, item in later do
		table.insert(first, item)
	end
	return first
end

return table.freeze(FuseAllRules)
