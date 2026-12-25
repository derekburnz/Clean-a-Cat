--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Sky = require(Client:WaitForChild("Effects"):WaitForChild("Sky")) :: any

	describe("Sky.SOFT (issue 2540)", function()
		it(
			"is calmer than the old day look: less sun, bloom and contrast, more ambient, no sun rays",
			function()
				expect(Sky.SOFT.lighting.Brightness < Sky.LOOK.lighting.Brightness).to.equal(true)
				expect(Sky.SOFT.bloom.Intensity < Sky.LOOK.bloom.Intensity).to.equal(true)
				expect(Sky.SOFT.colorCorrection.Contrast < Sky.LOOK.colorCorrection.Contrast).to.equal(
					true
				)
				expect(Sky.SOFT.lighting.Ambient.R > Sky.LOOK.lighting.Ambient.R).to.equal(true)
				expect(Sky.SOFT.sunRays.Intensity).to.equal(0)
			end
		)
		it("sets every key the old look sets, so the switch puts each one back", function()
			for group, values in Sky.LOOK do
				for key, _ in values do
					expect(Sky.SOFT[group][key] ~= nil).to.equal(true)
				end
			end
		end)
	end)

	describe("Sky.clockTarget (issue 2583)", function()
		it(
			"runs the clock forward: the sun sets on the way out and rises on the way back",
			function()
				expect(Sky.clockTarget(14.5, 0)).to.equal(24)
				expect(Sky.clockTarget(0, 14.5)).to.equal(14.5)
				expect(Sky.clockTarget(24, 14.5)).to.equal(14.5)
			end
		)

		it("turned round halfway, runs back and never past midnight (issue 4648)", function()
			expect(Sky.clockTarget(17.4, 14.5)).to.equal(14.5)
			expect(Sky.clockTarget(20, 14.5)).to.equal(14.5)
			expect(Sky.clockTarget(5, 0)).to.equal(0)
			for from = 0, 23.5, 0.5 do
				for _, look in { Sky.LOOK, Sky.SOFT, Sky.NIGHT, Sky.DUSK } do
					local goal = Sky.clockTarget(from, look.lighting.ClockTime)
					expect(goal >= 0 and goal <= 24).to.equal(true)
				end
			end
		end)
	end)
end
