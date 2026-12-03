--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RollRules = require(Shared:WaitForChild("RollRules"))

return function()
	describe("RollRules (petRoll, issue 1246)", function()
		local function rank(kind: string): number
			return table.find(CatRules.RARITIES, CrateRules.rarityOf(kind) or "Common") or 1
		end

		it("lands on the pet won and never shows a rarer pet beside the stop", function()
			local seed = 0
			local function random(): number
				seed = (seed * 9301 + 49297) % 233280
				return seed / 233280
			end
			for _, kind in CrateRules.KINDS do
				for _, entry in CrateRules.odds(kind) do
					for _ = 1, 20 do
						local strip = RollRules.strip(kind, entry.pet, random)
						expect(#strip).to.equal(RollRules.CARDS)
						expect(strip[RollRules.LAND]).to.equal(entry.pet)
						for index = RollRules.LAND - RollRules.CALM, RollRules.LAND + RollRules.CALM do
							if strip[index] then
								expect(rank(strip[index]) <= rank(entry.pet)).to.equal(true)
							end
						end
					end
				end
			end
		end)

		it("eases to a stop at the same time for every pet", function()
			expect(RollRules.at(0)).to.equal(0)
			expect(RollRules.at(RollRules.SECONDS)).to.equal(1)
			expect(RollRules.at(RollRules.SECONDS * 2)).to.equal(1)
			expect(RollRules.at(RollRules.SECONDS / 2) > 0.5).to.equal(true)
		end)

		it("cannot be skipped on the first opening", function()
			expect(RollRules.canSkip(0)).to.equal(false)
			expect(RollRules.canSkip(3)).to.equal(true)
		end)

		it(
			"lets the second roll of a first session be skipped, whatever order the pets update comes in",
			function()
				-- no pets at join: the first roll is locked, the next one is not (Sync on #1246: the count stayed 0)
				expect(RollRules.canSkip(RollRules.before(0, 0))).to.equal(false)
				expect(RollRules.canSkip(RollRules.before(0, 1))).to.equal(true)
				-- pets owned at join, or the count not heard yet: never locked
				expect(RollRules.canSkip(RollRules.before(2, 0))).to.equal(true)
				expect(RollRules.canSkip(RollRules.before(nil, 0))).to.equal(true)
			end
		)

		it("ships its three switches off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT.petRoll).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT.crateCorner).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT.crateTip).to.equal(true)
		end)
	end)
end
