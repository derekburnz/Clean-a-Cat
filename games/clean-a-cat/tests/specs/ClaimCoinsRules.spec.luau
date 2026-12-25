--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClaimCoinsRules = require(Shared:WaitForChild("ClaimCoinsRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("ClaimCoinsRules", function()
		it("is off by default and needs recapClaim and coinBump (issue 3770)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ClaimCoinsRules.FLAG]).to.equal(true)
			local function only(...: string): (string) -> boolean
				local names = { ... }
				return function(name: string): boolean
					return table.find(names, name) ~= nil
				end
			end
			expect(ClaimCoinsRules.on(only("claimCoins", "recapClaim", "coinBump"))).to.equal(true)
			expect(ClaimCoinsRules.on(only("claimCoins", "recapClaim"))).to.equal(false)
			expect(ClaimCoinsRules.on(only("recapClaim", "coinBump"))).to.equal(false)
		end)

		it("holds the balance less the card's total, never below 0", function()
			expect(ClaimCoinsRules.held(5000, 1998)).to.equal(3002)
			expect(ClaimCoinsRules.held(100, 1998)).to.equal(0)
			expect(ClaimCoinsRules.held(100, -5)).to.equal(100)
			expect(ClaimCoinsRules.held(100, 0 / 0)).to.equal(100)
		end)

		it("flies more coins for a bigger total, within its bounds", function()
			expect(ClaimCoinsRules.count(0)).to.equal(0)
			expect(ClaimCoinsRules.count(1)).to.equal(ClaimCoinsRules.FEWEST)
			local small, big = ClaimCoinsRules.count(30), ClaimCoinsRules.count(2000)
			expect(big > small).to.equal(true)
			expect(ClaimCoinsRules.count(10 ^ 9)).to.equal(ClaimCoinsRules.MOST)
		end)

		it("moves each coin from 0 to 1 along its flight, one gap after the last", function()
			expect(ClaimCoinsRules.along(0, 1)).to.equal(0)
			expect(ClaimCoinsRules.along(ClaimCoinsRules.LEAD + ClaimCoinsRules.FLIGHT, 1)).to.equal(
				1
			)
			local t = ClaimCoinsRules.LEAD + ClaimCoinsRules.FLIGHT / 2
			expect(ClaimCoinsRules.along(t, 1) > ClaimCoinsRules.along(t, 2)).to.equal(true)
			local n = 8
			expect(ClaimCoinsRules.along(ClaimCoinsRules.length(n), n)).to.equal(1)
		end)

		it(
			"starts a coin at the total and ends it at the pill, above the straight line midway",
			function()
				local from, to = Vector2.new(400, 500), Vector2.new(1200, 40)
				local start = ClaimCoinsRules.spot(from, to, Vector2.zero, 0)
				local finish = ClaimCoinsRules.spot(from, to, Vector2.zero, 1)
				expect((start - from).Magnitude < 0.01).to.equal(true)
				expect((finish - to).Magnitude < 0.01).to.equal(true)
				local mid = ClaimCoinsRules.spot(from, to, Vector2.zero, 0.5)
				expect(mid.Y < (from.Y + to.Y) / 2).to.equal(true)
			end
		)

		it("hides a coin before take-off and shrinks it into the pill", function()
			expect(ClaimCoinsRules.scale(0)).to.equal(0)
			expect(ClaimCoinsRules.scale(1) < ClaimCoinsRules.scale(0.15)).to.equal(true)
		end)
	end)
end
