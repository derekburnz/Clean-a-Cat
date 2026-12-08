--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local FiveStarRules = require(Shared:WaitForChild("FiveStarRules"))
local HeartRules = require(Shared:WaitForChild("HeartRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))

local function same(a: { boolean }, b: { boolean }): boolean
	for index = 1, 5 do
		if (a[index] == true) ~= (b[index] == true) then
			return false
		end
	end
	return true
end

return function()
	describe("FiveStarRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FiveStarRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FiveStarRules.FLAG) ~= nil).to.equal(true)
		end)

		it("always gives the first star, so no wash scores under 1", function()
			local slow = FiveStarRules.earned(600, 4, 0)
			expect(same(slow, { true, false, false, false, false })).to.equal(true)
			expect(FiveStarRules.score(slow)).to.equal(1)
			expect(FiveStarRules.score({})).to.equal(1)
			expect(FiveStarRules.score(FiveStarRules.earned(0 / 0, 4, 0 / 0))).to.equal(1)
		end)

		it("gives the pace stars by the seconds a hand step took", function()
			-- 4 steps: 30 s a step is steady, 18 s quick (issue 2065)
			expect(same(FiveStarRules.earned(120, 4, 0), { true, true, false, false, false })).to.equal(
				true
			)
			expect(same(FiveStarRules.earned(121, 4, 0), { true, false, false, false, false })).to.equal(
				true
			)
			expect(same(FiveStarRules.earned(72, 4, 0), { true, true, true, false, false })).to.equal(
				true
			)
			expect(same(FiveStarRules.earned(73, 4, 0), { true, true, false, false, false })).to.equal(
				true
			)
		end)

		it("gives a careful new player's full wash 4 stars (issue 2065)", function()
			-- 13 to 18 s a counted step with the starter tools, picked up with most of the heart bar left
			for _, each in { 13, 16, 18 } do
				expect(FiveStarRules.score(FiveStarRules.earned(each * 4, 4, 0.8))).to.equal(4)
				expect(FiveStarRules.score(FiveStarRules.earned(each * 2, 2, 0.8))).to.equal(4)
			end
		end)

		it("gives the heart star for a pick-up with half the bar or more left", function()
			expect(FiveStarRules.earned(400, 4, 0.5)[4]).to.equal(true)
			expect(FiveStarRules.earned(400, 4, 0.49)[4]).to.equal(false)
			expect(FiveStarRules.earned(400, 4, nil)[4]).to.equal(false)
			-- a slow wash picked up early: 2 of 5
			expect(FiveStarRules.score(FiveStarRules.earned(400, 4, 1))).to.equal(2)
		end)

		it("gives the fifth star only for all of it at 8 s a step or less", function()
			expect(FiveStarRules.score(FiveStarRules.earned(32, 4, 0.9))).to.equal(5)
			expect(FiveStarRules.score(FiveStarRules.earned(33, 4, 0.9))).to.equal(4) -- just over 8 s a step
			expect(FiveStarRules.score(FiveStarRules.earned(32, 4, 0.2))).to.equal(3) -- no heart star
			expect(FiveStarRules.SPARKLE_SECONDS < FiveStarRules.BOLT_SECONDS).to.equal(true)
			expect(FiveStarRules.BOLT_SECONDS < FiveStarRules.CLOCK_SECONDS).to.equal(true)
		end)

		it("gives no pace star to a wash faster than a hand can do", function()
			local rushed = FiveStarRules.earned(HeartRules.MIN_STEP_SECONDS * 4 - 1, 4, 1)
			expect(same(rushed, { true, false, false, true, false })).to.equal(true)
			expect(same(FiveStarRules.earned(0, 4, 1), { true, false, false, true, false })).to.equal(
				true
			)
			expect(same(FiveStarRules.earned(-50, 4, 1), { true, false, false, true, false })).to.equal(
				true
			)
		end)

		it("packs the stars into one number and takes back only a real set", function()
			for _, case in
				{
					{ 600, 0 },
					{ 120, 0 },
					{ 72, 0 },
					{ 400, 1 },
					{ 120, 1 },
					{ 72, 1 },
					{ 32, 1 },
				}
			do
				local earned = FiveStarRules.earned(case[1], 4, case[2])
				local back = FiveStarRules.unpack(FiveStarRules.pack(earned)) :: { boolean }
				expect(same(back, earned)).to.equal(true)
			end
			expect(FiveStarRules.pack(FiveStarRules.all())).to.equal(31)
			for _, bad in { 0, 2, 5, 16, 17, 23, 32, -1, 1.5, 0 / 0, "7" } do
				expect(FiveStarRules.unpack(bad)).to.equal(nil)
			end
		end)

		it("pays more for each star, and only a 5 star wash doubles the tip", function()
			expect(FiveStarRules.payTimes(1)).to.equal(1)
			expect(FiveStarRules.payTimes(5)).to.equal(1.3)
			for score = 2, 5 do
				expect(FiveStarRules.payTimes(score) > FiveStarRules.payTimes(score - 1)).to.equal(
					true
				)
			end
			expect(FiveStarRules.payTimes(0)).to.equal(1)
			expect(FiveStarRules.payTimes(9)).to.equal(1.3)
			expect(FiveStarRules.tip(6, 4)).to.equal(6)
			expect(FiveStarRules.tip(6, 5)).to.equal(12)
		end)

		it("pays through HeartRules.pay with every line adding up", function()
			local name = CatRules.ROSTER.Common[1]
			local base = CatRules.pay(name).coins
			for score = 1, 5 do
				local pay = HeartRules.pay(name, {
					grade = score,
					times = FiveStarRules.payTimes(score),
					early = true,
					dirt = 2,
				})
				expect(pay.grade).to.equal(score)
				expect(pay.base).to.equal(base)
				expect(pay.base + pay.speed + pay.early + pay.dirt).to.equal(pay.coins)
				expect(pay.speed).to.equal(
					math.floor(base * FiveStarRules.payTimes(score) + 0.5) - base
				)
			end
			-- without `times` the old three grades are untouched
			expect(HeartRules.pay(name, { grade = 3, early = false }).grade).to.equal(3)
			expect(HeartRules.pay(name, { grade = 5, early = false }).grade).to.equal(3)
		end)

		it("gives the spa the score plus a rarer cat's extra", function()
			expect(FiveStarRules.spaStars(1, 3)).to.equal(3)
			expect(FiveStarRules.spaStars(5, 3)).to.equal(7)
			expect(FiveStarRules.spaStars(1, 5)).to.equal(5)
			expect(FiveStarRules.outOf(3)).to.equal("3/5")
			expect(FiveStarRules.outOf(9)).to.equal("5/5")
		end)

		it("has a picture and plain words for each of the five stars", function()
			expect(#FiveStarRules.STARS).to.equal(FiveStarRules.MAX)
			for _, star in FiveStarRules.STARS do
				expect(#star.icon > 0).to.equal(true)
				expect(#star.say > 0).to.equal(true)
			end
		end)
	end)

	describe("RecapRules with a score out of 5", function()
		local function recap(score: number, earned: number, stars: number): { [string]: any }
			return {
				cat = "Marshmallow",
				rarity = "Legendary",
				coins = 80,
				tip = 15,
				bonus = 0,
				stars = stars,
				grade = math.min(score, 3),
				score = score,
				earned = earned,
				speed = 10,
				full = true,
			}
		end

		it("keeps a score with the stars that make it, and refuses one that disagrees", function()
			local clean = RecapRules.clean(recap(3, 7, 7)) :: RecapRules.Recap
			expect(clean.score).to.equal(3)
			expect(clean.earned).to.equal(7)
			expect(RecapRules.clean(recap(4, 7, 7))).to.equal(nil) -- three stars are not a 4
			expect(RecapRules.clean(recap(3, 0, 7))).to.equal(nil)
			expect(RecapRules.clean(recap(0, 7, 7))).to.equal(nil)
			expect(RecapRules.clean(recap(6, 31, 7))).to.equal(nil)
			expect(RecapRules.clean(recap(3, 13.5, 7))).to.equal(nil)
			-- an older server's recap has neither, and reads as no score
			local old = recap(3, 7, 7)
			old.score, old.earned = nil, nil
			local plain = RecapRules.clean(old) :: RecapRules.Recap
			expect(plain.score).to.equal(0)
		end)

		it("splits the stars into the score and the rarer cat's extra", function()
			local clean = RecapRules.clean(recap(3, 7, 7)) :: RecapRules.Recap
			local wash, extra = RecapRules.starSplit(clean)
			expect(wash).to.equal(3)
			expect(extra).to.equal(4)
			local five = RecapRules.clean(recap(5, 31, 5)) :: RecapRules.Recap
			wash, extra = RecapRules.starSplit(five)
			expect(wash).to.equal(5)
			expect(extra).to.equal(0)
		end)

		it("words the pay rows by the score, and says the tip is doubled only at 5", function()
			local function say(of: RecapRules.Recap, key: string): string?
				for _, row in RecapRules.rows(of) do
					if row.key == key then
						return row.say
					end
				end
				return nil
			end
			local three = RecapRules.clean(recap(3, 7, 7)) :: RecapRules.Recap
			expect(say(three, "speed")).to.equal("3/5 star wash")
			expect(say(three, "tip")).to.equal("Happy owner tip")
			local five = RecapRules.clean(recap(5, 31, 9)) :: RecapRules.Recap
			expect(say(five, "speed")).to.equal("5/5 star wash")
			expect(say(five, "tip")).to.equal("Happy owner tip, doubled")
		end)

		it("makes the kitten's card 5 of 5 when given his stars", function()
			local card = RecapRules.mascot("Suds", 3, FiveStarRules.all())
			expect(card.score).to.equal(5)
			expect(card.stars).to.equal(5)
			expect(card.earned).to.equal(31)
			local wash, extra = RecapRules.starSplit(card)
			expect(wash).to.equal(5)
			expect(extra).to.equal(0)
			local old = RecapRules.mascot("Suds", 3)
			expect(old.stars).to.equal(3)
			expect(old.score).to.equal(0)
		end)
	end)
end
