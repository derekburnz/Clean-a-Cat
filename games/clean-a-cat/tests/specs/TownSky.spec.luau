--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local TownSky = require(Client:WaitForChild("Effects"):WaitForChild("TownSky")) :: any

	describe("TownSky.snowRate", function()
		it("stops the flakes for Reduced Motion and halves them for less sparkle", function()
			expect(TownSky.snowRate("high", false, true)).to.equal(0)
			expect(TownSky.snowRate("high", false, false)).to.equal(TownSky.SNOW_RATE.high)
			expect(TownSky.snowRate("high", true, false)).to.equal(TownSky.SNOW_RATE.high / 2)
			expect(TownSky.snowRate("unknown", false, false)).to.equal(TownSky.SNOW_RATE.low)
		end)
	end)

	describe("TownSky.outside", function()
		local boxes = {
			{ frame = CFrame.new(0, 0, 0), size = Vector3.new(40, 10, 40) },
			{ frame = CFrame.new(100, 0, 0), size = Vector3.new(40, 10, 40) },
		}
		it("is inside a plot box and its margin, outside everywhere else", function()
			expect(TownSky.outside(Vector3.new(0, 3, 0), boxes, 6)).to.equal(false)
			expect(TownSky.outside(Vector3.new(100, 3, 25), boxes, 6)).to.equal(false)
			expect(TownSky.outside(Vector3.new(50, 3, 0), boxes, 6)).to.equal(true)
			expect(TownSky.outside(Vector3.new(0, 3, 27), boxes, 6)).to.equal(true)
		end)
	end)
end
