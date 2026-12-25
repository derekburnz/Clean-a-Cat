--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local WashTidyRules = require(Shared:WaitForChild("WashTidyRules")) :: any
	local BowShowRules = require(Shared:WaitForChild("BowShowRules")) :: any
	local KidWordsRules = require(Shared:WaitForChild("KidWordsRules")) :: any
	local QuestRules = require(Shared:WaitForChild("QuestRules")) :: any
	local WashDraft = require(Shared:WaitForChild("WashDraft")) :: any

	describe("WashTidyRules (washTidy, issue 3893)", function()
		it("keeps the dryer's and both bath pictures drawn, each once", function()
			local function has(name: string): boolean
				return table.find(WashTidyRules.PICTURES, name) ~= nil
			end
			expect(has(KidWordsRules.DRY_ICON)).to.equal(true)
			expect(has(WashDraft.FOAM_ICON)).to.equal(true)
			expect(has("Smell")).to.equal(true)
			local ids = WashTidyRules.pictureIds({
				ShopBuildDryer = "a",
				Sponge = "b",
				Brush = "a",
				Bow = "",
			})
			expect(#ids).to.equal(2)
			expect(ids[1]).to.equal("a")
			expect(ids[2]).to.equal("b")
		end)

		it("draws every bow tier about as wide, and three side by side as before", function()
			for _, width in { 0.82, 0.96, 1.12, 1.15 } do
				local across = width * WashTidyRules.bowScale(1, width)
				expect(across >= 1.45 and across <= 1.5001).to.equal(true)
				expect(WashTidyRules.bowScale(3, width)).to.equal(1)
			end
			expect(WashTidyRules.bowScale(1, 0)).to.equal(1)
			expect(WashTidyRules.bowScale(1, 0 / 0)).to.equal(1)
			expect(WashTidyRules.bowScale(1, 4)).to.equal(1)
		end)

		it("keeps the bow's own colour under the glow, which still pulses", function()
			local strong = WashTidyRules.glow(BowShowRules.bow(false, 0).fill)
			local soft = WashTidyRules.glow(BowShowRules.bow(false, 1).fill)
			expect(strong >= 0.75).to.equal(true)
			expect(soft > strong and soft <= 1).to.equal(true)
		end)

		it("tints the stands' pieces and nothing else of the table", function()
			for _, at in
				{
					Vector3.new(0, -0.645, 0),
					Vector3.new(0, -0.52, -0.2),
					Vector3.new(0, -0.44, 0.2),
				}
			do
				expect(WashTidyRules.isStand(at)).to.equal(true)
			end
			for _, at in
				{
					Vector3.new(0, -0.78, -0.03), -- the table's top
					Vector3.new(0, -0.96, -0.03),
					Vector3.new(0.55, -1.91, -0.05), -- the towel on the shelf
					Vector3.new(1.25, -0.645, 0), -- the next stand, from this spot
				}
			do
				expect(WashTidyRules.isStand(at)).to.equal(false)
			end
		end)

		it(
			"holds a finished quest's line while the recap card shows, and no other notice",
			function()
				local one = { id = "a", text = "Wash 3 cats", coins = 60 }
				local line = QuestRules.noticeText({ one }, false)
				local two = QuestRules.noticeText({ one, one }, false)
				expect(WashTidyRules.noticeWaits(line, true, true)).to.equal(true)
				expect(WashTidyRules.noticeWaits(two, true, true)).to.equal(true)
				expect(WashTidyRules.noticeWaits(line, false, true)).to.equal(false)
				expect(WashTidyRules.noticeWaits(line, true, false)).to.equal(false)
				expect(WashTidyRules.noticeWaits("Out of stock", true, true)).to.equal(false)
			end
		)
	end)
end
