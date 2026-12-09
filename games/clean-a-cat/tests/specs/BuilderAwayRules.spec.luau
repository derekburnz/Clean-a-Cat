--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuilderAwayRules = require(Shared:WaitForChild("BuilderAwayRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))

	describe("BuilderAwayRules.busy", function()
		it("is false with no builds and nothing waiting, also for a damaged save", function()
			expect(BuilderAwayRules.busy({}, nil)).to.equal(false)
			expect(BuilderAwayRules.busy(nil, nil)).to.equal(false)
			expect(BuilderAwayRules.busy("junk", { Nope = "x" })).to.equal(false)
		end)

		it("is true while a build runs", function()
			local s: BuildRules.State = { coins = 100, stations = {}, builds = {} }
			BuildRules.start(s, "BrushTable", 1000)
			expect(BuilderAwayRules.busy(s.builds, nil)).to.equal(true)
		end)

		it("is true while a finished build waits for its tap", function()
			expect(BuilderAwayRules.busy({}, { BrushTable = 1000 })).to.equal(true)
		end)
	end)

	describe("BuilderAwayRules.step", function()
		it("always shows him with the switch off", function()
			local shown = BuilderAwayRules.step(false, false, nil, 0)
			expect(shown).to.equal(true)
		end)

		it("hides him on a first draw with nothing building", function()
			local shown = BuilderAwayRules.step(true, false, nil, 10)
			expect(shown).to.equal(false)
		end)

		it("shows him while busy", function()
			local shown, state = BuilderAwayRules.step(true, true, nil, 10)
			expect(shown).to.equal(true)
			expect(state.busy).to.equal(true)
		end)

		it("keeps him STAY seconds after the last build ends, then hides him", function()
			local _, busyState = BuilderAwayRules.step(true, true, nil, 10)
			local shown, state = BuilderAwayRules.step(true, false, busyState, 20)
			expect(shown).to.equal(true)
			expect(state.stayUntil).to.equal(20 + BuilderAwayRules.STAY)
			local still = BuilderAwayRules.step(true, false, state, 20 + BuilderAwayRules.STAY - 1)
			expect(still).to.equal(true)
			local gone, after =
				BuilderAwayRules.step(true, false, state, 20 + BuilderAwayRules.STAY)
			expect(gone).to.equal(false)
			expect(after.stayUntil).to.equal(0)
		end)

		it("a new build during the stay keeps him and ends the stay", function()
			local _, busyState = BuilderAwayRules.step(true, true, nil, 10)
			local _, staying = BuilderAwayRules.step(true, false, busyState, 20)
			local shown, state = BuilderAwayRules.step(true, true, staying, 21)
			expect(shown).to.equal(true)
			expect(state.stayUntil).to.equal(0)
		end)
	end)
end
