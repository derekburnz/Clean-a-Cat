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

		it("offers Claim all from two rewards, or from one with claimAllOne on", function()
			local on = function(_flag: string): boolean
				return true
			end
			local two = function(flag: string): boolean
				return flag ~= ClaimAllRules.ONE_FLAG
			end
			local off = function(flag: string): boolean
				return flag == ClaimAllRules.ONE_FLAG
			end
			expect(ClaimAllRules.offer(2, two)).to.equal(true)
			expect(ClaimAllRules.offer(1, two)).to.equal(false)
			expect(ClaimAllRules.offer(1, on)).to.equal(true)
			expect(ClaimAllRules.offer(0, on)).to.equal(false)
			expect(ClaimAllRules.offer(5, off)).to.equal(false)
		end)

		it("offers the Quests Claim all from one reward only with questClaimOne on", function()
			local with = function(flags: { [string]: boolean }): (string) -> boolean
				return function(flag: string): boolean
					return flags[flag] == true
				end
			end
			local both = with({ claimAll = true, questClaimOne = true })
			expect(ClaimAllRules.questOffer(0, both)).to.equal(false)
			expect(ClaimAllRules.questOffer(1, both)).to.equal(true)
			expect(ClaimAllRules.questOffer(2, both)).to.equal(true)
			expect(ClaimAllRules.questOffer(1, with({ claimAll = true }))).to.equal(false)
			expect(ClaimAllRules.questOffer(2, with({ claimAll = true }))).to.equal(true)
			expect(ClaimAllRules.questOffer(1, with({ questClaimOne = true }))).to.equal(false)
			expect(ClaimAllRules.offer(1, both)).to.equal(false)
			local everyOne = with({ claimAll = true, claimAllOne = true })
			expect(ClaimAllRules.questOffer(1, everyOne)).to.equal(true)
			expect(ClaimAllRules.questOffer(0, everyOne)).to.equal(false)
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

		-- (claimWords, issue 4466)
		it("adds like rewards up with claimWords on, and says each once with it off", function()
			local on = function(flag: string): boolean
				return flag == ClaimAllRules.WORDS_FLAG
			end
			local off = function(_flag: string): boolean
				return false
			end
			local haul = ClaimAllRules.haul()
			for _, words in
				{
					"a Royal Crate, +5 Silk Ribbon",
					"+10% rare cats",
					"a Royal Crate",
					"+10% rare cats",
					"2 Royal Crates",
					"New title: Saver",
					"5 Bubble Shampoo",
					"2 Bubble Shampoo + 2 Speedy Soap",
					"Bubble crate",
				}
			do
				ClaimAllRules.add(haul, nil, words)
			end
			expect(ClaimAllRules.summary(haul, on)).to.equal(
				"9 rewards are yours! 4 Royal Crates, +5 Silk Ribbon, +20% rare cats, New title: Saver, "
					.. "7 Bubble Shampoo, 2 Speedy Soap, Bubble crate"
			)
			ClaimAllRules.add(haul, nil, "Bubble crate")
			expect(table.concat(ClaimAllRules.merged(haul.all), ", "):match("2 Bubble crates")).to.be.ok()
			local once = ClaimAllRules.haul()
			ClaimAllRules.add(once, nil, "a Royal Crate")
			ClaimAllRules.add(once, nil, "a Royal Crate")
			expect(ClaimAllRules.summary(once, off)).to.equal("2 rewards are yours! a Royal Crate")
			expect(ClaimAllRules.summary(once, on)).to.equal("2 rewards are yours! 2 Royal Crates")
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
