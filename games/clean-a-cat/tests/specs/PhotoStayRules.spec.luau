--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LoopQuickRules = require(Shared:WaitForChild("LoopQuickRules"))
local PhotoStayRules = require(Shared:WaitForChild("PhotoStayRules"))
local WashTrimRules = require(Shared:WaitForChild("WashTrimRules"))

-- (issue 3305) a playtester on live: "graphics are lost after the picture and before the bow is put on"
return function()
	describe("PhotoStayRules", function()
		it("snaps after the bow's pop has been seen, never sooner than before", function()
			-- the fault: washTrim snapped 0.15 s after the bow, inside the bow's 0.25 s pop
			expect(WashTrimRules.snap(true, 0.4) < 0.25).to.equal(true)
			expect(PhotoStayRules.snap(true, WashTrimRules.snap(true, 0.4)) >= 0.5).to.equal(true)
			expect(PhotoStayRules.snap(true, 0.8)).to.equal(0.8)
			expect(PhotoStayRules.snap(false, 0.15)).to.equal(0.15)
			expect(PhotoStayRules.snap(true, 0 / 0)).to.equal(PhotoStayRules.SNAP_SECONDS)
		end)
		it("keeps the cat in the tub until the print's end", function()
			-- the fault: the cat left 0.45 s before the print's end and the tub stood empty until the veil
			expect(LoopQuickRules.LEAVE_BEFORE > 0.4).to.equal(true)
			expect(PhotoStayRules.leaveBefore(true, LoopQuickRules.LEAVE_BEFORE)).to.equal(0)
			expect(PhotoStayRules.leaveBefore(false, 0.45)).to.equal(0.45)
		end)
	end)
end
