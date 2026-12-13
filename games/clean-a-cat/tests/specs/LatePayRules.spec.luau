--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LatePayRules = require(Shared:WaitForChild("LatePayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

-- Issue 2975, spec docs/design/clean-a-cat/features/late-upgrade-pay.md calls 1 and 2.
return function()
	describe("LatePayRules", function()
		it("ships both switches off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[LatePayRules.WHOLE_FLAG]).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[LatePayRules.TIP_FLAG]).to.equal(true)
		end)

		it("boosts base, speed, early and dirt, rounded once (boostWholeWash)", function()
			local lines: { speed: number?, early: number?, dirt: number? } =
				{ speed = 6, early = 4, dirt = 5 }
			-- Common 3 star early dirty wash at Gold Tubs (+30%): the whole line 25 becomes 33 (round 32.5)
			local base = LatePayRules.wholeBase(10, lines, 0.3)
			expect(base + 6 + 4 + 5).to.equal(33)
			expect(base).to.equal(18)
			-- today's rule boosts only the base: 13
			expect(math.floor(10 * 1.3 + 0.5)).to.equal(13)
			-- no boost, or no other lines: today's number
			expect(LatePayRules.wholeBase(10, lines, 0)).to.equal(10)
			expect(LatePayRules.wholeBase(10, nil, 0.3)).to.equal(13)
			expect(LatePayRules.wholeBase(10, {}, 0.3)).to.equal(13)
		end)

		it("pays a coin for each full 10% of Build tip perks (tipFloor)", function()
			-- Common tip 2: Counter3 (+30%) and Counter4 (+40%) both round to 3 today
			expect(LatePayRules.tip(2, 0, 0.3, false)).to.equal(3)
			expect(LatePayRules.tip(2, 0, 0.4, false)).to.equal(3)
			local three = LatePayRules.tip(2, 0, 0.3, true)
			local four = LatePayRules.tip(2, 0, 0.4, true)
			expect(three).to.equal(5)
			expect(four).to.equal(6)
			expect(four - three).to.equal(1)
			-- Counter1 to Counter4: at least +1, +2, +3, +4 coins
			for step = 1, 4 do
				expect(LatePayRules.tip(2, 0, step / 10, true) - 2 >= step).to.equal(true)
			end
		end)

		it("gives no floor under 10% and leaves pet boosts on today's rule", function()
			expect(LatePayRules.tip(2, 0, 0.05, true)).to.equal(LatePayRules.tip(2, 0, 0.05, false))
			-- a pet boost only: unchanged
			expect(LatePayRules.tip(2, 0.5, 0, true)).to.equal(3)
			-- pet +50% with Counter +20%: round(2 x 1.5) + 2 = 5, over today's round(2 x 1.7) = 3
			expect(LatePayRules.tip(2, 0.5, 0.2, true)).to.equal(5)
			-- a big tip where the percent already pays more keeps the percent
			expect(LatePayRules.tip(40, 0, 0.3, true)).to.equal(52)
		end)
	end)
end
