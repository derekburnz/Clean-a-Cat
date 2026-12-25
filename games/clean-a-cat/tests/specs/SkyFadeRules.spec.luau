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

	describe("SkyFadeRules (starsStill, issue 4581)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, SkyFadeRules.STILL_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SkyFadeRules.STILL_FLAG]).to.equal(true)
		end)

		it("never eases the stars or moon while the clock runs", function()
			local during, after = SkyFadeRules.splitSky({
				StarCount = 3000,
				MoonAngularSize = 20,
				SunAngularSize = 0,
			})
			expect(during.StarCount).to.equal(nil)
			expect(during.MoonAngularSize).to.equal(nil)
			expect(during.SunAngularSize).to.equal(0)
			expect(after.StarCount).to.equal(3000)
			expect(after.MoonAngularSize).to.equal(20)
			expect(SkyFadeRules.HIDDEN.StarCount).to.equal(0)
			expect(SkyFadeRules.HIDDEN.MoonAngularSize).to.equal(0)
		end)
	end)
end
