--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WaitingSignRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WaitingSignRules"))

return function()
	describe("WaitingSignRules.free", function()
		it("lists every plot nobody has, lowest first (issue 1773)", function()
			local free = WaitingSignRules.free({ 1, 4 }, 6)
			expect(#free).to.equal(4)
			expect(free[1]).to.equal(2)
			expect(free[2]).to.equal(3)
			expect(free[3]).to.equal(5)
			expect(free[4]).to.equal(6)
		end)

		it("has a sign on all six with nobody in, and none on a full street", function()
			expect(#WaitingSignRules.free({}, 6)).to.equal(6)
			expect(#WaitingSignRules.free({ 6, 5, 4, 3, 2, 1 }, 6)).to.equal(0)
		end)

		it("ignores a slot that is not a whole number from 1 to the count", function()
			local free = WaitingSignRules.free({ 0, 7, 2.5, -1, 2, 2 }, 3)
			expect(#free).to.equal(2)
			expect(free[1]).to.equal(1)
			expect(free[2]).to.equal(3)
		end)
	end)

	describe("WaitingSignRules.name", function()
		it("names a sign by its plot", function()
			expect(WaitingSignRules.name(3)).to.equal("WaitingSign3")
		end)
	end)
end
