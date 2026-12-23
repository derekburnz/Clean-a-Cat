--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoGoneRules = require(Shared:WaitForChild("GoGoneRules")) :: any

	local SPOT = Vector3.new(10, 0, 20)

	describe("GoGoneRules (goGone, issue 4144)", function()
		it("the gift's arrow goes the moment the gift is picked up", function()
			local shown = { spot = SPOT, gift = true, at = 41 }
			expect(GoGoneRules.gone(true, shown, 41, nil, SPOT)).to.equal(false)
			expect(GoGoneRules.gone(true, shown, 41, nil, nil)).to.equal(true)
		end)

		it("the gift's arrow goes when the gift stands somewhere else", function()
			local shown = { spot = SPOT, gift = true, at = 41 }
			expect(GoGoneRules.gone(true, shown, 41, nil, Vector3.new(1, 0, 1))).to.equal(true)
		end)

		it("any place arrow goes when its goal is done", function()
			local shown = { spot = SPOT, gift = false, at = 41 }
			expect(GoGoneRules.gone(true, shown, 41, nil, nil)).to.equal(false)
			expect(GoGoneRules.gone(true, shown, 42, nil, nil)).to.equal(true)
			expect(GoGoneRules.gone(true, shown, 41, true, nil)).to.equal(true)
			expect(GoGoneRules.gone(true, shown, 41, false, nil)).to.equal(false)
		end)

		it("with the switch off the arrow keeps its own timer", function()
			local shown = { spot = SPOT, gift = true, at = 41 }
			expect(GoGoneRules.gone(false, shown, 42, true, nil)).to.equal(false)
		end)
	end)
end
