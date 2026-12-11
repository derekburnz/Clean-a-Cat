--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))
local WashPace = require(Shared:WaitForChild("WashPace"))

local function on(flag: string): boolean
	return flag == WashPace.FLAG
end
local function all(_flag: string): boolean
	return true
end
local function off(_flag: string): boolean
	return false
end
local function ownsAll(_id: string): boolean
	return true
end
local function ownsNone(_id: string): boolean
	return false
end

return function()
	describe("WashPace", function()
		it("keeps the old amounts with the switch off", function()
			local pace = WashPace.pace(off)
			expect(pace.brushStrokes).to.equal(3)
			expect(pace.strokeGap).to.equal(0.2)
			expect(pace.swirlTravel).to.equal(12)
			expect(pace.clawHold).to.equal(0.5)
			expect(pace.rubToClear).to.equal(3.6)
			expect(WashPace.pace(nil)).to.equal(WashPace.OFF)
		end)

		it("asks for about 4 to 5 seconds a step with it on", function()
			local pace = WashPace.pace(on)
			-- the gaps alone are a floor no fast finger can beat
			expect((pace.brushStrokes - 1) * pace.strokeGap >= 3).to.equal(true)
			expect(pace.swirlTravel > WashPace.OFF.swirlTravel).to.equal(true)
			expect(pace.clawHold * 4 >= 3).to.equal(true)
			expect(WashPace.MAX_STROKES).to.equal(WashPace.SLOW.brushStrokes) -- (starterSlow) 10
			expect(pace.rubToClear < WashPace.OFF.rubToClear).to.equal(true)
		end)

		it("keeps the Pro Brush's share of the strokes", function()
			-- the Pro Brush alone (with toolLevels the Super Brush takes fewer, ToolRules.spec)
			local function ownsPro(id: string): boolean
				return id == "ProBrush"
			end
			expect(ToolRules.brushStrokes(3, ownsPro, all)).to.equal(2)
			expect(ToolRules.brushStrokes(8, ownsPro, all)).to.equal(6)
			expect(ToolRules.brushStrokes(8, ownsNone, all)).to.equal(8)
			expect(WashPace.toolStrokes(2, WashPace.ON.brushStrokes)).to.equal(6)
		end)

		it("lathers and clips at the paced amounts", function()
			expect(LaterStepRules.sudsGone(12, 14)).to.equal(14)
			expect(LaterStepRules.sudsGone(12, 14, 26)).to.equal(6)
			expect(LaterStepRules.sudsGone(26, 14, 26)).to.equal(14)
			expect(LaterStepRules.held(0, 0.6)).to.equal(true)
			expect(LaterStepRules.held(0, 0.6, 0.8)).to.equal(false)
		end)
	end)

	describe("WashPace.quickStrokes (brushQuick, issue 2599)", function()
		local function on(flag: string): boolean
			return flag == WashPace.QUICK_FLAG
		end
		it("cuts every brushing to 0.6 of its strokes, rounded up, only with the switch", function()
			expect(WashPace.quickStrokes(8, on)).to.equal(5)
			expect(WashPace.quickStrokes(10, on)).to.equal(6)
			expect(WashPace.quickStrokes(6, on)).to.equal(4)
			expect(WashPace.quickStrokes(3, on)).to.equal(2)
			expect(WashPace.quickStrokes(1, on)).to.equal(1)
			expect(WashPace.quickStrokes(8, function()
				return false
			end)).to.equal(8)
			expect(WashPace.quickStrokes(8, nil)).to.equal(8)
		end)
	end)

	describe("WashPace starter tools (starterSlow, issue 1721 part B)", function()
		local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
		local function both(flag: string): boolean
			return flag == WashPace.FLAG or flag == WashPace.SLOW_FLAG
		end
		local function slowOnly(flag: string): boolean
			return flag == WashPace.SLOW_FLAG
		end

		it("is a switch that is off by default, and needs washPace", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WashPace.SLOW_FLAG]).to.equal(true)
			expect(WashPace.slow(both, false)).to.equal(true)
			expect(WashPace.slow(on, false)).to.equal(false)
			expect(WashPace.slow(slowOnly, false)).to.equal(false)
			expect(WashPace.slow(off, false)).to.equal(false)
			expect(WashPace.slow(nil, false)).to.equal(false)
		end)

		it("leaves the kitten and the tutorial's customers at today's numbers", function()
			expect(WashPace.slow(both, true)).to.equal(false)
			expect(WashPace.slowStrokes(WashPace.ON.brushStrokes, false)).to.equal(8)
			expect(WashPace.hand(both, false, false)).to.equal(WashPace.ON)
			expect(WashPace.turns(false, false)).to.equal(1)
		end)

		it("holds Design's table: 2.6, 34 and 10 with nothing bought, two turns a step", function()
			local pace = WashPace.hand(both, true, false)
			expect(pace.rubToClear).to.equal(2.6)
			expect(pace.swirlTravel).to.equal(34)
			expect(WashPace.slowStrokes(WashPace.ON.brushStrokes, true)).to.equal(10)
			expect(WashPace.turns(true, false)).to.equal(2)
			-- nothing else in a step changes
			expect(pace.strokeGap).to.equal(WashPace.ON.strokeGap)
			expect(pace.rinseReach).to.equal(WashPace.ON.rinseReach)
			expect(pace.clawHold).to.equal(WashPace.ON.clawHold)
		end)

		it("comes back to today's pace with the tool", function()
			-- Bubble Soap: the scrub, the lather and the turns
			local pace = WashPace.hand(both, true, true)
			expect(pace.rubToClear).to.equal(WashPace.ON.rubToClear)
			expect(pace.swirlTravel).to.equal(WashPace.ON.swirlTravel)
			expect(WashPace.turns(true, true)).to.equal(1)
			-- the Pro Brush keeps its 6 strokes, as today
			local pro = ToolRules.brushStrokes(
				WashPace.ON.brushStrokes,
				function(id: string): boolean
					return id == "ProBrush" -- the Pro Brush alone, not the Super Brush (toolLevels)
				end,
				all
			)
			expect(pro).to.equal(6)
			expect(WashPace.slowStrokes(pro, true)).to.equal(6)
			-- and running it again on a slow cat's 10 changes nothing
			expect(WashPace.slowStrokes(10, true)).to.equal(10)
			expect(ToolRules.brushStrokes(WashPace.ON.brushStrokes, ownsNone, all)).to.equal(8)
		end)
	end)
end
