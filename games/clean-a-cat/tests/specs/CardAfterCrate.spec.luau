--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CounterCrate = require(Client:WaitForChild("Effects"):WaitForChild("CounterCrate")) :: any

	describe("CounterCrate.cardShows", function()
		it("always shows with the switch off", function()
			expect(CounterCrate.cardShows(false, false, 100, 50)).to.equal(true)
		end)
		it("waits while the cat is still in its crate", function()
			expect(CounterCrate.cardShows(true, false, 100, 101)).to.equal(false)
		end)
		it("shows once the cat is out", function()
			expect(CounterCrate.cardShows(true, true, 100, 50)).to.equal(true)
		end)
		it("shows by the safety net's time even with no crate scene", function()
			expect(CounterCrate.cardShows(true, false, 100, 100 + CounterCrate.CARD_LATEST)).to.equal(
				true
			)
		end)
		it("waits for a cat with no ready time until it is out", function()
			expect(CounterCrate.cardShows(true, false, nil, 1e9)).to.equal(false)
		end)
	end)
end
