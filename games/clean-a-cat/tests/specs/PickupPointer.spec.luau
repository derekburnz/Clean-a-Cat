--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local PickupPointer =
		require(Client:WaitForChild("Effects"):WaitForChild("PickupPointer")) :: any

	describe("PickupPointer", function()
		it("bounces a little over its rest, and holds still with Reduced Motion", function()
			local most = 0
			for t = 0, 2, 0.01 do
				local b = PickupPointer.bob(t, false)
				expect(b >= 0).to.equal(true)
				most = math.max(most, b)
			end
			expect(most > PickupPointer.BOB * 0.9 and most <= PickupPointer.BOB).to.equal(true)
			expect(PickupPointer.bob(0.3, true)).to.equal(0)
		end)
		it("hides once the player is near the cat, whatever the height", function()
			local spot = Vector3.new(10, 3, 0)
			expect(PickupPointer.seen(Vector3.new(10, 0, 3), spot)).to.equal(true)
			expect(PickupPointer.seen(Vector3.new(30, 3, 0), spot)).to.equal(false)
			expect(PickupPointer.seen(nil, spot)).to.equal(false)
		end)
	end)
end
