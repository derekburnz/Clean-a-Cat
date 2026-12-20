--!strict
return function()
	local SkyFadeRules = require(game:GetService("ReplicatedStorage").Shared.SkyFadeRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("SkyFadeRules (skySlow, issue 3605)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, SkyFadeRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SkyFadeRules.FLAG]).to.equal(true)
		end)

		it("is slower than the 3 s fade", function()
			expect(SkyFadeRules.SLOW_SECONDS > 3).to.equal(true)
		end)

		it("picks the slow fade, then skyFade's, then an instant change", function()
			expect(SkyFadeRules.seconds(true, true, 3)).to.equal(SkyFadeRules.SLOW_SECONDS)
			expect(SkyFadeRules.seconds(false, true, 3)).to.equal(SkyFadeRules.SLOW_SECONDS)
			expect(SkyFadeRules.seconds(true, false, 3)).to.equal(3)
			expect(SkyFadeRules.seconds(false, false, 3)).to.equal(nil)
		end)
	end)
end
