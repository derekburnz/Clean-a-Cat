--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local UiSounds = require(Client:WaitForChild("Audio"):WaitForChild("UiSounds")) :: any
	local Cues = require(Client:WaitForChild("Audio"):WaitForChild("Cues")) :: any

	describe("UiSounds.pick", function()
		it("takes the first request when nothing waits", function()
			expect(UiSounds.pick(nil, "close")).to.equal("close")
		end)
		it("lets open win over close in either order", function()
			expect(UiSounds.pick("close", "open")).to.equal("open")
			expect(UiSounds.pick("open", "close")).to.equal("open")
		end)
	end)

	describe("UiSounds taps (switch tapSound, issue 1548)", function()
		it("lets an open or a close win over the click of the tap that caused it", function()
			expect(UiSounds.pick("click", "open")).to.equal("open")
			expect(UiSounds.pick("close", "click")).to.equal("close")
			expect(UiSounds.pick(nil, "click")).to.equal("click")
		end)
	end)

	describe("BuySounds (switch buySound, issue 1547)", function()
		local BuySounds = require(Client:WaitForChild("Audio"):WaitForChild("BuySounds")) :: any
		it("sounds only when the wallet goes down, never on the first value or a gain", function()
			expect(BuySounds.spent(nil, 50)).to.equal(false)
			expect(BuySounds.spent(50, 80)).to.equal(false)
			expect(BuySounds.spent(50, 50)).to.equal(false)
			expect(BuySounds.spent(80, 20)).to.equal(true)
		end)
		it("names cues that exist, are quiet and sit under the coin pop", function()
			for _, cue in { BuySounds.SPEND_CUE, BuySounds.REFUSED_CUE } do
				expect(Cues[cue]).to.be.ok()
				expect(Cues[cue].volume <= Cues.coinPop.volume).to.equal(true)
				expect(Cues[cue].group).to.equal("Ui")
			end
		end)
	end)

	describe("UiSounds cues", function()
		it("names cues that exist and stay quiet", function()
			for _, cue in UiSounds.CUES do
				expect(Cues[cue]).to.be.ok()
				expect(Cues[cue].volume <= 0.3).to.equal(true)
			end
		end)
	end)
end
