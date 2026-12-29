--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CrateNoteRules = require(Shared:WaitForChild("CrateNoteRules")) :: any
	local BellSwapRules = require(Shared:WaitForChild("BellSwapRules")) :: any
	local FreeRewardRules = require(Shared:WaitForChild("FreeRewardRules")) :: any
	local GroupCratesRules = require(Shared:WaitForChild("GroupCratesRules")) :: any

	describe("CrateNoteRules (crateNotes, issue 5137)", function()
		it("says how many of which crate", function()
			expect(CrateNoteRules.text(1, "Royal Crate")).to.equal("+1 Royal Crate")
			expect(CrateNoteRules.text(3, "Bubble Crate")).to.equal("+3 Bubble Crates")
		end)

		it("counts only what came after the first count of the visit", function()
			expect(CrateNoteRules.more(nil, 4)).to.equal(0)
			expect(CrateNoteRules.more(0, 1)).to.equal(1)
			expect(CrateNoteRules.more(2, 5)).to.equal(3)
			expect(CrateNoteRules.more(5, 4)).to.equal(0)
			expect(CrateNoteRules.more(5, nil)).to.equal(0)
		end)

		it("joins the same crate and keeps the order", function()
			local list = {}
			CrateNoteRules.join(list, "good", 1)
			CrateNoteRules.join(list, "normal", 1)
			CrateNoteRules.join(list, "good", 2)
			expect(#list).to.equal(2)
			expect(list[1].kind).to.equal("good")
			expect(list[1].count).to.equal(3)
		end)

		it("takes back the crate a gift's roll shows", function()
			local list = { { kind = "good", count = 2 }, { kind = "normal", count = 1 } }
			expect(CrateNoteRules.take(list, "normal", 1)).to.equal(true)
			expect(#list).to.equal(1)
			expect(CrateNoteRules.take(list, "good", 1)).to.equal(true)
			expect(list[1].count).to.equal(1)
			expect(CrateNoteRules.take(list, "gift", 1)).to.equal(false)
		end)

		it("knows every notice that only tells of a crate", function()
			for _, text in
				{
					"Sherbet left you a crate!",
					"Day 1: Royal Crate!",
					"Day 5: 2 Bubble Crates!",
					"Play gift: Royal Crate!",
					"Main Quest: +1 Cosmetic Crate!",
					"+1 Royal Crate",
					"A crate is yours! Tap it to open",
					"3 crates are yours! Tap one to open",
					"Your gift crate is here! Thank you for joining us",
					"You got a crate! Open it in Pets",
					"Thanks for joining! You got 3 gift crates",
					FreeRewardRules.playText(true),
					GroupCratesRules.topUpText(2),
				}
			do
				expect(`{text}: {CrateNoteRules.sortOf(text, "info")}`).to.equal(`{text}: only`)
			end
		end)

		it("keeps the words of a notice that gives more than the crate", function()
			for _, text in
				{
					"+500 coins! A Bubble Crate. New title: Bubble Pro",
					"Day 6: 500 coins + Cosmetic Crate!",
					"4 rewards are yours! 300 coins, 2 Royal Crates",
					"Thanks for joining! You got 3 gift crates, 150 coins and 2x wash coins for 10 minutes",
					"Welcome back! A free Bubble Crate is waiting in your Pets.",
				}
			do
				expect(`{text}: {CrateNoteRules.sortOf(text, "info")}`).to.equal(`{text}: more`)
			end
			local swap = BellSwapRules.text({ crates = 2, coins = 100 })
			expect(CrateNoteRules.sortOf(swap, "info")).to.never.equal("only")
		end)

		it("leaves every other notice alone", function()
			for _, text in
				{
					"You got Mochi! Common, +5% on your tips",
					"Fish Tank from the Decor Crate is yours!",
					"Starter pack: 3 Royal Crates and Mocha are yours!",
					"Day 2: 200 coins!",
					"+80 coins!",
				}
			do
				expect(CrateNoteRules.sortOf(text, "info")).to.equal(nil)
			end
			expect(CrateNoteRules.sortOf("No crate to open", "warning")).to.equal(nil)
		end)

		it("stands under what shares its column, and only that", function()
			local card = { left = 660, top = 130, right = 820, bottom = 200 }
			local pile = { left = 540, top = 60, right = 625, bottom = 260 }
			expect(CrateNoteRules.topUnder({ card, pile }, 640, 824, 100, 8)).to.equal(208)
			expect(CrateNoteRules.topUnder({ card, pile }, 600, 824, 100, 8)).to.equal(268)
			expect(CrateNoteRules.topUnder({}, 600, 824, 100, 8)).to.equal(100)
		end)

		it("goes left of a full right edge", function()
			local free = { right = 824, top = 117 }
			local card = { left = 635, top = 130, right = 828, bottom = 190 }
			local ad = { left = 685, top = 195, right = 828, bottom = 300 }
			local right, top = CrateNoteRules.spot({ card }, free, 195, 35, 300, 8)
			expect(right).to.equal(824)
			expect(top).to.equal(198)
			right, top = CrateNoteRules.spot({ card, ad }, free, 195, 35, 300, 8)
			expect(right).to.equal(627)
			expect(top).to.equal(117)
		end)

		it("shows as many as fit, one at least", function()
			expect(CrateNoteRules.rows(200, 300, 35)).to.equal(2)
			expect(CrateNoteRules.rows(290, 300, 35)).to.equal(1)
			expect(CrateNoteRules.rows(100, 900, 35)).to.equal(CrateNoteRules.MOST)
		end)
	end)
end
