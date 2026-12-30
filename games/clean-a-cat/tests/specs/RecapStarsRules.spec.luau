--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local RecapStarsRules = require(Shared:WaitForChild("RecapStarsRules"))

local function recapOf(fields: { [string]: any }): RecapRules.Recap
	local recap: { [string]: any } = {
		cat = "Muffin",
		rarity = "Rare",
		coins = 100,
		tip = 10,
		bonus = 0,
		stars = 3,
		isNew = false,
		full = true,
		mascot = false,
	}
	for key, value in fields do
		recap[key] = value
	end
	return recap :: any
end

local function sum(rows: { any }): number
	local total = 0
	for _, row in rows do
		total += row.value
	end
	return total
end

return function()
	describe("RecapStarsRules (issue 4762)", function()
		it("is off by default and stands on the middle card's switches", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapStarsRules.FLAG]).to.equal(true)
			local function only(...: string): (string) -> boolean
				local names = { ... }
				return function(name: string): boolean
					return table.find(names, name) ~= nil
				end
			end
			expect(RecapStarsRules.on(only("recapStars", "recapTidy", "recapMiddle", "recapCalm"))).to.equal(
				true
			)
			expect(RecapStarsRules.on(only("recapStars", "recapMiddle", "recapCalm"))).to.equal(
				false
			)
			expect(RecapStarsRules.on(only("recapTidy", "recapMiddle", "recapCalm"))).to.equal(
				false
			)
		end)

		it("shows a score only for a wash that has one", function()
			expect(RecapStarsRules.score(recapOf({ score = 3, earned = 7 }))).to.equal(3)
			expect(RecapStarsRules.score(recapOf({ score = 5, earned = 31 }))).to.equal(5)
			expect(RecapStarsRules.score(recapOf({}))).to.equal(nil)
			expect(RecapStarsRules.score(recapOf({ score = 3 }))).to.equal(nil)
		end)

		it("joins the small bonuses into one last row and loses no coin", function()
			local recap = recapOf({
				speed = 7,
				early = 12,
				dirt = 30,
				bow = 5,
				bonus = 24,
				friends = 6,
				pass = 80,
				lucky = 90,
				opening = 40,
				plus = 3,
				event = 4,
				day = 2,
				supply = 1,
				score = 3,
				earned = 7,
			})
			local rows = RecapStarsRules.rows(RecapRules.rows(recap))
			expect(#rows).to.equal(7)
			expect(sum(rows)).to.equal(RecapRules.total(recap))
			local last = rows[#rows]
			expect(last.key).to.equal(RecapStarsRules.JOINED)
			expect(last.value).to.equal(12 + 30 + 5 + 24 + 6 + 3 + 4 + 2 + 1)
			expect(#(last.of :: { string })).to.equal(9)
		end)

		it("keeps one small bonus alone under its own name", function()
			local rows = RecapStarsRules.rows(RecapRules.rows(recapOf({ dirt = 30 })))
			expect(#rows).to.equal(3)
			expect(rows[2].key).to.equal("dirt")
			expect(rows[2].say).to.equal("Extra dirty")
			expect(sum(rows)).to.equal(140)
		end)

		it("keeps five stars inside a narrow column", function()
			expect(RecapStarsRules.side(88, 680)).to.equal(88)
			local side = RecapStarsRules.side(112, 400)
			expect(side * 5 + 4 * RecapStarsRules.GAP <= 400).to.equal(true)
		end)

		it(
			"shares the room between lines that fit, and scrolls with half a line in view",
			function()
				local row, scrolls = RecapStarsRules.fit(3, 86, 26)
				expect(scrolls).to.equal(false)
				expect(row * 3 + 2 * RecapStarsRules.LINE_GAP <= 86).to.equal(true)
				-- one line does not stretch over all of it
				expect((RecapStarsRules.fit(1, 126, 40))).to.equal(40 + RecapStarsRules.ROW_MORE)
				for lines = 4, 8 do
					local height, over = RecapStarsRules.fit(lines, 82, 26)
					expect(over).to.equal(true)
					expect(height >= RecapStarsRules.ROW_LEAST).to.equal(true)
					-- what is left under the whole lines is part of a line, never a whole one or nothing
					local step = height + RecapStarsRules.LINE_GAP
					local part = (82 % step) / height
					expect(part > 0.25 and part < 0.8).to.equal(true)
				end
				expect(select(2, RecapStarsRules.fit(0, 82, 26))).to.equal(false)
			end
		)

		it("fades only the cut line, and not at the list's end", function()
			for lines = 4, 8 do
				local room = 82
				local height = RecapStarsRules.fit(lines, room, 26)
				local side = RecapStarsRules.fadeSide(room, height)
				expect(side > 0 and side < height).to.equal(true)
				-- the whole lines and their gaps stand above it
				local step = height + RecapStarsRules.LINE_GAP
				expect((room - side) % step).to.equal(0)
			end
			expect(RecapStarsRules.fadeShow(60, 14)).to.equal(1)
			expect(RecapStarsRules.fadeShow(7, 14)).to.equal(0.5)
			expect(RecapStarsRules.fadeShow(0, 14)).to.equal(0)
			expect(RecapStarsRules.fadeShow(60, 0)).to.equal(0)
		end)

		it("pops the stars one after another, done in just over a second", function()
			expect(RecapStarsRules.popScale(0)).to.equal(0)
			expect(RecapStarsRules.popScale(RecapStarsRules.POP)).to.equal(1)
			expect(RecapStarsRules.popScale(RecapStarsRules.POP * 0.55) > 1.2).to.equal(true)
			for index = 2, 5 do
				expect(RecapStarsRules.popAt(index) > RecapStarsRules.popAt(index - 1)).to.equal(
					true
				)
				expect(RecapStarsRules.pitch(index) > RecapStarsRules.pitch(index - 1)).to.equal(
					true
				)
			end
			expect(RecapStarsRules.popsEnd(5) < 1.2).to.equal(true)
		end)
	end)
end
