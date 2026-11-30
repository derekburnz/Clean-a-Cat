--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Controller =
		require(Client:WaitForChild("Controllers"):WaitForChild("HelperFetchController")) :: any

	describe("HelperFetchController.tailTime (fetchWalkHome, #1309)", function()
		local walk, pick, total = 2, 0.6, 18 -- 9 studs a second each way
		it("leaves the walk out, the stop and the end alone", function()
			expect(Controller.tailTime(1, walk, pick, total)).to.equal(1)
			expect(Controller.tailTime(2.3, walk, pick, total)).to.equal(2.3)
			expect(Controller.tailTime(5, walk, pick, total)).to.equal(5)
		end)
		it(
			"walks the last TAIL studs into the stand at WALK_HOME_SPEED and arrives on time",
			function()
				local tailSeconds = Controller.TAIL / Controller.WALK_HOME_SPEED
				local into = walk + pick + walk - tailSeconds -- the tail starts here
				local a = Controller.tailTime(into, walk, pick, total)
				local b = Controller.tailTime(into + 0.1, walk, pick, total)
				local studs = (b - a) / walk * total
				expect(math.abs(studs - Controller.WALK_HOME_SPEED * 0.1) < 1e-6).to.equal(true)
				expect(
					math.abs(
						Controller.tailTime(walk + pick + walk - 1e-9, walk, pick, total)
							- (walk + pick + walk)
					) < 1e-6
				).to.equal(true)
			end
		)
		it("never speeds the rest of the leg past TAIL_MOST", function()
			-- a short walk: 3 studs in 0.5 s
			local at = Controller.tailTime(0.5 + pick + 0.05, 0.5, pick, 3)
			local studs = (at - 0.5 - pick) / 0.5 * 3
			expect(studs <= 3 / 0.5 * Controller.TAIL_MOST * 0.05 + 1e-6).to.equal(true)
		end)
	end)
end
