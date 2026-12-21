--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
local QueueViewRules = require(Shared:WaitForChild("QueueViewRules"))

local function always(value: number): () -> number
	return function()
		return value
	end
end

local function dirtOnly(flag: string): boolean
	return flag == DirtRules.FLAG
end

local function noneOn(_flag: string): boolean
	return false
end

return function()
	describe("DirtRules", function()
		it("has chances that sum to 100 for every rarity", function()
			for _, rarity in CatRules.RARITIES do
				local total = 0
				local row = DirtRules.CHANCES[rarity]
				expect(#row).to.equal(DirtRules.LEVELS)
				for _, percent in row do
					total += percent
				end
				expect(total).to.equal(100)
			end
		end)

		it("makes rarer cats more likely dirtier", function()
			local function heavy(rarity: string): number
				local row = DirtRules.CHANCES[rarity]
				return row[3] + row[4]
			end
			for index = 2, #CatRules.RARITIES do
				expect(heavy(CatRules.RARITIES[index]) >= heavy(CatRules.RARITIES[index - 1])).to.equal(
					true
				)
			end
		end)

		it(
			"rolls by the chances, and the tutorial's levels for a new spa's first two customers",
			function()
				expect(DirtRules.roll("Cotton", always(0))).to.equal(1)
				expect(DirtRules.roll("Cotton", always(0.56))).to.equal(2)
				expect(DirtRules.roll("Cotton", always(0.999))).to.equal(4)
				expect(DirtRules.roll("Starcoat", always(0))).to.equal(2) -- a legendary is never level 1
				expect(DirtRules.roll("Starcoat", always(0.999), 1)).to.equal(1)
				expect(DirtRules.roll("Starcoat", always(0.999), 2)).to.equal(2)
				expect(DirtRules.roll("Starcoat", always(0.999), 3)).to.equal(4) -- the third rolls as usual
				expect(DirtRules.roll("Nobody", always(0))).to.equal(1)
			end
		)

		it("(rareSteps) makes an Epic level 2 to 4 and a Legendary level 3 or 4", function()
			local function big(flag: string): boolean
				return flag == DirtRules.BIG_FLAG
			end
			local function none(_flag: string): boolean
				return false
			end
			for rarity, chances in DirtRules.BIG_CHANCES do
				local sum = 0
				for _, percent in chances do
					sum += percent
				end
				expect(sum).to.equal(100)
				expect(#chances).to.equal(DirtRules.LEVELS)
				expect(DirtRules.CHANCES[rarity] ~= nil).to.equal(true)
			end
			-- LilacCloud is an Epic, Starcoat a Legendary
			expect(DirtRules.roll("LilacCloud", always(0), nil, big)).to.equal(2)
			expect(DirtRules.roll("LilacCloud", always(0.29), nil, big)).to.equal(2)
			expect(DirtRules.roll("LilacCloud", always(0.31), nil, big)).to.equal(3)
			expect(DirtRules.roll("LilacCloud", always(0.71), nil, big)).to.equal(4)
			expect(DirtRules.roll("Starcoat", always(0), nil, big)).to.equal(3)
			expect(DirtRules.roll("Starcoat", always(0.41), nil, big)).to.equal(4)
			-- the other rarities, the switch off and no switch reader all roll as today
			expect(DirtRules.roll("Cotton", always(0), nil, big)).to.equal(1)
			expect(DirtRules.roll("LilacCloud", always(0), nil, none)).to.equal(1)
			expect(DirtRules.roll("LilacCloud", always(0))).to.equal(1)
			-- the tutorial's own levels still win
			expect(DirtRules.roll("Starcoat", always(0.999), 1, big)).to.equal(1)
		end)

		it("adds the bath from level 2 and the claws from level 3", function()
			expect(table.concat(DirtRules.needs("Cotton", 1), ",")).to.equal("mud,tangles")
			expect(table.concat(DirtRules.needs("Cotton", 2), ",")).to.equal("mud,tangles,smell")
			expect(table.concat(DirtRules.needs("Cotton", 3), ",")).to.equal(
				"mud,tangles,smell,claws"
			)
			expect(table.concat(DirtRules.needs("Marble", 4), ",")).to.equal(
				"mud,tangles,wet,smell,claws"
			)
			expect(table.concat(DirtRules.needs("Cotton", 9), ",")).to.equal("mud,tangles")
		end)

		it("pays more for a dirtier cat", function()
			local pay = CatRules.pay("Cotton")
			local one = DirtRules.pay(pay, 1)
			expect(one.coins).to.equal(pay.coins)
			expect(one.tip).to.equal(pay.tip)
			local four = DirtRules.pay(pay, 4)
			expect(four.coins).to.equal(pay.coins * 2)
			expect(four.tip).to.equal(pay.tip) -- the tip stays as it is (tuning pay.tip)
			expect(four.stars).to.equal(pay.stars)
			expect(DirtRules.pay(pay, nil).coins).to.equal(pay.coins)
			expect(DirtRules.pay(CatRules.pay("Tux"), 2).coins).to.equal(19) -- 15 x 1.25 = 18.75
			expect(DirtRules.pay(CatRules.pay("Tux"), 3).coins).to.equal(24) -- 15 x 1.6
		end)

		it("counts the steps with the bow and without the dryer", function()
			expect(DirtRules.steps(DirtRules.needs("Cotton", 1))).to.equal(3)
			expect(DirtRules.steps(DirtRules.needs("Cotton", 2))).to.equal(4)
			expect(DirtRules.steps(DirtRules.needs("Marble", 3))).to.equal(5)
		end)

		it("keeps only real levels", function()
			expect(DirtRules.clean(3)).to.equal(3)
			expect(DirtRules.clean(0)).to.equal(nil)
			expect(DirtRules.clean(5)).to.equal(nil)
			expect(DirtRules.clean(2.5)).to.equal(nil)
			expect(DirtRules.clean(0 / 0)).to.equal(nil)
			expect(DirtRules.clean("2")).to.equal(nil)
		end)

		it("keeps the pieces at or below the level", function()
			expect(DirtRules.keeps(1, 1)).to.equal(true)
			expect(DirtRules.keeps(2, 1)).to.equal(false)
			expect(DirtRules.keeps(4, 4)).to.equal(true)
			expect(DirtRules.keeps(nil, 1)).to.equal(true)
		end)

		it("turns the later steps on with no station while it is on", function()
			expect(CatRules.needOn("smell", dirtOnly)).to.equal(true)
			expect(CatRules.needOn("smell", noneOn)).to.equal(false)
			expect(CatRules.needOn("mud", noneOn)).to.equal(true)
			local needs = DirtRules.needs("Cotton", 3)
			expect(#CatRules.lockedNeeds(needs, {}, dirtOnly)).to.equal(0)
			expect(#CatRules.lockedNeeds(needs, {})).to.equal(2)
			expect(table.concat(LaterStepRules.steps(needs, {}, dirtOnly), ",")).to.equal(
				"smell,claws"
			)
			expect(#LaterStepRules.steps(needs, {}, noneOn)).to.equal(0)
			expect(#CatRules.liveNeeds(needs, dirtOnly)).to.equal(4)
		end)

		it("shows each card's level and pay in the queue window", function()
			local dirt = QueueViewRules.cleanDirt({ 2, "x", 4 })
			expect(dirt[1]).to.equal(2)
			expect(dirt[2]).to.equal(nil)
			expect(dirt[3]).to.equal(4)
			local needs = {
				DirtRules.needs("Cotton", 2),
				DirtRules.needs("Cotton", 1),
				DirtRules.needs("Cotton", 4),
			}
			local cards = QueueViewRules.cards(
				{ "Cotton", "Cotton", "Cotton" },
				{},
				{},
				needs,
				dirt
			)
			expect(cards[1].dirt).to.equal(2)
			expect(cards[1].pays).to.equal(13) -- 10 x 1.25 = 12.5 rounds up
			expect(cards[1].locked.smell).to.equal(nil)
			expect(cards[3].pays).to.equal(20)
			expect(cards[1].steps).to.equal(4)
			expect(cards[2].steps).to.equal(3)
			expect(cards[3].steps).to.equal(5)
			local plain = QueueViewRules.cards(
				{ "Cotton" },
				{},
				{},
				{ DirtRules.needs("Cotton", 2) }
			)
			expect(plain[1].dirt).to.equal(nil)
			expect(plain[1].pays).to.equal(10)
			expect(plain[1].locked.smell).to.equal(true)
		end)

		it(
			"takes a helper's cat's mud off in steps as the bar fills (helperMud, issue 1763)",
			function()
				for dirt = 1, 4 do
					expect(DirtRules.helperLevel(dirt, 0)).to.equal(dirt)
					expect(DirtRules.helperLevel(dirt, DirtRules.HELPER_FROM)).to.equal(dirt)
					expect(DirtRules.helperLevel(dirt, DirtRules.HELPER_TO)).to.equal(0)
					expect(DirtRules.helperLevel(dirt, 1)).to.equal(0)
					-- never back up, one level at a time
					local before = dirt
					for step = 0, 100 do
						local now = DirtRules.helperLevel(dirt, step / 100)
						expect(now <= before).to.equal(true)
						expect(before - now <= 1).to.equal(true)
						before = now
					end
				end
				-- dirt 4: the top level goes just after the soap, the last one as the rinse ends
				local mid = (DirtRules.HELPER_FROM + DirtRules.HELPER_TO) / 2
				expect(DirtRules.helperLevel(4, mid)).to.equal(2)
				expect(DirtRules.helperLevel(4, DirtRules.HELPER_FROM + 0.01)).to.equal(4)
				expect(DirtRules.helperLevel(4, DirtRules.HELPER_TO - 0.01)).to.equal(1)
				expect(DirtRules.helperLevel(3, nil)).to.equal(3)
				expect(DirtRules.helperLevel(3, 0 / 0)).to.equal(3)
				expect(DirtRules.keeps(1, 0)).to.equal(false)
			end
		)

		it(
			"reads a held cat's dirt level only as a whole number 1 to 4 (heldDirt, issue 1153)",
			function()
				for level = 1, 4 do
					expect(DirtRules.levelOf(level)).to.equal(level)
				end
				expect(DirtRules.levelOf(0)).to.equal(nil)
				expect(DirtRules.levelOf(5)).to.equal(nil)
				expect(DirtRules.levelOf(2.5)).to.equal(nil)
				expect(DirtRules.levelOf(0 / 0)).to.equal(nil)
				expect(DirtRules.levelOf("2")).to.equal(nil)
				expect(DirtRules.levelOf(nil)).to.equal(nil)
			end
		)
	end)

	describe("DirtRules.timedSteps (foamSplit, issue 2074)", function()
		it(
			"counts Foam up as a hand step for a cat with no smell when the foam is split",
			function()
				local plain = { "mud", "tangles" }
				expect(DirtRules.timedSteps(plain, false)).to.equal(2)
				expect(DirtRules.timedSteps(plain, true)).to.equal(3)
				local smelly = { "mud", "tangles", "smell" }
				expect(DirtRules.timedSteps(smelly, false)).to.equal(3)
				expect(DirtRules.timedSteps(smelly, true)).to.equal(3)
			end
		)
		describe("lowDirt", function()
			it("shows the cheek and bib at level 1 and the brow and side at level 2", function()
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Sit_Mud01", 2, true)).to.equal(1)
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Mud07", 2, true)).to.equal(1)
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Sit_Mud03", 3, true)).to.equal(2)
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Mud10", 3, true)).to.equal(2)
			end)
			it("leaves every other piece, and every piece with the switch off, as it is", function()
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Sit_Mud01", 2, false)).to.equal(2)
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Sit_Mud02", 4, true)).to.equal(4)
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Sit_Mud01_Cake", 4, true)).to.equal(
					4
				)
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Sit_Tangle01", 2, true)).to.equal(
					2
				)
				expect(DirtRules.lowLevel("CleanACat_Cat_A_Dirty_Sit_Mud01", nil, true)).to.equal(
					nil
				)
			end)
			it("never raises a piece's level", function()
				for index, sooner in DirtRules.LOW_PIECES do
					local name = string.format("X_Mud%02d", index)
					expect(DirtRules.lowLevel(name, 1, true)).to.equal(1)
					expect(sooner >= 1 and sooner < 3).to.equal(true)
				end
			end)
		end)
	end)
end
