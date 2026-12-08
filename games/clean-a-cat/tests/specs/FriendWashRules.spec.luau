--!strict
return function()
	local FriendWashRules = require(game:GetService("ReplicatedStorage").Shared.FriendWashRules)
	local CatRules = require(game:GetService("ReplicatedStorage").Shared.CatRules)
	local DirtRules = require(game:GetService("ReplicatedStorage").Shared.DirtRules)

	describe("FriendWashRules", function()
		it("lets only a friend at an open, free tub help, under the cap and in reach", function()
			local reach = FriendWashRules.REACH
			expect((FriendWashRules.check(false, true, true, false, 5, 3))).to.equal(true)
			expect(select(2, FriendWashRules.check(true, true, true, false, 5, 3))).to.equal("self")
			expect(select(2, FriendWashRules.check(false, false, true, false, 5, 3))).to.equal(
				"stranger"
			)
			expect(select(2, FriendWashRules.check(false, true, false, false, 5, 3))).to.equal(
				"closed"
			)
			expect(select(2, FriendWashRules.check(false, true, true, true, 5, 3))).to.equal("busy")
			expect(select(2, FriendWashRules.check(false, true, true, false, 0, 3))).to.equal("cap")
			expect(select(2, FriendWashRules.check(false, true, true, false, 5, reach + 1))).to.equal(
				"far"
			)
			expect(select(2, FriendWashRules.check(false, true, true, false, 5, 0 / 0))).to.equal(
				"far"
			)
			expect((FriendWashRules.check(false, true, true, false, 1, reach))).to.equal(true)
		end)

		it("counts 20 a day and starts again on a new day", function()
			expect(FriendWashRules.DAY_CAP).to.equal(20)
			local day = FriendWashRules.clean(nil, 100)
			expect(day.day).to.equal(100)
			expect(FriendWashRules.left(day)).to.equal(20)
			local kept = FriendWashRules.clean({ day = 100, count = 19 }, 100)
			expect(FriendWashRules.left(kept)).to.equal(1)
			kept.count += 1
			expect(FriendWashRules.left(kept)).to.equal(0)
			expect(FriendWashRules.clean({ day = 99, count = 20 }, 100).count).to.equal(0)
			expect(FriendWashRules.clean({ day = 100, count = -1 }, 100).count).to.equal(0)
			expect(FriendWashRules.clean({ day = 100, count = 0 / 0 }, 100).count).to.equal(0)
			expect(FriendWashRules.clean("x", 100).count).to.equal(0)
		end)

		it("pays the wash's coins for its dirt, at least 1", function()
			local kind = "Smudge"
			local base = CatRules.pay(kind).coins
			expect(FriendWashRules.coins(kind, 1)).to.equal(math.max(1, math.floor(base + 0.5)))
			expect(FriendWashRules.coins(kind, 4)).to.equal(
				math.max(1, math.floor(base * DirtRules.PAY[4] + 0.5))
			)
			expect(FriendWashRules.coins(kind, 99)).to.equal(FriendWashRules.coins(kind, 1))
		end)

		it("takes longer for dirtier cats", function()
			expect(FriendWashRules.seconds(1)).to.equal(20)
			expect(FriendWashRules.seconds(4)).to.equal(35)
			expect(FriendWashRules.seconds(0)).to.equal(20)
		end)

		it("skips cats kept for the owner", function()
			expect(FriendWashRules.pick({})).to.equal(nil)
			expect(
				FriendWashRules.pick({
					{ kind = "A", reserved = true },
					{ kind = "B", reserved = false },
				})
			).to.equal(2)
			expect(FriendWashRules.pick({ { kind = "A", reserved = true } })).to.equal(nil)
		end)

		it("fills from 0 to 1", function()
			expect(FriendWashRules.progress(10, 20, 10)).to.equal(0)
			expect(FriendWashRules.progress(10, 20, 20)).to.equal(0.5)
			expect(FriendWashRules.progress(10, 20, 99)).to.equal(1)
			expect(FriendWashRules.progress(10, 0, 10)).to.equal(1)
		end)

		it("names the dirty sitting cat asset only for a plain kind", function()
			expect(FriendWashRules.catAsset("Tabby")).to.equal("CleanACat_Cat_Tabby_Dirty_Sit")
			expect(FriendWashRules.catAsset("")).to.equal(nil)
			expect(FriendWashRules.catAsset("a.b")).to.equal(nil)
			expect(FriendWashRules.catAsset(5)).to.equal(nil)
		end)
	end)
end
