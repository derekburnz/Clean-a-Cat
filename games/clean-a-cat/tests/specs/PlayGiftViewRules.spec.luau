--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))
local PlayGiftViewRules = require(Shared:WaitForChild("PlayGiftViewRules"))

return function()
	local steps = PlayGiftRules.STEPS

	describe("PlayGiftViewRules.hero", function()
		it("counts down to the first gift on a fresh day", function()
			local hero = PlayGiftViewRules.hero(steps[1].at - 65, 0)
			expect(hero.state).to.equal("wait")
			expect(hero.index).to.equal(1)
			expect(hero.icon).to.equal("Coins")
			expect(hero.clock).to.equal("1:05")
		end)

		it("shows the next gift to take as ready, with no clock", function()
			local hero = PlayGiftViewRules.hero(steps[3].at + 10, 1)
			expect(hero.state).to.equal("ready")
			expect(hero.index).to.equal(2)
			expect(hero.clock).to.equal("")
			expect(hero.words).to.equal("6 supplies")
		end)

		it("is done once every gift is taken", function()
			local hero = PlayGiftViewRules.hero(steps[#steps].at + 100, #steps)
			expect(hero.state).to.equal("done")
			expect(hero.index).to.equal(nil)
			expect(hero.icon).to.equal("Check")
		end)
	end)

	describe("PlayGiftViewRules.what", function()
		it("says what each gift gives, short enough for the track", function()
			expect(PlayGiftViewRules.what(1)).to.equal("50")
			expect(PlayGiftViewRules.what(2)).to.equal("6 supplies")
			expect(PlayGiftViewRules.what(99)).to.equal("")
		end)
	end)

	describe("PlayGiftViewRules.trackFill", function()
		it("is empty up to the first gift and full from the last", function()
			expect(PlayGiftViewRules.trackFill(0)).to.equal(0)
			expect(PlayGiftViewRules.trackFill(steps[1].at)).to.equal(0)
			expect(PlayGiftViewRules.trackFill(steps[#steps].at)).to.equal(1)
			expect(PlayGiftViewRules.trackFill(10 ^ 6)).to.equal(1)
			expect(PlayGiftViewRules.trackFill(0 / 0)).to.equal(0)
		end)

		it("reaches each gift's place at its own minutes", function()
			for index, step in steps do
				expect(
					math.abs(PlayGiftViewRules.trackFill(step.at) - (index - 1) / (#steps - 1))
						< 1e-9
				).to.equal(true)
			end
		end)

		it("is halfway between two gifts halfway through their minutes", function()
			local mid = (steps[3].at + steps[4].at) / 2
			local want = 2.5 / (#steps - 1)
			expect(math.abs(PlayGiftViewRules.trackFill(mid) - want) < 1e-9).to.equal(true)
		end)
	end)
end
