--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local GainPop = require(Client:WaitForChild("Effects"):WaitForChild("GainPop")) :: any

	describe("GainPop (sceneReal, issue 3979)", function()
		it("is as wide as its picture and words need", function()
			local short = GainPop.size("+2")
			local long = GainPop.size("+2 a cat")
			expect(long > short).to.equal(true)
			local _, height = GainPop.size("+2 a cat")
			expect(height).to.equal(GainPop.HEIGHT)
		end)
		it("never gets narrower than a coin and a number or wider than a phone can show", function()
			expect((GainPop.size(""))).to.equal(GainPop.MIN_WIDTH)
			expect((GainPop.size(string.rep("w", 80)))).to.equal(GainPop.MAX_WIDTH)
		end)
		it("leaves room for the picture beside the words", function()
			local width, height = GainPop.size("+2 a cat")
			expect(width >= height * 2).to.equal(true)
		end)
	end)
end
