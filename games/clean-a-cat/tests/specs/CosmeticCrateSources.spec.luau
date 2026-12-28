--!strict
-- Where Cosmetic Crates come from (switch cosmeticCrates, issue 4743): the daily card, the play gift, the town gifts,
-- the quests and the trophies each give theirs with the switch on and are as they were with it off.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local AchievementRules = require(Shared:WaitForChild("AchievementRules"))
	local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
	local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
	local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
	local LeaveLoudRules = require(Shared:WaitForChild("LeaveLoudRules"))
	local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))
	local QuestRules = require(Shared:WaitForChild("QuestRules"))
	local ToastRules = require(Shared:WaitForChild("ToastRules"))
	local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))

	local FLAG = CosmeticCrateRules.FLAG

	describe("Cosmetic Crates from the daily card", function()
		it("come on days 6 and 7 of every list, on top of the day's gift", function()
			for _, best in { true, false } do
				for _, noSkip in { true, false } do
					for _, rich in { true, false } do
						local was = CheckinRules.rewards(true, best, noSkip, rich, false)
						local now = CheckinRules.rewards(true, best, noSkip, rich, true)
						expect(#now).to.equal(CheckinRules.DAYS)
						for day, reward in now do
							expect(reward.cosmetic).to.equal(if day >= 6 then 1 else nil)
							expect(reward.text).to.equal(was[day].text)
							expect(reward.coins).to.equal(was[day].coins)
							expect(reward.crate).to.equal(was[day].crate)
							expect(was[day].cosmetic).to.equal(nil)
						end
						-- the same list each time, so nothing is made again on every draw
						expect(CheckinRules.rewards(true, best, noSkip, rich, true)).to.equal(now)
					end
				end
			end
		end)

		it("say so in the notice and on the tile's line", function()
			local list = CheckinRules.rewards(true, true, false, true, true)
			local short = CheckinViewRules.doesShort(list[6], 1)
			expect(short).to.equal("3 pets + 1 look")
			expect(CheckinViewRules.doesTiny(short)).to.equal("3 pets")
			expect(CheckinRules.claimedText(list[7], 1)).to.equal(
				"Legendary King pet + 2000 coins + Cosmetic Crate"
			)
			expect(CheckinRules.claimedText(list[1], 1)).to.equal(CheckinRules.textFor(list[1], 1))
			expect(CheckinViewRules.icon(list[6])).never.to.equal(CosmeticCrateRules.ICON)
		end)
	end)

	describe("Cosmetic Crates from the play gift", function()
		it("are the 20 minute gift of every ladder, and no other changes", function()
			for _, was in
				{
					PlayGiftRules.STEPS,
					PlayGiftRules.HOUR_STEPS,
					PlayGiftRules.NO_SKIP_STEPS,
					PlayGiftRules.NO_SKIP_HOUR_STEPS,
				}
			do
				local now = PlayGiftRules.withCosmetic(was)
				expect(PlayGiftRules.withCosmetic(was)).to.equal(now) -- made once
				expect(#now).to.equal(#was)
				local changed = 0
				for index, step in now do
					expect(step.at).to.equal(was[index].at)
					if step.reward.cosmetic then
						changed += 1
						expect(step.at).to.equal(20 * 60)
						expect(CheckinRules.onlyCosmetic(step.reward)).to.equal(true)
						expect(CheckinViewRules.icon(step.reward)).to.equal(CosmeticCrateRules.ICON)
						expect(CheckinViewRules.what(step.reward)).to.equal("Crate")
						expect(PlayGiftRules.notice(step.reward)).to.equal(
							"Play gift: Cosmetic Crate!"
						)
						expect((LeaveLoudRules.gift(step.reward, 1))).to.equal("COSMETIC CRATE")
					else
						expect(step.reward).to.equal(was[index].reward)
					end
				end
				expect(changed).to.equal(1)
			end
		end)
	end)

	describe("Cosmetic Crates from the town gifts", function()
		it("are a 10% row taken from the small coins, and the card shows it", function()
			local sum = 0
			for _, entry in TownGiftRules.COSMETIC_REWARDS do
				sum += entry.chance
			end
			expect(sum).to.equal(100)
			expect(#TownGiftRules.COSMETIC_REWARDS).to.equal(#TownGiftRules.REWARDS + 1)
			for _, entry in TownGiftRules.REWARDS do
				local now
				for _, other in TownGiftRules.COSMETIC_REWARDS do
					now = if other.id == entry.id then other else now
				end
				expect(now).to.be.ok()
				expect((now :: any).chance).to.equal(
					if entry.id == "coinsSmall" then 22 else entry.chance
				)
			end
			local seen = 0
			for k = 0, 9999 do
				if TownGiftRules.pick(k / 10000, true).cosmetic then
					seen += 1
				end
				expect(TownGiftRules.pick(k / 10000, false).cosmetic).to.equal(nil)
			end
			expect(math.abs(seen - 1000) <= 1).to.equal(true)
			local rows = TownGiftRules.oddsRows(true)
			local found = false
			for _, row in rows do
				found = found or (row.text == CosmeticCrateRules.NAME and row.chance == "10%")
			end
			expect(found).to.equal(true)
			expect(#TownGiftRules.oddsRows(false)).to.equal(#TownGiftRules.REWARDS)
			expect(TownGiftRules.byId("cosmeticCrate")).to.be.ok()
		end)

		it("need the town ring and their own switch only", function()
			expect(TownGiftRules.running(true, false, false, true, true)).to.equal(true)
			expect(TownGiftRules.running(true, false, false, false, true)).to.equal(false)
			expect(TownGiftRules.running(false, true, true, true, true)).to.equal(false)
			expect(TownGiftRules.running(true, false, true, true, false)).to.equal(false)
		end)

		it("leave the first gift as it was: a pet crate or a pet", function()
			for _, entry in TownGiftRules.firstRewards() do
				expect(entry.cosmetic).to.equal(nil)
			end
		end)
	end)

	describe("Cosmetic Crates from the daily quests", function()
		local function book(daily: { string }, claimed: { string }): QuestRules.Book
			local done: { [string]: boolean } = {}
			for _, id in claimed do
				done[id] = true
			end
			return {
				day = 1,
				daily = daily,
				progress = {},
				claimed = done,
				week = 1,
				weeklyCrate = false,
			}
		end
		local a, b, c, d =
			QuestRules.DAILY[1], QuestRules.DAILY[2], QuestRules.DAILY[3], QuestRules.DAILY[4]
		local all = { a.id, b.id, c.id, d.id }
		local AT = CosmeticCrateRules.DAILY_AT

		it("come with the third one, once", function()
			expect(QuestRules.dailyCrate(book(all, { a.id, b.id }), { b }, AT)).to.equal(false)
			expect(QuestRules.dailyCrate(book(all, { a.id, b.id, c.id }), { c }, AT)).to.equal(true)
			expect(QuestRules.dailyCrate(book(all, all), { d }, AT)).to.equal(false)
			expect(QuestRules.dailyCrate(book(all, all), { c, d }, AT)).to.equal(true)
			expect(QuestRules.dailyCrate(book(all, { a.id, b.id, c.id }), {}, AT)).to.equal(false)
			expect(
				QuestRules.dailyCrate(book(all, { a.id, b.id, c.id }), { QuestRules.WEEKLY[1] }, AT)
			).to.equal(false)
		end)

		it("come with the last one on a day with fewer", function()
			local two = { a.id, b.id }
			expect(QuestRules.dailyCrate(book(two, { a.id }), { a }, AT)).to.equal(false)
			expect(QuestRules.dailyCrate(book(two, two), { b }, AT)).to.equal(true)
			expect(QuestRules.dailyCrate(book({}, {}), {}, AT)).to.equal(false)
		end)
	end)

	describe("Cosmetic Crates from the trophies", function()
		it("come on tiers 3, 8, 13 and 18, where no other crate comes", function()
			local function on(flag: string): boolean
				return flag == FLAG
			end
			local total = 0
			for tier = 1, AchievementRules.MAX_TIER do
				local reward = AchievementRules.reward(tier, on)
				if reward.cosmetic then
					total += reward.cosmetic
					expect(tier % 5).to.equal(3)
					expect(reward.crate).to.equal(nil)
				end
				expect(AchievementRules.reward(tier, function()
					return false
				end).cosmetic).to.equal(nil)
				expect(AchievementRules.reward(tier).cosmetic).to.equal(nil)
			end
			expect(total).to.equal(4)
			local record = AchievementRules.clean({ tiers = { wash = 2 }, counts = { wash = 50 } })
			local row = AchievementRules.rows(record, on)[1]
			expect(row.crate).to.equal(true)
			expect(row.crateKind).to.equal(CosmeticCrateRules.KIND)
		end)
	end)

	describe("The Main Quests that bring a Cosmetic Crate", function()
		it("are Reach Spa Level 2 and Open the Cat Hotel, both in the list", function()
			local GuideRules = require(Shared:WaitForChild("GuideRules"))
			local ids = {}
			for _, step in GuideRules.VARIETY do
				ids[step.id] = true
			end
			local crates = 0
			for id, count in CosmeticCrateRules.MAIN_QUESTS do
				expect(ids[id]).to.equal(true)
				crates += count
			end
			expect(crates).to.equal(2)
			expect(CosmeticCrateRules.MAIN_QUESTS.spaTier2).to.equal(1)
			expect(CosmeticCrateRules.MAIN_QUESTS.hotel).to.equal(1)
		end)
	end)

	describe("A notice that gives a Cosmetic Crate", function()
		local function right(): boolean
			return true
		end
		local function none(): boolean
			return false
		end

		it("shows its own picture, a pet crate beside it first", function()
			local want: { [string]: string } = {
				["Play gift: Cosmetic Crate!"] = CosmeticCrateRules.ICON,
				["Quest done: Wash 3 cats! +30 coins. +1 Cosmetic Crate"] = CosmeticCrateRules.ICON,
				["Day 6: 3 Star Crates + Cosmetic Crate!"] = "CrateStar",
			}
			for text, icon in want do
				local picture = ToastRules.pictureOf(text, nil, none, right)
				expect(picture and picture.name).to.equal(icon)
				expect(ToastRules.popOf(text, nil)).to.be.ok()
			end
		end)

		it("is no word of a crate in Pets, unless a pet crate comes too", function()
			expect(ToastRules.crateNotice("Play gift: Cosmetic Crate!", nil)).to.equal(false)
			expect(ToastRules.crateNotice("Day 6: 3 Star Crates + Cosmetic Crate!", nil)).to.equal(
				true
			)
			expect(ToastRules.crateClaim("Play gift: Cosmetic Crate!", nil, true)).to.equal(false)
		end)
	end)
end
