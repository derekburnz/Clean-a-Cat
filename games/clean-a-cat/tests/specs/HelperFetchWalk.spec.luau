--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Controller =
		require(Client:WaitForChild("Controllers"):WaitForChild("HelperFetchController")) :: any

	describe("HelperFetchController.walkHome (fetchWalkHome, #1309)", function()
		it("walks a 2.6 stud gap at a calm walk, not in one frame", function()
			local onward = Controller.walkHome(Vector3.new(0, 0, 0), Vector3.new(2.6, 1, 0), 0.1)
			expect(onward).never.to.equal(nil)
			local at = onward :: Vector3
			expect(math.abs(at.X - Controller.WALK_HOME_SPEED * 0.1) < 1e-6).to.equal(true)
			expect(at.Y).to.equal(1) -- home's height
		end)
		it("leaves the last bit to the ease, and never steps past home", function()
			expect(Controller.walkHome(Vector3.new(0, 0, 0), Vector3.new(0.2, 0, 0), 0.1)).to.equal(
				nil
			)
			local at =
				Controller.walkHome(Vector3.new(0, 0, 0), Vector3.new(0.5, 0, 0), 1) :: Vector3
			expect(at.X <= 0.5).to.equal(true)
			expect(at.X > 0.3).to.equal(true)
		end)
	end)
end
