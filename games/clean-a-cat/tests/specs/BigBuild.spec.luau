--!strict
-- bigBuild (issue 3355): a Build row's button sized from its row, never under the tap floor, never over the name.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))

	local function wordWide(size: number): number
		return size * 2.6 -- about "Build" in the game's font
	end

	describe("BuildViewRules.bigButton", function()
		it("is clearly bigger than the old button on a full and a short row", function()
			local full = BuildViewRules.bigButton(120, 56, 22, wordWide, 578)
			expect(full.height > 56).to.equal(true)
			expect(full.height <= 110).to.equal(true)
			expect(full.text > 22).to.equal(true)
			expect(full.width >= full.height * 1.9 - 1).to.equal(true)
			local short = BuildViewRules.bigButton(92, 52, 20, wordWide, 554)
			expect(short.height > 52).to.equal(true)
			expect(short.height <= 82).to.equal(true)
		end)

		it("never goes under the tap floor", function()
			local tight = BuildViewRules.bigButton(60, 59, 20, wordWide, 400)
			expect(tight.height >= 59).to.equal(true)
		end)

		it("leaves the name most of the row, unless the words need more", function()
			local narrow = BuildViewRules.bigButton(120, 56, 22, wordWide, 300)
			expect(narrow.width <= math.max(126, math.ceil(wordWide(narrow.text)) + 24)).to.equal(
				true
			)
			local long = BuildViewRules.bigButton(120, 56, 22, function(size: number): number
				return size * 12
			end, 300)
			expect(long.width >= math.ceil(long.text * 12) + 24).to.equal(true)
		end)
	end)
end
