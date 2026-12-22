--!strict
return function()
	local BuildNowRules = require(game:GetService("ReplicatedStorage").Shared.BuildNowRules)

	describe("BuildNowRules (buildNow, issue 4023)", function()
		it("names its switch, word and picture", function()
			expect(BuildNowRules.FLAG).to.equal("buildNow")
			expect(BuildNowRules.WORD).to.equal("Building")
			expect(BuildNowRules.ICON).to.equal("Build")
		end)

		it("gives one running card its row's whole spare width", function()
			local extra, lefts = BuildNowRules.stretch(
				{ { width = 240, grows = true } },
				{ { row = 1, x = 0 } },
				700,
				8
			)
			expect(extra[1]).to.equal(460)
			expect(lefts[1]).to.equal(0)
		end)

		it("shares the spare width between two cards and moves the second along", function()
			local extra, lefts = BuildNowRules.stretch(
				{ { width = 240, grows = true }, { width = 240, grows = true } },
				{ { row = 1, x = 0 }, { row = 1, x = 248 } },
				700,
				8
			)
			-- 700 - (240 + 8 + 240) = 212 spare, 106 each
			expect(extra[1]).to.equal(106)
			expect(extra[2]).to.equal(106)
			expect(lefts[2]).to.equal(240 + 106 + 8)
			expect(lefts[2] + 240 + extra[2]).to.equal(700)
		end)

		it("leaves a ready pill its width and lets the card beside it grow", function()
			local extra, lefts = BuildNowRules.stretch(
				{ { width = 290, grows = false }, { width = 240, grows = true } },
				{ { row = 1, x = 0 }, { row = 1, x = 298 } },
				700,
				8
			)
			expect(extra[1]).to.equal(0)
			expect(extra[2]).to.equal(700 - 290 - 8 - 240)
			expect(lefts[2]).to.equal(298)
		end)

		it(
			"counts a card's Finish now button in its piece and grows each row on its own",
			function()
				-- row 1: a card with its button (240 + 8 + 150); row 2: a card alone
				local extra, lefts = BuildNowRules.stretch(
					{ { width = 398, grows = true }, { width = 240, grows = true } },
					{ { row = 1, x = 0 }, { row = 2, x = 0 } },
					500,
					8
				)
				expect(extra[1]).to.equal(102)
				expect(extra[2]).to.equal(260)
				expect(lefts[1]).to.equal(0)
				expect(lefts[2]).to.equal(0)
			end
		)

		it("never shrinks a piece when the row has no room to spare", function()
			local extra = BuildNowRules.stretch(
				{ { width = 240, grows = true }, { width = 240, grows = true } },
				{ { row = 1, x = 0 }, { row = 1, x = 248 } },
				400,
				8
			)
			expect(extra[1]).to.equal(0)
			expect(extra[2]).to.equal(0)
			local none = BuildNowRules.stretch(
				{ { width = 240, grows = true } },
				{ { row = 1, x = 0 } },
				0 / 0,
				8
			)
			expect(none[1]).to.equal(0)
		end)

		it("fills from the round start to the whole bar and survives broken numbers", function()
			-- a 500 x 50 card: nothing done is the 50 px circle at the start
			expect(BuildNowRules.fill(0, 0.1)).to.equal(0.1)
			expect(BuildNowRules.fill(1, 0.1)).to.equal(1)
			expect(math.abs(BuildNowRules.fill(0.5, 0.1) - 0.55) < 1e-9).to.equal(true)
			expect(BuildNowRules.fill(-3, 0.1)).to.equal(0.1)
			expect(BuildNowRules.fill(9, 0.1)).to.equal(1)
			expect(BuildNowRules.fill(0 / 0, 0.1)).to.equal(0.1)
			expect(BuildNowRules.fill(0.5, 0 / 0)).to.equal(0.5)
		end)

		it("takes the countdown out of a running row's line", function()
			expect(BuildNowRules.rowSay("3 tubs: Ready in 30s")).to.equal("3 tubs")
			expect(BuildNowRules.rowSay("Tier 2: Ready in 1h 30m")).to.equal("Tier 2")
			expect(BuildNowRules.rowSay("Ready in 5m")).to.equal("")
			expect(BuildNowRules.rowSay("+4% tips · Ready in 45s")).to.equal("+4% tips")
			expect(BuildNowRules.rowSay("1000 coins · 30m")).to.equal("1000 coins · 30m")
			expect(BuildNowRules.rowSay("")).to.equal("")
		end)

		it("says Building for the piece being built on the Spa Level card", function()
			expect(BuildNowRules.nextSay("Next: Third Tub", true)).to.equal("Building: Third Tub")
			expect(BuildNowRules.nextSay("Next: Third Tub", false)).to.equal("Next: Third Tub")
			expect(BuildNowRules.nextSay("1/4 built", true)).to.equal("1/4 built")
		end)

		it("gives the time what it needs and the name the rest when both fit", function()
			local name, time = BuildNowRules.split(400, 120, 70)
			expect(time).to.equal(70)
			expect(name).to.equal(330)
			local exact, rest = BuildNowRules.split(200, 130, 70)
			expect(exact).to.equal(130)
			expect(rest).to.equal(70)
		end)

		it("shares a room too small for both by what each needs", function()
			-- two cards on a phone at the largest text size: the name needs 160, the time 150, the room is 240
			local name, time = BuildNowRules.split(240, 160, 150)
			expect(time).to.equal(116)
			expect(name).to.equal(124)
			expect(name + time).to.equal(240)
			-- alike needs, alike shares
			local a, b = BuildNowRules.split(100, 90, 90)
			expect(a).to.equal(50)
			expect(b).to.equal(50)
		end)

		it("survives no room and broken numbers", function()
			local none, zero = BuildNowRules.split(-5, 40, 40)
			expect(none).to.equal(0)
			expect(zero).to.equal(0)
			local name, time = BuildNowRules.split(100, 0 / 0, 40)
			expect(name).to.equal(60)
			expect(time).to.equal(40)
			local all, nothing = BuildNowRules.split(100, 0, 0)
			expect(all).to.equal(100)
			expect(nothing).to.equal(0)
		end)
	end)
end
