--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayGiftBoardRules = require(Shared:WaitForChild("PlayGiftBoardRules"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))

return function()
	local steps = PlayGiftRules.STEPS

	describe("PlayGiftBoardRules.cards", function()
		it("counts every gift down on a fresh day, the first as next", function()
			local cards = PlayGiftBoardRules.cards(steps[1].at - 30, 0)
			expect(#cards).to.equal(#steps)
			expect(cards[1].state).to.equal("next")
			expect(cards[1].left).to.equal(30)
			expect(cards[2].state).to.equal("later")
			expect(cards[2].left).to.equal(steps[2].at - steps[1].at + 30)
			expect(cards[1].minutes).to.equal(steps[1].at // 60)
		end)

		it(
			"gives one Claim, on the next gift in order, and Ready on the later ones whose time came",
			function()
				local cards = PlayGiftBoardRules.cards(steps[3].at, 0)
				expect(cards[1].state).to.equal("claim")
				expect(cards[2].state).to.equal("ready")
				expect(cards[3].state).to.equal("ready")
				expect(cards[4].state).to.equal("next")
				expect(cards[5].state).to.equal("later")
				expect(cards[1].left).to.equal(0)
			end
		)

		it("marks taken gifts and moves the Claim on", function()
			local cards = PlayGiftBoardRules.cards(steps[3].at, 2)
			expect(cards[1].state).to.equal("taken")
			expect(cards[2].state).to.equal("taken")
			expect(cards[3].state).to.equal("claim")
		end)

		it("reads a broken clock as zero", function()
			local cards = PlayGiftBoardRules.cards(0 / 0, 0)
			expect(cards[1].state).to.equal("next")
			expect(cards[1].left).to.equal(steps[1].at)
		end)
	end)

	describe("PlayGiftBoardRules.words", function()
		it("names every gift, with a number or a kind over what it is", function()
			expect(PlayGiftBoardRules.words(1).title[1]).to.equal("50 coins")
			expect(PlayGiftBoardRules.words(1).amount[1]).to.equal("50")
			expect(PlayGiftBoardRules.words(2).title[1]).to.equal("6 supplies")
			expect(PlayGiftBoardRules.words(2).amount[1]).to.equal("x6")
			for index in steps do
				local words = PlayGiftBoardRules.words(index)
				for _, list in { words.title, words.amount, words.thing } do
					expect(#list > 0 and list[#list] ~= "").to.equal(true)
				end
			end
			expect(PlayGiftBoardRules.words(5).thing[1]).to.equal("Crate")
		end)

		it("reads a gift that is not there as no words", function()
			expect(PlayGiftBoardRules.words(99).title[1]).to.equal("")
		end)
	end)

	describe("PlayGiftBoardRules.pressed", function()
		local views = PlayGiftBoardRules.cards(steps[3].at, 0)

		it("shows only the pressed gift as taken, and every waiting one for Claim all", function()
			local one = PlayGiftBoardRules.pressed(views, true, false)
			expect(one[1].state).to.equal("taken")
			expect(one[2].state).to.equal("ready")
			local all = PlayGiftBoardRules.pressed(views, true, true)
			expect(all[3].state).to.equal("taken")
			expect(all[4].state).to.equal("next")
			expect(views[1].state).to.equal("claim")
		end)

		it("changes nothing once no press waits", function()
			expect(PlayGiftBoardRules.pressed(views, false, true)).to.equal(views)
		end)
	end)

	describe("PlayGiftBoardRules.strip", function()
		it("counts down to the next gift and fills the bar from the last one", function()
			local half = (steps[1].at + steps[2].at) / 2
			local strip = PlayGiftBoardRules.strip(half, 1)
			expect(strip.waiting).to.equal(0)
			expect(strip.nextIn).to.equal(steps[2].at - half)
			expect(strip.fill).to.be.near(0.5, 1e-6)
			expect(strip.done).to.equal(false)
		end)

		it("has no countdown while gifts wait, and a full bar", function()
			local strip = PlayGiftBoardRules.strip(steps[2].at, 0)
			expect(strip.waiting).to.equal(2)
			expect(strip.nextIn).to.equal(nil)
			expect(strip.fill).to.equal(1)
		end)

		it("is done once every gift is taken", function()
			local strip = PlayGiftBoardRules.strip(steps[#steps].at + 5, #steps)
			expect(strip.done).to.equal(true)
			expect(strip.waiting).to.equal(0)
			expect(strip.nextIn).to.equal(nil)
		end)
	end)

	describe("PlayGiftBoardRules.comeBack", function()
		it("grays out only when every gift is taken and the switch is on", function()
			expect(PlayGiftBoardRules.comeBack(true, true)).to.equal(true)
			expect(PlayGiftBoardRules.comeBack(true, false)).to.equal(false)
			expect(PlayGiftBoardRules.comeBack(false, true)).to.equal(false)
		end)
	end)

	describe("PlayGiftBoardRules.what", function()
		it("says each gift short, a crate as Crate", function()
			expect(PlayGiftBoardRules.what(1)).to.equal("50")
			expect(PlayGiftBoardRules.what(#steps)).to.equal("Crate")
			expect(PlayGiftBoardRules.what(99)).to.equal("")
		end)
	end)

	describe("PlayGiftBoardRules.played", function()
		it("says minutes and seconds, and hours past an hour", function()
			expect(PlayGiftBoardRules.played(0)).to.equal("0:00")
			expect(PlayGiftBoardRules.played(245)).to.equal("4:05")
			expect(PlayGiftBoardRules.played(3725)).to.equal("1:02:05")
			expect(PlayGiftBoardRules.played(-5)).to.equal("0:00")
		end)
	end)

	describe("PlayGiftBoardRules.pending", function()
		it("waits for the server until the count moves or the time runs out", function()
			expect(PlayGiftBoardRules.pending(nil, nil, 0, 10)).to.equal(false)
			expect(PlayGiftBoardRules.pending(10, 2, 2, 10.5)).to.equal(true)
			expect(PlayGiftBoardRules.pending(10, 2, 3, 10.5)).to.equal(false)
			expect(PlayGiftBoardRules.pending(10, 2, 2, 10 + PlayGiftBoardRules.PENDING_SECONDS)).to.equal(
				false
			)
		end)
	end)
end
