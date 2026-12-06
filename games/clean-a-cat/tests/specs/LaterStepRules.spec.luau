--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
local WashDraft = require(Shared:WaitForChild("WashDraft"))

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
	end)
end
