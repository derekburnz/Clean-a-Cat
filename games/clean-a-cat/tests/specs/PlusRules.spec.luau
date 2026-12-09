--!strict
return function()
	local PlusRules = require(game:GetService("ReplicatedStorage").Shared.PlusRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local RecapRules = require(game:GetService("ReplicatedStorage").Shared.RecapRules)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

	describe("PlusRules (plusPerks, issue 2531)", function()
		it("sits behind a switch that starts off, with its remote listed", function()
			expect(table.find(LiveFlags.KEYS, PlusRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[PlusRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, PlusRules.REMOTE)).to.be.ok()
			expect(table.find(LiveFlags.KEYS, "topIconRow")).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT.topIconRow).to.equal(true)
		end)

		it("gives a member a tenth more on a hand wash, and nobody else anything", function()
			expect(PlusRules.coinExtra(100, true, true)).to.equal(10)
			expect(PlusRules.coinExtra(45, true, true)).to.equal(5) -- 4.5 rounds up
			expect(PlusRules.coinExtra(100, false, true)).to.equal(0)
			expect(PlusRules.coinExtra(100, true, false)).to.equal(0)
		end)

		it("pays nothing on a broken pay", function()
			for _, coins in { 0, -5, 0 / 0, math.huge } do
				expect(PlusRules.coinExtra(coins, true, true)).to.equal(0)
			end
		end)

		it(
			"opens the prompt only for a non-member, with the switch on, once each PROMPT_SECONDS",
			function()
				expect(PlusRules.mayPrompt(true, false, nil, 100)).to.equal(true)
				expect(PlusRules.mayPrompt(false, false, nil, 100)).to.equal(false)
				expect(PlusRules.mayPrompt(true, true, nil, 100)).to.equal(false)
				expect(PlusRules.mayPrompt(true, false, 95, 100)).to.equal(false)
				expect(PlusRules.mayPrompt(true, false, 100 - PlusRules.PROMPT_SECONDS, 100)).to.equal(
					true
				)
			end
		)

		it("puts the gold + before a member's name only", function()
			expect(PlusRules.prefix("Sam:", false)).to.equal("Sam:")
			expect(PlusRules.prefix("Sam:", true)).to.equal(PlusRules.CHAT_TAG .. "Sam:")
		end)

		it("lists every perk with a picture and short words", function()
			expect(#PlusRules.PERKS >= 1).to.equal(true)
			for _, perk in PlusRules.PERKS do
				expect(#perk.icon > 0).to.equal(true)
				expect(#perk.big > 0 and #perk.big <= 8).to.equal(true)
				expect(#perk.say > 0 and #perk.say <= 24).to.equal(true)
			end
		end)

		it("shows the members' coins as their own recap line, counted in the total", function()
			local recap = RecapRules.clean({
				cat = "Whiskers",
				rarity = "Common",
				coins = 50,
				tip = 0,
				bonus = 0,
				stars = 1,
				plus = 5,
			})
			expect(recap).to.be.ok()
			local r = recap :: any
			expect(r.plus).to.equal(5)
			expect(RecapRules.total(r)).to.equal(55)
			local found = false
			for _, row in RecapRules.rows(r) do
				if row.key == "plus" then
					found = row.value == 5 and row.say == PlusRules.RECAP_LINE
				end
			end
			expect(found).to.equal(true)
			expect(RecapRules.clean({
				cat = "Whiskers",
				rarity = "Common",
				coins = 50,
				tip = 0,
				bonus = 0,
				stars = 1,
				plus = -1,
			})).to.equal(nil)
		end)
	end)
end
