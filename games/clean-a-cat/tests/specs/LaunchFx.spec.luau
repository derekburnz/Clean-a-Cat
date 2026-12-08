--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local LaunchFx = require(Client:WaitForChild("Effects"):WaitForChild("LaunchFx")) :: any

	describe("LaunchFx.colourOf", function()
		it("gives each tub look its own colour", function()
			expect(LaunchFx.colourOf("gold")).to.equal(LaunchFx.COLOURS.gold)
			expect(LaunchFx.colourOf("Marble")).to.equal(LaunchFx.COLOURS.marble)
		end)
		it("falls back for an unknown or missing look", function()
			expect(LaunchFx.colourOf("plastic")).to.equal(LaunchFx.DEFAULT_COLOUR)
			expect(LaunchFx.colourOf(nil)).to.equal(LaunchFx.DEFAULT_COLOUR)
		end)
	end)

	describe("LaunchFx.rim", function()
		it("puts the sparkles round the rim at its radius, level", function()
			local a = LaunchFx.rim(1, 4, 2)
			expect(math.abs(a.X - 2) < 1e-6).to.equal(true)
			expect(a.Y).to.equal(0)
			local c = LaunchFx.rim(3, 4, 2)
			expect(math.abs(c.X + 2) < 1e-6).to.equal(true)
		end)
	end)
end
