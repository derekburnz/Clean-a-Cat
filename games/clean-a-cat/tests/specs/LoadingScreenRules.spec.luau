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

		it("(joinFast) counts the player's side in once the save and the game are", function()
			expect(Rules.fastIn(0.2, true, true)).to.equal(true)
			expect(Rules.fastIn(0.2, nil, true)).to.equal(true) -- built with the save known
			expect(Rules.fastIn(5, false, true)).to.equal(false) -- no save yet
			expect(Rules.fastIn(5, true, false)).to.equal(false) -- the game not loaded
			expect(Rules.fastIn(Rules.MAX_SECONDS, true, false)).to.equal(true) -- never held by it for long
		end)

		it(
			"(joinFast) leaves a moment after all is in, whatever the download queue holds",
			function()
				local settle = Rules.FAST_SETTLE
				-- in from the start with a full queue: gone after the settle, not at MAX_SECONDS
				expect(Rules.fastPercent(0.5, 0.5, false, 400, true)).to.equal(50) -- never ahead of the time floor
				expect(Rules.fastPercent(settle, settle, false, 400, true)).to.equal(100)
				expect(settle < Rules.MAX_SECONDS).to.equal(true)
				-- in at 2 s: 90 then, the rest over the settle
				expect(Rules.fastPercent(2, 0, false, 400, true)).to.equal(90)
				expect(Rules.fastPercent(2 + settle / 2, settle / 2, false, 400, true)).to.equal(95)
				expect(Rules.fastPercent(2 + settle, settle, false, 400, true)).to.equal(100)
				-- nothing left to fetch: at once
				expect(Rules.fastPercent(2, 0, false, 0, true)).to.equal(100)
				expect(Rules.fastPercent(0.5, 0, false, 0, true)).to.equal(50) -- but still not ahead of the time floor
			end
		)

		it("(joinFast) waits for the HUD's pictures without a settle of their own", function()
			local settle = Rules.FAST_SETTLE
			local top = math.floor(Rules.CREEP_TOP * 100)
			expect(Rules.fastPercent(2 + settle, settle, true, 400, true)).to.equal(top) -- held under 100
			expect(Rules.fastPercent(9, 7, true, 0, true)).to.equal(top)
			expect(Rules.fastPercent(9, 7, false, 400, true)).to.equal(100) -- the pictures land: at once
		end)

		it(
			"(joinFast) holds under 100 while the save is awaited, creeping, never for ever",
			function()
				local held = Rules.fastPercent(Rules.MIN_SECONDS, nil, false, 0, true)
				local later = Rules.fastPercent(Rules.MIN_SECONDS + 10, nil, false, 0, true)
				expect(held).to.equal(90)
				expect(later > held).to.equal(true)
				expect(later <= math.floor(Rules.CREEP_TOP * 100)).to.equal(true)
				expect(Rules.fastPercent(Rules.MIN_SECONDS + 10, nil, false, 0, false)).to.equal(90) -- no creep: held
				expect(Rules.fastPercent(Rules.MAX_SECONDS + 1, nil, false, 400, true) < 100).to.equal(
					true
				)
				expect(Rules.fastPercent(Rules.SAVE_MAX_SECONDS, nil, true, 400, true)).to.equal(
					100
				) -- never stuck
				expect(Rules.fastPercent(0 / 0, nil, false, 0, true)).to.equal(0)
				expect(LiveFlags.OFF_BY_DEFAULT[Rules.FAST_FLAG]).to.equal(true)
			end
		)

		it("(saveSlow) stays for a slow save until the server has given up, then goes", function()
			local wait = require(game:GetService("ReplicatedStorage").Shared.SaveWaitRules)
			expect(Rules.SLOW_FLAG).to.equal(wait.FLAG)
			expect(Rules.SLOW_MAX_SECONDS > wait.MAX_SECONDS).to.equal(true)
			expect(Rules.saveMax(false, false)).to.equal(Rules.SAVE_MAX_SECONDS) -- off: as before
			expect(Rules.saveMax(true, true)).to.equal(Rules.SAVE_MAX_SECONDS) -- the save is in
			expect(Rules.saveMax(true, nil)).to.equal(Rules.SAVE_MAX_SECONDS)
			local max = Rules.saveMax(true, false)
			expect(max).to.equal(Rules.SLOW_MAX_SECONDS)
			for _, at in { Rules.SAVE_MAX_SECONDS, wait.MAX_SECONDS } do
				expect(Rules.fastPercent(at, nil, false, 0, true, max) < 100).to.equal(true)
				expect(Rules.percent(at, 0, 0, true, false, true, max) < 100).to.equal(true)
			end
			expect(Rules.fastPercent(max, nil, false, 0, true, max)).to.equal(100)
			expect(Rules.percent(max, 0, 0, true, false, true, max)).to.equal(100)
		end)

		it("(saveSlow) says so only while a slow save is still coming", function()
			local at = Rules.SLOW_SAY_SECONDS
			expect(Rules.saysSlow(true, false, at)).to.equal(true)
			expect(Rules.saysSlow(true, false, at - 1)).to.equal(false)
			expect(Rules.saysSlow(true, true, at)).to.equal(false)
			expect(Rules.saysSlow(false, false, at)).to.equal(false)
			local tips = require(game:GetService("ReplicatedStorage").Shared.LoadingTipRules)
			expect(#tips.SLOW.say <= tips.MAX_LETTERS).to.equal(true)
		end)

		it("ships off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)
	end)
end
