--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CustomerMotion =
		require(Client:WaitForChild("Effects"):WaitForChild("CustomerMotion")) :: any

	local function near(a: Vector3?, b: Vector3): boolean
		return a ~= nil and (a - b).Magnitude < 1e-6
	end

	describe("CustomerMotion.hinge (jointParts, issue 1240)", function()
		local low = Vector3.new(-0.3, -1.6, -0.3)
		local high = Vector3.new(0.3, 0, 0.3)
		it("keeps an authored pivot that sits on the joint's parts", function()
			expect(CustomerMotion.hinge("LegL", low, high, Vector3.new(0, -0.1, 0))).to.equal(nil)
		end)
		it("puts a stale leg or arm pivot back at the top middle of its box", function()
			local stale = Vector3.new(40, 2, -12)
			expect(near(CustomerMotion.hinge("LegL", low, high, stale), Vector3.new(0, 0, 0))).to.equal(
				true
			)
			expect(near(CustomerMotion.hinge("ArmR", low, high, stale), Vector3.new(0, 0, 0))).to.equal(
				true
			)
		end)
		it("hinges a stale head at the bottom middle and anything else at the middle", function()
			local stale = Vector3.new(0, 30, 0)
			expect(near(CustomerMotion.hinge("Head", low, high, stale), Vector3.new(0, -1.6, 0))).to.equal(
				true
			)
			expect(near(CustomerMotion.hinge("Hammer", low, high, stale), Vector3.new(0, -0.8, 0))).to.equal(
				true
			)
		end)
		it("trusts a pivot just outside the box, within the slack", function()
			local just = Vector3.new(0, CustomerMotion.PIVOT_SLACK - 0.01, 0)
			expect(CustomerMotion.hinge("LegR", low, high, just)).to.equal(nil)
		end)
	end)
end
