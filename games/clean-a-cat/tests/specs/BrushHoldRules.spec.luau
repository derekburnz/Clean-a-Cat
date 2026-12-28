--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BrushHoldRules = require(Shared:WaitForChild("BrushHoldRules")) :: any
	local WashFinalRules = require(Shared:WaitForChild("WashFinalRules")) :: any
	local WashTrimRules = require(Shared:WaitForChild("WashTrimRules")) :: any
	local BarsNeverStickRules = require(Shared:WaitForChild("BarsNeverStickRules")) :: any
	local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules")) :: any

	local ALL = { "Head", "Body", "Tail", "Paws" }
	local STROKES = 5
	local OLD_TRAVEL = 2.5 -- ScrubController's STROKE_TRAVEL
	local STEP = 0.1 -- studs between two pointer samples
	local SPEED = 6 -- studs a second the pointer moves

	-- One press goes down in the rinse, rubs `rinsed` studs there and is never lifted; the brush step then opens and it
	-- rubs on, counted as ScrubController counts it (washTrim, barsNeverStick and washFinal on). Returns the brush bar
	-- right after the step opened, after one more second, and the seconds until it was full (nil: not in 30).
	local function held(on: boolean, rinsed: number): (number, number, number?)
		local press, workPress = 1, -1
		for _ = 1, math.floor(rinsed / STEP) do
			workPress = press -- onPointer in any other step
		end
		local state = BrushPartsRules.new(ALL, STROKES)
		local gap = WashTrimRules.strokeGap(true, 0.45)
		local clock, lastStroke, counted = 0, -math.huge, 0
		local opened = BarsNeverStickRules.brushFill(state)
		local second = opened
		while clock < 30 do
			clock += STEP / SPEED
			if BrushHoldRules.counts(on, WashFinalRules.brushes(true, press, workPress)) then
				local travel = WashFinalRules.strokeTravel(
					true,
					counted,
					WashTrimRules.strokeTravel(true, OLD_TRAVEL)
				)
				BarsNeverStickRules.brush(state, STEP, travel)
				if state.pool >= 1 and clock - lastStroke >= gap then
					local part = BarsNeverStickRules.pick(state, "Body", ALL)
					if part ~= nil then
						BarsNeverStickRules.stroke(state, part)
						state.pool = WashFinalRules.keep(true, state.pool)
						lastStroke = clock
						counted += 1
					end
				end
			end
			if clock <= 1 then
				second = BarsNeverStickRules.brushFill(state)
			end
			if BrushPartsRules.finished(state) then
				return opened, second, clock
			end
		end
		return opened, second, nil
	end

	describe("BrushHoldRules (brushHold, issue 4728)", function()
		it("off, a press held from the rinse never brushes (Derek's report)", function()
			local opened, second, done = held(false, 12)
			expect(opened).to.equal(0)
			expect(second).to.equal(0)
			expect(done).to.equal(nil)
		end)

		it("on, a press held from the rinse brushes to the end with no lift", function()
			local _, second, done = held(true, 12)
			expect(second > 0).to.equal(true)
			expect(done ~= nil and done < 6).to.equal(true)
		end)

		it("on, the bar opens at 0 and the rinse's rubbing adds nothing to it", function()
			for _, rinsed in { 0.5, 12, 60 } do
				local opened, second, done = held(true, rinsed)
				local _, shortSecond, shortDone = held(true, 0.5)
				expect(opened).to.equal(0)
				expect(second).to.equal(shortSecond)
				expect(done).to.equal(shortDone)
				-- issue 3214: a rinse drag filled 85% of the bar before the step was seen
				expect(second < 0.5).to.equal(true)
			end
		end)

		it("a new press brushes with the switch on or off", function()
			expect(BrushHoldRules.counts(false, WashFinalRules.brushes(true, 2, 1))).to.equal(true)
			expect(BrushHoldRules.counts(true, WashFinalRules.brushes(true, 2, 1))).to.equal(true)
		end)

		it("the step opens once, at the first look that finds it taking input", function()
			expect(BrushHoldRules.opens(false, true)).to.equal(true)
			expect(BrushHoldRules.opens(true, true)).to.equal(false)
			expect(BrushHoldRules.opens(true, false)).to.equal(false)
			expect(BrushHoldRules.opens(false, false)).to.equal(false)
		end)
	end)
end
