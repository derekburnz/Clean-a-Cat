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

		it("calms on one tap from touch, mouse or gamepad", function()
			expect(FussyRules.calms("Touch", "Unknown")).to.equal(true)
			expect(FussyRules.calms("MouseButton1", "Unknown")).to.equal(true)
			expect(FussyRules.calms("Gamepad1", "ButtonA")).to.equal(true)
			expect(FussyRules.calms("Gamepad1", "ButtonR2")).to.equal(true)
			expect(FussyRules.calms("MouseMovement", "Unknown")).to.equal(false)
			expect(FussyRules.calms("Keyboard", "W")).to.equal(false)
		end)
	end)
end
