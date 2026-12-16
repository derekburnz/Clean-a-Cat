--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local WashFinalRules = require(Shared:WaitForChild("WashFinalRules")) :: any
	local WashTrimRules = require(Shared:WaitForChild("WashTrimRules")) :: any
	local BarsNeverStickRules = require(Shared:WaitForChild("BarsNeverStickRules")) :: any
	local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules")) :: any
	local LoopQuickRules = require(Shared:WaitForChild("LoopQuickRules")) :: any
	local StepsFinishRules = require(Shared:WaitForChild("StepsFinishRules")) :: any
	local WashTimingRules = require(Shared:WaitForChild("WashTimingRules")) :: any
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local PhotoFx = require(Client:WaitForChild("Effects"):WaitForChild("PhotoFx")) :: any

	local OLD_TRAVEL = 2.5 -- ScrubController's STROKE_TRAVEL
	local ALL = { "Head", "Body", "Tail", "Paws" }
	local STEP = 0.1 -- studs between two pointer samples
	local SPEED = 6 -- studs a second the brush moves: a 1.5 stud swipe in 0.25 s, as Sync's tool drags

	-- Swipes of `studs` on the body of a cat whose brushing takes `total` strokes, each ended by a lift and `rest`
	-- seconds apart, counted as ScrubController.brushAt and strokeEnded count them with washTrim on (the gap between
	-- strokes, the lift's share) and washFinal `on`. Returns the swipes it took to finish, 99 for never.
	local function swipes(total: number, studs: number, on: boolean, rest: number?): number
		local state = BrushPartsRules.new(ALL, total)
		local gap = WashTrimRules.strokeGap(true, 0.45)
		local clock, lastStroke = 0, -math.huge
		for swipe = 1, 98 do
			local counted = 0
			local function count(lift: boolean)
				if state.pool >= 1 and clock - lastStroke >= gap then
					local part = BarsNeverStickRules.pick(state, "Body", ALL)
					if part ~= nil then
						BarsNeverStickRules.stroke(state, part)
						state.pool = WashFinalRules.keep(on, state.pool)
						lastStroke = clock
						if not lift then
							counted += 1
						end
					end
				end
			end
			for _ = 1, math.floor(studs / STEP + 0.5) do
				clock += STEP / SPEED
				local travel = WashFinalRules.strokeTravel(
					on,
					counted,
					WashTrimRules.strokeTravel(true, OLD_TRAVEL)
				)
				BarsNeverStickRules.brush(state, STEP, travel)
				count(false)
			end
			if WashFinalRules.lifts(on, counted) then
				state.pool = WashTrimRules.liftPool(true, state.pool)
				if state.pool >= 1 then
					clock = math.max(clock, lastStroke + gap + 0.01) -- strokeEnded waits the gap out
					count(true)
				end
			end
			if BrushPartsRules.finished(state) then
				return swipe
			end
			clock += rest or 0.5
		end
		return 99
	end

	describe("WashFinalRules (washFinal, issue 3214)", function()
		it("off changes nothing", function()
			expect(WashFinalRules.strokeTravel(false, 3, 1.25)).to.equal(1.25)
			expect(WashFinalRules.keep(false, 1.7)).to.equal(1.7)
			expect(WashFinalRules.lifts(false, 2)).to.equal(true)
			expect(WashFinalRules.brushes(false, 4, 4)).to.equal(true)
			expect(WashFinalRules.printSeconds(false, 0.84, 0.6)).to.equal(0.6)
			expect(WashFinalRules.leaveBefore(false, 0.45)).to.equal(0.45)
			expect(WashFinalRules.cardBefore(false, 0.3)).to.equal(0.3)
			expect(WashFinalRules.keepShot(false, true)).to.equal(false)
			expect(WashFinalRules.forgives(false, 0.1)).to.equal(false)
		end)

		it(
			"round 6's whole cat swipes filled the brush in 3, and take 5 or 6 with the switch",
			function()
				-- a swipe over the whole cat: 1.75 studs or more
				for _, studs in { 1.8, 2.2, 2.6, 3.2 } do
					expect(swipes(6, studs, false)).to.equal(3)
					expect(swipes(6, studs, true)).to.equal(6)
					expect(swipes(5, studs, true)).to.equal(5)
				end
			end
		)

		it("a swipe is still a stroke whatever its length or pace", function()
			for _, studs in { 0.6, 1.0, 1.4, 1.7, 3.6 } do
				expect(swipes(5, studs, true)).to.equal(5)
				expect(swipes(6, studs, true)).to.equal(6)
				expect(swipes(6, studs, true, 0.05)).to.equal(6) -- quick swipes, inside the gap
			end
		end)

		it("a scribble that never lifts still fills the bar", function()
			local scribble = swipes(6, 30, true)
			expect(scribble).to.equal(1)
			-- but far slower than swipes: the second stroke of a swipe takes three strokes' worth
			expect(WashFinalRules.strokeTravel(true, 1, 1.25)).to.equal(WashFinalRules.AGAIN_TRAVEL)
			expect(WashFinalRules.strokeTravel(true, 0, 1.25)).to.equal(1.25)
			expect(WashFinalRules.strokeTravel(true, 1, 9)).to.equal(9)
		end)

		it("what is kept over a stroke never counts by itself", function()
			expect(WashFinalRules.KEEP < WashTrimRules.LIFT_SHARE).to.equal(true)
			expect(WashFinalRules.keep(true, 1.9)).to.equal(WashFinalRules.KEEP)
			expect(WashFinalRules.keep(true, 0.1)).to.equal(0.1)
			expect(WashFinalRules.keep(true, -1)).to.equal(0)
			local nan = WashFinalRules.keep(true, 0 / 0)
			expect(nan ~= nan).to.equal(true)
			expect(WashFinalRules.lifts(true, 0)).to.equal(true)
			expect(WashFinalRules.lifts(true, 1)).to.equal(false)
		end)

		it("a press that worked on another step never brushes; the next press does", function()
			expect(WashFinalRules.brushes(true, 7, 7)).to.equal(false)
			expect(WashFinalRules.brushes(true, 8, 7)).to.equal(true)
			expect(WashFinalRules.brushes(true, 1, -1)).to.equal(true)
		end)

		it("an honest brush of 5 strokes still passes the server's floors", function()
			-- no stroke counts sooner than with washTrim: the gap between two is unchanged
			local gap = WashTrimRules.strokeGap(true, 0.45)
			for _, strokes in { 5, 6 } do
				local last = (strokes - 1) * gap
				expect(WashTimingRules.brushRushed(0, last, strokes)).to.equal(false)
				expect(last >= WashTimingRules.STEP_FLOOR).to.equal(true)
			end
		end)

		it(
			"the print is seen whole and the card comes about 1.2 s after the Photo! step",
			function()
				local lead = WashFinalRules.LEAD
				expect(#lead.blinks).to.equal(2)
				for _, start in lead.blinks do
					expect(start + lead.blinkOn <= lead.flashAt).to.equal(true)
				end
				expect(lead.flashAt < lead.printAt).to.equal(true)
				expect(lead.printAt < PhotoFx.PRINT_AT / 2).to.equal(true)
				-- quickerPrint's ticks (0.84 s), not loopQuick's 0.6
				local full = PhotoFx.TICK_SECONDS * PhotoFx.QUICKER_SHARE
				expect(full).to.be.near(0.84, 1e-9)
				expect(WashFinalRules.printSeconds(true, full, 0.6)).to.equal(full)
				expect(WashFinalRules.printSeconds(true, 0 / 0, 0.6)).to.equal(0.6)
				-- the cat's poof and the card both wait for most of the print
				expect(WashFinalRules.leaveBefore(true, 0.45) < 0.45).to.equal(true)
				expect(WashFinalRules.cardBefore(true, 0.3)).to.equal(0)
				local card = lead.printAt + full - WashFinalRules.cardBefore(true, 0.3)
				expect(card).to.be.near(1.06, 1e-9)
				expect(WashTrimRules.SNAP_SECONDS + card <= 1.25).to.equal(true)
			end
		)

		it("with the switch off (as in tests) the beat and the card are as they were", function()
			expect(PhotoFx.at(PhotoFx.FLASH_AT).flash).to.equal(1)
			expect(PhotoFx.at(PhotoFx.PRINT_AT).slide).to.equal(0)
			expect(LoopQuickRules.leave(true, 1.22, 1.2)).to.be.near(0.77, 1e-9)
			expect(LoopQuickRules.cardWait(true, 0.45, 0.7)).to.be.near(0.35, 1e-9)
		end)

		it("the upright print starts hidden inside the camera's body", function()
			-- CleanACat_Prop_PhotoCamera's body: 1.4 wide, 0.88 high, 0.7 deep
			local wide, tall = WashFinalRules.cardSize(0.7, 0.88)
			expect(wide).to.equal(0.6)
			expect(tall).to.equal(0.72)
			local smallWide, smallTall = WashFinalRules.cardSize(0.4, 0.5)
			expect(smallWide < 0.4 and smallTall < 0.5).to.equal(true)
			local anyWide, anyTall = WashFinalRules.cardSize(0 / 0, -1)
			expect(anyWide).to.equal(WashFinalRules.CARD.X)
			expect(anyTall).to.equal(WashFinalRules.CARD.Y)
			expect(WashFinalRules.OUT > 0.5 and WashFinalRules.OUT < 1).to.equal(true)
		end)

		it("the claw shot stays when a paw is done and while the cat only shakes", function()
			expect(WashFinalRules.keepShot(true, true)).to.equal(true)
			expect(WashFinalRules.keepShot(true, false)).to.equal(false)
			local at, look = Vector3.new(4, 2, 1), Vector3.new(0, 0, -1)
			-- he has not moved
			expect(WashFinalRules.retake(at, look, at, look, at, look)).to.equal(false)
			-- mid shake: away from the anchor, but not still since the last look
			local shaken = at + Vector3.new(0.3, 0, 0)
			expect(WashFinalRules.retake(at, look, at, look, shaken, look)).to.equal(false)
			-- back where he stood after the shake
			expect(WashFinalRules.retake(at, look, shaken, look, at, look)).to.equal(false)
			-- a small sway is not a move
			local sway = at + Vector3.new(0.1, 0, 0)
			expect(WashFinalRules.retake(at, look, sway, look, sway, look)).to.equal(false)
		end)

		it("the claw shot is taken again once the cat stands somewhere new", function()
			local at, look = Vector3.new(4, 2, 1), Vector3.new(0, 0, -1)
			local moved = at + Vector3.new(0.4, 0, 0)
			expect(WashFinalRules.retake(at, look, moved, look, moved, look)).to.equal(true)
			local turned = Vector3.new(1, 0, 0)
			expect(WashFinalRules.retake(at, look, at, turned, at, turned)).to.equal(true)
			-- still turning: not yet
			local half = Vector3.new(1, 0, -1)
			expect(WashFinalRules.retake(at, look, at, half, at, turned)).to.equal(false)
			expect(WashFinalRules.MOVE).to.equal(StepsFinishRules.REFRAME)
		end)

		it("a tap that misses is forgiven only while the camera eases in", function()
			expect(WashFinalRules.forgives(true, 0)).to.equal(true)
			expect(WashFinalRules.forgives(true, WashFinalRules.SETTLE)).to.equal(true)
			expect(WashFinalRules.forgives(true, WashFinalRules.SETTLE + 0.01)).to.equal(false)
			expect(WashFinalRules.forgives(true, math.huge)).to.equal(false)
			expect(WashFinalRules.forgives(true, 0 / 0)).to.equal(false)
			expect(WashFinalRules.forgives(true, -1)).to.equal(false)
		end)
	end)
end
