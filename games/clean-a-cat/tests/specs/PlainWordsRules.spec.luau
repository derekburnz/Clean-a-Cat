--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules")) :: any
	local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules")) :: any
	local CrateRules = require(Shared:WaitForChild("CrateRules")) :: any
	local CrateViewRules = require(Shared:WaitForChild("CrateViewRules")) :: any
	local FavouriteAskRules = require(Shared:WaitForChild("FavouriteAskRules")) :: any
	local GiftRules = require(Shared:WaitForChild("GiftRules")) :: any
	local GiftViewRules = require(Shared:WaitForChild("GiftViewRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
	local NotifyAskRules = require(Shared:WaitForChild("NotifyAskRules")) :: any
	local ResetRules = require(Shared:WaitForChild("ResetRules")) :: any
	local ShopViewRules = require(Shared:WaitForChild("ShopViewRules")) :: any

	describe("PlainWordsRules (issue 1445)", function()
		it("leaves every line as it was while the switch is off", function()
			expect(PlainWordsRules.say("Verify", false)).to.equal("Verify")
			expect(PlainWordsRules.say(CheckinViewRules.LEAD, false)).to.equal(
				CheckinViewRules.LEAD
			)
			expect(LiveFlags.isOn(PlainWordsRules.FLAG)).to.equal(false)
			expect(PlainWordsRules.now("Want a heads up?")).to.equal("Want a heads up?")
		end)

		it("gives the easier words for the lines still in the game", function()
			-- each of these is the line as its own module has it today: a reworded source line fails here, so the list
			-- cannot go stale without someone seeing it
			local lines = {
				CheckinViewRules.LEAD,
				CrateRules.ODDS_NOTE,
				ShopViewRules.INFO.GoldenSponge.lines[3],
				ShopViewRules.INFO.SecondBuilder.lines[2],
				ResetRules.KICK_TEXT,
				GiftViewRules.VERIFY_WAIT,
				GiftRules.NOT_YET_TEXT,
				NotifyAskRules.BUBBLE.title,
			}
			for _, line in lines do
				local plain = PlainWordsRules.say(line, true)
				expect(plain ~= line).to.equal(true)
				expect(#plain > 0).to.equal(true)
			end
			expect(PlainWordsRules.say("Verify", true)).to.equal("Check")
			expect(PlainWordsRules.say(GiftRules.NOT_YET_TEXT, true)).to.equal(
				"Join the group, then tap Check"
			)
			expect(PlainWordsRules.say(NotifyAskRules.BUBBLE.title, true)).to.equal(
				"Want a reminder?"
			)
		end)

		it("swaps a listed line inside a longer one, and nothing else", function()
			local sum = PlainWordsRules.say(CrateViewRules.SUM_LINE, true)
			expect(sum).to.equal(
				"The chances add up to 100%. You keep your pets. Fuse three of the same to add a star."
			)
			-- a single word is only swapped as a whole line
			expect(PlainWordsRules.say("Verify your email", true)).to.equal("Verify your email")
			expect(PlainWordsRules.say("Wash their cat to earn coins.", true)).to.equal(
				"Wash their cat to earn coins."
			)
			expect(PlainWordsRules.say("", true)).to.equal("")
		end)

		it("swaps the three words inside the lines that hold them", function()
			expect(PlainWordsRules.WORD_COUNT).to.equal(3)
			-- off: as written
			expect(PlainWordsRules.words("Tier 2 to 3 · 150 coins", false)).to.equal(
				"Tier 2 to 3 · 150 coins"
			)
			expect(PlainWordsRules.wordsNow("Favourite")).to.equal("Favourite")
			-- on: the Build window's tier lines
			expect(PlainWordsRules.words("Tier 2 to 3 · 150 coins · +2 to +4 a cat", true)).to.equal(
				"Level 2 to 3 · 150 coins · +2 to +4 a cat"
			)
			expect(PlainWordsRules.words("Tier 4, the best: +8 a cat", true)).to.equal(
				"Level 4, the best: +8 a cat"
			)
			expect(PlainWordsRules.words("Tier 2: +4% tips", true)).to.equal("Level 2: +4% tips")
			-- the favourite ask and the gift board, as their modules have them today
			expect(PlainWordsRules.words(FavouriteAskRules.BUBBLE.line, true)).to.equal(
				"Favorite the spa to find it fast next time."
			)
			expect(PlainWordsRules.words(FavouriteAskRules.BUBBLE.button, true)).to.equal(
				"Favorite"
			)
			local steps = GiftViewRules.steps({
				lit = true,
				favourite = false,
				group = false,
				claimed = false,
			})
			expect(PlainWordsRules.words(steps[1].title, true)).to.equal("Favorite the game")
			expect(PlainWordsRules.words(steps[1].action, true)).to.equal("Favorite")
			-- a helper's stand
			expect(PlainWordsRules.words("Lou works here now, with his own wash stand", true)).to.equal(
				"Lou works here now, with their own wash stand"
			)
			-- and nothing else: a word that only holds one of them stays
			expect(PlainWordsRules.words("Frontier 2", true)).to.equal("Frontier 2")
			expect(PlainWordsRules.words("this own", true)).to.equal("this own")
			expect(PlainWordsRules.words("Wash their cat to earn coins.", true)).to.equal(
				"Wash their cat to earn coins."
			)
		end)

		it("keeps no easier line longer than a toast or a note can hold", function()
			expect(PlainWordsRules.COUNT).to.equal(13)
			-- the shop info card holds lines of at most INFO_WIDTH letters
			for _, line in
				{
					ShopViewRules.INFO.GoldenSponge.lines[3],
					ShopViewRules.INFO.SecondBuilder.lines[2],
				}
			do
				expect(#PlainWordsRules.say(line, true) <= ShopViewRules.INFO_WIDTH).to.equal(true)
			end
		end)
	end)
end
