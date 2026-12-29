--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrewPlayRules = require(Shared:WaitForChild("CrewPlayRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local HotelLifeRules = require(Shared:WaitForChild("HotelLifeRules"))
local HotelPlayRules = require(Shared:WaitForChild("HotelPlayRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local function pet(id: number, star: number?): CrateRules.Pet
	return { id = id, kind = "Clover", star = star or 1, slot = nil }
end

local function away(crews: { [string]: any }): ExpeditionRules.State
	return ExpeditionRules.clean({ crews = crews })
end

local function size(map: { [string]: any }): number
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

return function()
	describe("CrewPlayRules", function()
		it("ships behind a switch that starts off and needs expeditions", function()
			expect(table.find(LiveFlags.KEYS, CrewPlayRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CrewPlayRules.FLAG]).to.equal(true)
			expect(CrewPlayRules.on(function(_flag: string): boolean
				return true
			end)).to.equal(true)
			for _, off in { CrewPlayRules.FLAG, ExpeditionRules.FLAG } do
				expect(CrewPlayRules.on(function(flag: string): boolean
					return flag ~= off
				end)).to.equal(false)
			end
		end)

		it("shows each crew pet and nobody else", function()
			local state = away({
				["1"] = { key = "easy", pets = { 1, 2 }, startAt = 0, endsAt = 600 },
				["2"] = { key = "medium", pets = { 4, 99 }, startAt = 0, endsAt = 1800 },
			})
			local guests = CrewPlayRules.guests(state, { pet(1), pet(2, 3), pet(3), pet(4) })
			expect(size(guests)).to.equal(3) -- pet 3 stayed home and pet 99 is not in the save
			expect(guests[CrewPlayRules.key(3)]).to.equal(nil)
			local second = guests[CrewPlayRules.key(2)]
			expect(second.pet).to.equal(2)
			expect(second.star).to.equal(3)
			expect(second.endsAt).to.equal(600)
			expect(guests[CrewPlayRules.key(4)].endsAt).to.equal(1800)
			expect(size(CrewPlayRules.guests(away({}), { pet(1) }))).to.equal(0)
		end)

		it("crewNoLine: a pet leaves the room when its run is over, the others play on", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CrewPlayRules.NO_LINE_FLAG]).to.equal(true)
			local state = away({
				["1"] = { key = "easy", pets = { 1, 2 }, startAt = 0, endsAt = 600 },
				["2"] = { key = "medium", pets = { 4 }, startAt = 0, endsAt = 1800 },
			})
			local pets = { pet(1), pet(2), pet(4) }
			expect(size(CrewPlayRules.guests(state, pets, 599))).to.equal(3)
			local later = CrewPlayRules.guests(state, pets, 600)
			expect(size(later)).to.equal(1)
			expect(later[CrewPlayRules.key(4)]).to.be.ok()
			expect(size(CrewPlayRules.guests(state, pets, 1800))).to.equal(0)
			expect(size(CrewPlayRules.guests(state, pets))).to.equal(3) -- switch off: they still wait
		end)

		it("never shares a guest number with a room, up to the largest pet id", function()
			expect(tonumber(CrewPlayRules.key(1)) :: number > HotelRules.MAX_ROOMS).to.equal(true)
			local top = ExpeditionRules.MAX_PET_ID
			expect(CrewPlayRules.key(top)).to.equal("1000000100")
			-- HotelService reads the number off the model and makes the key from it again
			expect(tostring(tonumber(CrewPlayRules.key(top)))).to.equal(CrewPlayRules.key(top))
		end)

		it("gives two full crews and four room guests a play spot each", function()
			local kinds = {}
			for _, kind in { "tree", "bed", "bowl", "tunnel", "shelf", "toy" } do
				for _ = 1, 4 do
					table.insert(kinds, kind)
				end
			end
			local claims: HotelPlayRules.Claims = {}
			local keys = { "1", "2", "3", "4" }
			for id = 1, 8 do
				table.insert(keys, CrewPlayRules.key(id))
			end
			for i, key in keys do
				expect(HotelLifeRules.claim(claims, kinds, key, (i * 0.37) % 1)).to.be.ok()
			end
			local held = 0
			for _ in claims do
				held += 1
			end
			expect(held).to.equal(#keys)
		end)

		it("marks a change when a crew leaves, is back or is collected", function()
			local state = away({
				["1"] = { key = "easy", pets = { 1 }, startAt = 0, endsAt = 600 },
			})
			local out = CrewPlayRules.mark(state, 10)
			expect(out).never.to.equal(CrewPlayRules.mark(away({}), 10))
			expect(CrewPlayRules.mark(state, 599)).to.equal(out)
			expect(CrewPlayRules.mark(state, 600)).never.to.equal(out)
			expect(CrewPlayRules.mark(away({}), 10)).to.equal("")
		end)
	end)
end
