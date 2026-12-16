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

		it("with ringDoorCat only a cat in the arms is in a ring's way (issue 3309)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WalkUpRules.DOOR_FLAG]).to.equal(true)
			-- on: a cat waiting at the door with its customer leaves the rings free
			expect(WalkUpRules.carried(nil, true)).to.equal(false)
			expect(WalkUpRules.carried("door", true)).to.equal(false)
			expect(WalkUpRules.carried("arms", true)).to.equal(true)
			-- off: as shipped, any carry state holds the rings shut
			expect(WalkUpRules.carried(nil, false)).to.equal(false)
			expect(WalkUpRules.carried("door", false)).to.equal(true)
			expect(WalkUpRules.carried("arms", false)).to.equal(true)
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

		it("ships the town stands behind walkUpStands, off by default", function()
			expect(WalkUpRules.FLAG).to.equal("walkUpStands")
			expect(LiveFlags.OFF_BY_DEFAULT.walkUpStands).to.equal(true)
			expect(WalkUpRules.RADIUS).to.be.near(5.6, 1e-9)
		end)

		it(
			"takes a visit in the session's first minutes as served, so nothing pops up later",
			function()
				local s, action = WalkUpRules.step(WalkUpRules.AWAY, 1, 3, true, true)
				expect(action).to.equal(nil)
				expect(s.done).to.equal(true)
				s, action = WalkUpRules.step(s, 1, 3, true, false) -- the minutes pass while standing there
				expect(action).to.equal(nil)
				s, action = WalkUpRules.step(s, 20, 3, true, false)
				s, action = WalkUpRules.step(s, 1, 3, true, false)
				expect(action).to.equal("open")
				-- skip never closes or reopens a visit already served
				local _, again = WalkUpRules.step(s, 1, 3, true, true)
				expect(again).to.equal(nil)
			end
		)

		it("fits a ring so its leave edge stays inside the server's reach", function()
			local r = WalkUpRules.fit(WalkUpRules.RADIUS, 2, 20)
			expect(r <= WalkUpRules.RADIUS).to.equal(true)
			expect(2 + 2 * r + WalkUpRules.LEAVE_EXTRA <= 20 - WalkUpRules.EDGE_SLACK).to.equal(
				true
			)
			expect(WalkUpRules.fit(8, 4, 20)).to.equal(6)
			expect(WalkUpRules.fit(8, 0, nil)).to.equal(8)
			expect(WalkUpRules.fit(8, 30, 20)).to.equal(WalkUpRules.MIN_RADIUS)
		end)

		it("keeps rings apart by RING_GAP, both shrinking alike", function()
			local radii = WalkUpRules.apart({
				{ x = 0, z = 0, radius = 5 },
				{ x = 10, z = 0, radius = 5 },
				{ x = 100, z = 0, radius = 5 },
			})
			expect(radii[1]).to.be.near(4.5, 1e-9)
			expect(radii[2]).to.be.near(4.5, 1e-9)
			expect(radii[3]).to.equal(5)
			expect(radii[1] + radii[2] + WalkUpRules.RING_GAP <= 10 + 1e-9).to.equal(true)
			local tight =
				WalkUpRules.apart({ { x = 0, z = 0, radius = 5 }, { x = 1, z = 0, radius = 5 } })
			expect(tight[1]).to.equal(WalkUpRules.MIN_RADIUS)
		end)

		it("opens only the ring the player is deepest inside", function()
			expect(WalkUpRules.pick({})).to.equal(nil)
			expect(WalkUpRules.pick({
				{ name = "Stall", distance = 4, radius = 5 },
				{ name = "Feedback", distance = 1, radius = 5 },
			})).to.equal("Feedback")
		end)
		it(
			"opens after the load in, not 3 minutes later, and fits a centred ring inside a reach (issue 2567)",
			function()
				expect(WalkUpRules.SETTLE_SECONDS <= 15).to.equal(true)
				expect(WalkUpRules.fitAround(8, nil)).to.equal(8)
				expect(WalkUpRules.fitAround(8, 20)).to.equal(8)
				local room = 10 - WalkUpRules.EDGE_SLACK - WalkUpRules.LEAVE_EXTRA
				expect(WalkUpRules.fitAround(8, 10)).to.equal(room)
				expect(WalkUpRules.fitAround(8, 1)).to.equal(WalkUpRules.MIN_RADIUS)
			end
		)
	end)
end
