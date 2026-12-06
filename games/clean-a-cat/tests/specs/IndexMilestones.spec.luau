--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CatRules = require(Shared:WaitForChild("CatRules"))
	local CrateRules = require(Shared:WaitForChild("CrateRules"))
	local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
	local IndexRules = require(Shared:WaitForChild("IndexRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local PerkRules = require(Shared:WaitForChild("PerkRules"))
	local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end

	local THIRTY = CatRules.rosterFor(true) -- Common 9, Uncommon 7, Rare 6, Epic 5, Legendary 3

	-- A roster of `counts` made up cats per rarity, for a bigger game than today's.
	local function rosterOf(counts: { [string]: number }): IndexMilestones.Roster
		local roster: IndexMilestones.Roster = {}
		for _, rarity in CatRules.RARITIES do
			local names: { string } = {}
			for index = 1, counts[rarity] or 0 do
				table.insert(names, `{rarity}{index}`)
			end
			roster[rarity] = names
		end
		return roster
	end

	-- An index with the first `count` cats of each rarity washed (`counts` by rarity).
	local function washed(
		roster: IndexMilestones.Roster,
		counts: { [string]: number }
	): { [string]: IndexRules.Entry }
		local index: { [string]: IndexRules.Entry } = {}
		for rarity, count in counts do
			for at = 1, count do
				index[roster[rarity][at]] = { washed = true, resident = false }
			end
		end
		return index
	end

	local function byKey(roster: IndexMilestones.Roster): { [string]: IndexMilestones.Milestone }
		local out: { [string]: IndexMilestones.Milestone } = {}
		for _, milestone in IndexMilestones.list(roster) do
			out[milestone.key] = milestone
		end
		return out
	end

	describe("IndexMilestones.list", function()
		it("is a switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, IndexMilestones.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[IndexMilestones.FLAG]).to.equal(true)
		end)

		it("gives Design's numbers at 30 cats", function()
			local all = byKey(THIRTY)
			expect(all["Common.half"].need).to.equal(5)
			expect(all["Common.all"].need).to.equal(9)
			expect(all["Uncommon.half"].need).to.equal(4)
			expect(all["Uncommon.all"].need).to.equal(7)
			expect(all["Rare.half"].need).to.equal(3)
			expect(all["Rare.all"].need).to.equal(6)
			expect(all["Epic.half"].need).to.equal(3)
			expect(all["Epic.all"].need).to.equal(5)
			expect(all["Legendary.half"].need).to.equal(2)
			expect(all["Legendary.all"].need).to.equal(3)
			expect(all["Index.third"].need).to.equal(10)
			expect(all["Index.twoThirds"].need).to.equal(20)
			expect(all["Index.most"].need).to.equal(25)
			expect(all["Index.all"].need).to.equal(30)
			expect(#IndexMilestones.list(THIRTY)).to.equal(14)
		end)

		it("pays what Design wrote", function()
			local all = byKey(THIRTY)
			expect(all["Common.half"].reward.coins).to.equal(300)
			expect(all["Uncommon.half"].reward.coins).to.equal(600)
			expect(all["Rare.half"].reward.crates).to.equal(1)
			expect(all["Epic.half"].reward.coins).to.equal(1500)
			expect(all["Legendary.half"].reward.crates).to.equal(1)
			expect(all["Common.all"].reward.perk).to.equal("patience")
			expect(all["Uncommon.all"].reward.perk).to.equal("speed")
			expect(all["Rare.all"].reward.perk).to.equal("rarer")
			expect(all["Rare.all"].reward.share).to.equal(0.03)
			expect(all["Epic.all"].reward.perk).to.equal("helperSpeed")
			expect(all["Legendary.all"].reward.perk).to.equal("tips")
			expect(all["Index.third"].reward.coins).to.equal(1000)
			expect(all["Index.twoThirds"].reward.coins).to.equal(2000)
			expect(all["Index.twoThirds"].reward.crates).to.equal(1)
			expect(all["Index.most"].reward.perk).to.equal("tips")
			expect(all["Index.all"].reward.coins).to.equal(5000)
			expect(all["Index.all"].reward.perk).to.equal("rarer")
		end)

		it("moves with the roster: a bigger game needs more cats", function()
			local big = rosterOf({ Common = 15, Uncommon = 12, Rare = 10, Epic = 8, Legendary = 5 })
			local all = byKey(big)
			expect(all["Common.half"].need).to.equal(8)
			expect(all["Common.all"].need).to.equal(15)
			expect(all["Legendary.half"].need).to.equal(3)
			expect(all["Index.third"].need).to.equal(17) -- a third of 50, rounded up
			expect(all["Index.twoThirds"].need).to.equal(34)
			expect(all["Index.most"].need).to.equal(42)
			expect(all["Index.all"].need).to.equal(50)
		end)

		it("works on today's ten cats and skips a rarity with no cat", function()
			local ten = byKey(CatRules.rosterFor(false))
			expect(ten["Common.half"].need).to.equal(2)
			expect(ten["Epic.half"].need).to.equal(1) -- one cat: half way and all are the same cat
			expect(ten["Epic.all"].need).to.equal(1)
			expect(ten["Index.all"].need).to.equal(10)
			local none = byKey(rosterOf({ Common = 2 }))
			expect(none["Rare.half"]).to.equal(nil)
			expect(none["Common.half"].need).to.equal(1)
			expect(none["Index.all"].need).to.equal(2)
		end)
	end)

	describe("IndexMilestones.claim", function()
		it("pays a reached milestone once", function()
			local index = washed(THIRTY, { Common = 5 })
			local claims: { [string]: boolean } = {}
			local reward = IndexMilestones.claim(index, claims, THIRTY, "Common.half")
			expect(reward).to.be.ok()
			expect((reward :: IndexMilestones.Reward).coins).to.equal(300)
			expect(claims["Common.half"]).to.equal(true)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Common.half")).to.equal(nil)
		end)

		it("refuses one not reached, an unknown key and anything that is not a key", function()
			local index = washed(THIRTY, { Common = 4 })
			local claims: { [string]: boolean } = {}
			expect(IndexMilestones.claim(index, claims, THIRTY, "Common.half")).to.equal(nil)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Common.all")).to.equal(nil)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Common.most")).to.equal(nil)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Rocket.half")).to.equal(nil)
			expect(IndexMilestones.claim(index, claims, THIRTY, 5)).to.equal(nil)
			expect(IndexMilestones.claim(index, claims, THIRTY, nil)).to.equal(nil)
			expect(next(claims)).to.equal(nil)
		end)

		it(
			"counts only the group's own washed cats, never a Resident stamp or a special cat",
			function()
				local index: { [string]: IndexRules.Entry } = {}
				for _, name in THIRTY.Legendary do
					index[name] = { washed = false, resident = true }
				end
				for _, name in CatRules.SPECIAL_CATS do
					index[name] = { washed = true, resident = false }
				end
				local claims: { [string]: boolean } = {}
				expect(IndexMilestones.claim(index, claims, THIRTY, "Legendary.half")).to.equal(nil)
				expect(IndexMilestones.claim(index, claims, THIRTY, "Index.third")).to.equal(nil)
				local have, of = IndexMilestones.have(index, THIRTY, IndexMilestones.WHOLE)
				expect(have).to.equal(0)
				expect(of).to.equal(30)
			end
		)

		it("pays every milestone of a full Index, each once", function()
			local index =
				washed(THIRTY, { Common = 9, Uncommon = 7, Rare = 6, Epic = 5, Legendary = 3 })
			local claims: { [string]: boolean } = {}
			local coins, crates = 0, 0
			for _, milestone in IndexMilestones.list(THIRTY) do
				local reward =
					IndexMilestones.claim(index, claims, THIRTY, milestone.key) :: IndexMilestones.Reward
				expect(reward).to.be.ok()
				coins += reward.coins or 0
				crates += reward.crates or 0
			end
			expect(coins).to.equal(300 + 600 + 1500 + 1000 + 2000 + 5000)
			expect(crates).to.equal(3)
			for _, milestone in IndexMilestones.list(THIRTY) do
				expect(IndexMilestones.claim(index, claims, THIRTY, milestone.key)).to.equal(nil)
			end
		end)
	end)

	describe("IndexMilestones.bonuses", function()
		it("adds up to Design's totals for a full Index", function()
			local claims: { [string]: boolean } = {}
			for _, milestone in IndexMilestones.list(THIRTY) do
				claims[milestone.key] = true
			end
			local bonuses = IndexMilestones.bonuses(claims)
			expect(near(bonuses.tips, 0.1)).to.equal(true)
			expect(near(bonuses.rarer, 0.08)).to.equal(true)
			expect(near(bonuses.patience, 0.05)).to.equal(true)
			expect(near(bonuses.speed, 0.05)).to.equal(true)
			expect(near(bonuses.helperSpeed, 0.05)).to.equal(true)
		end)

		it("keeps a claimed bonus when new cats push the count back under it", function()
			local small = rosterOf({ Common = 2 })
			local index = washed(small, { Common = 2 })
			local claims: { [string]: boolean } = {}
			expect(IndexMilestones.claim(index, claims, small, "Common.all")).to.be.ok()
			-- the game grows: the tab is no longer complete, the bonus stays and is not paid twice
			local grown = rosterOf({ Common = 6 })
			expect(near(IndexMilestones.bonuses(claims).patience, 0.05)).to.equal(true)
			local full = washed(grown, { Common = 6 })
			expect(IndexMilestones.claim(full, claims, grown, "Common.all")).to.equal(nil)
		end)

		it("shares the pets' caps", function()
			local claims = { ["Rare.all"] = true, ["Index.all"] = true } -- +8% rare cats
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = "Blaze", star = 2, slot = "player" }, -- +15% rare cats
			}
			local total = PerkRules.total(pets, { "player" }, IndexMilestones.bonuses(claims))
			expect(total.rarer).to.equal(PerkRules.CAPS.rarer) -- 0.23 capped at 0.2
		end)
	end)

	describe("IndexMilestones and the save", function()
		it("reads only real claims out of a damaged save", function()
			local claims = IndexMilestones.clean({
				["Common.half"] = true,
				["Common.all"] = false,
				["Rocket.half"] = true,
				["Index.all"] = "yes",
				[4] = true,
			})
			expect(claims["Common.half"]).to.equal(true)
			local count = 0
			for _ in claims do
				count += 1
			end
			expect(count).to.equal(1)
			expect(next(IndexMilestones.clean(nil))).to.equal(nil)
			expect(IndexMilestones.isStranger("Mythic.all", true)).to.equal(true)
			expect(IndexMilestones.isStranger("Common.half", true)).to.equal(false)
			expect(IndexMilestones.isStranger("Mythic.all", false)).to.equal(false)
		end)

		it("is a field a new save has empty and an old save gains on load", function()
			local fresh = SaveSchema.template(0) :: any
			expect(type(fresh.indexClaims)).to.equal("table")
			expect(next(fresh.indexClaims)).to.equal(nil)
			local old = SaveSchema.migrate(
				{ version = SaveSchema.VERSION, indexBonusPaid = true, coins = 100 },
				0
			) :: any
			expect(type(old.indexClaims)).to.equal("table")
			expect(old.indexBonusPaid).to.equal(true) -- the old 100 stays paid, and every milestone is still open
			expect(old.coins).to.equal(100)
			local held = SaveSchema.migrate(
				{ version = SaveSchema.VERSION, indexClaims = { ["Common.half"] = true } },
				0
			) :: any
			expect(held.indexClaims["Common.half"]).to.equal(true)
		end)
	end)

	describe("IndexMilestones words and rows", function()
		it("writes each reward in plain words", function()
			local all = byKey(THIRTY)
			local function say(key: string): string
				return IndexMilestones.rewardText(all[key].reward, "Cute crate")
			end
			expect(say("Common.half")).to.equal("300 coins")
			expect(say("Rare.half")).to.equal("a Cute crate")
			expect(say("Common.all")).to.equal("+5% patience")
			expect(say("Uncommon.all")).to.equal("+5% faster wash")
			expect(say("Rare.all")).to.equal("+3% rare cats")
			expect(say("Epic.all")).to.equal("+5% faster helpers")
			expect(say("Legendary.all")).to.equal("+5% tips")
			expect(say("Index.twoThirds")).to.equal("a Cute crate and 2,000 coins")
			expect(say("Index.all")).to.equal("+5% rare cats and 5,000 coins")
		end)

		it("draws where the player stands and names the next whole Index step", function()
			local index = washed(THIRTY, { Common = 9, Uncommon = 2 })
			local claims = { ["Common.half"] = true, ["Index.third"] = true }
			local rows = IndexMilestones.rows(index, claims, THIRTY, "Cute crate")
			expect(#rows).to.equal(14)
			local by: { [string]: IndexMilestones.Row } = {}
			for _, row in rows do
				by[row.key] = row
			end
			expect(by["Common.half"].claimed).to.equal(true)
			expect(by["Common.all"].reached).to.equal(true)
			expect(by["Common.all"].claimed).to.equal(false)
			expect(by["Common.all"].permanent).to.equal(true)
			expect(by["Uncommon.half"].have).to.equal(2)
			expect(by["Uncommon.half"].reached).to.equal(false)
			expect(by["Index.third"].have).to.equal(11)
			local nextRow = IndexMilestones.nextTotal(rows) :: IndexMilestones.Row
			expect(nextRow.key).to.equal("Index.twoThirds")
			expect(nextRow.need).to.equal(20)
		end)

		it(
			"gives one banner a group: the next step, Claim when reached, and it stays when all are claimed",
			function()
				local index = washed(THIRTY, { Common = 9, Uncommon = 2 })
				local rows =
					IndexMilestones.rows(index, { ["Common.half"] = true }, THIRTY, "Cute crate")
				local common = IndexMilestones.banner(rows, "Common") :: IndexMilestones.Banner
				expect((common.row :: IndexMilestones.Row).key).to.equal("Common.all")
				expect(common.have).to.equal(9)
				expect(common.need).to.equal(9)
				expect(common.ready).to.equal(true)
				expect(common.complete).to.equal(false)
				local uncommon = IndexMilestones.banner(rows, "Uncommon") :: IndexMilestones.Banner
				expect((uncommon.row :: IndexMilestones.Row).key).to.equal("Uncommon.half")
				expect(uncommon.have).to.equal(2)
				expect(uncommon.ready).to.equal(false)
				local done = IndexMilestones.rows(
					index,
					{ ["Common.half"] = true, ["Common.all"] = true },
					THIRTY,
					"Cute crate"
				)
				local finished = IndexMilestones.banner(done, "Common") :: IndexMilestones.Banner
				expect(finished.complete).to.equal(true)
				expect(finished.row).to.equal(nil)
				expect(finished.have).to.equal(9)
				expect(finished.need).to.equal(9)
				expect(IndexMilestones.banner(rows, "Nothing")).to.equal(nil)
			end
		)

		it("lists the claimed bonuses one a line", function()
			local lines = IndexMilestones.bonusLines({
				["Legendary.all"] = true,
				["Index.most"] = true,
				["Rare.all"] = true,
				["Common.half"] = true,
			})
			expect(#lines).to.equal(2)
			expect(lines[1]).to.equal("+10% tips")
			expect(lines[2]).to.equal("+3% rare cats")
			expect(#IndexMilestones.bonusLines({})).to.equal(0)
		end)
	end)

	-- Switch indexSpecial (issue 1743): the Special page's own steps and bigger coin steps.
	describe("IndexMilestones with indexSpecial", function()
		local function special(count: number): { [string]: IndexRules.Entry }
			local index: { [string]: IndexRules.Entry } = {}
			for at = 1, count do
				index[CatRules.SPECIAL_CATS[at]] = { washed = true, resident = false }
			end
			return index
		end
		local function keyed(on: boolean): { [string]: IndexMilestones.Milestone }
			local out: { [string]: IndexMilestones.Milestone } = {}
			for _, milestone in IndexMilestones.list(THIRTY, on) do
				out[milestone.key] = milestone
			end
			return out
		end
		local total = #CatRules.SPECIAL_CATS
		local half = math.ceil(total / 2)

		it("is a switch, off by default, that also needs special visitors", function()
			expect(table.find(LiveFlags.KEYS, IndexMilestones.SPECIAL_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[IndexMilestones.SPECIAL_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, IndexMilestones.VISITORS_FLAG)).to.be.ok()
			expect(IndexMilestones.specialOn()).to.equal(false)
			expect(IndexMilestones.specialOn(true)).to.equal(true)
		end)

		it("gives the Special page a half step and an all step, with no bonus for good", function()
			local all = keyed(true)
			expect(#IndexMilestones.list(THIRTY, true)).to.equal(16)
			expect(all["Special.half"].need).to.equal(half)
			expect(all["Special.half"].of).to.equal(total)
			expect(all["Special.half"].reward.coins).to.equal(2000)
			expect(all["Special.half"].reward.crates).to.equal(1)
			expect(all["Special.half"].reward.perk).to.equal(nil)
			expect(all["Special.all"].need).to.equal(total)
			expect(all["Special.all"].reward.coins).to.equal(10000)
			expect(all["Special.all"].reward.crates).to.equal(2)
			expect(all["Special.all"].reward.perk).to.equal(nil)
		end)

		it("has no Special step with the switch off, and the old coins", function()
			local all = keyed(false)
			expect(all["Special.half"]).to.equal(nil)
			expect(all["Special.all"]).to.equal(nil)
			expect(#IndexMilestones.list(THIRTY, false)).to.equal(14)
			expect(all["Common.half"].reward.coins).to.equal(300)
			expect(all["Index.all"].reward.coins).to.equal(5000)
		end)

		it("pays more on the coin steps and leaves the permanent bonuses alone", function()
			local all = keyed(true)
			expect(all["Common.half"].reward.coins).to.equal(500)
			expect(all["Uncommon.half"].reward.coins).to.equal(1000)
			expect(all["Epic.half"].reward.coins).to.equal(3000)
			expect(all["Index.third"].reward.coins).to.equal(2000)
			expect(all["Index.twoThirds"].reward.coins).to.equal(4000)
			expect(all["Index.twoThirds"].reward.crates).to.equal(1)
			expect(all["Index.all"].reward.coins).to.equal(10000)
			expect(all["Index.all"].reward.perk).to.equal("rarer")
			expect(all["Rare.half"].reward.crates).to.equal(1)
			expect(all["Rare.half"].reward.coins).to.equal(nil)
			local off = keyed(false)
			for _, key in { "Common.all", "Uncommon.all", "Rare.all", "Epic.all", "Legendary.all" } do
				expect(all[key].reward).to.equal(off[key].reward)
			end
			expect(all["Index.most"].reward).to.equal(off["Index.most"].reward)
			-- no step pays less with the switch on
			for key, milestone in off do
				expect((all[key].reward.coins or 0) >= (milestone.reward.coins or 0)).to.equal(true)
			end
		end)

		it("pays a Special step once, on the special cats washed", function()
			local claims: { [string]: boolean } = {}
			local short = special(half - 1)
			expect(IndexMilestones.claim(short, claims, THIRTY, "Special.half", true)).to.equal(nil)
			local index = special(half)
			local reward = IndexMilestones.claim(index, claims, THIRTY, "Special.half", true)
			expect((reward :: IndexMilestones.Reward).coins).to.equal(2000)
			expect((reward :: IndexMilestones.Reward).crates).to.equal(1)
			expect(claims["Special.half"]).to.equal(true)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Special.half", true)).to.equal(nil)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Special.all", true)).to.equal(nil)
			local all = special(total)
			local last = IndexMilestones.claim(all, claims, THIRTY, "Special.all", true)
			expect((last :: IndexMilestones.Reward).coins).to.equal(10000)
			expect(IndexMilestones.claim(all, claims, THIRTY, "Special.all", true)).to.equal(nil)
		end)

		it("refuses a Special step with the switch off, and keeps its claim", function()
			local claims: { [string]: boolean } = {}
			local all = special(total)
			expect(IndexMilestones.claim(all, claims, THIRTY, "Special.half", false)).to.equal(nil)
			expect(claims["Special.half"]).to.equal(nil)
			-- a claim made with the switch on is still a key with it off: clean keeps it and no save check drops it
			expect(IndexMilestones.isKey("Special.half")).to.equal(true)
			expect(IndexMilestones.isKey("Special.all")).to.equal(true)
			local kept = IndexMilestones.clean({ ["Special.half"] = true, ["Common.half"] = true })
			expect(kept["Special.half"]).to.equal(true)
			expect(IndexMilestones.isStranger("Special.half", true)).to.equal(false)
			-- and it gives no bonus for good
			expect(#IndexMilestones.bonusLines({ ["Special.half"] = true, ["Special.all"] = true })).to.equal(
				0
			)
		end)

		it("never pays a step twice across a flip", function()
			local index = washed(THIRTY, { Common = 5 })
			local claims: { [string]: boolean } = {}
			local first = IndexMilestones.claim(index, claims, THIRTY, "Common.half", false)
			expect((first :: IndexMilestones.Reward).coins).to.equal(300)
			expect(IndexMilestones.claim(index, claims, THIRTY, "Common.half", true)).to.equal(nil)
			local later = IndexMilestones.claim(
				washed(THIRTY, { Common = 9, Uncommon = 1 }),
				claims,
				THIRTY,
				"Index.third",
				true
			)
			expect((later :: IndexMilestones.Reward).coins).to.equal(2000)
		end)

		it("shows the Special page's rows and banner", function()
			local rows = IndexMilestones.rows(special(half), {}, THIRTY, "Cute crate", true)
			local banner = IndexMilestones.banner(rows, "Special") :: IndexMilestones.Banner
			expect((banner.row :: IndexMilestones.Row).key).to.equal("Special.half")
			expect(banner.have).to.equal(half)
			expect(banner.need).to.equal(half)
			expect(banner.ready).to.equal(true)
			expect((banner.row :: IndexMilestones.Row).text).to.equal(
				"a Cute crate and 2,000 coins"
			)
			expect((banner.row :: IndexMilestones.Row).permanent).to.equal(false)
			local off = IndexMilestones.rows(special(half), {}, THIRTY, "Cute crate", false)
			expect(IndexMilestones.banner(off, "Special")).to.equal(nil)
		end)
	end)
end
