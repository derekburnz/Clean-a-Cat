--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CustomerMotion =
		require(Client:WaitForChild("Effects"):WaitForChild("CustomerMotion")) :: any

	describe("CustomerMotion.restFrame (jointParts, issue 1240)", function()
		local low = Vector3.new(-0.3, -1.6, -0.3)
		local high = Vector3.new(0.3, 0, 0.3)
		it("keeps an authored pivot that sits on the joint's parts", function()
			local pivot = CFrame.new(0, -0.1, 0) * CFrame.Angles(0, 0.2, 0)
			expect(CustomerMotion.restFrame("LegL", low, high, pivot)).to.equal(pivot)
		end)
		it("puts a stale leg or arm pivot back at the top middle of its box", function()
			local stale = CFrame.new(40, 2, -12)
			local leg: CFrame = CustomerMotion.restFrame("LegL", low, high, stale)
			expect((leg.Position - Vector3.new(0, 0, 0)).Magnitude < 1e-6).to.equal(true)
			local arm: CFrame = CustomerMotion.restFrame("ArmR", low, high, stale)
			expect((arm.Position - Vector3.new(0, 0, 0)).Magnitude < 1e-6).to.equal(true)
		end)
		it("hinges a stale head at the bottom middle and anything else at the middle", function()
			local stale = CFrame.new(0, 30, 0)
			local head: CFrame = CustomerMotion.restFrame("Head", low, high, stale)
			expect((head.Position - Vector3.new(0, -1.6, 0)).Magnitude < 1e-6).to.equal(true)
			local other: CFrame = CustomerMotion.restFrame("Hammer", low, high, stale)
			expect((other.Position - Vector3.new(0, -0.8, 0)).Magnitude < 1e-6).to.equal(true)
		end)
		it("trusts a pivot just outside the box, within the slack", function()
			local near = CFrame.new(0, CustomerMotion.PIVOT_SLACK - 0.01, 0)
			expect(CustomerMotion.restFrame("LegR", low, high, near)).to.equal(near)
		end)
	end)
end
