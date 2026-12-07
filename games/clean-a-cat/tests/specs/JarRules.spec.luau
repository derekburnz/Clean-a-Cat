--!strict
return function()
	local JarRules = require(game:GetService("ReplicatedStorage").Shared.JarRules)

	describe("JarRules.fill", function()
		it("fills 30 coins an hour per worker while away, up to 8 hours", function()
			expect(JarRules.fill(0, 1000, 1000 + 3600, 1, 8, 1)).to.equal(30)
			expect(JarRules.fill(0, 1000, 1000 + 3600, 2, 8, 1)).to.equal(60)
			expect(JarRules.fill(0, 1000, 1000 + 24 * 3600, 1, 8, 1)).to.equal(240) -- capped at 8 h
			expect(JarRules.fill(200, 1000, 1000 + 3 * 3600, 1, 8, 1)).to.equal(240) -- tops up to the cap
		end)

		it("holds 12 hours and fills faster with the Garden", function()
			expect(JarRules.fill(0, 1000, 1000 + 3600, 1, 12, 1.25)).to.equal(37)
			expect(JarRules.fill(0, 1000, 1000 + 48 * 3600, 1, 12, 1.25)).to.equal(450)
		end)

		it("adds nothing with no workers, no stamp or a clock that went back", function()
			expect(JarRules.fill(0, 1000, 99999, 0, 8, 1)).to.equal(0)
			expect(JarRules.fill(0, 0, 99999, 2, 8, 1)).to.equal(0)
			expect(JarRules.fill(15, 5000, 1000, 2, 8, 1)).to.equal(15)
			expect(JarRules.fill(0 / 0, 1000, 4600, 1, 8, 1)).to.equal(30)
		end)

		it("never takes coins away when the cap shrinks", function()
			-- a worker gone or the Garden off: what is in the jar stays
			expect(JarRules.fill(400, 1000, 1000 + 3600, 1, 8, 1)).to.equal(400)
		end)
	end)

	-- (switch jarFill, issue 1870)
	describe("JarRules tips", function()
		local function washed(times: number, tip: number)
			local tips = JarRules.cleanTips(nil)
			for _ = 1, times do
				tips = JarRules.addTip(tips, tip)
			end
			return tips
		end

		it("drops a share of each hand wash's tip in the jar, at least 1", function()
			expect(JarRules.tipIn(2)).to.equal(1)
			expect(JarRules.tipIn(15)).to.equal(8)
			expect(JarRules.tipIn(1)).to.equal(1)
			expect(JarRules.tipIn(0)).to.equal(0)
			expect(JarRules.tipIn(-4)).to.equal(0)
			expect(JarRules.tipIn(0 / 0)).to.equal(0)
			expect(JarRules.tipIn(1e12)).to.equal(JarRules.TIP_MOST * JarRules.TIP_SHARE)
		end)

		it("is full after FILL_CATS washes, and a full jar takes no more", function()
			local tips = washed(4, 5)
			expect(tips.count).to.equal(4)
			expect(JarRules.full(tips, 0)).to.equal(false)
			expect(JarRules.share(tips, 0)).to.equal(4 / JarRules.FILL_CATS)
			tips = JarRules.addTip(tips, 5)
			expect(JarRules.full(tips, 0)).to.equal(true)
			local more = JarRules.addTip(tips, 20)
			expect(more.count).to.equal(JarRules.FILL_CATS)
			expect(more.coins).to.equal(tips.coins)
		end)

		it("does not count a wash with no tip", function()
			local tips = JarRules.addTip(washed(2, 5), 0)
			expect(tips.count).to.equal(2)
		end)

		it("never changes the table it was given", function()
			local tips = washed(1, 5)
			JarRules.addTip(tips, 5)
			expect(tips.count).to.equal(1)
		end)

		it("pays nothing until it is full, then the tips and the bonus on top", function()
			local coins, bonus = JarRules.payout(washed(4, 5), 0)
			expect(coins).to.equal(0)
			expect(bonus).to.equal(0)
			local tips = washed(JarRules.FILL_CATS, 15) -- five legendary cats: 8 each
			coins, bonus = JarRules.payout(tips, 0)
			expect(tips.coins).to.equal(40)
			expect(bonus).to.equal(80)
			expect(coins).to.equal(120)
		end)

		it("never pays a full jar under the floor", function()
			local tips = washed(JarRules.FILL_CATS, 2) -- five common cats: 1 each, 15 with the bonus
			local coins, bonus = JarRules.payout(tips, 0)
			expect(coins).to.equal(JarRules.FULL_FLOOR)
			expect(bonus).to.equal(JarRules.FULL_FLOOR - tips.coins)
			-- the floor is for a jar five washes filled, not for one the helpers' coins made full
			coins, bonus = JarRules.payout(washed(1, 2), 90)
			expect(coins).to.equal(91)
			expect(bonus).to.equal(0)
		end)

		it(
			"is full while the helpers' coins wait, and pays them with no bonus on that part",
			function()
				local tips = washed(2, 5)
				expect(JarRules.share(tips, 90)).to.equal(1)
				local coins, bonus = JarRules.payout(tips, 90)
				expect(coins).to.equal(90 + tips.coins)
				expect(bonus).to.equal(0)
				local full = washed(JarRules.FILL_CATS, 15)
				coins, bonus = JarRules.payout(full, 90.7)
				expect(coins).to.equal(90 + full.coins + bonus)
				expect(bonus).to.equal(math.floor(full.coins * JarRules.FULL_BONUS))
			end
		)

		it("makes a save's tips safe", function()
			local empty = JarRules.cleanTips(nil)
			expect(empty.count).to.equal(0)
			expect(empty.coins).to.equal(0)
			local odd = JarRules.cleanTips({ count = 99, coins = -5 })
			expect(odd.count).to.equal(JarRules.FILL_CATS)
			expect(odd.coins).to.equal(0)
			local bad = JarRules.cleanTips({ count = "3", coins = 0 / 0 })
			expect(bad.count).to.equal(0)
			expect(bad.coins).to.equal(0)
			local huge = JarRules.cleanTips({ count = 2.9, coins = 1e15 })
			expect(huge.count).to.equal(2)
			expect(huge.coins).to.equal(JarRules.TIP_MOST * JarRules.FILL_CATS)
			expect(JarRules.cleanTips("x").count).to.equal(0)
		end)

		it(
			"points the finger at any coins with the switch off, and only at a full jar with it on",
			function()
				expect(JarRules.ready(90, nil, false)).to.equal(90)
				expect(JarRules.ready(90, 0.4, true)).to.equal(nil)
				expect(JarRules.ready(90, nil, true)).to.equal(nil)
				expect(JarRules.ready(90, 1, true)).to.equal(90)
				expect(JarRules.ready(0, 1, true)).to.equal(nil)
				expect(JarRules.ready(nil, 1, true)).to.equal(nil)
				expect(JarRules.ready("9", 1, false)).to.equal(nil)
			end
		)
		it(
			"keeps the fill bar round inside its track: a least width, none when empty (issue 1921)",
			function()
				local least = 0.16
				expect(JarRules.barShare(0, least)).to.equal(0)
				expect(JarRules.barShare(-1, least)).to.equal(0)
				expect(JarRules.barShare(0 / 0, least)).to.equal(0)
				expect(JarRules.barShare(nil, least)).to.equal(0)
				expect(JarRules.barShare(0.01, least)).to.equal(least)
				expect(JarRules.barShare(0.2, least)).to.equal(0.2)
				expect(JarRules.barShare(0.6, least)).to.equal(0.6)
				expect(JarRules.barShare(1, least)).to.equal(1)
				-- never past the track, whatever comes in
				expect(JarRules.barShare(7, least)).to.equal(1)
				expect(JarRules.barShare(1 / 0, least)).to.equal(1)
				expect(JarRules.barShare(0.5, 3)).to.equal(1)
				expect(JarRules.barShare(0.5, 0 / 0)).to.equal(0.5)
			end
		)
	end)

	describe("JarRules the tap box (issue 1870)", function()
		it("rises over the jar and keeps its footprint and its base", function()
			local middle = Vector3.new(20.9, 4.4, -0.6)
			local size = Vector3.new(2.6, 2.6, 2.6)
			local at, grown = JarRules.tapBox(middle, size)
			expect(grown.X).to.equal(size.X)
			expect(grown.Z).to.equal(size.Z)
			expect(grown.Y).to.equal(size.Y + JarRules.TAP_LIFT)
			-- the base stays on the counter top and the top rises by the whole lift
			local function near(a: number, b: number): boolean
				return math.abs(a - b) < 1e-6
			end
			expect(near(at.Y - grown.Y / 2, middle.Y - size.Y / 2)).to.equal(true)
			expect(near(at.Y + grown.Y / 2, middle.Y + size.Y / 2 + JarRules.TAP_LIFT)).to.equal(
				true
			)
			expect(at.X).to.equal(middle.X)
			expect(at.Z).to.equal(middle.Z)
		end)

		it("clears a counter lip", function()
			expect(JarRules.TAP_LIFT >= 1.5).to.equal(true)
		end)
	end)
end
