--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WalkRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WalkRules"))

return function()
	describe("WalkRules", function()
		it("times a walk at the model's speed, or the default", function()
			expect(WalkRules.duration(13, 6.5)).to.equal(2)
			expect(WalkRules.duration(13, nil)).to.equal(13 / WalkRules.DEFAULT_SPEED)
			expect(WalkRules.duration(-1, 6.5)).to.equal(0)
		end)

		it("is not under way before it starts, and stops at the mat", function()
			expect(WalkRules.progress(-0.1, 2)).to.equal(nil)
			expect(WalkRules.progress(1, 2)).to.equal(0.5)
			expect(WalkRules.progress(5, 2)).to.equal(1)
			expect(WalkRules.progress(0, 0)).to.equal(1)
		end)

		it("faces the way of a walk up the line, not of a step back", function()
			local mat, look = Vector3.new(0, 0, 0), Vector3.new(0, 0, 1) -- faces +Z, as the queue mats
			expect(WalkRules.facesTravel(Vector3.new(0, 0, -16), mat, look)).to.equal(true)
			expect(WalkRules.facesTravel(Vector3.new(0, 0, 4), mat, look)).to.equal(false)
			expect(WalkRules.facesTravel(Vector3.new(0, 3, 0), mat, look)).to.equal(false)
		end)
	end)

	describe("WalkRules walkTurn (issue 1507)", function()
		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-9
		end
		it("turns to walk any real walk, whatever way it goes, and shuffles a short one", function()
			local mat = Vector3.new(0, 0, 0)
			expect(WalkRules.turnsToWalk(Vector3.new(4, 0, 0), mat)).to.equal(true) -- across the mat's facing
			expect(WalkRules.turnsToWalk(Vector3.new(0, 0, 4), mat)).to.equal(true) -- a step back
			expect(WalkRules.turnsToWalk(Vector3.new(0.5, 0, 0.5), mat)).to.equal(false)
			expect(WalkRules.turnsToWalk(Vector3.new(0, 9, 0), mat)).to.equal(false) -- height is no walk
		end)
		it("turns in as the walk starts and out as it ends", function()
			local into, out = WalkRules.turns(0, 2)
			expect(into).to.equal(0)
			expect(out).to.equal(0)
			into, out = WalkRules.turns(WalkRules.TURN_SECONDS, 2)
			expect(into).to.equal(1)
			expect(out).to.equal(0)
			into, out = WalkRules.turns(1, 2)
			expect(into).to.equal(1)
			expect(out).to.equal(0)
			into, out = WalkRules.turns(2, 2)
			expect(into).to.equal(1)
			expect(out).to.equal(1)
			-- a walk shorter than two turns splits its time
			into, out = WalkRules.turns(0.1, 0.2)
			expect(into).to.equal(1)
			expect(out).to.equal(0)
		end)
		it("eases the walk in and out, never backwards, and arrives on time", function()
			expect(WalkRules.eased(0, 2)).to.equal(0)
			expect(near(WalkRules.eased(1, 2), 1)).to.equal(true)
			expect(near(WalkRules.eased(0.5, 2), 0.5)).to.equal(true)
			local last = 0
			for i = 1, 100 do
				local at = WalkRules.eased(i / 100, 2)
				expect(at >= last).to.equal(true)
				last = at
			end
			-- slow while the turn runs: a tenth of the way through the first turn, far less than a tenth of its ground
			local f = WalkRules.TURN_SECONDS / 2
			expect(WalkRules.eased(f * 0.1, 2) < 0.02 * f).to.equal(true)
			-- a very short walk is all ease
			expect(near(WalkRules.eased(0.5, 0.1), 0.5)).to.equal(true)
			expect(WalkRules.eased(0.4, 0)).to.equal(0.4)
		end)
	end)
end
