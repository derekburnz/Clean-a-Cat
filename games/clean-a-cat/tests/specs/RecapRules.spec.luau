--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))

return function()
	describe("RecapRules.isFull", function()
		it("shows the full card while the spa has fewer than FULL_BELOW_STARS stars", function()
			for stars = 0, RecapRules.FULL_BELOW_STARS - 1 do
				expect(RecapRules.isFull(stars, "Common")).to.equal(true)
			end
			expect(RecapRules.isFull(RecapRules.FULL_BELOW_STARS, "Common")).to.equal(false)
			expect(RecapRules.isFull(500, "Uncommon")).to.equal(false)
		end)

		it("always shows the full card from FULL_FROM_RARITY up", function()
			local from = table.find(CatRules.RARITIES, RecapRules.FULL_FROM_RARITY) :: number
			for index, rarity in CatRules.RARITIES do
				expect(RecapRules.isFull(500, rarity)).to.equal(index >= from)
			end
		end)
	end)

	describe("RecapRules.make", function()
		it("copies what the customer paid and works out the rarity and card size", function()
			local cat = CatRules.ROSTER.Rare[1]
			local pay = CatRules.pay(cat)
			local recap = RecapRules.make(cat, pay, 4, 100, true)
			expect(recap.cat).to.equal(cat)
			expect(recap.rarity).to.equal("Rare")
			expect(recap.coins).to.equal(pay.coins)
			expect(recap.tip).to.equal(pay.tip)
			expect(recap.bonus).to.equal(4)
			expect(recap.stars).to.equal(pay.stars)
			expect(recap.isNew).to.equal(true)
			expect(recap.full).to.equal(true)
			expect(RecapRules.total(recap)).to.equal(pay.coins + pay.tip + 4)
		end)
	end)

	describe("RecapRules.rows", function()
		it("lists wash, tip and bonus in order and leaves out a row worth 0", function()
			local cat = CatRules.ROSTER.Common[1]
			local recap = RecapRules.make(cat, CatRules.pay(cat), 0, 10, false)
			local rows = RecapRules.rows(recap)
			expect(#rows).to.equal(2)
			expect(rows[1].key).to.equal("wash")
			expect(rows[2].key).to.equal("tip")
			recap.bonus = 3
			rows = RecapRules.rows(recap)
			expect(#rows).to.equal(3)
			expect(rows[3].key).to.equal("bonus")
			expect(rows[3].value).to.equal(3)
		end)

		it("shows the bow tier's line before the tip and counts it in the total", function()
			local cat = CatRules.ROSTER.Common[1]
			local pay = CatRules.pay(cat)
			local recap = RecapRules.make(cat, pay, 0, 10, false, { bow = 4, bowTier = "Silk" })
			local rows = RecapRules.rows(recap)
			expect(rows[2].key).to.equal("bow")
			expect(rows[2].say).to.equal("Silk bow")
			expect(rows[3].key).to.equal("tip")
			expect(RecapRules.total(recap)).to.equal(pay.coins + pay.tip + 4)
			local cleaned = RecapRules.clean(recap) :: RecapRules.Recap
			expect(cleaned.bow).to.equal(4)
			expect(cleaned.bowTier).to.equal("Silk")
			local bad = table.clone(recap) :: any
			bad.bowTier = "Diamond"
			expect(RecapRules.clean(bad)).to.equal(nil)
		end)

		it(
			"shows the perfume's circles before the tip and counts them in the total (issue 4730)",
			function()
				local cat = CatRules.ROSTER.Epic[1]
				local pay = CatRules.pay(cat)
				local recap = RecapRules.make(cat, pay, 0, 10, false, { beat = 9, beatHits = 4 })
				local rows = RecapRules.rows(recap)
				expect(rows[2].key).to.equal("beat")
				expect(rows[2].say).to.equal("Perfume beat 4/5")
				expect(rows[2].value).to.equal(9)
				expect(rows[3].key).to.equal("tip")
				expect(RecapRules.total(recap)).to.equal(pay.coins + pay.tip + 9)
				local cleaned = RecapRules.clean(recap) :: RecapRules.Recap
				expect(cleaned.beat).to.equal(9)
				expect(cleaned.beatHits).to.equal(4)
				local bad = table.clone(recap) :: any
				bad.beatHits = 9
				expect(RecapRules.clean(bad)).to.equal(nil)
				-- none hit: no line, and a server without the perfume game sends none
				expect(#RecapRules.rows(RecapRules.make(cat, pay, 0, 10, false))).to.equal(2)
			end
		)
	end)

	describe("RecapRules.clean", function()
		it("keeps a recap the server made", function()
			local cat = CatRules.ROSTER.Common[1]
			local recap = RecapRules.make(cat, CatRules.pay(cat), 2, 0, true)
			local cleaned = RecapRules.clean(recap)
			expect(cleaned).to.be.ok()
			local c = cleaned :: RecapRules.Recap
			expect(c.cat).to.equal(cat)
			expect(c.bonus).to.equal(2)
			expect(c.full).to.equal(true)
			expect(c.isNew).to.equal(true)
		end)

		it("adds the friends line to the total", function()
			local recap = RecapRules.make(
				CatRules.ROSTER.Common[1],
				{ coins = 10, tip = 2, stars = 1 },
				0,
				9,
				false,
				{ friends = 3 }
			)
			expect(RecapRules.total(recap)).to.equal(15)
			local found = false
			for _, row in RecapRules.rows(recap) do
				found = found or (row.key == "friends" and row.value == 3)
			end
			expect(found).to.equal(true)
			local copy = RecapRules.clean(recap) :: RecapRules.Recap
			expect(copy.friends).to.equal(3)
			local bad = table.clone(recap) :: any
			bad.friends = -1
			expect(RecapRules.clean(bad)).to.equal(nil)
		end)

		it("keeps the pass line and refuses words it does not know", function()
			local cat = CatRules.ROSTER.Common[1]
			local recap = RecapRules.make(cat, CatRules.pay(cat), 0, 0, false, {
				pass = 12,
				passLine = "2x Coins",
			})
			local c = RecapRules.clean(recap) :: RecapRules.Recap
			expect(c.pass).to.equal(12)
			expect(c.passLine).to.equal("2x Coins")
			expect(RecapRules.total(c)).to.equal(RecapRules.total(recap))
			local rows = RecapRules.rows(c)
			expect(rows[#rows].key).to.equal("pass")
			expect(rows[#rows].say).to.equal("2x Coins")
			local bad = table.clone(recap) :: any
			bad.passLine = "Free coins"
			expect(RecapRules.clean(bad)).to.equal(nil)
		end)

		it("refuses anything malformed", function()
			local good =
				{ cat = "Muffin", rarity = "Common", coins = 10, tip = 2, bonus = 0, stars = 1 }
			expect(RecapRules.clean(nil)).to.equal(nil)
			expect(RecapRules.clean("Muffin")).to.equal(nil)
			local function with(key: string, value: any): any
				local copy = table.clone(good) :: { [string]: any }
				copy[key] = value
				return copy
			end
			expect(RecapRules.clean(with("cat", ""))).to.equal(nil)
			expect(RecapRules.clean(with("cat", string.rep("a", 40)))).to.equal(nil)
			expect(RecapRules.clean(with("rarity", "Mythic"))).to.equal(nil)
			expect(RecapRules.clean(with("coins", -1))).to.equal(nil)
			expect(RecapRules.clean(with("coins", 0 / 0))).to.equal(nil)
			expect(RecapRules.clean(with("tip", "2"))).to.equal(nil)
			expect(RecapRules.clean(with("stars", 1000))).to.equal(nil)
			expect(RecapRules.clean(with("bonus", nil))).to.equal(nil)
			expect(RecapRules.clean(good)).to.be.ok()
			expect((RecapRules.clean(good) :: RecapRules.Recap).mascot).to.equal(false)
		end)
	end)

	describe("RecapRules.starSplit", function()
		local function recapFor(rarity: string, grade: number?, stars: number?): RecapRules.Recap
			local cat = CatRules.ROSTER[rarity][1]
			local pay = table.clone(CatRules.pay(cat))
			pay.stars = stars or CatRules.gradeStars(pay.stars, grade)
			return RecapRules.make(cat, pay, 0, 0, false, { grade = grade })
		end

		it("splits a rarer cat's stars into the wash's own and the extra (issue 1750)", function()
			-- a Legendary cat washed to 3 stars gives 7: 3 drawn and +4 beside them, never 5 drawn with "+7"
			local wash, extra = RecapRules.starSplit(recapFor("Legendary", 3))
			expect(wash).to.equal(3)
			expect(extra).to.equal(4)
			wash, extra = RecapRules.starSplit(recapFor("Rare", 2))
			expect(wash).to.equal(2)
			expect(extra).to.equal(1)
		end)

		it(
			"keeps every star the wash's own for a Common cat, the old pay and a card with no grade",
			function()
				local wash, extra = RecapRules.starSplit(recapFor("Common", 3))
				expect(wash).to.equal(3)
				expect(extra).to.equal(0)
				-- without gradeStars a Legendary pays its rarity's 5, which is not grade plus extra: no split
				wash, extra = RecapRules.starSplit(recapFor("Legendary", 3, 5))
				expect(wash).to.equal(5)
				expect(extra).to.equal(0)
				wash, extra = RecapRules.starSplit(recapFor("Epic", nil, 3))
				expect(wash).to.equal(3)
				expect(extra).to.equal(0)
				wash, extra = RecapRules.starSplit(RecapRules.mascot("Suds", 3))
				expect(wash).to.equal(3)
				expect(extra).to.equal(0)
			end
		)

		it("always adds up to the stars the spa earned", function()
			for _, rarity in CatRules.RARITIES do
				if CatRules.ROSTER[rarity] == nil or #CatRules.ROSTER[rarity] == 0 then
					continue
				end
				for grade = 1, 3 do
					local recap = recapFor(rarity, grade)
					local wash, extra = RecapRules.starSplit(recap)
					expect(wash + extra).to.equal(recap.stars)
					expect(wash <= 5).to.equal(true)
				end
			end
		end)
	end)

	describe("RecapRules.mascot", function()
		it("is the full card with his name and score, nothing paid and no stamp", function()
			local recap = RecapRules.mascot("Suds", 3)
			expect(recap.mascot).to.equal(true)
			expect(recap.full).to.equal(true)
			expect(recap.isNew).to.equal(false)
			expect(recap.stars).to.equal(3)
			expect(RecapRules.total(recap)).to.equal(0)
			expect(#RecapRules.rows(recap)).to.equal(0)
		end)

		it("survives the client's check", function()
			local cleaned = RecapRules.clean(RecapRules.mascot("Suds", 3))
			expect(cleaned).to.be.ok()
			expect((cleaned :: RecapRules.Recap).mascot).to.equal(true)
			expect((cleaned :: RecapRules.Recap).cat).to.equal("Suds")
		end)

		it("shows the Grand opening gift as its own line and in the total", function()
			local cat = "Muffin"
			local recap = RecapRules.make(cat, CatRules.pay(cat), 0, 0, true, { opening = 284 })
			local found = false
			for _, row in RecapRules.rows(recap) do
				if row.key == "opening" then
					found = row.value == 284
				end
			end
			expect(found).to.equal(true)
			expect(RecapRules.total(recap)).to.equal(
				CatRules.pay(cat).coins + CatRules.pay(cat).tip + 284
			)
			local clean = RecapRules.clean(recap) :: any
			expect(clean.opening).to.equal(284)
		end)

		it("gives every customer the full card with recapEvery", function()
			expect(RecapRules.isFull(50, "Common")).to.equal(false)
			expect(RecapRules.isFull(50, "Common", true)).to.equal(true)
			expect(RecapRules.isFull(50, "Common", false)).to.equal(false)
			local pay = CatRules.pay("Muffin")
			expect(RecapRules.make("Muffin", pay, 0, 50, false, nil, true).full).to.equal(true)
			expect(RecapRules.make("Muffin", pay, 0, 50, false).full).to.equal(false)
		end)
	end)
	describe("RecapRules recapDryWord (issue 3148)", function()
		local function washRow(recap: RecapRules.Recap): string?
			for _, row in RecapRules.rows(recap) do
				if row.key == "wash" then
					return row.say
				end
			end
			return nil
		end

		it("says dried only when the client noted the dryer ran", function()
			local cat = CatRules.ROSTER.Common[1]
			local recap = RecapRules.make(cat, CatRules.pay(cat), 0, 100, false)
			expect(washRow(recap)).to.equal(RecapRules.WASHED_DRIED) -- switch off: no note, the old words
			recap.dried = false
			expect(washRow(recap)).to.equal(RecapRules.WASHED)
			recap.dried = true
			expect(washRow(recap)).to.equal(RecapRules.WASHED_DRIED)
		end)

		it("shows the name with its spaces only with the switch on", function()
			local recap = RecapRules.make("LilacCloud", CatRules.pay("LilacCloud"), 0, 100, false)
			expect(RecapRules.nameOf(recap, function()
				return true
			end)).to.equal("Lilac Cloud")
			expect(RecapRules.nameOf(recap, function()
				return false
			end)).to.equal("LilacCloud")
		end)
	end)
end
