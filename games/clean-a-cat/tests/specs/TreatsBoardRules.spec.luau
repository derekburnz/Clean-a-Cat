--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TreatsBoardRules = require(Shared:WaitForChild("TreatsBoardRules"))

return function()
	local function allOn(_: string): boolean
		return true
	end

	describe("TreatsBoardRules (issue 1772, switch treatsBoard)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[TreatsBoardRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, TreatsBoardRules.FLAG) ~= nil).to.equal(true)
		end)

		it("shows only with both switches and once the card has started", function()
			expect(TreatsBoardRules.shown(allOn, nil, 0)).to.equal(false)
			expect(TreatsBoardRules.shown(allOn, 1, 0)).to.equal(true)
			expect(TreatsBoardRules.shown(allOn, nil, 3)).to.equal(true)
			for _, off in { TreatsBoardRules.FLAG, CheckinRules.FLAG } do
				expect(TreatsBoardRules.shown(function(flag: string): boolean
					return flag ~= off
				end, 1, 0)).to.equal(false)
			end
		end)

		it("marks today, next and taken days like the card", function()
			expect(TreatsBoardRules.look(3, 3, 2)).to.equal("today")
			expect(TreatsBoardRules.look(4, 3, 2)).to.equal("next")
			expect(TreatsBoardRules.look(1, 3, 2)).to.equal("got")
			expect(TreatsBoardRules.look(6, 3, 2)).to.equal("plain")
			-- nothing waits: the next day played is marked
			expect(TreatsBoardRules.look(3, nil, 2)).to.equal("next")
			-- a fresh card after day 7: nothing shows taken
			expect(TreatsBoardRules.look(5, 1, 7)).to.equal("plain")
			expect(TreatsBoardRules.look(2, 1, 7)).to.equal("next")
			expect(TreatsBoardRules.nextDay(7, 6)).to.equal(nil)
		end)

		it("shows the same seven rewards as the card, each taken day the card ticks", function()
			for _, case in { { 3, 2 }, { 1, 7 }, { 7, 6 } } do
				local ready, days = case[1], case[2]
				for _, tile in CheckinViewRules.tiles(ready, days) do
					local look = TreatsBoardRules.look(tile.day, ready, days)
					expect(look == "got").to.equal(tile.got)
					expect(look == "today").to.equal(tile.today)
				end
			end
			expect(#CheckinViewRules.tiles(1, 0)).to.equal(CheckinRules.DAYS)
		end)

		it("claims through the card when a day waits, else opens the card", function()
			expect(TreatsBoardRules.tap(2)).to.equal("claim")
			expect(TreatsBoardRules.tap(nil)).to.equal("open")
		end)

		it("draws counts only, never words", function()
			expect(TreatsBoardRules.count("50")).to.equal("50")
			expect(TreatsBoardRules.count("1,500")).to.equal("1,500")
			expect(TreatsBoardRules.count("x2")).to.equal("x2")
			expect(TreatsBoardRules.count("Good crate")).to.equal("")
			expect(TreatsBoardRules.count("Star crate +1500")).to.equal("")
		end)
	end)
end
