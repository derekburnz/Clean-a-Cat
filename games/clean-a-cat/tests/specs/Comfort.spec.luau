--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort")) :: any

	describe("backdropValue", function()
		it("keeps the design value at Roblox's default preference", function()
			expect(Comfort.backdropValue(0.2, 1)).to.equal(0.2)
			expect(Comfort.backdropValue(0.2, nil)).to.equal(0.2)
		end)
		it("turns solid when the player asks for solid backgrounds", function()
			expect(Comfort.backdropValue(0.2, 0)).to.equal(0)
		end)
		it("scales in between and stays inside 0 to 1", function()
			expect(math.abs(Comfort.backdropValue(0.4, 0.5) - 0.2) < 1e-9).to.equal(true)
			expect(Comfort.backdropValue(1.5, 2)).to.equal(1)
			expect(Comfort.backdropValue(-1, 1)).to.equal(0)
		end)
		it("is for visible panels only: an invisible frame (1) would turn solid too", function()
			expect(Comfort.backdropValue(1, 0)).to.equal(0)
		end)
	end)

	describe("Roblox's bigger text sizes (issue 4512, measured in Studio)", function()
		local ADDED: { [string]: number } = { Medium = 0, Large = 4, Larger = 10, Largest = 14 }
		it("adds screen px whatever the size", function()
			for name, px in ADDED do
				expect(Comfort.textAddedOf(name)).to.equal(px)
				for _, size in { 8, 14, 20, 60 } do
					expect(math.abs(Comfort.textScaleOf(name, size) * size - (size + px)) < 1e-9).to.equal(
						true
					)
				end
			end
			expect(Comfort.textAddedOf(nil)).to.equal(0)
			expect(Comfort.textAddedOf("Tiny")).to.equal(0)
		end)
		it("keeps the old guess for a caller that gives no size", function()
			expect(Comfort.textScaleOf("Largest")).to.equal(1.5)
			expect(Comfort.textScaleOf(nil)).to.equal(1)
		end)
	end)

	describe("the Settings card's choices (#230)", function()
		it("either toggle reduces motion; only Less sparkle means less sparkle", function()
			local robloxOn = Comfort.reducedMotion()
			Comfort.setChoices(true, false)
			expect(Comfort.reducedMotion()).to.equal(true)
			expect(Comfort.lessSparkle()).to.equal(robloxOn)
			Comfort.setChoices(false, true)
			expect(Comfort.reducedMotion()).to.equal(true)
			expect(Comfort.lessSparkle()).to.equal(true)
			Comfort.setChoices(false, false)
			expect(Comfort.reducedMotion()).to.equal(robloxOn)
			expect(Comfort.lessSparkle()).to.equal(robloxOn)
		end)
	end)
end
