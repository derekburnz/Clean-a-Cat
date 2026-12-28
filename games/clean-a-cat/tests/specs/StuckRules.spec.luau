--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local StuckRules = require(Shared:WaitForChild("StuckRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	local function moment(over: { [string]: any }?): any
		local m: { [string]: any } = {
			on = true,
			idle = StuckRules.IDLE_SECONDS,
			washing = false,
			busy = false,
			goal = "secondTub",
			ready = false,
			lastGoal = nil,
			sinceLast = math.huge,
		}
		for k, v in over or {} do
			m[k] = v
		end
		return m
	end

	describe("StuckRules (issue 2211)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StuckRules.FLAG]).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[StuckRules.CLEAR_FLAG]).to.equal(true)
		end)

		it("shows only after the idle time", function()
			expect(StuckRules.due(moment({ idle = StuckRules.IDLE_SECONDS - 0.1 }))).to.equal(false)
			expect(StuckRules.due(moment())).to.equal(true)
			expect(StuckRules.due(moment({ idle = 0 / 0 }))).to.equal(false)
		end)

		it(
			"never shows in a wash, over a window, with no goal, a goal to claim, or with the switch off",
			function()
				expect(StuckRules.due(moment({ washing = true }))).to.equal(false)
				expect(StuckRules.due(moment({ busy = true }))).to.equal(false)
				local noGoal = moment()
				noGoal.goal = nil
				expect(StuckRules.due(noGoal)).to.equal(false)
				expect(StuckRules.due(moment({ ready = true }))).to.equal(false)
				expect(StuckRules.due(moment({ on = false }))).to.equal(false)
			end
		)

		it("shows the same goal at most once every few minutes, a new goal at once", function()
			local again = { lastGoal = "secondTub", sinceLast = StuckRules.AGAIN_SECONDS - 1 }
			expect(StuckRules.due(moment(again))).to.equal(false)
			again.sinceLast = StuckRules.AGAIN_SECONDS
			expect(StuckRules.due(moment(again))).to.equal(true)
			expect(StuckRules.due(moment({ lastGoal = "hireJo", sinceLast = 1 }))).to.equal(true)
		end)

		it("goes after its time, on anything useful, and when a wash or window comes up", function()
			local shown = moment({ lastGoal = "secondTub", sinceLast = 0 })
			expect(StuckRules.gone(shown, 1, false)).to.equal(false)
			expect(StuckRules.gone(shown, StuckRules.SHOW_SECONDS, false)).to.equal(true)
			expect(StuckRules.gone(shown, 1, true)).to.equal(true)
			expect(StuckRules.gone(moment({ lastGoal = "secondTub", washing = true }), 1, false)).to.equal(
				true
			)
			expect(StuckRules.gone(moment({ lastGoal = "secondTub", busy = true }), 1, false)).to.equal(
				true
			)
			expect(StuckRules.gone(moment({ lastGoal = "hireJo" }), 1, false)).to.equal(true)
			expect(StuckRules.gone(moment({ lastGoal = "secondTub", on = false }), 1, false)).to.equal(
				true
			)
		end)

		it(
			"bounces between the button and its height, and holds still with Reduced Motion",
			function()
				for t = 0, 3, 0.05 do
					local d = StuckRules.bounce(t, false)
					expect(d >= 0 and d <= StuckRules.BOUNCE + 1e-6).to.equal(true)
					expect(StuckRules.bounce(t, true)).to.equal(0)
				end
				expect(
					StuckRules.bounce(0.5 / StuckRules.BOUNCE_HZ, false) > StuckRules.BOUNCE - 0.01
				).to.equal(true)
			end
		)

		it("puts the hand over the button, or under it at the top of the screen", function()
			local low = { at = Vector2.new(20, 300), size = Vector2.new(80, 80) }
			local spot, facing = StuckRules.handAt(low, 84, 10, 18)
			expect(facing).to.equal("down")
			expect(spot.X).to.equal(60)
			expect(spot.Y).to.equal(300 - 42)
			local high = { at = Vector2.new(20, 30), size = Vector2.new(80, 80) }
			local under, toward = StuckRules.handAt(high, 84, 10, 18)
			expect(toward).to.equal("up")
			expect(under.X).to.equal(60)
			expect(under.Y).to.equal(30 + 80 + 18 + 42)
		end)

		it("keeps the card high in the middle and on screen", function()
			local card = Vector2.new(300, 120)
			local middle = StuckRules.cardAt(card, Vector2.new(667, 375), 10)
			expect(middle.X).to.equal((667 - 300) / 2)
			expect(middle.Y).to.equal(75)
			local tiny = StuckRules.cardAt(card, Vector2.new(320, 140), 10)
			expect(tiny.X).to.equal(10)
			expect(tiny.Y).to.equal(10)
		end)

		it("moves the card the least way off the HUD and the hand (stuckClear)", function()
			local card, screen = Vector2.new(200, 100), Vector2.new(700, 300)
			local at = Vector2.new(350, 100)
			local far = { min = Vector2.new(0, 0), max = Vector2.new(60, 60), paid = false }
			expect(StuckRules.cardClear(at, card, screen, 10, { far }, 6)).to.equal(at)
			local row = { min = Vector2.new(0, 10), max = Vector2.new(500, 62), paid = false }
			local under = StuckRules.cardClear(at, card, screen, 10, { row }, 6)
			expect(under.X).to.equal(350)
			expect(under.Y).to.equal(62 + 6 + 50)
			local all = { min = Vector2.new(0, 0), max = screen, paid = false }
			expect(StuckRules.cardClear(at, card, screen, 10, { all }, 6)).to.equal(nil)
		end)

		it("goes beside and down when no straight move has room", function()
			-- a row of buttons over the whole width, and a tall offer under its right half (issue 5016)
			local card, screen = Vector2.new(200, 100), Vector2.new(700, 200)
			local at = Vector2.new(350, 60)
			local row = { min = Vector2.new(0, 0), max = Vector2.new(700, 60), paid = false }
			local offer = { min = Vector2.new(400, 0), max = Vector2.new(700, 120), paid = true }
			local spot = StuckRules.cardClear(at, card, screen, 10, { row, offer }, 6)
			expect(spot).to.be.ok()
			expect(spot.X).to.equal(400 - 6 - 100)
			expect(spot.Y).to.equal(60 + 6 + 50)
		end)
	end)
end
