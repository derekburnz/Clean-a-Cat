--!strict
return function()
	local AchievementRules = require(game:GetService("ReplicatedStorage").Shared.AchievementRules)
	local CatPassRules = require(game:GetService("ReplicatedStorage").Shared.CatPassRules)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)
	local QuestRules = require(game:GetService("ReplicatedStorage").Shared.QuestRules)

	local function allOn(_flag: string): boolean
		return true
	end
	local function allOff(_flag: string): boolean
		return false
	end

	describe("AchievementRules tracks", function()
		it("has rising targets on every track and known wash facts", function()
			for _, t in AchievementRules.TRACKS do
				expect(#t.targets >= 5).to.equal(true)
				for i = 2, #t.targets do
					expect(t.targets[i] > t.targets[i - 1]).to.equal(true)
				end
			end
			for key in AchievementRules.WASH_FACTS do
				expect(AchievementRules.get(key)).to.be.ok()
			end
		end)

		it("doubles the target after the listed tiers and stops at MAX_TIER", function()
			local wash = AchievementRules.get("wash") :: any
			expect(AchievementRules.target(wash, 1)).to.equal(10)
			expect(AchievementRules.target(wash, 7)).to.equal(1000)
			expect(AchievementRules.target(wash, 8)).to.equal(2000)
			expect(AchievementRules.target(wash, 9)).to.equal(4000)
			expect(AchievementRules.target(wash, AchievementRules.MAX_TIER + 1)).to.equal(nil)
			expect(AchievementRules.target(wash, 0)).to.equal(nil)
			expect(AchievementRules.target(wash, 1.5)).to.equal(nil)
		end)

		it("hides a track whose switch is off", function()
			local record = AchievementRules.clean(nil)
			local shownOff = AchievementRules.rows(record, allOff)
			local shownOn = AchievementRules.rows(record, allOn)
			expect(#shownOn).to.equal(#AchievementRules.TRACKS)
			expect(#shownOff < #shownOn).to.equal(true)
			for _, row in shownOff do
				expect((AchievementRules.get(row.key) :: any).flag).to.equal(nil)
			end
		end)
	end)

	describe("AchievementRules opening", function()
		it("opens at an hour of play with awardsEarly off", function()
			expect(AchievementRules.isOpen(3599, allOff)).to.equal(false)
			expect(AchievementRules.isOpen(3600, allOff)).to.equal(true)
		end)

		it("is open by the time Quests opens with awardsEarly on (issue 4296)", function()
			expect(AchievementRules.isOpen(QuestRules.OPEN_AT, allOn)).to.equal(true)
			expect(AchievementRules.isOpen(0, allOn)).to.equal(false)
		end)
	end)

	describe("AchievementRules counting and claims", function()
		it("reads a missing or broken record as a fresh one", function()
			local fresh = AchievementRules.clean(nil)
			expect(next(fresh.counts)).to.equal(nil)
			local broken = AchievementRules.clean({
				counts = { wash = -4, stars = 0 / 0, coins = 1e20, nope = 5 },
				tiers = { wash = 99, stars = "x" },
			})
			expect(broken.counts.wash).to.equal(nil)
			expect(broken.counts.stars).to.equal(nil)
			expect(broken.counts.coins).to.equal(AchievementRules.MAX_COUNT)
			expect(broken.counts.nope).to.equal(nil)
			expect(broken.tiers.wash).to.equal(AchievementRules.MAX_TIER)
			expect(broken.tiers.stars).to.equal(nil)
		end)

		it("says once when a tier becomes ready, and claims one tier at a time", function()
			local record = AchievementRules.clean(nil)
			expect(AchievementRules.add(record, "wash", 9)).to.equal(false)
			expect(AchievementRules.add(record, "wash", 1)).to.equal(true)
			expect(AchievementRules.add(record, "wash", 30)).to.equal(false) -- already waiting
			expect(AchievementRules.waiting(record, allOn)).to.equal(1)
			local tier, reward = AchievementRules.claim(record, "wash", allOn)
			expect(tier).to.equal(1)
			expect((reward :: any).coins).to.equal(100)
			-- 40 washes is past tier 2 (25) too: a second tap takes it
			local tier2 = AchievementRules.claim(record, "wash", allOn)
			expect(tier2).to.equal(2)
			expect(AchievementRules.claim(record, "wash", allOn)).to.equal(nil)
			expect(AchievementRules.waiting(record, allOn)).to.equal(0)
		end)

		it("refuses unknown tracks, bad amounts and switched off tracks", function()
			local record = AchievementRules.clean(nil)
			expect(AchievementRules.add(record, "nope", 100)).to.equal(false)
			expect(AchievementRules.add(record, "wash", 0 / 0)).to.equal(false)
			expect(AchievementRules.add(record, "wash", -5)).to.equal(false)
			expect(record.counts.wash).to.equal(nil)
			AchievementRules.add(record, "bows", 100)
			expect(AchievementRules.claim(record, "bows", allOff)).to.equal(nil)
			expect(AchievementRules.claim(record, "bows", allOn)).to.equal(1)
		end)

		it("pays rising coins inside the cap and a real crate every fifth tier", function()
			expect(AchievementRules.reward(1).coins).to.equal(100)
			expect(AchievementRules.reward(4).crate).to.equal(nil)
			local fifth = AchievementRules.reward(5)
			expect(CrateRules.cleanKind(fifth.crate)).to.equal(fifth.crate)
			expect(AchievementRules.reward(50).coins).to.equal(AchievementRules.COINS_MAX)
		end)

		it("gives a gold crate at tiers 10, 15 and 20 only with goldCrates (issue 2628)", function()
			local function on(_flag: string): boolean
				return true
			end
			local function off(_flag: string): boolean
				return false
			end
			expect(AchievementRules.reward(10, off).crate).to.equal("normal")
			expect(AchievementRules.reward(10).crate).to.equal("normal")
			expect(AchievementRules.reward(5, on).crate).to.equal("normal")
			expect(AchievementRules.reward(10, on).crate).to.equal("goldBubble")
			expect(AchievementRules.reward(15, on).crate).to.equal("goldGarden")
			expect(AchievementRules.reward(20, on).crate).to.equal("goldRoyal")
			expect(AchievementRules.reward(11, on).crate).to.equal(nil)
			for _, tier in { 10, 15, 20 } do
				local crate = AchievementRules.reward(tier, on).crate :: string
				expect(CrateRules.cleanKind(crate)).to.equal(crate)
				expect(CrateRules.isGold(crate)).to.equal(true)
			end
		end)

		it("marks a finished track done with a full bar", function()
			local record = AchievementRules.clean({
				counts = {},
				tiers = { wash = AchievementRules.MAX_TIER },
			})
			for _, row in AchievementRules.rows(record, allOn) do
				if row.key == "wash" then
					expect(row.done).to.equal(true)
					expect(AchievementRules.fill(row)).to.equal(1)
				end
			end
		end)
	end)

	describe("AchievementRules view", function()
		it("keeps only known rows from the client's copy", function()
			local rows = AchievementRules.cleanRows({
				{
					key = "wash",
					tier = 2,
					count = 40,
					target = 50,
					from = 25,
					ready = false,
					coins = 300,
				},
				{ key = "hack", tier = 1 },
				"junk",
			})
			expect(#rows).to.equal(1)
			expect(rows[1].icon).to.equal("Sponge")
			expect(AchievementRules.fill(rows[1])).to.be.near(0.6, 0.001)
			expect(#AchievementRules.cleanRows(nil)).to.equal(0)
		end)

		it(
			"keeps the crate kind the server named, so a gold crate shows before the claim (issue 2961)",
			function()
				local rows = AchievementRules.cleanRows({
					{ key = "wash", tier = 10, crate = true, crateKind = "gold" },
					{ key = "wash", tier = 9, crate = true, crateKind = 5 },
				})
				expect(rows[1].crateKind).to.equal("gold")
				expect(rows[2].crateKind).to.equal(nil)
			end
		)

		it("writes short numbers", function()
			expect(AchievementRules.short(950)).to.equal("950")
			expect(AchievementRules.short(1000)).to.equal("1k")
			expect(AchievementRules.short(1250)).to.equal("1.2k")
			expect(AchievementRules.short(9999)).to.equal("9.9k")
			expect(AchievementRules.short(25000)).to.equal("25k")
			expect(AchievementRules.short(1500000)).to.equal("1.5M")
		end)
	end)

	describe("AchievementRules and the CatPass", function()
		it("counts one claimed tier a day for 20 points", function()
			local pass = CatPassRules.clean(nil)
			expect(CatPassRules.add(pass, "achieve", 1, 10, 1)).to.equal(20)
			expect(CatPassRules.add(pass, "achieve", 1, 10, 1)).to.equal(0)
			expect(CatPassRules.add(pass, "achieve", 1, 11, 1)).to.equal(20)
		end)
	end)
end
