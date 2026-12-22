--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local WashSidesRules = require(game:GetService("ReplicatedStorage").Shared.WashSidesRules)

	describe("WashSidesRules (washSides, issue 899)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, WashSidesRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WashSidesRules.FLAG]).to.equal(true)
		end)

		it("turns the scrub, the lather and the rinse once, half way", function()
			for _, step in { "scrub", "lather", "rinse" } do
				expect(WashSidesRules.due(step, 0.49, {})).to.equal(false)
				expect(WashSidesRules.due(step, 0.5, {})).to.equal(true)
				expect(WashSidesRules.due(step, 0.8, { [step] = true })).to.equal(false)
				expect(WashSidesRules.due(step, 1, {})).to.equal(false) -- a full bar shakes off instead
			end
			for _, step in { "brush", "claws" } do
				expect(WashSidesRules.due(step, 0.6, {})).to.equal(false)
			end
			expect(WashSidesRules.due(nil, 0.6, {})).to.equal(false)
			expect(WashSidesRules.due("scrub", 0 / 0, {})).to.equal(false)
		end)

		it("(starterSlow) turns twice, at a third and two thirds, one turn at a time", function()
			for _, step in { "scrub", "lather", "rinse" } do
				expect(WashSidesRules.dueOf(step, 0.3, 0, 2)).to.equal(false)
				expect(WashSidesRules.dueOf(step, 1 / 3, 0, 2)).to.equal(true)
				expect(WashSidesRules.dueOf(step, 0.5, 1, 2)).to.equal(false)
				expect(WashSidesRules.dueOf(step, 2 / 3, 1, 2)).to.equal(true)
				expect(WashSidesRules.dueOf(step, 0.9, 2, 2)).to.equal(false)
				expect(WashSidesRules.dueOf(step, 1, 0, 2)).to.equal(false)
				-- one turn is today's rule
				expect(WashSidesRules.dueOf(step, 0.49, 0, 1)).to.equal(false)
				expect(WashSidesRules.dueOf(step, 0.5, 0, 1)).to.equal(true)
				expect(WashSidesRules.dueOf(step, 0.8, 1, 1)).to.equal(false)
			end
			expect(WashSidesRules.dueOf("brush", 0.6, 0, 2)).to.equal(false)
			expect(WashSidesRules.dueOf(nil, 0.6, 0, 2)).to.equal(false)
			expect(WashSidesRules.dueOf("scrub", 0.6, 0, 0)).to.equal(false)
		end)

		it("brings the hidden rest round to the camera", function()
			local toCamera = Vector3.new(0, 1, 5) -- the camera in front, on +Z
			-- what is left sits on his back (-Z): about half a turn
			local yaw = WashSidesRules.yawFor(
				"scrub",
				{ Vector3.new(0, 0.5, -1), Vector3.new(0.2, 0.4, -1) },
				toCamera
			)
			expect(yaw).to.be.ok()
			expect(math.abs(math.abs(yaw :: number) - math.pi) < 0.25).to.equal(true)
			-- what is left already faces the camera: no turn
			expect(WashSidesRules.yawFor("rinse", { Vector3.new(0, 0.5, 1) }, toCamera)).to.equal(
				nil
			)
			expect(WashSidesRules.yawFor("rinse", {}, toCamera)).to.equal(nil)
			-- the lather turns a quarter
			expect(WashSidesRules.yawFor("lather", {}, toCamera)).to.equal(
				WashSidesRules.LATHER_TURN
			)
		end)

		it("(brushTurn, issue 4020) ships behind its own switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, WashSidesRules.BRUSH_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WashSidesRules.BRUSH_FLAG]).to.equal(true)
		end)

		it("(brushTurn) turns the brush half way round once, at half its bar", function()
			local brush = WashSidesRules.BRUSH
			-- the switch off, or not said: the brush keeps the front
			expect(WashSidesRules.dueOf(brush, 0.6, 0, 1)).to.equal(false)
			expect(WashSidesRules.dueOf(brush, 0.6, 0, 1, false)).to.equal(false)
			-- on: once, from half the bar, never at a full bar (the shake turns him back to the front)
			expect(WashSidesRules.dueOf(brush, 0.49, 0, 1, true)).to.equal(false)
			expect(WashSidesRules.dueOf(brush, 0.5, 0, 1, true)).to.equal(true)
			expect(WashSidesRules.dueOf(brush, 2 / 3, 0, 1, true)).to.equal(true) -- two of three strokes
			expect(WashSidesRules.dueOf(brush, 0.8, 1, 1, true)).to.equal(false)
			expect(WashSidesRules.dueOf(brush, 1, 0, 1, true)).to.equal(false)
			-- the claws and the bow still keep the front, and the other steps turn as before
			expect(WashSidesRules.dueOf("claws", 0.6, 0, 1, true)).to.equal(false)
			expect(WashSidesRules.dueOf("scrub", 0.5, 0, 1, true)).to.equal(true)
			expect(WashSidesRules.dueOf(nil, 0.6, 0, 1, true)).to.equal(false)
			-- half a turn, whatever is left on him: his back faces the camera
			expect(WashSidesRules.BRUSH_TURN).to.equal(math.pi)
			expect(WashSidesRules.yawFor(brush, {}, Vector3.new(0, 1, 5))).to.equal(math.pi)
		end)
	end)
end
