--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local TipToss = require(Client:WaitForChild("Effects"):WaitForChild("TipToss")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("TipToss (tipToss, issue 1714)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TipToss.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TipToss.FLAG]).to.equal(true)
		end)
		it("starts in the hand, arcs up and lands in the jar", function()
			local from = Vector3.new(0, 3, 0)
			local to = Vector3.new(6, 3.6, 2)
			expect((TipToss.at(0, from, to) - from).Magnitude < 1e-6).to.equal(true)
			expect((TipToss.at(1, from, to) - to).Magnitude < 1e-6).to.equal(true)
			local mid = TipToss.at(0.5, from, to)
			expect(mid.Y).to.be.near(3.3 + TipToss.ARC, 1e-6)
		end)
		it("is quick and keeps few coins in the air", function()
			expect(TipToss.FLIGHT <= 1).to.equal(true)
			expect(TipToss.MAX_FLYING <= 3).to.equal(true)
		end)
	end)
end
