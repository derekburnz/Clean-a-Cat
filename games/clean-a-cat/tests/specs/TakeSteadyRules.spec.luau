--!strict
return function()
	local TakeSteadyRules = require(game:GetService("ReplicatedStorage").Shared.TakeSteadyRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("TakeSteadyRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TakeSteadyRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TakeSteadyRules.FLAG]).to.equal(true)
		end)

		it("asks no faster than the server lets a take through", function()
			expect(TakeSteadyRules.RESEND_SECONDS >= 1).to.equal(true)
			expect(TakeSteadyRules.RESENDS * TakeSteadyRules.RESEND_SECONDS >= 5).to.equal(true)
		end)

		it("puts the box on the cat's seat, not where its walk has got to", function()
			local pivot = CFrame.new(10, 3, 0) -- mid step up
			local bounds = CFrame.new(10, 3.5, 0.2)
			local seat = CFrame.new(4, 3, 0)
			local at = TakeSteadyRules.anchor(seat, pivot, bounds)
			expect((at.Position - Vector3.new(4, 3.5, 0.2)).Magnitude < 1e-4).to.equal(true)
			-- no seat yet: the bounds as before
			expect(TakeSteadyRules.anchor(nil, pivot, bounds)).to.equal(bounds)
			expect(TakeSteadyRules.anchor("x", pivot, bounds)).to.equal(bounds)
		end)

		it("keeps the pill on a cat that steps up while its set-down is timed again", function()
			-- a new cat is offered only once it sits
			expect(TakeSteadyRules.offered(false, 1, true, false)).to.equal(false)
			expect(TakeSteadyRules.offered(false, 1, true, true)).to.equal(true)
			-- one that had the pill keeps it
			expect(TakeSteadyRules.offered(true, 1, true, false)).to.equal(true)
			-- the server's rule: past the front only after a customer was served
			expect(TakeSteadyRules.offered(true, 2, false, true)).to.equal(false)
			expect(TakeSteadyRules.offered(true, 2, true, true)).to.equal(true)
			-- a cat with no place (left or packed) never
			expect(TakeSteadyRules.offered(true, nil, true, true)).to.equal(false)
		end)

		it("shows one pill and does not hop between cats", function()
			local order = { "a", "b", "c" }
			-- the nearest gets it first
			expect(TakeSteadyRules.pick({ a = 6, b = 3, c = 8 }, order, nil, nil, 2)).to.equal("b")
			-- walking along the counter: c is a little nearer, b keeps it
			expect(TakeSteadyRules.pick({ a = 6, b = 4, c = 3 }, order, "b", nil, 2)).to.equal("b")
			-- c clearly nearer: it moves once
			expect(TakeSteadyRules.pick({ a = 6, b = 6, c = 2 }, order, "b", nil, 2)).to.equal("c")
			-- the cat being walked up to keeps it whatever is nearer
			expect(TakeSteadyRules.pick({ a = 1, b = 9, c = 9 }, order, "a", "c", 2)).to.equal("c")
			-- the locked cat left: the nearest again
			expect(TakeSteadyRules.pick({ a = 1, b = 9 }, order, "c", "c", 2)).to.equal("a")
			-- a tie goes to the caller's order
			expect(TakeSteadyRules.pick({ a = 5, b = 5 }, order, nil, nil, 2)).to.equal("a")
			expect(TakeSteadyRules.pick({}, order, "a", nil, 2)).to.equal(nil)
		end)

		it("waits for the cat to sit, but not for ever", function()
			expect(TakeSteadyRules.settleWait(nil, 100)).to.equal(0)
			expect(TakeSteadyRules.settleWait(99, 100)).to.equal(0)
			expect(TakeSteadyRules.settleWait(101.5, 100)).to.equal(1.5)
			expect(TakeSteadyRules.settleWait(130, 100)).to.equal(TakeSteadyRules.SETTLE_WAIT)
		end)

		it("asks with the cat's place as it is at each send", function()
			expect(TakeSteadyRules.placeNow(2)).to.equal(2)
			expect(TakeSteadyRules.placeNow(1)).to.equal(1)
			expect(TakeSteadyRules.placeNow(nil)).to.equal(nil)
			expect(TakeSteadyRules.placeNow(0)).to.equal(nil)
			expect(TakeSteadyRules.placeNow(1.5)).to.equal(nil)
			expect(TakeSteadyRules.placeNow("1")).to.equal(nil)
		end)
	end)
end
