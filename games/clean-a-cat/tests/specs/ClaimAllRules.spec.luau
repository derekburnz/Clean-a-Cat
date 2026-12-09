--!strict
return function()
	local ClaimAllRules = require(game:GetService("ReplicatedStorage").Shared.ClaimAllRules)
	local ToastRules = require(game:GetService("ReplicatedStorage").Shared.ToastRules)

	describe("ClaimAllRules", function()
		it("takes only the known kinds", function()
			expect(ClaimAllRules.kind("playGifts")).to.equal("playGifts")
			expect(ClaimAllRules.kind("catPass")).to.equal("catPass")
			expect(ClaimAllRules.kind("hotel")).to.equal(nil)
			expect(ClaimAllRules.kind(5)).to.equal(nil)
			expect(ClaimAllRules.kind(nil)).to.equal(nil)
		end)

		it("offers Claim all for two or more rewards with the switch on", function()
			local on = function(_flag: string): boolean
				return true
			end
			local off = function(_flag: string): boolean
				return false
			end
			expect(ClaimAllRules.offer(2, on)).to.equal(true)
			expect(ClaimAllRules.offer(1, on)).to.equal(false)
			expect(ClaimAllRules.offer(5, off)).to.equal(false)
		end)

		it("adds coins up and keeps each other reward once", function()
			local haul = ClaimAllRules.haul()
			ClaimAllRules.add(haul, 25, nil)
			ClaimAllRules.add(haul, nil, "4 supplies")
			ClaimAllRules.add(haul, 100, nil)
			ClaimAllRules.add(haul, nil, "Bubble crate")
			ClaimAllRules.add(haul, 0 / 0, "Bubble crate")
			expect(haul.count).to.equal(5)
			expect(ClaimAllRules.summary(haul)).to.equal(
				"5 rewards are yours! 125 coins, 4 supplies, Bubble crate"
			)
		end)

		it("says nothing for an empty haul", function()
			expect(ClaimAllRules.summary(ClaimAllRules.haul())).to.equal(nil)
		end)

		it("shows as one big reward pop", function()
			local haul = ClaimAllRules.haul()
			ClaimAllRules.add(haul, 50, nil)
			ClaimAllRules.add(haul, 150, nil)
			local pop = ToastRules.popOf(ClaimAllRules.summary(haul) :: string)
			expect(pop).to.be.ok()
			expect((pop :: any).title).to.equal("2 rewards are yours!")
			expect((pop :: any).sub).to.equal("200 coins")
		end)
	end)
end
