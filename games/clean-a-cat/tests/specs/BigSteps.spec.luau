--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

return function()
	local FLAG = "bigSteps"
	local TENTH = 0.1 - 1e-9

	local function allOn(_flag: string): boolean
		return true
	end
	local function allButBig(flag: string): boolean
		return flag ~= FLAG
	end
	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end
	-- every "12%" in `text`, as numbers
	local function percents(text: string): { number }
		local out: { number } = {}
		for found in string.gmatch(text, "(%d+%.?%d*)%%") do
			table.insert(out, tonumber(found) :: number)
		end
		return out
	end

	describe("bigSteps (issue 1594)", function()
		it("is one switch, off by default, with the same name in every module", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FLAG) ~= nil).to.equal(true)
			expect(CatalogueRules.BIG_FLAG).to.equal(FLAG)
			expect(CrateRules.BIG_FLAG).to.equal(FLAG)
			expect(WorkerRules.BIG_FLAG).to.equal(FLAG)
			expect(CrateRules.bigOn()).to.equal(false)
			expect(WorkerRules.bigOn()).to.equal(false)
		end)

		it("gives every build a bonus of a tenth or more, and words that say the same", function()
			for id in CatalogueRules.PERKS do
				local perk = CatalogueRules.perk(id, true) :: CatalogueRules.Perk
				for _, key in { "tips", "patience", "rarer", "speed", "wetTips", "rarePay" } do
					local share = (perk :: any)[key]
					if share ~= nil then
						expect(share >= TENTH).to.equal(true)
					end
				end
				for _, percent in percents(perk.say) do
					expect(percent >= 10).to.equal(true)
				end
			end
			expect((CatalogueRules.perk("Counter4", true) :: CatalogueRules.Perk).tips).to.equal(
				0.4
			)
			expect((CatalogueRules.perk("Counter4", false) :: CatalogueRules.Perk).tips).to.equal(
				0.08
			)
			-- (issue 1715) no build only looks nice with bigSteps on
			expect((CatalogueRules.perk("RugSet", true) :: CatalogueRules.Perk).say).to.equal(
				"Heart bars last 10% longer"
			)
			-- (issue 2311) but the Rooftop Sun Deck: its only bonus was the tip jar's, and with the jar gone it is decor
			-- on Derek's call (2026-12-08) until he picks its new price
			for id in CatalogueRules.PERKS do
				local say = (CatalogueRules.perk(id, true) :: CatalogueRules.Perk).say
				if id ~= "SunDeck" then
					expect(string.find(say, "Looks nice", 1, true)).to.equal(nil)
				end
			end
			-- every BIG_PERKS id is a real build
			for id in CatalogueRules.BIG_PERKS do
				expect(CatalogueRules.PERKS[id] ~= nil).to.equal(true)
				expect(BuildRules.ITEMS[id] ~= nil).to.equal(true)
			end
		end)

		it("keeps the caps above every build together, so no buy is swallowed", function()
			local all: { [string]: boolean } = {}
			for id in CatalogueRules.PERKS do
				all[id] = true
			end
			local function shown(_id: string): boolean
				return true
			end
			-- uncapped sums of what counts (the best tier of each group), on a wet cat
			local tips, patience, rarer, wet, top = 0, 0, 0, 0, 0
			for _, id in CatalogueRules.counted(all, shown) do
				local perk = CatalogueRules.perk(id, true) :: CatalogueRules.Perk
				if perk.onTop then
					top += perk.tips or 0
				else
					tips += perk.tips or 0
				end
				wet += perk.wetTips or 0
				patience += perk.patience or 0
				rarer += perk.rarer or 0
			end
			expect(tips <= CatalogueRules.BIG_TIPS_CAP + 1e-9).to.equal(true)
			expect(patience <= CatalogueRules.BIG_PATIENCE_CAP + 1e-9).to.equal(true)
			expect(rarer <= CatalogueRules.BIG_RARER_CAP + 1e-9).to.equal(true)
			local gotTips, gotPatience = CatalogueRules.perks(all, shown, { wet = true }, true)
			-- the Towel Rack's tips on a wet cat come on top of the cap, so it is never swallowed either
			expect(wet > 0).to.equal(true)
			-- and so do the waiting seats' tips (onTop): the best seat's 20%
			expect(near(top, 0.2)).to.equal(true)
			expect(near(gotTips, tips + wet + top)).to.equal(true)
			local dryTips = CatalogueRules.perks(all, shown, { wet = false }, true)
			expect(near(dryTips, tips + top)).to.equal(true)
			expect(near(gotPatience, patience)).to.equal(true)
			expect(near(CatalogueRules.rarer(all, shown, true), 0.3)).to.equal(true)
			expect(near(CatalogueRules.speed(all, shown, true), CatalogueRules.SPEED_CAP)).to.equal(
				true
			)
			-- and with the switch off the old numbers and caps
			local oldTips, oldPatience = CatalogueRules.perks(all, shown, { wet = true }, false)
			expect(near(oldTips, CatalogueRules.TIPS_CAP)).to.equal(true)
			expect(near(oldPatience, CatalogueRules.PATIENCE_CAP)).to.equal(true)
			expect(near(CatalogueRules.rarer(all, shown, false), 0.15)).to.equal(true)
		end)

		it("reads the builds through the switch, prices too", function()
			local built = { Counter2 = true, SpaSign1 = true, Rinser1 = true }
			local bigTips = BuildRules.cataloguePerks(built, allOn)
			local oldTips = BuildRules.cataloguePerks(built, allButBig)
			expect(near(bigTips, 0.2)).to.equal(true)
			expect(near(oldTips, 0.04)).to.equal(true)
			expect(near(BuildRules.catalogueRarer(built, allOn), 0.1)).to.equal(true)
			expect(near(BuildRules.catalogueRarer(built, allButBig), 0.05)).to.equal(true)
			expect(near(BuildRules.catalogueSpeed(built, allOn), 0.1)).to.equal(true)
			expect(near(BuildRules.catalogueSpeed(built, allButBig), 0.05)).to.equal(true)
			local prices: { [string]: { number } } = {
				Counter1 = { 600, 300 },
				Counter4 = { 40000, 20000 },
				PottedPlants = { 400, 150 },
				Chandelier = { 15000, 7500 },
				FishTank = { 1600, 800 },
				SpaSign3 = { 22000, 15000 },
				Rinser1 = { 300, 200 },
				Rinser4 = { 12000, 9000 },
				RugSet = { 400, 400 },
				FrontGarden = { 2500, 2500 },
			}
			for id, pair in prices do
				local big = BuildRules.item(id, allOn) :: BuildRules.Item
				local old = BuildRules.item(id, allButBig) :: BuildRules.Item
				expect(big.price).to.equal(pair[1])
				expect(old.price).to.equal(pair[2])
				-- only the price changes: the same build, time, slot and order
				expect(big.seconds).to.equal(old.seconds)
				expect(big.name).to.equal(old.name)
				expect(big.requires).to.equal(old.requires)
				expect(big.flag).to.equal(old.flag)
			end
		end)

		it("writes the bigger words and price on the Build window's rows", function()
			-- every switch but counterSteps, which puts the counter's places in front of these words
			local rows = BuildViewRules.builds({}, {}, 0, function(flag: string): boolean
				return flag ~= BuildRules.COUNTER_STEPS_FLAG
			end)
			local found = false
			for _, row in rows do
				if row.id == "Counter1" then
					found = true
					expect(row.price).to.equal(600)
					expect(string.find(row.say, "+10% tips", 1, true) ~= nil).to.equal(true)
					expect(BuildViewRules.doesOf(row)).to.equal("+10% tips")
					-- the rest has the words taken out exactly once
					expect(
						string.find(
							BuildViewRules.restOf(row, BuildViewRules.doesOf(row)),
							"tips",
							1,
							true
						)
					).to.equal(nil)
				end
			end
			expect(found).to.equal(true)
			local function small(flag: string): boolean
				return flag ~= FLAG and flag ~= BuildRules.COUNTER_STEPS_FLAG
			end
			for _, row in BuildViewRules.builds({}, {}, 0, small) do
				if row.id == "Counter1" then
					expect(row.price).to.equal(300)
					expect(BuildViewRules.doesOf(row)).to.equal("+2% tips")
				end
			end
		end)

		it("gives every pet tips and perks of a tenth or more", function()
			local boosts: { [string]: number } =
				{ Common = 0.1, Uncommon = 0.15, Rare = 0.2, Epic = 0.3, Legendary = 0.4 }
			for rarity, boost in boosts do
				expect(CrateRules.boostFor(rarity, true)).to.equal(boost)
				expect(CrateRules.boostFor(rarity, false)).to.equal(CrateRules.BOOST[rarity])
			end
			for kind in PerkRules.PETS do
				expect(PerkRules.BIG_PETS[kind] ~= nil).to.equal(true)
				local perks = PerkRules.ofPet(kind, 1, true) :: any
				expect(perks.tips >= TENTH).to.equal(true)
				for _, perk in PerkRules.EXTRA do
					expect(perks[perk] == 0 or perks[perk] >= TENTH).to.equal(true)
				end
				for _, line in PerkRules.lines(kind, 1, true) do
					for _, percent in percents(line) do
						expect(percent >= 10).to.equal(true)
					end
				end
				-- nobody's pet gives less than before
				local old = PerkRules.ofPet(kind, 1, false) :: any
				expect(perks.tips >= old.tips).to.equal(true)
				for _, perk in PerkRules.EXTRA do
					expect(perks[perk] >= old[perk]).to.equal(true)
				end
			end
			for kind in PerkRules.BIG_PETS do
				expect(PerkRules.PETS[kind] ~= nil).to.equal(true)
			end
			-- a star still multiplies: a two star Blaze
			local blaze = PerkRules.ofPet("Blaze", 2, true)
			expect(near(blaze.rarer, 0.15 * 1.5)).to.equal(true)
			expect(near(blaze.tips, 0.4 * 1.5)).to.equal(true)
		end)

		it("holds pets and the Index together at the new caps", function()
			expect(PerkRules.cap("rarer", true)).to.equal(0.3)
			expect(PerkRules.cap("patience", true)).to.equal(0.35)
			expect(PerkRules.cap("speed", true)).to.equal(0.25)
			expect(PerkRules.cap("helperSpeed", true)).to.equal(0.2)
			expect(PerkRules.cap("rarer", false)).to.equal(0.2)
			local pets: { CrateRules.Pet } = {
				{ kind = "Blaze", star = 3, slot = CrateRules.PLAYER_SLOT } :: any,
				{ kind = "Nebula", star = 3, slot = CrateRules.PLAYER_SLOT } :: any,
			}
			local more = PerkRules.none()
			more.speed = 0.4
			local total = PerkRules.total(pets, { CrateRules.PLAYER_SLOT }, more, true)
			expect(total.rarer).to.equal(0.3)
			expect(total.patience).to.equal(0.3) -- 0.15 at three stars, under its cap
			expect(total.speed).to.equal(0.25)
			expect(total.helperSpeed).to.equal(0.2)
			expect(PerkRules.hand(0.4, true)).to.equal(1.25)
			expect(PerkRules.hand(0.4, false)).to.equal(1.2)
			expect(near(PerkRules.helperSeconds(60, 0.5, true), 50)).to.equal(true)
			-- the Sign's cap and this cap together are what a roll may be given
			expect(
				CatalogueRules.BIG_RARER_CAP + PerkRules.cap("rarer", true)
					<= CatRules.RARER_MOST + 1e-9
			).to.equal(true)
			expect(near(CatRules.cleanRarer(0.6), 0.6)).to.equal(true)
			expect(near(CatRules.cleanRarer(0.9), CatRules.RARER_MOST)).to.equal(true)
			-- and a roll at the most still adds up
			local chances = CatRules.chancesAt(3, CatRules.RARER_MOST, nil)
			local sum = 0
			for _, rarity in CatRules.RARITIES do
				expect(chances[rarity] >= 0).to.equal(true)
				sum += chances[rarity]
			end
			expect(math.abs(sum - 100) < 1e-6).to.equal(true)
			expect(CrateRules.petCap(true)).to.equal(0.5)
			expect(CrateRules.petCap(false)).to.equal(0.3)
		end)

		it("makes every permanent Index bonus a ten", function()
			local claims: { [string]: boolean } = {}
			for rarity, steps in IndexMilestones.TABS do
				for _, one in steps do
					claims[`{rarity}.{one.step}`] = true
					if one.reward.perk then
						expect(IndexMilestones.shareOf(one.reward, true)).to.equal(0.1)
					else
						expect(IndexMilestones.shareOf(one.reward, true)).to.equal(nil)
					end
				end
			end
			for _, one in IndexMilestones.TOTAL do
				claims[`{IndexMilestones.WHOLE}.{one.step}`] = true
			end
			-- index.fullTotals: +20% tips, +20% rare cats, +10% patience, faster wash and faster helpers
			local big = IndexMilestones.bonuses(claims, true)
			expect(near(big.tips, 0.2)).to.equal(true)
			expect(near(big.rarer, 0.2)).to.equal(true)
			expect(near(big.patience, 0.1)).to.equal(true)
			expect(near(big.speed, 0.1)).to.equal(true)
			expect(near(big.helperSpeed, 0.1)).to.equal(true)
			local old = IndexMilestones.bonuses(claims, false)
			expect(near(old.tips, 0.1)).to.equal(true)
			expect(near(old.rarer, 0.08)).to.equal(true)
			for _, line in IndexMilestones.bonusLines(claims, true) do
				for _, percent in percents(line) do
					expect(percent >= 10).to.equal(true)
				end
			end
			expect(
				IndexMilestones.rewardText(IndexMilestones.TABS.Rare[2].reward, "Cute crate", true)
			).to.equal("+10% rare cats")
			expect(
				IndexMilestones.rewardText(IndexMilestones.TABS.Rare[2].reward, "Cute crate", false)
			).to.equal("+3% rare cats")
		end)

		it("gives helpers three bigger levels, with the same top speed and share", function()
			expect(WorkerRules.maxLevel(true)).to.equal(4)
			expect(WorkerRules.maxLevel(false)).to.equal(5)
			expect(WorkerRules.faster(1, true)).to.equal(0)
			expect(WorkerRules.faster(2, true)).to.equal(0.1)
			expect(WorkerRules.faster(3, true)).to.equal(0.15)
			expect(WorkerRules.faster(4, true)).to.equal(0.2)
			-- the top is the old top: speed, time and share of the coins
			expect(near(WorkerRules.faster(4, true), WorkerRules.faster(5, false))).to.equal(true)
			expect(near(WorkerRules.share(4, true), WorkerRules.share(5, false))).to.equal(true)
			for dirt = 1, 4 do
				expect(
					near(
						WorkerRules.washSeconds(dirt, 4, true),
						WorkerRules.washSeconds(dirt, 5, false)
					)
				).to.equal(true)
			end
			expect(WorkerRules.pay("Muffin", 2, 4, true)).to.equal(
				WorkerRules.pay("Muffin", 2, 5, false)
			)
			-- a helper a save has at level 5 is a top level helper and loses nothing
			expect(WorkerRules.levelNow(5, true)).to.equal(4)
			expect(WorkerRules.levelNow(5, false)).to.equal(5)
			expect(near(WorkerRules.faster(5, true), 0.2)).to.equal(true)
			expect(near(WorkerRules.share(5, true), WorkerRules.share(5, false))).to.equal(true)
			expect(WorkerRules.levelCost({ level = 5 }, true)).to.equal(nil)
			expect(WorkerRules.levelCost({ level = 4 }, true)).to.equal(nil)
			expect(WorkerRules.levelCost({ level = 1 }, true)).to.equal(300)
			expect(WorkerRules.levelCost({ level = 2 }, true)).to.equal(900)
			expect(WorkerRules.levelCost({ level = 3 }, true)).to.equal(2500)
			expect(WorkerRules.levelCost({ level = 4 }, false)).to.equal(3000)
			-- no level is ever slower or paid less than the one before
			for level = 2, 4 do
				expect(WorkerRules.faster(level, true) > WorkerRules.faster(level - 1, true)).to.equal(
					true
				)
				expect(WorkerRules.share(level, true) > WorkerRules.share(level - 1, true)).to.equal(
					true
				)
			end
		end)

		it("shows a helper's level, cost and stats as the switch makes them", function()
			local function reader(values: { [string]: unknown }): (name: string) -> unknown
				return function(name: string): unknown
					return values[name]
				end
			end
			local attributes = reader({ WorkerLevel_Jo = 5, WorkerLevel_Sam = 2 })
			-- helperTen off: with it on bigSteps is not used for helpers (WorkerRules.spec has that)
			local function bigNotTen(flag: string): boolean
				return flag ~= WorkerRules.TEN_FLAG
			end
			local rows = HelperViewRules.rows(attributes, {}, bigNotTen)
			expect(rows[1].level).to.equal(4)
			expect(rows[1].nextCost).to.equal(nil)
			expect(HelperViewRules.say(rows[1], true)).to.equal("Level 4, the top")
			expect(rows[2].level).to.equal(2)
			expect(rows[2].nextCost).to.equal(900)
			local faster, share = HelperViewRules.stats(4, true)
			expect(faster).to.equal(20)
			expect(share).to.equal(37)
			local second = select(1, HelperViewRules.stats(2, true))
			expect(second).to.equal(10)
			-- and with the switch off, as before
			rows = HelperViewRules.rows(attributes, {}, function(flag: string): boolean
				return allButBig(flag) and bigNotTen(flag)
			end)
			expect(rows[1].level).to.equal(5)
			expect(HelperViewRules.say(rows[1], false)).to.equal("Level 5, the top")
			expect(rows[2].nextCost).to.equal(WorkerRules.LEVEL_COST[3])
			local oldFaster = select(1, HelperViewRules.stats(2, false))
			expect(oldFaster).to.equal(5)
		end)
	end)
end
