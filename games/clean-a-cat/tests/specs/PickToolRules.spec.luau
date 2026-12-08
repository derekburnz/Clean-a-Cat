--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PickToolRules = require(Shared:WaitForChild("PickToolRules"))

return function()
	describe("PickToolRules switch", function()
		it("is off by default (issue 1752: it touches the first session)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PickToolRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, PickToolRules.FLAG) ~= nil).to.equal(true)
		end)
	end)

	describe("PickToolRules.step", function()
		it("names the hand step under way", function()
			expect(PickToolRules.step("dirty", nil, false)).to.equal("scrub")
			expect(PickToolRules.step("clean", nil, false)).to.equal("brush")
			expect(PickToolRules.step("fluffed", "smell", false)).to.equal("lather")
			expect(PickToolRules.step("fluffed", "smell", true)).to.equal("rinse")
			expect(PickToolRules.step("fluffed", "claws", false)).to.equal("claws")
		end)

		it("has none at the bows, the photo or with no cat", function()
			expect(PickToolRules.step("fluffed", nil, false)).to.equal(nil)
			expect(PickToolRules.step("styled", nil, false)).to.equal(nil)
			expect(PickToolRules.step("waiting", nil, false)).to.equal(nil)
			expect(PickToolRules.step(nil, nil, false)).to.equal(nil)
			expect(PickToolRules.step("fluffed", "other", false)).to.equal(nil)
		end)

		it("holds the brush while later steps come first (stepOrder)", function()
			expect(PickToolRules.step("clean", nil, false, true)).to.equal(nil)
			expect(PickToolRules.step("clean", nil, false, false)).to.equal("brush")
			expect(PickToolRules.step("clean", "smell", false, true)).to.equal("lather")
			expect(PickToolRules.step("clean", "claws", false, true)).to.equal("claws")
			expect(PickToolRules.step("dirty", nil, false, true)).to.equal("scrub")
			expect(PickToolRules.step("clean", "perfume", false, false)).to.equal(nil)
		end)

		it("has a picture for every step", function()
			for _, step in PickToolRules.STEPS do
				expect(type(PickToolRules.ICON[step])).to.equal("string")
			end
		end)
	end)

	describe("PickToolRules.steps and shown", function()
		it("lists this wash's tools in order", function()
			local steps = PickToolRules.steps(true, { "bath", "claws", "noBows" }, true)
			expect(table.concat(steps, ",")).to.equal("scrub,brush,lather,rinse,claws")
			expect(table.concat(PickToolRules.steps(false, {}, true), ",")).to.equal("brush")
			expect(table.concat(PickToolRules.steps(true, { "bath" }, false), ",")).to.equal(
				"scrub,brush,lather"
			)
		end)

		it("puts the brush after the later steps when the plan says so (stepOrder)", function()
			local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
			expect(PickToolRules.BRUSH_LAST).to.equal(LaterStepRules.BRUSH_LAST)
			local plan = { "bath", "claws", PickToolRules.BRUSH_LAST, "perfume", "noBows" }
			expect(table.concat(PickToolRules.steps(true, plan, true), ",")).to.equal(
				"scrub,lather,rinse,claws,brush"
			)
			expect(
				table.concat(PickToolRules.steps(false, { PickToolRules.BRUSH_LAST }, true), ",")
			).to.equal("brush")
		end)

		it("shows at most three, the step's own always among them", function()
			local steps = { "scrub", "brush", "lather", "rinse", "claws" }
			local shown, at = PickToolRules.shown(steps, "scrub")
			expect(table.concat(shown, ",")).to.equal("scrub,brush,lather")
			expect(at).to.equal(1)
			shown, at = PickToolRules.shown(steps, "rinse")
			expect(table.concat(shown, ",")).to.equal("lather,rinse,claws")
			expect(at).to.equal(2)
			shown, at = PickToolRules.shown(steps, "claws")
			expect(table.concat(shown, ",")).to.equal("lather,rinse,claws")
			expect(at).to.equal(3)
			shown, at = PickToolRules.shown({ "scrub", "brush" }, "brush")
			expect(table.concat(shown, ",")).to.equal("scrub,brush")
			expect(at).to.equal(2)
			shown, at = PickToolRules.shown({ "scrub", "brush" }, nil)
			expect(#shown).to.equal(2)
			expect(at).to.equal(nil)
		end)
	end)

	describe("PickToolRules hints and motion", function()
		it("points the paw after 4 seconds, at once on Suds's wash", function()
			expect(PickToolRules.pawDue(0, false)).to.equal(false)
			expect(PickToolRules.pawDue(3.9, false)).to.equal(false)
			expect(PickToolRules.pawDue(4, false)).to.equal(true)
			expect(PickToolRules.pawDue(0, true)).to.equal(true)
			expect(PickToolRules.pawDue(0 / 0, true)).to.equal(false)
		end)

		it("bobs once and wiggles briefly, and neither with Reduced Motion", function()
			expect(PickToolRules.bob(PickToolRules.BOB_SECONDS / 2, false)).to.be.near(1, 1e-6)
			expect(PickToolRules.bob(PickToolRules.BOB_SECONDS + 1, false)).to.equal(0)
			expect(PickToolRules.bob(0.2, true)).to.equal(0)
			expect(math.abs(PickToolRules.wiggle(0.05, false)) > 0).to.equal(true)
			expect(math.abs(PickToolRules.wiggle(0.05, false)) <= 1).to.equal(true)
			expect(PickToolRules.wiggle(PickToolRules.WIGGLE_SECONDS, false)).to.equal(0)
			expect(PickToolRules.wiggle(0.05, true)).to.equal(0)
			expect(PickToolRules.wiggle(0 / 0, false)).to.equal(0)
		end)

		it("glows brighter after a wrong tap", function()
			local _, soft = PickToolRules.glow(0, false, true)
			local size, bright = PickToolRules.glow(0, true, true)
			expect(bright < soft).to.equal(true)
			expect(size).to.equal(1)
		end)
	end)

	describe("PickToolRules fit", function()
		it(
			"grows a tap box to 44 px, and gives up when the stands are too close for that",
			function()
				local wide, high = PickToolRules.tapSize(60)
				expect(wide).to.equal(PickToolRules.TAP_WIDTH)
				expect(high).to.equal(PickToolRules.TAP_HEIGHT)
				wide, high = PickToolRules.tapSize(36)
				expect((wide :: number) * 36 >= 44 - 1e-6).to.equal(true)
				expect((wide :: number) <= PickToolRules.TAP_MAX).to.equal(true)
				wide, high = PickToolRules.tapSize(20)
				expect(wide).to.equal(nil)
				expect(high).to.equal(nil)
				expect((PickToolRules.tapSize(0))).to.equal(nil)
			end
		)

		it("measures a stud on the screen", function()
			expect(PickToolRules.pxPerStud(10, 90, 400)).to.be.near(20, 1e-6)
			expect(PickToolRules.pxPerStud(-1, 70, 400)).to.equal(0)
			expect(PickToolRules.pxPerStud(0 / 0, 70, 400)).to.equal(0)
		end)

		it("counts a tool in view only when its whole box is, clear of the step line", function()
			local screen = Vector2.new(844, 390)
			expect(PickToolRules.inView(Vector2.new(600, 250), 50, 60, screen)).to.equal(true)
			expect(PickToolRules.inView(Vector2.new(830, 250), 50, 60, screen)).to.equal(false)
			expect(PickToolRules.inView(Vector2.new(600, 40), 50, 60, screen)).to.equal(false)
			expect(PickToolRules.inView(Vector2.new(600, 380), 50, 60, screen)).to.equal(false)
			expect(PickToolRules.inView(Vector2.new(0 / 0, 250), 50, 60, screen)).to.equal(false)
		end)
	end)

	describe("PickToolRules clock", function()
		it("takes each pick's wait off the hand work, capped", function()
			local clock = PickToolRules.newClock()
			PickToolRules.wait(clock, 100)
			expect(PickToolRules.pick(clock, 103)).to.equal(3)
			PickToolRules.wait(clock, 120)
			expect(PickToolRules.pick(clock, 180)).to.equal(PickToolRules.CREDIT_MAX)
			expect(PickToolRules.seconds(60, clock, 2)).to.equal(60 - 3 - PickToolRules.CREDIT_MAX)
			expect(PickToolRules.seconds(5, clock, 2)).to.equal(0)
			expect(PickToolRules.seconds(60, nil, 2)).to.equal(60)
		end)

		it("gives nothing for a pick with no wait, or a wait with work inside it", function()
			local clock = PickToolRules.newClock()
			expect(PickToolRules.pick(clock, 50)).to.equal(0)
			PickToolRules.wait(clock, 60)
			PickToolRules.work(clock)
			expect(PickToolRules.pick(clock, 70)).to.equal(0)
			expect(clock.credit).to.equal(0)
		end)

		it("never credits more picks than a wash has tools", function()
			local clock = PickToolRules.newClock()
			for index = 1, 20 do
				PickToolRules.wait(clock, index * 100)
				PickToolRules.pick(clock, index * 100 + 50)
			end
			expect(clock.picks).to.equal(PickToolRules.MAX_PICKS)
			expect(clock.credit).to.equal(PickToolRules.MAX_PICKS * PickToolRules.CREDIT_MAX)
			-- a wash with two tools takes off two picks' worth at most
			expect(PickToolRules.seconds(100, clock, 2)).to.equal(
				100 - 2 * PickToolRules.CREDIT_MAX
			)
			expect(PickToolRules.seconds(100, clock, 0 / 0)).to.equal(100)
		end)
	end)

	describe("PickToolRules.icon (foamSplit, issue 2074)", function()
		it("shows the soap bar for the lather only while the foam is split", function()
			local function split(flag: string): boolean
				return flag == PickToolRules.SPLIT_FLAG
			end
			local function none(_flag: string): boolean
				return false
			end
			expect(PickToolRules.icon("lather", split)).to.equal(PickToolRules.FOAM_ICON)
			expect(PickToolRules.icon("lather", none)).to.equal("Smell")
			expect(PickToolRules.icon("rinse", split)).to.equal("Wet")
			expect(PickToolRules.icon("nope", split)).to.equal(nil)
		end)
	end)
end
