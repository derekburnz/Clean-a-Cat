--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("DryPatchRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	-- four patches a side, a stud apart
	local function cat(): ({ any }, { Vector3 })
		local patches: { any }, at: { Vector3 } = {}, {}
		for side = 1, Rules.SIDES do
			for index = 1, 4 do
				table.insert(patches, { side = side, wet = 1 })
				table.insert(at, Rules.facing(side) * 2 + Vector3.new(0, index, 0))
			end
		end
		return patches, at
	end
	-- seconds until he is dry, the air at `spot(side, t)` and he turns as the rules say
	local function dry(spot: (number, number) -> Vector3): number
		local patches, at = cat()
		local view, t = 1, 0
		while Rules.fill(patches) < 1 do
			local press = spot(view, t)
			local gaps: { number } = {}
			for index, patch in patches do
				gaps[index] = if patch.side == view
					then (at[index] - press).Magnitude
					else math.huge
			end
			local had = Rules.fill(patches)
			Rules.blow(patches, gaps, view, 0.05)
			expect(Rules.fill(patches) > had).to.equal(true) -- the bar moves with every press
			view = Rules.next(patches, view) or view
			t += 0.05
			expect(t < 60).to.equal(true)
		end
		return t
	end

	describe("DryPatchRules (dryPatches, issue 5186)", function()
		it("the switch is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)
		it("a side faces the way that is on that side", function()
			for side = 1, Rules.SIDES do
				expect(Rules.sideOf(Rules.facing(side))).to.equal(side)
			end
		end)
		it(
			"over the damp fur is quick, one spot is slow, off him is slowest, and all end",
			function()
				local over = dry(function(side: number, t: number): Vector3
					return Rules.facing(side) * 2 + Vector3.new(0, 1 + t * 2 % 3, 0)
				end)
				local one = dry(function(side: number): Vector3
					return Rules.facing(side) * 2 + Vector3.new(0, 1, 0)
				end)
				local beside = dry(function(): Vector3
					return Vector3.new(0, 50, 0)
				end)
				expect(one > over * 1.8).to.equal(true)
				expect(beside >= one).to.equal(true)
				expect(beside <= Rules.SIDES * Rules.LINGER_SECONDS + 1).to.equal(true)
			end
		)
		it("a side as good as dry is dry, and says so once", function()
			local patches = cat()
			local gaps = table.create(#patches, math.huge)
			for index, patch in patches do
				if patch.side == 1 and index > 1 then
					patch.wet = 0
				end
			end
			patches[1].wet = Rules.LEFT * 4 + 0.001
			expect(Rules.blow(patches, gaps, 1, 0.05)).to.equal(true)
			expect(Rules.left(patches, 1)).to.equal(0)
			expect(Rules.blow(patches, gaps, 1, 0.05)).to.equal(false)
		end)
		it("he stays on a damp side, then goes to the dampest, and nowhere once dry", function()
			local patches = cat()
			expect(Rules.next(patches, 3)).to.equal(3)
			for _, patch in patches do
				patch.wet = if patch.side == 3 then 0 elseif patch.side == 1 then 0.2 else 1
			end
			expect(Rules.next(patches, 3)).to.equal(4) -- a quarter turn, not the damp front behind him
			for _, patch in patches do
				patch.wet = if patch.side == 1 then 0.01 else 0
			end
			expect(Rules.next(patches, 3)).to.equal(1)
			patches[1].wet, patches[2].wet, patches[3].wet, patches[4].wet = 0, 0, 0, 0
			expect(Rules.next(patches, 3)).to.equal(nil)
			expect(Rules.fill(patches)).to.equal(1)
			expect(Rules.fill({})).to.equal(1)
		end)
		it("bad times dry nothing", function()
			local patches = cat()
			local gaps = table.create(#patches, 0)
			for _, dt in { 0, -1, 0 / 0 } do
				Rules.blow(patches, gaps, 1, dt)
			end
			expect(Rules.fill(patches)).to.equal(0)
		end)
		it("damp fur differs from dry fur on every coat, light or black", function()
			for _, fur in
				{
					Color3.fromRGB(250, 246, 235),
					Color3.fromRGB(240, 160, 70),
					Color3.fromRGB(120, 125, 150),
					Color3.fromRGB(35, 33, 40),
				}
			do
				local wet = Rules.damp(fur)
				local gap = math.abs(wet.R - fur.R)
					+ math.abs(wet.G - fur.G)
					+ math.abs(wet.B - fur.B)
				expect(gap > 0.15).to.equal(true)
			end
		end)
		it("damp white fur is blue, not grey", function()
			local wet = Rules.damp(Color3.fromRGB(250, 246, 235))
			expect(wet.B - wet.R > 0.1).to.equal(true)
		end)
	end)
end
