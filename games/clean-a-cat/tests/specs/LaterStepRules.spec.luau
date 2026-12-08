--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
local WashDraft = require(Shared:WaitForChild("WashDraft"))
local WashPace = require(Shared:WaitForChild("WashPace"))

return function()
	local function on(_flag: string): boolean
		return true
	end
	local function off(_flag: string): boolean
		return false
	end

	describe("LaterStepRules.steps", function()
		it("takes the bath, then the claws, for a cat that needs both", function()
			local steps = LaterStepRules.steps(
				{ "mud", "tangles", "wet", "claws", "smell" },
				{},
				on
			)
			expect(table.concat(steps, ",")).to.equal("smell,claws")
		end)

		it("skips a need whose station is not built or whose switch is off", function()
			local needs = { "mud", "tangles", "wet", "smell", "claws" }
			expect(table.concat(LaterStepRules.steps(needs, { "claws" }, on), ",")).to.equal(
				"smell"
			)
			expect(#LaterStepRules.steps(needs, {}, off)).to.equal(0)
			local function clawsOnly(flag: string): boolean
				return flag == "pawdicure"
			end
			expect(table.concat(LaterStepRules.steps(needs, {}, clawsOnly), ",")).to.equal("claws")
		end)

		it("has no later step for a cat with only the first needs", function()
			expect(#LaterStepRules.steps({ "mud", "tangles", "wet" }, {}, on)).to.equal(0)
		end)
	end)

	describe("LaterStepRules.sudsGone and held", function()
		it("clears the suds in step with the swirl, all of them at the full swirl", function()
			expect(LaterStepRules.sudsGone(0, 6)).to.equal(0)
			expect(LaterStepRules.sudsGone(WashDraft.SWIRL_TRAVEL / 2, 6)).to.equal(3)
			expect(LaterStepRules.sudsGone(WashDraft.SWIRL_TRAVEL, 6)).to.equal(6)
			expect(LaterStepRules.sudsGone(WashDraft.SWIRL_TRAVEL * 5, 6)).to.equal(6)
			expect(LaterStepRules.sudsGone(5, 0)).to.equal(0)
		end)

		it("counts a hold once it lasts CLAW_HOLD", function()
			expect(LaterStepRules.held(10, 10 + WashDraft.CLAW_HOLD / 2)).to.equal(false)
			expect(LaterStepRules.held(10, 10 + WashDraft.CLAW_HOLD)).to.equal(true)
		end)
	end)

	describe("LaterStepRules perfume (rareSteps, issue 1721)", function()
		local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
		local function flagOn(flag: string): boolean
			return flag == LaterStepRules.PERFUME_FLAG
		end

		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[LaterStepRules.PERFUME_FLAG]).to.equal(true)
		end)

		it("is for Epic, Legendary and special cats only, never the kitten", function()
			expect(LaterStepRules.perfumed("LilacCloud", false, flagOn)).to.equal(true) -- Epic
			expect(LaterStepRules.perfumed("Starcoat", false, flagOn)).to.equal(true) -- Legendary
			expect(LaterStepRules.perfumed("Cotton", false, flagOn)).to.equal(false) -- Common
			expect(LaterStepRules.perfumed("Nobody", false, flagOn)).to.equal(false)
			expect(LaterStepRules.perfumed(nil, false, flagOn)).to.equal(false)
			expect(LaterStepRules.perfumed("Starcoat", true, flagOn)).to.equal(false)
			expect(LaterStepRules.perfumed("Starcoat", false, off)).to.equal(false)
			local CatRules = require(Shared:WaitForChild("CatRules"))
			for _, special in CatRules.SPECIAL_CATS do
				expect(LaterStepRules.perfumed(special, false, flagOn)).to.equal(true)
			end
		end)

		it(
			"fills in 2 seconds of holding, never back, and a frozen frame cannot finish it",
			function()
				expect(LaterStepRules.spritz(0, 0.016)).to.be.near(0.016, 1e-9)
				expect(LaterStepRules.spritz(1, 5)).to.be.near(1.1, 1e-9)
				expect(LaterStepRules.spritz(1.95, 0.1)).to.equal(LaterStepRules.PERFUME_SECONDS)
				expect(LaterStepRules.spritz(1, -1)).to.equal(1)
				expect(LaterStepRules.spritz(1, 0 / 0)).to.equal(1)
				expect(LaterStepRules.spritz(0 / 0, 0.1)).to.equal(0)
				expect(LaterStepRules.spritzFill(0)).to.equal(0)
				expect(LaterStepRules.spritzFill(1)).to.equal(0.5)
				expect(LaterStepRules.spritzFill(9)).to.equal(1)
				expect(LaterStepRules.spritzDone(1.9)).to.equal(false)
				expect(LaterStepRules.spritzDone(LaterStepRules.PERFUME_SECONDS)).to.equal(true)
			end
		)

		it("puffs as the hold starts and then every 0.4 seconds", function()
			expect(LaterStepRules.puffDue(0, 0.016)).to.equal(true)
			expect(LaterStepRules.puffDue(0.016, 0.032)).to.equal(false)
			expect(LaterStepRules.puffDue(0.39, 0.41)).to.equal(true)
			expect(LaterStepRules.puffDue(0.41, 0.43)).to.equal(false)
			expect(LaterStepRules.puffDue(1, 1)).to.equal(false)
		end)

		it("stays after the bow on the bar, in either order", function()
			local stages = { "dirty", "clean", "bath", "claws", "fluffed", "perfume", "styled" }
			local order = LaterStepRules.barOrder(stages, true)
			expect(stages[order[5]]).to.equal("fluffed")
			expect(stages[order[6]]).to.equal("perfume")
			expect(stages[order[7]]).to.equal("styled")
			expect(LaterStepRules.barOrder(stages, false)[6]).to.equal(6)
		end)
	end)

	describe("LaterStepRules step order (stepOrder, issue 1721)", function()
		local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
		local STAGES = { "dirty", "clean", "bath", "claws", "fluffed", "styled" }

		local function names(order: { number }): string
			local out: { string } = {}
			for _, index in order do
				table.insert(out, STAGES[index])
			end
			return table.concat(out, ",")
		end

		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[LaterStepRules.ORDER_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, LaterStepRules.ORDER_FLAG) ~= nil).to.equal(true)
		end)

		it(
			"runs the later steps on a fluffed cat today and on a clean one with the switch",
			function()
				expect(LaterStepRules.at(false)).to.equal("fluffed")
				expect(LaterStepRules.at(true)).to.equal("clean")
			end
		)

		it(
			"brushes a clean cat as today, and only after the later steps when they come first",
			function()
				expect(LaterStepRules.canBrush("clean", nil, 2, false)).to.equal(true)
				expect(LaterStepRules.canBrush("clean", nil, 0, false)).to.equal(true)
				expect(LaterStepRules.canBrush("clean", nil, 2, true)).to.equal(false)
				expect(LaterStepRules.canBrush("clean", "smell", 1, true)).to.equal(false)
				expect(LaterStepRules.canBrush("clean", "claws", 0, true)).to.equal(false)
				expect(LaterStepRules.canBrush("clean", nil, 0, true)).to.equal(true)
				for _, brushLast in { false, true } do
					expect(LaterStepRules.canBrush("dirty", nil, 0, brushLast)).to.equal(false)
					expect(LaterStepRules.canBrush("fluffed", nil, 0, brushLast)).to.equal(false)
				end
			end
		)

		it(
			"draws the bar scrub, bath, claws, brush, bow, photo with the switch, and today's order without",
			function()
				expect(names(LaterStepRules.barOrder(STAGES, false))).to.equal(
					table.concat(STAGES, ",")
				)
				expect(names(LaterStepRules.barOrder(STAGES, true))).to.equal(
					"dirty,bath,claws,clean,fluffed,styled"
				)
				-- every step stays, each once
				expect(#LaterStepRules.barOrder(STAGES, true)).to.equal(#STAGES)
				-- a list with no later step, or with the brush already after them, is left as it is
				expect(#LaterStepRules.barOrder({ "dirty", "clean", "fluffed" }, true)).to.equal(3)
				expect(LaterStepRules.barOrder({ "dirty", "clean", "fluffed" }, true)[2]).to.equal(
					2
				)
				expect(LaterStepRules.barOrder({ "dirty", "bath", "clean" }, true)[3]).to.equal(3)
			end
		)

		it(
			"shows the shower only while the bath's foam is rinsed off, on no other step (issue 1924)",
			function()
				expect(LaterStepRules.toolStep("smell", true)).to.equal("rinse")
				expect(LaterStepRules.toolStep("smell", false)).to.equal("smell")
				expect(LaterStepRules.toolStep("smell", nil)).to.equal("smell")
				-- every other step keeps its own tool, even with the bath's mark left on
				local steps: { string } =
					{ "claws", LaterStepRules.PERFUME, "bow", "photo", "mud", "tangles", "wet" }
				for _, step in steps do
					expect(LaterStepRules.toolStep(step, true)).to.equal(step)
					expect(LaterStepRules.toolStep(step, false)).to.equal(step)
				end
				-- the brush and the sponge are stages with no step: nothing, so the stage's tool shows
				expect(LaterStepRules.toolStep(nil, true)).to.equal(nil)
				expect(LaterStepRules.toolStep(nil, false)).to.equal(nil)
			end
		)
	end)

	describe("LaterStepRules.split (foamSplit, issue 2074)", function()
		it("puts the bath first for every customer, once", function()
			expect(table.concat(LaterStepRules.split({}, true), ",")).to.equal("smell")
			expect(table.concat(LaterStepRules.split({ "claws" }, true), ",")).to.equal(
				"smell,claws"
			)
			expect(table.concat(LaterStepRules.split({ "smell", "claws" }, true), ",")).to.equal(
				"smell,claws"
			)
		end)

		it("leaves the steps alone when the wash does not split", function()
			expect(#LaterStepRules.split({}, false)).to.equal(0)
			expect(table.concat(LaterStepRules.split({ "claws" }, false), ",")).to.equal("claws")
		end)

		it("splits only with the switch on and never for the kitten", function()
			expect(LaterStepRules.splits(false, on)).to.equal(true)
			expect(LaterStepRules.splits(true, on)).to.equal(false)
			expect(LaterStepRules.splits(false, off)).to.equal(false)
		end)

		it("is off by default, foams up in about 3 s and shows the soap bar", function()
			local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
			expect(LiveFlags.OFF_BY_DEFAULT[LaterStepRules.SPLIT_FLAG]).to.equal(true)
			expect(WashDraft.SPLIT_FLAG).to.equal(LaterStepRules.SPLIT_FLAG)
			expect(WashDraft.FOAM_TRAVEL < WashPace.ON.swirlTravel).to.equal(true)
			expect(WashDraft.bathIcon(on)).to.equal(WashDraft.FOAM_ICON)
			expect(WashDraft.bathIcon(off)).to.equal("Smell")
			expect(WashDraft.bathSay(function(flag: string): boolean
				return flag == WashDraft.SPLIT_FLAG
			end).bath).to.equal(WashDraft.SAY_FOAM.bath)
		end)
	end)
end
