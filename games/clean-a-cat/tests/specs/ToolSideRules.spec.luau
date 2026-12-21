--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ToolSideRules = require(Shared:WaitForChild("ToolSideRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("ToolSideRules (toolSides, issue 3736)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ToolSideRules.FLAG]).to.equal(true)
		end)
		it("comes from the side the press is on", function()
			expect(ToolSideRules.side(1, 2, 1)).to.equal(1)
			expect(ToolSideRules.side(-1, 2, 1)).to.equal(-1)
			expect(ToolSideRules.side(1, 2, -1)).to.equal(1)
		end)
		it("keeps its side in the middle band", function()
			local edge = 2 * ToolSideRules.BAND
			expect(ToolSideRules.side(edge * 0.9, 2, -1)).to.equal(-1)
			expect(ToolSideRules.side(-edge * 0.9, 2, 1)).to.equal(1)
			expect(ToolSideRules.side(0, 2, -1)).to.equal(-1)
		end)
		it("keeps its side on a bad number and never returns anything but 1 or -1", function()
			expect(ToolSideRules.side(0 / 0, 2, -1)).to.equal(-1)
			expect(ToolSideRules.side(math.huge, 2, 1)).to.equal(1)
			expect(ToolSideRules.side(1, 0 / 0, -1)).to.equal(-1)
			expect(ToolSideRules.side(0, 2, 0)).to.equal(1)
		end)
		it("turns the right round on the left", function()
			local r = Vector3.new(1, 0, 0)
			expect(ToolSideRules.right(r, 1).X).to.equal(1)
			expect(ToolSideRules.right(r, -1).X).to.equal(-1)
		end)
	end)
end
