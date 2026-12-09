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
end
