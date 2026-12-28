--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local HelperPuff = require(Client:WaitForChild("Effects"):WaitForChild("HelperPuff")) :: any

	describe("HelperPuff (issue 1763)", function()
		it("drops mud on a step and sparkles on the last", function()
			expect(HelperPuff.preset(false)).to.equal("mudChunks")
			expect(HelperPuff.preset(true)).to.equal("revealSparkle")
		end)
	end)
end
