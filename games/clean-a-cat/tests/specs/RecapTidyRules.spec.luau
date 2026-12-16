--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapCalmRules = require(Shared:WaitForChild("RecapCalmRules"))
local RecapMiddleRules = require(Shared:WaitForChild("RecapMiddleRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local RecapTidyRules = require(Shared:WaitForChild("RecapTidyRules"))

return function()
	describe("RecapTidyRules", function()
		it("is off by default (issue 3242)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapTidyRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapTidyRules.FLAG) ~= nil).to.equal(true)
		end)

		it("needs recapMiddle and recapCalm too", function()
			local function only(...: string): (string) -> boolean
				local names = { ... }
				return function(name: string): boolean
					return table.find(names, name) ~= nil
				end
			end
			expect(RecapTidyRules.on(only("recapTidy", "recapMiddle", "recapCalm"))).to.equal(true)
			expect(RecapTidyRules.on(only("recapTidy", "recapMiddle"))).to.equal(false)
			expect(RecapTidyRules.on(only("recapTidy", "recapCalm"))).to.equal(false)
			expect(RecapTidyRules.on(only("recapMiddle", "recapCalm"))).to.equal(false)
		end)

		it("gives the doubled tip row short words (issue 3249)", function()
			-- the long words are the ones RecapRules.rows writes for a five star wash
			local rows = RecapRules.rows({
				cat = "Cotton",
				rarity = "Common",
				coins = 8,
				tip = 4,
				bonus = 0,
				stars = 5,
				score = 5,
				isNew = false,
				full = true,
			} :: any)
			local tip: string? = nil
			for _, row in rows do
				if row.key == "tip" then
					tip = row.say
				end
			end
			expect(tip).to.equal(RecapTidyRules.TIP_LONG)
			expect(RecapTidyRules.say("tip", RecapTidyRules.TIP_LONG)).to.equal("Happy tip x2")
			expect(RecapTidyRules.say("tip", "Happy owner tip")).to.equal("Happy owner tip")
			expect(RecapTidyRules.say("bonus", RecapTidyRules.TIP_LONG)).to.equal(
				RecapTidyRules.TIP_LONG
			)
		end)

		it("leaves a row that fits as it is", function()
			local say, value, room, fits = RecapTidyRules.fitRow(300, 24, 8, 19, 100, 22, 40, 0.8)
			expect(say).to.equal(19)
			expect(value).to.equal(22)
			expect(fits).to.equal(true)
			expect(room).to.equal(300 - 24 - 8 - 8 / 0.8 - 2 - 40 * RecapTidyRules.SLACK)
		end)

		it("shrinks only the words when a little is enough", function()
			-- the words need 240, the room after the amount is 208: 87% of their size
			local say, value, room, fits = RecapTidyRules.fitRow(300, 24, 8, 20, 200, 22, 40, 0.8)
			expect(value).to.equal(22)
			expect(fits).to.equal(true)
			expect(say < 20 and say >= 20 * RecapTidyRules.KEEP).to.equal(true)
			expect(200 * RecapTidyRules.SLACK * say / 20 <= room + 0.001).to.equal(true)
		end)

		it("shrinks the words and the amount together past that", function()
			local say, value, room, fits = RecapTidyRules.fitRow(300, 24, 8, 20, 260, 22, 60, 1)
			expect(fits).to.equal(true)
			expect(say < 20 * RecapTidyRules.KEEP).to.equal(true)
			expect(value < 22).to.equal(true)
			local slack = RecapTidyRules.SLACK
			-- both fit the row's inside with the gap kept
			expect(260 * slack * say / 20 + 60 * slack * value / 22 <= 300 - 24 - 8 - 8 - 2 + 0.001).to.equal(
				true
			)
			expect(260 * slack * say / 20 <= room + 0.001).to.equal(true)
		end)

		it("never draws under the floor: words still too long are cut at their room", function()
			local floor = RecapTidyRules.TEXT_FLOOR / 0.75
			local say, value, room, fits = RecapTidyRules.fitRow(200, 24, 8, 19, 400, 22, 80, 0.75)
			expect(fits).to.equal(false)
			expect(say).to.equal(floor)
			expect(value).to.equal(floor)
			expect(room > 0).to.equal(true)
			-- words already under the floor are not made bigger
			local small = RecapTidyRules.fitRow(200, 24, 8, 10, 400, 10, 80, 0.75)
			expect(small).to.equal(10)
		end)

		it("shares a line by what each row needs", function()
			-- both fit a half: halves, so the rows line up
			expect(RecapTidyRules.pairSplit(600, 250, 300)).to.equal(300)
			-- long words beside short ones: the long row takes its need from the other's spare room
			expect(RecapTidyRules.pairSplit(600, 380, 200)).to.equal(380)
			expect(RecapTidyRules.pairSplit(600, 200, 380)).to.equal(220)
			-- both too long: by need
			expect(RecapTidyRules.pairSplit(600, 400, 400)).to.equal(300)
			expect(RecapTidyRules.pairSplit(600, 600, 300)).to.equal(400)
			expect(RecapTidyRules.pairSplit(0, 10, 10)).to.equal(0)
		end)

		it("counts the gap and the slack in a row's need", function()
			local need = RecapTidyRules.rowNeed(52, 200, 50, 0.8)
			expect(need).to.equal(52 + 250 * RecapTidyRules.SLACK + 8 / 0.8 + 2)
		end)

		it("squeezes five lines of rows into the frame's four", function()
			-- a phone's frame: four rows of 34 with gaps of 6
			local room = 4 * 34 + 3 * 6
			expect(RecapTidyRules.rowHeight(4, room, 4, 34)).to.equal(34)
			local row = RecapTidyRules.rowHeight(5, room, 2, 34)
			expect(row < 34 and row >= RecapTidyRules.ROW_MIN).to.equal(true)
			expect(5 * row + 4 * 2 <= room).to.equal(true)
			-- too many lines: the least height, and the card is scaled to the room instead
			expect(RecapTidyRules.rowHeight(9, room, 2, 34)).to.equal(RecapTidyRules.ROW_MIN)
			expect(RecapTidyRules.rowHeight(0, room, 2, 34)).to.equal(34)
		end)

		it("grows the card on a tablet and a TV, one scale for every card", function()
			local ref = RecapCalmRules.refHeight(72, 22, 60, 40, 64)
			-- an iPad Pro (1366 x 966 under the top bar): held by the widest card's width
			local pro = RecapTidyRules.grow(1.067, 1366, 966, 940, ref)
			expect(pro > 1.067).to.equal(true)
			expect((940 + 2 * RecapMiddleRules.X_OUT) * pro <= RecapTidyRules.WIDE * 1366 + 0.001).to.equal(
				true
			)
			expect(ref * pro / 966 >= 0.45).to.equal(true)
			-- a TV: the share of the height
			local tv = RecapTidyRules.grow(1.3, 1920, 1022, 940, ref)
			expect(math.abs(ref * tv / 1022 - RecapTidyRules.SHARE) < 0.001).to.equal(true)
			-- a desktop window where the card has its share already: as it is
			expect(RecapTidyRules.grow(1, 1280, 662, 940, ref)).to.equal(1)
			-- never past the cap
			expect(RecapTidyRules.grow(0.5, 4000, 4000, 940, ref)).to.equal(
				0.5 * RecapTidyRules.GROW_MAX
			)
			expect(RecapTidyRules.grow(0, 1366, 966, 940, ref)).to.equal(0)
		end)

		it("scales a card taller than its frame to the room", function()
			expect(RecapTidyRules.fitTall(0.8, 300, 400)).to.equal(0.8)
			local scale = RecapTidyRules.fitTall(0.8, 500, 332)
			expect(scale < 0.8).to.equal(true)
			expect(
				(500 + 2 * RecapMiddleRules.X_OUT) * scale
					<= 332 - 2 * RecapMiddleRules.EDGE + 0.001
			).to.equal(true)
			expect(RecapTidyRules.fitTall(0, 500, 332)).to.equal(0)
		end)
	end)
end
