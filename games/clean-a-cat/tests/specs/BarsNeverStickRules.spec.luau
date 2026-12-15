--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BarsNeverStickRules = require(Shared:WaitForChild("BarsNeverStickRules"))
	local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local StepsFinishRules = require(Shared:WaitForChild("StepsFinishRules"))
	local WashDraft = require(Shared:WaitForChild("WashDraft"))

	local STROKE = 2.5 -- studs of brushing for one stroke, as ScrubController's STROKE_TRAVEL
	local ALL = { "Head", "Body", "Tail", "Paws" }
	local PUFFS = 14 -- ScrubController's LATHER.count
	local STEP = 0.3 -- studs between two pointer samples of a steady drag

	-- One drag over the cat: the studs it spends on each part, in order (a part name, or "" for a prop that is no
	-- part of this cat's coat).
	type Drag = { { part: string, studs: number } }

	-- Round 4's steady stroke "across the middle of the cat": over a front leg, the body and the tail's root.
	local ACROSS: Drag = {
		{ part = "Paws", studs = 0.6 },
		{ part = "Body", studs = 1.8 },
		{ part = "Tail", studs = 0.6 },
	}
	-- Wash 3's "down" stroke: from the head down the chest to the paws.
	local DOWN: Drag = {
		{ part = "Head", studs = 0.9 },
		{ part = "Body", studs = 1.5 },
		{ part = "Paws", studs = 0.6 },
	}
	-- A child's short rub on the tummy: under a stroke's worth, on the body only.
	local SHORT: Drag = { { part = "Body", studs = 1.5 } }

	-- Replays `drags` on a cat whose brush step takes `total` strokes. At most one stroke counts a drag (a steady
	-- drag is about as long as the gap between two strokes). Returns the strokes counted after each drag.
	-- `never`: with barsNeverStick; else the rules as round 4 ran them (brushParts with stepsFinish, every part left
	-- within the camera's reach).
	local function replay(total: number, drags: { Drag }, never: boolean): { number }
		local state = BrushPartsRules.new(ALL, total)
		local counts: { number } = {}
		for _, drag in drags do
			local counted = false
			for _, leg in drag do
				local part: string? = if leg.part ~= "" then leg.part else nil
				for _ = 1, math.floor(leg.studs / STEP + 0.5) do
					local ready: string? = nil
					if never then
						if BarsNeverStickRules.brush(state, STEP, STROKE) then
							ready = BarsNeverStickRules.pick(
								state,
								part,
								{ "Body", "Paws", "Tail", "Head" }
							)
						end
					else
						ready = BrushPartsRules.brush(
							state,
							part,
							STEP,
							STROKE,
							StepsFinishRules.help(true),
							{ Head = true, Body = true, Tail = true, Paws = true }
						)
					end
					if ready ~= nil and not counted then
						counted = true
						local took: string = ready :: string
						if never then
							BarsNeverStickRules.stroke(state, took)
						else
							BrushPartsRules.stroke(state, took)
						end
					end
				end
			end
			table.insert(counts, state.count)
		end
		return counts
	end

	-- The most drags in a row that counted nothing, before the step finished.
	local function longestStall(counts: { number }, total: number): number
		local worst, run, last = 0, 0, 0
		for _, count in counts do
			if last >= total then
				break
			end
			run = if count == last then run + 1 else 0
			worst = math.max(worst, run)
			last = count
		end
		return worst
	end

	local function times(drag: Drag, count: number): { Drag }
		local out: { Drag } = {}
		for _ = 1, count do
			table.insert(out, drag)
		end
		return out
	end

	describe("BarsNeverStickRules (barsNeverStick, issue 3179)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BarsNeverStickRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BarsNeverStickRules.FLAG]).to.equal(true)
		end)

		describe("the brush, on round 4's strokes", function()
			it("the round 4 rules stall on steady strokes across the middle (the bug)", function()
				-- 6 strokes: a slow starter cat's 10 with brushQuick, as washes 2 to 4 of round 4
				local counts = replay(6, times(ACROSS, 12), false)
				expect(longestStall(counts, 6) >= 1).to.equal(true)
				expect(counts[6] < 6).to.equal(true) -- not full in the step's own stroke count
			end)

			it(
				"every steady stroke across the middle moves the bar, full in the stroke count",
				function()
					for _, total in { 4, 5, 6, 8, 10 } do
						local counts = replay(total, times(ACROSS, total), true)
						expect(longestStall(counts, total)).to.equal(0)
						expect(counts[total]).to.equal(total)
					end
				end
			)

			it("wash 3's five down strokes then strokes across never stall", function()
				local drags = times(DOWN, 5)
				for _, drag in times(ACROSS, 3) do
					table.insert(drags, drag)
				end
				local counts = replay(6, drags, true)
				expect(longestStall(counts, 6)).to.equal(0)
				expect(counts[6]).to.equal(6)
			end)

			it(
				"short rubs add up over lifts: two under a stroke's worth make one stroke",
				function()
					local counts = replay(6, times(SHORT, 12), true)
					expect(longestStall(counts, 6) <= 1).to.equal(true)
					expect(counts[12]).to.equal(6)
				end
			)

			it("brushing on a prop that is no part of the coat still counts", function()
				local prop: Drag = { { part = "", studs = 3 } }
				local counts = replay(6, times(prop, 6), true)
				expect(counts[6]).to.equal(6)
			end)

			it("takes no fewer strokes than the step asks for, however long the drag", function()
				local state = BrushPartsRules.new(ALL, 6)
				local counted = 0
				for _ = 1, 400 do -- 120 studs in one drag
					if BarsNeverStickRules.brush(state, STEP, STROKE) then
						local part = BarsNeverStickRules.pick(state, "Body", nil)
						expect(part).to.be.ok()
						BarsNeverStickRules.stroke(state, part :: string)
						counted += 1
					end
				end
				expect(counted).to.equal(6)
				expect(state.count).to.equal(6)
				expect(BrushPartsRules.finished(state)).to.equal(true)
				expect(BarsNeverStickRules.brush(state, STEP, STROKE)).to.equal(false)
			end)

			it("never counts a stroke on less than a stroke's worth of brushing", function()
				local state = BrushPartsRules.new(ALL, 6)
				local travel = 0
				for _ = 1, 400 do
					travel += STEP
					if BarsNeverStickRules.brush(state, STEP, STROKE) then
						expect(travel >= STROKE * (state.count + 1) - 1e-6).to.equal(true)
						BarsNeverStickRules.stroke(
							state,
							BarsNeverStickRules.pick(state, nil, nil) :: string
						)
					end
				end
			end)

			it("keeps at most CARRY strokes' worth over a stroke", function()
				local state = BrushPartsRules.new(ALL, 6)
				BarsNeverStickRules.brush(state, 100, STROKE)
				expect(state.pool).to.equal(1 + BarsNeverStickRules.CARRY)
				BarsNeverStickRules.stroke(state, "Body")
				expect(state.pool).to.equal(BarsNeverStickRules.CARRY)
			end)

			it("ignores bad travel", function()
				local state = BrushPartsRules.new(ALL, 6)
				for _, bad in { 0 / 0, -5, math.huge, -math.huge, 0 } do
					expect(BarsNeverStickRules.brush(state, bad, STROKE)).to.equal(false)
				end
				expect(state.pool).to.equal(0)
			end)
		end)

		describe("the part a stroke is for", function()
			it("is the part under the brush while that is still to do", function()
				local state = BrushPartsRules.new(ALL, 6)
				expect(BarsNeverStickRules.pick(state, "Tail", { "Body", "Head" })).to.equal("Tail")
			end)

			it("is the nearest part still to do once the one under the brush is done", function()
				local state = BrushPartsRules.new(ALL, 6, 2) -- the Head has its two strokes
				expect(BrushPartsRules.isDone(state, "Head")).to.equal(true)
				expect(BarsNeverStickRules.pick(state, "Head", { "Head", "Paws", "Body", "Tail" })).to.equal(
					"Paws"
				)
				expect(BarsNeverStickRules.pick(state, "Head", nil)).to.equal("Body")
				expect(BarsNeverStickRules.pick(state, nil, nil)).to.equal("Body")
				expect(BarsNeverStickRules.pick(state, "Wing", { "Tail" })).to.equal("Tail")
			end)

			it("is nothing once the step is finished", function()
				local state = BrushPartsRules.new(ALL, 6, 6)
				expect(BarsNeverStickRules.pick(state, "Tail", ALL)).to.equal(nil)
				expect(BarsNeverStickRules.stroke(state, "Tail")).to.equal(false)
			end)

			it(
				"always finds a part while strokes are left, so the last stroke can count",
				function()
					for _, total in { 1, 2, 3, 5, 6, 8, 10 } do
						for parts = 1, 4 do
							local names = table.move(ALL, 1, parts, 1, {})
							local state = BrushPartsRules.new(names, total)
							for _ = 1, total do
								BarsNeverStickRules.brush(state, STROKE, STROKE)
								local part = BarsNeverStickRules.pick(state, names[1], nil)
								expect(part).to.be.ok()
								BarsNeverStickRules.stroke(state, part :: string)
							end
							expect(BrushPartsRules.finished(state)).to.equal(true)
						end
					end
				end
			)
		end)

		describe("the brush bar", function()
			it("moves with every drag and is full only on the last counted stroke", function()
				local state = BrushPartsRules.new(ALL, 6)
				local last = BarsNeverStickRules.brushFill(state)
				expect(last).to.equal(0)
				for _ = 1, 8 do -- one stroke's worth, a sample at a time
					BarsNeverStickRules.brush(state, STROKE / 8, STROKE)
					local fill = BarsNeverStickRules.brushFill(state)
					expect(fill >= last).to.equal(true)
					last = fill
				end
				expect(last).to.be.near(BarsNeverStickRules.PARTIAL_MOST / 6, 1e-6)
				BarsNeverStickRules.stroke(state, "Body")
				expect(BarsNeverStickRules.brushFill(state)).to.be.near(1 / 6, 1e-6)
				for _ = 2, 6 do
					expect(BarsNeverStickRules.brushFill(state) < 1).to.equal(true)
					BarsNeverStickRules.brush(state, STROKE * 3, STROKE)
					expect(BarsNeverStickRules.brushFill(state) < 1).to.equal(true)
					BarsNeverStickRules.stroke(
						state,
						BarsNeverStickRules.pick(state, nil, nil) :: string
					)
				end
				expect(BarsNeverStickRules.brushFill(state)).to.equal(1)
			end)
		end)

		describe("the foam", function()
			local FULL = WashDraft.FOAM_TRAVEL

			-- The puffs on the cat as round 4 ran it.
			local function old(swirl: number): number
				return math.clamp(math.floor(swirl / FULL * PUFFS), 0, PUFFS)
			end

			it("round 4's drag that ended a puff short sat at 93% (the bug)", function()
				local swirl = FULL - 0.5 -- half a stud short of the step's rubbing
				expect(old(swirl)).to.equal(PUFFS - 1)
				expect(old(swirl) / PUFFS).to.be.near(0.93, 0.005)
			end)

			it("the same drag finishes: every puff is on from 90% of the rubbing", function()
				expect(BarsNeverStickRules.foamWant(FULL - 0.5, FULL, PUFFS)).to.equal(PUFFS)
				expect(BarsNeverStickRules.foamFill(FULL - 0.5, FULL)).to.equal(1)
				expect(BarsNeverStickRules.foamWant(FULL * 0.9, FULL, PUFFS)).to.equal(PUFFS)
				expect(BarsNeverStickRules.foamWant(FULL * 2, FULL, PUFFS)).to.equal(PUFFS)
			end)

			it("is not full before 90%, and puffs pop in one a share until then", function()
				expect(BarsNeverStickRules.foamWant(FULL * 0.89, FULL, PUFFS)).to.equal(12)
				expect(BarsNeverStickRules.foamFill(FULL * 0.89, FULL) < 1).to.equal(true)
				for puffs = 0, 12 do
					local swirl = (puffs + 0.5) / PUFFS * FULL
					expect(BarsNeverStickRules.foamWant(swirl, FULL, PUFFS)).to.equal(old(swirl))
				end
			end)

			it("the bar moves with every bit of rubbing and never goes back", function()
				local last = 0
				local swirl = 0
				while swirl < FULL * 0.9 - 0.2 do
					swirl += 0.2
					local fill = BarsNeverStickRules.foamFill(swirl, FULL)
					expect(fill > last).to.equal(true)
					last = fill
				end
				expect(BarsNeverStickRules.foamFill(FULL * 0.45, FULL)).to.be.near(0.5, 1e-6)
			end)

			it("the bar is full exactly when the foam is all on", function()
				for _, full in { WashDraft.FOAM_TRAVEL, 12, 26, 34 } do
					local swirl = 0
					while swirl < full * 1.2 do
						swirl += 0.07
						local allOn = BarsNeverStickRules.foamWant(swirl, full, PUFFS) == PUFFS
						expect(BarsNeverStickRules.foamFill(swirl, full) >= 1).to.equal(allOn)
					end
				end
			end)

			it("ignores bad numbers", function()
				for _, bad in { 0 / 0, -1, 0, -math.huge } do
					expect(BarsNeverStickRules.foamWant(bad, FULL, PUFFS)).to.equal(0)
					expect(BarsNeverStickRules.foamFill(bad, FULL)).to.equal(0)
				end
				expect(BarsNeverStickRules.foamWant(math.huge, FULL, PUFFS)).to.equal(0)
				expect(BarsNeverStickRules.foamWant(5, FULL, 0)).to.equal(0)
				expect(BarsNeverStickRules.foamWant(5, 0, PUFFS)).to.equal(PUFFS)
			end)
		end)
	end)
end
