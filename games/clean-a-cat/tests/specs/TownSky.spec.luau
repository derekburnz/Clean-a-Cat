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

	describe("TownSky.insideBox", function()
		local size = Vector3.new(40, 10, 40)
		it("is inside the box and its margin, outside past it", function()
			expect(TownSky.insideBox(Vector3.new(0, 3, 0), size, 6)).to.equal(true)
			expect(TownSky.insideBox(Vector3.new(25, 3, -25), size, 6)).to.equal(true)
			expect(TownSky.insideBox(Vector3.new(27, 3, 0), size, 6)).to.equal(false)
			expect(TownSky.insideBox(Vector3.new(0, 90, 27), size, 6)).to.equal(false)
		end)
	end)
end
