--!strict
return function()
	local QuestRules = require(game:GetService("ReplicatedStorage").Shared.QuestRules)

	-- every quest's own switch on; dailyThree (issue 1580) and dailyFive (issue 3780) off, as before them
	local function allOn(flag: string): boolean
		return flag ~= QuestRules.THREE_FLAG and flag ~= QuestRules.FIVE_FLAG
	end

	local function withThree(flag: string): boolean
		return flag ~= QuestRules.FIVE_FLAG
	end

	local function withFive(_flag: string): boolean
		return true
	end

	local function book(): QuestRules.Book
		return { day = 0, daily = {}, progress = {}, claimed = {}, week = 0, weeklyCrate = false }
	end

	local function seq(values: { number }): () -> number
		local i = 0
		return function()
			i += 1
			return values[(i - 1) % #values + 1]
		end
	end

	describe("QuestRules.refresh", function()
		it("draws two different daily quests a day and clears them on the next day", function()
			local b = book()
			expect(QuestRules.refresh(b, 10, 2, allOn, seq({ 0, 0 }))).to.equal(true)
			expect(#b.daily).to.equal(2)
			expect(b.daily[1] ~= b.daily[2]).to.equal(true)
			b.progress[b.daily[1]] = 3
			expect(QuestRules.refresh(b, 10, 2, allOn, seq({ 0.5 }))).to.equal(false) -- same day: kept
			expect(b.progress[b.daily[1]]).to.equal(3)
			local before = b.daily[1]
			QuestRules.refresh(b, 11, 2, allOn, seq({ 0.99, 0.99 }))
			expect(b.progress[before]).to.equal(nil)
		end)

		it("draws three daily quests with dailyThree on, from the next day", function()
			local b = book()
			QuestRules.refresh(b, 10, 2, allOn, seq({ 0, 0 }))
			expect(#b.daily).to.equal(2)
			-- the switch goes on mid day: the day already drawn is kept
			expect(QuestRules.refresh(b, 10, 2, withThree, seq({ 0, 0, 0 }))).to.equal(false)
			expect(#b.daily).to.equal(2)
			QuestRules.refresh(b, 11, 2, withThree, seq({ 0, 0, 0 }))
			expect(#b.daily).to.equal(3)
			local seen: { [string]: boolean } = {}
			for _, id in b.daily do
				expect(seen[id]).to.equal(nil)
				seen[id] = true
			end
			expect(QuestRules.dailyCount(withThree)).to.equal(3)
			expect(QuestRules.dailyCount(allOn)).to.equal(2)
		end)

		it(
			"draws five different daily quests with dailyFive on, topping up a day already drawn",
			function()
				local b = book()
				QuestRules.refresh(b, 10, 2, withThree, seq({ 0, 0, 0 }))
				expect(#b.daily).to.equal(3)
				local first = b.daily[1]
				b.progress[first] = 2
				-- the switch goes on mid day: the day keeps its three and their progress, and gets two more at once
				expect(QuestRules.refresh(b, 10, 2, withFive, seq({ 0.99, 0.5 }))).to.equal(true)
				expect(#b.daily).to.equal(5)
				expect(b.daily[1]).to.equal(first)
				expect(b.progress[first]).to.equal(2)
				expect(QuestRules.refresh(b, 10, 2, withFive, seq({ 0 }))).to.equal(false) -- full: kept
				QuestRules.refresh(b, 11, 2, withFive, seq({ 0.3, 0.7, 0.1, 0.9, 0.5 }))
				expect(#b.daily).to.equal(5)
				local seen: { [string]: boolean } = {}
				for _, id in b.daily do
					expect(seen[id]).to.equal(nil)
					expect(QuestRules.get(id) ~= nil).to.equal(true)
					seen[id] = true
				end
				expect(QuestRules.dailyCount(withFive)).to.equal(5)
			end
		)

		it("keeps the extra daily quests out of the pool with dailyFive off", function()
			for day = 1, 30 do
				local b = book()
				QuestRules.refresh(b, day, 1, withThree, seq({ (day % 10) / 10 }))
				for _, id in b.daily do
					for _, q in QuestRules.DAILY_MORE do
						expect(id ~= q.id).to.equal(true)
					end
				end
			end
		end)

		it("draws what there is when fewer than three daily quests are in play", function()
			local b = book()
			QuestRules.refresh(b, 1, 1, function(flag: string)
				return flag == QuestRules.THREE_FLAG -- only wash5 needs no switch
			end, seq({ 0, 0, 0 }))
			expect(table.concat(b.daily, ",")).to.equal("wash5")
		end)

		it("never draws a quest whose switch is off", function()
			local b = book()
			QuestRules.refresh(b, 1, 1, function(flag: string)
				return flag ~= "heartBar" and flag ~= "dirtLevels" and flag ~= QuestRules.FIVE_FLAG
			end, seq({ 0, 0 }))
			table.sort(b.daily)
			expect(table.concat(b.daily, ",")).to.equal("bow3,wash5")
		end)

		it("starts the week on Monday 00:00 UTC", function()
			local monday = 1764547200 -- 2025-12-01 00:00 UTC, a Monday
			expect(QuestRules.week(monday)).to.equal(QuestRules.week(monday + 6 * 86400 + 86399))
			expect(QuestRules.week(monday - 1)).to.equal(QuestRules.week(monday) - 1)
		end)
	end)

	describe("QuestRules.dailySweep (switch spaSupplies, issue 1615)", function()
		local function quest(id: string): QuestRules.Quest
			return { id = id, text = id, goal = 1, counts = "wash", coins = 10 } :: any
		end

		it("is true on the wash that finishes the day's last daily, and only then", function()
			local b = book()
			b.daily = { "a", "b", "c" }
			b.claimed = { a = true, b = true }
			expect(QuestRules.dailySweep(b, { quest("b") })).to.equal(false) -- c is still open
			b.claimed.c = true
			expect(QuestRules.dailySweep(b, { quest("c") })).to.equal(true)
			expect(QuestRules.dailySweep(b, {})).to.equal(false) -- the next wash: nothing new
			expect(QuestRules.dailySweep(b, { quest("weeklyOne") })).to.equal(false)
		end)

		it("is never true with no dailies in the book", function()
			local b = book()
			b.claimed = { w = true }
			expect(QuestRules.dailySweep(b, { quest("w") })).to.equal(false)
		end)
	end)

	describe("QuestRules.count", function()
		it("puts one wash's finished quests and the crate in one notice", function()
			local a: QuestRules.Quest =
				{ id = "a", text = "Wash 5 cats", goal = 5, coins = 40, counts = "washed" }
			local b: QuestRules.Quest = {
				id = "b",
				text = "Get 3 stars on 20 cats",
				goal = 20,
				coins = 150,
				counts = "threeStars",
			}
			expect(QuestRules.noticeText({}, false)).to.equal(nil)
			expect(QuestRules.noticeText({ a }, false)).to.equal(
				"Quest done: Wash 5 cats! +40 coins"
			)
			expect(QuestRules.noticeText({ a, b }, true)).to.equal(
				"2 quests done! +190 coins. Every weekly quest done! A crate is yours"
			)
			expect(QuestRules.noticeText({}, true)).to.equal(
				"Every weekly quest done! A crate is yours"
			)
		end)

		it(
			"pays a daily quest once when done and the weekly crate once all weekly ones are",
			function()
				local b = book()
				b.daily = { "wash5", "dirty2" }
				local done = {}
				for _ = 1, 5 do
					local finished = QuestRules.count(b, { wash = 1 }, allOn)
					for _, q in finished do
						table.insert(done, q.id)
					end
				end
				expect(table.concat(done, ",")).to.equal("wash5")
				expect(#(QuestRules.count(b, { wash = 1 }, allOn))).to.equal(0) -- paid already
				local crate = false
				for _ = 1, 20 do
					local _, got = QuestRules.count(
						b,
						{ threeStars = 1, special = 1, dirt4 = 1, dirty = 1 },
						allOn
					)
					crate = crate or got
				end
				expect(crate).to.equal(true)
				expect(b.weeklyCrate).to.equal(true)
				local _, again = QuestRules.count(b, { threeStars = 1 }, allOn)
				expect(again).to.equal(false)
			end
		)

		it("opens the book at 6:00 of play, for good", function()
			expect(QuestRules.isOpen(359)).to.equal(false)
			expect(QuestRules.isOpen(360)).to.equal(true)
			expect(QuestRules.isOpen(100000)).to.equal(true)
		end)

		it("has the tuning's pool and weekly list", function()
			expect(#QuestRules.DAILY).to.equal(5)
			expect(#QuestRules.WEEKLY).to.equal(3)
			expect((QuestRules.get("dirty2") :: QuestRules.Quest).coins).to.equal(60)
			expect((QuestRules.get("wStars20") :: QuestRules.Quest).goal).to.equal(20)
		end)

		it("counts only quests that were open in the last send and are done now", function()
			local before = {
				{ id = "a", done = false },
				{ id = "b", done = false },
				{ id = "c", done = true },
			}
			local after = {
				{ id = "a", done = true },
				{ id = "b", done = false },
				{ id = "c", done = true },
				{ id = "d", done = true }, -- new this send (a new day): not a finish
			}
			expect(QuestRules.newlyDone(before, after)).to.equal(1)
			expect(QuestRules.newlyDone({}, after)).to.equal(0)
			expect(QuestRules.newlyDone(after, after)).to.equal(0)
		end)
	end)
end
