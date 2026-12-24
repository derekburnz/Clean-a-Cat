--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PetEvenRules = require(Shared:WaitForChild("PetEvenRules"))

return function()
	describe("PetEvenRules", function()
		it("ships both switches off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PetEvenRules.FLAG]).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[PetEvenRules.SLOTS_FLAG]).to.equal(true)
		end)

		it("shares the list's height over whole rows of one size", function()
			-- Derek's picture: two pets, three across, a box needing 320 px in a list 730 px tall: two rows
			local rows, high = PetEvenRules.rows(2, 3, 320, 730, 10)
			expect(rows).to.equal(2)
			expect(high).to.equal(360)
			-- the last row ends at the list's foot
			expect(PetEvenRules.top(2, high, 10) + high).to.equal(730)
		end)

		it("never makes a box lower than the pet that needs the most", function()
			local rows, high = PetEvenRules.rows(3, 3, 320, 320, 10)
			expect(rows).to.equal(1)
			expect(high).to.equal(320)
			rows, high = PetEvenRules.rows(1, 3, 320, 200, 10)
			expect(rows).to.equal(1)
			expect(high).to.equal(320)
		end)

		it("keeps the boxes as they need where the list scrolls", function()
			-- eleven pets are four rows, the view holds two
			local rows, high = PetEvenRules.rows(11, 3, 320, 730, 10)
			expect(rows).to.equal(4)
			expect(high).to.equal(320)
		end)

		it("counts rows that just fit", function()
			local rows, high = PetEvenRules.rows(4, 3, 300, 610, 10)
			expect(rows).to.equal(2)
			expect(high).to.equal(300)
		end)

		it("puts each row right under the one above", function()
			expect(PetEvenRules.top(1, 300, 10)).to.equal(0)
			expect(PetEvenRules.top(3, 300, 10)).to.equal(620)
		end)

		it("grows the slot bars into the room, never past it", function()
			-- four bars of 84 px, 10 px apart, in 600 px: 1.4 at most
			expect(PetEvenRules.barGrow(600, 4, 84, 10, 1.4)).to.be.near(1.4, 0.001)
			-- 420 px: (420 - 30) / 336 = 1.16, down to a whole step
			local grow = PetEvenRules.barGrow(420, 4, 84, 10, 1.4)
			expect(grow).to.be.near(1.15, 0.001)
			expect(4 * 84 * grow + 30 <= 420).to.equal(true)
		end)

		it("leaves the bars as drawn with no room, no bars or a narrow list", function()
			expect(PetEvenRules.barGrow(300, 4, 84, 10, 1.4)).to.equal(1)
			expect(PetEvenRules.barGrow(600, 0, 84, 10, 1.4)).to.equal(1)
			expect(PetEvenRules.barGrow(600, 4, 84, 10, 1)).to.equal(1)
			expect(PetEvenRules.barMost(300)).to.equal(1)
			expect(PetEvenRules.barMost(440)).to.be.near(1.1, 0.001)
			expect(PetEvenRules.barMost(900)).to.equal(1.25)
		end)
	end)
end
