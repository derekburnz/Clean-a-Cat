--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FussyRules = require(Shared:WaitForChild("FussyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

return function()
	describe("FussyRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FussyRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FussyRules.FLAG) ~= nil).to.equal(true)
			expect(FussyRules.fussy(false, 5, false, 0)).to.equal(false)
		end)

		it("never comes in the first session", function()
			expect(FussyRules.firstSession(nil)).to.equal(true)
			expect(FussyRules.firstSession("2")).to.equal(true)
			expect(FussyRules.firstSession(0)).to.equal(true)
			expect(FussyRules.firstSession(1)).to.equal(true)
			expect(FussyRules.firstSession(2)).to.equal(false)
			for _, visits in { nil :: unknown, 0, 1 } do
				for roll = 0, 0.99, 0.01 do
					expect(FussyRules.fussy(true, visits, false, roll)).to.equal(false)
				end
			end
		end)

		it("is rare: about one wash in CHANCE_IN", function()
			expect(FussyRules.fussy(true, 2, false, 0)).to.equal(true)
			expect(FussyRules.fussy(true, 2, false, 1 / FussyRules.CHANCE_IN - 0.001)).to.equal(
				true
			)
			expect(FussyRules.fussy(true, 2, false, 1 / FussyRules.CHANCE_IN)).to.equal(false)
			expect(FussyRules.fussy(true, 2, false, 0.99)).to.equal(false)
			local hits = 0
			for i = 0, 999 do
				if FussyRules.fussy(true, 9, false, i / 1000) then
					hits += 1
				end
			end
			expect(hits).to.equal(125)
			expect(FussyRules.fussy(true, 2, false, 0 / 0)).to.equal(false)
			expect(FussyRules.fussy(true, 2, false, -0.1)).to.equal(false)
		end)

		it("never comes two washes in a row", function()
			expect(FussyRules.fussy(true, 3, true, 0)).to.equal(false)
		end)

		it("only while the wash is under way", function()
			expect(FussyRules.underWay(nil)).to.equal(false)
			expect(FussyRules.underWay("waiting")).to.equal(false)
			expect(FussyRules.underWay("done")).to.equal(false)
			expect(FussyRules.underWay("clean")).to.equal(true)
			expect(FussyRules.underWay("bath")).to.equal(true)
		end)

		it(
			"calms on a tap, a click or the gamepad's A, never on a stroke or the trigger",
			function()
				expect(FussyRules.pointer("Touch")).to.equal(true)
				expect(FussyRules.pointer("MouseButton1")).to.equal(true)
				expect(FussyRules.pointer("MouseMovement")).to.equal(false)
				expect(FussyRules.pointer("Keyboard")).to.equal(false)
				expect(FussyRules.button("ButtonA")).to.equal(true)
				expect(FussyRules.button("ButtonR2")).to.equal(false)
				expect(FussyRules.button("W")).to.equal(false)
				expect(FussyRules.isTap(0.1, 3)).to.equal(true)
				expect(FussyRules.isTap(FussyRules.TAP_SECONDS, FussyRules.TAP_PIXELS)).to.equal(
					true
				)
				expect(FussyRules.isTap(0.1, FussyRules.TAP_PIXELS + 1)).to.equal(false) -- a brush stroke moves
				expect(FussyRules.isTap(FussyRules.TAP_SECONDS + 0.05, 0)).to.equal(false) -- a held press
				expect(FussyRules.isTap(0 / 0, 0)).to.equal(false)
				expect(FussyRules.isTap(0.1, 0 / 0)).to.equal(false)
			end
		)

		it("fussyCalm is a switch that is off by default and needs nothing else changed", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FussyRules.CALM_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FussyRules.CALM_FLAG) ~= nil).to.equal(true)
			-- without it the moment is as it was: the old gap, the full shake, no end by itself
			expect(FussyRules.gap(false)).to.equal(FussyRules.SQUIRM_GAP)
			expect(FussyRules.share(false)).to.equal(1)
			expect(FussyRules.longest(false)).to.equal(nil)
			for squirms = 0, 500 do
				expect(FussyRules.spent(false, squirms)).to.equal(false)
			end
		end)

		it("fussyCalm ends the moment by itself after a few soft squirms", function()
			for squirms = 0, FussyRules.CALM_SQUIRMS - 1 do
				expect(FussyRules.spent(true, squirms)).to.equal(false)
			end
			expect(FussyRules.spent(true, FussyRules.CALM_SQUIRMS)).to.equal(true)
			expect(FussyRules.spent(true, FussyRules.CALM_SQUIRMS + 7)).to.equal(true)
			expect(FussyRules.spent(true, 0 / 0)).to.equal(false)
			-- a moment, not a state: a handful of squirms, each clearly softer, with a rest between two that is
			-- longer than the squirm itself (CatPose.SHAKE_SECONDS is 0.5), and all over in a few seconds
			expect(FussyRules.CALM_SQUIRMS >= 2 and FussyRules.CALM_SQUIRMS <= 4).to.equal(true)
			expect(FussyRules.share(true) <= 0.6 and FussyRules.share(true) > 0.2).to.equal(true)
			expect(FussyRules.gap(true) >= 1.2).to.equal(true)
			local longest = FussyRules.longest(true) :: number
			expect(longest >= 3 and longest <= 6).to.equal(true)
			expect(FussyRules.CALM_PULSE > 1 and FussyRules.CALM_PULSE <= 1.2).to.equal(true)
		end)
	end)
end
