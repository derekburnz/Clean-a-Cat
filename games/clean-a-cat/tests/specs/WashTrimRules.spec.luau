--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local WashTrimRules = require(Shared:WaitForChild("WashTrimRules")) :: any
	local BarsNeverStickRules = require(Shared:WaitForChild("BarsNeverStickRules")) :: any
	local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules")) :: any
	local LoopQuickRules = require(Shared:WaitForChild("LoopQuickRules")) :: any
	local StepsFinishRules = require(Shared:WaitForChild("StepsFinishRules")) :: any
	local WashPace = require(Shared:WaitForChild("WashPace")) :: any
	local WashTimingRules = require(Shared:WaitForChild("WashTimingRules")) :: any
	local WashWaitRules = require(Shared:WaitForChild("WashWaitRules")) :: any

	local OLD_TRAVEL = 2.5 -- ScrubController's STROKE_TRAVEL
	local ALL = { "Head", "Body", "Tail", "Paws" }
	local STEP = 0.1 -- studs between two pointer samples

	-- Swipes of `studs` on the body of a cat whose brushing takes `total` strokes, each ended by a lift, one stroke
	-- counted a swipe at most (as the gap between strokes allows). Returns the swipes it took to finish, 99 for never.
	local function swipes(total: number, studs: number, on: boolean): number
		local state = BrushPartsRules.new(ALL, total)
		local travel = WashTrimRules.strokeTravel(on, OLD_TRAVEL)
		for swipe = 1, 98 do
			local counted = false
			local function count()
				if not counted and state.pool >= 1 then
					local part = BarsNeverStickRules.pick(state, "Body", ALL)
					if part ~= nil then
						BarsNeverStickRules.stroke(state, part)
						counted = true
					end
				end
			end
			for _ = 1, math.floor(studs / STEP + 0.5) do
				BarsNeverStickRules.brush(state, STEP, travel)
				count()
			end
			state.pool = WashTrimRules.liftPool(on, state.pool)
			count()
			if BrushPartsRules.finished(state) then
				return swipe
			end
		end
		return 99
	end

	describe("WashTrimRules (washTrim, issue 3192)", function()
		it("off changes nothing", function()
			expect(WashTrimRules.strokeTravel(false, 2.5)).to.equal(2.5)
			expect(WashTrimRules.strokeGap(false, 0.45)).to.equal(0.45)
			expect(WashTrimRules.liftPool(false, 0.7)).to.equal(0.7)
			expect(WashTrimRules.foamDone(false, 1, 10)).to.equal(false)
			expect(WashTrimRules.snap(false, 0.4)).to.equal(0.4)
			expect(WashTrimRules.cardBefore(false, 0.1)).to.equal(0.1)
			expect(WashTrimRules.slideSnips(false, 100, 0, 60)).to.equal(false)
		end)

		it(
			"round 5's 1.4 stud swipes took 10 or 11 for 6 strokes, and take 6 with the switch",
			function()
				local slow = WashPace.quickStrokes(WashPace.SLOW.brushStrokes, function(): boolean
					return true
				end)
				local normal = WashPace.quickStrokes(WashPace.ON.brushStrokes, function(): boolean
					return true
				end)
				expect(slow).to.equal(6)
				expect(normal).to.equal(5)
				local before = swipes(slow, 1.4, false)
				expect(before >= 10 and before <= 11).to.equal(true)
				expect(swipes(slow, 1.4, true)).to.equal(6)
				expect(swipes(normal, 1.4, true)).to.equal(5)
			end
		)

		it(
			"a swipe is a stroke whatever its length: a child's short rub and a long drag",
			function()
				expect(swipes(5, 0.6, true)).to.equal(5)
				expect(swipes(6, 0.6, true)).to.equal(6)
				expect(swipes(5, 4, true)).to.equal(5) -- one stroke a swipe: the gap between strokes
				expect(swipes(5, 0.6, false) > 15).to.equal(true)
			end
		)

		it("a tap brushes nothing and a full pot is left alone", function()
			expect(WashTrimRules.liftPool(true, 0)).to.equal(0)
			expect(WashTrimRules.liftPool(true, WashTrimRules.LIFT_SHARE - 0.01) < 1).to.equal(true)
			expect(WashTrimRules.liftPool(true, WashTrimRules.LIFT_SHARE)).to.equal(1)
			expect(WashTrimRules.liftPool(true, 1.6)).to.equal(1.6)
			local nan = WashTrimRules.liftPool(true, 0 / 0)
			expect(nan ~= nan).to.equal(true)
		end)

		it("the quicker brush is still slower than the server's floors", function()
			expect(WashTrimRules.strokeGap(true, 0.45)).to.equal(WashTrimRules.STROKE_GAP)
			expect(WashTrimRules.strokeGap(true, 0.2)).to.equal(0.2)
			expect(WashTrimRules.STROKE_GAP > WashTimingRules.STROKE_GAP * 2).to.equal(true)
			expect(1 / WashTrimRules.STROKE_GAP < 8).to.equal(true) -- ReportBrushStroke: 8 a second
			for _, strokes in { 4, 5, 6 } do
				local last = (strokes - 1) * WashTrimRules.STROKE_GAP
				expect(WashTimingRules.brushRushed(0, last, strokes)).to.equal(false)
				expect(last >= WashTimingRules.STEP_FLOOR).to.equal(true)
			end
			expect(WashTrimRules.strokeTravel(true, 2.5)).to.equal(WashTrimRules.STROKE_TRAVEL)
			expect(WashTrimRules.strokeTravel(true, 0.5)).to.equal(0.5)
		end)

		it("the foam finishes by itself near full once the rubbing stops", function()
			-- round 5: the bar sat at 96%; round 4: at 93%
			expect(WashTrimRules.foamDone(true, 0.96, WashTrimRules.FOAM_IDLE)).to.equal(true)
			expect(WashTrimRules.foamDone(true, 0.93, 2)).to.equal(true)
			expect(WashTrimRules.foamDone(true, 0.96, WashTrimRules.FOAM_IDLE - 0.05)).to.equal(
				false
			)
			expect(WashTrimRules.foamDone(true, WashTrimRules.FOAM_NEAR - 0.01, 30)).to.equal(false)
			expect(WashTrimRules.foamDone(true, 0 / 0, 30)).to.equal(false)
			expect(WashTrimRules.foamDone(true, 1, 0 / 0)).to.equal(false)
			expect(WashTrimRules.FOAM_NEAR >= 0.8 and WashTrimRules.FOAM_NEAR < 0.93).to.equal(true)
		end)

		it("Photo! to the recap card is about 1.2 s with half the print seen bare", function()
			expect(WashTrimRules.snap(true, WashWaitRules.SNAP_SECONDS)).to.equal(
				WashTrimRules.SNAP_SECONDS
			)
			expect(WashTrimRules.snap(true, 0.05)).to.equal(0.05)
			expect(WashTrimRules.cardBefore(true, LoopQuickRules.CARD_BEFORE)).to.equal(
				WashTrimRules.CARD_BEFORE
			)
			expect(WashTrimRules.cardBefore(true, 0.5)).to.equal(0.5)
			local printAt = 0.62 -- Effects/PhotoFx.PRINT_AT: the blinks and the flash
			local before = WashWaitRules.SNAP_SECONDS
				+ printAt
				+ LoopQuickRules.PRINT_SECONDS
				- LoopQuickRules.CARD_BEFORE
			local after = WashTrimRules.SNAP_SECONDS
				+ printAt
				+ LoopQuickRules.PRINT_SECONDS
				- WashTrimRules.CARD_BEFORE
			expect(before).to.be.near(1.52, 1e-6) -- round 5 measured 1.56 to 1.66 s
			expect(after <= 1.1).to.equal(true)
			expect(LoopQuickRules.PRINT_SECONDS - WashTrimRules.CARD_BEFORE >= 0.3).to.equal(true)
			-- the cat still starts leaving before the card draws
			expect(LoopQuickRules.LEAVE_BEFORE >= WashTrimRules.CARD_BEFORE).to.equal(true)
		end)

		it("a slide snips the claws it passes, a wobbling tap only one", function()
			local radius = StepsFinishRules.tapRadius(Vector2.new(749, 388))
			expect(WashTrimRules.slideSnips(true, 3, 2, radius)).to.equal(false)
			expect(WashTrimRules.slideSnips(true, WashTrimRules.SLIDE_STEP, 2, radius)).to.equal(
				true
			)
			expect(
				WashTrimRules.slideSnips(true, 40, radius * WashTrimRules.SLIDE_SHARE + 1, radius)
			).to.equal(false)
			expect(WashTrimRules.slideSnips(true, 0 / 0, 2, radius)).to.equal(false)
			expect(WashTrimRules.slideSnips(true, 40, 0 / 0, radius)).to.equal(false)
			-- four claws 10 px apart: one swipe over the paw snips each in turn
			local claws = { 0, 10, 20, 30 }
			local at, last, snipped = -6, -6, 0
			while at <= 50 do
				local nearest = math.huge
				for _, x in claws do
					nearest = math.min(nearest, math.abs(x - at))
				end
				if #claws > 0 and WashTrimRules.slideSnips(true, at - last, nearest, radius) then
					table.remove(claws, 1)
					last = at
					snipped += 1
				end
				at += 2
			end
			expect(snipped).to.equal(4)
		end)
	end)
end
