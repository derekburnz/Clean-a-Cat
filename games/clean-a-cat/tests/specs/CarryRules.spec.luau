--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))

return function()
	local function on(_flag: string): boolean
		return true
	end
	local function off(_flag: string): boolean
		return false
	end
	local function only(name: string): (string) -> boolean
		return function(flag: string): boolean
			return flag == name
		end
	end

	describe("CarryRules.carried", function()
		it("carries a customer's cat while both switches are on", function()
			expect(CarryRules.carried("Smudge", nil, nil, on)).to.equal(true)
		end)

		it("never carries with either switch off", function()
			expect(CarryRules.carried("Smudge", nil, nil, off)).to.equal(false)
			expect(CarryRules.carried("Smudge", nil, nil, only(CarryRules.FLAG))).to.equal(false)
			expect(CarryRules.carried("Smudge", nil, nil, only(CarryRules.CUSTOMERS_FLAG))).to.equal(
				false
			)
		end)

		it("never carries a stray, the opening's kitten or the prototype's cat", function()
			expect(CarryRules.carried("Smudge", true, nil, on)).to.equal(false)
			expect(CarryRules.carried("Suds", nil, true, on)).to.equal(false)
			expect(CarryRules.carried(nil, nil, nil, on)).to.equal(false)
		end)
	end)

	describe("CarryRules.within", function()
		it("measures along the ground only", function()
			expect(CarryRules.within(Vector3.new(3, 50, 4), Vector3.zero, 5)).to.equal(true)
			expect(CarryRules.within(Vector3.new(3, 0, 4.1), Vector3.zero, 5)).to.equal(false)
		end)
	end)

	describe("CarryRules.autoPlace", function()
		local tub = Vector3.new(10, 2, 10)
		local function at(away: number): Vector3
			return tub + Vector3.new(away, 3, 0)
		end

		it("asks inside the auto reach, which sits inside the server's own reach", function()
			expect(CarryRules.AUTO_PLACE_REACH < CarryRules.PLACE_REACH).to.equal(true)
			expect(CarryRules.AUTO_REARM_REACH > CarryRules.AUTO_PLACE_REACH).to.equal(true)
			expect(CarryRules.autoPlace(at(CarryRules.AUTO_PLACE_REACH - 0.5), tub, true)).to.equal(
				"place"
			)
		end)

		it("never asks out of range", function()
			expect(CarryRules.autoPlace(at(CarryRules.AUTO_PLACE_REACH + 0.5), tub, true)).to.equal(
				nil
			)
			expect(CarryRules.autoPlace(at(CarryRules.PLACE_REACH), tub, true)).to.equal(nil)
		end)

		it("never asks again for a cat it already asked for, until a step back out", function()
			expect(CarryRules.autoPlace(at(1), tub, false)).to.equal(nil)
			expect(CarryRules.autoPlace(at(CarryRules.AUTO_REARM_REACH - 0.5), tub, false)).to.equal(
				nil
			)
			expect(CarryRules.autoPlace(at(CarryRules.AUTO_REARM_REACH + 0.5), tub, false)).to.equal(
				"rearm"
			)
		end)
	end)

	describe("CarryRules.modelName", function()
		it("carries the sitting body, or the dirty body when there is none", function()
			local function has(name: string): boolean
				return name == "CleanACat_Cat_Smudge_Dirty_Sit"
			end
			expect(CarryRules.modelName("Smudge", has)).to.equal("CleanACat_Cat_Smudge_Dirty_Sit")
			expect(CarryRules.modelName("Cotton", has)).to.equal("CleanACat_Cat_Cotton_Dirty")
		end)

		it("says a sit for those bodies", function()
			local function has(name: string): boolean
				return name == "CleanACat_Cat_Smudge_Dirty_Sit"
			end
			local _, held = CarryRules.modelName("Smudge", has, true)
			expect(held).to.equal("sit")
			local _, plain = CarryRules.modelName("Cotton", has)
			expect(plain).to.equal("sit")
		end)

		it("carries the held loaf under loafCarry when there is one", function()
			local function has(name: string): boolean
				return name == "CleanACat_Cat_Smudge_Dirty_Loaf"
					or name == "CleanACat_Cat_Smudge_Dirty_Sit"
			end
			local name, held = CarryRules.modelName("Smudge", has, true)
			expect(name).to.equal("CleanACat_Cat_Smudge_Dirty_Loaf")
			expect(held).to.equal("loaf")
		end)

		it("keeps the sitting body with loafCarry off", function()
			local function has(name: string): boolean
				return name == "CleanACat_Cat_Smudge_Dirty_Loaf"
					or name == "CleanACat_Cat_Smudge_Dirty_Sit"
			end
			local name, held = CarryRules.modelName("Smudge", has, false)
			expect(name).to.equal("CleanACat_Cat_Smudge_Dirty_Sit")
			expect(held).to.equal("sit")
		end)
	end)

	describe("CarryRules.helperModelName", function()
		local function has(name: string): boolean
			return name == "CleanACat_Cat_Smudge_Dirty_Loaf" or name == "CleanACat_Cat_Smudge_Loaf"
		end

		it("fetches the dirty loaf and walks back with the clean one under loafCarry", function()
			local fetch, fetchHeld = CarryRules.helperModelName("Smudge", false, has, true)
			expect(fetch).to.equal("CleanACat_Cat_Smudge_Dirty_Loaf")
			expect(fetchHeld).to.equal("loaf")
			local back, backHeld = CarryRules.helperModelName("Smudge", true, has, true)
			expect(back).to.equal("CleanACat_Cat_Smudge_Loaf")
			expect(backHeld).to.equal("loaf")
		end)

		it("keeps the sitting bodies with the switch off or no loaf", function()
			expect((CarryRules.helperModelName("Smudge", false, has, false))).to.equal(
				"CleanACat_Cat_Smudge_Dirty_Sit"
			)
			expect((CarryRules.helperModelName("Smudge", true, has))).to.equal(
				"CleanACat_Cat_Smudge_Sit"
			)
			local name, held = CarryRules.helperModelName("Cotton", true, has, true)
			expect(name).to.equal("CleanACat_Cat_Cotton_Sit")
			expect(held).to.equal("sit")
		end)
	end)

	describe("CarryRules.isLoaf", function()
		it("knows a held loaf by its name", function()
			expect(CarryRules.isLoaf("CleanACat_Cat_Smudge_Dirty_Loaf")).to.equal(true)
			expect(CarryRules.isLoaf("CleanACat_Cat_Smudge_Loaf")).to.equal(true)
			expect(CarryRules.isLoaf("CleanACat_Cat_Smudge_Dirty_Sit")).to.equal(false)
		end)
	end)

	describe("CarryRules.shownLine", function()
		it("puts the customer still holding the cat at the front", function()
			local kinds, needs = CarryRules.shownLine(
				{ "B", "C" },
				{ { "mud" }, {} },
				"door",
				"A",
				{ "smell" }
			)
			expect(#kinds).to.equal(3)
			expect(kinds[1]).to.equal("A")
			expect(kinds[2]).to.equal("B")
			expect(needs[1][1]).to.equal("smell")
			expect(#needs).to.equal(3)
		end)

		it("shows the line as it is once the cat is taken or with no carry", function()
			local line = { "B", "C" }
			local kinds = CarryRules.shownLine(line, { {}, {} }, "arms", "A", {})
			expect(#kinds).to.equal(2)
			expect(kinds[1]).to.equal("B")
			local same = CarryRules.shownLine(line, { {}, {} }, nil, nil, nil)
			expect(same).never.to.equal(line) -- a copy
			expect(#same).to.equal(2)
		end)
	end)

	describe("CarryRules.walkStops (nextCatCarry)", function()
		it("keeps walking with no move, no jump and prompts on", function()
			expect(CarryRules.walkStops(Vector3.zero, false, true)).to.equal(false)
			expect(CarryRules.walkStops(Vector3.new(0.05, 0, 0), false, true)).to.equal(false)
		end)

		it("stops on a move, a jump or a window", function()
			expect(CarryRules.walkStops(Vector3.new(0, 0, -1), false, true)).to.equal(true)
			expect(CarryRules.walkStops(Vector3.zero, true, true)).to.equal(true)
			expect(CarryRules.walkStops(Vector3.zero, false, false)).to.equal(true)
		end)
	end)

	describe("CarryRules.walkEnd (nextCatCarry)", function()
		it("stops short of the spot along the last leg, at the feet's height", function()
			local stop = CarryRules.walkEnd({ Vector3.new(0, 3, 0), Vector3.new(20, 0, 0) }, 4)
			expect(math.abs(stop.X - 16) < 1e-6).to.equal(true)
			expect(stop.Y).to.equal(3)
			expect(stop.Z).to.equal(0)
		end)

		it("measures the last leg from the corner before the spot", function()
			local stop = CarryRules.walkEnd(
				{ Vector3.new(0, 3, 0), Vector3.new(10, 3, 0), Vector3.new(10, 0, 10) },
				4
			)
			expect(stop.X).to.equal(10)
			expect(math.abs(stop.Z - 6) < 1e-6).to.equal(true)
		end)

		it("ends where the last leg starts when it is already that short", function()
			local stop = CarryRules.walkEnd({ Vector3.new(1, 3, 1), Vector3.new(2, 0, 2) }, 4)
			expect(stop.X).to.equal(1)
			expect(stop.Z).to.equal(1)
		end)

		it("stops inside the auto drop's reach of the tub", function()
			expect(CarryRules.TUB_STAND < CarryRules.AUTO_PLACE_REACH).to.equal(true)
		end)
	end)

	describe("CarryRules.walkSeconds (nextCatCarry)", function()
		it("gives the walk its time plus a grace", function()
			expect(CarryRules.walkSeconds(32, 16)).to.equal(2 + CarryRules.WALK_GRACE)
			expect(CarryRules.walkSeconds(10, 0)).to.equal(10 + CarryRules.WALK_GRACE)
		end)
	end)
end
