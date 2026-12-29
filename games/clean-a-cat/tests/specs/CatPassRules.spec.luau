--!strict
return function()
	local CatPassRules = require(game:GetService("ReplicatedStorage").Shared.CatPassRules)
	local CrateRules = require(game:GetService("ReplicatedStorage").Shared.CrateRules)
	local FinishRules = require(game:GetService("ReplicatedStorage").Shared.FinishRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local SupplyRules = require(game:GetService("ReplicatedStorage").Shared.SupplyRules)

	local SEASON = CatPassRules.SEASONS[1]
	local NOW = SEASON.startsAt + 3600

	local function fresh(): CatPassRules.Pass
		local pass = CatPassRules.clean(nil)
		CatPassRules.roll(pass, NOW)
		return pass
	end

	describe("CatPassRules seasons", function()
		it("has seasons in order that never overlap, each four weeks or longer", function()
			local last = 0
			for index, season in CatPassRules.SEASONS do
				expect(season.number).to.equal(index)
				expect(season.startsAt >= last).to.equal(true)
				expect(season.endsAt - season.startsAt >= 28 * 86400).to.equal(true)
				last = season.endsAt
			end
		end)

		it("finds the season running, and none before or after", function()
			expect(CatPassRules.seasonAt(SEASON.startsAt - 1)).to.equal(nil)
			expect(CatPassRules.seasonAt(SEASON.startsAt)).to.equal(SEASON)
			expect(CatPassRules.seasonAt(SEASON.endsAt - 1)).to.equal(SEASON)
			local after = CatPassRules.seasonAt(SEASON.endsAt)
			expect(after == nil or after.number == 2).to.equal(true)
			local last = CatPassRules.SEASONS[#CatPassRules.SEASONS]
			expect(CatPassRules.seasonAt(last.endsAt)).to.equal(nil)
		end)

		it("says how long until a season starts or ends", function()
			expect(CatPassRules.untilChange(SEASON.startsAt - 5)).to.equal(5)
			expect(CatPassRules.untilChange(SEASON.endsAt - 1)).to.equal(1)
			local seasons = CatPassRules.SEASONS
			expect(CatPassRules.untilChange(seasons[#seasons].endsAt)).to.equal(nil)
		end)

		it("counts the days left as a plain number, the last day as 1", function()
			expect(CatPassRules.daysLeft(SEASON, SEASON.endsAt - 1)).to.equal(1)
			expect(CatPassRules.daysLeft(SEASON, SEASON.endsAt - 86400)).to.equal(1)
			expect(CatPassRules.daysLeft(SEASON, SEASON.endsAt - 86401)).to.equal(2)
			expect(CatPassRules.daysLeft(SEASON, SEASON.endsAt + 5)).to.equal(0)
		end)

		it("has a pet that is a pet, and a product of its own, for every season", function()
			local products: { [string]: boolean } = {}
			for _, season in CatPassRules.SEASONS do
				expect(CrateRules.rarityOf(season.pet)).to.equal("Epic")
				expect(products[season.product]).to.equal(nil)
				products[season.product] = true
			end
		end)

		-- (issue 4769) an owner of a look who got it again would get nothing for that level
		it("gives every look and pet in one season only", function()
			local seen: { [string]: number } = {}
			for _, season in CatPassRules.SEASONS do
				for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
					for _, reward in CatPassRules.rewards(season, track, false, false) do
						local item = reward.item
						if item and (CatPassRules.KEPT[reward.kind] or reward.kind == "pet") then
							expect(seen[item] == nil or seen[item] == season.number).to.equal(true)
							seen[item] = season.number
							expect(CatPassRules.seasonOf(item)).to.equal(season)
						end
					end
				end
			end
			expect(CatPassRules.seasonOf("SantaHat")).to.equal(nil)
		end)

		it("lists a season's looks only while that season runs, and any other always", function()
			for _, season in CatPassRules.SEASONS do
				for _, item in { season.free[1].item, season.paid[5].item, season.pet } do
					expect(CatPassRules.listed(item, season.startsAt - 1)).to.equal(
						season.number == 1
					)
					expect(CatPassRules.listed(item, season.startsAt)).to.equal(true)
					expect(CatPassRules.listed(item, season.endsAt - 1)).to.equal(true)
					expect(CatPassRules.listed(item, season.endsAt)).to.equal(false)
				end
			end
			expect(CatPassRules.listed("SantaHat", 0)).to.equal(true)
		end)

		it("reads the seasons on the server's clock", function()
			expect(math.abs(CatPassRules.now() - os.time()) < 86400).to.equal(true)
			expect(CatPassRules.now() % 1).to.equal(0)
		end)
	end)

	describe("CatPassRules rewards", function()
		it("has a reward with words and a picture on every level of both tracks", function()
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				local rewards = CatPassRules.rewards(SEASON, track)
				for level = 1, CatPassRules.LEVELS do
					local reward = rewards[level]
					expect(reward).to.be.ok()
					expect(#reward.text > 0).to.equal(true)
					expect(#reward.icon > 0).to.equal(true)
				end
				expect(rewards[CatPassRules.LEVELS + 1]).to.equal(nil)
			end
		end)

		it("puts nothing random on the paid track", function()
			for _, reward in CatPassRules.rewards(SEASON, CatPassRules.PAID) do
				expect(reward.kind ~= "crate").to.equal(true)
				expect(reward.crate).to.equal(nil)
			end
		end)

		it("follows the spec's free track", function()
			local free = CatPassRules.rewards(SEASON, CatPassRules.FREE)
			expect(free[1].coins).to.equal(200)
			expect(free[28].coins).to.equal(5000)
			for _, level in { 1, 4, 7, 11, 13, 16, 19, 22, 25, 28 } do
				expect(free[level].kind).to.equal("coins")
			end
			for _, level in { 2, 8, 14, 20, 26 } do
				expect(free[level].kind).to.equal("supply")
				expect(free[level].count).to.equal(5)
			end
			for _, level in { 3, 9, 15, 21, 27 } do
				expect(free[level].crate).to.equal("normal")
			end
			for _, level in { 5, 17, 23 } do
				expect(free[level].kind).to.equal("credit")
			end
			for _, level in { 6, 18, 29 } do
				expect(free[level].kind).to.equal("outfit")
			end
			expect(free[10].kind).to.equal("theme")
			expect(free[12].crate).to.equal("good")
			expect(free[24].crate).to.equal("good")
			expect(free[30].kind).to.equal("pet")
			expect(free[30].item).to.equal(SEASON.pet)
		end)

		it("puts the paid track's best things early with passPaidEarly (issue 1983)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[CatPassRules.PAID_EARLY_FLAG]).to.equal(true)
			local paid = CatPassRules.rewards(SEASON, CatPassRules.PAID, true)
			expect(#paid).to.equal(CatPassRules.LEVELS)
			expect(paid[1].item).to.equal("FlowerCrown")
			for _, level in { 1, 8, 20 } do
				expect(paid[level].kind).to.equal("outfit")
			end
			for _, level in { 4, 15 } do
				expect(paid[level].kind).to.equal("theme")
			end
			for _, level in { 2, 6, 12, 22, 27 } do
				expect(paid[level].kind).to.equal("credit")
				expect(paid[level].count).to.equal(2)
			end
			expect(paid[30].kind).to.equal("pet")
			expect(paid[30].star).to.equal(2)
			expect((paid[30].also :: CatPassRules.Reward).kind).to.equal("frame")
			-- every other level is coins, 1,000 at level 3 rising to 10,000 at level 29, never falling
			expect(paid[3].coins).to.equal(1000)
			expect(paid[29].coins).to.equal(10000)
			local last = 0
			local coinLevels = 0
			for level = 1, CatPassRules.LEVELS do
				local reward = paid[level]
				expect(reward.kind == "crate").to.equal(false) -- nothing random
				if reward.kind == "coins" then
					coinLevels += 1
					local amount = reward.coins :: number
					expect(amount >= last).to.equal(true)
					expect(amount % 100).to.equal(0)
					last = amount
				end
			end
			expect(coinLevels).to.equal(19)
			-- the same things to own as the first order: three outfits, two themes and the pet
			local old = CatPassRules.rewards(SEASON, CatPassRules.PAID, false)
			local function things(track: { CatPassRules.Reward }): string
				local names: { string } = {}
				for _, reward in track do
					if
						reward.kind == "outfit"
						or reward.kind == "theme"
						or reward.kind == "pet"
					then
						table.insert(names, `{reward.kind}:{reward.item}`)
					end
				end
				table.sort(names)
				return table.concat(names, ",")
			end
			expect(things(paid)).to.equal(things(old))
			-- the free track is the same either way
			expect(CatPassRules.rewards(SEASON, CatPassRules.FREE, true)).to.equal(
				CatPassRules.rewards(SEASON, CatPassRules.FREE, false)
			)
		end)

		it("follows the spec's paid track", function()
			local paid = CatPassRules.rewards(SEASON, CatPassRules.PAID)
			for _, level in { 5, 15, 25 } do
				expect(paid[level].kind).to.equal("outfit")
			end
			for _, level in { 10, 20 } do
				expect(paid[level].kind).to.equal("theme")
			end
			for _, level in { 7, 17, 27 } do
				expect(paid[level].kind).to.equal("credit")
				expect(paid[level].count).to.equal(2)
			end
			expect(paid[30].kind).to.equal("pet")
			expect(paid[30].star).to.equal(2)
			expect((paid[30].also :: CatPassRules.Reward).kind).to.equal("frame")
			expect(paid[1].coins).to.equal(400)
			expect(paid[2].coins).to.equal(400) -- twice the coin level below it
			expect(paid[28].coins).to.equal(10000)
			expect(paid[29].coins).to.equal(10000)
		end)

		-- (switch noSkipRewards, issue 4736) every list a player can meet, free and paid, both orders, with the event and not
		it("holds no saved Finish now on any list with noSkipRewards on", function()
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				for _, early in { false, true } do
					for _, xmas in { false, true } do
						local old = CatPassRules.rewards(SEASON, track, early, xmas, false)
						local new = CatPassRules.rewards(SEASON, track, early, xmas, true)
						local changed = 0
						for level = 1, CatPassRules.LEVELS do
							local reward = new[level]
							expect(reward.kind == "credit").to.equal(false)
							expect(reward.also ~= nil and reward.also.kind == "credit").to.equal(
								false
							)
							expect(reward.instead ~= nil and reward.instead.kind == "credit").to.equal(
								false
							)
							if old[level].kind == "credit" then
								changed += 1
							else
								-- only the skips change
								expect(reward.kind).to.equal(old[level].kind)
								expect(reward.text).to.equal(old[level].text)
								expect(reward.coins).to.equal(old[level].coins)
							end
						end
						expect(changed).to.equal(
							if track == CatPassRules.PAID and early then 5 else 3
						)
					end
				end
			end
		end)

		it("gives paid levels nothing random and never less than the skips were worth", function()
			-- a new player's pay by hand, coins a minute (tuning.md section 11): the least a doubled minute adds
			local ADDS = 1600 / 60
			for _, early in { false, true } do
				local old = CatPassRules.rewards(SEASON, CatPassRules.PAID, early, false, false)
				local new = CatPassRules.rewards(SEASON, CatPassRules.PAID, early, false, true)
				for level = 1, CatPassRules.LEVELS do
					if old[level].kind == "credit" then
						local reward = new[level]
						local was = old[level].worth :: number
						expect(reward.kind).to.equal("boost")
						expect((reward.seconds :: number) / 60 * ADDS >= was).to.equal(true)
						-- and with the boost switched off, coins for at least what the skips were worth
						expect((reward.worth :: number) >= was).to.equal(true)
					end
				end
			end
		end)

		it("puts 2x coins and a Royal Crate where the free track's skips were", function()
			local free = CatPassRules.rewards(SEASON, CatPassRules.FREE, false, false, true)
			expect(free[5].seconds).to.equal(15 * 60)
			expect(free[5].text).to.equal("15 min of 2x coins")
			expect(free[17].crate).to.equal("good")
			expect(free[23].seconds).to.equal(30 * 60)
		end)

		it("names only supplies, crates and Finish now tiers the game has", function()
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				for _, reward in CatPassRules.rewards(SEASON, track) do
					if reward.kind == "supply" then
						expect(SupplyRules.info(reward.item :: string)).to.be.ok()
					elseif reward.kind == "crate" then
						expect(CrateRules.cleanKind(reward.crate)).to.equal(reward.crate)
					elseif reward.kind == "credit" then
						expect(FinishRules.TIERS[reward.tier :: number]).to.be.ok()
						expect((reward.worth or 0) > 0).to.equal(true)
					end
				end
			end
		end)

		it("gives every outfit, theme and frame a key of its own", function()
			local seen: { [string]: boolean } = {}
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				for _, reward in CatPassRules.rewards(SEASON, track) do
					for _, one in { reward, reward.also :: any } do
						if one.kind == "outfit" or one.kind == "theme" or one.kind == "frame" then
							local key = CatPassRules.itemKey(one)
							expect(seen[key]).to.equal(nil)
							seen[key] = true
						end
					end
				end
			end
		end)
	end)

	-- (issue 4769) season 2, Starry Nights: its own looks on season 1's levels
	describe("CatPassRules season 2", function()
		local TWO = CatPassRules.SEASONS[2]
		local ONE_ENDS = SEASON.endsAt

		it("starts the second season 1 ends, Jan 6 at 7 PM Eastern, for four weeks", function()
			expect(TWO.startsAt).to.equal(ONE_ENDS)
			local at = os.date("!*t", TWO.startsAt) :: any
			expect(`{at.year}-{at.month}-{at.day} {at.hour}:{at.min}`).to.equal("2027-1-7 0:0")
			expect(TWO.endsAt - TWO.startsAt).to.equal(28 * 86400)
		end)

		it("gives each look on its level, and the same kinds of things as season 1", function()
			local free = CatPassRules.rewards(TWO, CatPassRules.FREE, false, false)
			expect(free[6].item).to.equal("MoonCollar")
			expect(free[10].item).to.equal("Moonbeam")
			expect(free[18].item).to.equal("NightCap")
			expect(free[29].item).to.equal("ShootingStar")
			expect(free[30].item).to.equal("Snooze")
			local early = CatPassRules.rewards(TWO, CatPassRules.PAID, true, false)
			expect(early[1].item).to.equal("RainbowCloud")
			expect(early[1].kind).to.equal("back")
			expect(early[1].icon).to.equal("OutfitRainbowCloud")
			expect(early[4].item).to.equal("Rainbow")
			expect(early[8].item).to.equal("StarShades")
			expect(early[8].kind).to.equal("face")
			expect(early[15].item).to.equal("StarryNight")
			expect(early[15].icon).to.equal("ThemeStarryNight")
			expect(early[20].item).to.equal("StargazerHat")
			expect(early[30].item).to.equal("Snooze")
			expect((early[30].also :: CatPassRules.Reward).item).to.equal("GoldSnooze")
			for _, order in { false, true } do
				for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
					local was = CatPassRules.rewards(SEASON, track, order, false)
					local now = CatPassRules.rewards(TWO, track, order, false)
					for level = 1, CatPassRules.LEVELS do
						-- everything but the looks and the pet is as it was
						if CatPassRules.KEPT[was[level].kind] then
							expect(CatPassRules.KEPT[now[level].kind]).to.equal(true)
						else
							expect(now[level].kind).to.equal(was[level].kind)
							expect(now[level].coins).to.equal(was[level].coins)
							expect(now[level].count).to.equal(was[level].count)
						end
					end
				end
			end
		end)

		it("never has a Winter Bells reward, whatever the event says", function()
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				expect(CatPassRules.rewards(TWO, track, true, true)).to.equal(
					CatPassRules.rewards(TWO, track, true, false)
				)
			end
		end)

		it(
			"moves a save on: last season's rewards once, then level 0 with no paid track",
			function()
				local pass = fresh()
				pass.points = 550
				pass.owned = true
				pass.free["1"] = true
				pass.paid["1"] = true
				pass.items["outfit:BowTie"] = true
				pass.wear.outfit = "BowTie"
				local owed = CatPassRules.roll(pass, ONE_ENDS)
				expect(#owed).to.equal(8) -- free 2 to 5 and paid 2 to 5
				for _, reward in owed do
					local item = reward.item
					if item and CatPassRules.KEPT[reward.kind] then
						expect(CatPassRules.seasonOf(item)).to.equal(SEASON)
					end
				end
				expect(#CatPassRules.roll(pass, ONE_ENDS)).to.equal(0)
				expect(#CatPassRules.roll(CatPassRules.clean(pass), ONE_ENDS + 60)).to.equal(0)
				expect(pass.season).to.equal(2)
				expect(CatPassRules.level(pass.points)).to.equal(0)
				expect(pass.owned).to.equal(false)
				expect(#CatPassRules.waiting(pass)).to.equal(0)
				expect(pass.items["outfit:BowTie"]).to.equal(true)
				expect(pass.wear.outfit).to.equal("BowTie")
				-- the paid track is bought and claimed as season 2's
				pass.points = 100
				local bought = CatPassRules.buy(pass, TWO) :: { CatPassRules.Reward }
				expect(bought[1]).to.equal(CatPassRules.rewards(TWO, CatPassRules.PAID)[1])
			end
		)

		it(
			"gives season 2's paid track for a season 1 receipt that comes after the change",
			function()
				local pass = fresh()
				CatPassRules.roll(pass, ONE_ENDS + 5)
				pass.points = 100
				local rewards, how = CatPassRules.honour(pass, SEASON, ONE_ENDS + 30)
				expect(how).to.equal("now")
				expect(#rewards).to.equal(1)
				expect(rewards[1]).to.equal(CatPassRules.rewards(TWO, CatPassRules.PAID)[1])
				expect(pass.owned).to.equal(true)
				expect(pass.credit).to.equal(false)
				-- and the season's pass is not sold again to a save that has it
				local _, again = CatPassRules.honour(pass, TWO, ONE_ENDS + 60)
				expect(again).to.equal("credit")
			end
		)

		it("sells nothing before the product is made", function()
			local Products = require(game:GetService("ReplicatedStorage").Shared.Products)
			local SaleRules = require(game:GetService("ReplicatedStorage").Shared.SaleRules)
			for _, season in CatPassRules.SEASONS do
				expect(Products.NONE[season.product]).to.equal(0)
				expect(SaleRules.REGULAR_PRODUCTS[season.product]).to.equal(199)
			end
		end)
	end)

	describe("CatPassRules points", function()
		it("gives the spec's points inside each day's limit", function()
			local pass = fresh()
			expect(CatPassRules.add(pass, "daily", 1, 10, 1)).to.equal(30)
			expect(CatPassRules.add(pass, "daily", 5, 10, 1)).to.equal(60) -- two more fit
			expect(CatPassRules.add(pass, "daily", 1, 10, 1)).to.equal(0)
			expect(CatPassRules.add(pass, "goal", 1, 10, 1)).to.equal(10)
			expect(CatPassRules.add(pass, "goal", 3, 10, 1)).to.equal(20)
			for _ = 1, 20 do
				expect(CatPassRules.add(pass, "wash", 1, 10, 1)).to.equal(2)
			end
			expect(CatPassRules.add(pass, "wash", 1, 10, 1)).to.equal(0)
			-- (catPassFast, issue 3421) 6 paws a wash, 60 washes a day
			local quick = CatPassRules.clean(nil)
			for _ = 1, 60 do
				expect(CatPassRules.add(quick, "wash", 1, 10, 1, true)).to.equal(6)
			end
			expect(CatPassRules.add(quick, "wash", 1, 10, 1, true)).to.equal(0)
			expect(CatPassRules.level(quick.points)).to.equal(3)
			expect(CatPassRules.clean({ today = { wash = 60 } }).today.wash).to.equal(60)
			expect(pass.points).to.equal(160) -- the spec's full day
		end)

		it("starts the day's counts again on a new day, and keeps the points", function()
			local pass = fresh()
			CatPassRules.add(pass, "daily", 3, 10, 1)
			expect(CatPassRules.add(pass, "daily", 1, 11, 1)).to.equal(30)
			expect(pass.points).to.equal(120)
		end)

		it("limits weekly quests by the week, not the day", function()
			local pass = fresh()
			expect(CatPassRules.add(pass, "weekly", 3, 10, 1)).to.equal(180)
			expect(CatPassRules.add(pass, "weekly", 3, 11, 1)).to.equal(120) -- 5 a week
			expect(CatPassRules.add(pass, "weekly", 1, 12, 1)).to.equal(0)
			expect(CatPassRules.add(pass, "weekly", 1, 17, 2)).to.equal(60)
		end)

		it("gives nothing for a source it does not know, or a bad count", function()
			local pass = fresh()
			expect(CatPassRules.add(pass, "robux", 1, 10, 1)).to.equal(0)
			expect(CatPassRules.add(pass, "wash", 0, 10, 1)).to.equal(0)
			expect(CatPassRules.add(pass, "wash", -4, 10, 1)).to.equal(0)
			expect(CatPassRules.add(pass, "wash", 0 / 0, 10, 1)).to.equal(0)
			expect(pass.points).to.equal(0)
		end)

		it("stops at the last level", function()
			local pass = fresh()
			pass.points = CatPassRules.MAX_POINTS - 10
			expect(CatPassRules.add(pass, "daily", 1, 10, 1)).to.equal(10)
			expect(pass.points).to.equal(CatPassRules.MAX_POINTS)
			expect(CatPassRules.level(pass.points)).to.equal(30)
			expect(CatPassRules.inLevel(pass.points)).to.equal(100)
		end)

		it("reaches level 30 in 15 full days with the weekly quests, as the spec says", function()
			local pass = fresh()
			for day = 1, 15 do
				local week = (day - 1) // 4 + 1 -- 15 days of play spread over the 4 weeks
				CatPassRules.add(pass, "daily", 3, day, week)
				CatPassRules.add(pass, "goal", 3, day, week)
				CatPassRules.add(pass, "wash", 20, day, week)
				CatPassRules.add(pass, "weekly", 3, day, week)
			end
			expect(CatPassRules.level(pass.points)).to.equal(30)
		end)

		it("reads the level and the points inside it", function()
			expect(CatPassRules.level(0)).to.equal(0)
			expect(CatPassRules.level(99)).to.equal(0)
			expect(CatPassRules.level(100)).to.equal(1)
			expect(CatPassRules.level(999999)).to.equal(30)
			expect(CatPassRules.inLevel(250)).to.equal(50)
		end)
	end)

	describe("CatPassRules level card (passQuiet, issue 3906)", function()
		it("shows on a filled level only while the switch is off", function()
			expect(CatPassRules.announces(1, 2, false)).to.equal(true)
			expect(CatPassRules.announces(2, 2, false)).to.equal(false)
			expect(CatPassRules.announces(1, 2, true)).to.equal(false)
			expect(CatPassRules.QUIET_FLAG).to.equal("passQuiet")
		end)
	end)

	describe("CatPassRules claims", function()
		it("claims a reached level once, and never one not reached", function()
			local pass = fresh()
			pass.points = 250
			expect(CatPassRules.canClaim(pass, "free", 3)).to.equal(false)
			expect(CatPassRules.claim(pass, SEASON, "free", 3)).to.equal(nil)
			local reward = CatPassRules.claim(pass, SEASON, "free", 2)
			expect(reward).to.equal(CatPassRules.rewards(SEASON, "free")[2])
			expect(CatPassRules.claim(pass, SEASON, "free", 2)).to.equal(nil)
			expect(pass.free["2"]).to.equal(true)
		end)

		it(
			"refuses a track it does not know and a level that is not a whole number in range",
			function()
				local pass = fresh()
				pass.points = CatPassRules.MAX_POINTS
				expect(CatPassRules.canClaim(pass, "gold", 1)).to.equal(false)
				expect(CatPassRules.canClaim(pass, "free", 0)).to.equal(false)
				expect(CatPassRules.canClaim(pass, "free", 1.5)).to.equal(false)
				expect(CatPassRules.canClaim(pass, "free", 31)).to.equal(false)
				expect(CatPassRules.canClaim(pass, "free", 30)).to.equal(true)
			end
		)

		it("keeps the paid track shut until it is bought", function()
			local pass = fresh()
			pass.points = 300
			expect(CatPassRules.canClaim(pass, "paid", 1)).to.equal(false)
			expect(#CatPassRules.waiting(pass)).to.equal(3)
			pass.owned = true
			expect(CatPassRules.canClaim(pass, "paid", 1)).to.equal(true)
			expect(#CatPassRules.waiting(pass)).to.equal(6)
		end)

		it("lists what waits lowest level first, free before paid", function()
			local pass = fresh()
			pass.points = 200
			pass.owned = true
			pass.free["1"] = true
			local waiting = CatPassRules.waiting(pass)
			expect(#waiting).to.equal(3)
			expect(waiting[1].track).to.equal("paid")
			expect(waiting[1].level).to.equal(1)
			expect(waiting[2].track).to.equal("free")
			expect(waiting[2].level).to.equal(2)
		end)

		it("gives every paid reward already reached the moment the track is bought", function()
			local pass = fresh()
			pass.points = 520
			local rewards = CatPassRules.buy(pass, SEASON) :: { CatPassRules.Reward }
			expect(#rewards).to.equal(5)
			expect(rewards[5]).to.equal(CatPassRules.rewards(SEASON, "paid")[5])
			expect(pass.owned).to.equal(true)
			for level = 1, 5 do
				expect(pass.paid[tostring(level)]).to.equal(true)
				expect(CatPassRules.canClaim(pass, "paid", level)).to.equal(false)
			end
			-- a later level is claimed by the player's tap
			pass.points = 600
			expect(CatPassRules.canClaim(pass, "paid", 6)).to.equal(true)
			-- and a second receipt gives nothing twice
			expect(CatPassRules.buy(pass, SEASON)).to.equal(nil)
		end)

		it("does not buy for a save in another season", function()
			local pass = CatPassRules.clean(nil)
			expect(CatPassRules.buy(pass, SEASON)).to.equal(nil)
			expect(pass.owned).to.equal(false)
		end)
	end)

	describe("CatPassRules seasons changing", function()
		it("starts a save's first season with nothing owed", function()
			local pass = CatPassRules.clean(nil)
			expect(#CatPassRules.roll(pass, NOW)).to.equal(0)
			expect(pass.season).to.equal(SEASON.number)
			expect(#CatPassRules.roll(pass, NOW + 60)).to.equal(0)
		end)

		it(
			"gives what was earned and not claimed when the season is over, then starts again",
			function()
				local pass = fresh()
				pass.points = 320
				pass.free["1"] = true
				pass.items["outfit:BowTie"] = true
				local owed = CatPassRules.roll(pass, SEASON.endsAt + 10)
				expect(#owed).to.equal(2) -- free levels 2 and 3; the paid track was never bought
				expect(owed[1]).to.equal(CatPassRules.rewards(SEASON, "free")[2])
				expect(pass.points).to.equal(0)
				expect(next(pass.free)).to.equal(nil)
				expect(pass.owned).to.equal(false)
				expect(pass.items["outfit:BowTie"]).to.equal(true) -- owned for good
				expect(#CatPassRules.roll(pass, SEASON.endsAt + 20)).to.equal(0)
			end
		)

		it("gives the paid rewards owed too when the track was bought", function()
			local pass = fresh()
			pass.points = 200
			pass.owned = true
			pass.paid["1"] = true
			local owed = CatPassRules.roll(pass, SEASON.endsAt + 10)
			expect(#owed).to.equal(3) -- free 1, free 2, paid 2
			expect(owed[1].paid).to.equal(nil)
			expect(owed[3].paid).to.equal(true) -- its coins are Robux coins, not earned (issue 2257)
		end)
	end)

	-- (issue 1968) Roblox has taken the Robux by the time a receipt arrives, so it is always honoured
	describe("CatPassRules late receipts", function()
		local AFTER = SEASON.endsAt + 30
		local GONE: CatPassRules.Season = {
			number = 99,
			startsAt = 1,
			endsAt = 2,
			pet = SEASON.pet,
			product = "CatPass99",
			free = SEASON.free,
			paid = SEASON.paid,
			event = false,
		}

		it("buys for its own season as before", function()
			local pass = fresh()
			pass.points = 250
			local rewards, how = CatPassRules.honour(pass, SEASON, NOW)
			expect(how).to.equal("season")
			expect(#rewards).to.equal(2)
			expect(pass.owned).to.equal(true)
			expect(pass.credit).to.equal(false)
		end)

		it("still counts the season's points when the receipt lands just after it ended", function()
			local pass = fresh()
			pass.points = 320
			pass.free["1"] = true
			local rewards, how = CatPassRules.honour(pass, SEASON, AFTER)
			expect(how).to.equal("season")
			expect(#rewards).to.equal(3) -- paid levels 1 to 3, bought with the points the season had
			local owed = CatPassRules.roll(pass, AFTER)
			expect(#owed).to.equal(2) -- free 2 and 3 only: no paid reward is given twice
			expect(pass.credit).to.equal(false)
		end)

		it("gives the season running now when the save has moved on", function()
			local pass = fresh()
			pass.points = 150
			local rewards, how = CatPassRules.honour(pass, GONE, NOW)
			expect(how).to.equal("now")
			expect(#rewards).to.equal(1)
			expect(pass.owned).to.equal(true)
		end)

		it(
			"keeps a credit when no season can take it, and the next season owns its paid track",
			function()
				-- the save rolled out of the last season before the receipt came, and no season runs
				local pass = fresh()
				local last = CatPassRules.SEASONS[#CatPassRules.SEASONS]
				local REST = last.endsAt + 30
				CatPassRules.roll(pass, REST)
				expect(pass.season).to.equal(0)
				local rewards, how = CatPassRules.honour(pass, last, REST)
				expect(how).to.equal("credit")
				expect(#rewards).to.equal(0)
				expect(pass.credit).to.equal(true)
				-- it waits between seasons, and survives the save
				expect(#CatPassRules.roll(pass, REST + 60)).to.equal(0)
				local saved = CatPassRules.clean(pass)
				expect(saved.credit).to.equal(true)
				expect(saved.owned).to.equal(false)
				-- the next season the save enters is owned from the start, and the credit is spent
				saved.season = 0
				CatPassRules.roll(saved, NOW)
				expect(saved.season).to.equal(SEASON.number)
				expect(saved.owned).to.equal(true)
				expect(saved.credit).to.equal(false)
			end
		)

		it(
			"turns a second receipt for an owned season into a credit, never into nothing",
			function()
				local pass = fresh()
				pass.owned = true
				local _, how = CatPassRules.honour(pass, SEASON, NOW)
				expect(how).to.equal("credit")
				expect(pass.credit).to.equal(true)
			end
		)

		it("stops selling in the season's last minutes", function()
			expect(CatPassRules.sells(SEASON, NOW)).to.equal(true)
			expect(CatPassRules.sells(SEASON, SEASON.startsAt - 1)).to.equal(false)
			local stop = SEASON.endsAt - CatPassRules.SELL_STOP_SECONDS
			expect(CatPassRules.sells(SEASON, stop - 1)).to.equal(true)
			expect(CatPassRules.sells(SEASON, stop)).to.equal(false)
			expect(CatPassRules.sells(SEASON, SEASON.endsAt)).to.equal(false)
		end)
	end)

	describe("CatPassRules save", function()
		it("cleans a damaged record into a safe one", function()
			local pass = CatPassRules.clean({
				season = "x",
				points = 1e12,
				free = { ["1"] = true, ["2"] = "yes", [3] = true },
				paid = 7,
				owned = 1,
				today = { daily = 99, wash = -2, robux = 5 },
				weekly = 0 / 0,
				items = { ["outfit:BowTie"] = true },
			})
			expect(pass.season).to.equal(0)
			expect(pass.points).to.equal(CatPassRules.MAX_POINTS)
			expect(pass.free["1"]).to.equal(true)
			expect(pass.free["2"]).to.equal(nil)
			expect(next(pass.paid)).to.equal(nil)
			expect(pass.owned).to.equal(false)
			expect(pass.today.daily).to.equal(3)
			expect(pass.today.wash).to.equal(nil)
			expect(pass.today.robux).to.equal(nil)
			expect(pass.weekly).to.equal(0)
			expect(pass.items["outfit:BowTie"]).to.equal(true)
		end)

		it("sends the window a copy, never the save's own tables", function()
			local pass = fresh()
			pass.points = 150
			local state = CatPassRules.state(pass, SEASON, NOW, false)
			expect(state.level).to.equal(1)
			expect(state.inLevel).to.equal(50)
			expect(state.free ~= pass.free).to.equal(true)
			expect(state.daysLeft).to.equal(CatPassRules.daysLeft(SEASON, NOW))
			expect(state.paidOn).to.equal(false)
		end)
	end)

	describe("CatPassRules Christmas Pass (passChristmas, issue 2207)", function()
		local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
		local CollectionRules = require(game:GetService("ReplicatedStorage").Shared.CollectionRules)
		local EventGachaRules = require(game:GetService("ReplicatedStorage").Shared.EventGachaRules)
		local FREE_LEVELS = { 4, 6, 9, 10, 13, 18, 21, 27, 29 }

		it("keeps 30 levels with words and a picture on both tracks", function()
			for _, early in { false, true } do
				for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
					local rewards = CatPassRules.rewards(SEASON, track, early, true)
					expect(#rewards).to.equal(CatPassRules.LEVELS)
					for level = 1, CatPassRules.LEVELS do
						expect(rewards[level].text ~= "").to.equal(true)
						expect(rewards[level].icon ~= "").to.equal(true)
					end
				end
			end
		end)

		it("is off unless asked, and leaves the season's tracks as they were", function()
			expect(CatPassRules.christmas()).to.equal(false)
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				expect(CatPassRules.rewards(SEASON, track, nil, false)).to.equal(
					CatPassRules.rewards(SEASON, track)
				)
			end
		end)

		it(
			"changes only the named free levels, each keeping the season's reward as instead",
			function()
				local base = CatPassRules.rewards(SEASON, CatPassRules.FREE, false, false)
				local xmas = CatPassRules.rewards(SEASON, CatPassRules.FREE, false, true)
				local bells = 0
				for level = 1, CatPassRules.LEVELS do
					local reward = xmas[level]
					if table.find(FREE_LEVELS, level) then
						expect(reward.instead).to.equal(base[level])
						if reward.kind == "bells" then
							bells += reward.count or 0
						elseif reward.kind == "roll" then
							expect(CatPassRules.XMAS_ROLLS[level]).to.equal(reward.count)
						else
							expect(reward.event).to.equal(true)
							expect(reward.source).to.equal("pass")
							local entry = ChristmasRules.itemOf(reward.item) :: ChristmasRules.Item
							expect(entry.kind).to.equal(reward.kind)
							expect(reward.icon).to.equal(`Bells{entry.id}`)
						end
					else
						expect(reward).to.equal(base[level])
					end
				end
				local shop = 0
				for _, entry in ChristmasRules.ITEMS do
					shop += entry.price
				end
				expect(bells).to.equal(450)
				expect(bells < shop / 10).to.equal(true)
				expect(xmas[30]).to.equal(base[30]) -- the season pet stays
			end
		)

		it("gives snow globe rolls as free tokens on levels 9 and 21 (issue 2243)", function()
			expect(CatPassRules.ROLL_BELLS).to.equal(EventGachaRules.BELLS[1])
			expect(CatPassRules.XMAS_ROLLS[9]).to.equal(1)
			expect(CatPassRules.XMAS_ROLLS[21]).to.equal(2)
			local base = CatPassRules.rewards(SEASON, CatPassRules.FREE, false, false)
			local xmas = CatPassRules.rewards(SEASON, CatPassRules.FREE, false, true)
			for level, rolls in CatPassRules.XMAS_ROLLS do
				expect(xmas[level].kind).to.equal("roll")
				expect(xmas[level].count).to.equal(rolls)
				expect(xmas[level].icon).to.equal("GachaGlobe")
				expect(xmas[level].instead).to.equal(base[level])
			end
			-- nothing random on the paid track
			for _, early in { false, true } do
				for _, reward in CatPassRules.rewards(SEASON, CatPassRules.PAID, early, true) do
					expect(reward.kind ~= "roll").to.equal(true)
					expect(reward.also == nil or reward.also.kind ~= "roll").to.equal(true)
				end
			end
		end)

		it(
			"gives paid owners every season reward, Christmas looks on top, no bells and no luck",
			function()
				for _, early in { false, true } do
					local base = CatPassRules.rewards(SEASON, CatPassRules.PAID, early, false)
					local xmas = CatPassRules.rewards(SEASON, CatPassRules.PAID, early, true)
					local swapped = 0
					for level = 1, CatPassRules.LEVELS do
						local reward = xmas[level]
						expect(reward.kind ~= "bells").to.equal(true)
						if reward.event then
							swapped += 1
							expect(reward.source).to.equal(ChristmasRules.PAID)
							expect(reward.also).to.equal(base[level])
							expect(CatPassRules.XMAS_PAID[base[level].item :: string]).to.equal(
								reward.item
							)
						else
							expect(reward).to.equal(base[level])
						end
					end
					expect(swapped).to.equal(5)
				end
			end
		)

		it("gives each Christmas item on one level only", function()
			local seen: { [string]: boolean } = {}
			for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
				for _, reward in CatPassRules.rewards(SEASON, track, false, true) do
					if reward.event then
						expect(seen[reward.item :: string]).to.equal(nil)
						seen[reward.item :: string] = true
					end
				end
			end
		end)

		it("counts free track items for the collection and not paid track ones", function()
			expect(ChristmasRules.cleanSources({ SantaHat = "pass" }).SantaHat).to.equal("pass")
			expect(CollectionRules.count({ "SantaHat" }, nil, { SantaHat = "pass" })).to.equal(1)
			expect(CollectionRules.count({ "LitTree" }, nil, { LitTree = ChristmasRules.PAID })).to.equal(
				0
			)
		end)

		it("keeps claimed levels claimed whichever table is in use", function()
			local pass = fresh()
			pass.points = 10 * CatPassRules.LEVEL_POINTS
			expect(CatPassRules.claim(pass, SEASON, CatPassRules.FREE, 6)).to.be.ok()
			expect(CatPassRules.canClaim(pass, CatPassRules.FREE, 6)).to.equal(false)
			expect(CatPassRules.canClaim(pass, CatPassRules.FREE, 10)).to.equal(true)
		end)
	end)

	describe("CatPassRules without Winter Bells (bellsGone, issue 4744)", function()
		local ChristmasRules = require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
		local CosmeticCrateRules =
			require(game:GetService("ReplicatedStorage").Shared.CosmeticCrateRules)
		local PassPitchRules = require(game:GetService("ReplicatedStorage").Shared.PassPitchRules)
		local FREE, PAID = CatPassRules.FREE, CatPassRules.PAID

		local function gone(track: string, early: boolean?): { CatPassRules.Reward }
			return CatPassRules.rewards(SEASON, track, early, false, true, true)
		end
		local function plain(track: string, early: boolean?): { CatPassRules.Reward }
			return CatPassRules.rewards(SEASON, track, early, false, true, false)
		end

		it("fills every level of both tracks with no bell and no globe roll", function()
			for _, early in { false, true } do
				for _, track in { FREE, PAID } do
					local rewards = gone(track, early)
					expect(#rewards).to.equal(CatPassRules.LEVELS)
					for _, first in rewards do
						local reward: CatPassRules.Reward? = first
						while reward do
							expect(reward.kind ~= "bells" and reward.kind ~= "roll").to.equal(true)
							expect(string.find(string.lower(reward.text), "bell")).to.equal(nil)
							expect(reward.text ~= "" and reward.icon ~= "").to.equal(true)
							reward = reward.also
						end
					end
				end
			end
		end)

		it(
			"puts the design's Cosmetic Crates on the free track, the rest as the season's own",
			function()
				local want: { [number]: number } =
					{ [4] = 1, [9] = 1, [13] = 2, [21] = 2, [27] = 2 }
				local base = plain(FREE)
				for level, reward in gone(FREE) do
					local count = want[level]
					if count then
						expect(reward.kind).to.equal("cosmetic")
						expect(reward.count).to.equal(count)
						expect(reward.icon).to.equal(CosmeticCrateRules.ICON)
						expect(reward.instead).to.equal(base[level])
					else
						expect(reward).to.equal(base[level])
					end
				end
			end
		)

		it("keeps every paid reward, five winter looks beside them, and nothing random", function()
			for _, early in { false, true } do
				local base = plain(PAID, early)
				local looks = 0
				for level, reward in gone(PAID, early) do
					expect(reward.kind ~= "cosmetic").to.equal(true)
					if reward.event then
						looks += 1
						expect(reward.kept).to.equal(true)
						expect(reward.source).to.equal(ChristmasRules.PAID)
						expect(reward.also).to.equal(base[level])
						local look = CosmeticCrateRules.lookOf(reward.item) :: any
						local coins = CosmeticCrateRules.COINS[look.rarity]
						expect(coins >= 1000).to.equal(true)
						local owned = CatPassRules.ownedCoins(reward, coins)
						expect(owned.coins).to.equal(coins)
						expect(owned.also).to.equal(base[level]) -- an owner loses no level
					else
						expect(reward).to.equal(base[level])
					end
				end
				expect(looks).to.equal(5)
			end
		end)

		it("sells the winter looks with no last day", function()
			local dated, undated = 0, 0
			for _, card in
				PassPitchRules.cards(CatPassRules.rewards(SEASON, PAID, true, true, true))
			do
				dated += if card.by then 1 else 0
			end
			for _, card in PassPitchRules.cards(gone(PAID, true)) do
				undated += if card.by then 1 else 0
			end
			expect(dated > 0).to.equal(true)
			expect(undated).to.equal(0)
		end)

		it("leaves season 2 as it was", function()
			local two = CatPassRules.SEASONS[2]
			for _, track in { FREE, PAID } do
				expect(CatPassRules.rewards(two, track, true, false, true, true)).to.equal(
					CatPassRules.rewards(two, track, true, false, true, false)
				)
			end
		end)

		it(
			"pays season 1's unclaimed levels from these lists when season 2 starts, once",
			function()
				local real = LiveFlags.isOn;
				(LiveFlags :: any).isOn = function(flag: string): boolean
					return flag == ChristmasRules.GONE_FLAG or flag == ChristmasRules.CRATE_FLAG
				end
				local pass = fresh()
				pass.points = 9 * CatPassRules.LEVEL_POINTS
				pass.free["4"] = true -- claimed before: it stays claimed
				local owed = CatPassRules.roll(pass, SEASON.endsAt + 10)
				local again = CatPassRules.roll(pass, SEASON.endsAt + 20);
				(LiveFlags :: any).isOn = real
				expect(#owed).to.equal(8)
				local crates = 0
				for _, reward in owed do
					crates += if reward.kind == "cosmetic" then reward.count or 0 else 0
				end
				expect(crates).to.equal(1) -- level 9's
				expect(#again).to.equal(0)
			end
		)
	end)

	describe("CatPassRules lost looks given back (issue 4976)", function()
		local LOOKS = {
			"outfit:FlowerCrown",
			"theme:Peach",
			"outfit:Scarf",
			"theme:Lilac",
			"outfit:TopHat",
			"frame:GoldPompom",
		}

		local function claimedAll(): CatPassRules.Pass
			local pass = fresh()
			pass.points = CatPassRules.MAX_POINTS
			pass.owned = true
			for level = 1, CatPassRules.LEVELS do
				pass.free[tostring(level)] = true
				pass.paid[tostring(level)] = true
			end
			return pass
		end

		it("gives a buyer each claimed paid level's own look, once", function()
			local pass = claimedAll()
			expect(#CatPassRules.giveBack(pass)).to.equal(#LOOKS)
			for _, key in LOOKS do
				expect(pass.items[key]).to.equal(true)
			end
			expect(#CatPassRules.giveBack(pass)).to.equal(0)
		end)

		it(
			"gives nothing for the free track, whose winter looks came in place of its own",
			function()
				local pass = claimedAll()
				CatPassRules.giveBack(pass)
				for _, look in SEASON.free do
					expect(pass.items[`{look.kind}:{look.item}`]).to.equal(nil)
				end
			end
		)

		it("gives only what is missing, for claimed levels, and changes nothing else", function()
			local rewards = CatPassRules.rewards(SEASON, CatPassRules.PAID, nil, false, nil, false)
			local first, second: number? = nil, nil
			for level, reward in rewards do
				if reward.item and reward.kind ~= "pet" then
					if first == nil then
						first = level
					elseif second == nil then
						second = level
					end
				end
			end
			local pass = fresh()
			pass.points = 2000
			pass.owned = true
			pass.paid[tostring(first)] = true
			pass.wear.outfit = "SantaHat"
			local back = CatPassRules.giveBack(pass)
			expect(#back).to.equal(1)
			expect(back[1]).to.equal(CatPassRules.itemKey(rewards[first :: number]))
			expect(pass.items[CatPassRules.itemKey(rewards[second :: number])]).to.equal(nil)
			expect(pass.points).to.equal(2000)
			expect(pass.paid[tostring(second)]).to.equal(nil)
			expect(next(pass.free)).to.equal(nil)
			expect(pass.wear.outfit).to.equal("SantaHat")
		end)

		it("gives nothing to a save that did not buy, or is in no season", function()
			local pass = claimedAll()
			pass.owned = false
			expect(#CatPassRules.giveBack(pass)).to.equal(0)
			pass.owned = true
			pass.season = 0
			expect(#CatPassRules.giveBack(pass)).to.equal(0)
		end)

		it("still knows season 1's levels after it ended, until roll clears them", function()
			local pass = claimedAll()
			expect(#CatPassRules.giveBack(pass)).to.equal(#LOOKS)
			CatPassRules.roll(pass, SEASON.endsAt + 10)
			expect(pass.items["theme:Peach"]).to.equal(true)
			expect(#CatPassRules.giveBack(pass)).to.equal(0)
		end)
	end)
end
