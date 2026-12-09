--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PressHintRules = require(Shared:WaitForChild("PressHintRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("PressHintRules (issue 2597)", function()
		it("shows only after resting on the cat for the wait, with nothing pressed", function()
			expect(PressHintRules.due(nil, 10, false, false)).to.equal(false)
			expect(PressHintRules.due(0, PressHintRules.WAIT - 0.01, false, false)).to.equal(false)
			expect(PressHintRules.due(0, PressHintRules.WAIT, false, false)).to.equal(true)
			expect(PressHintRules.due(0, 10, true, false)).to.equal(false)
			expect(PressHintRules.due(0, 10, false, true)).to.equal(false)
		end)

		it("presses down, holds and lifts", function()
			local loop = PressHintRules.LOOP
			expect(PressHintRules.pressed(0)).to.equal(0)
			expect(PressHintRules.pressed(loop * 0.5)).to.equal(1)
			local rising = PressHintRules.pressed(loop * 0.2)
			expect(rising > 0 and rising < 1).to.equal(true)
			expect(PressHintRules.pressed(loop * 0.999) < 0.01).to.equal(true)
			expect(PressHintRules.pressed(loop * 1.5)).to.equal(1)
		end)

		it("fades in to its strongest", function()
			expect(PressHintRules.seeThrough(0, 0.2)).to.equal(1)
			expect(math.abs(PressHintRules.seeThrough(10, 0.2) - 0.2) < 1e-6).to.equal(true)
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[PressHintRules.FLAG]).to.equal(true)
		end)

		it("centres only the whole coat hints, behind hintAim, off by default", function()
			local ShowHowRules = require(Shared:WaitForChild("ShowHowRules")) :: any
			expect(LiveFlags.OFF_BY_DEFAULT[ShowHowRules.AIM_FLAG]).to.equal(true)
			expect(ShowHowRules.CENTRED.clean).to.equal(true)
			expect(ShowHowRules.CENTRED.lather).to.equal(true)
			expect(ShowHowRules.CENTRED.dirty).to.equal(nil)
			expect(ShowHowRules.CENTRED.styled).to.equal(nil)
		end)
	end)
end
