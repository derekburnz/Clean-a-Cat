--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapCalmRules = require(Shared:WaitForChild("RecapCalmRules"))

return function()
	describe("RecapCalmRules", function()
		it("is off by default (issue 3182)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapCalmRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapCalmRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps the hold hand hidden while the player keeps stroking", function()
			local s = RecapCalmRules.STROKING
			expect(RecapCalmRules.handDue(true, 10, 10 + s / 2, true)).to.equal(false)
			expect(RecapCalmRules.handDue(true, 10, 10 + s, true)).to.equal(true)
			expect(RecapCalmRules.handDue(true, nil, 10, true)).to.equal(true) -- no stroke yet: as before
			expect(RecapCalmRules.handDue(false, nil, 10, true)).to.equal(false)
			expect(RecapCalmRules.handDue(false, 10, 99, true)).to.equal(false)
		end)

		it("leaves the hold hand as before with the switch off", function()
			expect(RecapCalmRules.handDue(true, 10, 10.1, false)).to.equal(true)
			expect(RecapCalmRules.handDue(false, 10, 30, false)).to.equal(false)
		end)

		it("holds a reward popup while the recap is open, but not for ever", function()
			expect(RecapCalmRules.popWaits(true, 0, true)).to.equal(true)
			expect(RecapCalmRules.popWaits(false, 0, true)).to.equal(false)
			expect(RecapCalmRules.popWaits(true, RecapCalmRules.POP_WAIT_MAX, true)).to.equal(false)
			expect(RecapCalmRules.popWaits(true, 0, false)).to.equal(false) -- off: as before
		end)

		it("puts Next cat where the usual card has it, and never under the screen", function()
			local ref = RecapCalmRules.refHeight(72, 22, 60, 40, 64)
			local spot = RecapCalmRules.nextSpot(Vector2.new(640, 393), 760, 22, ref, 1, 716)
			expect(spot.X).to.equal(640 + 380 - 22)
			expect(spot.Y).to.equal(393 + ref / 2 - 25)
			-- a short screen: the card's padding still fits under the button
			local low = RecapCalmRules.nextSpot(Vector2.new(333, 220), 700, 14, 400, 0.75, 300)
			expect(low.Y).to.equal(300 - 17 * 0.75)
		end)

		it("moves the card so Next cat lands on its spot", function()
			local shift = RecapCalmRules.cardShift(
				Vector2.new(900, 500),
				Vector2.new(930, 540),
				Vector2.new(300, 200),
				Vector2.new(1000, 560),
				Vector2.new(0, 60),
				Vector2.new(1280, 716)
			)
			expect(shift.X).to.equal(30)
			expect(shift.Y).to.equal(40)
		end)

		it("keeps the card on the screen before the spot", function()
			-- a tall card: its top stops at the area's top
			local shift = RecapCalmRules.cardShift(
				Vector2.new(900, 700),
				Vector2.new(900, 560),
				Vector2.new(300, 100),
				Vector2.new(1000, 720),
				Vector2.new(0, 60),
				Vector2.new(1280, 716)
			)
			expect(shift.Y).to.equal(-40)
			-- taller than the area: centred on it
			local big = RecapCalmRules.cardShift(
				Vector2.new(900, 700),
				Vector2.new(900, 560),
				Vector2.new(300, 0),
				Vector2.new(1000, 800),
				Vector2.new(0, 60),
				Vector2.new(1280, 716)
			)
			expect(big.Y).to.equal(-12)
		end)

		it("knows a running build from an ended or broken one", function()
			expect(RecapCalmRules.building({ tub = { item = "tub2", endsAt = 200 } }, 100)).to.equal(
				true
			)
			expect(RecapCalmRules.building({ tub = { item = "tub2", endsAt = 100 } }, 100)).to.equal(
				false
			)
			expect(RecapCalmRules.building({}, 100)).to.equal(false)
			expect(RecapCalmRules.building(nil, 100)).to.equal(false)
			expect(RecapCalmRules.building({ tub = "x", bed = { endsAt = "soon" } }, 100)).to.equal(
				false
			)
			expect(RecapCalmRules.building({ tub = { endsAt = 0 / 0 } }, 100)).to.equal(false)
		end)

		it("asks about the build reminder only while a build runs", function()
			expect(RecapCalmRules.reminderDue(true, false, true)).to.equal(false)
			expect(RecapCalmRules.reminderDue(true, true, true)).to.equal(true)
			expect(RecapCalmRules.reminderDue(false, true, true)).to.equal(false)
			expect(RecapCalmRules.reminderDue(true, false, false)).to.equal(true) -- off: as before
		end)
	end)
end
