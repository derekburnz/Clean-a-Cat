--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Controller =
		require(Client:WaitForChild("Controllers"):WaitForChild("HelperFetchController")) :: any

	local function box(low: Vector3, high: Vector3)
		return { low = low, high = high }
	end

	describe("HelperFetchController.clearOut (fetchLoafClear, #1322)", function()
		it("moves a loaf pressed into the hair out until its back clears it", function()
			local cat = box(Vector3.new(-0.6, 1.2, -1.0), Vector3.new(0.6, 1.8, -0.2))
			local hair = box(Vector3.new(-0.5, 1.6, -0.4), Vector3.new(0.5, 2.6, 0.4))
			local out = Controller.clearOut(cat, { hair })
			expect(math.abs(out - (-0.2 - (-0.4 - Controller.CLEAR_GAP))) < 1e-6).to.equal(true)
		end)
		it("leaves it alone below the head, beside it, or already in front", function()
			local cat = box(Vector3.new(-0.6, 0.5, -1.0), Vector3.new(0.6, 1.0, -0.2))
			local head = box(Vector3.new(-0.5, 1.6, -0.4), Vector3.new(0.5, 2.6, 0.4))
			expect(Controller.clearOut(cat, { head })).to.equal(0)
			local beside = box(Vector3.new(1.0, 0.5, -0.4), Vector3.new(1.4, 1.2, 0.4))
			expect(Controller.clearOut(cat, { beside })).to.equal(0)
			local ahead = box(Vector3.new(-0.6, 1.7, -2.0), Vector3.new(0.6, 2.0, -1.5))
			expect(
				Controller.clearOut(
					box(Vector3.new(-0.6, 1.7, -1.0), Vector3.new(0.6, 2.0, -0.6)),
					{ ahead }
				)
			).to.equal(0)
		end)
		it("never moves it more than CLEAR_MOST", function()
			local cat = box(Vector3.new(-0.6, 1.2, -1.0), Vector3.new(0.6, 1.8, 2.0))
			local head = box(Vector3.new(-0.5, 1.6, -0.4), Vector3.new(0.5, 2.6, 0.4))
			expect(Controller.clearOut(cat, { head })).to.equal(Controller.CLEAR_MOST)
		end)
	end)
end
