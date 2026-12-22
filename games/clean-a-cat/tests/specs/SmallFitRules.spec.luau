--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SmallFitRules = require(Shared:WaitForChild("SmallFitRules"))

-- every letter half as wide as it is high
local function measure(text: string, size: number): number
	return #text * size / 2
end

return function()
	describe("SmallFitRules", function()
		it("is off by default (issue 3888)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[SmallFitRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, SmallFitRules.FLAG) ~= nil).to.equal(true)
		end)

		it("keeps the asked size when the words fit", function()
			expect(SmallFitRules.wordSize("Crate", 19, 13, 100, 24, measure)).to.equal(19)
		end)

		it("breaks a long name at its space, both lines inside the box", function()
			local size = SmallFitRules.wordSize("Reindeer antlers", 19, 13, 106, 45, measure)
			expect(size).to.equal(19)
			-- one line's height only: the whole name on it
			local low = SmallFitRules.wordSize("Reindeer antlers", 19, 9, 106, 22, measure)
			expect(low < 19).to.equal(true)
			expect(measure("Reindeer antlers", low) <= 106).to.equal(true)
		end)

		it("shrinks a word that is wider than the box, never breaks it", function()
			local size = SmallFitRules.wordSize("Snowflake collar", 19, 9, 70, 60, measure)
			expect(measure("Snowflake", size) <= 70).to.equal(true)
			expect(measure("Snowflake", size + 1) * SmallFitRules.SLACK > 70).to.equal(true)
		end)

		it("never goes under the least size", function()
			expect(SmallFitRules.wordSize("Snowflake", 19, 13, 10, 10, measure)).to.equal(13)
		end)

		it("puts a gift's amount beside its picture only when the card is too low", function()
			expect(SmallFitRules.beside(160, 20, 60, 24, 28)).to.equal(false)
			expect(SmallFitRules.beside(110, 20, 44, 20, 24)).to.equal(true)
		end)

		it("gives a card the height under the top bar", function()
			local room = SmallFitRules.room(338, 58, 0.75)
			expect(room).to.equal(360)
			expect(room * 0.75 + 58 <= 338).to.equal(true)
			expect(SmallFitRules.room(338, 58, 0)).to.equal(270) -- no scale read yet
		end)

		it("shows fewer rewards where a tile would be too narrow", function()
			expect(SmallFitRules.tiles(600, 6, 1)).to.equal(4)
			expect(SmallFitRules.tiles(330, 6, 0.75)).to.equal(3)
			expect(SmallFitRules.tiles(40, 6, 0.75)).to.equal(1)
		end)
	end)
end
