--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestCardViewRules = require(Shared:WaitForChild("QuestCardViewRules"))
local QuestRules = require(Shared:WaitForChild("QuestRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

return function()
	describe("QuestCardViewRules (questCards, issue 4750)", function()
		it("counts down to the moment SaveSchema.day turns, in any time zone", function()
			local now = 1798414364
			for _, tz in { -12, -5, 0, 9, 14 } do
				local ends = QuestCardViewRules.dayEnds(now, tz)
				local save: any = { quests = { tz = tz } }
				local today = SaveSchema.day(save, now)
				expect(SaveSchema.day(save, ends - 1)).to.equal(today)
				expect(SaveSchema.day(save, ends)).to.equal(today + 1)
				expect(ends - now <= 86400).to.equal(true)
			end
		end)

		it("counts down to the moment QuestRules.week turns", function()
			for _, now in { 1798414364, 1798416000, 1798848000 } do
				local ends = QuestCardViewRules.weekEnds(now)
				expect(QuestRules.week(ends - 1)).to.equal(QuestRules.week(now))
				expect(QuestRules.week(ends)).to.equal(QuestRules.week(now) + 1)
			end
		end)

		it("says the time as a clock under a day and in days over one", function()
			expect(QuestCardViewRules.left(86107, 0)).to.equal("23:55:07")
			expect(QuestCardViewRules.left(65, 0)).to.equal("0:01:05")
			expect(QuestCardViewRules.left(3 * 86400 + 4 * 3600 + 5, 0)).to.equal("3d 4h")
			expect(QuestCardViewRules.left(10, 10)).to.equal(nil)
		end)

		it("takes only a real time from the server", function()
			expect(QuestCardViewRules.cleanEnds(1798434000)).to.equal(1798434000)
			expect(QuestCardViewRules.cleanEnds(nil)).to.equal(nil)
			expect(QuestCardViewRules.cleanEnds("soon")).to.equal(nil)
			expect(QuestCardViewRules.cleanEnds(0 / 0)).to.equal(nil)
			expect(QuestCardViewRules.cleanEnds(-5)).to.equal(nil)
		end)

		it("colours a card by the coins it pays", function()
			expect(QuestCardViewRules.size(50)).to.equal("easy")
			expect(QuestCardViewRules.size(60)).to.equal("gold")
			expect(QuestCardViewRules.size(90)).to.equal("blue")
			expect(QuestCardViewRules.size(300)).to.equal("red")
		end)

		it("puts the rarest card colour first (questRarity, issue 5172)", function()
			local function order(ids: { string }): string
				local list = {}
				for _, id in ids do
					local q: any = QuestRules.get(id)
					table.insert(list, {
						id = id,
						text = q.text,
						goal = q.goal,
						progress = 0,
						coins = q.coins,
						weekly = false,
						done = id == "special1",
					})
				end
				local out = {}
				for _, entry in QuestCardViewRules.byRarity(list) do
					table.insert(out, entry.id)
				end
				return table.concat(out, " ")
			end
			-- Derek's picture: the gold card goes over the blue one that pays more; equal ones keep their order
			expect(order({ "wash10", "special1", "early2", "bow3" })).to.equal(
				"special1 wash10 early2 bow3"
			)
			expect(order({ "bow3", "wash5", "dirty2", "wStars20", "dirt4x2" })).to.equal(
				"wStars20 dirt4x2 dirty2 wash5 bow3"
			)
		end)

		it("keeps every quest's number in its short words", function()
			for _, list in { QuestRules.DAILY, QuestRules.DAILY_MORE, QuestRules.WEEKLY } do
				for _, q in list do
					local say = QuestCardViewRules.say(q.id, q.text)
					expect(say:find(tostring(q.goal), 1, true) ~= nil).to.equal(true)
					expect(#say <= 24).to.equal(true)
				end
			end
			expect(QuestCardViewRules.say("newOne", "Do a new thing")).to.equal("Do a new thing")
		end)

		it("writes amounts with commas", function()
			expect(QuestCardViewRules.amount(50)).to.equal("50")
			expect(QuestCardViewRules.amount(300)).to.equal("300")
			expect(QuestCardViewRules.amount(20000)).to.equal("20,000")
			expect(QuestCardViewRules.amount(1234567)).to.equal("1,234,567")
		end)

		it("puts the lists side by side only where a card's words fit", function()
			local function want(least: number, most: number, width: number, two: boolean)
				local gotWidth, gotTwo = QuestCardViewRules.width(900, least, 60, most)
				expect(gotWidth).to.equal(width)
				expect(gotTwo).to.equal(two)
			end
			want(400, 1200, 900, true) -- room to spare
			want(450, 1200, 960, true) -- wider for the words
			want(450, 960, 960, true) -- the screen just holds it
			want(450, 959, 900, false) -- one list
			want(450, 700, 700, false) -- a small phone
		end)
	end)
end
