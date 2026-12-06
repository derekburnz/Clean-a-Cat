--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local HelperPuff = require(Client:WaitForChild("Effects"):WaitForChild("HelperPuff")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("HelperPuff (helperPuff, issue 1763)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, HelperPuff.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HelperPuff.FLAG]).to.equal(true)
		end)
		it("drops mud on a step and sparkles on the last", function()
			expect(HelperPuff.preset(false)).to.equal("mudChunks")
			expect(HelperPuff.preset(true)).to.equal("revealSparkle")
		end)
	end)
end
