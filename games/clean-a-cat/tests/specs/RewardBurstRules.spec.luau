--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local R = require(Shared:WaitForChild("RewardBurstRules"))

	describe("RewardBurstRules", function()
		it("ships behind its switch, off by default", function()
			local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
			expect(LiveFlags.OFF_BY_DEFAULT[R.FLAG]).to.equal(true)
		end)

		it("settles every motion under 1.5 s", function()
			expect(R.SETTLED < 1.5).to.equal(true)
			for _, at in { R.CARD_AT, R.ITEM_AT, R.RAYS_AT, R.HINT_AT } do
				expect(at <= R.SETTLED).to.equal(true)
			end
			expect(R.BURST_AT + R.CONFETTI_LIFE <= R.SETTLED + 0.01).to.equal(true)
			expect(R.BURST_AT + R.SPARKLE_LIFE <= R.SETTLED).to.equal(true)
			expect(R.COUNT_FROM + R.COUNT_SECONDS <= R.SETTLED).to.equal(true)
			expect(R.HOLD_SHORT <= R.HOLD).to.equal(true)
		end)

		it("bounces the card in and rests at 1", function()
			expect(R.cardScale(0)).to.be.near(R.CARD_FROM, 1e-6)
			expect(R.cardScale(R.CARD_PEAK_AT)).to.be.near(R.CARD_PEAK, 1e-6)
			expect(R.cardScale(R.CARD_DIP_AT)).to.be.near(R.CARD_DIP, 1e-6)
			expect(R.cardScale(R.CARD_AT)).to.equal(1)
			expect(R.cardScale(5)).to.equal(1)
		end)

		it("pops the item from nothing, past full size, and settles upright", function()
			expect(R.itemScale(0)).to.equal(0)
			expect(R.itemScale(R.ITEM_PEAK_AT)).to.be.near(R.ITEM_PEAK, 1e-6)
			expect(R.itemScale(R.ITEM_AT)).to.equal(1)
			expect(R.itemTurn(0)).to.equal(-R.WOBBLE)
			expect(R.itemTurn(R.ITEM_AT)).to.equal(0)
			expect(math.abs(R.itemTurn(R.ITEM_AT - 0.01)) < 1).to.equal(true)
		end)

		it("opens the rays from nothing into a slow turn", function()
			expect(R.raysScale(0)).to.equal(0)
			expect(R.raysScale(R.RAYS_AT)).to.equal(1)
			local a = R.raysTurn(2)
			local b = R.raysTurn(3)
			expect(((b - a) % 360)).to.be.near(R.TURN, 1e-6)
		end)

		it("counts reward numbers up, never a day, level or star", function()
			expect(R.countUp("+120 coins!", 0)).to.equal("+0 coins!")
			expect(R.countUp("+120 coins!", 0.5)).to.equal("+60 coins!")
			expect(R.countUp("+120 coins!", 1)).to.equal("+120 coins!")
			expect(R.countUp("Day 3", 0)).to.equal("Day 3")
			expect(R.countUp("CatPass level 4!", 0)).to.equal("CatPass level 4!")
			expect(R.countUp("Clover, 2 stars", 0)).to.equal("Clover, 0 stars")
			expect(R.countUp("New special cat (3 of 12)", 0)).to.equal("New special cat (3 of 12)")
			expect(R.countUp("1 snow globe roll", 0)).to.equal("1 snow globe roll")
			expect(R.countK(0)).to.equal(0)
			expect(R.countK(R.COUNT_FROM + R.COUNT_SECONDS)).to.equal(1)
		end)

		it("knows a claim by its words or by a tap on Claim just before", function()
			local never = math.huge
			expect(R.isClaim("Day 3: 120 coins!", "info", never)).to.equal(true)
			expect(R.isClaim("Play gift: +50 coins!", "info", never)).to.equal(true)
			expect(R.isClaim("Cat Index reward: 200 coins", "info", never)).to.equal(true)
			expect(R.isClaim("+80 coins! New title: Bubble Pro", "info", never)).to.equal(true)
			expect(R.isClaim("+25 coins. Thank you for playing!", "info", never)).to.equal(true)
			expect(R.isClaim("Claimed 4 rewards!", "info", never)).to.equal(true)
			expect(R.isClaim("200 coins!", "info", 1)).to.equal(true)
			expect(R.isClaim("200 coins!", "info", R.CLAIM_WINDOW + 0.5)).to.equal(false)
			expect(R.isClaim("+12 coins", "info", never)).to.equal(false)
			expect(R.isClaim("Play gift: +50 coins!", "warning", 0)).to.equal(false)
			expect(R.isClaim("Can't claim that yet", "info", 0)).to.equal(false)
		end)

		it("shows the reward big and where it came from under it", function()
			local function words(text: string): string
				local p = R.popOf(text)
				return `{p.title}|{p.sub}`
			end
			expect(words("Play gift: +50 coins!")).to.equal("+50 coins!|Play gift")
			expect(words("Day 3: 120 coins!")).to.equal("120 coins!|Day 3")
			expect(words("+80 coins! New title: Bubble Pro")).to.equal(
				"+80 coins!|New title: Bubble Pro"
			)
			expect(words("Cat Index reward: 200 coins")).to.equal("200 coins|Cat Index reward")
			expect(words("200 coins!")).to.equal("200 coins!|")
		end)

		it(
			"keeps the big popup's own words except for a notice led by where it came from",
			function()
				local crate =
					{ title = "A crate is yours!", sub = "It's waiting on your spa floor" }
				expect(R.popFor("A crate is yours! Tap it to open", crate)).to.equal(crate)
				local day = R.popFor("Day 3: 120 coins!", { title = "Day 3:", sub = "120 coins!" })
				expect(day.title).to.equal("120 coins!")
				expect(R.popFor("200 coins!", nil).title).to.equal("200 coins!")
			end
		)

		it("plays the soft sound, but not over the check-in's own", function()
			expect(R.soundOf("Play gift: +50 coins!")).to.equal("giftClaim")
			expect(R.soundOf("Day 3: 120 coins!")).to.equal(nil)
		end)
	end)
end
