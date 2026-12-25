--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapEvenRules = require(Shared:WaitForChild("RecapEvenRules"))

return function()
	describe("RecapEvenRules", function()
		it("is off by default (issue 3501)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapEvenRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapEvenRules.FLAG) ~= nil).to.equal(true)
		end)

		it("needs recapTidy, recapMiddle and recapCalm too", function()
			local function only(...: string): (string) -> boolean
				local names = { ... }
				return function(name: string): boolean
					return table.find(names, name) ~= nil
				end
			end
			expect(RecapEvenRules.on(only("recapEven", "recapTidy", "recapMiddle", "recapCalm"))).to.equal(
				true
			)
			expect(RecapEvenRules.on(only("recapEven", "recapMiddle", "recapCalm"))).to.equal(false)
			expect(RecapEvenRules.on(only("recapTidy", "recapMiddle", "recapCalm"))).to.equal(false)
		end)

		it("keeps a lone last row to its side with recapLoneLeft on (issue 3735)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapEvenRules.LONE_LEFT_FLAG]).to.equal(true)
			local function only(...: string): (string) -> boolean
				local names = { ... }
				return function(name: string): boolean
					return table.find(names, name) ~= nil
				end
			end
			expect(
				RecapEvenRules.loneLeftOn(
					only("recapLoneLeft", "recapEven", "recapTidy", "recapMiddle", "recapCalm")
				)
			).to.equal(true)
			expect(
				RecapEvenRules.loneLeftOn(
					only("recapLoneLeft", "recapTidy", "recapMiddle", "recapCalm")
				)
			).to.equal(false)
			expect(RecapEvenRules.centreLines(true, false)).to.equal(true)
			expect(RecapEvenRules.centreLines(true, true)).to.equal(false)
			expect(RecapEvenRules.centreLines(false, false)).to.equal(false)
		end)

		it("gives every row box half the line less the gap", function()
			expect(RecapEvenRules.width(406, 6)).to.equal(200)
			expect(RecapEvenRules.width(0, 6)).to.equal(0)
		end)

		it("gives the pass row short words and leaves the rest", function()
			expect(RecapEvenRules.say("4x Coins and Golden Sponge")).to.equal("4x Coins + Sponge")
			expect(RecapEvenRules.say("2x Coins and Golden Sponge")).to.equal("2x Coins + Sponge")
			expect(RecapEvenRules.say("4x Coins")).to.equal("4x Coins")
			expect(RecapEvenRules.say("Golden Sponge")).to.equal("Golden Sponge")
			expect(RecapEvenRules.say("Spa stations bonus")).to.equal("Spa stations bonus")
		end)
	end)
end
