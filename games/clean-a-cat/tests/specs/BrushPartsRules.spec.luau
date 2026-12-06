--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BrushPartsRules = require(Shared:WaitForChild("BrushPartsRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local WashPace = require(Shared:WaitForChild("WashPace"))

	local STROKE = 2.5 -- studs of brushing for one stroke, as ScrubController's STROKE_TRAVEL
	local ALL = { "Head", "Body", "Tail", "Paws" }

	-- Brushes `part` until one stroke of it counts (or `tries` steps pass). Returns the part that took the stroke.
	local function strokeOn(state: BrushPartsRules.State, part: string?, tries: number?): string?
		for _ = 1, tries or 100 do
			local ready = BrushPartsRules.brush(state, part, 0.5, STROKE)
			if ready ~= nil then
				BrushPartsRules.stroke(state, ready)
				return ready
			end
		end
		return nil
	end

	describe("BrushPartsRules (brushParts, issue 1731)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BrushPartsRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BrushPartsRules.FLAG]).to.equal(true)
		end)

		it("names the part from the cat model's groups, and the rest is the Body", function()
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_Sit_Head")).to.equal("Head")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_Sit_Tail")).to.equal("Tail")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_Sit_LegF1")).to.equal("Paws")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_Sit_LegF2")).to.equal("Paws")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_LegB2")).to.equal("Paws")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_Loaf_Paws")).to.equal("Paws")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_Sit_Body")).to.equal("Body")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Suds_Dirty_Sit_Mud07")).to.equal("Body")
			expect(BrushPartsRules.partOf("CleanACat_Cat_Jade_Dirty_Sit_Prop2")).to.equal("Body")
			expect(BrushPartsRules.partOf("PH_Bow")).to.equal("Body")
			expect(BrushPartsRules.partOf("Headband")).to.equal("Body")
			expect(BrushPartsRules.partOf(nil)).to.equal("Body")
		end)

		it("shares the step's strokes over all but one of the parts", function()
			expect(BrushPartsRules.per(4, 8)).to.equal(3) -- washPace: 3 + 3 + 2
			expect(BrushPartsRules.per(4, 6)).to.equal(2) -- and the Pro Brush
			expect(BrushPartsRules.per(4, 3)).to.equal(1) -- the old pace: a stroke a part
			expect(BrushPartsRules.per(4, 2)).to.equal(1)
			expect(BrushPartsRules.per(3, 8)).to.equal(4)
			expect(BrushPartsRules.per(2, 8)).to.equal(8)
			expect(BrushPartsRules.per(1, 8)).to.equal(8)
			expect(BrushPartsRules.per(0, 0)).to.equal(1)
		end)

		it(
			"can always be finished with one part left out, at every stroke count the game has",
			function()
				for parts = 2, #ALL do
					for total = 1, WashPace.MAX_STROKES + 4 do
						local per = BrushPartsRules.per(parts, total)
						expect((parts - BrushPartsRules.SPARE) * per >= total).to.equal(true)
					end
				end
			end
		)

		it(
			"counts a stroke only once the part under the brush has had a stroke's travel",
			function()
				local state = BrushPartsRules.new(ALL, 8)
				expect(BrushPartsRules.brush(state, "Head", 1, STROKE)).to.equal(nil)
				expect(BrushPartsRules.brush(state, "Body", 1, STROKE)).to.equal(nil)
				expect(BrushPartsRules.brush(state, "Head", 1, STROKE)).to.equal(nil)
				expect(BrushPartsRules.brush(state, "Head", 0.5, STROKE)).to.equal("Head")
				-- the same answer until the caller counts it (its gap between strokes)
				expect(BrushPartsRules.brush(state, "Head", 0, STROKE)).to.equal("Head")
				expect(BrushPartsRules.stroke(state, "Head")).to.equal(false)
				expect(state.count).to.equal(1)
				expect(state.strokes.Head).to.equal(1)
				-- the Body keeps the stud it had
				expect(BrushPartsRules.brush(state, "Body", 1.5, STROKE)).to.equal("Body")
			end
		)

		it("marks a part done after its strokes, and brushing it again counts nothing", function()
			local state = BrushPartsRules.new(ALL, 8)
			expect(strokeOn(state, "Head")).to.equal("Head")
			expect(strokeOn(state, "Head")).to.equal("Head")
			expect(BrushPartsRules.isDone(state, "Head")).to.equal(false)
			expect(strokeOn(state, "Head")).to.equal("Head")
			expect(BrushPartsRules.isDone(state, "Head")).to.equal(true)
			expect(BrushPartsRules.left(state)).to.deepEqual({ "Body", "Tail", "Paws" })
			-- a stroke's worth more on the head: nothing
			for _ = 1, 5 do
				expect(BrushPartsRules.brush(state, "Head", 0.5, STROKE)).to.equal(nil)
			end
			expect(state.count).to.equal(3)
		end)

		it("says a part is done on the stroke that finishes it", function()
			local state = BrushPartsRules.new(ALL, 3) -- a stroke a part
			BrushPartsRules.brush(state, "Tail", STROKE, STROKE)
			expect(BrushPartsRules.stroke(state, "Tail")).to.equal(true)
			expect(BrushPartsRules.isDone(state, "Tail")).to.equal(true)
		end)

		it("ends the step when enough parts are done, whichever part is left out", function()
			for _, skipped in ALL do
				local state = BrushPartsRules.new(ALL, 8)
				local strokes = 0
				for _, part in ALL do
					if part ~= skipped then
						while
							not BrushPartsRules.isDone(state, part)
							and not BrushPartsRules.finished(state)
						do
							expect(strokeOn(state, part)).to.equal(part)
							strokes += 1
						end
					end
				end
				expect(BrushPartsRules.finished(state)).to.equal(true)
				expect(strokes).to.equal(8)
				expect(state.count).to.equal(8)
				expect(state.strokes[skipped]).to.equal(0)
				expect(#BrushPartsRules.left(state)).to.equal(0)
			end
		end)

		it("finishes the part under the brush with the step's last stroke", function()
			local state = BrushPartsRules.new(ALL, 8) -- 3 a part: Head 3, Body 3, Tail 2
			for _ = 1, 3 do
				strokeOn(state, "Head")
				strokeOn(state, "Body")
			end
			BrushPartsRules.brush(state, "Tail", STROKE, STROKE)
			expect(BrushPartsRules.stroke(state, "Tail")).to.equal(false)
			BrushPartsRules.brush(state, "Tail", STROKE, STROKE)
			expect(BrushPartsRules.stroke(state, "Tail")).to.equal(true)
			expect(BrushPartsRules.finished(state)).to.equal(true)
			-- and nothing counts after the end
			expect(BrushPartsRules.brush(state, "Paws", 10, STROKE)).to.equal(nil)
			expect(BrushPartsRules.stroke(state, "Paws")).to.equal(false)
			expect(state.count).to.equal(8)
		end)

		it("hands over a stroke a part earned while the caller's gap ran", function()
			local state = BrushPartsRules.new(ALL, 8)
			expect(BrushPartsRules.brush(state, "Head", STROKE, STROKE)).to.equal("Head")
			-- not counted yet; the brush moves on to the body
			expect(BrushPartsRules.brush(state, "Body", 0.2, STROKE)).to.equal("Head")
			BrushPartsRules.stroke(state, "Head")
			expect(state.strokes.Head).to.equal(1)
			expect(state.strokes.Body).to.equal(0)
			expect(BrushPartsRules.brush(state, "Body", 0.2, STROKE)).to.equal(nil)
		end)

		it(
			"helps the next part along when the brushing counts nothing, so the step cannot stick",
			function()
				local state = BrushPartsRules.new(ALL, 8)
				for _ = 1, 3 do
					strokeOn(state, "Head")
				end
				-- only the done head is brushed from here: every HELP_STROKES strokes' worth is one stroke for the Body
				local need = STROKE * BrushPartsRules.HELP_STROKES
				expect(BrushPartsRules.brush(state, "Head", need - 0.5, STROKE)).to.equal(nil)
				expect(BrushPartsRules.brush(state, "Head", 0.5, STROKE)).to.equal("Body")
				BrushPartsRules.stroke(state, "Body")
				expect(state.wasted).to.equal(0)
				expect(BrushPartsRules.brush(state, "Head", need - 0.5, STROKE)).to.equal(nil)
				-- brushing off any part of this cat is the same
				expect(BrushPartsRules.brush(state, nil, 0.5, STROKE)).to.equal("Body")
				BrushPartsRules.stroke(state, "Body")
				local guard = 0
				while not BrushPartsRules.finished(state) and guard < 1000 do
					guard += 1
					local ready = BrushPartsRules.brush(state, "Head", 1, STROKE)
					if ready ~= nil then
						BrushPartsRules.stroke(state, ready)
					end
				end
				expect(BrushPartsRules.finished(state)).to.equal(true)
				expect(state.count).to.equal(8)
			end
		)

		it("starts the wasted count again when a stroke counts", function()
			local state = BrushPartsRules.new(ALL, 3)
			strokeOn(state, "Head")
			BrushPartsRules.brush(
				state,
				"Head",
				STROKE * BrushPartsRules.HELP_STROKES - 0.5,
				STROKE
			)
			expect(strokeOn(state, "Body")).to.equal("Body")
			expect(state.wasted).to.equal(0)
			expect(BrushPartsRules.brush(state, "Head", 1, STROKE)).to.equal(nil)
		end)

		it("adds nothing for a bad travel", function()
			local state = BrushPartsRules.new(ALL, 8)
			expect(BrushPartsRules.brush(state, "Head", 0 / 0, STROKE)).to.equal(nil)
			expect(BrushPartsRules.brush(state, "Head", -5, STROKE)).to.equal(nil)
			expect(BrushPartsRules.brush(state, "Head", math.huge, STROKE)).to.equal(nil)
			expect(BrushPartsRules.brush(state, nil, math.huge, STROKE)).to.equal(nil)
			expect(state.travel.Head).to.equal(0)
			expect(state.wasted).to.equal(0)
		end)

		it(
			"picks a step up part way, giving the strokes already counted to the parts in order",
			function()
				local state = BrushPartsRules.new(ALL, 8, 5)
				expect(state.count).to.equal(5)
				expect(state.strokes).to.deepEqual({ Head = 3, Body = 2, Tail = 0, Paws = 0 })
				expect(BrushPartsRules.left(state)).to.deepEqual({ "Body", "Tail", "Paws" })
				expect(BrushPartsRules.new(ALL, 8, 99).count).to.equal(8)
				expect(BrushPartsRules.finished(BrushPartsRules.new(ALL, 8, 8))).to.equal(true)
				expect(BrushPartsRules.new(ALL, 8, -3).count).to.equal(0)
				expect(BrushPartsRules.new(ALL, 8, 0 / 0).count).to.equal(0)
			end
		)

		it("works for a cat with fewer parts, down to one", function()
			local two = BrushPartsRules.new({ "Head", "Body" }, 3)
			for _ = 1, 3 do
				expect(strokeOn(two, "Body")).to.equal("Body")
			end
			expect(BrushPartsRules.finished(two)).to.equal(true)
			local one = BrushPartsRules.new({ "Body" }, 2)
			expect(strokeOn(one, "Body")).to.equal("Body")
			expect(BrushPartsRules.isDone(one, "Body")).to.equal(false)
			expect(strokeOn(one, "Body")).to.equal("Body")
			expect(BrushPartsRules.finished(one)).to.equal(true)
			-- a part this cat does not have is brushing that counts nothing
			expect(BrushPartsRules.isDone(one, "Tail")).to.equal(false)
		end)
	end)
end
