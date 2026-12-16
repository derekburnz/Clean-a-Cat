--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoTubRules = require(Shared:WaitForChild("GoTubRules")) :: any
	local CarryRules = require(Shared:WaitForChild("CarryRules")) :: any

	describe("GoTubRules (goTub, issue 3318)", function()
		it("Go starts on the next cat, or on the tub with a cat already in the arms", function()
			expect(GoTubRules.start(nil)).to.equal(GoTubRules.CAT)
			expect(GoTubRules.start(CarryRules.DOOR)).to.equal(GoTubRules.CAT)
			expect(GoTubRules.start(CarryRules.ARMS)).to.equal(GoTubRules.TUB)
			expect(GoTubRules.start(7)).to.equal(GoTubRules.CAT)
		end)

		it("any cat in the arms moves the arrow to the tub", function()
			expect(GoTubRules.after(GoTubRules.CAT, CarryRules.ARMS)).to.equal(GoTubRules.TUB)
			expect(GoTubRules.after(GoTubRules.TUB, CarryRules.ARMS)).to.equal(GoTubRules.TUB)
		end)

		it("the tub arrow goes when the wash starts or the cat is put back", function()
			expect(GoTubRules.after(GoTubRules.TUB, nil)).to.equal(nil)
			expect(GoTubRules.after(GoTubRules.TUB, CarryRules.DOOR)).to.equal(nil)
		end)

		it("the cat arrow stays while no cat is carried", function()
			expect(GoTubRules.after(GoTubRules.CAT, CarryRules.DOOR)).to.equal(GoTubRules.CAT)
			expect(GoTubRules.after(GoTubRules.CAT, nil)).to.equal(GoTubRules.CAT)
		end)

		it("with no Go guiding, a pick up shows nothing", function()
			expect(GoTubRules.after(nil, CarryRules.ARMS)).to.equal(nil)
			expect(GoTubRules.after(nil, nil)).to.equal(nil)
		end)
	end)
end
