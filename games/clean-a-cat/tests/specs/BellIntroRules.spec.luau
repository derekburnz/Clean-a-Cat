--!strict
return function()
	local Rules = require(game:GetService("ReplicatedStorage").Shared.BellIntroRules)

	describe("BellIntroRules", function()
		it("owes the intro once the opening is done and bells are held", function()
			expect(Rules.owed(true, true, 2, 5, nil)).to.equal(true)
			expect(Rules.owed(false, true, 2, 5, nil)).to.equal(false)
			expect(Rules.owed(true, false, 2, 5, nil)).to.equal(false)
			expect(Rules.owed(true, true, 1, 5, nil)).to.equal(false)
			expect(Rules.owed(true, true, 2, 0, nil)).to.equal(false)
			expect(Rules.owed(true, true, 2, 5, true)).to.equal(false)
			expect(Rules.owed(true, true, "x", 5, nil)).to.equal(false)
		end)

		it("starts only when calm", function()
			expect(Rules.calm(true, false, false, false, false)).to.equal(true)
			expect(Rules.calm(true, true, false, false, false)).to.equal(false)
			expect(Rules.calm(true, false, true, false, false)).to.equal(false)
			expect(Rules.calm(true, false, false, true, false)).to.equal(false)
			expect(Rules.calm(true, false, false, false, true)).to.equal(false)
			expect(Rules.calm(nil, false, false, false, false)).to.equal(false)
		end)

		it("waits for the wash results (introAfterRecap)", function()
			expect(Rules.resultsHold(false, false, false, false)).to.equal(false)
			expect(Rules.resultsHold(true, false, false, false)).to.equal(true)
			expect(Rules.resultsHold(false, true, false, false)).to.equal(true)
			expect(Rules.resultsHold(false, false, true, false)).to.equal(true)
			expect(Rules.resultsHold(false, false, false, true)).to.equal(true)
			expect(Rules.settled(0)).to.equal(false)
			expect(Rules.settled(Rules.AFTER_RESULTS)).to.equal(true)
			expect(Rules.settled(math.huge)).to.equal(true)
		end)

		it("waits for a wash on its way in and for a scripted camera (introNoWash)", function()
			-- the view up counts with the switch on or off
			expect(Rules.washing(false, true, false, false)).to.equal(true)
			expect(Rules.washing(true, true, true, true)).to.equal(true)
			-- held or gliding in, not up yet: the gap the intro started in (issue 4166)
			expect(Rules.washing(true, false, true, false)).to.equal(true)
			expect(Rules.washing(true, false, false, true)).to.equal(true)
			expect(Rules.washing(true, false, false, false)).to.equal(false)
			-- the switch off is the old check
			expect(Rules.washing(false, false, true, true)).to.equal(false)
			expect(Rules.calm(true, false, Rules.washing(true, false, true, false), false, false)).to.equal(
				false
			)
		end)

		it("plays with a cat at the counter, not with one in the arms (introDoorCat)", function()
			expect(Rules.carrying(true, "door")).to.equal(false)
			expect(Rules.carrying(true, nil)).to.equal(false)
			expect(Rules.carrying(true, "arms")).to.equal(true)
			-- the switch off is the old check
			expect(Rules.carrying(false, "door")).to.equal(true)
			expect(Rules.carrying(false, nil)).to.equal(false)
		end)

		it("waits for the first main quests (introDoorCat)", function()
			local GuideRules = require(game:GetService("ReplicatedStorage").Shared.GuideRules)
			for _, base in { 0, GuideRules.PATH_BASE, GuideRules.VARIETY_BASE } do
				expect(Rules.tooSoon(true, base + 1)).to.equal(true)
				expect(Rules.tooSoon(true, base + Rules.QUESTS_FIRST)).to.equal(true)
				expect(Rules.tooSoon(true, base + Rules.QUESTS_FIRST + 1)).to.equal(false)
				expect(Rules.tooSoon(false, base + 1)).to.equal(false)
			end
			expect(Rules.tooSoon(true, nil)).to.equal(false)
		end)

		it("fills the Skip bar over the scene", function()
			for _, quick in { false, true } do
				local look = Rules.times(quick).look
				expect(Rules.fill(-1, look)).to.equal(0)
				expect(Rules.fill(look / 2, look)).to.equal(0.5)
				expect(Rules.fill(99, look)).to.equal(1)
				expect(Rules.over(look, look)).to.equal(true)
				expect(Rules.over(1, look)).to.equal(false)
			end
		end)

		it("is over in 2 seconds, there and back (introQuick)", function()
			local quick = Rules.times(true)
			expect(math.abs(quick.look + quick.out - 2) < 1e-6).to.equal(true)
			-- the booth is held still for most of it
			expect(quick.look - quick.glide >= 1).to.equal(true)
			-- the switch off is the old scene
			local before = Rules.times(false)
			expect(before.glide).to.equal(0.8)
			expect(before.look).to.equal(4)
			expect(before.out).to.equal(0.5)
		end)
	end)
end
