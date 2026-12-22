--!strict
-- LoadingScreenRules (switch loadingScreen, issue 2719): the quick loading screen shows only on a later join, and its
-- percent climbs to 100 within a second or so, never stuck and never going back.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("LoadingScreenRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("LoadingScreenRules", function()
		it(
			"shows only on a join after the first, with the switch on, soon after the start",
			function()
				expect(Rules.shows(true, 2, 0.5)).to.equal(true)
				expect(Rules.shows(true, 1, 0.5)).to.equal(false) -- the first join: the tutorial
				expect(Rules.shows(true, nil, 0.5)).to.equal(false) -- save not known
				expect(Rules.shows(true, "2", 0.5)).to.equal(false)
				expect(Rules.shows(false, 5, 0.5)).to.equal(false)
				expect(Rules.shows(true, 5, Rules.SHOW_BY + 0.1)).to.equal(false) -- already walking about
			end
		)

		it("climbs with time and the fetched share, capped until the game is loaded", function()
			expect(Rules.percent(0, 10, 10, false)).to.equal(0)
			expect(Rules.percent(0.5, 0, 0, true)).to.equal(50) -- nothing to fetch: time leads
			expect(Rules.percent(2, 10, 5, true)).to.equal(50) -- half fetched
			expect(Rules.percent(2, 10, 0, false)).to.equal(90) -- all fetched, not loaded yet
			expect(Rules.percent(Rules.MIN_SECONDS, 10, 0, true)).to.equal(100)
			expect(Rules.percent(Rules.MAX_SECONDS, 10, 10, false)).to.equal(100) -- never stuck
			expect(Rules.percent(0 / 0, 10, 0, true)).to.equal(0)
			expect(Rules.percent(2, 10, -3, true)).to.equal(100)
		end)

		it("never goes back", function()
			expect(Rules.climb(60, 40)).to.equal(60)
			expect(Rules.climb(60, 70)).to.equal(70)
			expect(Rules.climb(0, 140)).to.equal(100)
		end)

		it("shows the controller's button only on a gamepad, and B or A skips", function()
			expect(Rules.padHint("Gamepad")).to.equal(true)
			expect(Rules.padHint("Touch")).to.equal(false)
			expect(Rules.padHint("KeyboardAndMouse")).to.equal(false)
			expect(Rules.padHint(nil)).to.equal(false)
			expect(Rules.padSkips(Rules.PAD_HINT)).to.equal(true)
			expect(Rules.padSkips("ButtonB")).to.equal(true)
			expect(Rules.padSkips("ButtonA")).to.equal(true)
			expect(Rules.padSkips("ButtonX")).to.equal(false)
			expect(Rules.padSkips("Unknown")).to.equal(false)
			expect(Rules.padSkips(nil)).to.equal(false)
			expect(Rules.padLetter("ButtonB")).to.equal("B")
			expect(Rules.padLetter("ButtonCircle")).to.equal("O")
			expect(Rules.padLetter(nil)).to.equal("B")
		end)

		it("ships the small Skip off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.SKIP_FLAG]).to.equal(true)
		end)

		it(
			"(saveWait) starts before the save is known and holds under 100 until it is in",
			function()
				expect(Rules.waitsForSave(true, nil)).to.equal(true)
				expect(Rules.waitsForSave(true, 3)).to.equal(false) -- known: the old rule
				expect(Rules.waitsForSave(false, nil)).to.equal(false)
				expect(Rules.percent(Rules.MAX_SECONDS + 1, 10, 0, true, false)).to.equal(90) -- no save yet: held
				expect(Rules.percent(Rules.SAVE_MAX_SECONDS, 10, 10, false, false)).to.equal(100) -- never stuck
				expect(Rules.percent(Rules.MAX_SECONDS, 10, 0, true, true)).to.equal(100) -- save in: as before
				expect(Rules.percent(2, 10, 0, true, nil)).to.equal(100)
				expect(Rules.doneNow(1)).to.equal(true) -- a first join: the tutorial starts now
				expect(Rules.doneNow(2)).to.equal(false)
				expect(Rules.doneNow("2")).to.equal(true)
				expect(LiveFlags.OFF_BY_DEFAULT[Rules.SAVE_FLAG]).to.equal(true)
			end
		)

		it("(saveCreep) keeps creeping past 90 while the save is not in, never to 100", function()
			local held = Rules.percent(Rules.MIN_SECONDS, 10, 0, true, false, true)
			local later = Rules.percent(Rules.MIN_SECONDS + 10, 10, 0, true, false, true)
			local last = Rules.percent(Rules.SAVE_MAX_SECONDS - 0.01, 10, 0, true, false, true)
			expect(held).to.equal(90)
			expect(later > held).to.equal(true)
			expect(last > later).to.equal(true)
			expect(last <= math.floor(Rules.CREEP_TOP * 100)).to.equal(true)
			expect(Rules.percent(Rules.SAVE_MAX_SECONDS, 10, 0, true, false, true)).to.equal(100) -- never stuck
			expect(Rules.percent(Rules.MIN_SECONDS + 10, 10, 0, true, false, false)).to.equal(90) -- off: held
			expect(Rules.percent(0.5, 10, 0, true, false, true)).to.equal(50) -- still timed below the cap
			expect(Rules.percent(2, 10, 0, true, true, true)).to.equal(100) -- save in: as before
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.CREEP_FLAG]).to.equal(true)
		end)

		it("(hudReady) stays under 100 while the HUD's pictures are awaited", function()
			expect(Rules.holdHud(100, true)).to.equal(98)
			expect(Rules.holdHud(40, true)).to.equal(40)
			expect(Rules.holdHud(100, false)).to.equal(100)
		end)

		it("ships off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)
	end)
end
