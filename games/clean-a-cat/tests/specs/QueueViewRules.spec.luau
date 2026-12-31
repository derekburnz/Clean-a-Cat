--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QueueViewRules = require(Shared:WaitForChild("QueueViewRules"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))

return function()
	describe("QueueViewRules.clean", function()
		it("keeps a line of real cats, front first", function()
			local line = QueueViewRules.clean({ "Muffin", "Marble" })
			expect(#line).to.equal(2)
			expect(line[1]).to.equal("Muffin")
			expect(line[2]).to.equal("Marble")
		end)

		it(
			"stops at anything that is not a real cat and never runs past the line's size",
			function()
				expect(#QueueViewRules.clean(nil)).to.equal(0)
				expect(#QueueViewRules.clean("Muffin")).to.equal(0)
				expect(#QueueViewRules.clean({ "Muffin", "Nobody", "Tux" })).to.equal(1)
				expect(#QueueViewRules.clean({ "Muffin", 7 })).to.equal(1)
				local long = {}
				for index = 1, SpaRules.MAX_QUEUE + 3 do
					long[index] = "Muffin"
				end
				-- the longest a bench can be (benchGrow); the server sends its own length
				expect(#QueueViewRules.clean(long)).to.equal(SpaRules.MAX_QUEUE)
			end
		)
	end)

	describe("QueueViewRules.cards", function()
		it("makes one card per customer with its rarity and place", function()
			local cards = QueueViewRules.cards({ "Muffin", "Marble" }, {})
			expect(#cards).to.equal(2)
			expect(cards[1].place).to.equal(1)
			expect(cards[1].rarity).to.equal("Common")
			expect(cards[2].place).to.equal(2)
			expect(cards[2].rarity).to.equal("Rare")
		end)

		it("marks a cat new until it has been washed", function()
			expect(QueueViewRules.cards({ "Tux" }, {})[1].isNew).to.equal(true)
			local washed = { Tux = { washed = true, resident = false } }
			expect(QueueViewRules.cards({ "Tux" }, washed)[1].isNew).to.equal(false)
		end)
	end)

	describe("QueueViewRules.canPick", function()
		it("never offers the front, and only while the server would take the pick", function()
			expect(QueueViewRules.canPick(1, true, true)).to.equal(false)
			expect(QueueViewRules.canPick(2, true, true)).to.equal(true)
			expect(QueueViewRules.canPick(SpaRules.QUEUE_SIZE, true, true)).to.equal(true)
			expect(QueueViewRules.canPick(SpaRules.QUEUE_SIZE + 1, true, true)).to.equal(false)
			expect(QueueViewRules.canPick(2, false, true)).to.equal(false)
			expect(QueueViewRules.canPick(2, true, false)).to.equal(false)
		end)

		it("takes picks up to the bench's size when it has grown (benchGrow)", function()
			expect(QueueViewRules.canPick(5, true, true, 5)).to.equal(true)
			expect(QueueViewRules.canPick(6, true, true, 5)).to.equal(false)
			expect(SpaRules.benchSize(5, true)).to.equal(5)
			expect(SpaRules.benchSize(5, false)).to.equal(SpaRules.QUEUE_SIZE)
			expect(SpaRules.benchSize(nil, true)).to.equal(SpaRules.QUEUE_SIZE)
			expect(SpaRules.benchSize(99, true)).to.equal(SpaRules.MAX_QUEUE)
			expect(SpaRules.benchSize(0 / 0, true)).to.equal(SpaRules.QUEUE_SIZE)
		end)

		it(
			"holds 1 customer in the tutorial until 2:00 of play, then 2, until 2:45 (tutorialBench)",
			function()
				expect(SpaRules.tutorialBench(0)).to.equal(1)
				-- the first customer is served at about 1:00: play time decides, so the line stays at 1
				expect(SpaRules.tutorialBench(60)).to.equal(1)
				expect(SpaRules.tutorialBench(119)).to.equal(1)
				expect(SpaRules.tutorialBench(120)).to.equal(2)
				expect(SpaRules.tutorialBench(164)).to.equal(2)
				expect(SpaRules.tutorialBench(165)).to.equal(nil) -- the tutorial is over: the bench's own size
				expect(SpaRules.tutorialBench(9999)).to.equal(nil)
			end
		)
	end)
end
