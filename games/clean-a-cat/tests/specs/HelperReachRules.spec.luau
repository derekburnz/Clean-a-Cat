--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local HelperReachRules = require(game:GetService("ReplicatedStorage").Shared.HelperReachRules)
	local HelperFetchRules = require(game:GetService("ReplicatedStorage").Shared.HelperFetchRules)

	describe("HelperReachRules (helperReach, issues 4194 and 4195)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, HelperReachRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HelperReachRules.FLAG]).to.equal(true)
		end)

		it("sends one helper to the counter at a time", function()
			expect(HelperReachRules.mayClaim(0)).to.equal(true)
			expect(HelperReachRules.mayClaim(1)).to.equal(false)
			expect(HelperReachRules.mayClaim(2)).to.equal(false)
		end)

		it("keeps a claim past the longest walk and the stop, and no longer", function()
			local hold = HelperReachRules.holdSeconds(
				HelperFetchRules.MAX_WALK,
				HelperFetchRules.PICK_SECONDS
			)
			-- the pick moment of the longest walk is inside the hold: the claim never runs out under a helper
			local far = Vector3.new(0, 0, 500)
			expect(hold > HelperFetchRules.pickAt(Vector3.zero, far)).to.equal(true)
			expect(hold <= HelperFetchRules.MAX_WALK + HelperFetchRules.PICK_SECONDS + 1).to.equal(
				true
			)
			expect(HelperReachRules.claimed(100 + hold, 100)).to.equal(true)
			expect(HelperReachRules.claimed(100 + hold, 100 + hold)).to.equal(false)
		end)

		it("reads no claim from anything but a time still to come", function()
			expect(HelperReachRules.claimed(nil, 5)).to.equal(false)
			expect(HelperReachRules.claimed("9", 5)).to.equal(false)
			expect(HelperReachRules.claimed(0 / 0, 5)).to.equal(false)
			expect(HelperReachRules.claimed(4, 5)).to.equal(false)
			expect(HelperReachRules.claimed(6, 5)).to.equal(true)
		end)

		it("counts a customer as standing only once their walk is over", function()
			expect(HelperReachRules.stands(nil, 2)).to.equal(true) -- never sent on a walk
			expect(HelperReachRules.stands(-1.2, 1)).to.equal(false) -- the step up has not begun (the 1.2 s wait)
			expect(HelperReachRules.stands(0.5, 1)).to.equal(false) -- on the way
			expect(HelperReachRules.stands(1, 1)).to.equal(true)
			expect(HelperReachRules.stands(3, 1)).to.equal(true)
			expect(HelperReachRules.stands(0 / 0, 1)).to.equal(false)
			expect(HelperReachRules.stands(0, -5)).to.equal(true)
		end)

		it(
			"carries the cat the walk began with, or nothing once the server says it was gone",
			function()
				local name = "CleanACat_Cat_Muffin_Dirty_Loaf"
				expect(HelperReachRules.carried(name, name, true)).to.equal(name)
				expect(HelperReachRules.carried(name, HelperReachRules.NO_CAT, true)).to.equal(nil)
				expect(HelperReachRules.carried(name, nil, true)).to.equal(name)
				expect(HelperReachRules.carried(name, 7, true)).to.equal(name)
				-- switch off: as it was, whatever the model says
				expect(HelperReachRules.carried(name, HelperReachRules.NO_CAT, false)).to.equal(
					name
				)
			end
		)
	end)
end
