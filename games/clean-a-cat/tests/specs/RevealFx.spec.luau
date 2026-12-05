--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local RevealFx = require(Client:WaitForChild("Effects"):WaitForChild("RevealFx")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("RevealFx (revealFx, issue 1748)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, RevealFx.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[RevealFx.FLAG]).to.equal(true)
		end)
		it("blurs up, holds and clears by the end", function()
			expect(RevealFx.blurAt(0)).to.equal(0)
			expect(RevealFx.blurAt(RevealFx.BLUR_IN + 0.1)).to.equal(1)
			expect(RevealFx.blurAt(RevealFx.BLUR_END - 0.01) < 0.05).to.equal(true)
			expect(RevealFx.blurAt(RevealFx.BLUR_END)).to.equal(0)
			expect(RevealFx.SECONDS < 2.5).to.equal(true)
		end)
		it(
			"drops every piece from above the top to near the bottom, on screen, fading at the end",
			function()
				local n = RevealFx.count("high")
				for i = 1, n do
					local startAt = RevealFx.STAGGER * (i - 1) / (n - 1)
					local x, y, _, seen = RevealFx.piece(i, n, startAt + 0.01)
					expect(y < 0).to.equal(true)
					expect(seen).to.equal(1)
					expect(x > 0 and x < 1).to.equal(true)
					local _, yEnd, _, seenEnd = RevealFx.piece(i, n, startAt + RevealFx.FALL - 0.01)
					expect(yEnd > 0.8).to.equal(true)
					expect(seenEnd < 0.1).to.equal(true)
				end
				expect(RevealFx.FALL + RevealFx.STAGGER <= RevealFx.SECONDS).to.equal(true)
			end
		)
		it("keeps phones to fewer pieces", function()
			expect(RevealFx.count("low") < RevealFx.count("high")).to.equal(true)
			expect(RevealFx.count("unknown")).to.equal(RevealFx.count("low"))
		end)
	end)
end
