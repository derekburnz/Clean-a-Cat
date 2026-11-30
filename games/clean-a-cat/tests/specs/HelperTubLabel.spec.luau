--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local HelperTubLabel = require(Client:WaitForChild("Spa"):WaitForChild("HelperTubLabel")) :: any

	describe("HelperTubLabel (helperTubLabel, #1335)", function()
		it("says Helper tub with a helper hired, and asks for a hire with none", function()
			expect(HelperTubLabel.textFor(true)).to.equal("Helper tub")
			expect(HelperTubLabel.textFor(false)).to.equal("Hire a helper to wash here")
		end)
		it("labels the helper tub the player stands at", function()
			local tubs = { Vector3.new(10, 0, 0), Vector3.new(30, 0, 0) }
			expect(HelperTubLabel.helperNear(Vector3.new(11, 3, 1), Vector3.new(0, 0, 0), tubs)).to.equal(
				1
			)
			expect(HelperTubLabel.helperNear(Vector3.new(29, 0, 0), Vector3.new(0, 0, 0), tubs)).to.equal(
				2
			)
		end)
		it("keeps the own tub's prompt when nearer it, or far from every helper tub", function()
			local tubs = { Vector3.new(6, 0, 0) }
			expect(HelperTubLabel.helperNear(Vector3.new(2, 0, 0), Vector3.new(0, 0, 0), tubs)).to.equal(
				nil
			)
			expect(HelperTubLabel.helperNear(Vector3.new(-20, 0, 0), Vector3.new(0, 0, 0), tubs)).to.equal(
				nil
			)
			expect(HelperTubLabel.helperNear(Vector3.new(0, 0, 0), nil, {})).to.equal(nil)
		end)
	end)
end
