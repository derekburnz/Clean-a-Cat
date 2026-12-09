--!strict
-- WalkUpRules (issue 2335, switch codesWalkUp): a station's window opens once a visit when calm, closes on walking away,
-- never flickers at the ring's edge, and stays shut until the player leaves when they closed it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WalkUpRules = require(Shared:WaitForChild("WalkUpRules"))

return function()
	describe("WalkUpRules", function()
		it("ships behind codesWalkUp, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT.codesWalkUp).to.equal(true)
		end)

		it("counts the edge with a gap, so standing on it never flickers", function()
			expect(WalkUpRules.inside(false, 3, 3)).to.equal(true)
			expect(WalkUpRules.inside(false, 3.5, 3)).to.equal(false)
			expect(WalkUpRules.inside(true, 3 + WalkUpRules.LEAVE_EXTRA, 3)).to.equal(true)
			expect(WalkUpRules.inside(true, 3.1 + WalkUpRules.LEAVE_EXTRA, 3)).to.equal(false)
			expect(WalkUpRules.inside(false, 0 / 0, 3)).to.equal(false)
		end)

		it("opens once a visit and closes on leaving", function()
			local s, action = WalkUpRules.step(WalkUpRules.AWAY, 10, 3, true)
			expect(action).to.equal(nil)
			s, action = WalkUpRules.step(s, 2, 3, true)
			expect(action).to.equal("open")
			s, action = WalkUpRules.step(s, 2, 3, true)
			expect(action).to.equal(nil) -- closed by hand while still there: stays shut
			s, action = WalkUpRules.step(s, 5, 3, true)
			expect(action).to.equal(nil) -- still inside the leave gap
			s, action = WalkUpRules.step(s, 20, 3, true)
			expect(action).to.equal("close")
			s, action = WalkUpRules.step(s, 2, 3, true)
			expect(action).to.equal("open") -- back again: opens again
			expect(s.done).to.equal(true)
		end)

		it("waits for calm, and a busy visit opens once it calms", function()
			local s, action = WalkUpRules.step(WalkUpRules.AWAY, 1, 3, false)
			expect(action).to.equal(nil)
			s, action = WalkUpRules.step(s, 1, 3, true)
			expect(action).to.equal("open")
			-- a visit that never opened closes nothing
			local t, leave = WalkUpRules.step(WalkUpRules.AWAY, 1, 3, false)
			t, leave = WalkUpRules.step(t, 30, 3, true)
			expect(leave).to.equal(nil)
			expect(t.inside).to.equal(false)
			-- the stand going away counts as leaving
			local _, gone = WalkUpRules.step(s, nil, 3, true)
			expect(gone).to.equal("close")
		end)

		it("opens nothing for a player who arrives inside a ring", function()
			local s, action = WalkUpRules.step(WalkUpRules.ARRIVED, 1, 3, true)
			expect(action).to.equal(nil)
			s, action = WalkUpRules.step(s, 20, 3, true)
			expect(action).to.equal("close") -- the controller closes only a window it opened
			s, action = WalkUpRules.step(s, 1, 3, true)
			expect(action).to.equal("open")
		end)

		it("reads a ring's radius from its model, with slack", function()
			expect(WalkUpRules.radiusOf(2)).to.equal(2 + WalkUpRules.RING_SLACK)
			expect(WalkUpRules.radiusOf(nil)).to.equal(
				WalkUpRules.RING_DEFAULT + WalkUpRules.RING_SLACK
			)
			expect(WalkUpRules.radiusOf("big")).to.equal(
				WalkUpRules.RING_DEFAULT + WalkUpRules.RING_SLACK
			)
			expect(WalkUpRules.radiusOf(-1)).to.equal(
				WalkUpRules.RING_DEFAULT + WalkUpRules.RING_SLACK
			)
		end)
	end)
end
