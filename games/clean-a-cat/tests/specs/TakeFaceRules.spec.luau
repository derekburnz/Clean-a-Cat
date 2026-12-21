--!strict
return function()
	local TakeFaceRules = require(game:GetService("ReplicatedStorage").Shared.TakeFaceRules)
	local TakeSteadyRules = require(game:GetService("ReplicatedStorage").Shared.TakeSteadyRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	-- two counter cats 4 studs apart, their tap boxes a stud above the player's root; the player 3 studs out from the
	-- counter, facing it (Derek's screenshot 2026-12-21)
	local left = Vector3.new(0, 1, 0)
	local right = Vector3.new(4, 1, 0)
	local facing = Vector3.new(0, 0, -1)
	local function scores(from: Vector3): { [string]: number }
		return {
			left = TakeFaceRules.score(left, from, facing),
			right = TakeFaceRules.score(right, from, facing),
		}
	end
	local order = { "left", "right" }

	describe("TakeFaceRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TakeFaceRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TakeFaceRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, TakeFaceRules.NEEDS)).to.be.ok()
		end)

		it("moves the button to the cat the player steps in front of (issue 3732)", function()
			-- the old pick kept the left cat: straight-line distances 3.2 and 5.1, under its 2 stud margin
			local from = Vector3.new(4, 0, 3)
			local oldLeft = (left - from).Magnitude
			local oldRight = (right - from).Magnitude
			expect(
				TakeSteadyRules.pick(
					{ left = oldLeft, right = oldRight },
					order,
					"left",
					nil,
					TakeSteadyRules.MARGIN
				)
			).to.equal("left")
			expect(TakeSteadyRules.pick(scores(from), order, "left", nil, TakeFaceRules.MARGIN)).to.equal(
				"right"
			)
		end)

		it("does not flick between two cats when the player stands between them", function()
			local middle = Vector3.new(2.2, 0, 3)
			expect(TakeSteadyRules.pick(scores(middle), order, "left", nil, TakeFaceRules.MARGIN)).to.equal(
				"left"
			)
			expect(
				TakeSteadyRules.pick(
					scores(Vector3.new(1.8, 0, 3)),
					order,
					"right",
					nil,
					TakeFaceRules.MARGIN
				)
			).to.equal("right")
		end)

		it("prefers the cat ahead over one the same distance behind", function()
			local from = Vector3.new(2, 0, 0)
			local ahead = TakeFaceRules.score(Vector3.new(4, 1, 0), from, Vector3.new(1, 0, 0))
			local behind = TakeFaceRules.score(Vector3.new(0, 1, 0), from, Vector3.new(1, 0, 0))
			expect(behind - ahead).to.be.near(TakeFaceRules.FACE, 1e-6)
		end)

		it("is the flat distance with no facing", function()
			expect(TakeFaceRules.score(Vector3.new(3, 5, 4), Vector3.new(0, 0, 0), nil)).to.be.near(
				5,
				1e-6
			)
		end)
	end)
end
